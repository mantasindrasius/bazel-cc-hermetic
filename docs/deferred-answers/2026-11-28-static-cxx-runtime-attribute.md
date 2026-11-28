# 2026-11-28 — A `static_cxx_runtime` target attribute, because a sysroot may lack `libstdc++.a`

**Kind:** Product
**Source:** `docs/1-WIP/2026-11-28-bzlmod-n2-cc-extension-zig.md` (PR #3, stack `#bzlmod` node 2/7); found while pinning the n3 sysroot
**Asked by:** `/yolo-pr-stack` orchestrator, pass 2 of n2 — claude-opus-5-5
**Touches:** `cc/extensions.bzl` (`cc.target`), `cc/private/` features (n2), `examples/clang` (n3)
**Status:** Awaiting review
**Decision:** a) add `static_cxx_runtime = True` to `cc.target`; n3 sets it to `False` for the Debian sysroot

## Question

Design decision 2 says the C++ runtime is always linked statically. The pinned Debian bullseye
amd64 sysroot for the clang example (Chromium's `chrome-linux-sysroot`, object
`f851add76bdae472fb6c94b4f920bc4a132d85ac607951391297f636af7e934e`) ships the libstdc++ headers
and `libstdc++.so`, but **no `libstdc++.a`** (checked: `tar -tJf … | grep libstdc++.a` is empty).
With that sysroot, `-static-libstdc++` cannot link. What should the API do?

## Options as asked

| | Option | Consequence |
|---|---|---|
| a) **(recommended)** | `cc.target(static_cxx_runtime = True)` by default; a target whose sysroot has no static C++ runtime sets `False` and links it dynamically | The default keeps decision 2; the one exception is explicit, per target, and visible in the consumer's `MODULE.bazel`. n3's host test then loads the host `libstdc++.so.6` at run time (allowed for libc by decision 2, not for the C++ runtime) |
| b) | Keep the runtime always static; pick a sysroot that has `libstdc++.a` (for example a crosstool-NG sysroot) for the clang example | No new attribute; the clang example needs a gcc toolchain's sysroot and `--gcc-toolchain`, which is more API than (a) |
| c) | Let each family decide silently | Hidden behaviour; a consumer cannot see why one binary loads `libstdc++.so` |

**Asker's pick:** a) — one boolean, default true, decided where the sysroot is declared.

## What was built on it

- `cc/extensions.bzl`: the `static_cxx_runtime` attribute of the `target` tag class (n2 red
  commit). n2's `[G]` implements it; n3 uses `False` in `examples/clang` and drops its
  `static_cxx_runtime_test`.

## To override

- b): remove the attribute (n2), choose another sysroot for n3 and add `--gcc-toolchain` support.
- c): remove the attribute; document per family.
