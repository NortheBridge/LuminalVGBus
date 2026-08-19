@echo off
rem Build LuminalVGBus.sys (x64) and stage an unsigned driver package.
rem Signing is a separate, human-attended step -- see docs/SIGNING.md.
rem
rem Usage:  scripts\build-driver.cmd
rem
rem Environment:
rem   EWDK_ROOT   root of the eWDK   (default C:\)
rem   DMF_ROOT    Microsoft DMF tree (default <repo>\..\DMF)
rem
rem IMPORTANT -- keep the repo on a SHORT path (e.g. C:\src\LuminalVGBus).
rem DMF's Modules.Library.Tests sources blow past MAX_PATH from a deep
rem working directory and silently fail to check out, which then fails the
rem DmfK link with "cannot open input file DmfKFramework.lib".
setlocal enabledelayedexpansion

set "REPO=%~dp0.."
if not defined EWDK_ROOT set "EWDK_ROOT=C:\"
if not defined DMF_ROOT set "DMF_ROOT=%REPO%\..\DMF"
set "KIT=C:\Program Files\Windows Kits\10"
set "KITVER=10.0.28000.0"

if not exist "%DMF_ROOT%\Dmf.sln" (
    echo error: DMF not found at "%DMF_ROOT%".
    echo        git -c core.longpaths=true clone https://github.com/microsoft/DMF.git
    exit /b 1
)

call "%EWDK_ROOT%BuildEnv\SetupBuildEnv.cmd" amd64 >nul 2>&1 || (
    echo error: could not enter the eWDK build environment at "%EWDK_ROOT%".
    exit /b 1
)

rem ---------------------------------------------------------------------------
rem Shared MSBuild properties.
rem
rem LatestTargetPlatformVersion is NOT cosmetic. Both the eWDK's
rem Windows.EWDK.ImportBefore.props and the WDK's WindowsDriver.Default.props
rem assign it by calling ToolLocationHelper.GetLatestSDKTargetPlatformVersion,
rem which enumerates C:\Program Files\WindowsApps. That directory is
rem TrustedInstaller-locked, so the call throws MSB4184 and the build dies
rem before compiling anything. Supplying the property as a *global* property
rem makes MSBuild skip those assignments entirely. TargetPlatformSdkPath and
rem TargetPlatformDisplayName short-circuit the same helper family in
rem Microsoft.Common.CurrentVersion.targets.
rem
rem Note the "\\" endings: a lone trailing backslash inside a quoted argument
rem escapes the closing quote and silently swallows every argument after it.
rem ---------------------------------------------------------------------------
set COMMON=/p:Configuration=Release /p:Platform=x64
set COMMON=%COMMON% /p:LatestTargetPlatformVersion=%KITVER%
set COMMON=%COMMON% /p:WindowsTargetPlatformVersion=%KITVER%
set COMMON=%COMMON% "/p:TargetPlatformSdkPath=%KIT%\\"
set COMMON=%COMMON% "/p:TargetPlatformDisplayName=Windows 10"
set COMMON=%COMMON% /p:TargetVersion=Windows10
rem DMF's Release configuration turns on Code Analysis, whose NativeCodeAnalysis
rem task crashes (CA0001) against this toolset. It is not needed to produce a
rem shippable binary.
set COMMON=%COMMON% /p:RunCodeAnalysis=false /p:EnablePREfast=false

echo === Building DMF kernel libraries ===
msbuild "%DMF_ROOT%\Dmf.sln" /t:DmfK;DmfKModules_Template %COMMON% /m /v:minimal /nologo || exit /b 1

echo.
echo === Building LuminalVGBus.sys ===
rem DrvCat (the WDK's catalog task) fails in this eWDK with a missing
rem Microsoft.Kits.Logger assembly, so catalog generation is done below with
rem Inf2Cat directly instead.
msbuild "%REPO%\sys\LuminalVGBus.vcxproj" %COMMON% ^
    "/p:SolutionDir=%REPO%\\" "/p:DmfRootPath=%DMF_ROOT%\\" ^
    /v:minimal /nologo

set "PKG=%REPO%\bin\x64\LuminalVGBus"
if not exist "%PKG%\LuminalVGBus.sys" (
    echo error: LuminalVGBus.sys was not produced.
    exit /b 1
)

echo.
echo === Generating catalog ===
rem Inf2Cat lives in the x86 bin folder, which is not on the amd64 PATH.
"%KIT%\bin\%KITVER%\x86\inf2cat.exe" /driver:"%PKG%" /os:10_X64 || exit /b 1

echo.
echo Staged unsigned package at %PKG%
dir /b "%PKG%"
echo.
echo Next: docs\SIGNING.md (attestation signing -- requires an EV certificate).
endlocal
