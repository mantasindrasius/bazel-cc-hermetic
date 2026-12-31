# Stress tests

Manual tools, not run by CI: they take many minutes, use a lot of CPU and disk, and need the
compiler archives downloaded.

## `zig_cache_contention.sh`

Do concurrent Bazel servers that link with `zig c++` stall on a shared zig cache?

It copies the workspace template in `zig_cache_contention/` N times (so N output bases, and N
copies of zig), gives each M `cc_binary`/`cc_test` targets, and builds all of them at once with
`--jobs=16`, no disk cache and a cold zig cache (`TMPDIR` is a new folder). While they build it
watches the `zig` process trees below the servers: a tree whose total CPU time did not move for
`STALL` seconds is reported, then killed by PID so the run ends. Exit status 0 means no stall and
every server built.

```sh
N=4 M=20 tools/stress/zig_cache_contention.sh       # the parameters of the PR that added it
REPO=/path/to/older/checkout N=4 M=20 tools/stress/zig_cache_contention.sh   # a different revision
```

The script shuts the servers down but leaves its scratch directory (printed on the last line) on
disk. Delete it afterwards, outside any lock you started the run under: removing four output
bases takes minutes on a busy machine.

Run it with nothing else building on the machine: a stall is a lack of CPU time, and a machine
that is busy with other work only makes the links slow. Each server builds for about 7 minutes
on a 12-core Apple silicon machine. Free disk space for N output bases (about 1 GiB each) and
the zig caches.

Results, macOS arm64, zig 0.17.1, `N=4 M=20 JOBS=16`, cold cache:

| bazel_cc_hermetic | zig cache | result |
|---|---|---|
| `644ae80` (before #54) | one folder, `$TMPDIR/zig-cache` | stalled: 58 `zig c++` trees reported at 0 % CPU for 5 minutes or more (the first at 07:56, 10 minutes after the start) in servers 1, 2 and 4, and killed by PID; those three builds failed after 913, 913 and 1138 s; server 3 finished in 307 s. The last two links, killed by hand, had been idle for 8 min 45 s with `zig-cache/h` open |
| `c06c5fc` (`main`, per-copy folders), attempt 1 | `$TMPDIR/zig-cache/<inode>` | no stall; the servers took 440 to 498 s |
| `c06c5fc` (`main`), attempt 2 | same | no stall; the servers took 435 to 455 s |

The first row shows the stall, not its cause: the zig processes were idle with the shared cache
open, and per-copy folders made it go away in two of two runs. The lock itself was not observed.
