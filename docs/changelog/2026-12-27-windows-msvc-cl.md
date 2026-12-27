# Building with Microsoft's own compiler

**Date:** 2026-12-27
**Feature:** [Toolchains](../features/toolchains.md)

The new `msvc` family builds with `cl.exe`, `link.exe` and `lib.exe`, for x86_64
and arm64 Windows, on Windows hosts. The compiler is a pinned download, never an
installed Visual Studio. It is downloaded only after you accept Microsoft's
Visual Studio license with a `--repo_env` variable.

[`examples/windows_msvc_cl`](../../examples/windows_msvc_cl) shows both
architectures, and the C runtime linked in or used as DLLs.
