load("@rules_cc//cc:cc_library.bzl", "cc_library")

# The LL drivers the firmware uses (no HAL: USE_HAL_DRIVER stays undefined, so no hal_conf.h).
cc_library(
    name = "ll",
    srcs = [
        "Src/stm32f4xx_ll_gpio.c",
        "Src/stm32f4xx_ll_rcc.c",
        "Src/stm32f4xx_ll_usart.c",
        "Src/stm32f4xx_ll_utils.c",
    ],
    hdrs = glob(["Inc/*.h"]),
    defines = ["USE_FULL_LL_DRIVER"],
    includes = ["Inc"],
    visibility = ["//visibility:public"],
    deps = ["@cmsis_device_f4//:stm32f411xe"],
)
