# cc.target sysroot_framework_dirs: Darwin framework includes resolve from a sysroot - PRD

**Date**: 2026-11-29
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) - change: `sysroot_framework_dirs` on `cc.target`

## Summary

A macOS SDK used as a `cc.target`'s `sysroot` keeps its framework headers at
`System/Library/Frameworks/<Name>.framework/Headers`. Through `sysroot_include_dirs` (`-isystem`)
`#include <CoreFoundation/CFTimeZone.h>` does not resolve. A new `cc.target` attribute
`sysroot_framework_dirs` names framework directories relative to the sysroot archive; each becomes
`-iframework <dir>` on compile actions and `-F <dir>` on link actions, so framework includes and
`-framework` links resolve the native way.

## Background

Issue #45: c-ares (`<SystemConfiguration/SCNetworkConfiguration.h>`) and abseil cctz
(`<CoreFoundation/CFTimeZone.h>`), pulled in by grpc/protobuf, fail on `aarch64-macos` zig targets
with a `MacOSX11.3.sdk` sysroot. The downstream workaround symlinks `<Name> -> <Name>.framework/Headers`.

## Proposed Changes

### What's Changing

- `cc.target(sysroot_framework_dirs = ["System/Library/Frameworks"])` — compile: `-iframework <dir>` (system framework search, warnings suppressed like `-isystem`); link: `-F <dir>`.
- Setting it without `sysroot` fails like `sysroot_include_dirs` does.

### What's Staying the Same

- `sysroot_include_dirs`, `sysroot_lib_dirs` and targets without the attribute are unchanged; nothing is automatic for macOS targets.

## Impact Analysis

### Technical Impact

`cc/extensions.bzl` (attribute + check) and `cc/private/hub_repo.bzl` (two `cc_args` shapes).

### User Impact

A macOS SDK sysroot works for framework-using C/C++ code (grpc, protobuf, abseil) without patching archives.

## Implementation Plan

1. Pass 2 of `#issue-sweep` writes the stub attribute and the failing tests listed in the changeset.
2. `/green #glm` implements until they pass; `/pr-wrap` folds this PRD into the feature doc.

## Acceptance Criteria

- [ ] A zig `aarch64-macos` target whose sysroot is a tarball with `System/Library/Frameworks/Foo.framework/Headers/foo.h` and `sysroot_framework_dirs = ["System/Library/Frameworks"]` compiles and links a `cc_binary` that does `#include <Foo/foo.h>`
- [ ] Its link action carries `-F` with the framework directory
- [ ] `sysroot_framework_dirs` without `sysroot` fails with `sets sysroot_framework_dirs but declares no sysroot`

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) - change: `sysroot_framework_dirs`

### Related Documentation

- Changeset: [2026-11-29-issue-sweep-n2-framework-dirs.md](./2026-11-29-issue-sweep-n2-framework-dirs.md)
- Issue: https://github.com/mantasindrasius/bazel-cc-hermetic/issues/45
