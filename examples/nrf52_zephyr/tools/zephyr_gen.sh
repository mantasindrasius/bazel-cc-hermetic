#!/bin/sh
# The Zephyr generator of #cortexm n3 (`bazel run //:zephyr_gen`).
#
# Configures Zephyr v4.4.2 for the board once, builds it with its own CMake and
# Ninja — every tool (CMake, Ninja, the CPython and its wheels, the Arm GCC)
# comes from the pinned archives of this workspace, never from the host — and
# exports the configured build into the source tree:
#
#   zephyr_gen.sh ...        export: rewrite zephyr.generated.BUILD and generated/
#   zephyr_gen.sh --check ... regenerate into a temporary directory and diff the
#                            export against the checked-in files
#
# All tool locations arrive as `$(rootpath ...)` arguments: runfiles-root paths
# resolved through the runfiles library, so no repository name is ever
# hardcoded here.

# --- begin runfiles.sh initialization v4 ---
# Copy-pasted from the Bazel POSIX shell runfiles library v4.
set -u; set +e; f=rules_shell/shell/runfiles/runfiles.sh; _rf_p=; _rf_a=
if [ -n "${AWK:-}" ] || [ "${RULES_SHELL_RUNFILES_USE_AWK:-}" != 0 ]; then _rf_a=1; fi
_rf_d() { [ -f "$1/$f" ] && _rf_p="$1/$f"; }
_rf_m() { [ -f "$1" ] || return 1; if [ -n "$_rf_a" ]; then \
  _rf_p=$(${AWK:-awk} -v k="$f " 'index($0,k)==1{print substr($0,length(k)+1);m=1;exit}END{exit !m}' < "$1" 2>/dev/null); case $? in 0) return;; 1) return 1;; esac; fi; \
  while IFS= read -r _rf_l || [ -n "$_rf_l" ]; do \
  case "$_rf_l" in "$f "*) _rf_p="${_rf_l#"$f "}"; return;; esac; done < "$1"; return 1; }
_rf_d "${RUNFILES_DIR:-/dev/null}" || _rf_m "${RUNFILES_MANIFEST_FILE:-/dev/null}" || \
  _rf_d "$0.runfiles" || _rf_m "$0.runfiles_manifest" || _rf_m "$0.exe.runfiles_manifest" || \
  { echo>&2 "ERROR: cannot find $f"; exit 1; }
# shellcheck disable=SC1090
. "$_rf_p" || { echo>&2 "ERROR: cannot source $_rf_p"; exit 1; }; f=; unset -f _rf_d _rf_m; unset _rf_l _rf_p _rf_a; set -e
# --- end runfiles.sh initialization v4 ---

set -eu

usage() {
  echo "usage: zephyr_gen.sh [--check <BUILD> <generated-dir>] [--cmake <f> --ninja <f>]" \
    "[--python <f> --gcc <f> --zephyr <f> --hal-nordic <f> --cmsis6 <f> --cmsis <f>]" \
    "[--app-conf <f> --app-src <f>] --board <board>" >&2
  echo "the tools and trees come from ZEPHYR_GEN_* runfiles anchors when bazel run" \
    "sets them; --flags carry them in --check mode" >&2
  exit 2
}

