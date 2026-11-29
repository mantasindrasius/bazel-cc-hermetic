# cc.archive rejects a keep entry that is a glob or matches nothing

**Date:** 2026-11-29
**Type:** Bug Fix
**Files:** `cc/private/archive_repo.bzl`, `tests/archive_repo_test.sh`, `docs/features/toolchains.md`

`cc.archive(keep = …)` failed silently when an entry held a glob character (`*`, `?`, `[`) or a
prefix matched nothing in the extracted archive: the whole archive was pruned and the defect
surfaced as a distant link error (issue #46, a Go link that could not find `resolv`). The
repository rule now validates every entry before any deletion — a glob entry fails the fetch
naming the plain prefix to use, and a prefix matching nothing fails too. Covered by
`tests/archive_repo_test.sh` cases `keep_glob` and `keep_unmatched`; the existing cases `names`
and `keep` are unchanged.
