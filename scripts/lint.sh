#!/usr/bin/env bash
# Lints the scripts and config. CI runs this; the full Rattle build is too big
# for free CI runners, so nothing here builds or proves anything.
#
# Needs shellcheck, shfmt and jq. Without them installed, it runs shellcheck and
# shfmt through uvx if that is available.

set -euo pipefail
cd "$(dirname "$0")/.."

tool() {
  if command -v "$1" > /dev/null; then
    "$@"
  elif command -v uvx > /dev/null; then
    uvx --quiet --from "$1-py" "$@"
  else
    echo "error: $1 is not installed" >&2
    return 1
  fi
}

die() {
  echo "error: $*" >&2
  exit 1
}

scripts=(scripts/*.sh)

echo "shellcheck"
tool shellcheck --severity=warning --external-sources "${scripts[@]}"

echo "shfmt"
tool shfmt --diff --indent 2 --space-redirects --case-indent "${scripts[@]}"

echo "devcontainer.json"
jq empty .devcontainer/devcontainer.json
for key in cpus memory storage; do
  jq -e ".hostRequirements.$key" .devcontainer/devcontainer.json > /dev/null ||
    die "devcontainer.json has no hostRequirements.$key"
done

echo "pins"
# shellcheck source=scripts/config.sh
source scripts/config.sh
[[ $RATTLE_REPO == https://github.com/anthropics/rattle.git ]] || die "RATTLE_REPO is not the official repository"
[[ $RATTLE_COMMIT =~ ^[0-9a-f]{40}$ ]] || die "RATTLE_COMMIT is not a full sha"
[[ $RATTLE_BOOTSTRAP_SHA256 =~ ^[0-9a-f]{64}$ ]] || die "bad RATTLE_BOOTSTRAP_SHA256"
[[ $BAZELISK_SHA256 =~ ^[0-9a-f]{64}$ ]] || die "bad BAZELISK_SHA256"

echo "All lints passed."
