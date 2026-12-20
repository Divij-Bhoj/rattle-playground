#!/usr/bin/env bash
# Builds the Rattle compiler (rattle-src/rattle/build/rattle), one stage at a time.
#
# Rattle's own bootstrap.sh deletes every stage's output when it starts, so a
# codespace that stops halfway loses hours of work. This script runs the same
# steps (from Rattle's bootstrap/steps.sh) in the same order, and writes a
# marker in .playground/ after each stage. Run it again and it skips the stages
# that are done. Stage 1, the longest-running AnTT stage, also picks up inside
# itself, because Rattle's stage0.sh keeps its work folder between runs.
#
#   build.sh               build in the foreground
#   build.sh --background  build with nohup; follow it with --progress
#   build.sh --progress    follow the log
#   build.sh --status      list the stages that are done
#
# Environment: PG_FORCE=1 builds even if check-host.sh fails. PG_NO_SWAP=1
# skips adding a swap file on machines with 32 GiB or less.

set -euo pipefail
# shellcheck source=scripts/config.sh
source "$(dirname "$0")/config.sh"

mkdir -p "$STATE_DIR"
PG_LOG=$STATE_DIR/build.log
PG_SWAP=$STATE_DIR/swapfile
PG_STAGES=(0 1 2 3 4 5 final)

pg_die() {
  echo "error: $*" >&2
  exit 1
}

pg_done() { [ -f "$STATE_DIR/stage-$1.done" ]; }

pg_status() {
  local stage
  for stage in "${PG_STAGES[@]}"; do
    if pg_done "$stage"; then
      printf '  stage %-5s done %s\n' "$stage" "$(cat "$STATE_DIR/stage-$stage.done")"
    else
      printf '  stage %-5s not done\n' "$stage"
    fi
  done
}

case ${1:-} in
  --background)
    nohup bash "$0" > /dev/null 2>&1 &
    echo "Building in the background (pid $!). The log is .playground/build.log."
    echo "Follow it with: make progress   (Ctrl-C stops following, not the build)"
    exit 0
    ;;
  --progress)
    [ -f "$PG_LOG" ] || pg_die "no build has started yet: run make build or make build-bg"
    exec tail -n 40 -F "$PG_LOG"
    ;;
  --status)
    pg_status
    exit 0
    ;;
  "") ;;
  *) pg_die "unknown option $1 (see the top of scripts/build.sh)" ;;
esac

# Only one build at a time: two would overwrite each other's stages.
exec 9> "$STATE_DIR/build.lock"
flock -n 9 || pg_die "a build is already running. Follow it with: make progress"

exec > >(tee -a "$PG_LOG") 2>&1

pg_now() { date '+%H:%M:%S'; }
pg_say() { printf '\n[%s] %s\n' "$(pg_now)" "$*"; }
pg_hms() { printf '%dh %02dm' $(($1 / 3600)) $(($1 % 3600 / 60)); }

pg_say "rattle-playground build, Rattle ${RATTLE_COMMIT:0:12}"

# --- Checks -------------------------------------------------------------------

if ! bash "$PLAYGROUND_ROOT/scripts/check-host.sh"; then
  [ "${PG_FORCE:-}" = 1 ] || pg_die "this machine can't build Rattle (see above). PG_FORCE=1 tries anyway."
  echo "PG_FORCE=1: building anyway."
fi

[ "$(git -C "$RATTLE_SRC" rev-parse HEAD)" = "$RATTLE_COMMIT" ] ||
  pg_die "rattle-src/ is not at the pinned commit. Run make setup."

if [ -f "$STATE_DIR/commit" ] && [ "$(cat "$STATE_DIR/commit")" != "$RATTLE_COMMIT" ]; then
  pg_die "the stages in .playground/ are from another Rattle commit. Start over with:
  rm -rf .playground rattle-src/rattle/build && make build"
fi
echo "$RATTLE_COMMIT" > "$STATE_DIR/commit"

echo "$RATTLE_BOOTSTRAP_SHA256  $RATTLE_SRC/rattle/bootstrap.sh" | sha256sum --check --status ||
  pg_die "Rattle's bootstrap.sh differs from the one this script follows. Compare its stages with
