#!/usr/bin/env bash
# Downloads the prebuilt Rattle compiler and the library's proof results, so
# you can prove programs in minutes instead of building the compiler for hours.
# Both are checked against the sha256 sums pinned in scripts/config.sh.
#
# They come from this repository's releases, built from source in public CI
# (.github/workflows/compiler.yml). To check that yourself:
#   gh attestation verify rattle-src/rattle/build/rattle -R Divij-Bhoj/rattle-playground
# or rebuild it from source with `make build`, which ends by comparing sums.

set -euo pipefail
# shellcheck source=scripts/config.sh
source "$(dirname "$0")/config.sh"

build=$RATTLE_SRC/rattle/build
url=https://github.com/$PG_RELEASE_REPO/releases/download/$PG_RELEASE_TAG

if [ -n "${PG_NO_FETCH:-}" ]; then
  echo "PG_NO_FETCH is set, so nothing is downloaded."
  exit 0
fi
if [ -z "$RATTLE_BIN_SHA256" ] || [ -z "$RATTLE_CHECKED_SHA256" ]; then
  echo "There is no prebuilt compiler for Rattle ${RATTLE_COMMIT:0:7} yet. Run make build to build it."
  exit 0
fi
if [ ! -d "$RATTLE_SRC/rattle" ]; then
  echo "error: Rattle isn't cloned yet. Run make setup first." >&2
  exit 1
fi
mkdir -p "$build"

# download NAME SHA256 DEST: fetches NAME from the release and checks it.
download() {
  local tmp
  tmp=$(mktemp)
  # shellcheck disable=SC2064 # Expand now: tmp is local.
  trap "rm -f '$tmp'" RETURN
  curl -sSfL --retry 3 -o "$tmp" "$url/$1"
  if ! echo "$2  $tmp" | sha256sum --check --status; then
    echo "error: $1 from $url doesn't match the sha256 in scripts/config.sh" >&2
    return 1
  fi
  install -m "${4:-644}" "$tmp" "$3"
}

if echo "$RATTLE_BIN_SHA256  $build/rattle" | sha256sum --check --status 2> /dev/null; then
  echo "The compiler is already in place."
else
  echo "Downloading the Rattle compiler (110 MB)."
  download rattle "$RATTLE_BIN_SHA256" "$build/rattle" 755
fi

if [ -f "$build/checked/.sha256" ] && [ "$(cat "$build/checked/.sha256")" = "$RATTLE_CHECKED_SHA256" ]; then
  echo "The library's proof results are already in place."
else
  echo "Downloading the proof results for Rattle's library (570 MB)."
  download checked.tar.gz "$RATTLE_CHECKED_SHA256" "$build/checked.tar.gz"
  rm -rf "$build/checked"
  tar -xzf "$build/checked.tar.gz" -C "$build"
  rm -f "$build/checked.tar.gz"
  echo "$RATTLE_CHECKED_SHA256" > "$build/checked/.sha256"
fi

echo "Done: the compiler is $build/rattle (sha256 ${RATTLE_BIN_SHA256:0:16}...)."
