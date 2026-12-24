#!/usr/bin/env bash
# Checks that this machine can build Rattle. Exits 1 if it can't.
#
#   check-host.sh          checks for a full build of the compiler, or, once
#                          a compiler is installed, only what using it needs
#   check-host.sh --build  checks for a full build
#   check-host.sh --use    checks only what using a built compiler needs

set -uo pipefail
# shellcheck source=scripts/config.sh
source "$(dirname "$0")/config.sh"

mode=${1:-}
if [ -z "$mode" ]; then
  [ -x "$RATTLE_SRC/rattle/build/rattle" ] && mode=--use || mode=--build
fi
failed=0
ok() { printf '  ok    %s\n' "$*"; }
warn() { printf '  warn  %s\n' "$*"; }
bad() {
  printf '  FAIL  %s\n' "$*"
  failed=1
}

echo "Checking this machine for Rattle:"

arch=$(uname -m)
[ "$arch" = x86_64 ] && ok "x86-64 Linux" || bad "Rattle needs x86-64 Linux, and this is $arch"

grep -qw avx2 /proc/cpuinfo && ok "the CPU has AVX2" || bad "Rattle needs a CPU with AVX2"

cores=$(nproc)
if [ "$cores" -ge 4 ]; then
  ok "$cores cores"
else
  warn "$cores cores: the build will be slow (many hours)."
fi

mem_kib=$(awk '/^MemTotal/ { print $2 }' /proc/meminfo)
mem_gib=$((mem_kib / 1024 / 1024))
swap_kib=$(awk '/^SwapTotal/ { print $2 }' /proc/meminfo)
if [ "$mode" = --use ]; then
  [ "$mem_gib" -ge 15 ] && ok "$mem_gib GiB of memory" || bad "$mem_gib GiB of memory: using Rattle needs 16 GiB"
elif [ "$mem_gib" -ge 34 ]; then
  ok "$mem_gib GiB of memory"
elif [ "$mem_gib" -ge 30 ]; then
  # The 8-core codespace reports a little under 32 GiB.
  warn "$mem_gib GiB of memory, $((swap_kib / 1024 / 1024)) GiB of swap: enough on paper, but tight." \
    "If the build is killed for memory, see Troubleshooting in the README."
elif [ "$mem_gib" -ge 12 ]; then
  # Tested: the whole bootstrap peaked at 7.5 GiB under a 12 GiB cap.
  ok "$mem_gib GiB of memory: the build uses low-memory mode (fewer parallel jobs)"
else
  bad "$mem_gib GiB of memory: even low-memory mode needs about 12 GiB. Pick the 4-core machine type or larger."
fi

need_gb=$([ "$mode" = --use ] && echo 10 || echo 15)
free_gb=$(df -P --block-size=1G "$PLAYGROUND_ROOT" | awk 'NR == 2 { print $4 }')
# Only a warning: free space moves around while a codespace starts up.
[ "$free_gb" -ge "$need_gb" ] && ok "$free_gb GB of free disk" ||
  warn "$free_gb GB of free disk: allow at least $need_gb GB"

bash_major=${BASH_VERSINFO[0]} bash_minor=${BASH_VERSINFO[1]}
if [ "$bash_major" -gt 4 ] || { [ "$bash_major" -eq 4 ] && [ "$bash_minor" -ge 4 ]; }; then
  ok "Bash $bash_major.$bash_minor"
else
  bad "Bash $bash_major.$bash_minor: Rattle needs 4.4 or later"
fi

coreutils=$(ls --version 2> /dev/null | awk 'NR == 1 { print $NF }')
if printf '8.31\n%s\n' "$coreutils" | sort -V -C 2> /dev/null; then
  ok "GNU coreutils $coreutils"
else
  bad "GNU coreutils ${coreutils:-not found}: Rattle needs 8.31 or later"
fi

for tool in gcc git curl bazel rustup; do
  command -v "$tool" > /dev/null && ok "$tool is installed" || bad "$tool is missing: run make setup"
done

if [[ $RATTLE_SRC =~ [[:space:]] ]]; then
  bad "Rattle's path has a space, which its build scripts can't handle: $RATTLE_SRC." \
    "Move this folder, or set PG_RATTLE_SRC to a path without spaces and run make setup."
fi

if source_error=$(bash "$PLAYGROUND_ROOT/scripts/check-source.sh" 2>&1 > /dev/null); then
  ok "Rattle's source is the official commit $RATTLE_COMMIT"
else
  bad "Rattle's source failed its check:$source_error"
fi

if [ "$failed" -ne 0 ]; then
  echo "This machine is missing something above."
  exit 1
fi
echo "Looks good."
