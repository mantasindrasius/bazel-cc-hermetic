// The STM32duino sketch: prints a line on Serial (USART2 on the Nucleo-F411RE), then blinks.
#include <Arduino.h>

// The board's SystemClock_Config (weak, in the variant) starts the 8 MHz HSE-BYPASS and
// the PLL for 100 MHz and waits on the RCC ready flags. The emulators this example runs
// on cannot see that clock tree come up: QEMU's STM32F405 machine has no RCC model (its
// registers read 0, so HSERDY never sets), so the firmware stays on the reset clock —
// HSI 16 MHz, the SYSCLK the CMSIS reset value reports — exactly like the native
// stm32_cube example does. On both emulators and on hardware the USART prescalers read
// from RCC's reset state then give PCLK1 = HSI, and Serial.begin computes its divider
// from that, so the UART line is the same everywhere.
extern "C" void SystemClock_Config(void) {}

void setup() {
  Serial.begin(115200);
  Serial.println("arduino_stm32: hello from Nucleo-F411RE");
  pinMode(LED_BUILTIN, OUTPUT);
}

void loop() {
  digitalWrite(LED_BUILTIN, !digitalRead(LED_BUILTIN));
  delay(500);
}
