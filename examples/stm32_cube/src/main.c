// RED STUB (#cortexm n1): green replaces this with the LL setup of USART1 (PA9/PA10, AF7,
// 115200 8N1 on the reset HSI clock — no PLL: QEMU's STM32F405 has no RCC model) and prints
//   "stm32_cube: hello from STM32F411 (CMSIS + LL)\r\n"
// then loops. Until then the firmware links and prints nothing, so the UART tests fail.
#include "stm32f4xx.h"
#include "stm32f4xx_ll_usart.h"

int main(void) {
  for (;;) {
  }
}
