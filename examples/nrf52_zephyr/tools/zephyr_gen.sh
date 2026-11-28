#!/bin/sh
# RED STUB (#cortexm n3). Green implements the generator:
#   zephyr_gen.sh          configure Zephyr v4.4.2 for nrf52840dk/nrf52840 with app/prj.conf using
#                          hermetic cmake, ninja, Python and the xPack gcc; export the compile
#                          commands into zephyr.generated.BUILD and the generated headers into
#                          generated/ (relative to BUILD_WORKING_DIRECTORY under `bazel run`)
#   zephyr_gen.sh --check  regenerate into a temporary directory and diff with the checked-in files
echo "zephyr_gen: not implemented" >&2
exit 1
