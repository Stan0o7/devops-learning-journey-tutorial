#!/bin/bash
set -euo pipefail

LOG_DIR="/var/log/devops"
LOG_FILE="$LOG_DIR/health-$(date +%F).log"
DISK_MAX=80
MEM_MAX=90
DB_HOST="192.168.56.11"
failures=0

mkdir -p "$LOG_DIR"

log() {
   echo "$(date '+%F %T') $1" | tee -a "$LOG_FILE"
}

check() {
  local name="$1"
  shift
  if "$@"; then
    log "OK      $name"
  else
    log "FAIL    $name"
    failures=$((failures + 1))
  fi
}

disk_ok() { [ "$(df --output=pcent / | tail -1 | tr -dc '0-9')" -lt "$DISK_MAX" ]; }
mem_ok() { [ "$(free | awk '/Mem:/ {printf "%d", $3/$2*100}')" -lt "$MEM_MAX" ]; }
load_ok() { awk -v cpus="$(nproc)" '{ exit !($1 < cpus) }' /proc/loadavg; }

check "disk under $(DISK_MAX)%"         disk_ok
check "memory under ${MEM_MAX}%"        mem_ok
check "load below CPU count"            load_ok
check "nginx running"                   systemctl is-active  --quiet nginx
check "mysql reachable on $DB_HOST" nc -z -w 3 "$DB_HOST" 3306

if [ "$failures" -gt 0 ]; then
   log "RESULT $failures check(s) failed"
   exit 1
fi

log "RESULT all checks passed"
