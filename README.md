# rattle-playground

[![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/Divij-Bhoj/rattle-playground?quickstart=1)
[![lint](https://github.com/Divij-Bhoj/rattle-playground/actions/workflows/lint.yml/badge.svg)](https://github.com/Divij-Bhoj/rattle-playground/actions/workflows/lint.yml)

Try [Rattle](https://github.com/anthropics/rattle) without a 32 GB machine of
your own: build it in a GitHub Codespace on the free plan, then prove and run
three small starter programs.

> [!IMPORTANT]
> **Unofficial.** This project is not affiliated with, endorsed by, or
> supported by Anthropic. Rattle is a research preview: not security audited,
> not maintained, and not for production use. Read
> [Rattle's own README](https://github.com/anthropics/rattle) first.

## What is Rattle?

Rattle is a Rust-like systems language from Anthropic in which functions carry
`requires` and `ensures` contracts, and the compiler won't build a program until
every contract, every array index and every arithmetic operation is proved.
Contracts and proofs are written in AnTT, a dependently-typed proof assistant,
and Rattle's verified backend carries those proofs down to the x86 executable.
It aims to make formally verified, high-performance software practical,
especially when AI models write and prove most of the code.

## Quick start

1. **Set your idle timeout to the maximum first.** Go to
   [github.com/settings/codespaces](https://github.com/settings/codespaces) and
   set **Default idle timeout** to **240 minutes**. The build runs for hours,
   and the default timeout (30 minutes) can stop it.
2. Click **Open in GitHub Codespaces** above. The dev container asks for the
   4-core / 16 GB machine, which free accounts can use (see
   [Requirements](#requirements)). Setup takes a few minutes: it installs gcc,
   rustup and Bazelisk and clones Rattle at a pinned commit.
3. In the terminal:

   ```bash
   make check      # is this machine big enough?
   make build-bg   # build the compiler in the background (hours)
   make progress   # follow it; Ctrl-C stops following, not the build
   ```

4. If the codespace stops partway, open it again and run `make build-bg`.
   Finished stages are skipped (see [How resuming works](#how-resuming-works)).
5. When the build finishes:

   ```bash
   make verify     # prove the starter programs and run the demo
   ```

6. **Delete the codespace when you are done**, at
   [github.com/codespaces](https://github.com/codespaces), to stop it using
   your free storage.

`make help` lists every command.

## Requirements

- A GitHub account. A free personal account works; this stays within the free
  quota if the build succeeds on the first or second try (see below).
- A codespace with **4 cores and 16 GB** of memory or more. Rattle's own
  README asks for 32 GiB to build, which free accounts can't get. On machines
  with less than 30 GiB, `make build` switches to **low-memory mode**: it runs
  fewer compiler processes at once. The whole bootstrap, all six stages, has
  been built this way under a hard 12 GiB memory cap, and it never used more
  than 7.5 GiB (see [Expected time and quota](#expected-time-and-quota)).

That's all: the dev container installs everything else.

## Expected time and quota

| | Estimate |
|---|---|
| Setup | a few minutes |
| Building the compiler, 4 cores / 16 GB | about 3–6 hours |
| Core-hours for one full build | about 12–24 (10–20% of the free month) |
| Free quota (GitHub Free) | 120 core-hours and 15 GB-months of storage a month |
| First `make verify` | several minutes (it also checks Rattle's logic and standard library) |

**Measured:** a full low-memory build, capped at 12 GiB of memory and 2
compiler processes, took 2 h 56 min on a 12-core laptop:

| Stage | Time | Peak memory |
|---|---|---|
| 0: build AnTT, generate sources | 9 min | 6.5 GiB |
| 1: AnTT compiles the first compiler | 2 h 14 min | 7.2 GiB |
| 2: compile with the prover, link | 23 min | 7.5 GiB |
| 3: optimize | 5 min | 1.8 GiB |
| 4 and 5: rebuild with -O3, compare | 5 min | 2.8 GiB |

A codespace's cores are slower than a laptop's, so the table above allows up to
6 hours. Nobody has timed it in a codespace yet. So:

- **One full build uses about a sixth of a free month's core-hours**, so you
  have room for a retry.
- **Storage adds up while the codespace exists**, even when it is stopped. The
  build takes about 10 GB and Bazel's cache a few more, so delete the codespace when you are
  done with it.
- With a personal account's default $0 spending limit, GitHub stops your
  codespaces when the quota runs out rather than charging you. If you have
  ever set a spending limit above $0, check it first.

**Check your quota** at
[github.com/settings/billing](https://github.com/settings/billing) → usage, and
filter for Codespaces. `make build` prints an estimate before it starts.

## How resuming works

Rattle's `bootstrap.sh` builds the compiler in stages 0–5, and it deletes every
stage's output each time it starts, so an interrupted build would begin again
from scratch. `scripts/build.sh` runs the same steps, taken from Rattle's
`bootstrap/steps.sh`, one stage at a time, and records each finished stage in
`.playground/`. On a re-run:

- finished stages are skipped;
- stage 1, the stage where AnTT compiles the first compiler, picks up where it
  stopped, because Rattle keeps its work folder;
- any other stage that was cut off restarts from its own beginning.

`make build-bg` runs the build with `nohup`, so closing the browser tab doesn't
kill it. A stopped codespace does stop it, and the 240-minute idle timeout may
or may not count a running build as activity. The staged design is there so
that doesn't cost you the whole build.

`bash scripts/build.sh --status` shows which stages are done. The script checks
the checksum of Rattle's `bootstrap.sh` and refuses to run if the pinned commit
is changed without updating it, since its stage list must match Rattle's.

## The starter programs

[`starter/`](starter/README.md) has three small programs, each with a contract
and a proof, and plenty of comments:

1. **`max_of_two`**: the larger of two numbers. Your first contract and proof.
2. **`safe_get`**: an array lookup that can't read out of bounds, shown both
   ways: a `requires` that callers prove, and a checked `Option`.
3. **`binary_search`**: a loop with an invariant and a termination measure.

`make verify` proves all three and runs a demo that calls them.

## Troubleshooting

| Problem | What to do |
|---|---|
| The codespace stopped during the build | Open it again and run `make build-bg`. Finished stages are skipped. |
| `make check` says FAIL for memory | You're on the 2-core / 8 GB machine. Delete it and create a new codespace with **New with options**, choosing 4-core or larger. |
| The build dies with `Killed` or exit code 137 | It ran out of memory. Re-run it with fewer jobs: `PG_JOBS=1 make build-bg`. |
| "a build is already running" | Another build holds the lock. `make progress` follows it. |
| "bootstrap.sh differs from the one this script follows" | The Rattle pin in `scripts/config.sh` was changed. Compare Rattle's new `bootstrap.sh` with `scripts/build.sh` before updating the checksum. |
| "stages in .playground/ are from another Rattle commit" | Start over: `rm -rf .playground rattle-src/rattle/build && make build-bg`. |
| Nothing has printed for a long time | That's normal. Rattle says a healthy build can be silent for an hour. The build prints a heartbeat line every 5 minutes. |
| You ran out of free quota | Wait for the next month. Your codespace keeps the finished stages unless you delete it. |
| A starter proof fails | The build prints each open goal with what is known. See [starter/README.md](starter/README.md#when-a-proof-fails), and please open an issue. |

## What CI checks

CI lints the shell scripts (shellcheck, shfmt) and checks the dev container
config and pinned versions. It **does not** build Rattle or check the starter
proofs: that takes hours and about 10 GB of disk.
Run `make lint` to do the same checks locally.

## Repository layout

| Path | Contents |
|---|---|
| `.devcontainer/` | The Codespaces / dev container config |
| `scripts/config.sh` | Pinned versions: the Rattle commit, Bazelisk and checksums |
| `scripts/setup.sh` | Installs the tools and clones Rattle into `rattle-src/` |
| `scripts/check-host.sh` | Checks CPU, memory, disk and tools |
| `scripts/build.sh` | The resumable, staged build |
| `scripts/verify.sh` | Proves the starter programs and runs the demo |
| `starter/` | The starter programs |

## Credits and license

[Rattle](https://github.com/anthropics/rattle) is © 2026 Anthropic PBC,
licensed under the Apache License 2.0. This repository does not include
Rattle's source; it clones it at a pinned commit. `starter/max_of_two` is
adapted from Rattle's `tests/programs/separate/a`. See [NOTICE](NOTICE) for
Rattle's notice.

This project is licensed under the [Apache License 2.0](LICENSE).

Built with [Claude Code](https://claude.com/claude-code).
