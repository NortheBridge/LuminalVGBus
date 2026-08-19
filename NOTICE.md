# Notices and attribution

## ViGEmBus

LuminalVGBus is a derivative work of **ViGEmBus**, the Virtual Gamepad Emulation
Framework bus driver.

- Upstream: <https://github.com/nefarius/ViGEmBus>
- Author: Nefarius Software Solutions e.U. and Contributors
- License: BSD-3-Clause (see [LICENSE](LICENSE))
- Forked from: `master` at the final 1.22.0 release, repository archived
  2 November 2023

Copyright (c) 2016-2022 Nefarius Software Solutions e.U. and Contributors.
All rights reserved.

The BSD-3-Clause license is retained in full for this work. Per its terms:

- **Clause 1 & 2** — the upstream copyright notice, conditions, and disclaimer
  are retained in every source file inherited from ViGEmBus, and in this notice.
  Source file headers have not been altered.
- **Clause 3** — neither the name of the copyright holder nor the names of its
  contributors are used to endorse or promote LuminalVGBus. The "ViGEm",
  "ViGEmBus", and "Nefarius" names have been removed from all product branding,
  device descriptions, PnP hardware IDs, and version resources. They remain only
  in copyright notices and in factual statements of lineage, which clause 3 does
  not restrict.

### Why the name changed

ViGEmBus was retired because of a conflict with a registered trademark held by
ViGEM GmbH, not for any technical reason. See the
[end-of-life statement](https://docs.nefarius.at/projects/ViGEm/End-of-Life/).

LuminalVGBus carries no "ViGEm" branding of any kind, by design. This is both a
BSD clause 3 obligation and the resolution of the trademark issue that ended the
original project.

## Driver Module Framework (DMF)

The driver currently depends on Microsoft's Driver Module Framework, which is not
vendored in this repository and must be obtained separately.

- Upstream: <https://github.com/microsoft/DMF>
- License: MIT

## Windows Driver Kit

Building requires Microsoft's Windows Driver Kit, which is licensed separately by
Microsoft and is not redistributed here.
