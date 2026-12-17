# Project 01 – GPIO: blinking LED + button (NUCLEO-F446RE)

**Date:** 2026-12-17 · **Board:** NUCLEO-F446RE · **Tools:** STM32CubeMX 6.18, STM32CubeIDE 2.3.0, STM32Cube FW_F4 1.28.3
**Folder:** `projects/01_gpio_blinky`

## Demo

![Project 01 demo: pressing B1 changes the LD2 blink speed](media/01-gpio-blinky.gif)

Each press of the blue **B1** button changes how fast the **green LD2** blinks.
The **red** LEDs are not ours: the one at the top is the ST-LINK's LD1 (USB/debug
activity) and the one near the USB connector is LD3 (power).

<details>
<summary>Second angle: the board with the code in CubeIDE behind it</summary>

![Board in front of CubeIDE](media/01-gpio-blinky-ide.gif)

</details>

<!-- Full-quality videos: drag docs/media/upload/01-gpio-blinky.mp4 and
     01-gpio-blinky-ide.mp4 into this file in the GitHub web editor and put the
     generated https://github.com/user-attachments/assets/... links here. -->
*Full-quality video: link added after the first push to GitHub.*

## 1. What it does

- The green LED **LD2** blinks continuously.
- Each press of the blue button **B1** switches to the next speed:
  **slow** (toggle every 500 ms) → **medium** (250 ms) → **fast** (100 ms) → back to slow.
- The program never waits (`HAL_Delay` is not used), so it notices every press, even at the slow speed.

Measured on the real board, read live from the chip over SWD (section 8 explains how):

| Check | Expected | Measured |
|-------|----------|----------|
| LED toggle rate after reset (slow) | 2 toggles/s | **2.00/s** |
| One press of B1 | press counter +1, speed index 0 → 1 | **9 → 10, index 1** |
| Toggle rate at medium speed | 4 toggles/s | **4.20/s** (the extra 0.2 is the ~0.25 s the programmer needs to connect) |
| B1 level when not pressed | 1 (pull-up) | **1 = released** |
| Build | 0 errors, 0 warnings | **0 / 0**, flash 7.1 KB, RAM 1.6 KB |

## 2. The hardware you are using (nothing to wire)

| Board part | MCU pin | Direction | Logic |
|------------|---------|-----------|-------|
| LD2 green LED | **PA5** | output | 1 = LED on, 0 = off |
| B1 blue "USER" button | **PC13** | input | **active low**: the board pulls the pin up to 3.3 V, so it reads **1 when released** and **0 when pressed** |
| ST-LINK (top part of the board) | PA13/PA14 (SWD) | debug | flashing and debugging over USB |

"Active low" catches many beginners: the code must check for `GPIO_PIN_RESET` (0) to detect a press.

## 3. Part A – CubeMX, click by click

### A1. Start from the board, not the bare chip
*File → New Project → Board Selector → NUCLEO-F446RE*. CubeMX asks
"Initialize all peripherals with their default mode?" → Yes. That gives you the
board's pin names and its reserved pins (yellow) for free.

### A2. Switch off the BSP "Human Machine Interface"
CubeMX 6.18 turned on a **BSP** (Board Support Package) component that drives the
LED and button for you (pins shown pink, labelled `[BUTTON]` and `LD1`).
That hides exactly what this project is meant to teach, so:
*Pinout & Configuration → Bsp → NUCLEO-F446RE → untick "Human Machine Interface"*.
PA5 and PC13 become free (grey) pins.

![BSP enabled by default](img/01-cubemx-bsp-hmi.jpg)

### A3. Configure the two pins by hand
- Click **PA5** on the chip drawing → **GPIO_Output**.
- Click **PC13** → **GPIO_Input**.

A pin turns **green** once it is configured.

![Pin mode menu of PA5](img/02-pa5-mode-menu.jpg)

### A4. A trap: **Debug = Disable**. Set it to **Serial Wire**
*System Core → SYS → Debug*. With "Disable", CubeMX treats the SWD pins (PA13/PA14)
as free and a later project could turn them into GPIOs. Then the ST-LINK can't
reach the chip any more and you have to recover it with "connect under reset".
**Always pick Serial Wire on a Nucleo.**

