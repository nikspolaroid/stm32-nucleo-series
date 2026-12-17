<#
.SYNOPSIS
  Flash a built project to the Nucleo over the on-board ST-LINK (SWD).

.EXAMPLE
  .\scripts\flash.ps1 01_gpio_blinky
#>
param(
    [Parameter(Mandatory = $true)][string]$Project,
    [ValidateSet('Debug', 'Release')][string]$Config = 'Debug'
)
$ErrorActionPreference = 'Stop'

$root = Split-Path $PSScriptRoot -Parent
$elf = Join-Path $root "projects\$Project\$Config\$Project.elf"
if (-not (Test-Path $elf)) { throw "No $elf - run .\scripts\build.ps1 $Project first." }

$cli = Get-Command STM32_Programmer_CLI -ErrorAction SilentlyContinue
if (-not $cli) { throw 'STM32_Programmer_CLI is not on PATH (it ships with STM32CubeProgrammer / the STM32Cube bundles).' }

# mode=UR = connect under reset: works even if the running firmware misbehaves.
# -w write, -v verify, -rst reset and run.
& $cli.Source -c port=SWD mode=UR -w $elf -v -rst
if ($LASTEXITCODE -ne 0) { Write-Host 'FLASH FAILED' -ForegroundColor Red; exit 1 }
Write-Host 'FLASH OK - board reset and running' -ForegroundColor Green
