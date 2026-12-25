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
# On less than 30 GiB of memory (such as the 4-core / 16 GB codespace, the
# largest a free account may get), it runs in low-memory mode: it caps how many
# compiler processes run at once, by memory, so the build is slower but fits.
#
# It logs each stage's time and peak memory to .playground/stats.tsv.
#
# Environment: PG_FORCE=1 builds even if check-host.sh fails. PG_NO_SWAP=1
# skips adding a swap file. PG_JOBS=N sets the
# number of parallel compiler processes in low-memory mode.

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

if ! bash "$PLAYGROUND_ROOT/scripts/check-host.sh" --build; then
  [ "${PG_FORCE:-}" = 1 ] || pg_die "this machine can't build Rattle (see above). PG_FORCE=1 tries anyway."
  echo "PG_FORCE=1: building anyway."
fi

bash "$PLAYGROUND_ROOT/scripts/check-source.sh" || pg_die "not building from unverified source (see above)."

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
  # Measured: 7.5 hours on the free 4-core codespace, and 3 on a 12-core
  # desktop. Assume it scales with cores, from about 30 core-hours.
  low=$(((24 + cores - 1) / cores)) high=$(((36 + cores - 1) / cores))
  cat << EOF

Estimated time and free quota
  A full build: about $low-$high hours on $cores cores, which is about $((low * cores))-$((high * cores))
  core-hours. A free GitHub account gets 120 core-hours a month, so that is
  roughly $((low * cores * 100 / 120))-$((high * cores * 100 / 120))% of it. These are estimates;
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

# A little swap gives the build some room. It may not be allowed in a container;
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

# --- Low-memory mode --------------------------------------------------------------

# The memory this build may use: the machine's, or its cgroup's limit if lower
# (a container's, or a `systemd-run -p MemoryMax=` scope's).
PG_CGROUP=/sys/fs/cgroup$(awk -F: '$1 == "0" { print $3 }' /proc/self/cgroup 2> /dev/null)
pg_limit_kib() {
  local total limit
  total=$(awk '/^MemTotal/ { print $2 }' /proc/meminfo)
  limit=$(cat "$PG_CGROUP/memory.max" 2> /dev/null || echo max)
  if [[ $limit =~ ^[0-9]+$ ]] && [ $((limit / 1024)) -lt "$total" ]; then
    echo $((limit / 1024))
  else
    echo "$total"
  fi
}

# Memory in use by this build: its cgroup's, or else the whole machine's.
pg_used_kib() {
  if [ -r "$PG_CGROUP/memory.current" ]; then
    echo $(($(cat "$PG_CGROUP/memory.current") / 1024))
  else
    awk '/^MemTotal/ { t = $2 } /^MemAvailable/ { a = $2 } END { print t - a }' /proc/meminfo
  fi
}

PG_LIMIT_KIB=$(pg_limit_kib)
PG_LOW_MEMORY=
if [ "$PG_LIMIT_KIB" -lt $((30 * 1024 * 1024)) ]; then
  PG_LOW_MEMORY=1
  # Rattle's first stage reserves up to 4 GiB a job; leave room for the rest.
  PG_JOBS=${PG_JOBS:-$((PG_LIMIT_KIB / (5 * 1024 * 1024)))}
  [ "$PG_JOBS" -ge 1 ] || PG_JOBS=1
  [ "$PG_JOBS" -le "$(command nproc)" ] || PG_JOBS=$(command nproc)
  pg_say "Low-memory mode: $((PG_LIMIT_KIB / 1024 / 1024)) GiB, so at most $PG_JOBS compiler processes at once"
  echo "Slower than a full-memory build, but the whole bootstrap has peaked at 7.5 GiB this way."
  export JOBS=$PG_JOBS CARGO_BUILD_JOBS=$PG_JOBS
  # Rattle's steps size their parallelism with nproc; this makes them use PG_JOBS.
  nproc() { echo "$PG_JOBS"; }
  export -f nproc
  export PG_JOBS
fi

# --- Heartbeat ------------------------------------------------------------------

