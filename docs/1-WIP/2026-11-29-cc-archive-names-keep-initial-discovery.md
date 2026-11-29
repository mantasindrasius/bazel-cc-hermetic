# Initial Discovery: cc.archive loads archives whose file names hold glob characters, and keep= prunes an archive to the subtrees a target needs

**Changeset**: [2026-11-29-cc-archive-names-keep.md](./2026-11-29-cc-archive-names-keep.md)
**Date**: 2026-11-29
**Passes**: 1

## Combined Conclusions

- The exclude-pattern approach cannot be made safe: Bazel globs cannot escape `*`, `?` or `**`. Removing the files before generating the BUILD file is the only general fix.
- `[` is literal in Bazel 9.3.3 globs, so the issue's exact `[.1` failure does not reproduce on this Bazel; `**` in a name does fail loading, and `*`/`?` over-match.

## Exploration 1 — 2026-11-29

**Agent**: planning fork (git show on origin/main; local probes, deleted afterwards)
**Scope**: cc/private/archive_repo.bzl, cc/extensions.bzl, tests/extension_errors_test.sh; Bazel 9.3.3 glob behaviour (probe workspace, deleted)

### Findings

- `archive_repo.bzl`: `_FIND_BAD_NAME_ARGS` finds `"`, `:`, `\\`; `_glob_expr` writes each bad path into `exclude = [...]` of every glob.
- Probe (Bazel 9.3.3): `glob(["**"], exclude = ["a/[x:y].txt"])` excludes that file literally; `exclude = ["a/w**:v"]` → `Error in glob: recursive wildcard must be its own segment`; `a/s*:t` acts as a wildcard.
- `tests/extension_errors_test.sh` runs workspaces outside Bazel (CI's `extension errors` job); an end-to-end archive test fits the same shape.
