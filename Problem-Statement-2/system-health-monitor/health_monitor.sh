#!/usr/bin/env bash
set -euo pipefail
umask 077
trap 'echo "Metric collection or logging failed at line $LINENO" >&2; exit 2' ERR
for tool in awk df ps tee date sleep; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 2; }
done
log=${LOG_FILE-health_monitor.log}
cpu=${CPU_LIMIT-80}
ram=${RAM_LIMIT-80}
disk=${DISK_LIMIT-80}
processes=${PROCESS_LIMIT-500}
for limit in "$cpu" "$ram" "$disk"; do
    [[ $limit =~ ^([0-9]|[1-9][0-9]|100)$ ]] || { echo "Expected 0-100" >&2; exit 2; }
done
[[ $processes =~ ^(0|[1-9][0-9]{0,8})$ ]] || { echo "Invalid process limit" >&2; exit 2; }

# Sum through steal time. Guest ticks are already included in user time.
ticks() {
    awk 'NR==1 {for(i=2;i<=9;i++) total+=$i; printf "%.0f %.0f\n",total,$5+$6}' /proc/stat
}
before=$(ticks)
sleep 1
after=$(ticks)
read -r start idle_start <<< "$before"
read -r end idle_end <<< "$after"
cpu_used=$(awk -v t="$((end-start))" -v i="$((idle_end-idle_start))" \
    'BEGIN {if(t<=0) exit 2; printf "%.2f",100*(1-i/t)}')
ram_used=$(awk '/^MemTotal:/ {t=$2} /^MemAvailable:/ {a=$2}
    END {if(!t || a=="") exit 2; printf "%.2f",100*(1-a/t)}' /proc/meminfo)
disk_used=$(df -P -- "${DISK_PATH:-/}" | awk 'NR==2 {sub(/%$/,"",$5); print $5}')
count=$(ps -e -o pid= | awk 'END {print NR}')
result=0
check() {
    local level=OK
    if awk -v value="$2" -v limit="$3" 'BEGIN {exit !(value+0>limit+0)}'; then
        level=WARNING
        result=1
    fi
    printf '[%s] [%s] %s %s%s (limit %s%s)\n' "$(date '+%F %T %z')" \
        "$level" "$1" "$2" "$4" "$3" "$4" | tee -a "$log"
}
check CPU "$cpu_used" "$cpu" %
check RAM "$ram_used" "$ram" %
check Disk "$disk_used" "$disk" %
check Processes "$count" "$processes" ''
exit "$result"