# Every 5 seconds it records the stage's peak memory in .playground/peak-STAGE.
# Rattle says a healthy build can print nothing for an hour, so every 5 minutes
# it also prints a line to show that it is still going.
PG_CURRENT=$STATE_DIR/current-stage
pg_gib() { awk -v k="$1" 'BEGIN { printf "%.1f", k / 1048576 }'; }
pg_heartbeat() {
  local started=$SECONDS tick=0 used stage peak
  while sleep 5; do
    used=$(pg_used_kib)
    stage=$(cat "$PG_CURRENT" 2> /dev/null || true)
    if [ -n "$stage" ]; then
      peak=$(cat "$STATE_DIR/peak-${stage#stage }" 2> /dev/null || echo 0)
      [ "$used" -le "$peak" ] || echo "$used" > "$STATE_DIR/peak-${stage#stage }"
    fi
    tick=$((tick + 1))
    [ $((tick % 60)) -eq 0 ] || continue
    printf '[%s] still working: %s, %s so far, memory %s/%s GiB, load %s\n' \
      "$(pg_now)" "$stage" "$(pg_hms $((SECONDS - started)))" \
      "$(pg_gib "$used")" "$(pg_gib "$PG_LIMIT_KIB")" "$(cut -d ' ' -f 1 /proc/loadavg)"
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

# Rattle's `compile` starts each crate's object step in the background without
# a limit, so on a big crate graph many run at once. In low-memory mode, this
# runs the same steps in the same order, with at most PG_JOBS object steps at
# a time, and each crate's interfaces before the next crate starts.
pg_compile_bounded() {
  local crate job running=()
  for crate in $(crates "$3"); do
    echo "  $(name "$crate")"
    while [ ${#running[@]} -ge "$PG_JOBS" ]; do
      wait "${running[0]}"
      running=("${running[@]:1}")
    done
    source_step "$1" "$2" "$crate" "${4:-object}" &
    running+=($!)
    source_step "$1" "$2" "$crate" interface
    source_step "$1" "$2" "$crate" codegen-interface
  done
  for job in "${running[@]}"; do wait "$job"; done
}
if [ -n "$PG_LOW_MEMORY" ]; then
  compile() { pg_compile_bounded "$@"; }
fi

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
  bash "$PLAYGROUND_ROOT/scripts/fetch-crates.sh"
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
  sha256sum build/rattle | cut -d ' ' -f 1 > "$BUILT_HERE"
  if [ -n "$RATTLE_BIN_SHA256" ]; then
    if echo "$RATTLE_BIN_SHA256  build/rattle" | sha256sum --check --status; then
      echo "This has the same sha256 as the optional prebuilt binary, so you have reproduced that too."
    else
      echo "Your build differs from this repository's optional prebuilt binary, whose sha256 is"
      echo "$RATTLE_BIN_SHA256. Trust yours, not that one, and please open an issue."
    fi
  fi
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

if ! pg_done 0; then
  if [ -n "$RATTLE_BIN_SHA256" ] && echo "$RATTLE_BIN_SHA256  build/rattle" | sha256sum --check --status 2> /dev/null; then
    echo "Removing the prebuilt compiler that is here, to build it from source instead."
  fi
  rm -f build/rattle
fi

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
  rm -f "$STATE_DIR/peak-$pg_stage"
  echo "stage $pg_stage" > "$PG_CURRENT"
  pg_started=$SECONDS
  "pg_stage_$pg_stage"
  date '+%Y-%m-%d %H:%M' > "$STATE_DIR/stage-$pg_stage.done"
  pg_peak=$(cat "$STATE_DIR/peak-$pg_stage" 2> /dev/null || echo 0)
  echo "Stage $pg_stage took $(pg_hms $((SECONDS - pg_started))), peak memory $(pg_gib "$pg_peak") GiB."
  [ -f "$STATE_DIR/stats.tsv" ] ||
    printf 'stage\tseconds\tpeak_gib\tlimit_gib\tcores\tjobs\n' > "$STATE_DIR/stats.tsv"
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$pg_stage" $((SECONDS - pg_started)) "$(pg_gib "$pg_peak")" \
    "$(pg_gib "$PG_LIMIT_KIB")" "$(command nproc)" "${PG_JOBS:-all}" >> "$STATE_DIR/stats.tsv"
done
rm -f "$PG_CURRENT"

pg_say "The compiler is built ($(pg_hms $((SECONDS - pg_build_started))) in this run)."
cat << 'EOF'
Next: make verify   # prove the starter programs and run the demo

To save free storage quota, delete this codespace when you're done with it:
github.com/codespaces
EOF
