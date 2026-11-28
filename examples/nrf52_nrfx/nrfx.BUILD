load("@rules_cc//cc:cc_library.bzl", "cc_library")

MDK = "bsp/stable/mdk"

# One linker script: the nRF52840 memory map with the MDK's nrf_common.ld spliced in where it
# says INCLUDE "nrf_common.ld" (ld would look for it in the working directory or a -L path).
genrule(
    name = "nrf52840_ld",
    srcs = [
        MDK + "/nrf52/nrf52840/nrf52840_xxaa.ld",
        MDK + "/common/nrf_common.ld",
    ],
    outs = ["nrf52840_xxaa_merged.ld"],
    cmd = "sed -e '/INCLUDE \"nrf_common.ld\"/{r $(location " + MDK + "/common/nrf_common.ld)' -e 'd' -e '}' $(location " + MDK + "/nrf52/nrf52840/nrf52840_xxaa.ld) > $@",
    visibility = ["//visibility:public"],
)

# The nRF52840 MDK: device headers, the GCC startup (vector table) and the system file.
cc_library(
    name = "mdk",
    srcs = [
        MDK + "/nrf52/nrf52840/gcc_startup_nrf52840.S",
        MDK + "/nrf52/nrf52840/system_nrf52840.c",
    ],
    hdrs = glob([
        MDK + "/*.h",
        MDK + "/common/*.h",
        MDK + "/nrf52/*.h",
        MDK + "/nrf52/nrf52840/*.h",
    ]),
    # system_nrf52840.c includes ../system_nrf52.c.
    textual_hdrs = [MDK + "/nrf52/system_nrf52.c"],
    defines = ["NRF52840_XXAA"],
    includes = [
        MDK,
        MDK + "/common",
        MDK + "/nrf52/nrf52840",
    ],
    visibility = ["//visibility:public"],
    deps = ["@cmsis_6//:core"],
    alwayslink = True,
)

# The UARTE driver and what it needs. The application provides nrfx_config.h (deps = [:config]).
cc_library(
    name = "uarte",
    srcs = ["drivers/src/nrfx_uarte.c"],
    hdrs = ["nrfx.h"] + glob([
        "drivers/*.h",
        "drivers/include/*.h",
        "hal/*.h",
        "haly/*.h",
        "helpers/*.h",
        "bsp/stable/*.h",
        "bsp/stable/soc/**/*.h",
        "bsp/stable/templates/*.h",
        "templates/*.h",
    ]),
    includes = [
        ".",
        "bsp/stable",
        "bsp/stable/soc",
        "bsp/stable/templates",
        "drivers",
        "drivers/include",
        "hal",
        "haly",
        "helpers",
        "templates",
    ],
    visibility = ["//visibility:public"],
    deps = [
        ":mdk",
        "@@//:nrfx_config",
    ],
)
