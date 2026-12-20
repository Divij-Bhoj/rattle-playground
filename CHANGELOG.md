# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### Changed

- The dev container now asks for the 4-core / 16 GB codespace, which free
  accounts can use, instead of 8-core / 32 GB, which they can't.
- `make build` uses a low-memory mode below 30 GiB: it caps parallel compiler
  processes by memory. A full bootstrap built this way under a 12 GiB cap
  peaked at 7.5 GiB and took 2 h 56 min on a 12-core laptop.
- The README's time and quota figures now come from that measured build.
- `scripts/check-host.sh` accepts 4 cores and 15 GB of free disk, and refuses
  a Rattle checkout whose path contains spaces, which Rattle's scripts can't
  handle. `PG_RATTLE_SRC` puts the checkout somewhere else.

### Fixed

- The starter proofs and the demo are now checked against a real build of the
  pinned compiler; all pass.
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

[Unreleased]: https://github.com/Divij-Bhoj/rattle-playground/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/Divij-Bhoj/rattle-playground/releases/tag/v0.1.0
