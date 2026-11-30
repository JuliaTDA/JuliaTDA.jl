#!/usr/bin/env bash
set -euo pipefail

if (( $# == 0 )); then
    printf 'Usage: %s command [args ...]\n' "$0" >&2
    exit 2
fi

memory_gib=${JULIATDA_BENCHMARK_MEMORY_GIB:-2}
case "$memory_gib" in
    1|2|3|4) ;;
    *) printf 'JULIATDA_BENCHMARK_MEMORY_GIB must be 1, 2, 3 or 4.\n' >&2; exit 2 ;;
esac

runtime_dir="/run/user/$(id -u)"
if [[ ! -S "$runtime_dir/bus" ]]; then
    printf 'The benchmark requires a running systemd user session.\n' >&2
    exit 1
fi

exec 9>"$runtime_dir/juliatda-benchmark.lock"
if ! flock -n 9; then
    printf 'A JuliaTDA benchmark is already running.\n' >&2
    exit 1
fi

available_kib=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
if [[ ! "$available_kib" =~ ^[0-9]+$ ]] || (( available_kib < 12 * 1024 * 1024 )); then
    printf 'At least 12 GiB of available memory is required to start.\n' >&2
    exit 1
fi

export XDG_RUNTIME_DIR="$runtime_dir"
export DBUS_SESSION_BUS_ADDRESS="unix:path=$runtime_dir/bus"
systemd-run --user --scope --quiet --collect --unit="juliatda-benchmark-$$" \
    -p "MemoryMax=${memory_gib}G" -p MemorySwapMax=0 -p OOMPolicy=kill -p RuntimeMaxSec=600 \
    bash -c '
        set -euo pipefail
        limit=$1
        shift
        scope=$(cut -d: -f3 /proc/self/cgroup)
        group="/sys/fs/cgroup$scope"
        if [[ $(cat "$group/memory.max") != "$limit" ||
              $(cat "$group/memory.swap.max") != 0 || $(cat "$group/memory.oom.group") != 1 ]]; then
            printf "The benchmark cgroup memory limits could not be verified.\n" >&2
            exit 1
        fi
        printf "cgroup limits: memory.max=%s memory.swap.max=0 memory.oom.group=1\n" "$limit" >&2
        status=0
        "$@" || status=$?
        printf "cgroup memory.peak=%s\n" "$(cat "$group/memory.peak")" >&2
        awk '\''/^(max|oom|oom_kill|oom_group_kill) /'\'' "$group/memory.events" >&2
        exit "$status"
    ' bounded-benchmark "$((memory_gib * 1024 * 1024 * 1024))" "$@"
