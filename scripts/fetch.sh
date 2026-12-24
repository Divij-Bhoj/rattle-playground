#!/usr/bin/env bash
# Optional, for convenience only: downloads this repository's prebuilt Rattle
# compiler, to look around without building it for hours. Nothing runs this
# unless you do (`make fetch`).
#
# The binary is unofficial and not part of the trust chain. The sha256 in
# scripts/config.sh only shows that the download is the file that this
# repository published, not that the file is honest. To check that, rebuild it:
# scripts/verify-binary.sh. See BUILD_PROVENANCE.md.

set -euo pipefail
# shellcheck source=scripts/config.sh
source "$(dirname "$0")/config.sh"

build=$RATTLE_SRC/rattle/build

cat << 'EOT'
WARNING: this downloads an UNOFFICIAL prebuilt compiler.

  It is not from Anthropic, and it is not part of the trust chain. You would be
  trusting this repository's owner and the machine that built it. A dishonest
  compiler could print "verified" for anything.
  If verification matters to you, build from source instead: make build-bg

EOT

if [ -z "$RATTLE_BIN_SHA256" ]; then
  echo "error: no prebuilt compiler is published for Rattle ${RATTLE_COMMIT:0:7}. Run make build-bg." >&2
  exit 1
fi
bash "$PLAYGROUND_ROOT/scripts/check-source.sh"

if echo "$RATTLE_BIN_SHA256  $build/rattle" | sha256sum --check --status 2> /dev/null; then
  echo "A compiler with the published sha256 is already in place."
  exit 0
fi
if [ -e "$build/rattle" ] || [ -f "$STATE_DIR/stage-0.done" ]; then
  echo "error: there is already a compiler or a build in $build." >&2
  echo "This won't replace your own build with a download." >&2
  exit 1
fi

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
echo "Downloading 112 MB from the release $PG_RELEASE_TAG of $PG_RELEASE_REPO."
curl -sSfL --retry 3 -o "$tmp" \
  "https://github.com/$PG_RELEASE_REPO/releases/download/$PG_RELEASE_TAG/rattle"
if ! echo "$RATTLE_BIN_SHA256  $tmp" | sha256sum --check --status; then
  echo "error: the download doesn't match the sha256 in scripts/config.sh, so it was thrown away." >&2
  exit 1
fi
mkdir -p "$build"
install -m 755 "$tmp" "$build/rattle"
echo "Installed the prebuilt compiler (sha256 $RATTLE_BIN_SHA256)."
echo "make verify will remind you that it wasn't built on this machine."
