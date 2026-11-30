#!/bin/bash
# onboard-user.sh: CloudByte Solutions onboarding automation
# Author: AVKilian
# Created: 2026-11-25
# Purpose: Create a new user, set a temporary password, add them to a
#          team group, and force a password change on first login.
# Usage: sudo bash onboard-user.sh                       # interactive
# Usage: sudo bash onboard-user.sh --csv path/to/new-hires.csv
# Usage: sudo bash onboard-user.sh --dry-run             # combinable

set -eo pipefail

# --- Sudo guard ------------------------------------------------------------
if [ "$EUID" -ne 0 ]; then
    echo "Error: this script must be run as root."
    echo "Try: sudo bash $0 $*"
    exit 1
fi

# --- function --------------------------------------------------------------
create_user() {
    local username="$1"
    local group="$2"
    local fullname="$3"

    # --- Check required arguments ------------------------------------------
    #    if [ -z "$username" ] || [ -z "$group" ] || [ -z "$fullname" ]; then
    #    echo "Error: Missing required arguments for create_user."
    #    echo "Usage: create_user <username> <group> <fullname>"
    #    return 1
    #    fi

    # --- DRY-RUN Only simulate user creation ------------------------------
    if [ "$DRY_RUN" = true ]; then
        echo "[dry-run] Dry run: would create user '$username' in group '$group' with full name '$fullname' with temp password."
        return 0
    fi


    # --- Guard: target group must exist / Check if group exists-------------
    if ! getent group "$group" >/dev/null 2>&1; then
        echo "Error: group '$group' does not exist for user '$username'."
        echo "Hint: getent group | cut -d: -f1   to list available groups."
        return 1
    fi

    # --- Guard: skip if user already exists / Skip existing user -----------
    if getent passwd "$username" >/dev/null 2>&1; then
        echo "Skip: user '$username' already exists."
        return 0
    fi


#((echo "onboard-user.sh skeleton OK"))


# --- Create the user ------------------------------------------------------
useradd -m -c "$fullname" "$username"
echo "$username:$TEMP_PASSWORD" | chpasswd
usermod -aG "$group" "$username"
chage -d 0 "$username"
echo "Created $username in group $group with temp password (must change on first login)."
#create_user "$username" "$group" "$fullname"


} # super important to have the closing brace here, otherwise the script will fail to run.

# --- Constants ------------------------------------------------------------
TEMP_PASSWORD="ChangeMe123!"
#    if [ -z "$TEMP_PASSWORD" ]; then
#        echo "Error: TEMP_PASSWORD is not set."
#        return 1
#    fi



# --- Argument parsing ------------------------------------------------------
DRY_RUN=false

# --- The CSV reader (small version)-----------------------------------------
#CSV_FILE=""
## Naïve mode dispatch. The Argument Parsing and Dry-Run page replaces
## this with a proper while/case/shift loop that handles flags in any order.
#if [ "$1" = "--csv" ]; then
#    CSV_FILE="$2"
#fi

# --- The CSV reader new version---------------------------------------------
CSV_FILE=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --csv)
            CSV_FILE="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        -h|--help)
            grep -E '^# Usage:' "$0" | sed 's/^# //' #also without -E
            echo "Usage: $0 [--csv path/to/new-hires.csv] [--dry-run]"
            exit 0
            ;;
        *)  #catch all for unknown arguments
            echo "Error: Unknown argument '$1'."
            exit 2
            ;;
    esac
done

#;; The ;; at the end of each branch is mandatory. Forget it and bash keeps reading the next pattern as part of the previous body, which produces confusing error messages.
#esac is case spelled backwards. Bash uses the same trick to close if blocks with fi. Loops are different: for, while, and until all close with done.
#The | alternator lets one branch match several values.

# --- Main: dispatch ------------------------------------------------------
if [ -n "$CSV_FILE" ]; then
    if [ ! -f "$CSV_FILE" ]; then
        echo "Error: CSV file '$CSV_FILE' not found."
        exit 3
    fi
    failures=0
    { read -r _header
      while IFS=, read -r u g f || [ -n "$u" ]; do
          [ -z "$u" ] && continue
          if ! create_user "$u" "$g" "$f"; then
              failures=$((failures + 1))
          fi
      done
    } < "$CSV_FILE"
    [ "$failures" -gt 0 ] && exit 4 || exit 0
else
    read -rp "Username: "  username
    read -rp "Group: "     group
    read -rp "Full name: " fullname
    create_user "$username" "$group" "$fullname"
fi

# --- Gather input ---------------------------------------------------------
#read -rp "Username: "  username
#read -rp "Group: "     group
#read -rp "Full name: " fullname

