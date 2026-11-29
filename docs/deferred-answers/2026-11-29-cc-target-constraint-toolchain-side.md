# 2026-11-29 — where the hub's per-target constraint lives: the plan's hard `target_compatible_with` on every `toolchain()` breaks plain host builds

**Kind:** Technical
**Source:** `docs/1-WIP/2026-11-29-cc-target-constraint.md` (PR #43, an independent PR)
**Asked by:** `/green` row 3, GLM · flash
**Touches:** `cc/private/hub_repo.bzl`
**Status:** Answered
**Decision:** b) constraint values + platforms per plan; the `toolchain()`s discriminate through `target_settings` instead of `target_compatible_with`

## Supervisor review
**Decision:** Answered → b). **Reviewed by:** /yolo-pr-stack orchestrator, 2026-11-29.
A hard `target_<name>` constraint on each toolchain() can never match `@platforms//host` (cpu/os only), so every plain host build would fail — unshippable. `target_settings` with a `config_setting` on the constraint value (default `target_any`) keeps cpu/os matching for plain and custom platforms and still makes a per-target platform pick its toolchain: the behaviour issue #34 asks for. Document the mechanism in docs/architecture.md, and that a target named `any` is rejected.

## Question

The changeset's State B puts `@cc_toolchains//:target_<name>` on every generated `toolchain()`'s `target_compatible_with` (a hard constraint filter). Implemented literally (probed on `examples/multi_toolchain`, then reverted), every plain host build fails with "No matching toolchains found": the default target platform `@platforms//host` carries only cpu/os constraint values, so no `toolchain()` whose `target_compatible_with` requires a `target_<name>` value can ever match it. That breaks `bazel build //...` and every plain `cc_test`/`cc_binary` in every example that registers hub toolchains — including the zig example the scoped tests name as the "plain targets still work" proof. The changeset's own done condition and acceptance require plain targets to keep working.

## Options as asked

| | Option | Consequence |
|---|---|---|
| a) | Implement State B literally (hard constraint on `toolchain()`s) | Acceptance tests pass; every plain host build in every example fails analysis. Contradicts the done condition; unshippable |
| b) **(recommended)** | Keep the constraint values and the per-target `platform()`s exactly as planned; the `toolchain()`s keep `target_compatible_with` = cpu/os and discriminate through `target_settings`: the existing per-target `config_setting_group` gains a third clause, a `config_setting` on the target's constraint value; the flag-empty clause narrows to platforms that name no target value at all (the setting's `default_constraint_value` `target_any`) | All acceptance behaviour identical (platform-based and flag-based selection resolve the right toolchain; plain builds and custom cpu/os platforms match as before); one deviation from the plan's mechanism, none from its observable behaviour |
| c) | Key the discrimination on `//command_line_option:platforms` flag values instead of constraints | Same observable result but string-matching platform labels in flag values is fragile, and the plan's constraint model is the documented consumer API |

**Asker's pick:** b) — the constraint values, the platforms and the generated core attributes are exactly State B; only the carrier of the toolchain-side discrimination moves from a hard constraint (which cannot express "unspecified platform") to the soft `target_settings` group Bazel evaluates per configuration. A target named `any` would now collide with the default `target_any` value, so `cc/extensions.bzl` fails such declarations with a clear message.

## What was built on it

- `cc/private/hub_repo.bzl` `_toolchain_selection_lines`: `constraint_setting(name = "target")` with `default_constraint_value = ":target_any"`; per target `constraint_value(name = "target_<name>")`, `config_setting(name = "platform_target_<name>", constraint_values = [":target_<name>"])`; `toolchain_unset` (flag empty) additionally requires `constraint_values = [":target_any"]`; each `toolchain_match_<t>` group = `match_any[toolchain_unset, toolchain_named_<t>, platform_target_<t>]`; each `platform(name = <t>)` carries `target_<t>`.
- The `toolchain()`s' `target_compatible_with` stay the target's cpu/os values (unchanged from before this change).
- `cc/extensions.bzl` `_collect_targets`: rejects a `cc.target` named `any`.
- Tests pinning the behaviour: `examples/multi_toolchain` `//:esp8266_platform_test`, `//:esp32_platform_test`, the plain `//:which_compiler` host build; `examples/zig` plain host tests.

## To override

- Option a) would require every consumer to set `--platforms` to a platform carrying the target value even for host builds — no consumer does; nothing to redo, the option is simply unworkable under Bazel 9.3.3.
- Option c) would rewrite the `match_any` clauses in `cc/private/hub_repo.bzl` `_toolchain_selection_lines` to `flag_values` on `//command_line_option:platforms` (per-target `config_setting`s, no constraint machinery) — a small, self-contained change; the `target_<name>` values the generated cores carry would lose their hub-side definition and would have to move to the consumer's own `platform()` declarations.
