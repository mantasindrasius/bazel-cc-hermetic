# MSVC ABI targets — initial discovery

The exploration below covered the whole `#windows` stack; this node's own conclusions are first.

## Combined conclusions

- Families: `zig`, `clang`, `gcc`, all with GNU-style flags.
- The hub's compilation-mode flags are GNU-style (`-O2`, `-Wl,--gc-sections`).
- **`windows_support` for Microsoft's files** (developer, 2026-12-27), over writing a downloader. It is Apache-2.0 and depends on `bazel_skylib`, `package_metadata` and `platforms`, not on `llvm`. It is published by the same GitHub organisation as hermetic-llvm, and its README warns that its API may change, so the version is pinned.
- **The developer accepted both Microsoft licenses for this repo's CI** (2026-12-27). The opt-ins are set only in the MSVC CI steps, never in a committed `.bazelrc`, so every user still opts in themselves.
- **llvm-mingw's clang with `--driver-mode=cl`.** It has no `clang-cl` binary, but it ships `lld-link` and `llvm-lib` and covers every host this stack supports. Checked by hand on Linux x86_64: it compiles, archives and links minimal C programs for both MSVC triples without the SDK.
- **C++ standard library: Microsoft's STL first.** libc++ built from source belongs to the later runtimes stack.
- **Complexity 5** because rules_cc 0.2.28 has no ready CL-dialect argument set that was found; the size of `msvc.bzl` is the main uncertainty.


Developer decisions (2026-12-26): reimplement in this repo, no dependency on the `llvm` module.
CI must cover Windows x86_64 hosts, Windows arm64 hosts, cross-builds to Windows that are then run,
and MSVC ABI targets.

## Exploration 1 — comparison with hermetic-llvm at 5444bfa

- hermetic-llvm: 818 files, about 48,700 lines of .bzl/.bazel; runtimes 6.5k, toolchain 10.7k,
  3rd_party 17.7k lines and 101 patches. MIT licensed.
- This repo: about 2,300 lines excluding examples. Hub enables only
  `experimental_replace_legacy_action_config_features`.
- Host keys: linux/macos x86_64/aarch64 only (`cc/private/hosts.bzl`).

## Exploration 2 — what blocks Windows, and what already exists

- `cc/private/archive_repo.bzl` runs `find`, `rm -rf` and `chmod` during fetch; none can be assumed on Windows.
- zig tools run through generated POSIX `sh` launchers, with preambles that rewrite arguments.
- The hub passes no `artifact_name_patterns`, so Windows outputs would not be named `.exe`/`.dll`.
- `opt` always passes `-Wl,--gc-sections`; lld-link does not take GNU flags.
- Example tests are `sh_test`s and `tests/run_examples.sh` is `sh`: Windows CI needs a shell on the runner.
- Archives (HTTP 200 on 2026-12-26): zig 0.17.1 and wasi-sdk 34 for Windows x86_64 and arm64;
  llvm-mingw 20261215 (clang) for Windows x86_64/aarch64, Linux x86_64/aarch64, macOS universal;
  xpack arm-none-eabi-gcc 15.2.1 for win32-x64. LLVM 23.1.8 publishes aarch64-windows-msvc, but the
  release lists no x86_64-windows archive under that naming.
- rules_cc 0.2.28 ships ready-made features: `layering_check`, `module_maps`, `thin_lto`, `def_file`,
  shared-library flags, `sanitize_pwd`, `external_include_paths`. Coverage, sanitizers and
  parse_headers args were not found by that search and need confirming.

## Deferred-work cross-check

- `docs/todo/2026-11-29-macos-host-sysroot-recipe.md`: belongs to the later macOS SDK stack; not blocking.
- `docs/todo/2026-12-19-cross-module-cc-references.md`: unrelated; not blocking.
- `docs/deferred-answers/2026-11-28-zig-strip-debug-flag-drop.md` (awaiting review): the zig Windows
  launcher must reproduce that behaviour; relevant to the zig-on-Windows node.
- `docs/deferred-answers/2026-11-28-chromium-clang-package.md` (awaiting review): Windows uses
  llvm-mingw, so it does not depend on that answer.

## Exploration 3 — the archives themselves (2026-12-27)

- llvm-mingw 20261215 (ucrt): `bin/clang`, `lld-link`, `llvm-lib`, `llvm-ar`, but no `clang-cl`. Target
  runtimes live in `<arch>-w64-mingw32/`, outside the directories `compiler_files` globs.
  `bin/<triple>.cfg` files configure the driver per triple.
- By hand on Linux x86_64: it links a C++ program for `x86_64-w64-windows-gnu` into a PE file.
- Chromium's clang has a Windows x86_64 package (`clang-cl`, `lld-link`, no archiver) and none found for arm64.
- `forcebuild.yml` dispatches ci.yml, ci-macos.yml, cross-host.yml and multi-toolchain.yml by name.
- Root baseline on `main`: `bazel test //...` passes 1 of 1.
- windows_support 0.5.0: Apache-2.0; depends on bazel_skylib, package_metadata, platforms.
