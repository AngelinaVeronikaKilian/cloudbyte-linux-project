#!/bin/bash
# analyse-logs.sh: CloudByte Solutions
# Author: AVKilian
# Created: 2026-12-05
# Purpose: Analyse application logs and generate a report.
# Usage: sudo bash analyse-logs.sh
# here is without the Bonus Filtering of Level
# have a look at the bonus version in scripts/analyse-logs.sh for the bonus filtering of level.

set -eo pipefail

# Root guard
if [ "$EUID" -ne 0 ]; then
    echo "Error: This script must be run as root. Use sudo."
    exit 1
fi

# Variables
LOG_FILE="/logs/cloudbyte-app.log"
REPORT_DIR="/logs/reports"
TIMESTAMP=$(date +%F_%H-%M-%S)
REPORT_FILE="$REPORT_DIR/log-analysis-$TIMESTAMP.txt"

{
    echo "======================================"
    echo "CloudByte Solutions - Log Analysis"
    echo "Source: $LOG_FILE"
    echo "Total entries: $(wc -l < "$LOG_FILE")"
    echo "======================================"

    echo ""
    echo "=== Count by Severity ==="
    cut -d' ' -f3 "$LOG_FILE" | sort | uniq -c | sort -rn

    echo ""
    echo "=== Busiest Hour ==="
    cut -d' ' -f2 "$LOG_FILE" | cut -c1-2 | sort | uniq -c | sort -rn | head -1

    echo ""
    echo "=== CRITICAL Entries ==="
    grep '\[CRITICAL\]' "$LOG_FILE" || echo "(none)"

} | tee "$REPORT_FILE"

