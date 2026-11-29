# arduino_library counts .hpp, .hh and .inl files as headers

**Date:** 2026-11-29
**Type:** Bug Fix
**Files:** `arduino/defs.bzl`, `arduino/arduino_library_test.bzl`, `arduino/testdata/libs/HppSrcLayout/`, `arduino/testdata/libs/HppFlatLayout/`

`arduino_library` counts `.hpp`, `.hh` and `.inl` files as headers in both
library layouts (1.5 `src/` and legacy flat), alongside `.h` — everything the
Arduino builder does not compile that a source can include. A library whose
code lives in `.hpp`, such as Arduino-IRremote 4.x (`#include
<IRremote.hpp>`), now builds: before, its headers matched no `hdrs` glob and
compilation failed with `fatal error: IRremote.hpp: No such file or
directory`. The layout test asserts the four extensions and checks every
header file of the new `HppSrcLayout` / `HppFlatLayout` fixtures against the
`hdrs` patterns.

The bundled-library targets `board_gen` writes into generated cores still glob
only `.h` — recorded as a follow-up in
`docs/todo/2026-11-29-boardgen-bundled-library-hpp-headers.md`.

Fixes #35 (PR #41).