this script, then update RATTLE_BOOTSTRAP_SHA256 in scripts/config.sh."

# --- What it will cost ---------------------------------------------------------

pg_cost() {
  local cores todo=0 stage low high
  cores=$(nproc)
  for stage in "${PG_STAGES[@]}"; do pg_done "$stage" || todo=$((todo + 1)); done
  if [ "$todo" -eq 0 ]; then
    return
  fi
  # Rattle's README: four to six hours on 12 cores. Assume it scales with cores.
  low=$((4 * 12 / cores)) high=$(((6 * 12 + cores - 1) / cores))
  cat << EOF

Estimated time and free quota
  A full build: about $low-$high hours on $cores cores, which is about $((low * cores))-$((high * cores))
  core-hours. A free GitHub account gets 120 core-hours a month, so that is
  roughly $((low * cores * 100 / 120))-$((high * cores * 100 / 120))% of it. These are estimates from Rattle's README;
  your build may take longer.
EOF
  if [ "$todo" -lt "${#PG_STAGES[@]}" ]; then
    echo "  Some stages are already done, so what is left costs less than that."
  fi
  cat << 'EOF'
  Check what you have left: github.com/settings/billing (Codespaces usage).
  If the codespace stops (idle timeout, or the quota runs out), start it again
  and re-run `make build`: finished stages are skipped.
EOF
}
pg_cost

# --- Memory ---------------------------------------------------------------------

# The 8-core codespace has just under 32 GiB, which is what Rattle asks for. A
# little swap gives the build some room. It may not be allowed in a container;
# then the build goes on without it.
pg_add_swap() {
  local mem_kib swap_kib
  mem_kib=$(awk '/^MemTotal/ { print $2 }' /proc/meminfo)
  swap_kib=$(awk '/^SwapTotal/ { print $2 }' /proc/meminfo)
  [ "${PG_NO_SWAP:-}" != 1 ] && [ "$mem_kib" -lt $((34 * 1024 * 1024)) ] && [ "$swap_kib" -eq 0 ] || return 0
  sudo -n true 2> /dev/null || return 0
  pg_say "Adding 4 GiB of swap (PG_NO_SWAP=1 skips this)"
  if sudo -n fallocate -l 4G "$PG_SWAP" && sudo -n chmod 600 "$PG_SWAP" &&
    sudo -n mkswap "$PG_SWAP" > /dev/null && sudo -n swapon "$PG_SWAP" 2> /dev/null; then
    echo "Swap is on. It is removed when the build finishes."
  else
    echo "This container can't use swap. Going on without it."
    sudo -n rm -f "$PG_SWAP"
  fi
}

pg_remove_swap() {
  [ -f "$PG_SWAP" ] || return 0
  sudo -n swapoff "$PG_SWAP" 2> /dev/null || true
  sudo -n rm -f "$PG_SWAP"
}

pg_add_swap

# --- Heartbeat ------------------------------------------------------------------

# Rattle says a healthy build can print nothing for an hour, so this prints a
# line every 5 minutes to show that it is still going.
PG_CURRENT=$STATE_DIR/current-stage
pg_heartbeat() {
  local started=$SECONDS used total
  while sleep 300; do
    used=$(awk '/^MemTotal/ { t = $2 } /^MemAvailable/ { a = $2 } END { printf "%.1f", (t - a) / 1048576 }' /proc/meminfo)
    total=$(awk '/^MemTotal/ { printf "%.1f", $2 / 1048576 }' /proc/meminfo)
    printf '[%s] still working: %s, %s so far, memory %s/%s GiB, load %s\n' \
      "$(pg_now)" "$(cat "$PG_CURRENT" 2> /dev/null)" "$(pg_hms $((SECONDS - started)))" \
      "$used" "$total" "$(cut -d ' ' -f 1 /proc/loadavg)"
  done
}
pg_heartbeat &
PG_HEARTBEAT=$!
# Stop its sleep too, or that keeps the log's pipe open after the build ends.
pg_cleanup() {
  pkill -P "$PG_HEARTBEAT" 2> /dev/null || true
  kill "$PG_HEARTBEAT" 2> /dev/null || true
  pg_remove_swap
}
trap pg_cleanup EXIT