![SYS debug was Disable](img/03-sys-debug-disable.jpg)

### A5. Give the pins names (User Label)
*System Core → GPIO*, click the pin's row, scroll down to **User Label**:
- PA5 → `LD2`
- PC13 → `B1`

Each label becomes a macro in `Core/Inc/main.h`, so the code reads
`HAL_GPIO_TogglePin(LD2_GPIO_Port, LD2_Pin)` and not `GPIOA, GPIO_PIN_5`:

```c
#define B1_Pin GPIO_PIN_13
#define B1_GPIO_Port GPIOC
#define LD2_Pin GPIO_PIN_5
#define LD2_GPIO_Port GPIOA
```

Other settings, left at their defaults: PA5 = push-pull, no pull, low speed, initial level Low;
PC13 = no pull (the board already has a pull-up).

![GPIO table with labels](img/04-gpio-labels.jpg)

### A6. Clock: left at 84 MHz from the internal HSI
*Clock Configuration* shows HSI 16 MHz → PLL (/16 ×336 /4) → **SYSCLK 84 MHz**,
APB1 42 MHz, APB2 84 MHz. For blinking an LED that is fine.
**Note for the CAN projects:** HSI is only about ±1 % accurate. CAN needs a more
precise clock, so in project 05 we switch to the 8 MHz clock that the ST-LINK feeds
into the MCU (HSE "bypass").

![Clock tree](img/05-clock-84mhz.jpg)

### A7. Project Manager → Project
| Field | Value | Why |
|-------|-------|-----|
| Project Name | `01_gpio_blinky` | |
| Project Location | `C:\dev\stm32-nucleo-series\projects` | **no spaces in the path** (your user folder has one) |
| Toolchain / IDE | **STM32CubeIDE** | it defaulted to **EWARM** (IAR), the wrong IDE |
| Generate Under Root | ticked | puts the `.project` next to the `.ioc` |

USART2 was **not** enabled. PA2/PA3 only appear because the board reserves them for
the ST-LINK virtual COM port. We use them in project 02.

![Toolchain selection](img/06-toolchain.jpg)

### A8. Project Manager → Code Generator
- *Copy only the necessary library files* (default).
- **Generate peripheral initialization as a pair of .c/.h files per peripheral**: ticked.
  The GPIO setup then lands in `gpio.c`, and later `usart.c`, `can.c`, `tim.c`
  get their own files. `main.c` stays short.
- *Keep User Code when re-generating*: ticked (default). This keeps your own code when you regenerate.

![Code generator settings](img/07-code-generator.jpg)

### A9. GENERATE CODE
First time only, CubeMX had to **download the STM32F4 firmware package**
(`stm32cube_fw_f4_v1280.zip` 611 MB + patch `v1283` 314 MB) into
`C:\Users\<you>\STM32Cube\Repository`, and accept ST's license for it. Every later
F4 project reuses it.

The "Generating under root may corrupt..." warning is normal for a new, empty folder.

![Generated](img/08-generated.jpg)

## 4. Part B – What CubeMX generated

```
projects/01_gpio_blinky/
├─ 01_gpio_blinky.ioc          the CubeMX configuration (open this to change pins/clocks)
├─ Core/Inc/main.h             pin macros (LD2_Pin, B1_Pin, ...)
├─ Core/Src/main.c             HAL_Init -> SystemClock_Config -> MX_GPIO_Init -> while(1)   <- our code goes here
├─ Core/Src/gpio.c             MX_GPIO_Init(): enables port clocks, configures PA5/PC13
├─ Core/Src/stm32f4xx_it.c     interrupt handlers; SysTick_Handler -> HAL_IncTick() every 1 ms
├─ Core/Startup/startup_stm32f446retx.s   vector table, reset handler, calls main()
├─ STM32F446RETX_FLASH.ld      linker script: code in flash at 0x08000000, data in RAM
└─ Drivers/                    CMSIS + STM32F4 HAL (copied from the firmware package)
```

What happens at power-up:
`Reset_Handler` (startup file) → `main()` → `HAL_Init()` (starts the 1 ms SysTick) →
`SystemClock_Config()` (84 MHz) → `MX_GPIO_Init()` (turns on the GPIOA/GPIOC clocks,
configures the pins) → our `while (1)` loop.

