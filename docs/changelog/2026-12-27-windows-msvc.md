# Building for the MSVC ABI with clang

**Date:** 2026-12-27
**Feature:** [Toolchains](../features/toolchains.md)

The new `clang-cl` family builds x86_64 and arm64 Windows programs that can link
with libraries built by Visual Studio. It works on Linux, macOS and Windows.

It uses Microsoft's C runtime and Windows SDK. They are downloaded only after
you accept both of Microsoft's licenses with `--repo_env` variables. Builds of
other targets download nothing from Microsoft.

[`examples/windows_msvc`](../../examples/windows_msvc) shows both architectures,
and the C runtime linked in or used as DLLs.
