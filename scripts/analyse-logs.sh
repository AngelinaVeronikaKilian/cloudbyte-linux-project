#!/bin/bash
#
# analyse-logs.sh: CloudByte Solutions
# Author: AVKilian
# Created: 2026-12-05
# Purpose: Analyse application logs and generate a report.
# Usage: sudo bash analyse-logs.sh
# Bonus: Filtering by Level (INFO, WARN, ERROR, CRITICAL)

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


# ==== Bonus: Filtering by Level ===
# Default: Analyse all Log-Levels
LEVEL=""

# Argument parsing
while [[ $# -gt 0 ]]; do
    case "$1" in
        --level)
            LEVEL="$2"
            shift 2
            ;;
        --help)
            echo "Usage: sudo bash analyse-logs.sh [--level LEVEL] [--help]"
            exit 0
            ;;
        *)
            echo "Error: Unknown option: $1"
            echo "Usage: sudo bash analyse-logs.sh [--level LEVEL] [--help]"
            exit 1
            ;;
    esac
done

# Filter Function 
filter_logs() {
    if [[ -n "$LEVEL" ]]; then
        grep "\[$LEVEL\]" "$LOG_FILE"
    else
        cat "$LOG_FILE"
    fi
}
## === bonus is Argument parcing and function filter_logs 
## === here is the main part of the script which was fine before the added bonus ===

#{
#    echo "======================================"
#    echo "CloudByte Solutions - Log Analysis"
#    echo "Source: $LOG_FILE"
#    echo "Total entries: $(wc -l < "$LOG_FILE")"
#    echo "======================================"

#    echo ""
#    echo "=== Count by Severity ==="
#    cut -d' ' -f3 "$LOG_FILE" | sort | uniq -c | sort -rn

#    echo ""
#    echo "=== Busiest Hour ==="
#    cut -d' ' -f2 "$LOG_FILE" | cut -c1-2 | sort | uniq -c | sort -rn | head -1

#    echo ""
#    echo "=== CRITICAL Entries ==="
#    grep '\[CRITICAL\]' "$LOG_FILE" || echo "(none)"

#} | tee "$REPORT_FILE"


## === Bonus: New Main Part ===

{
    echo "======================================"
    echo "CloudByte Solutions - Log Analysis"

    # === knowing if results (Log Analysis Report) is filtered or not #
    if [[ -n "$LEVEL" ]]; then
        echo "Report Level: $LEVEL"
    else
        echo "Report Level: All Levels"
    fi

    echo "Source: $LOG_FILE"
    echo "Total entries: $(filter_logs | wc -l)"
    echo "======================================"

    echo ""
    echo "=== Count by Severity ==="
    filter_logs | cut -d' ' -f3 | sort | uniq -c | sort -rn

    echo ""
    echo "=== Busiest Hour ==="
    filter_logs | cut -d' ' -f2 | cut -c1-2 | sort | uniq -c | sort -rn | head -1

    echo ""
    echo "=== CRITICAL Entries ==="
    if [[ "$LEVEL" == "CRITICAL" || -z "$LEVEL" ]]; then
        filter_logs | grep '\[CRITICAL\]' || true
    else
        echo "(not included in this filtered report)"
    fi

} | tee "$REPORT_FILE"