## 5. Part C – The code we added (only inside `USER CODE` blocks)

**The one rule:** CubeMX rewrites generated files every time you click Generate.
Only text between `/* USER CODE BEGIN x */` and `/* USER CODE END x */` survives.
Code written anywhere else is silently deleted on the next regeneration.

All changes are in `Core/Src/main.c`:

**USER CODE PD** – debounce time:
```c
#define DEBOUNCE_MS 30u
```

**USER CODE PV** – speed table and three counters:
```c
static const uint32_t k_toggle_ms[] = { 500u, 250u, 100u };   /* slow, medium, fast */
#define NUM_SPEEDS (sizeof(k_toggle_ms) / sizeof(k_toggle_ms[0]))

volatile uint32_t g_speed_index = 0;
volatile uint32_t g_press_count = 0;
volatile uint32_t g_led_toggles = 0;
```
The counters are *global* (not `static`) and *volatile*, so the debugger and our
SWD script can find and read them while the program runs. They are the
"test points" of this firmware.

**USER CODE 0** – `button_pressed_event()`: returns 1 **once** per press.
A mechanical button doesn't switch cleanly: for a few milliseconds it flickers
between 0 and 1 ("bounce"). Read naively, one press could count as 3–5 presses.
The function only accepts a new level after it has been stable for 30 ms, and
reports only the *released → pressed* edge (1 → 0, because it's active low).

**USER CODE 2 / 3** – the main loop:
```c
uint32_t last_toggle_ms = HAL_GetTick();
while (1)
{
  if (button_pressed_event()) {                 /* 1) input */
    g_press_count++;
    g_speed_index = (g_speed_index + 1u) % NUM_SPEEDS;
  }
  uint32_t now = HAL_GetTick();                 /* 2) output, non-blocking */
  if ((now - last_toggle_ms) >= k_toggle_ms[g_speed_index]) {
    last_toggle_ms = now;
    HAL_GPIO_TogglePin(LD2_GPIO_Port, LD2_Pin);
    g_led_toggles++;
  }
}
```

Why not the classic `HAL_GPIO_TogglePin(); HAL_Delay(500);`? During `HAL_Delay(500)`
the CPU does nothing else, so a short button press is simply missed. Comparing
`HAL_GetTick()` timestamps (the "millis pattern") lets one loop do several jobs.
The `now - last` subtraction also stays correct when the 32-bit tick counter wraps
around after 49.7 days.

## 6. Part D – Build and flash in STM32CubeIDE

1. Start CubeIDE with the workspace `C:\dev\stm32-nucleo-series\workspace`
   (a workspace only stores IDE settings; it is git-ignored).
2. *File → Open Projects from File System…* → Import source
   `C:\dev\stm32-nucleo-series\projects\01_gpio_blinky` → Finish.
   (CubeMX's "Open Project" button in the "Code generated" dialog is meant to do
   this for you. We didn't use it this time.)
3. Select the project, click the **hammer** (Build). The console ends with
   `Build Finished. 0 errors, 0 warnings.`
4. *Run → Run As → STM32 C/C++ Application* → the launch dialog is fine as it is
   (ST-LINK GDB server, SWD) → **OK**. It flashes, resets, and the LED blinks.
   The dialog creates `01_gpio_blinky.launch`. After that, the green **Run** button is enough.
5. CubeIDE offered to **update the ST-LINK firmware** (V2J33M25 on this board).
   We answered **No**: it works as it is. Updating is safe, but it's a
   separate decision.

![CubeIDE build](img/09-cubeide-build.jpg)
![Launch configuration](img/10-launch-config.jpg)

To **debug** instead of run: the bug icon (*Debug As → STM32 C/C++ Application*).
It stops at `main()`. In *Window → Show View → Live Expressions* add
`g_press_count`, `g_speed_index`, `g_led_toggles`, press Resume (F8), and watch them
change as you press B1.

## 7. Part E – The same without the GUI (scripts)

From `C:\dev\stm32-nucleo-series` in PowerShell:

```powershell
.\scripts\build.ps1 01_gpio_blinky
```
```powershell
.\scripts\flash.ps1 01_gpio_blinky
```
```powershell
.\scripts\peek.ps1 01_gpio_blinky g_led_toggles g_press_count g_speed_index -Interval 5
```

- `build.ps1` runs CubeIDE "headless" (same compiler, same settings as the hammer).
- `flash.ps1` uses `STM32_Programmer_CLI -c port=SWD mode=UR -w <elf> -v -rst`
  (connect under reset, write, verify, reset). It works even when the running firmware is stuck.
- `peek.ps1` is described next.

Scripts like these are what a CI server (Jenkins) runs later.

## 8. Part F – How it was verified (the test-engineer part)

You can *see* the LED blink. A test needs numbers. `peek.ps1` connects to the ST-LINK in
**HOTPLUG** mode (no reset, no halt: the firmware keeps running) and reads
memory:

- `GPIOA_ODR` at `0x40020014`, the output data register of port A; bit 5 = LD2.
- `GPIOC_IDR` at `0x40020810`, the input data register of port C; bit 13 = B1.
- The three global counters. Their RAM addresses come from the `.elf` via `arm-none-eabi-nm`.

It reads twice, N seconds apart, and computes the rate:

```
LD2 (PA5)  : off
B1  (PC13) : released
g_led_toggles: 22 -> 30  (+8 in 4 s = 2.00/s)
g_press_count: 0 -> 0
g_speed_index: 0 -> 0
```

The button test, step by step:
1. First check after a few presses: `g_press_count = 9`. That looked like double counting,
   but you had pressed more than twice.
2. Controlled test: one single press → `9 → 10`, `g_speed_index = 1`, rate ≈ 4/s.
   **One press = one count**, so the debounce works.

This is a small hardware-in-the-loop (HIL) check: a stimulus (button), then the
observed outputs (registers and counters) are compared against expected values.

## 9. Things that went wrong or surprised us

| What | Fix |
|------|-----|
| BSP "Human Machine Interface" was on by default and owned LED/button | unticked it, configured pins by hand |
| SYS Debug was **Disable** | set to **Serial Wire** |
| Toolchain defaulted to **EWARM** | changed to **STM32CubeIDE** |
| No STM32F4 firmware package installed | CubeMX downloaded FW_F4 1.28.0 + 1.28.3 patch (~925 MB, one-time) |
| User folder path contains a space | project lives in `C:\dev\...` |
| CubeIDE asked to upgrade ST-LINK firmware | answered No for now |

## 10. Exercises (do these yourself)

1. **Add a 4th speed** (e.g. 50 ms) to `k_toggle_ms`. Nothing else should need to change. Why?
2. **Break the debounce:** set `DEBOUNCE_MS` to `0u`, flash, press B1 ten times, then read
   `g_press_count` with `peek.ps1`. Does it count more than 10? Put it back to 30.
3. **Hold-to-light:** make a copy of the loop where LD2 is simply on while B1 is held
   (`HAL_GPIO_WritePin(..., HAL_GPIO_ReadPin(...) == GPIO_PIN_RESET ? GPIO_PIN_SET : GPIO_PIN_RESET)`).
4. **Long press:** holding B1 for more than 1 s resets to the slow speed.
5. **Prove the USER CODE rule:** add a comment line *outside* any USER CODE block in
   `main.c`, open the `.ioc` in CubeMX, click Generate, and check the comment is gone.
   Then do the same inside a block. It survives.
6. **Debugger:** run *Debug As*, add the three counters to *Live Expressions*, and set a
   breakpoint on `g_press_count++`. It should stop once per press.

**Checkpoint questions**
- Why does the code compare B1 with `GPIO_PIN_RESET` to detect a press?
- What would go wrong if `HAL_Delay(500)` were used in the loop?
- Why must SYS → Debug be "Serial Wire"?
- Where does `HAL_GetTick()` get its value from? (Hint: `stm32f4xx_it.c`.)
- Why are the counters `volatile`?

## 11. Next: Project 02 – UART over the ST-LINK

Enable USART2 (PA2/PA3, 115200 8N1) in the same way, redirect `printf` to it, and
read the messages on COM3 in a terminal. From then on every project can report what it does
in text, which we will need for CAN.
