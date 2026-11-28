load("@rules_cc//cc:cc_library.bzl", "cc_library")

# The STM32F411xE device: register header, system file and the GCC startup (vector table).
cc_library(
    name = "stm32f411xe",
    srcs = [
        "Source/Templates/gcc/startup_stm32f411xe.s",
        "Source/Templates/system_stm32f4xx.c",
    ],
    hdrs = glob(["Include/*.h"]),
    defines = ["STM32F411xE"],
    includes = ["Include"],
    visibility = ["//visibility:public"],
    deps = ["@cmsis_6//:core"],
    alwayslink = True,
)
