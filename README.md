# rattle-playground

[![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/Divij-Bhoj/rattle-playground)
[![lint](https://github.com/Divij-Bhoj/rattle-playground/actions/workflows/lint.yml/badge.svg)](https://github.com/Divij-Bhoj/rattle-playground/actions/workflows/lint.yml)

Build [Rattle](https://github.com/anthropics/rattle) from Anthropic's source in
a free GitHub Codespace, then prove, break and fix three small programs with
it. The build takes about 7½ hours on the free machine, can stop and resume,
and uses about a quarter of a month's free quota.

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

This builds the compiler from the official
[anthropics/rattle](https://github.com/anthropics/rattle) source, at commit
[`3237c1496bb7566637d2bacf51c67d8c984d4e56`](https://github.com/anthropics/rattle/commit/3237c1496bb7566637d2bacf51c67d8c984d4e56).

1. Set your codespace idle timeout to **240 minutes**, the maximum, at
   [github.com/settings/codespaces](https://github.com/settings/codespaces).
   The default is 30 minutes, which would stop the build early.
2. Click **Open in GitHub Codespaces** above, then **Create codespace**. It
   picks the 4-core machine, which free accounts can use. Setup takes a few
   minutes: it installs the tools and clones Rattle. It stops with an error
   unless the source is exactly that commit from the official repository, with
   no changed files. It doesn't download a compiler.
3. In the terminal:

   ```bash
   make build-bg   # build the compiler in the background
   make progress   # follow it; Ctrl-C stops following, not the build
   ```

   It takes about 7½ hours, longer than the idle timeout, so expect the
   codespace to stop at least once. Open it again and run `make build-bg`:
   finished stages are skipped.
4. When it's done:

   ```bash
   make verify
   ```

   The first run checks Rattle's logic and standard library too, which takes
   about 25 minutes. Then it proves the three starter programs and runs a demo
   that calls them:

   ```text
   Compiler: built from source on this machine
   ...
   max(3, 7) = 7
   max(200, 9) = 200
   safe_get(values, 2) = Some(30)
   safe_get(values, 9) = None
   binary_search(values, 40) = Some(3)
   binary_search(values, 35) = None
   ```

5. Now break something. In `starter/max_of_two/src/lib.rt`, swap the branches
   to `if x < y { x } else { y }` and run `make verify` again. Rattle refuses
   to build it, and shows the goal it couldn't prove:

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
6. **Delete the codespace when you are done**, at
   [github.com/codespaces](https://github.com/codespaces), so it stops using
   your free storage.

`make help` lists every command.

## Trust model

A proof checker is only worth as much as the program that says "proved". This
is what you trust on each path.

**If you build from source:**

- **Anthropic's repository** at the pinned commit.
- **What Rattle itself trusts.** Its README says that "the frontend's compilation
  of Rattle source to MIR is trusted", so a bug there can prove a different
  program than the one you wrote. It also trusts AnTT (the proof checker, which
  is not itself verified), the definitions and the machine model, and the
  finished `rattle` executable, which no theorem covers. The full list, with
  known holes, is in Rattle's
  [threat model](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md).
- **The toolchain**: rustup and the pinned Rust nightly, crates.io, Bazelisk,
  Bazel and the modules it downloads, gcc, and the dev container's Ubuntu image.
- **GitHub Codespaces**, or whatever machine you build on.
- **This repository's scripts.** `scripts/build.sh` runs the steps of Rattle's
  `bootstrap.sh`, so that a stopped build can resume and fit in 16 GB. It
  is about 400 lines of Bash that you can read. To leave it out, on a machine
  with 32 GB of memory, run
  [Rattle's own bootstrap](#without-this-repositorys-scripts).

**If you use the prebuilt binary:** all of the above, plus **me**
([@Divij-Bhoj](https://github.com/Divij-Bhoj), the owner of this repository) **and
the machine that built it**, unless you
[reproduce its sha256 yourself](#check-the-binary-yourself). A dishonest compiler
could print "verified" for anything, and `make verify` could not tell.

The contracts matter on both paths. A proof shows that a program meets its
contract, not that the contract says what you meant.

## Building from source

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
| Building the compiler from source | about 30 | 25% |
| The first `make verify` | about 2 | 2% |
| Each further hour with the starter programs | 4 | 3% |

A personal account's default spending limit is $0, so GitHub stops your
codespaces when the quota runs out instead of charging you. If you have ever
raised that limit, check it first. See your usage at
[github.com/settings/billing](https://github.com/settings/billing).

### Without this repository's scripts

These are Rattle's own instructions, at the same commit. They need 32 GB of
memory, rustup and gcc, and a run can't be resumed:

```bash
git clone https://github.com/anthropics/rattle.git && cd rattle
git checkout 3237c1496bb7566637d2bacf51c67d8c984d4e56
git rev-parse HEAD   # has to print the same hash
cd rattle
(cd ../antt && rustup target add x86_64-unknown-linux-musl)
./bootstrap.sh
```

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

## Optional: prebuilt binary (convenience only)

> [!WARNING]
> This binary is **not official** and **not part of the trust chain**. It comes
> from this repository's owner, not from Anthropic. If verification matters to
> you, build from source.

If you only want to look around before spending hours on a build:

```bash
make fetch    # download the prebuilt compiler
```

Setup, `make build` and `make verify` never download it. While you use it,
`make verify` says that the compiler was not built on your machine. To go back
to a build of your own, run `make build-bg`, which removes it.

The script checks the download against the sha256 in `scripts/config.sh`. That
only shows that you got the file that I published, not that the file is honest.

### Check the binary yourself

```bash
make verify-binary
```

This builds Rattle from a fresh clone, downloads the published binary without
running it, and compares the two. It takes as long as a build, and resumes if it
is stopped.

[BUILD_PROVENANCE.md](BUILD_PROVENANCE.md) records the binary's sha256, the
Rattle commit, the tool versions and the commands that built it.

### Is the build reproducible?

So far, yes. On 25 December 2026, two clean builds of the pinned commit, on separate
GitHub Actions runners and in different folders, gave the same file, and it is
the published one:
[CI run 51746449123](https://github.com/Divij-Bhoj/rattle-playground/actions/runs/51746449123),
sha256 `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`.

What that doesn't show: I started every build so far, and nobody independent has
reproduced it. Every build used the same Rust toolchain and this repository's
`scripts/build.sh`. I haven't compared it with a run of Rattle's own
`bootstrap.sh`, which needs 32 GB of memory.

## Troubleshooting

| Problem | What to do |
|---|---|
| "no machine types are available" when creating the codespace | Your account can't use the 4-core machine. Try **New with options** to see which machine types it offers; Rattle needs 16 GB of memory to run. |
| Setup or the build says "this is not the official Rattle source" | Something in `rattle-src/` differs from the pinned commit. The message says what. Move the folder away and run `make setup`. |
| `make verify` says there is no compiler | Build it with `make build-bg`. |
| `make fetch` or `make verify-binary` reports a mismatch | Don't use the prebuilt binary, and please open an issue. Building from source doesn't depend on it. |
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
  (shellcheck, shfmt), the dev container config, and that the pinned commit is on
  `anthropics/rattle`'s main branch. It runs the setup in the dev container's
  image, and checks that setup and the build refuse changed source.
- **By hand, per Rattle commit:** the [compiler workflow](.github/workflows/compiler.yml)
  builds the compiler twice from clean, and fails unless both builds and the
  published binary are the same file.

CI does not prove the starter programs; `make verify` does.

## Repository layout

| Path | Contents |
|---|---|
| `.devcontainer/` | The Codespaces config |
| `scripts/config.sh` | Pins: the Rattle commit, Bazelisk, and their checksums |
| `scripts/setup.sh` | Installs the tools and clones Rattle |
| `scripts/check-source.sh` | Stops unless Rattle's source is exactly the pinned commit |
| `scripts/check-host.sh` | Checks CPU, memory, disk and tools |
| `scripts/build.sh` | The resumable, staged build from source |
| `scripts/fetch-crates.sh` | Gets Cargo's downloads again if a resumed build lost them |
| `scripts/verify.sh` | Proves the starter programs and runs the demo |
| `scripts/fetch.sh` | Optional: downloads the prebuilt binary |
| `scripts/verify-binary.sh` | Rebuilds from source and compares with the prebuilt binary |
| `BUILD_PROVENANCE.md` | How the prebuilt binary was built |
| `starter/` | The starter programs |

## Credits and license

[Rattle](https://github.com/anthropics/rattle) is © 2026 Anthropic PBC,
licensed under the Apache License 2.0. This repository does not include
Rattle's source; it clones it at a pinned commit. The optional prebuilt binary
in this repository's releases is built from that source, unmodified, and comes
with Rattle's license and notice. `starter/max_of_two` is adapted from Rattle's
`tests/programs/separate/a`. See [NOTICE](NOTICE).

This project is licensed under the [Apache License 2.0](LICENSE).

Built with [Claude Code](https://claude.com/claude-code).
