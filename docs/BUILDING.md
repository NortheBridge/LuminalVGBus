# Building

> **This fork has not been compiled yet.** It was prepared on a machine with the
> Windows SDK but no WDK. Expect the first build to need fixing — the notes below
> record what is known to need attention, not a verified recipe.

## Prerequisites

- Visual Studio 2022 with the Desktop C++ workload, or the standalone
  [EWDK](https://learn.microsoft.com/en-us/windows-hardware/drivers/develop/using-the-enterprise-wdk).
- The **Windows Driver Kit**. This is separate from the Windows SDK — having
  `C:\Program Files (x86)\Windows Kits\10\Include\<ver>` does *not* mean the WDK
  is installed. Check for `Lib\wdf\kmdf\x64\<ver>\WdfDriverEntry.lib`; if that
  path is missing, only the SDK is present.
- [DMF](https://github.com/microsoft/DMF), cloned as a sibling of this
  repository. `sys/Dmf.props` resolves it via `$(DmfRootPath)`, defaulting to the
  parent of the solution directory.

LuminalShine's own MSYS2 clang toolchain **cannot** build this. A KMDF driver
needs the real WDK toolchain (`WindowsKernelModeDriver10.0`).

## Known issues for the first build

- `WindowsTargetPlatformVersion` in `sys/LuminalVGBus.vcxproj` is still
  upstream's pinned `10.0.19041.0` and needs retargeting to a current kit.
- Upstream carried a patch (`patches/dmf.diff`) pinning DMF's project files to
  the same 19041 target. That patch is **not** carried here. Either retarget DMF
  the same way, or retarget both to a current kit together.
- There is no solution file yet; upstream's `ViGEmBus.sln` was not carried over
  because it referenced projects (installer, test app, SDK submodule) that are
  not part of this fork.

## Reducing the DMF dependency

DMF is used shallowly — around 60 call sites, essentially device-init hooking
plus two modules. Removing it would drop an external dependency and the
retargeting patch that comes with it. This is worth doing if DMF fights a modern
WDK, but it is not a prerequisite for the first build.

## Verifying a build without signing

See [SIGNING.md](SIGNING.md). On a dedicated development machine with Secure Boot
off and test signing on, the acceptance checks are:

1. The bus device enumerates under `NortheBridge\LuminalVGBus\Gen1`.
2. Plugging a target creates a child PDO reporting `USB\MS_COMP_XUSB10`.
3. `xusb22.sys` binds to that child.
4. XInput enumerates a controller and reports input.
5. Rumble and LED output data round-trip back to the client.

Step 3 is the one that matters most — it is the entire reason this has to be a
kernel-mode bus driver rather than anything simpler.
