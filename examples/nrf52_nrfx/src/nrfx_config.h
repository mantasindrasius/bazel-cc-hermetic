// The application's nrfx configuration: the nRF52840 defaults with the UARTE driver
// enabled. Values set here win over the device template's #ifndef defaults, which
// include this header last.
#ifndef NRFX_CONFIG_H__
#define NRFX_CONFIG_H__

#define NRFX_UARTE_ENABLED 1

#include "nrfx_config_nrf52840.h"

#endif
