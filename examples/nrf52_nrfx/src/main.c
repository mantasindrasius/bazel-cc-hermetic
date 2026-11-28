// RED STUB (#cortexm n2): green replaces this with an nrfx_uarte setup of UARTE0 (blocking TX,
// 115200) that prints
//   "nrf52_nrfx: hello from nRF52840 (nrfx + MDK)\r\n"
// then loops. Until then the firmware links and prints nothing, so the Renode test fails.
#include "nrf.h"

int main(void) {
  for (;;) {
  }
}
