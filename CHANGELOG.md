# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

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

[Unreleased]: https://github.com/Divij-Bhoj/rattle-playground/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/Divij-Bhoj/rattle-playground/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/Divij-Bhoj/rattle-playground/releases/tag/v0.1.0
