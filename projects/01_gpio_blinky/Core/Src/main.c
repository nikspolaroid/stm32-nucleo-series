/* USER CODE BEGIN Header */
/**
  ******************************************************************************
  * @file           : main.c
  * @brief          : Main program body
  ******************************************************************************
  * @attention
  *
  * Copyright (c) 2026 STMicroelectronics.
  * All rights reserved.
  *
  * This software is licensed under terms that can be found in the LICENSE file
  * in the root directory of this software component.
  * If no LICENSE file comes with this software, it is provided AS-IS.
  *
  ******************************************************************************
  */
/* USER CODE END Header */
/* Includes ------------------------------------------------------------------*/
#include "main.h"
#include "gpio.h"

/* Private includes ----------------------------------------------------------*/
/* USER CODE BEGIN Includes */

/* USER CODE END Includes */

/* Private typedef -----------------------------------------------------------*/
/* USER CODE BEGIN PTD */

/* USER CODE END PTD */

/* Private define ------------------------------------------------------------*/
/* USER CODE BEGIN PD */
#define DEBOUNCE_MS 30u   /* a button contact bounces for a few ms; wait this long for it to settle */
/* USER CODE END PD */

/* Private macro -------------------------------------------------------------*/
/* USER CODE BEGIN PM */

/* USER CODE END PM */

/* Private variables ---------------------------------------------------------*/

/* USER CODE BEGIN PV */
/* Time between two LED toggles, one entry per speed. Each press of B1 moves to the next. */
static const uint32_t k_toggle_ms[] = { 500u, 250u, 100u };   /* slow, medium, fast */
#define NUM_SPEEDS (sizeof(k_toggle_ms) / sizeof(k_toggle_ms[0]))

/* Globals (not static) so you can watch them live in the CubeIDE debugger
   (Live Expressions) or read them with scripts/peek.ps1 while the board runs. */
volatile uint32_t g_speed_index = 0;   /* which entry of k_toggle_ms is in use */
volatile uint32_t g_press_count = 0;   /* how many debounced presses of B1 */
volatile uint32_t g_led_toggles = 0;   /* how many times LD2 changed state */
/* USER CODE END PV */

/* Private function prototypes -----------------------------------------------*/
void SystemClock_Config(void);
/* USER CODE BEGIN PFP */

/* USER CODE END PFP */

/* Private user code ---------------------------------------------------------*/
/* USER CODE BEGIN 0 */
/**
  * @brief  Returns 1 exactly once per button press, 0 otherwise.
  *
  * B1 is "active low": the Nucleo board has a pull-up resistor on PC13, so the
  * pin reads 1 (GPIO_PIN_SET) when released and 0 (GPIO_PIN_RESET) when pressed.
  * A mechanical contact bounces (flickers 0/1) for a few ms, so we only accept
  * a new level after it has stayed the same for DEBOUNCE_MS.
  * Call it often (every loop pass); it never blocks.
  */
static uint8_t button_pressed_event(void)
{
  static GPIO_PinState stable = GPIO_PIN_SET;   /* last accepted level: released */
  static GPIO_PinState last_raw = GPIO_PIN_SET; /* last level we read */
  static uint32_t last_change_ms = 0;           /* when the raw level last changed */

  GPIO_PinState raw = HAL_GPIO_ReadPin(B1_GPIO_Port, B1_Pin);
  uint32_t now = HAL_GetTick();

  if (raw != last_raw)            /* level changed (maybe bounce): restart the timer */
  {
    last_raw = raw;
    last_change_ms = now;
  }

  if ((now - last_change_ms) >= DEBOUNCE_MS && raw != stable)
  {
    stable = raw;                 /* the new level held long enough: accept it */
    if (stable == GPIO_PIN_RESET) /* released -> pressed edge */
    {
      return 1u;
    }
  }
  return 0u;
}
/* USER CODE END 0 */

/**
  * @brief  The application entry point.
  * @retval int
  */
