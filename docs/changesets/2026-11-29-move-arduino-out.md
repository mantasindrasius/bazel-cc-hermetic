# Move the Arduino framework support to bazel_arduino_framework

**Date:** 2026-11-29
**Type:** Infra
**Files:** `arduino/`, `examples/arduino_*`, `examples/multi_toolchain/`, `tests/fixtures/arduino_image_format_without_objcopy/`, `go.mod`, `go.sum`, `MODULE.bazel`, `cc/private/hub_repo.bzl`, `tests/checks/esp_image.sh`, `AGENTS.md`, `.github/workflows/ci.yml`, `.github/workflows/ci-macos.yml`, `README.md`, `docs/architecture.md`, `docs/features/toolchains.md`, `docs/features/arduino.md`

The Arduino framework support left `bazel_cc_hermetic` for
[`bazel_arduino_framework`](https://github.com/mantasindrasius/bazel-arduino-framework) (history
carried there with `git filter-repo`; that module pins this one with `git_override`). This change
removed the code and the wiring: the `//arduino` package (rules, Go tools, the esptool selector and
binaries), the six `examples/arduino_*` workspaces, the Arduino error fixture, the `rules_go`,
`gazelle`, `go_sdk` and `go_deps` dependencies with `go.mod`/`go.sum`, the three `esptool_*`
`http_archive` repos, the Arduino CI group, and the Arduino feature doc. `examples/multi_toolchain`
dropped its `arduino_project` sketch, its three tests, its `run_examples.modes` (which existed only
for the sketch) and the `esp32_core` archive; its esp32/esp8266 `cc.target`s and the issue-#34
platform probes stayed. The nine example and six fixture `MODULE.bazel.lock`s that still referenced
`rules_go`/`gazelle` were regenerated, and `tests/checks/esp_image.sh`'s header comment dropped the
esptool naming (the check itself unchanged).

What stayed, documented as generic: the `cc` hub's `objcopy_<target>` aliases and
`targets.bzl` (`TARGET_FAMILIES`, `FAMILIES_WITH_OBJCOPY`) — the new module's image-format rules
read both — and `tests/checks/`, used by both modules' examples.

**Decisions & Trade-offs:**

- The hub's objcopy aliases stay: they are generic (any rule that runs the target toolchain's
  objcopy); removing them would force the new module to reach into hub internals.
- `tests/checks` stays here and is referenced cross-module: non-Arduino examples use it too.
- Pin, not track: the new module pins this module's commit; a hub change here needs a pin bump there.
- `examples/multi_toolchain` lost its Arduino sketch tests: the `shared_esp32` sketch and its three
  tests (`shared_esp32_elf_test`, `shared_esp32_links_shared_test`, `shared_esp32_image_test`) went
  with the framework — the sketch demoed the multi-toolchain `cc_library` shared with an Arduino
  build, which only the framework's rules can express. Porting them is recorded in the new repo as
  `docs/todo/2026-11-29-port-multi-toolchain-arduino-sketch.md`
  (https://github.com/mantasindrasius/bazel-arduino-framework).
