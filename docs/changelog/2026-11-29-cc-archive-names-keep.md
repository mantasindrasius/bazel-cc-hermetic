# cc.archive loads archives with glob-character file names, and keep= prunes an archive

**Date:** 2026-11-29
**Feature:** [Toolchains](../features/toolchains.md)

Compilers and sysroots sometimes ship files Bazel cannot name — a macOS SDK carries
`usr/share/man/man1/[.1`, distribution packages name files after systemd units and man
pages after what they document. Archives holding such names failed to load: the generated
BUILD excluded them by name, and a glob pattern cannot express every such name. The
archive repository now removes the impossible names from the extracted tree instead of
excluding them — `[` and `]` stay, since Bazel globs match them literally. Bazel globs have
no escape syntax, so the issue's ask (escaping) is met with removal; the removed files are
ones compilation does not read.

Large sysroot archives can be pruned to the subtrees a target actually uses with
`cc.archive(keep = [...])` — a macOS SDK reduced to `System/Library/Frameworks` and
`usr/lib`, for example. Everything outside the listed prefixes is deleted from the
extracted tree, shrinking the repository on disk, before the BUILD file is generated.

**Deferred answers** — none; no `#yolo` question was deferred by this change.
