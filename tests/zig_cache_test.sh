#!/bin/sh
# Which cache folder the zig family's launchers give zig. Concurrent zig processes that run from
# different copies of zig deadlock on the file locks of a shared cache; processes of one copy do not.
# A scratch workspace declares two archives with the same stand-in `zig`, which prints its cache folders.
#
#   copies: the launchers of two archives use different cache folders under TMPDIR.
#   tools:  every tool of one archive uses the same folder, so the libc++ zig builds is reused.
#   links:  a launcher started through symlinks, as in a sandbox, uses the same folder.
#
# Usage: tests/zig_cache_test.sh
# Env:   BAZEL (default: bazel), BAZEL_STARTUP_OPTS (e.g. --nohome_rc).
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
bazel=${BAZEL:-bazel}
startup=${BAZEL_STARTUP_OPTS:-}
work=$(mktemp -d "${TMPDIR:-/tmp}/zig_cache_test.XXXXXX")
trap 'cd /; (cd "$work/ws" 2>/dev/null && $bazel $startup clean --expunge >/dev/null 2>&1); rm -rf "$work"' EXIT

mkdir -p "$work/src/fx/lib" "$work/ws" "$work/sandbox"
cat > "$work/src/fx/zig" <<'ZIG'
#!/bin/sh
echo "$ZIG_LOCAL_CACHE_DIR $ZIG_GLOBAL_CACHE_DIR"
ZIG
chmod +x "$work/src/fx/zig"
(cd "$work/src" && tar -czf "$work/fx.tar.gz" fx)
if command -v sha256sum >/dev/null 2>&1; then
  sha=$(sha256sum "$work/fx.tar.gz" | cut -d' ' -f1)
else
  sha=$(shasum -a 256 "$work/fx.tar.gz" | cut -d' ' -f1)
fi

cp "$root/.bazelversion" "$work/ws/.bazelversion"
: > "$work/ws/BUILD.bazel"
cat > "$work/ws/MODULE.bazel" <<MOD
module(name = "zig_cache_test")

bazel_dep(name = "bazel_cc_hermetic", version = "0.0.0")
local_path_override(module_name = "bazel_cc_hermetic", path = "$root")

cc = use_extension("@bazel_cc_hermetic//cc:extensions.bzl", "cc")
cc.archive(name = "one", sha256 = "$sha", strip_prefix = "fx", urls = ["file://$work/fx.tar.gz"])
cc.archive(name = "two", sha256 = "$sha", strip_prefix = "fx", urls = ["file://$work/fx.tar.gz"])
cc.compiler(name = "one", archive = "one", family = "zig")
cc.compiler(name = "two", archive = "two", family = "zig")
use_repo(cc, "cc_toolchains")
MOD

cd "$work/ws"
# shellcheck disable=SC2086
if ! out=$($bazel $startup query '@@bazel_cc_hermetic++cc+cc_archive_one_any//:all + @@bazel_cc_hermetic++cc+cc_archive_two_any//:all' 2>&1); then
  echo "FAIL the archives do not load:"; printf '%s\n' "$out" | tail -5; exit 1
fi
# shellcheck disable=SC2086
external=$($bazel $startup info output_base 2>/dev/null)/external
one="$external/bazel_cc_hermetic++cc+cc_archive_one_any"
two="$external/bazel_cc_hermetic++cc+cc_archive_two_any"

failed=""
fail() { echo "FAIL $1: $2"; failed="$failed $1"; }
export TMPDIR="$work/tmp dir"

one_cc=$("$one/one-cc")
two_cc=$("$two/two-cc")
case $one_cc in
  "$TMPDIR/zig-cache/"?*" $TMPDIR/zig-cache/"?*)
    if [ "$one_cc" != "$two_cc" ]; then
      echo "ok   copies: each copy of zig has its own cache"
    else
      fail copies "two copies of zig share '$one_cc'"
    fi ;;
  *) fail copies "expected folders below '$TMPDIR/zig-cache/', got '$one_cc'" ;;
esac

if [ "$one_cc" = "$("$one/one-cxx")" ] && [ "$one_cc" = "$("$one/one-ar")" ]; then
  echo "ok   tools: cc, c++ and ar of one copy share its cache"
else
  fail tools "cc uses '$one_cc', c++ '$("$one/one-cxx")', ar '$("$one/one-ar")'"
fi

ln -s "$one/one-cc" "$one/zig" "$one/lib" "$work/sandbox/"
if [ "$one_cc" = "$("$work/sandbox/one-cc")" ]; then
  echo "ok   links: symlinks to the same copy use its cache"
else
  fail links "expected '$one_cc', got '$("$work/sandbox/one-cc")'"
fi

[ -z "$failed" ] || { echo "zig cache cases failed:$failed"; exit 1; }
echo "all zig cache cases pass"
