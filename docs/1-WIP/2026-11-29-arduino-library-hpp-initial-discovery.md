# Initial Discovery: arduino_library counts .hpp, .hh and .inl files as headers

**Changeset**: [2026-11-29-arduino-library-hpp.md](./2026-11-29-arduino-library-hpp.md)
**Date**: 2026-11-29
**Passes**: 1

## Combined Conclusions

- `arduino_library_layout(src_glob, root_glob, utility_glob)` returns patterns; `arduino_library` globs them in the library's package. The test drives the layout function with the real fixtures' globs, because `cc_library` cannot be analysed in the root module (no registered toolchain).
- Only the `hdrs` lists change; `srcs` and `includes` stay.

## Exploration 1 — 2026-11-29

**Agent**: planning fork (git show on origin/main; local probes, deleted afterwards)
**Scope**: arduino/defs.bzl, arduino/arduino_library_test.bzl, arduino/testdata/libs, arduino/boardgen/render.go (bundled libraries)

### Findings

- `arduino/defs.bzl:24-34`: the two layouts' `srcs`/`hdrs`/`includes`.
- `arduino/arduino_library_test.bzl`: exact-list assertions per layout; fixtures `SrcLayout` (src/…h) and `FlatLayout` (root + utility/…h).
- `arduino/boardgen/render.go:585`, `:609`: bundled libraries glob `src/**/*.h` / `*.h` + `utility/*.h` — the same gap inside generated cores (out of scope here).
