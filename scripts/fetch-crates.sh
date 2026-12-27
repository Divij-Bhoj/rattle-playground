#!/usr/bin/env bash
# Downloads the crates that stage 0 used, if they are no longer in Cargo's
# folder (~/.cargo). build.sh runs this before stage 2.
#
# Stage 2 runs Cargo offline and relies on what stage 0 downloaded. If the
# container was rebuilt since then, or the build moved to another machine, that
# is gone. The versions and checksums come from stage 0's lock file, and
# --locked makes Cargo stop rather than change it.

set -euo pipefail
# shellcheck source=scripts/config.sh
source "$(dirname "$0")/config.sh"

rattle=$RATTLE_SRC/rattle
# The same options as build_antt in Rattle's bootstrap/steps.sh.
env -C "$RATTLE_SRC/antt" cargo fetch --locked --target x86_64-unknown-linux-musl \
  --config "resolver.lockfile-path='$rattle/build/cargo/antt/Cargo.lock'" \
  --config "patch.crates-io.mimalloc.path='$rattle/bootstrap/image/for-antt'"
