#!/usr/bin/env bash
set -uo pipefail
umask 077
timeout=${TIMEOUT-10}
log=${LOG_FILE-app_checker.log}
if [[ $# != 1 || ! $1 =~ ^https?://[^[:space:]]+$ || ! $timeout =~ ^[1-9][0-9]*$ ]]; then
    echo "Usage: TIMEOUT=10 $0 http[s]://host/path" >&2
    exit 2
fi
for tool in curl date tee; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 2; }
done

status=DOWN
result=1
rc=0
code=$(curl -q -sS --globoff --max-time "$timeout" -o /dev/null -w '%{http_code}' -- "$1") || rc=$?
if (( rc == 0 )) && [[ $code == 2?? ]]; then
    status=UP
    result=0
fi
# Keep credentials, query parameters and fragments out of logs.
target=${1%%[?#]*}
target=${target##*@}
printf '[%s] Application: %s\n[STATUS] %s\n[HTTP CODE] %s\n[CURL EXIT] %s\n' \
    "$(date '+%F %T %z')" "$target" "$status" "${code:-000}" "$rc" | tee -a "$log" || exit 2
exit "$result"
