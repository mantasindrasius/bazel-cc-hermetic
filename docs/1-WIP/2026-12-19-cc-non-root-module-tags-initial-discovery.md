# Initial Discovery: cc tags from non-root modules, scoped per module, with cc.exclude_module

**Changeset**: [2026-12-19-cc-non-root-module-tags.md](./2026-12-19-cc-non-root-module-tags.md)
**Date**: 2026-12-19
**Passes**: 1

## Combined Conclusions

- **One guard blocks the feature.** `_cc_impl` (`cc/extensions.bzl:266-272`) fails for every
  non-root module that has an `archive`, `compiler` or `target` tag. Everything after the guard
  collects tags from *all* modules into three flat dicts keyed by the bare tag name
  (`_collect_archives` :91, `_collect_compilers` :109, `_collect_targets` :138). With the guard
  removed and nothing else changed, two modules that declare the same name fail with
  `declared twice`.
- **Every generated name derives from the three dict keys.** The archive repository is
  `cc_archive_<archive><host suffix>` (`extensions.bzl:283`, `hub_repo.bzl:799/818/834`). Each hub
  target, constraint value, platform, `config_setting`, tool and `cc_args` is built from the target
  or compiler key (`hub_repo.bzl:584-615`, `_toolchain_lines` :435). `targets.bzl` lists the target
  keys in `TARGETS` (a **list**, not a dict) and `TARGET_FAMILIES` (`hub_repo.bzl:675-714`).
  `cc/defs.bzl` (`_target_transition_impl` :18, `_check_target` :36) uses the key as the
  `@bazel_cc_hermetic//cc:toolchain` flag value and as the platform `@cc_toolchains//:<key>`.
- **Consequence for the seam.** If the extension qualifies the names at collection time — key
  `<module>__<name>` for a non-root module, the bare name for the root, and the intra-module
  references (`compiler.archive`, `target.compiler`, `target.sysroot`) qualified with the same
  module prefix — then `hub_repo.bzl`, `archive_repo.bzl` and `defs.bzl` need **no logic change**.
  The plan named `hub_repo.bzl` as a file to change; only its docstrings mention the root module.
- **The hub is one repository for the whole module graph.** The extension runs once; every module
  that calls `use_repo(cc, "cc_toolchains")` sees the same `@cc_toolchains`. A library module can
  `register_toolchains("@cc_toolchains//:all")` itself, so a consumer that declares no `cc` tag
  still gets the library's toolchains.
- **Contract change in tests.** `tests/fixtures/non_root_module` asserts the old guard (`only the
  root module`). It is the fixture the new contract replaces. The fixture directory is
  `tests/fixtures/`; the plan's `tests/extension_errors/` does not exist.
  `tests/extension_errors_test.sh` runs `bazel query @cc_toolchains//:all` in each fixture and
  greps `expected_error.txt`; it proves failures only, so the success cases go into an example
  workspace.
- **Example discovery is automatic.** `.github/workflows/ci.yml` lists every
  `examples/*/MODULE.bazel`, so a new `examples/library_module/` runs on Linux and macOS with no
  workflow edit. `tests/extension_errors_test.sh` runs in CI on the root job (`ci.yml:49`).
