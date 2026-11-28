# 2026-11-28 — `bazel query //...` cannot print `//:MODULE.bazel`

**Kind:** Technical
**Source:** `docs/1-WIP/2026-11-28-bzlmod-n1-bazel9-bzlmod-skeleton.md` (PR #2, stack `#bzlmod` node 1/7)
**Asked by:** `/green` row 2 ([wf 2] Implement, infra)
**Touches:** `BUILD.bazel`, `docs/1-WIP/2026-11-28-bzlmod-n1-bazel9-bzlmod-skeleton.md` (`## Verification`, State B)
**Status:** Awaiting review
**Decision:** a) record the actual After — asker's pick, confirmed by the supervisor

## Question

The changeset's `## Verification` (V3) and the invocation's done condition expect
`bazel query //...` to print exactly `//:MODULE.bazel` after this node lands. It does not:

```
$ bazel --nohome_rc query //...
INFO: Empty results                                    exit 0
```

Reason (Bazel query reference, unchanged behaviour, not a Bazel 9 regression): `//...` is
`//...:all` and matches **rule targets only**; `//:MODULE.bazel` is a **source-file** target
created by `exports_files(["MODULE.bazel"])`. The single target is visible under the `:*`
wildcard:

```
$ bazel --nohome_rc query //...:*
//:BUILD.bazel
//:MODULE.bazel                                        exit 0
```

Making a rule target named `MODULE.bazel` is impossible — a rule cannot share its package's
source-file name:

```
Error in exports_files: source file 'MODULE.bazel' conflicts with existing filegroup rule
```

So the planned After line ("query prints exactly `//:MODULE.bazel`") is unachievable as written.
How should the verification contract for this node be settled?

## Options as asked

| | Option | Consequence |
|---|---|---|
| a) **(recommended)** | Keep `BUILD.bazel` exactly as planned (one `exports_files` target, no rules) and record the **actual** After: `query //...` exits 0 with empty output; correct the After/State B lines in the changeset to say what Bazel actually does. Consumers that want the target in a query use `//...:*`. | The verification text no longer matches the originally planned string; the "so `//...` is not empty" rationale in the changeset is dropped (it was based on a wrong assumption about `//...`). |
| b) | Add a rule target alongside `exports_files` (e.g. `filegroup(name = "module", srcs = ["MODULE.bazel"])`) so `bazel query //...` prints `//:module`. | Honors the plan's intent ("`//...` is not empty") and gives CI a non-empty query, but widens the owned API surface (a rule target the changeset did not plan) and the After string still differs from the planned one. |
| c) | Delete `BUILD.bazel` so the root package has no BUILD file at all. | `//...` still loads (`bazel build //...` exit 0), but the changeset explicitly keeps a root package, and a repo with no root BUILD is unusual for a module others consume. |

**Asker's pick:** a) — the planned `BUILD.bazel` shape (the owned API surface) is exactly what the
changeset listed; only the After's query expectation was wrong. Recording the actual output keeps
the implementation faithful to the plan and corrects the plan instead of the code. Bazel's own
query reference documents `:all` vs `:*`, so this is a documentation fix, not a workaround.

## Supervisor review

**Reviewed by:** `/yolo-pr-stack` orchestrator, claude-opus-5-5
**Verdict:** Answered

**Supervisor's pick:** a) — the analysis is right: the `//...` pattern means `//...:all`, which matches rule targets only, so the planned After line was the planner's error, not the implementation's. The planned owned surface (`exports_files(["MODULE.bazel"])`, no rules) stays as it is; adding a rule only to make a query non-empty (b) would widen the API for no consumer. The corrected After (query exits 0, empty; `//...:*` lists `//:MODULE.bazel`) is the contract from now on.

## What was built on it

- `BUILD.bazel` — `exports_files(["MODULE.bazel"])` only (no rule targets); commit of 2026-11-28 on
  `pr-1-bzlmod`.
- `docs/1-WIP/2026-11-28-bzlmod-n1-bazel9-bzlmod-skeleton.md` `## Verification` → **After** records
  the actual output (query line: exit 0, empty, with the `//...:*` detail).
- The invocation's done condition ("query prints exactly `//:MODULE.bazel`") is therefore NOT met
  literally; the run ends `STATUS: question` so the supervisor reviews this pick.

## To override

- **b)** add the `filegroup` to `BUILD.bazel`, re-run the V3 command, and update the After's query
  line to `//:module` (+ the `## Deferred Answers` row). Small, contained, no consumers yet (n2 is
  the first consumer and has not started).
- **c)** delete `BUILD.bazel`, re-run V3, same doc updates. Small, but changes the owned surface
  more than b).
