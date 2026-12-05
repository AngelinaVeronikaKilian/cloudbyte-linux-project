#!/bin/bash
# cleanup-backups.sh: CloudByte Solutions /shared backup automation ... cleanup script
# Author: AVKilian
# Created: 2026-11-30
# Purpose: Remove old backup files from /shared/backups/.
# Backup archives older than 7 days will be deleted. 
# Use --preview to see what would be removed. Preview shows what would be deleted, but do not delete. 
# Usage: sudo bash cleanup-backups.sh --preview # List what would be removed without deleting. 
# Usage: sudo bash cleanup-backups.sh # Delete backup archives older than 7 days.

set -eo pipefail

# --- Cleanup function -------------------------------------------------------
cleanup() {
    if [ -f "$ARCHIVE" ]; then
        rm -f "$ARCHIVE"    
        echo "Cleanup: removed partial archive $ARCHIVE" >&2
    fi
}

# --- Sudo guard ------------------------------------------------------------
if [ "$EUID" -ne 0 ]; then
    echo "Error: cleanup-backups.sh must be run as root."
    echo "Hint: sudo bash $0"
    exit 1
fi

# --- Config ---------------------------------------------------------------
BACKUP_DIR=/shared/backups
RETENTION_DAYS=7        #edit lines if period is updated
PREVIEW=false

# --- Argument parsing ------------------------------------------------------
while [ $# -gt 0 ]; do
    case "$1" in
        --preview)
            PREVIEW=true
            #avk note: shift darf hier nicht stehen
            #wenn das hier steht, wird das argument nicht weitergegeben, sondern nur die variable gesetzt
            #dann gibt es keine preview ausgabe wenn hier shift steht. 
            ;;
        -h|--help)
            grep '^# Purpose:' "$0" | sed 's/# Purpose: //'
            grep '^# Usage:' "$0" | sed 's/# Usage: //'
            exit 0
            ;;
        *)
            echo "Usage: sudo bash $0 [--preview]"
            exit 1
            ;;
    esac
    shift
done


# --- Run the cleanup ------------------------------------------------------
#echo "Cleanup: removing backup files older than $RETENTION_DAYS days from $BACKUP
if [ "$PREVIEW" = true ]; then
    echo "Preview: archives older than $RETENTION_DAYS days that would be removed from $BACKUP_DIR:"
    find "$BACKUP_DIR" -name '*tar.gz' -mtime +$RETENTION_DAYS -print
    count=$(find "$BACKUP_DIR" -name '*tar.gz' -mtime +$RETENTION_DAYS | wc -l)
    echo "Preview: would remove $count archive(s)."
else
    count=$(find "$BACKUP_DIR" -name '*tar.gz' -mtime +$RETENTION_DAYS | wc -l)
    find "$BACKUP_DIR" -name '*tar.gz' -mtime +"$RETENTION_DAYS" -print -delete
    echo "Cleanup: removed $count archive(s) older than $RETENTION_DAYS days from $BACKUP_DIR."
fi