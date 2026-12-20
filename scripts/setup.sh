#!/usr/bin/env bash
# Installs the tools that Rattle needs and clones Rattle at the pinned commit.
# The dev container runs this once when it is created. It is safe to run again.

set -euo pipefail
# shellcheck source=scripts/config.sh
source "$(dirname "$0")/config.sh"

say() { printf '\n==> %s\n' "$*"; }

say "System packages (gcc, git, curl)"
if ! command -v gcc > /dev/null || ! command -v git > /dev/null || ! command -v curl > /dev/null; then
  sudo apt-get update -q
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -yq --no-install-recommends \
    build-essential ca-certificates curl git
else
  echo "already installed"
fi

say "rustup"
if ! command -v rustup > /dev/null; then
  # No default toolchain: Rattle's antt/rust-toolchain.toml picks its own nightly.
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs |
    sh -s -- -y --profile minimal --default-toolchain none --no-modify-path
else
  echo "already installed: $(rustup --version 2> /dev/null)"
fi

say "Bazelisk $BAZELISK_VERSION, as bazel"
mkdir -p "$HOME/.local/bin"
if ! echo "$BAZELISK_SHA256  $HOME/.local/bin/bazel" | sha256sum --check --status 2> /dev/null; then
  tmp=$(mktemp)
  curl -sSfL -o "$tmp" \
    "https://github.com/bazelbuild/bazelisk/releases/download/$BAZELISK_VERSION/bazelisk-linux-amd64"
  echo "$BAZELISK_SHA256  $tmp" | sha256sum --check --quiet
  install -m 755 "$tmp" "$HOME/.local/bin/bazel"
  rm -f "$tmp"
else
  echo "already installed"
fi

say "Rattle at ${RATTLE_COMMIT:0:12}"
if [ "$(git -C "$RATTLE_SRC" rev-parse HEAD 2> /dev/null)" = "$RATTLE_COMMIT" ]; then
  echo "already cloned"
else
  if [ -e "$RATTLE_SRC" ] && [ ! -d "$RATTLE_SRC/.git" ]; then
    echo "error: $RATTLE_SRC exists but is not a git checkout. Move it away and run this again." >&2
    exit 1
  fi
  git init -q "$RATTLE_SRC"
  git -C "$RATTLE_SRC" remote get-url origin > /dev/null 2>&1 ||
    git -C "$RATTLE_SRC" remote add origin "$RATTLE_REPO"
  # A shallow fetch of one commit keeps the download small.
  git -C "$RATTLE_SRC" fetch -q --depth 1 origin "$RATTLE_COMMIT"
  git -C "$RATTLE_SRC" -c advice.detachedHead=false checkout -q --force FETCH_HEAD
fi

say "AnTT syntax highlighting for VS Code"
# A grammar-only extension: the manifest is ours, the grammar is Rattle's.
ext=$HOME/.vscode-remote/extensions/rattle-playground.antt-grammar-0.1.0
if [ -d "$HOME/.vscode-remote" ] || [ -n "${CODESPACES:-}" ]; then
  mkdir -p "$ext"
  cp "$PLAYGROUND_ROOT/.devcontainer/antt-grammar/package.json" "$RATTLE_SRC/antt/editors/antt.tmLanguage.json" "$ext/"
  echo "installed (reload the window if .antt files aren't highlighted)"
else
  echo "skipped: not in a codespace"
fi

say "The prebuilt compiler"
# A failed download is not fatal: make build can still build it.
bash "$PLAYGROUND_ROOT/scripts/fetch.sh" || echo "The download failed. Run make fetch to retry, or make build."

say "Rust toolchain for AnTT (the first run downloads a nightly)"
# With no argument, `rustup toolchain install` installs what rust-toolchain.toml names.
(cd "$RATTLE_SRC/antt" && rustup toolchain install && rustup target add x86_64-unknown-linux-musl)

say "Setup done"
if [ -x "$RATTLE_SRC/rattle/build/rattle" ]; then
  cat << 'EOF'
Next:
  make verify   # prove the three starter programs and run the demo
EOF
else
  cat << 'EOF'
Next:
  make check    # does this machine have enough cores, memory and disk?
  make build    # build the Rattle compiler (hours; can resume)
EOF
fi
