# rattle-playground

[![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/Divij-Bhoj/rattle-playground)
[![lint](https://github.com/Divij-Bhoj/rattle-playground/actions/workflows/lint.yml/badge.svg)](https://github.com/Divij-Bhoj/rattle-playground/actions/workflows/lint.yml)

**Prove your first [Rattle](https://github.com/anthropics/rattle) program in
your browser, for free, in about 10 minutes.** No 32 GB machine, no
6-hour compiler build: one click opens a free GitHub Codespace with a
prebuilt, reproducible Rattle compiler and three starter programs to prove,
break and fix.

```rust
#[total]
pub fn max(x: u8, y: u8) -> u8
    ensures { result ≡ specs.larger x y }   // the contract
{
    if x < y { y } else { x }               // swap these, and it won't compile
}
```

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

1. Click **Open in GitHub Codespaces** above, then **Create codespace**. It
   picks the 4-core machine, which free accounts can use. Setup takes
   about 4 minutes: it installs the tools, clones Rattle at a pinned commit, and
   downloads the prebuilt compiler.
2. In the terminal:

   ```bash
   make verify
   ```

   This proves the three starter programs and runs a demo that calls them.
   It took 3 minutes in a fresh free codespace:

   ```text
   ==> All proofs checked. Running the demo:
   max(3, 7) = 7
   max(200, 9) = 200
   safe_get(values, 2) = Some(30)
   safe_get(values, 9) = None
   binary_search(values, 40) = Some(3)
   binary_search(values, 35) = None
   ```

3. Now break something. In `starter/max_of_two/src/lib.rt`, swap the branches
   to `if x < y { x } else { y }` and run `make verify` again. Rattle refuses
   to build it, and shows you the goal it couldn't prove:

   ```text
   error: change the statement, or bring in a hypothesis that rules out the
values shown — `grind_qf`: the goal does not follow.
  --> max_of_two/proofs/Lib.antt:20:72
      The hypotheses hold, and the goal fails, where it asks for
      `max-ensures-as-written ... known.if-x-y.value`
      at `larger known.args.x known.args.y` = `2`, `known.if-x-y.value` = `0`,
      `known.args.y` = `2`, ... `known.args.x` = `0`
   ```

   Put it back, and it builds again. [`starter/README.md`](starter/README.md)
   walks through all three programs and has exercises.
4. **Delete the codespace when you are done**, at
   [github.com/codespaces](https://github.com/codespaces), so it stops using
   your free storage.

`make help` lists every command.

## Can I trust the prebuilt compiler?

You don't have to. Three ways to check it:

- **It's built in public.** The [compiler workflow](.github/workflows/compiler.yml)
  builds it from Rattle's source on GitHub's runners and signs
  [build provenance](https://docs.github.com/actions/security-for-github-actions/using-artifact-attestations)
  for it. Check that signature with:

  ```bash
  gh attestation verify rattle-src/rattle/build/rattle -R Divij-Bhoj/rattle-playground
  ```

- **It's reproducible.** Rattle's bootstrap builds the compiler with itself
  until two builds match byte for byte, so every machine should get the same
  file. So far:

  | Where | sha256 of `build/rattle` |
  |---|---|
  | Desktop PC, 12 cores | `f33002fbf311d44a…fdc35747e0` |
  | Free codespace, 4 cores, built over two days | `f33002fbf311d44a…fdc35747e0` |
  | GitHub Actions ([compiler workflow](.github/workflows/compiler.yml)) | listed in the release |

- **Rebuild it yourself.** `make build-bg` builds it from source in the same
  codespace (about 7½ hours on the free machine; see below) and tells you
  whether you got the same bytes.

`make verify` also takes the proof results for Rattle's logic and standard
library from the release, instead of re-checking them: 3 minutes instead
of about 25 on the free machine. Your own programs are always proved.
`PG_RECHECK=1 make verify` checks everything.

## Building the compiler from source

You don't need this to use the playground. It's for checking the release, or
for trying a Rattle commit that has no release yet.

1. Set your codespace idle timeout to the maximum first, at
   [github.com/settings/codespaces](https://github.com/settings/codespaces):
   **240 minutes**. The default (30 minutes) can stop the build.
2. Then:

   ```bash
   make check      # is this machine big enough?
   make build-bg   # build the compiler in the background
   make progress   # follow it; Ctrl-C stops following, not the build
   ```

3. If the codespace stops partway, open it again and run `make build-bg`.
   Finished stages are skipped.

Rattle's own README asks for 32 GiB of memory, which free accounts can't get.
On machines with less than 30 GiB, `make build` switches to **low-memory
mode**: it runs fewer compiler processes at once, sized by memory. Measured
runs:

| | Free codespace (4 cores, 16 GB) | Desktop PC (12 cores, capped at 12 GiB) |
|---|---|---|
| Stage 0: Cargo builds AnTT | 16 min, 9.2 GiB | 9 min, 6.5 GiB |
| Stage 1: AnTT builds the first compiler | 5 h 16 min, 9.0 GiB | 2 h 14 min, 7.2 GiB |
| Stage 2: the full compiler, with the prover | 1 h 24 min, 10.4 GiB | 23 min, 7.5 GiB |
| Stage 3: a dev build | 21 min, 6.9 GiB | 5 min, 1.8 GiB |
| Stages 4 and 5: two O3 builds, compared | 10 min, 8.7 GiB | 5 min, 2.8 GiB |
| **Total** | **about 7 h 30 min** | **2 h 56 min** |

### Free quota

A free GitHub account gets **120 core-hours** of Codespaces a month (30 hours
on the 4-core machine) and **15 GB-months** of storage.

| | Core-hours | Share of a free month |
|---|---|---|
| Trying the starter programs for an hour | 4 | 3% |
| Building the compiler from source | about 30 | 25% |

A personal account's default spending limit is $0, so GitHub stops your
codespaces when the quota runs out instead of charging you. If you have ever
raised that limit, check it first. See your usage at
[github.com/settings/billing](https://github.com/settings/billing).

### How resuming works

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
kill it. A stopped codespace does stop it. `bash scripts/build.sh --status`
shows which stages are done. The script checks the checksum of Rattle's
`bootstrap.sh` and refuses to run if the pinned commit is changed without
updating it, since its stage list must match Rattle's.

## Troubleshooting

| Problem | What to do |
|---|---|
| "no machine types are available" when creating the codespace | Your account can't use the 4-core machine. Try **New with options** to see which machine types it offers; Rattle needs 16 GB of memory to run. |
| `make verify` says there is no compiler | The download during setup failed. Run `make fetch`. |
| `make fetch` says a file doesn't match its sha256 | Don't use it. Open an issue; `make build` builds the compiler from source instead. |
| A starter proof fails after you changed it | That's the point! The build prints each goal it couldn't prove, with what is known. See [starter/README.md](starter/README.md#when-a-proof-fails). |
| The build dies with `Killed` or exit code 137 | It ran out of memory. Re-run it with fewer jobs: `PG_JOBS=1 make build-bg`. |
| The codespace stopped during the build | Open it again and run `make build-bg`. Finished stages are skipped. |
| "a build is already running" | Another build holds the lock. `make progress` follows it. |
| Nothing has printed for a long time | That's normal. Rattle says a healthy build can be silent for an hour. The build prints a heartbeat line every 5 minutes. |
| You ran out of free quota | Wait for next month. A stopped codespace keeps its files unless you delete it. |

Something else? [Open an issue](https://github.com/Divij-Bhoj/rattle-playground/issues/new/choose).
Problems with Rattle itself belong [upstream](https://github.com/anthropics/rattle/issues).

## What CI checks

- **Every push:** [lint](.github/workflows/lint.yml) checks the shell scripts
  (shellcheck, shfmt), the dev container config and the pinned versions. Run
  `make lint` to do the same locally.
- **By hand, per Rattle commit:** the [compiler workflow](.github/workflows/compiler.yml)
  builds the compiler from source, checks Rattle's standard library with it,
  and publishes both with signed provenance.

CI does not prove the starter programs on every push; `make verify` does.

## Repository layout

| Path | Contents |
|---|---|
| `.devcontainer/` | The Codespaces config |
| `scripts/config.sh` | Pins: the Rattle commit, Bazelisk, the release, and their checksums |
| `scripts/setup.sh` | Installs the tools, clones Rattle, downloads the compiler |
| `scripts/fetch.sh` | Downloads and checks the prebuilt compiler |
| `scripts/check-host.sh` | Checks CPU, memory, disk and tools |
| `scripts/build.sh` | The resumable, staged build from source |
| `scripts/verify.sh` | Proves the starter programs and runs the demo |
| `starter/` | The starter programs |

## Credits and license

[Rattle](https://github.com/anthropics/rattle) is © 2026 Anthropic PBC,
licensed under the Apache License 2.0. This repository does not include
Rattle's source; it clones it at a pinned commit. The prebuilt compiler in
this repository's releases is built from that source, unmodified, and ships
with Rattle's license and notice. `starter/max_of_two` is adapted from Rattle's
`tests/programs/separate/a`. See [NOTICE](NOTICE).

This project is licensed under the [Apache License 2.0](LICENSE).

Built with [Claude Code](https://claude.com/claude-code).
