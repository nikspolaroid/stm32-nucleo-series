<#
.SYNOPSIS
  Build one project of the series without opening the STM32CubeIDE window.

.DESCRIPTION
  Runs STM32CubeIDE in "headless" mode: it imports the project into a
  throw-away workspace and runs the same build the hammer button runs.
  Output: projects\<name>\<Config>\<name>.elf (+ .map, .list).

.EXAMPLE
  .\scripts\build.ps1 01_gpio_blinky
  .\scripts\build.ps1 01_gpio_blinky -Config Release
#>
param(
    [Parameter(Mandatory = $true)][string]$Project,
    [ValidateSet('Debug', 'Release')][string]$Config = 'Debug',
    [string]$CubeIde = 'C:\ST\STM32CubeIDE_2.3.0\STM32CubeIDE\stm32cubeidec.exe'
)
$ErrorActionPreference = 'Stop'

$root = Split-Path $PSScriptRoot -Parent
$projDir = Join-Path $root "projects\$Project"
if (-not (Test-Path (Join-Path $projDir '.cproject'))) {
    throw "No CubeIDE project at $projDir (generate it from the .ioc with CubeMX first)."
}
if (-not (Test-Path $CubeIde)) { throw "stm32cubeidec.exe not found at $CubeIde" }

# A separate, throw-away workspace, so this never fights with an open CubeIDE window.
$ws = Join-Path $env:TEMP 'stm32-nucleo-series-headless-ws'
if (Test-Path $ws) { Remove-Item -Recurse -Force $ws }

& $CubeIde --launcher.suppressErrors -nosplash `
    -application org.eclipse.cdt.managedbuilder.core.headlessbuild `
    -data $ws -import $projDir -build "$Project/$Config"
$code = $LASTEXITCODE

$elf = Join-Path $projDir "$Config\$Project.elf"
if ($code -ne 0 -or -not (Test-Path $elf)) {
    Write-Host "BUILD FAILED (exit $code)" -ForegroundColor Red
    exit 1
}
Write-Host "BUILD OK -> $elf" -ForegroundColor Green
