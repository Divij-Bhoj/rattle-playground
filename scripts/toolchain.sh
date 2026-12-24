#!/usr/bin/env bash
# Prints the exact source and tool versions that a build here uses, for
# BUILD_PROVENANCE.md. Run it after setup.

set -euo pipefail
# shellcheck source=scripts/config.sh
source "$(dirname "$0")/config.sh"

row() { printf '%-22s %s\n' "$1" "$2"; }

row "rattle repository" "$RATTLE_REPO"
row "rattle commit" "$(git -C "$RATTLE_SRC" rev-parse HEAD)"
row "playground commit" "$(git -C "$PLAYGROUND_ROOT" rev-parse HEAD 2> /dev/null || echo unknown)"
row "os" "$(. /etc/os-release && echo "$PRETTY_NAME")"
row "kernel" "$(uname -r)"
row "cores" "$(nproc)"
row "memory" "$(awk '/^MemTotal/ { printf "%.1f GiB", $2 / 1048576 }' /proc/meminfo)"
[ -z "${ImageVersion:-}" ] || row "runner image" "${ImageOS:-} $ImageVersion"
# rustup picks the toolchain that antt/rust-toolchain.toml names.
row "rustup" "$(rustup --version 2> /dev/null)"
row "rust toolchain" "$(sed -n 's/^channel = "\(.*\)"/\1/p' "$RATTLE_SRC/antt/rust-toolchain.toml")"
row "rustc" "$(cd "$RATTLE_SRC/antt" && rustc --version)"
row "rustc llvm" "$(cd "$RATTLE_SRC/antt" && rustc -vV | sed -n 's/^LLVM version: //p')"
row "cargo" "$(cd "$RATTLE_SRC/antt" && cargo --version)"
row "bazelisk" "$BAZELISK_VERSION (sha256 $BAZELISK_SHA256)"
row "bazel" "$(cd "$RATTLE_SRC/rattle" && bazel --version)"
row "gcc" "$(gcc --version | sed -n 1p)"
row "ld" "$(ld --version | sed -n 1p)"
row "bash" "$BASH_VERSION"
row "coreutils" "$(sha256sum --version | sed -n 1p)"
