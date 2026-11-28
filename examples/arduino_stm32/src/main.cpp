// The STM32duino sketch: prints a line on Serial (USART2 on the Nucleo-F411RE), then blinks.
#include <Arduino.h>

void setup() {
  Serial.begin(115200);
  Serial.println("arduino_stm32: hello from Nucleo-F411RE");
  pinMode(LED_BUILTIN, OUTPUT);
}

void loop() {
  digitalWrite(LED_BUILTIN, !digitalRead(LED_BUILTIN));
  delay(500);
}