CHECK=
CMAKE_ANCHOR=${ZEPHYR_GEN_CMAKE:-}
NINJA_ANCHOR=${ZEPHYR_GEN_NINJA:-}
PYTHON_ANCHOR=${ZEPHYR_GEN_PYTHON:-}
GCC_ANCHOR=${ZEPHYR_GEN_GCC:-}
ZEPHYR_ANCHOR=${ZEPHYR_GEN_ZEPHYR:-}
HAL_NORDIC_ANCHOR=${ZEPHYR_GEN_HAL_NORDIC:-}
CMSIS6_ANCHOR=${ZEPHYR_GEN_CMSIS6:-}
CMSIS_ANCHOR=${ZEPHYR_GEN_CMSIS:-}
APP_CONF_ANCHOR=${ZEPHYR_GEN_APP_CONF:-}
APP_SRC_ANCHOR=${ZEPHYR_GEN_APP_SRC:-}
BOARD=${ZEPHYR_GEN_BOARD:-}
EXPECTED_BUILD=
EXPECTED_GENERATED=
while [ $# -gt 0 ]; do
  case $1 in
    --check) CHECK=1; EXPECTED_BUILD=$2; EXPECTED_GENERATED=$3; shift 3 ;;
    --cmake) CMAKE_ANCHOR=$2; shift 2 ;;
    --ninja) NINJA_ANCHOR=$2; shift 2 ;;
    --python) PYTHON_ANCHOR=$2; shift 2 ;;
    --gcc) GCC_ANCHOR=$2; shift 2 ;;
    --zephyr) ZEPHYR_ANCHOR=$2; shift 2 ;;
    --hal-nordic) HAL_NORDIC_ANCHOR=$2; shift 2 ;;
    --cmsis6) CMSIS6_ANCHOR=$2; shift 2 ;;
    --cmsis) CMSIS_ANCHOR=$2; shift 2 ;;
    --app-conf) APP_CONF_ANCHOR=$2; shift 2 ;;
    --app-src) APP_SRC_ANCHOR=$2; shift 2 ;;
    --board) BOARD=$2; shift 2 ;;
    *) usage ;;
  esac
done
[ -n "$CMAKE_ANCHOR" ] && [ -n "$NINJA_ANCHOR" ] && [ -n "$PYTHON_ANCHOR" ] \
  && [ -n "$GCC_ANCHOR" ] && [ -n "$ZEPHYR_ANCHOR" ] && [ -n "$HAL_NORDIC_ANCHOR" ] \
  && [ -n "$CMSIS6_ANCHOR" ] && [ -n "$CMSIS_ANCHOR" ] && [ -n "$APP_CONF_ANCHOR" ] \
  && [ -n "$APP_SRC_ANCHOR" ] && [ -n "$BOARD" ] || usage

die() { echo "zephyr_gen: $1" >&2; exit 1; }

# An anchor argument is a runfiles key (`repo/path`); rlocation resolves it in
# both the directory and the manifest layouts.
anchor() {
  rlocation "$1" || die "anchor not found in runfiles: $1"
}

# The directory that holds an anchor file, resolved through any symlink (the
# bazel run manifest mode symlinks source files into the runfiles tree).
anchor_dir() {
  cd "$(dirname "$(anchor "$1")")" && pwd -P
}

CMAKE=$(anchor "$CMAKE_ANCHOR")
NINJA=$(anchor "$NINJA_ANCHOR")
PYTHON=$(anchor "$PYTHON_ANCHOR")
GCC=$(anchor "$GCC_ANCHOR")
GCC_DIR=$(dirname "$GCC")
PYTHON_DIR=$(dirname "$PYTHON")
ZEPHYR_DIR=$(anchor_dir "$ZEPHYR_ANCHOR")
# The west modules keep their metadata in a `zephyr/` subdirectory: the module
# root ZEPHYR_MODULES wants is its parent. The module NAME Zephyr derives is
# the module directory's basename, and it is what the in-tree module
# extensions (`<zephyr>/modules/<name>/`) are looked up by — so the modules are
# exposed under their proper names through symlinks in the work tree, never
# under the cache path their archives were unpacked to.
HAL_NORDIC_DIR=$(dirname "$(anchor_dir "$HAL_NORDIC_ANCHOR")")
CMSIS6_DIR=$(dirname "$(anchor_dir "$CMSIS6_ANCHOR")")
CMSIS_DIR=$(dirname "$(anchor_dir "$CMSIS_ANCHOR")")
APP_CONF=$(anchor "$APP_CONF_ANCHOR")
APP_SRC=$(anchor "$APP_SRC_ANCHOR")
if [ -n "${ZEPHYR_GEN_DEBUG:-}" ]; then
  echo "DEBUG cmake=$CMAKE ninja=$NINJA python=$PYTHON gcc=$GCC zephyr=$ZEPHYR_DIR" >&2
  echo "DEBUG hal=$HAL_NORDIC_DIR cmsis6=$CMSIS6_DIR cmsis=$CMSIS_DIR conf=$APP_CONF src=$APP_SRC" >&2
