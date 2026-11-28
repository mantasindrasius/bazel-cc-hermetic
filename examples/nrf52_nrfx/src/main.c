// nRF52840 firmware: prints one line on UARTE0 (P0.06 TX, 115200 8N1) with the nrfx
// UARTE driver, then idles. The line lives in Data RAM, not flash: UARTE is an
// EasyDMA peripheral and can only transfer from RAM, so a const buffer would make
// nrfx_uarte_tx fail instead of transmit.
#include <stddef.h>

// nrfx.h pulls in the glue, the common driver infrastructure (NRFX_CHECK) and the
// MDK/CMSIS core; nrfx_errors.h then defines NRFX_SUCCESS and the -E* error codes.
#include "nrf.h"
#include "nrfx.h"
#include "nrfx_errors.h"
#include "nrfx_uarte.h"

static char line[] = "nrf52_nrfx: hello from nRF52840 (nrfx + MDK)\r\n";

static nrfx_uarte_t uarte0 = NRFX_UARTE_INSTANCE(NRF_UARTE0);

int main(void) {
  // P0.06 is the nRF52840 DK's default TX pin; no receiver. With no event handler
  // the driver runs in blocking mode, so nrfx_uarte_tx returns after the line is out.
  nrfx_uarte_config_t config =
      NRFX_UARTE_DEFAULT_CONFIG(6, NRF_UARTE_PSEL_DISCONNECTED);
  // nrfx 4's drivers return errno-style ints: 0 on success, -Exxx on failure.
  if (nrfx_uarte_init(&uarte0, &config, NULL) != 0) {
    for (;;) {
    }
  }

  (void)nrfx_uarte_tx(&uarte0, (uint8_t const *)line, sizeof(line) - 1, 0);

  for (;;) {
  }
}
