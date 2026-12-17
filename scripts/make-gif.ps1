<#
.SYNOPSIS
  Turn a phone/screen recording into a small GIF for the docs (and, optionally,
  a compressed MP4 to upload to GitHub).

.DESCRIPTION
  GIF  -> docs\media\<Name>.gif  (committed to git; aim for < 5 MB)
  MP4  -> docs\media\upload\<Name>.mp4 with -Mp4 (git-ignored: drag it into the
          GitHub web editor, which hosts it and gives you a link that plays inline)

  Uses ffmpeg's two-pass palette method, so the GIF keeps clean colours (the LED
  stays green instead of turning into dithered noise).

.EXAMPLE
  .\scripts\make-gif.ps1 C:\Users\me\Videos\blinky.mp4 01-gpio-blinky
  .\scripts\make-gif.ps1 .\raw.mp4 01-gpio-blinky -Start 3 -Duration 12 -Mp4
#>
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$InputVideo,
    [Parameter(Mandatory = $true, Position = 1)][string]$Name,   # e.g. 01-gpio-blinky
    [double]$Start = 0,          # seconds to skip at the beginning
    [double]$Duration = 0,       # seconds to keep (0 = until the end)
    [int]$Width = 480,           # GIF width in pixels (height follows)
    [int]$Fps = 10,              # GIF frames per second
    [switch]$Mp4                 # also write a compressed 720p MP4 for GitHub upload
)
$ErrorActionPreference = 'Stop'

if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue)) {
    throw 'ffmpeg not found. Install it with:  winget install Gyan.FFmpeg'
}
if (-not (Test-Path $InputVideo)) { throw "Input video not found: $InputVideo" }

$root = Split-Path $PSScriptRoot -Parent
$media = Join-Path $root 'docs\media'
New-Item -ItemType Directory -Force $media | Out-Null

$cut = @()
if ($Start -gt 0) { $cut += @('-ss', "$Start") }
if ($Duration -gt 0) { $cut += @('-t', "$Duration") }

# --- GIF ---------------------------------------------------------------------
$gif = Join-Path $media "$Name.gif"
$filter = "fps=$Fps,scale=${Width}:-2:flags=lanczos,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4"
& ffmpeg -hide_banner -loglevel error -y @cut -i $InputVideo -an -vf $filter -loop 0 $gif
if ($LASTEXITCODE -ne 0) { throw 'ffmpeg failed while making the GIF' }
$gifMb = (Get-Item $gif).Length / 1MB
Write-Host ("GIF  -> {0}  ({1:N1} MB)" -f $gif, $gifMb) -ForegroundColor Green
if ($gifMb -gt 5) {
    Write-Host '      Over 5 MB: try -Duration 10, -Width 360 or -Fps 8 before committing it.' -ForegroundColor Yellow
}

# --- MP4 for GitHub upload (optional) ----------------------------------------
if ($Mp4) {
    $upload = Join-Path $media 'upload'
    New-Item -ItemType Directory -Force $upload | Out-Null
    # (not $mp4: PowerShell names are case-insensitive, that would overwrite the -Mp4 switch)
    $mp4File = Join-Path $upload "$Name.mp4"
    & ffmpeg -hide_banner -loglevel error -y @cut -i $InputVideo -an `
        -vf "scale='min(1280,iw)':-2" -c:v libx264 -preset slow -crf 26 -pix_fmt yuv420p -movflags +faststart $mp4File
    if ($LASTEXITCODE -ne 0) { throw 'ffmpeg failed while making the MP4' }
    Write-Host ("MP4  -> {0}  ({1:N1} MB)  - drag this into the GitHub editor, do not commit it" -f $mp4File, ((Get-Item $mp4File).Length / 1MB)) -ForegroundColor Green
}
