# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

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
