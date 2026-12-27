# Build with Emscripten

**Date:** 2026-12-27
**Feature:** [Toolchains](../features/toolchains.md)

`cc.compiler(family = "emscripten")` builds C and C++ for `wasm32-unknown-emscripten`
with a pinned Emscripten release, on Linux and macOS hosts. `emcc` needs Python and
node: the new attributes `python` and `node` name a `cc.archive` for each.

The new rule `emscripten_module` links a `.js` and a `.wasm` file. A `cc_binary` is one
JavaScript file with the module inside it.
