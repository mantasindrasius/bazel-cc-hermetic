# cc.target sysroot_framework_dirs: Darwin framework includes resolve from a sysroot

**Date:** 2026-11-29
**Type:** Feature
**Files:** `cc/extensions.bzl`, `cc/private/hub_repo.bzl`, `tests/sysroot_framework_dirs_test.sh`, `tests/fixtures/sysroot_framework_dirs_without_sysroot/`, `.github/workflows/ci.yml`, `docs/features/toolchains.md`

`cc.target` gains `sysroot_framework_dirs`: framework directories relative to the root of the
target's `sysroot` archive. Each entry is passed as `-iframework <dir>` on compile actions (the
framework counterpart of `-isystem`) and `-F <dir>` on link actions, so
`#include <CoreFoundation/CFTimeZone.h>` resolves to `CoreFoundation.framework/Headers/CFTimeZone.h`
from a macOS SDK sysroot — issue #45, where c-ares and abseil cctz pulled in by grpc fail on
`aarch64-macos` zig targets without it. Setting the attribute without `sysroot` fails at module
resolution alongside the other sysroot-relative directory attributes
(`sets sysroot_framework_dirs but declares no sysroot`).

Covered by `tests/sysroot_framework_dirs_test.sh` (a scratch sysroot tarball carrying
`Foo.framework/Headers/foo.h`, built against with the zig 0.17.1 toolchain: the binary compiles
and the link arguments carry `-F …/System/Library/Frameworks`) and the fixture
`sysroot_framework_dirs_without_sysroot`; the root CI job runs the new test.
