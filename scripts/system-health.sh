#!/bin/bash
# system-health.sh: snapshot CloudByte server health into a timestamped report.
# Author: AVKilian
# Created: 2026-12-06
# Purpose: Capture uptime/load, memory, disk, top processes, service status,
#          and logged-in users; format with printf; write to /logs/health-reports/
#          and print it.
# Usage:   sudo bash system-health.sh

set -eo pipefail

# --- Sudo guard -----------------------------------------------------------
if [ "$EUID" -ne 0 ]; then
    echo "Error: system-health.sh must be run as root (it writes to /logs)."
    echo "Hint: sudo bash $0"
    exit 1
fi

# --- Config ---------------------------------------------------------------
REPORT_DIR=/logs/health-reports
ARCHIVE_DIR="$REPORT_DIR/archive"
mkdir -p "$ARCHIVE_DIR"
REPORT="$REPORT_DIR/health-$(date +%F-%H%M%S).txt"
SERVICES="crond sshd"
DISK_THRESHOLD=80

# --- System Health Report -------------------------------------------------
{
    printf '%s\n' "=== CloudByte system health: $(date) ==="
    printf 'Host: %s\n\n' "$(hostname -f)"

    # Uptime and load
    printf '%s\n' "--- Uptime and load ---"
    uptime
    printf '\n'

    # Memory
    printf '%s\n' "--- Memory ---"
    free -h
    printf '\n'

    # Disk
    printf '%s\n' "--- Disk ---"
    df -h
    printf '\n'

    # Top processes by CPU
    printf '%s\n' "--- Top processes by CPU ---"
    ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -n 6
    printf '\n'

    # Services
    printf '%s\n' "--- Services ---"
    for svc in $SERVICES; do
        printf '%-12s %s\n' "$svc" "$(systemctl is-active "$svc")"
    done
    printf '\n'

    # Logged-in users
    printf '%s\n' "--- Logged-in users ---"
    who
    printf '\n'

    printf "\n--- Alerts ---\n"

    alerts=0

    # Check disk usage
    disk_use=$(df --output=pcent / | tail -1 | tr -d ' %')

    if [ "$disk_use" -gt "$DISK_THRESHOLD" ]; then
        printf "ALERT: Disk usage is at %s%% (threshold: %s%%)\n" "$disk_use" "$DISK_THRESHOLD"
        alerts=$((alerts + 1))
    fi

    # Check zombie processes
    zombies=$(ps -eo stat= | grep -c '^Z' || true)

    if [ "$zombies" -gt 0 ]; then
        printf "ALERT: %s zombie process(es) detected\n" "$zombies"
        alerts=$((alerts + 1))
    fi

    # Check monitored services
    for svc in $SERVICES; do
        if ! systemctl is-active --quiet "$svc"; then
            printf "ALERT: service %s is not active\n" "$svc"
            alerts=$((alerts + 1))
        fi
    done

    # Report result
    if [ "$alerts" -eq 0 ]; then
        printf "No alerts. All checks within thresholds.\n"
    fi

} | tee "$REPORT"

echo
echo "Health report saved to: $REPORT"

# --- Archive reports older than a week ------------------------------------
find "$REPORT_DIR" -maxdepth 1 -name 'health-*.txt' -mtime +7 -exec mv {} "$ARCHIVE_DIR"/ \;
