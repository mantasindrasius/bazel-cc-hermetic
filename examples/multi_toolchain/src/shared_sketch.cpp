#include <Arduino.h>

#include "lib/shared.h"

// The same //lib:shared as the host, aarch64 and WASI builds, here in an ESP32 sketch.
void setup() {
  Serial.begin(115200);
  Serial.println(shared::report("esp32").c_str());
}

void loop() { delay(1000); }