int main(void)
{

  /* USER CODE BEGIN 1 */

  /* USER CODE END 1 */

  /* MCU Configuration--------------------------------------------------------*/

  /* Reset of all peripherals, Initializes the Flash interface and the Systick. */
  HAL_Init();

  /* USER CODE BEGIN Init */

  /* USER CODE END Init */

  /* Configure the system clock */
  SystemClock_Config();

  /* USER CODE BEGIN SysInit */

  /* USER CODE END SysInit */

  /* Initialize all configured peripherals */
  MX_GPIO_Init();
  /* USER CODE BEGIN 2 */
  uint32_t last_toggle_ms = HAL_GetTick();   /* HAL_GetTick() = ms since reset (SysTick) */
  /* USER CODE END 2 */

  /* Infinite loop */
  /* USER CODE BEGIN WHILE */
  while (1)
  {
    /* USER CODE END WHILE */

    /* USER CODE BEGIN 3 */
    /* 1) Input: did the user press B1? Then go to the next blink speed. */
    if (button_pressed_event())
    {
      g_press_count++;
      g_speed_index = (g_speed_index + 1u) % NUM_SPEEDS;
    }

    /* 2) Output: toggle LD2 when its time has come.
          No HAL_Delay() here: the loop never waits, so the button is read
          every pass and a press is never missed. */
    uint32_t now = HAL_GetTick();
    if ((now - last_toggle_ms) >= k_toggle_ms[g_speed_index])
    {
      last_toggle_ms = now;
      HAL_GPIO_TogglePin(LD2_GPIO_Port, LD2_Pin);
      g_led_toggles++;
    }
  }
  /* USER CODE END 3 */
}

/**
  * @brief System Clock Configuration
  * @retval None
  */
void SystemClock_Config(void)
{
  RCC_OscInitTypeDef RCC_OscInitStruct = {0};
  RCC_ClkInitTypeDef RCC_ClkInitStruct = {0};

  /** Configure the main internal regulator output voltage
  */
  __HAL_RCC_PWR_CLK_ENABLE();
  __HAL_PWR_VOLTAGESCALING_CONFIG(PWR_REGULATOR_VOLTAGE_SCALE3);

  /** Initializes the RCC Oscillators according to the specified parameters
  * in the RCC_OscInitTypeDef structure.
  */
  RCC_OscInitStruct.OscillatorType = RCC_OSCILLATORTYPE_HSI;
  RCC_OscInitStruct.HSIState = RCC_HSI_ON;
  RCC_OscInitStruct.HSICalibrationValue = RCC_HSICALIBRATION_DEFAULT;
  RCC_OscInitStruct.PLL.PLLState = RCC_PLL_ON;
  RCC_OscInitStruct.PLL.PLLSource = RCC_PLLSOURCE_HSI;
  RCC_OscInitStruct.PLL.PLLM = 16;
  RCC_OscInitStruct.PLL.PLLN = 336;
  RCC_OscInitStruct.PLL.PLLP = RCC_PLLP_DIV4;
  RCC_OscInitStruct.PLL.PLLQ = 2;
  RCC_OscInitStruct.PLL.PLLR = 2;
  if (HAL_RCC_OscConfig(&RCC_OscInitStruct) != HAL_OK)
  {
    Error_Handler();
  }

  /** Initializes the CPU, AHB and APB buses clocks
  */
  RCC_ClkInitStruct.ClockType = RCC_CLOCKTYPE_HCLK|RCC_CLOCKTYPE_SYSCLK
                              |RCC_CLOCKTYPE_PCLK1|RCC_CLOCKTYPE_PCLK2;
  RCC_ClkInitStruct.SYSCLKSource = RCC_SYSCLKSOURCE_PLLCLK;
  RCC_ClkInitStruct.AHBCLKDivider = RCC_SYSCLK_DIV1;
  RCC_ClkInitStruct.APB1CLKDivider = RCC_HCLK_DIV2;
  RCC_ClkInitStruct.APB2CLKDivider = RCC_HCLK_DIV1;

  if (HAL_RCC_ClockConfig(&RCC_ClkInitStruct, FLASH_LATENCY_2) != HAL_OK)
  {
    Error_Handler();
  }
}

/* USER CODE BEGIN 4 */

/* USER CODE END 4 */

/**
  * @brief  This function is executed in case of error occurrence.
  * @retval None
  */
void Error_Handler(void)
{
  /* USER CODE BEGIN Error_Handler_Debug */
  /* User can add his own implementation to report the HAL error return state */
  __disable_irq();
  while (1)
  {
  }
  /* USER CODE END Error_Handler_Debug */
}
#ifdef USE_FULL_ASSERT
/**
  * @brief  Reports the name of the source file and the source line number
  *         where the assert_param error has occurred.
  * @param  file: pointer to the source file name
  * @param  line: assert_param error line source number
  * @retval None
  */
void assert_failed(uint8_t *file, uint32_t line)
{
  /* USER CODE BEGIN 6 */
  /* User can add his own implementation to report the file name and line number,
     ex: printf("Wrong parameters value: file %s on line %d\r\n", file, line) */
  /* USER CODE END 6 */
}
#endif /* USE_FULL_ASSERT */
