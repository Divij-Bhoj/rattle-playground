#!/usr/bin/env bash
# Checks that Rattle's source is exactly the official, pinned commit: cloned
# from RATTLE_REPO, with RATTLE_COMMIT checked out, and no file changed, added
# or removed. Exits 1 and says why if not. Setup, the build and make verify all
# run this, so none of them goes on with other source.
#
# It catches mistakes and a wrong download. It can't defend against someone who
# controls this machine, who could change this script too.

set -euo pipefail
# shellcheck source=scripts/config.sh
source "$(dirname "$0")/config.sh"

die() {
  {
    echo
    echo "error: this is not the official Rattle source that this repository pins."
    printf '  %s\n' "$@"
    echo "  Nothing was built or checked with it. To start over, move $RATTLE_SRC away"
    echo "  and run: make setup"
  } >&2
  exit 1
}

# Without this check, git would answer for the playground's own repository.
[ -e "$RATTLE_SRC/.git" ] || die "There is no git checkout in $RATTLE_SRC."

origin=$(git -C "$RATTLE_SRC" config --local --get remote.origin.url || true)
[ "$origin" = "$RATTLE_REPO" ] ||
  die "It was cloned from: ${origin:-(no remote)}" "Expected:           $RATTLE_REPO"

head=$(git -C "$RATTLE_SRC" rev-parse --verify --quiet 'HEAD^{commit}' || true)
[ "$head" = "$RATTLE_COMMIT" ] ||
  die "Its commit is: ${head:-(none)}" "Expected:      $RATTLE_COMMIT"

# A build writes only to folders that Rattle's .gitignore names.
changes=$(git -C "$RATTLE_SRC" -c core.fsmonitor=false -c core.fileMode=true \
  status --porcelain --untracked-files=all | head -n 10)
[ -z "$changes" ] || die "These files differ from the commit:" "$changes"

# Files with these flags are left out of git status, so a change could hide.
hidden=$(git -C "$RATTLE_SRC" ls-files -v | grep '^[a-zS]' | head -n 10 || true)
[ -z "$hidden" ] || die "git was told to ignore changes to these files:" "$hidden"

echo "Source verified: $RATTLE_REPO"
echo "  at commit $RATTLE_COMMIT, with no local changes"
