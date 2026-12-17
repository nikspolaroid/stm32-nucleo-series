# Demo media

One short demo per project. Two forms:

| File | Where | In git? |
|------|-------|---------|
| `NN-name.gif` – 10–20 s preview, < 5 MB | this folder | **yes**, shown at the top of each project doc |
| `upload/NN-name.mp4` – full-quality clip | `upload/` (git-ignored) | **no**: upload it to GitHub (see below) and paste the link into the doc |
| raw phone/screen recordings | anywhere outside the repo (e.g. `Videos\stm32`) | **no** |

## Recording checklist

- 10–30 s, no sound needed. Phone on a stand, above the board, lights on, no glare on the LED.
- Show the **result and the proof together** where you can:
  board + terminal (e.g. `peek.ps1` output, the serial terminal, the CAN frames on the ESP32 side).
- Start with the board already powered. Do one clear action (press, send, ...) and let the result run for a few seconds.
- For a screen recording, use Win+Alt+R (Xbox Game Bar) or the Snipping Tool's video mode.

## Make the GIF (and the MP4)

From the repo root:

```powershell
.\scripts\make-gif.ps1 "C:\Users\Niks Workstation\Videos\stm32\01-raw.mp4" 01-gpio-blinky -Start 2 -Duration 15 -Mp4
```

- `-Start` / `-Duration` cut out the boring part (seconds).
- Too big? Try `-Width 360` or `-Fps 8`.

## Put the MP4 on GitHub (inline player, no repo bloat)

1. On github.com, open the project's doc (e.g. `docs/01-gpio-blinky.md`) → pencil icon (Edit).
2. Drag `docs/media/upload/01-gpio-blinky.mp4` into the editor (max 100 MB).
   GitHub uploads it and inserts a `https://github.com/user-attachments/assets/...` link.
3. Move that link under the **Demo** heading (on its own line, so it plays inline) → Commit changes.
4. Pull the change locally: `git pull`.

## Naming

`NN-short-name` matches the project folder: `01-gpio-blinky`, `02-uart-printf`, `06-can-stm32-esp32`, ...
