// STM32F411 firmware: prints one line on USART1 (PA9, AF7, 115200 8N1) and idles.
// The firmware stays on the reset clock (HSI 16 MHz, no PLL): QEMU's STM32F405
// machine has no RCC model, so a configured clock tree would not survive the
// emulator run. LL_USART_Init reads the prescalers from RCC->CFGR, whose reset
// state makes USART1's PCLK2 = HSI on both emulators and on hardware.
#include "stm32f4xx.h"
#include "stm32f4xx_ll_bus.h"
#include "stm32f4xx_ll_gpio.h"
#include "stm32f4xx_ll_usart.h"

static const char line[] = "stm32_cube: hello from STM32F411 (CMSIS + LL)\r\n";

static void usart1_init(void) {
  LL_APB2_GRP1_EnableClock(LL_APB2_GRP1_PERIPH_USART1);
  LL_AHB1_GRP1_EnableClock(LL_AHB1_GRP1_PERIPH_GPIOA);

  // PA9 = USART1_TX, alternate function 7 (AF7).
  LL_GPIO_SetPinMode(GPIOA, LL_GPIO_PIN_9, LL_GPIO_MODE_ALTERNATE);
  LL_GPIO_SetPinOutputType(GPIOA, LL_GPIO_PIN_9, LL_GPIO_OUTPUT_PUSHPULL);
  LL_GPIO_SetPinSpeed(GPIOA, LL_GPIO_PIN_9, LL_GPIO_SPEED_FREQ_HIGH);
  LL_GPIO_SetAFPin_8_15(GPIOA, LL_GPIO_PIN_9, LL_GPIO_AF_7);

  LL_USART_InitTypeDef init = {0};
  init.BaudRate = 115200;
  init.DataWidth = LL_USART_DATAWIDTH_8B;
  init.StopBits = LL_USART_STOPBITS_1;
  init.Parity = LL_USART_PARITY_NONE;
  init.TransferDirection = LL_USART_DIRECTION_TX;
  init.HardwareFlowControl = LL_USART_HWCONTROL_NONE;
  init.OverSampling = LL_USART_OVERSAMPLING_16;
  LL_USART_Init(USART1, &init);
  LL_USART_ConfigAsyncMode(USART1);
  LL_USART_Enable(USART1);
}

int main(void) {
  usart1_init();
  for (const char *p = line; *p != '\0'; ++p) {
    while (!LL_USART_IsActiveFlag_TXE(USART1)) {
    }
    LL_USART_TransmitData8(USART1, (uint8_t)*p);
  }
  while (!LL_USART_IsActiveFlag_TC(USART1)) {
  }
  for (;;) {
  }
}
