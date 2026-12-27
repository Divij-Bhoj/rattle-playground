#!/usr/bin/env bash
# Proves the starter programs and runs the demo; --demo only runs the demo.
# Needs the compiler that `make build` builds from source. Building a Rattle crate proves it, so
# a passing build means every proof checked.

set -euo pipefail
# shellcheck source=scripts/config.sh
source "$(dirname "$0")/config.sh"

if [ ! -x "$RATTLE_SRC/rattle/build/rattle" ]; then
  echo "error: there is no compiler yet. Build it from source with make build-bg." >&2
  exit 1
fi

bash "$PLAYGROUND_ROOT/scripts/check-source.sh"

# Say whose compiler this is. Anything that build.sh didn't build here counts
# as someone else's.
compiler_sha=$(sha256sum "$RATTLE_SRC/rattle/build/rattle" | cut -d ' ' -f 1)
if [ -f "$BUILT_HERE" ] && [ "$(cat "$BUILT_HERE")" = "$compiler_sha" ]; then
  origin="built from source on this machine"
else
  origin="NOT built on this machine"
fi
echo "Compiler: $origin"
echo "  sha256 $compiler_sha"
if [ "$origin" = "NOT built on this machine" ]; then
  cat << 'WARNING'

  WARNING: you are trusting whoever built this compiler. A dishonest one could
  accept any proof. If verification matters to you, run make build-bg.

WARNING
fi

cd "$PLAYGROUND_ROOT/starter"

# starter/MODULE.bazel points at ../rattle-src. When PG_RATTLE_SRC moved the
# checkout, point Bazel at the real one.
# checked=off: always check Rattle's logic and library here, and never take
# someone else's proof results for them.
flags=(--define checked=off)
if [ "$RATTLE_SRC" != "$PLAYGROUND_ROOT/rattle-src" ]; then
  flags+=("--override_module=rattle=$RATTLE_SRC/rattle")
fi

if [ "${1:-}" = --demo ]; then
  exec bazel run "${flags[@]}" //demo
fi

echo "==> Proving the starter programs"
echo "    (The first time also checks Rattle's logic and standard library, which"
echo "    takes about 25 minutes on 4 cores. Later runs only redo what changed.)"
bazel build "${flags[@]}" //...

echo
echo "==> All proofs checked, by a compiler $origin. Running the demo:"
# Bazel's messages go to stderr, so only the demo's own output is captured.
output=$(bazel run "${flags[@]}" --ui_event_filters=-info --noshow_progress //demo)
echo "$output"

if [ "$output" = "$(cat demo/expected.txt)" ]; then
  echo
  echo "==> The demo printed what demo/expected.txt says. Everything works."
else
  echo
  echo "==> The demo's output differs from demo/expected.txt:" >&2
  diff <(echo "$output") demo/expected.txt >&2 || true
  exit 1
fi
