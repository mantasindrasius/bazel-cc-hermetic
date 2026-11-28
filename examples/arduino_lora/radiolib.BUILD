# RadioLib 8.0.0 — one archive, two builds.
load("@bazel_cc_hermetic//arduino:defs.bzl", "arduino_library")
load("@rules_cc//cc:cc_library.bzl", "cc_library")

package(default_visibility = ["//visibility:public"])

# For the ESP32 sketch: the Arduino library layout (src/), compiled against the core.
arduino_library(
    name = "radiolib",
    deps = ["@esp32_core//:core"],
)

# For the host toolchain: RadioLib's generic (non-Arduino) build — no ARDUINO define, so
# BuildOpt.h selects the "Generic" platform and the caller supplies a RadioLibHal.
# TODO(pr-6): compile the library sources (src/**/*.cpp). Until then the headers are all
# there is, so anything that uses RadioLib fails to link.
cc_library(
    name = "radiolib_host",
    hdrs = glob(["src/**/*.h"]),
    includes = ["src"],
)
