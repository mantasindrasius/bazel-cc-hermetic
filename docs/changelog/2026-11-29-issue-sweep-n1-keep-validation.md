# cc.archive rejects a keep entry that is a glob or matches nothing

**Date:** 2026-11-29
**Feature:** Toolchains — `cc.archive(keep = …)` validation

`cc.archive(keep = [...])` takes archive-relative path prefixes. An entry such as `"usr/lib/**"`
was read as a literal path, matched nothing, and silently pruned the whole archive; the failure
surfaced far away, as a link that cannot find a library. A `keep` entry that holds a glob
character (`*`, `?`, `[`) now fails the fetch, naming the entry and the plain prefix to use
(`keep entry 'usr/lib/**' is a glob; keep takes path prefixes — use 'usr/lib'`), and a prefix
that matches no path of the extracted archive fails too (`keep prefix 'usr/lub' matches nothing
in the archive`). Valid prefixes prune exactly as before, and an empty `keep` keeps the whole
archive.
