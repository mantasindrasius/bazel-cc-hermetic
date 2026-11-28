# Bazel 9.3.3 and MODULE.bazel skeleton; removed the WORKSPACE proof of concept

**Date:** 2026-11-28
**Type:** Infra
**Files:** `.bazelversion`, `MODULE.bazel`, `MODULE.bazel.lock`, `.bazelrc`, `BUILD.bazel`, `.gitignore`; deleted `WORKSPACE`, `toolchain/`, `qemu/`, `requirements.in`, `requirements.txt`, `hello_world*`

Moved the repo to Bazel 9.3.3 and bzlmod. `MODULE.bazel` declares the `bazel_cc_hermetic` module with four pinned `bazel_dep`s (`rules_cc` 0.2.28, `platforms` 1.1.0, `bazel_skylib` 1.9.2, `rules_shell` 0.10.0) and a committed `MODULE.bazel.lock`. `.bazelrc` now sets `common --repo_env=BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1` so no host C++ toolchain is ever detected; the obsolete `--incompatible_enable_cc_toolchain_resolution` and `--host_cxxopt` flags are gone. The root `BUILD.bazel` keeps a single `exports_files(["MODULE.bazel"])` target. Deleted the `WORKSPACE`-based proof of concept with its toolchain macros, the QEMU and Python-requirements experiments and the root hello sources — Bazel 9 cannot read `WORKSPACE`, so nothing in it was kept (git history holds them).

After this change the repo is an empty, healthy Bazel 9 module, ready for the `cc` module extension. Verified with Bazel 9.3.3: `bazel build //...` exits 0, `bazel query //...` exits 0 with empty results (`//...` matches rule targets only; the `exports_files` source-file target shows under `//...:*`), and `bazel mod graph` lists exactly the four direct deps. This is stack `#bzlmod` node 1 of 7 (PR #2); the generic toolchain API starts in node 2.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:
- `docs/deferred-answers/2026-11-28-home-bazelrc-config-coder.md` — local verification vs the developer machine's `~/.bazelrc` (`--config=coder`, undefined in this repo) → a) run local verification with `bazel --nohome_rc`, change nothing in the repo (asker's pick)
- `docs/deferred-answers/2026-11-28-query-wildcard-vs-module-bazel.md` — the planned `bazel query //...` After line ("prints exactly `//:MODULE.bazel`") is unachievable; `//...` matches rule targets only → a) keep the planned `exports_files`-only root `BUILD.bazel` and record the actual After (asker's pick; supervisor confirmed)