- **Docs that state the old rule** (updated at wrap, never now): `README.md:112-113`,
  `docs/architecture.md:13-14` (step 1 of the extension), `docs/features/toolchains.md:53`
  (Core capabilities) and `:651-652` (acceptance criterion with fixture `non_root_module`),
  `cc/extensions.bzl:3-8` (module docstring), `cc/defs.bzl:113,127` (attr docs "a cc.target in the
  root module").
- **Constraint labels resolve in the hub's repository mapping.** `target_compatible_with` is an
  `attr.string_list`, written into the hub `BUILD` file verbatim. A library module can name
  `@platforms//…` constraints (bazel_cc_hermetic depends on `platforms`), but not a constraint in
  its own repository by its apparent name. This holds for the root today too; E2 of the
  bazel_esp_idf plan uses only `@platforms//cpu:{xtensa,riscv32}` and `@platforms//os:none`.
- **Deferred-work records in the path**: `docs/deferred-answers/2026-11-29-cc-target-constraint-toolchain-side.md`
  (the per-target constraint machinery that scoped targets will also get) and
  `docs/deferred-answers/2026-11-28-esp-gcc15-dynconfig-gcc-exec-prefix.md` (the `{archive_root}`
  env placeholder that bazel_esp_idf's gcc will use from a non-root module). Neither blocks.
  `docs/code-issues/` is empty — nobody has analysed `cc/extensions.bzl` or `hub_repo.bzl` (861
  lines).
- No other WIP changeset exists (`docs/1-WIP/` was empty on `c924475`).

## Exploration 1: the cc extension, the hub and the tests — 2026-12-19

**Agent**: parent Grep/Read
**Scope**: what stops a non-root module from declaring toolchains, and every place a tag name
becomes a generated name.

### Sequence

1. Read `/tmp/…/design/2026-12-19-bazel-esp-idf-design.md` §7.1 and the plan's H1 and E2 sections —
   the requirement and the consumer of the interface.
2. `ls` of the repository root, `cc/`, `cc/private/`, `tests/`, `examples/`, `docs/*` and
   `wc -l cc/*.bzl cc/private/*.bzl` — the shape and the size of the code.
3. Read `cc/extensions.bzl` (312 lines) in full — the guard and the collectors.
4. Grep `def \|tname\|target_any\|TARGETS\|"target_\|name)\|cc_archive_` in `cc/private/hub_repo.bzl`
   — every place a name becomes a generated name.
5. Read `cc/private/hub_repo.bzl:1-83` and `:535-861` — the module docstring, the selection
   machinery, `targets.bzl` and the `BUILD` assembly.
6. Read `tests/extension_errors_test.sh` and `ls -R tests/fixtures` — how failures are proven.
7. Read `tests/fixtures/non_root_module/*` — the fixture of the old guard.
8. Read `tests/run_examples.sh` — how an example runs (modes from `run_examples.modes`).
9. Read `examples/zig/{MODULE.bazel,BUILD.bazel,.bazelrc,.bazelversion}` and
   `tests/checks/{elf_machine.sh,BUILD.bazel}` — the cheapest compiler and the ELF check.
10. Grep `root module\|non-root\|is_root` in `*.md *.bzl *.yml *.sh` — docs and code that state
    the old rule.
11. Grep `examples` in `.github/workflows/ci.yml`; read `ci.yml:70-90` — how CI finds examples.
12. Grep `extension_errors\|archive_repo_test\|sysroot_framework_dirs_test` in `.github/`,
    `BUILD.bazel`, `tests/*.sh` — where the fixture test runs.
13. Read `cc/BUILD.bazel`, root `MODULE.bazel` — the `toolchain` flag and the root's own
    `use_repo`.
14. Grep the deferred-work records (`docs/todo/`, `docs/code-issues/`, `docs/deferred-answers/`)
    for `extensions.bzl|hub_repo|non-root|root module|exclude`, and read their headers.
15. Read `README.md:100-125`, `docs/architecture.md:1-40`, `docs/features/toolchains.md:40-60,
    298-330, 640-660` — State A of the stable docs.
16. Grep/read `examples/multi_toolchain/BUILD.bazel` (`which_compiler`) and
    `src/which_compiler.c` — the existing pattern that proves *which* toolchain built a binary.
17. Read `cc/defs.bzl:1-35` and `hub_repo.bzl:435-465` — the transition and the toolchain args.
18. Grep `name = "[^"]*__` in `examples/*/MODULE.bazel tests/fixtures/*/MODULE.bazel` — whether
    any existing name contains `__` (none).

### Grep / glob

| Tool | Pattern / glob | Path scope | Notable hits |
|------|----------------|------------|--------------|
| Grep | `root module\|non-root\|is_root` | repo minus `.agents` | `README.md:112`, `docs/architecture.md:13`, `docs/features/toolchains.md:53,651`, `cc/extensions.bzl:3,8,269,272`, `cc/defs.bzl:113,127`, old spec `docs/superpowers/specs/2026-11-28-bzlmod-modernization-design.md:167-171` |
| Grep | `cc_archive_` / `tname` | `cc/private/hub_repo.bzl` | `:433`, `:799`, `:818`, `:834`; `target_%s`, `platform_target_%s`, `toolchain_named_%s`, `toolchain_match_%s` at `:584-615` |
| Grep | `examples` | `.github/workflows/ci.yml` | `:104` `ls -d examples/*/MODULE.bazel` — auto discovery |
| Grep | `extension_errors` | `.github/`, `tests/` | `ci.yml:49` |
| Grep | `extensions.bzl\|hub_repo\|non-root\|root module\|exclude` | `docs/todo docs/deferred-answers` | `2026-11-28-static-cxx-runtime-attribute.md`, `2026-11-28-esp-gcc15-dynconfig-gcc-exec-prefix.md`, `2026-11-29-cc-target-constraint-toolchain-side.md` |
| Grep | `name = "[^"]*__` | `examples/*/MODULE.bazel`, `tests/fixtures/*/MODULE.bazel` | none |

### Inspected files

#### `cc/extensions.bzl`

**Why**: the guard and the name model.

**Excerpt**:
```python
def _cc_impl(module_ctx):
    modules = module_ctx.modules
    for mod in modules:
        if mod.is_root:
            continue
        if mod.tags.archive or mod.tags.compiler or mod.tags.target:
            fail("cc: module '{}' is not the root module; only the root module may declare toolchains with cc tags".format(mod.name))

    archives = _collect_archives(modules)
    compilers = _collect_compilers(modules, archives)
    targets = _collect_targets(modules, archives, compilers)

    for aname in sorted(archives.keys()):
        ...
            cc_archive(
                name = "cc_archive_{}{}".format(aname, host_repo_suffix(host)),
```
```python
def _collect_targets(modules, archives, compilers):
    targets = {}
    for mod in modules:
        for tag in mod.tags.target:
            if tag.name in targets:
                fail("cc: target '{}' is declared twice".format(tag.name))
            if tag.name == "any":
                fail("cc: target 'any' would collide with the hub's default target constraint value '@cc_toolchains//:target_any'; name it differently")
            if tag.compiler not in compilers:
                fail("cc: target '{}' references unknown compiler '{}'; declared compilers: {}".format(...))
            if tag.sysroot and tag.sysroot not in archives:
```
The tag classes are `archive`, `compiler`, `target` (`module_extension(... tag_classes = {...})`,
`:304-312`); there is no tag for the root to act on other modules.

#### `cc/private/hub_repo.bzl`

**Why**: where names become hub targets.

**Excerpt**:
```python
    for tname in sorted(targets.keys()):
        lines.extend([
            "constraint_value(",
            "    name = \"target_%s\"," % tname,
            ...
            "config_setting(",
            "    name = \"toolchain_named_%s\"," % tname,
            "    flag_values = {\"%s\": \"%s\"}," % (flag, tname),
            ...
            "platform(",
            "    name = \"%s\"," % tname,
```
```python
def hub_targets_file(targets):
    lines = [
        "\"\"\"The `cc.target` names the `cc` extension of this hub knows.\"\"\"",
        "",
        "TARGETS = [",
    ]
    for name in sorted(targets.keys()):
        lines.append("    \"%s\"," % name)
```
```python
            repo = "cc_archive_%s%s" % (c.archive, hostsuffix)
```

#### `cc/defs.bzl`

**Why**: the public wrappers read the hub's names.

**Excerpt**:
```python
load("@cc_toolchains//:targets.bzl", "TARGETS")
...
    if attr.target not in TARGETS:
        return {}
    return {
        "//command_line_option:platforms": ["@cc_toolchains//:" + attr.target],
        _TOOLCHAIN_FLAG: attr.target,
    }
...
        "target": attr.string(mandatory = True, doc = "The name of a cc.target in the root module."),
```

#### `tests/extension_errors_test.sh`

**Why**: how a failing declaration is proven.

**Excerpt**:
```sh
  if [ -f "$dir/query.txt" ]; then
    query=$(cat "$dir/query.txt")
  else
    query="@cc_toolchains//:all"
  fi
  if output=$(cd "$dir" && $bazel $startup query "$query" 2>&1); then
    echo "FAIL $fixture: expected an error, but the query succeeded"; failed="$failed $fixture"
  elif printf '%s' "$output" | grep -q -F -- "$expected"; then
```

#### `tests/fixtures/non_root_module/`

**Why**: the old contract's fixture.

**Excerpt** (`lib/MODULE.bazel`, `expected_error.txt`):
```starlark
# A library module must not declare toolchains: only the root module may.
cc = use_extension("@bazel_cc_hermetic//cc:extensions.bzl", "cc")
cc.archive(
    name = "zig",
    host = "linux-x86_64",
    ...
```
```text
only the root module
```

#### `examples/zig/MODULE.bazel`, `BUILD.bazel`; `examples/multi_toolchain/BUILD.bazel`

**Why**: the cheapest compiler (zig 0.17.1, three host variants pinned) and the existing way to
prove which toolchain built a binary.

**Excerpt**:
```starlark
cc.archive(
    name = "zig",
    host = "linux-x86_64",
    sha256 = "3581863e3cbcfd0fce0efc682ce7e9e93da96668a977791d356a26d2a7e9b17a",
    strip_prefix = "zig-x86_64-linux-0.17.1",
    urls = ["https://ziglang.org/download/0.17.1/zig-x86_64-linux-0.17.1.tar.xz"],
)
```
```starlark
cc_target_binary(
    name = "which_compiler_zig",
    binary = ":which_compiler",
    target = "linux_aarch64_zig",
)

sh_test(
    name = "pick_zig_test",
    srcs = ["tests/contains_string.sh"],
    args = [
        "$(rootpath :which_compiler_zig)",
        "built-by-zig-clang",
    ],
```

#### `.github/workflows/ci.yml`

**Why**: whether a new example needs a workflow edit.

**Excerpt**:
```yaml
          # one example per examples/*/MODULE.bazel — a new example workspace
          echo "examples=$(ls -d examples/*/MODULE.bazel \
```

### Findings

- The feature is a change to `cc/extensions.bzl` only: drop the guard, qualify non-root names
  with `<module>__`, resolve references inside the declaring module, add the root-only
  `exclude_module` tag class. The hub, archive and public rules follow from the qualified keys.
- A new example workspace is the proof of the success cases (three modules declaring the same
  names, a root that registers nothing, exclusion visible in `TARGETS`); fixtures prove the three
  failures.
- `tests/fixtures/non_root_module` is replaced, because it asserts the contract this change
  removes.
