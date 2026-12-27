# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.3.0] - 2026-12-27

A new trust model. Two Reddit commenters pointed out that 0.2.0 told people to
run an unofficial prebuilt compiler, which could have printed "verified" for
anything. They were right. Thank you.

If you used 0.2.0, your compiler came from this repository, not from a build of
yours. To replace it, update your checkout and run `make build-bg`.

### Changed

- **Building from the official source is now the default.** Setup no longer
  downloads a compiler.
- **The prebuilt binary is optional**, only comes with `make fetch`, and is
  labelled as unofficial and not part of the trust chain, in the README, in the
  script and in `make verify`.
- `make verify` says whether the compiler was built on this machine.
- `make fetch` won't replace a compiler or a build that is already there.
- The compiler workflow builds twice from clean, in parallel, and fails unless
  both builds and the published binary are the same file. Its actions are
  pinned by commit.

### Added

- A "Trust model" section in the README, which says what you trust on each path.
- `BUILD_PROVENANCE.md`: the binary's sha256, the Rattle commit, the tool
  versions and the build commands.
- `scripts/verify-binary.sh` (`make verify-binary`) builds from a fresh clone
  and compares the result with the published binary.
- `scripts/check-source.sh`: setup, the build and `make verify` stop unless
  Rattle's source is the official repository at the full pinned commit, with no
  changed, added, removed or hidden files.
- CI runs the setup in the dev container's image, checks that changed source is
  refused, and checks that the pinned commit is on Rattle's main branch.

### Removed

- **The downloaded proof results** (`checked.tar.gz`), from the scripts and from
  the release. With them, `make verify` skipped checking Rattle's logic and
  standard library and took this repository's word for it. Rattle's threat model
  warns that such results can make any claim pass. It now always checks them,
  which takes about 25 minutes the first time instead of 3.

### Fixed

- 0.2.0's comments said that public CI built the published binary. It was built
  in, and uploaded from, the owner's codespace, and CI builds matched it later.
- A build that resumed at stage 2 on another machine, or after the container was
  rebuilt, failed because Cargo's downloads were gone. It now gets them again, at
  the versions and checksums in the lock file.
- Setup trusted an existing `rattle-src/` by its commit alone, and didn't check
  the repository or look for changed files.

## [0.2.0] - 2026-12-22

The playground now works on a free GitHub account, in minutes instead of hours.

### Added

- A prebuilt compiler. Setup downloads it, with the proof results for
  Rattle's logic and standard library, from the release `compiler-3237c14`,
  checked against sums pinned in `scripts/config.sh`. `make fetch` does the
  same by hand.
- The compiler is reproducible: builds on a desktop PC and on a free 4-core
  codespace produced the same bytes. `make build` ends by comparing your
  build with the release.
- `make verify` takes the released proof results for Rattle's library with
  `--define checked=take` instead of re-checking them; `PG_RECHECK=1` checks
  everything.
- The `compiler` workflow, which builds the compiler from source on free
  runners as a chain of jobs, checks it reproduces the release, and adds
  signed build provenance.
- `.rt` files open as Rust, for basic highlighting.
- An issue form, repository topics, and a README built around trying a proof,
  breaking it, and reading Rattle's counterexample.

### Changed

- `scripts/check-host.sh` checks only what using the compiler needs once one
  is installed, so a new codespace no longer starts with a FAIL about disk
  space that only a build needs. Low disk is now a warning.
- The dev container now asks for the 4-core / 16 GB codespace, which free
  accounts can use, instead of 8-core / 32 GB, which they can't.
- `make build` uses a low-memory mode below 30 GiB: it caps parallel compiler
  processes by memory. Measured: 7 h 30 min on the free 4-core codespace
  (peak 10.4 GiB), and 2 h 56 min on a 12-core desktop capped at 12 GiB.
- The README's time and quota figures now come from those measured builds.
- The dev container no longer installs the Bazel extension, whose Buildifier
  check failed every time a codespace started.
- `scripts/check-host.sh` accepts 4 cores and 15 GB of free disk, and refuses
  a Rattle checkout whose path contains spaces, which Rattle's scripts can't
  handle. `PG_RATTLE_SRC` puts the checkout somewhere else.

### Fixed

- The starter proofs and the demo are now checked against a real build of the
  pinned compiler, on a desktop and in a codespace; all pass.
- NOTICE named `starter/max` instead of `starter/max_of_two`.
- `make verify` and `make demo` now find Rattle when `PG_RATTLE_SRC` moves
  the checkout.

## [0.1.0] - 2026-12-20

First release. The build and the starter proofs have not yet been run in a
real codespace.

### Added

- Dev container that asks for an 8-core / 32 GB codespace, installs gcc,
  rustup and Bazelisk (as `bazel`), and clones Rattle at commit `3237c14`.
- `scripts/check-host.sh`, which checks CPU, memory, disk and tool versions.
- `scripts/build.sh`, a staged build of the Rattle compiler that resumes after
  an interruption, with a time and free-quota estimate, a heartbeat, optional
  swap, and a background mode.
- Three starter programs with contracts and proofs (`max_of_two`, `safe_get`,
  `binary_search`), a demo, and `make verify`.
- README with quick start, quota guidance and troubleshooting.
- CI that lints the scripts and the dev container config.
- Apache-2.0 license and a NOTICE that credits Rattle.

[Unreleased]: https://github.com/Divij-Bhoj/rattle-playground/compare/v0.3.0...HEAD
[0.3.0]: https://github.com/Divij-Bhoj/rattle-playground/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/Divij-Bhoj/rattle-playground/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/Divij-Bhoj/rattle-playground/releases/tag/v0.1.0
