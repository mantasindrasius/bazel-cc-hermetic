# 2026-11-28 — Is Zephyr-on-Bazel one node, or a stack of its own?

**Kind:** Product
**Source:** `docs/1-WIP/2026-11-28-cortexm-n3-nrf52-zephyr.md` (PR #26, stack `#cortexm` node 3/3)
**Asked by:** `/plan-pr-stack` pass 2 of n3 — planning fork, claude-opus-5-5
**Touches:** `examples/nrf52_zephyr/**`, the `#cortexm` stack shape
**Status:** Answered by the developer

## Question

The developer asked for Zephyr on the nRF52840 "as a separate later node". The planned route is an
**export**: a `bazel run //:zephyr_gen` tool configures Zephyr v4.4.2 once with Zephyr's own CMake
and writes the result into a checked-in `zephyr.generated.BUILD` + `generated/` (the `board_gen`
pattern), and Bazel compiles and links it in one pass (`CONFIG_ISR_TABLES_LOCAL_DECLARATION`, no
userspace, no device deps). The generator needs, hermetically:

- **cmake** and **ninja** binaries (new pinned archives per host);
- **Python** with Zephyr's script requirements — at least PyYAML, pyelftools, packaging and
  jsonschema/pykwalify — which means `rules_python` + a pip lock (a new `bazel_dep`);
- an **exporter** from CMake's compile commands and Zephyr's generated tree to a BUILD file, with
  the per-file flags Zephyr's CMake uses.

Each of the three is green-sized on its own. Planning could not probe Zephyr's CMake here (no
hermetic cmake or Python on the machine, and disk at 0.8–7 GB free while other stages ran), so
the size is estimated, not measured. Should n3 stay one node, or become a stack?

## Options as asked

| | Option | Consequence |
|---|---|---|
| a) | Keep n3 as one complexity-5 node in `#cortexm` | One PR with three new tool dependencies, a generator and the example; its `[G]` likely needs the retry row and may hit the turn cap |
| b) **(recommended)** | Split Zephyr into its own stack `#zephyr` on top of `#cortexm`: n1 hermetic cmake + ninja + Python (`rules_python`, pip lock) as runnable tools with smoke tests; n2 the exporter and checked-in output with the up-to-date test; n3 the app and the Renode test | Each node green-sized and reviewable; `#cortexm` n3 is closed (or re-scoped to the tools node); the developer's "separate later node" becomes a separate later stack |
| c) | Build-time CMake via `rules_foreign_cc` | Rejected: host Python and tools inside actions break hermeticity (`AGENTS.md` § NEVER — no host fallback) |

**Asker's pick:** b) — the three hermetic tool dependencies are each a PR's worth of work and
review, and the exporter's shape depends on what the tools node proves.

## What was built on it

The n3 red commit (`examples/nrf52_zephyr`): pins for Zephyr v4.4.2 and its three modules, the
generator stub, a placeholder `zephyr.generated.BUILD`, the app and its tests. They serve either
option: under b) they move to `#zephyr` n2/n3 unchanged.

## To override

- **a)**: nothing to undo — n3's green implements the whole route.
- **b)**: re-plan with `/plan-pr-stack` (`#zephyr`); close or retitle PR #26.

## Developer answer

**Decision:** keep Zephyr as `#cortexm` n3 (PR #26) — not a separate `#zephyr` stack, not dropped.
**Answered by:** the developer, 2026-11-28, through the `/yolo-pr-stack` orchestrator.

Consequences for green: n3 owns the three hermetic tools (cmake, ninja, Python with a pip lock)
and the exporter, inside this PR. Each new archive is pinned with sha256 and uses a release at
least two weeks old. The node stays complexity 5, and it lands after n2.