fi

[ -x "$CMAKE" ] || die "cmake not executable at $CMAKE"
[ -x "$NINJA" ] || die "ninja not executable at $NINJA"
[ -x "$PYTHON" ] || die "python not executable at $PYTHON"
[ -x "$GCC" ] || die "arm-none-eabi-gcc not executable at $GCC"
[ -f "$ZEPHYR_DIR/CMakeLists.txt" ] || die "zephyr tree not found at $ZEPHYR_DIR"
[ -f "$HAL_NORDIC_DIR/zephyr/module.yml" ] || die "hal_nordic module not found at $HAL_NORDIC_DIR"
[ -f "$CMSIS6_DIR/zephyr/module.yml" ] || die "cmsis_6 module not found at $CMSIS6_DIR"
[ -f "$CMSIS_DIR/zephyr/module.yml" ] || die "cmsis module not found at $CMSIS_DIR"

# Where the export lands. The default (bazel run) writes into the example's
# source tree; --check regenerates into temporary directories instead.
if [ -n "$CHECK" ]; then
  OUT_DIR="${TEST_TMPDIR:-${TMPDIR:-/tmp}}/zephyr_gen_check"
  rm -rf "$OUT_DIR"
  mkdir -p "$OUT_DIR"
  OUT_BUILD="$OUT_DIR/zephyr.generated.BUILD"
  OUT_GENERATED="$OUT_DIR/generated"
else
  case ${BUILD_WORKSPACE_DIRECTORY:-} in
    "") die "run me with bazel run //:zephyr_gen (no BUILD_WORKSPACE_DIRECTORY)" ;;
    *) SOURCE_DIR=$(cd "$(dirname "$(dirname "$APP_CONF")")" && pwd -P) ;;
  esac
  OUT_BUILD="$SOURCE_DIR/zephyr.generated.BUILD"
  OUT_GENERATED="$SOURCE_DIR/generated"
fi

# The configure-and-build tree: a Zephyr build directory under the workspace's
# gitignored tmp/ (or a test temp dir). A Kconfig or prj.conf change makes the
# export stale; the up-to-date test re-runs all of this and diffs.
WORK_DIR="${ZEPHYR_GEN_WORK_DIR:-${TEST_TMPDIR:-${TMPDIR:-/tmp}}/zephyr_gen_work}"
BUILD_DIR="$WORK_DIR/build"
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR/app/src" "$BUILD_DIR"

# The application: the example's main.c (at its runfiles location, so the
# exporter can map the compile command back to the checked-in file) and the
# copied prj.conf, with the CMakeLists the generator synthesizes (the
# samples/hello_world shape).
APP_DIR="$WORK_DIR/app"
mkdir -p "$APP_DIR"
cp "$APP_CONF" "$APP_DIR/prj.conf"
cat > "$APP_DIR/CMakeLists.txt" <<EOF
# Generated by zephyr_gen from the example's app/: the samples/hello_world
# shape, pointing at the runfiles main.c and the copied prj.conf.
cmake_minimum_required(VERSION 3.20.0)
find_package(Zephyr REQUIRED HINTS \$ENV{ZEPHYR_BASE})
project(hello_world)

target_sources(app PRIVATE $APP_SRC)
EOF

# Only the pinned tools and the workspace's own tmp are on the PATH: nothing
# here may fall back to a host tool. The compiler is invoked through its
# absolute archive path; its driver finds its own internals relative to the
# binary, so the relocated archive behaves like the registered toolchain's.
PATH="$(dirname "$CMAKE"):$(dirname "$PYTHON"):$GCC_DIR:$(dirname "$NINJA"):/usr/bin:/bin"
export PATH
export ZEPHYR_BASE="$ZEPHYR_DIR"
mkdir -p "$WORK_DIR/modules"
ln -sfn "$HAL_NORDIC_DIR" "$WORK_DIR/modules/hal_nordic"
ln -sfn "$CMSIS6_DIR" "$WORK_DIR/modules/cmsis_6"
ln -sfn "$CMSIS_DIR" "$WORK_DIR/modules/cmsis"
export ZEPHYR_MODULES="$WORK_DIR/modules/hal_nordic;$WORK_DIR/modules/cmsis_6;$WORK_DIR/modules/cmsis"
export PYTHONPATH="$PYTHON_DIR/../site-packages"
export PYTHONDONTWRITEBYTECODE=1
unset CC CXX CFLAGS CXXFLAGS LDFLAGS || true

