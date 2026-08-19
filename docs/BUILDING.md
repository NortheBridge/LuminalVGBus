# Building

```
scripts\build-driver.cmd
```

That produces an unsigned x64 driver package in `bin\x64\LuminalVGBus\`:
`LuminalVGBus.sys`, `LuminalVGBus.inf`, `luminalvgbus.cat`.

Verified on 2026-08-19 against eWDK `br_release_svc_prod3.28000.1761`
(WDK 10.0.28000.0, MSVC 14.50.35717) on Windows 11 build 29639.

## Prerequisites

- **eWDK**, extracted so its `Program Files` tree merges into the real one, with
  `LaunchBuildEnv.cmd` and `BuildEnv\SetupBuildEnv.cmd` at the drive root.
  Override the location with `EWDK_ROOT` (default `C:\`).
- **[DMF](https://github.com/microsoft/DMF)** cloned as a sibling of this
  repository, or pointed at with `DMF_ROOT`.

  ```
  git -c core.longpaths=true clone https://github.com/microsoft/DMF.git
  ```

LuminalShine's MSYS2 clang toolchain **cannot** build this. A KMDF driver needs
the WDK's `WindowsKernelModeDriver10.0` toolset.

`dotnet msbuild` cannot build it either — the VC++ build tasks require .NET
Framework MSBuild (`Microsoft.Build.CPPTasks` fails with a `TypeLoadException`
on `CanonicalTrackedOutputFiles` under MSBuild Core). Use the eWDK's `msbuild`.

## Keep the checkout on a short path

Put this repository and DMF somewhere like `C:\src\`. DMF's
`Modules.Library.Tests` sources exceed `MAX_PATH` from a deep working directory
and **silently fail to check out** — git reports the errors and continues, then
the DmfK link fails much later with `cannot open input file DmfKFramework.lib`.
Cloning with `-c core.longpaths=true` helps but a short root is the real fix.

## Gotchas encoded in the build script

These cost real time to diagnose; they are all handled in
`scripts\build-driver.cmd`, but are recorded here so nobody re-derives them.

**`LatestTargetPlatformVersion` must be supplied as a global property.** Both
the eWDK's `Windows.EWDK.ImportBefore.props` and the WDK's
`WindowsDriver.Default.props` assign it by calling
`ToolLocationHelper.GetLatestSDKTargetPlatformVersion`, which enumerates
`C:\Program Files\WindowsApps`. That directory is TrustedInstaller-locked, so
from a normal (non-elevated) shell the call throws and the build dies during
evaluation, before compiling anything:

```
error MSB4184: The expression "[Microsoft.Build.Utilities.ToolLocationHelper]
::GetLatestSDKTargetPlatformVersion(Windows, 10.0)" cannot be evaluated.
Access to the path 'C:\Program Files\WindowsApps' is denied.
```

Passing `/p:LatestTargetPlatformVersion=…` makes MSBuild skip those assignments
entirely. `TargetPlatformSdkPath` and `TargetPlatformDisplayName` short-circuit
the same helper family in `Microsoft.Common.CurrentVersion.targets`. Elevating
does **not** help — `WindowsApps` denies Administrators too.

**Never end a quoted MSBuild argument with a single backslash.** `"/p:SolutionDir=C:\foo\"`
escapes the closing quote and silently swallows every argument after it, so
overrides appear to be ignored for reasons that look like an MSBuild bug. Write
`"…\\"`.

**DMF's Release configuration enables Code Analysis**, whose `NativeCodeAnalysis`
task crashes with `CA0001` against this toolset. Disabled via
`/p:RunCodeAnalysis=false /p:EnablePREfast=false`.

**The WDK's `DrvCat` task is broken in this eWDK** — it fails to load
`Microsoft.Kits.Logger`. It only stamps driver attributes into an
already-generated catalog, so the build script tolerates the failure and
regenerates the catalog with `Inf2Cat` directly. Note `Inf2Cat.exe` lives in the
**x86** bin folder, which is not on the amd64 environment PATH.

**INF files must be ANSI or UTF-16 LE.** A UTF-8 BOM produces
`error 1003: INF has invalid or unknown file encoding`. Watch for editors and
scripts that add one.

## Changes made for the modern WDK

- Retargeted from upstream's pinned `10.0.19041.0` to `10.0.28000.0`.
- Dropped `POOL_ZERO_DOWN_LEVEL_SUPPORT` from the preprocessor definitions.
  WDK 10.0.28000's `km/lkmdtel.h` now defines it unconditionally, so the
  driver's own definition became a `C4005` macro redefinition — escalated to an
  error by `/WX`.

## Not done yet

- **ARM64 is not built.** The INF declares it; the build script only does x64.
- No test application and no client library.
- No CI.
- DMF is still a dependency. Usage is shallow (~60 call sites: device-init
  hooking plus two modules), so removing it is tractable and would drop an
  external dependency, but it is not a prerequisite for anything.

## Verifying without signing

See [SIGNING.md](SIGNING.md). On a dedicated development machine with Secure
Boot off and test signing on, the acceptance checks are:

1. The bus device enumerates under `NortheBridge\LuminalVGBus\Gen1`.
2. Plugging a target creates a child PDO reporting `USB\MS_COMP_XUSB10`.
3. `xusb22.sys` binds to that child.
4. XInput enumerates a controller and reports input.
5. Rumble and LED output data round-trip back to the client.

Step 3 is the one that matters most — it is the entire reason this has to be a
kernel-mode bus driver rather than anything simpler.
