#!/usr/bin/env bash
# Checks this repository's prebuilt compiler: builds Rattle from a fresh clone
# of the official source, downloads the published binary, and compares the two.
#
#   verify-binary.sh               build (hours), then compare
#   verify-binary.sh --build-only  build, but don't download or compare
#   verify-binary.sh --fresh       throw away an earlier run's folder first
#
# It works in .playground/verify-binary (PG_VERIFY_DIR changes that), apart from
# your own rattle-src/, and never runs the published binary. If it is stopped,
# run it again and it resumes.
#
# Exits 0 if they are the same file, 1 if they differ, 2 if it couldn't tell.

set -uo pipefail
# shellcheck source=scripts/config.sh
source "$(dirname "$0")/config.sh"

fail() {
  echo "error: $*" >&2
  exit 2
}

build_only='' fresh=''
for option in "$@"; do
  case $option in
    --build-only) build_only=1 ;;
    --fresh) fresh=1 ;;
    *) fail "unknown option $option (see the top of scripts/verify-binary.sh)" ;;
  esac
done

work=${PG_VERIFY_DIR:-$PLAYGROUND_ROOT/.playground/verify-binary}
[ -z "$fresh" ] || rm -rf "$work/rattle-src" "$work/state"
mkdir -p "$work" || fail "can't write to $work"
work=$(cd "$work" && pwd)
export PG_RATTLE_SRC=$work/rattle-src PG_STATE_DIR=$work/state

if [ -e "$PG_STATE_DIR/stage-0.done" ]; then
  echo "==> Resuming the build in $work"
else
  # An unfinished first stage leaves files behind. Start from nothing.
  rm -rf "$PG_RATTLE_SRC" "$PG_STATE_DIR"
  echo "==> Building from a fresh clone in $work"
fi
bash "$PLAYGROUND_ROOT/scripts/setup.sh" || fail "the setup failed"
mkdir -p "$PG_STATE_DIR"
bash "$PLAYGROUND_ROOT/scripts/toolchain.sh" | tee "$work/toolchain.txt" || fail "a tool is missing"
bash "$PLAYGROUND_ROOT/scripts/build.sh" || fail "the build failed or was stopped. Run this again to resume."
# The source has to be untouched after the build too.
bash "$PLAYGROUND_ROOT/scripts/check-source.sh" || fail "the source changed during the build"

built=$(sha256sum "$PG_RATTLE_SRC/rattle/build/rattle" | cut -d ' ' -f 1)
echo "$built" > "$work/built.sha256"
echo
echo "Built from source:  $built"
[ -z "$build_only" ] || exit 0

[ -n "$RATTLE_BIN_SHA256" ] || fail "no prebuilt binary is published for this commit, so there is nothing to compare"
curl -sSfL --retry 3 -o "$work/published" \
  "https://github.com/$PG_RELEASE_REPO/releases/download/$PG_RELEASE_TAG/rattle" ||
  fail "couldn't download the published binary from the release $PG_RELEASE_TAG"
published=$(sha256sum "$work/published" | cut -d ' ' -f 1)
echo "Published binary:   $published"
echo "scripts/config.sh:  $RATTLE_BIN_SHA256"
echo
if [ "$built" = "$published" ] && [ "$built" = "$RATTLE_BIN_SHA256" ]; then
  echo "MATCH: the published binary is byte for byte what the official source builds here."
  exit 0
fi
echo "MISMATCH: do not use the published binary."
if [ "$built" != "$published" ]; then
  cmp -l "$PG_RATTLE_SRC/rattle/build/rattle" "$work/published" 2> /dev/null | wc -l |
    sed 's/$/ bytes differ (not counting a difference in length)./'
fi
echo "Please report it: https://github.com/$PG_RELEASE_REPO/issues"
exit 1
