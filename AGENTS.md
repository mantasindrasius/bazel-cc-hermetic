# AGENTS.md

**Project:** `bazel_cc_hermetic` — Bazel rules that turn any C/C++ compiler archive (clang, gcc,
zig, an Arduino/ESP32 gcc, wasi-sdk, …) into hermetic, registered C++ toolchains. Other Bazel
modules consume it. Example workspaces under `examples/` test the rules against real compilers.

Assistant guidance (skills, commands) lives in [`.agents/`](.agents/README.md), installed from
[mantasindrasius/skills](https://github.com/mantasindrasius/skills) — change shared skills there.

## Toolchain

| Action | Command | Notes |
|--------|---------|-------|
| Build | `bazel build //...` | Root module. `bazel` is Bazelisk; it reads `.bazelversion` |
| Test | `bazel test //...` | Root module tests |
| Examples | `tests/run_examples.sh <example>` | `bazel test //...` in one `examples/<name>/` workspace. Without an argument it runs every example — that is CI's job, not a local step |
| Format | `buildifier -r .` on the files the change touched | Only changed files — never reformat the whole repo |
| WIP gate | `scripts/check-unwrapped-wip.sh --base origin/main` | Fails while the branch still adds or changes files under `docs/1-WIP/` |
| Remote CI | `gh pr checks <N> --watch` | GitHub Actions. Build checks run on ready-for-review PRs and `main`; on a draft, a `#forcebuild` PR comment starts them |

**The PR's tests** — what a step runs locally — are scoped:

- the root-module targets in the packages the change touched (`bazel test //arduino/...`,
  `tests/extension_errors_test.sh` for `cc/` extension changes), and
- the example workspaces the change touched (`tests/run_examples.sh <example>`), and
- when the change edits shared code (`cc/`, `arduino/`), the **one or two examples that exercise the
  changed path most directly**, named in the step's summary with the reason.

**The full suite is CI's job.** Every example on Linux and macOS and the root module run on every ready PR
(`.github/workflows/ci.yml`, `ci-macos.yml`); the PR's checks are the gate. Never run
`tests/run_examples.sh` without an argument locally unless the developer asks. A check that fails in
CI is reproduced locally with that check's own example or target (`/fix-pr`).

**When CI runs.** The build workflows (`ci.yml`, `ci-macos.yml`, `cross-host.yml`,
`multi-toolchain.yml`) run on `main` and on PRs that are **ready for review** — a draft runs none of
them, only the WIP gate. A step that needs CI proof while its PR is still a draft (an infra node
proved by a CI check, a check only one runner can run) posts a PR comment containing `#forcebuild`:
`forcebuild.yml` then dispatches every build workflow on the PR's head branch and reports each run
as a commit status `forcebuild / <workflow>` on the head commit — those statuses are what the PR's
checks show (the dispatched runs' own jobs are linked from them, not listed on the PR). An agent's comment carries the agent prefix line (`pr` skill § *Comments posted
on the user's behalf*). Push first, comment after: the dispatch builds the branch head as it is
then.

## Judgment Boundaries

**NEVER**
- Let a toolchain fall back to the host compiler, host headers or host libc. The examples set
  `--repo_env=BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1`; never remove it to make a build pass
- Hardcode `external/<repo>/…` paths — repo names are canonical under bzlmod. Use `Label`s
- Add fallbacks without explicit developer consent
- Use `--no-verify` when committing or pushing
- Amend commits — create a new commit
- Commit secrets or tokens
- Edit stable docs under `docs/` (other than the deferred-work records below) directly in a change
  that has a changeset — the change's docs go through `docs/1-WIP/` and are applied at wrap time
  (`/wrap-context-docs`). Exceptions, written directly: `docs/todo/`, `docs/code-issues/`,
  `docs/deferred-answers/` (`.agents/skills/deferred-work/SKILL.md`)
- Merge a PR without the developer's merge intent (`#automerge` or their own words — see the
  `behaviour-modifiers` skill)

**ASK**
- Before adding a new external dependency (`bazel_dep`, a new compiler archive)
- Before deleting files that are not part of the planned change

**ALWAYS**
- Challenge the developer's decisions — present alternatives and reasoning
- Pin every downloaded archive with `sha256` (or `integrity`)
- Keep shell scripts POSIX and macOS-compatible (no GNU-only flags such as `grep -P`)
- Mark failing tests or unfinished parts in summaries with visual indicators

## Docs layout

```
docs/
├── 1-WIP/                     ← PRD, changeset, initial-discovery companion — only while the PR is a draft
├── features/<feature>.md      ← stable feature docs: what the module offers and how to use it
├── architecture.md            ← stable developer doc: how the rules work inside
├── changelog/YYYY-MM-DD-<slug>.md   ← history: one entry per user-visible change (from a PRD)
├── changesets/YYYY-MM-DD-<slug>.md  ← history: one entry per wrapped changeset
├── todo/                      ← deferred-work record: work not done, one file per item
├── code-issues/               ← deferred-work record: analyzer findings, one file per issue
├── deferred-answers/          ← deferred-work record: questions a #yolo run decided
└── superpowers/specs/         ← design docs from brainstorming
```

- **Nothing stable links into `1-WIP/`.** A WIP file exists only until its PR wraps. Name
  in-flight work by its PR number. WIP files may link out to stable docs.
- **History entries are terminal.** Nothing stable links to a `changelog/` or `changesets/`
  entry; cite the PR instead. An existing history file is never rewritten.
- `.github/workflows/docs-wip-wrap-check.yml` runs `scripts/check-unwrapped-wip.sh` and fails a
  ready PR that still adds or changes files under `docs/1-WIP/`.

## Development Flow

**The changeset decides the workflow.** Every changeset carries `[wf]` rows — one line per step,
each with its status (⬜ ⏳ ✅ ⛔ ➖), the command that runs it and its TODOs nested under it, read
with one grep. No command names its successor, and no step stops mid-turn for a review: it closes
its row ✅, or halts it ⛔ with the options, and ends with a summary. Contract, presets and summary
format: [the `pr-lifecycle` skill](.agents/skills/pr-lifecycle/SKILL.md).

Presets: feature, bugfix, infra — each ends with Wrap (`/pr-wrap`), which opens the PR ready as
its last act. What follows the wrap — checks and threads (`/fix-pr`), `/yolo`'s Approve and Land
— is a post-wrap procedure, never a row.

**Behaviour modifiers** — `#yolo`, `#ask`, `#automerge`, `#cursor-subagent` (`#composer`),
`#glm` — are defined once, in [the `behaviour-modifiers`
skill](.agents/skills/behaviour-modifiers/SKILL.md). `#yolo` never asks: each question becomes a
deferred answer the developer reviews later with `/review-deferred-answers`.

**Stacks** of dependent PRs use the `gh stack` extension and follow
[the `pr-stack` skill](.agents/skills/pr-stack/SKILL.md) (`/plan-pr-stack`, `/yolo-pr-stack`, …).

## Git

- Default branch: `main`. Never commit to it directly; work on a branch.
- Merge method: squash. A registered stack merges bottom-up through the stack merge
  (`pr-stack` skill § landing), never `gh pr merge` on a stack member.
