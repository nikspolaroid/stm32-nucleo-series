# STM32 NUCLEO-F446RE project series

A step-by-step series of small, working firmware projects on one board.
Each project lives in its own folder under `projects/`, has its own CubeMX
`.ioc` file, builds in STM32CubeIDE, and has a write-up in `docs/` explaining
every click and every line that was added.

| # | Project | What you learn | Status | Demo |
|---|---------|----------------|--------|------|
| 01 | [GPIO blinky + button](docs/01-gpio-blinky.md) | CubeMX pin setup, HAL GPIO, active-low button, debounce, non-blocking timing with `HAL_GetTick()` | **done, runs on the board** | [▶ demo](docs/01-gpio-blinky.md#demo) |
| 02 | UART "printf" over the ST-LINK | USART2 → virtual COM port, `printf` retarget, a serial terminal | next | – |
| 03 | Button on an interrupt (EXTI) | NVIC, interrupt callbacks, `volatile`, why ISRs stay short | planned | – |
| 04 | Timers and PWM | periodic timer interrupt, PWM duty cycle (LED dimming) | planned (prepares the servo) | – |
| 05 | CAN in loopback | bxCAN bit timing, filters, TX/RX without any wiring; clock switched to the 8 MHz HSE | planned | – |
| 06 | CAN node A (STM32) ↔ node B (ESP32) | two transceivers, 120 Ω termination, frames between two boards, ESP32 TWAI driver | planned | – |
| 07 | Modbus RTU sensor (XY-MD02) | RS-485, Modbus master, CRC, reading temperature/humidity | later – to be discussed | – |
| 08 | Servo SG90 | 50 Hz PWM, 1–2 ms pulses, mapping an angle to a pulse | later – to be discussed | – |

Each project doc opens with a short GIF and a link to the full video.
How to record and convert them: [docs/media/README.md](docs/media/README.md).

## Hardware

- **NUCLEO-F446RE** (STM32F446RE, Cortex-M4F, 512 KB flash, 128 KB RAM) with the
  on-board ST-LINK/V2-1: SWD for flashing/debugging + a virtual COM port
  (shows up as `STMicroelectronics STLink Virtual COM Port (COMx)`).
- On-board parts used so far: **LD2** green LED on **PA5**, **B1** blue user
  button on **PC13** (active low: pressed = 0).
- For projects 06+: two **3.3 V CAN transceivers** (SN65HVD230 type – *not* the
  5 V TJA1050 if it connects straight to an ESP32 pin), an **ESP32** dev board,
  two 120 Ω resistors (many transceiver modules already carry one), jumper wires.

## Tools (as installed on this laptop)

| Tool | Version | Used for |
|------|---------|----------|
| STM32CubeMX | 6.18 | pins, clocks, code generation (`.ioc`) |
| STM32CubeIDE | 2.3.0 (`C:\ST\STM32CubeIDE_2.3.0`) | editing, building, debugging |
| STM32Cube FW_F4 | 1.28.3 | HAL drivers that CubeMX copies into each project |
| STM32_Programmer_CLI | 2.23.0 | flashing / reading memory from scripts |

> CubeIDE 2.x no longer has CubeMX built in. You configure in standalone
> CubeMX, generate for "STM32CubeIDE", then open the project in CubeIDE.

## Build and flash from the command line

From the repo root, in PowerShell:

```powershell
.\scripts\build.ps1 01_gpio_blinky        # headless CubeIDE build -> projects\01_gpio_blinky\Debug\01_gpio_blinky.elf
.\scripts\flash.ps1 01_gpio_blinky        # flash over SWD, verify, reset
.\scripts\peek.ps1 01_gpio_blinky g_led_toggles g_press_count -Interval 2   # read live state over SWD
```

The GUI way (CubeIDE hammer / Run button) is described in each project's doc.

## Repo layout

```
stm32-nucleo-series/
├─ README.md            this file: roadmap + how to build
├─ docs/                one write-up per project
│  ├─ img/              screenshots
│  └─ media/            demo GIFs (+ how to record them)
├─ projects/
│  └─ 01_gpio_blinky/   CubeMX .ioc + generated CubeIDE project + our code
└─ scripts/             build.ps1, flash.ps1, peek.ps1, make-gif.ps1
```

Why `C:\dev\...` and not the Desktop: the Windows user folder has a space in its
name (`Niks Workstation`), and the CubeIDE makefile build can break on paths
with spaces. Keep embedded projects in a path without spaces.
