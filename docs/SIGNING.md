# Signing

This is a **kernel-mode** driver. That single fact determines everything below,
and it is the main way LuminalVGBus differs operationally from LuminalVGD.

## Why the LuminalVGD approach does not work here

LuminalVGD is signed with an **OV** certificate through SSL.com eSigner, after
`clear-force-integrity.ps1` strips `IMAGE_DLLCHARACTERISTICS_FORCE_INTEGRITY`
from the driver DLL. That works because IddCx is UMDF — a user-mode DLL — and
`FORCE_INTEGRITY` is a flag in the PE optional header. Remove the flag and the
user-mode loader stops demanding a Microsoft-rooted chain.

**None of that applies to a `.sys`.** Kernel-mode code integrity is not a flag on
the file; it is the policy the kernel loader applies to every image it maps into
kernel space. There is no bit to clear and no OV path. An OV signature cannot
load this driver on a stock x64 Windows install, full stop.

## What does not work

Do not plan around any of these:

- **Test signing mode.** `bcdedit /set testsigning on` requires Secure Boot to be
  **disabled** — the `TESTSIGNING` BCD element is protected by Secure Boot
  policy. It also paints a persistent "Test Mode" watermark on the desktop, and
  because LuminalShine captures the desktop, that watermark is encoded into the
  stream and shows up on the client.
- **Disabling driver signature enforcement.** Same Secure Boot constraint for the
  persistent form. The boot-menu form does not survive a reboot, which is fatal
  for a host expected to run unattended.
- **Installing a self-signed or OV certificate into the tester's Trusted Root and
  Trusted Publishers stores.** This is a common misconception. It only satisfies
  the PnP driver-package install prompt. The kernel load still fails.

Beyond the mechanics: LuminalShine's users play games, and Secure Boot plus TPM
is a hard requirement for Vanguard, Fortnite on Windows 11, Faceit, and several
other anti-cheat systems. Asking a tester to disable Secure Boot to install a
gamepad driver means they can no longer play the games they would be streaming.

Techniques that subvert kernel code integrity — bootloader shims, HVCI bypasses,
loading through a known-vulnerable signed driver — are out of scope. They are
what the April 2026 trust change exists to stop, and using them would get
LuminalVGBus onto Microsoft's vulnerable-driver blocklist.

## What does work: attestation signing

Microsoft attestation signing produces a driver that installs seamlessly on
Windows 11 with Secure Boot on, no watermark, no BIOS trip, no anti-cheat
breakage.

The important property for alpha planning: **the EV certificate is a one-time
gate, not a per-release cost.** Attestation signing itself is free, unlimited,
requires no HLK test pass, and typically turns around in hours. There is no
reason to wait for beta — alpha 1 gets attestation-signed, and so does every
nightly after it.

### Requirements

1. An **EV** code signing certificate. OV is rejected for hardware-program
   enrollment; EV is the only accepted type for kernel-mode driver submission.
   Azure Trusted Signing is **not** currently a substitute — it does not support
   EV and does not sign drivers.
2. A Partner Center hardware developer account, validated using that EV
   certificate.

### Practical notes

- SSL.com is already the Foundation's CA for LuminalVGD, and their EV product is
  available through the same **eSigner** cloud service — no HSM to provision and
  no USB token to ship around. `scripts/sign-driver.ps1` from the LuminalVGD
  repository is therefore a close template: same CodeSignTool jar, same
  `scan_code` then `sign` sequence, different credential.
- EV validation takes 3-5 business days at standard pace. It is the long pole of
  this project, not the code. Start it in parallel with development.
- CA/Browser Forum rules cap publicly trusted code signing certificates at 458
  days as of March 2026, so plan roughly 15-month renewals rather than annual.
- Attestation-signed drivers are not valid on Windows Server and are not eligible
  for Windows Update distribution. Neither matters for LuminalShine.

### Flow

1. Build `LuminalVGBus.sys` for amd64 and ARM64.
2. Pack into a CAB per `packaging/*.ddf`.
3. Sign the CAB with the EV certificate.
4. Submit to Partner Center for attestation signing.
5. Microsoft returns the attestation-signed driver package.

`packaging/LuminalVGBus_x64.ddf` and `LuminalVGBus_ARM64.ddf` are inherited from
upstream, which already used this exact submission flow.

## Development without a certificate

Everything short of distributing to other people's machines needs no certificate.
On a dedicated development box with Secure Boot off and test signing on, you can
fully verify the driver: that the bus enumerates, that a child PDO appears with
`USB\MS_COMP_XUSB10`, that `xusb22.sys` binds, that XInput reports a controller,
and that rumble and LED data round-trip.

The certificate gates distribution, not development. Build first, sign when there
is something worth shipping — but start the EV paperwork early, because it is
slower than the code.
