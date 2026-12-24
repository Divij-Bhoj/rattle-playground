# shellcheck shell=bash
# shellcheck disable=SC2034 # The scripts that source this file use these.
# Versions that the playground pins. Other scripts source this file.

# The Rattle commit to clone and build (main on 2026-12-17).
RATTLE_REPO=https://github.com/anthropics/rattle.git
RATTLE_COMMIT=3237c1496bb7566637d2bacf51c67d8c984d4e56

# scripts/build.sh runs the same steps as Rattle's bootstrap.sh, one stage at a
# time. If the pinned bootstrap.sh changes, those steps may be out of date, so
# build.sh refuses to run until this checksum is updated after a review.
RATTLE_BOOTSTRAP_SHA256=82bbbe8df00de2a233756fd8ff82f5ec02373d0a414b0c2dbfbabb9efe449046

# Bazelisk, installed as `bazel`. It downloads the Bazel version that
# Rattle's .bazelversion names.
BAZELISK_VERSION=v1.31.0
BAZELISK_SHA256=37c6c243a5a0d2cb6a16a74012c108c47ae9eb5c0455251881e66e7f393a4ce1

# The optional prebuilt compiler for RATTLE_COMMIT, from this repository's
# release PG_RELEASE_TAG. It is unofficial, and nothing downloads it unless you
# run `make fetch`. BUILD_PROVENANCE.md says how it was built. An empty checksum
# means that none is published.
PG_RELEASE_REPO=Divij-Bhoj/rattle-playground
PG_RELEASE_TAG=compiler-${RATTLE_COMMIT:0:7}
RATTLE_BIN_SHA256=f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0

# Where things live, relative to the repository root.
PLAYGROUND_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# PG_RATTLE_SRC puts Rattle elsewhere. Rattle's scripts can't handle a path
# with a space in it, so use this if this folder's path has one.
RATTLE_SRC=${PG_RATTLE_SRC:-$PLAYGROUND_ROOT/rattle-src}
STATE_DIR=${PG_STATE_DIR:-$PLAYGROUND_ROOT/.playground}
# The sha256 of the compiler that build.sh built here, so that make verify can
# tell it from a downloaded one.
BUILT_HERE=$STATE_DIR/built-from-source.sha256

export PATH=$HOME/.local/bin:$HOME/.cargo/bin:$PATH
