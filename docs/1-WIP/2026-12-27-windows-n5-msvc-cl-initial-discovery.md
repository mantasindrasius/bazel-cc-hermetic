# Initial discovery: Microsoft's compiler (`cl.exe`)

## Combined Conclusions

- `windows_support` 0.5.0 (n4's dependency) provides the Visual C++ runtime and the Windows SDK. Its source names no compiler: a search for `cl.exe`, `link.exe` and `Tools.Host` finds nothing.
- `cl.exe` therefore needs its own download. `windows_support` reads Microsoft's public package list (`https://aka.ms/vs/stable/channel`), which points to an installer manifest that lists packages with their payload URLs.
- `cc.archive` takes one archive per host. Microsoft splits the compiler over several packages, so one archive is probably not enough.
- `cl.exe` reports included headers with `/showIncludes`, not with a `.d` file.

## Exploration 1

- **Read:** `windows/private/extensions/msvc_runtime.bzl` of `windows_support` 0.5.0. It checks `BAZEL_MSVC_RUNTIME_VISUAL_STUDIO_EULA` and points to https://visualstudio.microsoft.com/license-terms.
- **Not verified:** the names, versions, sizes and checksums of the compiler packages. The planning machine cannot reach `aka.ms` (connection reset on every attempt).
- **Not verified:** whether Microsoft publishes a compiler that runs natively on arm64 Windows, or arm64 hosts must run the x64 one under emulation.
- **Deferred-work records:** `docs/todo/`, `docs/code-issues/` and `docs/deferred-answers/` hold nothing about Windows or MSVC.

## Exploration 2

- **Read in CI:** the pinned installer manifest, and the contents of the `Microsoft.VC.14.50.18.0.Tools.Host*.Target*.base` packages (23 to 30 MB each) and their `.Res.base` message packages. Every checksum matches the list.
- **Layout:** `Contents/VC/Tools/MSVC/14.50.35717/bin/Host<cpu>/<cpu>/`, with `cl.exe`, `link.exe`, `lib.exe` and the DLLs they need in one directory.
- **Tried in CI:** `cl.exe`, `lib.exe` and `link.exe` on `windows-latest` and `windows-11-arm`, outside Bazel. The results are in the changeset's decisions.
