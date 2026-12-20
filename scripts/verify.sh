#!/usr/bin/env bash
# Proves the starter programs and runs the demo; --demo only runs the demo.
# Needs the compiler from `make build`. Building a Rattle crate proves it, so
# a passing build means every proof checked.

set -euo pipefail
# shellcheck source=scripts/config.sh
source "$(dirname "$0")/config.sh"

if [ ! -x "$RATTLE_SRC/rattle/build/rattle" ]; then
  echo "error: there is no compiler yet. Run make fetch to download it, or make build." >&2
  exit 1
fi

cd "$PLAYGROUND_ROOT/starter"

# starter/MODULE.bazel points at ../rattle-src. When PG_RATTLE_SRC moved the
# checkout, point Bazel at the real one.
flags=()
if [ "$RATTLE_SRC" != "$PLAYGROUND_ROOT/rattle-src" ]; then
  flags+=("--override_module=rattle=$RATTLE_SRC/rattle")
fi

# With the released compiler and its proof results, take the logic's and the
# library's results instead of checking them again: minutes instead of half an
# hour. Your own programs are always proved. PG_RECHECK=1 checks everything.
if [ -z "${PG_RECHECK:-}" ] && [ -n "$RATTLE_BIN_SHA256" ] &&
  [ -n "$(compgen -G "$RATTLE_SRC/rattle/build/checked/*.tar")" ] &&
  echo "$RATTLE_BIN_SHA256  $RATTLE_SRC/rattle/build/rattle" | sha256sum --check --status; then
  flags+=(--define checked=take)
fi

if [ "${1:-}" = --demo ]; then
  exec bazel run "${flags[@]}" //demo
fi

echo "==> Proving the starter programs"
if [[ " ${flags[*]} " != *" checked=take "* ]]; then
  echo "    (The first time also checks Rattle's logic and standard library, which"
  echo "    takes a while. Later runs only redo what changed.)"
fi
bazel build "${flags[@]}" //...

echo
echo "==> All proofs checked. Running the demo:"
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
