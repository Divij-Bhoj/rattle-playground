#!/usr/bin/env bash
# Proves the starter programs and runs the demo. Needs the compiler from
# `make build`. Building a Rattle crate proves it, so a passing build means
# every proof checked.

set -euo pipefail
# shellcheck source=scripts/config.sh
source "$(dirname "$0")/config.sh"

if [ ! -x "$RATTLE_SRC/rattle/build/rattle" ]; then
  echo "error: there is no compiler yet. Run make build first." >&2
  exit 1
fi

cd "$PLAYGROUND_ROOT/starter"

echo "==> Proving the starter programs"
echo "    (The first time also checks Rattle's logic and standard library, which"
echo "    takes several minutes. Later runs only redo what changed.)"
bazel build //...

echo
echo "==> All proofs checked. Running the demo:"
# Bazel's messages go to stderr, so only the demo's own output is captured.
output=$(bazel run --ui_event_filters=-info --noshow_progress //demo)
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
