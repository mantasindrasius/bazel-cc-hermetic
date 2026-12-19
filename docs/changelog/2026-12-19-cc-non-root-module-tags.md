# cc tags from non-root modules, scoped per module, with cc.exclude_module

**Date:** 2026-12-19
**Feature:** [Toolchains](../features/toolchains.md)

The `cc` module extension now accepts `cc.archive`, `cc.compiler` and
`cc.target` from every module, not only the root. A non-root module's names
are scoped `<module>__<name>` in everything the extension generates — the
archive repositories, the hub's toolchains, the platform
`@cc_toolchains//:<module>__<target>`, the constraint value
`@cc_toolchains//:target_<module>__<target>`, the
`@bazel_cc_hermetic//cc:toolchain` flag value, the
`cc_target_binary`/`cc_target_test` `target` argument and the
`objcopy_<…>` alias — while the root module's names stay bare. Two modules
may declare the same name; `__` is reserved for the scoping and no declared
name may contain it. A module's references (`compiler.archive`,
`target.compiler`, `target.sysroot`) resolve inside its own module.

A library module may `use_repo(cc, "cc_toolchains")` and
`register_toolchains("@cc_toolchains//:all")` itself, so its consumer needs
no `cc` tag and no `register_toolchains` of its own. The root module stays
in control: the new root-only tag `cc.exclude_module(name = "<module>")`
drops every `cc` tag of the named module, as if it declared none; using the
tag from a non-root module fails, and naming a module that declares no
`cc` tags fails with the sorted list of the modules that do.

Root-only workspaces are unaffected: a workspace where only the root
declares tags generates exactly the same repositories, hub and `TARGETS`
as before. The only breaking case is a declared name containing `__`
(none in this repository's examples).

The new example [`examples/library_module`](../../examples/library_module)
proves the feature end to end: the root and two library modules each
declare an archive `zig`, a compiler `zig` and a target `linux_aarch64`, a
third library is excluded, only the libraries register toolchains, and
`TARGETS` lists the root's bare name beside the two scoped ones.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:
- `docs/deferred-answers/2026-12-19-exclude-module-drops-everything.md` — What does `cc.exclude_module` drop, and which names may it take? → a) all the module's tags, as if it declared none; only non-root modules with `cc` tags (asker)
- `docs/deferred-answers/2026-12-19-module-scope-of-cc-names.md` — Are archives and compilers scoped too; cross-module references; what stops `lib__x` in the root? → a) all three scoped, references resolve inside the module, `__` reserved (asker)
