<#
.SYNOPSIS
  Read the board's state over SWD while the firmware keeps running.

.DESCRIPTION
  Connects to the ST-LINK in HOTPLUG mode (no reset, no halt) and reads:
    - GPIOA_ODR (0x40020014): bit 5 = LD2, the green LED
    - GPIOC_IDR (0x40020810): bit 13 = B1, the blue button (0 = pressed)
    - any global variables you name (their addresses come from the .elf)
  With -Interval N it reads twice, N seconds apart, and prints how fast each
  counter grew. That is a hardware-in-the-loop check without any extra wires.

.EXAMPLE
  .\scripts\peek.ps1 01_gpio_blinky g_led_toggles g_press_count
  .\scripts\peek.ps1 01_gpio_blinky g_led_toggles -Interval 2
#>
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$Project,
    [Parameter(Position = 1, ValueFromRemainingArguments = $true)][string[]]$Symbols = @(),
    [double]$Interval = 0,
    [string]$Config = 'Debug'
)
$ErrorActionPreference = 'Stop'

$root = Split-Path $PSScriptRoot -Parent
$elf = Join-Path $root "projects\$Project\$Config\$Project.elf"
$cli = (Get-Command STM32_Programmer_CLI).Source

# Fixed registers (STM32F446 reference manual RM0390, GPIO chapter)
$targets = [ordered]@{ 'GPIOA_ODR' = 0x40020014; 'GPIOC_IDR' = 0x40020810 }

if ($Symbols.Count -gt 0) {
    if (-not (Test-Path $elf)) { throw "No $elf - build first." }
    $nm = Get-ChildItem 'C:\ST\STM32CubeIDE_2.3.0\STM32CubeIDE\plugins' -Recurse -Filter arm-none-eabi-nm.exe |
        Select-Object -First 1 -ExpandProperty FullName
    $table = & $nm $elf
    foreach ($s in $Symbols) {
        $line = $table | Where-Object { $_ -match "^([0-9a-fA-F]{8}) [bBdD] $([regex]::Escape($s))$" } | Select-Object -First 1
        if (-not $line) { throw "Symbol '$s' not found in $elf (is it a global variable?)" }
        $targets[$s] = [Convert]::ToUInt32(($line -split ' ')[0], 16)
    }
}

function Read-Targets {
    $cliArgs = @('-c', 'port=SWD', 'mode=HOTPLUG')
    foreach ($a in $targets.Values) { $cliArgs += @('-r32', ('0x{0:X8}' -f $a), '4') }
    $out = & $cli @cliArgs 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { throw "STM32_Programmer_CLI failed:`n$out" }
    $vals = [ordered]@{}
    foreach ($name in $targets.Keys) {
        $hex = '0x{0:X8}' -f $targets[$name]
        if ($out -match "(?m)^$hex\s*:\s*([0-9A-Fa-f]{8})") { $vals[$name] = [Convert]::ToUInt32($Matches[1], 16) }
        else { throw "Could not find a value for $name ($hex) in:`n$out" }
    }
    $vals
}

$a = Read-Targets
$ld2 = if ($a['GPIOA_ODR'] -band 0x20) { 'ON' } else { 'off' }
$b1 = if ($a['GPIOC_IDR'] -band 0x2000) { 'released' } else { 'PRESSED' }
Write-Host ("LD2 (PA5)  : {0}" -f $ld2)
Write-Host ("B1  (PC13) : {0}" -f $b1)
foreach ($s in $Symbols) { Write-Host ("{0,-11}: {1}" -f $s, $a[$s]) }

if ($Interval -gt 0 -and $Symbols.Count -gt 0) {
    Start-Sleep -Milliseconds ([int]($Interval * 1000))
    $b = Read-Targets
    foreach ($s in $Symbols) {
        $d = [int64]$b[$s] - [int64]$a[$s]
        Write-Host ("{0,-11}: {1} -> {2}  (+{3} in {4} s = {5:N2}/s)" -f $s, $a[$s], $b[$s], $d, $Interval, ($d / $Interval))
    }
}
