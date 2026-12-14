#!/bin/bash

set -euo pipefail

SRC="${1:-}"
DEST="/var/backups/devops"
KEEP_DAYS=7
LOG_FILE="/var/log/devops/backup.log"

if [ -z "$SRC" ]; then
   echo "Usage: $0 <directory>" >&2
   exit 2
fi
if [ ! -d "$SRC" ]; then
   echo "Error: $SRC is not a directory" >&2
   exit 2
fi


mkdir -p "$DEST" "$(dirname "$LOG_FILE")"
archive="$DEST/$(basename "$SRC")-$(date +%F_%H%M%S).tar.gz"

log() {
  echo "$(date '+%F %T') $1" | tee -a "$LOG_FILE"
}

log "Backing up $SRC to $archive"
if tar -czf "$archive" -C "$(dirname "$SRC")" "$(basename "$SRC")"; then
  log "OK  $(du -h "$archive" | cut -f1 ) written"
else
  log "FAIL tar reported an error"
  exit 1
fi

removed=$(find "$DEST" -name '*.tar.gz' -mtime +"$KEEP_DAYS" -print -delete | wc -l)
log "Removed $removed backup(s) older than $KEEP_DAYS days"