# --- The stages -------------------------------------------------------------------

# From here on, this is the body of Rattle's bootstrap.sh, split into stages.
cd "$RATTLE_SRC/rattle"
# shellcheck source=/dev/null
source bootstrap/steps.sh
# antt trusts its cache, so each build keeps its own, as bootstrap.sh does.
export ANTT_CACHE_DIR=$PWD/build/stage1/antt-cache

# A stage that is run again starts from an empty folder.
pg_fresh() {
  rm -rf "build/stage$1"
  mkdir -p "build/stage$1"
}

pg_stage_0() {
  build_antt
  generate_sources
  bootstrap/mounts/generate.sh
}

# Its work folder, build/stage1/bootstrap.work, is kept, so it resumes.
pg_stage_1() {
  mkdir -p build/stage1
  compile_with_antt build/stage1/bootstrap
}

pg_stage_2() {
  pg_fresh 2
  compile_with_prover build/stage1/bootstrap build/stage2
  build_image
  # shellcheck disable=SC2154 # image comes from steps.sh
  link build/stage1/bootstrap build/stage2 rattle --image "$image"
}

pg_stage_3() {
  pg_fresh 3
  optimize build/stage2/rattle build/stage3
  link build/stage2/rattle build/stage3 rattle --image "$image"
}

pg_stage_o3() {
  local previous=$(($1 - 1))
  pg_fresh "$1"
  optimize "build/stage$previous/rattle" "build/stage$1" -O3 --profile compiler/cli/rattle/profile.txt
  link "build/stage$previous/rattle" "build/stage$1" rattle --image "$image"
}
pg_stage_4() { pg_stage_o3 4; }
pg_stage_5() { pg_stage_o3 5; }

pg_stage_final() {
  diff --recursive --brief build/stage4 build/stage5
  install build/stage5/rattle build/rattle
  echo "Stages 4 and 5 are equal. The compiler is rattle-src/rattle/build/rattle, and no theorem covers it."
  sha256sum build/rattle
}

declare -A PG_ABOUT=(
  [0]="Cargo builds AnTT"
  [1]="AnTT builds a slow first compiler (the long one; it resumes)"
  [2]="stage 1 builds the full compiler"
  [3]="stage 2 builds a dev build"
  [4]="stage 3 builds an O3 build"
  [5]="stage 4 builds O3 again"
  [final]="check that stages 4 and 5 match, byte for byte"
)

if ! pg_done 0; then rm -f build/rattle; fi

pg_build_started=$SECONDS
for pg_index in "${!PG_STAGES[@]}"; do
  pg_stage=${PG_STAGES[$pg_index]}
  if pg_done "$pg_stage"; then
    echo "Stage $pg_stage: already done, skipping."
    continue
  fi
  # Later stages were built from this one, so they are out of date now.
  for pg_later in "${PG_STAGES[@]:pg_index}"; do rm -f "$STATE_DIR/stage-$pg_later.done"; done

  if [ "$pg_stage" = final ]; then
    pg_say "Last step: ${PG_ABOUT[final]}"
  else
    pg_say "Stage $pg_stage of 5: ${PG_ABOUT[$pg_stage]}"
  fi
  echo "stage $pg_stage" > "$PG_CURRENT"
  pg_started=$SECONDS
  "pg_stage_$pg_stage"
  date '+%Y-%m-%d %H:%M' > "$STATE_DIR/stage-$pg_stage.done"
  echo "Stage $pg_stage took $(pg_hms $((SECONDS - pg_started)))."
done
rm -f "$PG_CURRENT"

pg_say "The compiler is built ($(pg_hms $((SECONDS - pg_build_started))) in this run)."
cat << 'EOF'
Next: make verify   # prove the starter programs and run the demo

To save free storage quota, delete this codespace when you're done with it:
github.com/codespaces
EOF
