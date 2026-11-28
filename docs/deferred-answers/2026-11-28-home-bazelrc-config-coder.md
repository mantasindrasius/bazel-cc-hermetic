# 2026-11-28 — `~/.bazelrc` sets `--config=coder`, undefined in this repo

**Kind:** Technical
**Source:** `docs/1-WIP/2026-11-28-bzlmod-n1-bazel9-bzlmod-skeleton.md` (PR #2, stack `#bzlmod` node 1/7)
**Asked by:** `/yolo-pr-stack` orchestrator, pass 2 of n1 — claude-opus-5-5
**Touches:** local verification commands of every `#bzlmod` node; no repo file
**Status:** Awaiting review
**Decision:** a) run local verification with `bazel --nohome_rc`; change nothing in the repo

## Question

The developer machine's `~/.bazelrc` holds `build --config=coder` and `test --config=coder`.
No rc file in this repo defines `config:coder`, so every `bazel build` / `bazel test` here fails
with `ERROR: Config value 'coder' is not defined in any .rc file`. CI is not affected (no home rc
there). How should local runs deal with it?

## Options as asked

| | Option | Consequence |
|---|---|---|
| a) **(recommended)** | Local verification runs `bazel --nohome_rc …`; the repo is unchanged | The examples stay hermetic against a user's remote-execution config; agents and the developer must remember the flag on this machine |
| b) | Define an empty `build:coder` / `test:coder` config in the repo `.bazelrc` | Works without a flag, but puts one machine's setting into a public module |
| c) | `tests/run_examples.sh` always passes `--nohome_rc` | The runner ignores every user's home rc, also on purpose-set flags (disk cache, etc.) |

**Asker's pick:** a) — the setting is the developer's machine configuration; the repo should not
know about it, and the examples must not be shaped by it.

## What was built on it

- The V3 before-output of n1 (`bazel --nohome_rc build //...`) and every later local
  verification in the `#bzlmod` run; the `[G]`/`[W]` briefs tell the Cursor agent to use
  `bazel --nohome_rc` on this machine.

## To override

- b): add two lines to `.bazelrc` (`build:coder --color=auto`, `test:coder --color=auto` or any
  harmless flag) in any node.
- c): one line in `tests/run_examples.sh` (n2).