echo "zephyr_gen: configuring Zephyr for $BOARD with $CMAKE"
"$CMAKE" -B "$BUILD_DIR" -S "$APP_DIR" \
  -G Ninja \
  -DBOARD="$BOARD" \
  -DZEPHYR_TOOLCHAIN_VARIANT=cross-compile \
  -DCROSS_COMPILE="$GCC_DIR/arm-none-eabi-" \
  -DPython3_EXECUTABLE="$PYTHON" \
  -DPYTHON_EXECUTABLE="$PYTHON" \
  -DCMAKE_MAKE_PROGRAM="$NINJA" \
  -DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
  > "$WORK_DIR/configure.log" 2>&1 || {
    tail -n 40 "$WORK_DIR/configure.log" >&2
    die "cmake configure failed (full log: $WORK_DIR/configure.log)"
  }
echo "zephyr_gen: configure ok"

echo "zephyr_gen: building with $(basename "$NINJA")"
(cd "$BUILD_DIR" && "$NINJA" -v) > "$WORK_DIR/build.log" 2>&1 || {
  tail -n 60 "$WORK_DIR/build.log" >&2
  die "ninja build failed (full log: $WORK_DIR/build.log)"
}
echo "zephyr_gen: build ok"

# The exporter: compile commands and the ninja link -> zephyr.generated.BUILD,
# the generated headers and the linker script -> generated/, the app's compile
# flags -> generated/app_flags.bzl.
EXPORTER=$(rlocation "example_nrf52_zephyr/tools/zephyr_export.py") \
  || die "zephyr_export.py not found in runfiles"
"$PYTHON" "$EXPORTER" \
  --build-dir "$BUILD_DIR" \
  --zephyr-dir "$ZEPHYR_DIR" \
  --module "hal_nordic=$HAL_NORDIC_DIR" \
  --module "cmsis_6=$CMSIS6_DIR" \
  --module "cmsis=$CMSIS_DIR" \
  --repo-marker "zephyr=$(basename "$(dirname "$(anchor "$ZEPHYR_ANCHOR")")")" \
  --repo-marker "module:hal_nordic=$(basename "$(dirname "$(dirname "$(anchor "$HAL_NORDIC_ANCHOR")")")")" \
  --repo-marker "module:cmsis_6=$(basename "$(dirname "$(dirname "$(anchor "$CMSIS6_ANCHOR")")")")" \
  --repo-marker "module:cmsis=$(basename "$(dirname "$(dirname "$(anchor "$CMSIS_ANCHOR")")")")" \
  --repo-marker "gcc=$(basename "$(dirname "$(dirname "$GCC")")")" \
  --gcc-dir "$(dirname "$(dirname "$GCC")")" \
  --app-dir "$(dirname "$APP_CONF")" \
  --app-source "$APP_SRC" \
  --out-build "$OUT_BUILD" \
  --out-generated "$OUT_GENERATED"

if [ -n "$CHECK" ]; then
  diff -u "$(anchor "$EXPECTED_BUILD")" "$OUT_BUILD" || die "zephyr.generated.BUILD is out of date; run bazel run //:zephyr_gen"
  diff -ru "$(dirname "$(anchor "$EXPECTED_GENERATED")")" "$OUT_GENERATED" || die "generated/ is out of date; run bazel run //:zephyr_gen"
  echo "ok: the checked-in Zephyr export is up to date"
else
  echo "zephyr_gen: wrote $OUT_BUILD and $OUT_GENERATED"
fi
