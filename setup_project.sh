#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

PROJECT_DIR=""
INPUT_SUFFIX=""

# SIGNAL TRAP  (Requirement 3)
handle_interrupt() {
    echo ""
    echo -e "${YELLOW}[WARN]  Interrupt detected (SIGINT). Cleaning up...${NC}"

    if [ -n "$PROJECT_DIR" ] && [ -d "$PROJECT_DIR" ]; then
        ARCHIVE_NAME="attendance_tracker_${INPUT_SUFFIX}_archive"
        echo -e "${CYAN}[INFO]  Bundling '${PROJECT_DIR}' → '${ARCHIVE_NAME}.tar.gz'${NC}"
        tar -czf "${ARCHIVE_NAME}.tar.gz" "$PROJECT_DIR"

        echo -e "${CYAN}[INFO]  Removing incomplete directory '${PROJECT_DIR}'${NC}"
        rm -rf "$PROJECT_DIR"

        echo -e "${GREEN}[OK]    Archive saved as '${ARCHIVE_NAME}.tar.gz'${NC}"
    else
        echo -e "${YELLOW}[WARN]  No project directory to archive.${NC}"
    fi

    echo -e "${RED}[EXIT]  Setup aborted by user.${NC}"
    exit 1
}

trap handle_interrupt SIGINT

# STEP 1 – Get user input for project suffix
echo ""
echo -e "${BOLD} **********************************************${NC}"
echo -e "${BOLD}*   Student Attendance Tracker - Setup   *${NC}"
echo -e "${BOLD} **********************************************${NC}"
echo ""

read -rp "$(echo -e "${CYAN}Enter a project identifier (e.g. v0): ${NC}")" INPUT_SUFFIX

if [ -z "$INPUT_SUFFIX" ]; then
    echo -e "${RED}[ERROR] Identifier cannot be empty. Exiting.${NC}"
    exit 1
fi

PROJECT_DIR="attendance_tracker_${INPUT_SUFFIX}"
echo ""
echo -e "${GREEN}[OK]    Project directory will be: '${PROJECT_DIR}'${NC}"

# STEP 2 – Directory Architecture  (Requirement 1)
echo ""
echo -e "${CYAN}[INFO]  Creating directory structure...${NC}"

mkdir -p "${PROJECT_DIR}/Helpers"
mkdir -p "${PROJECT_DIR}/reports"

echo -e "${GREEN}[OK]    Directories created.${NC}"

# ── Write attendance_checker.py ─────────
cat > "${PROJECT_DIR}/attendance_checker.py" << 'PYEOF'
import csv
import json
import os
from datetime import datetime

def run_attendance_check():
    # 1. Load Config
    with open('Helpers/config.json', 'r') as f:
        config = json.load(f)
    
    # 2. Archive old reports.log if it exists
    if os.path.exists('reports/reports.log'):
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        os.rename('reports/reports.log', f'reports/reports_{timestamp}.log.archive')

    # 3. Process Data
    with open('Helpers/assets.csv', mode='r') as f, open('reports/reports.log', 'w') as log:
        reader = csv.DictReader(f)
        total_sessions = config['total_sessions']
        
        log.write(f"--- Attendance Report Run: {datetime.now()} ---\n")
        
        for row in reader:
            name = row['Names']
            email = row['Email']
            attended = int(row['Attendance Count'])
            
            # Simple Math: (Attended / Total) * 100
            attendance_pct = (attended / total_sessions) * 100
            
            message = ""
            if attendance_pct < config['thresholds']['failure']:
                message = f"URGENT: {name}, your attendance is {attendance_pct:.1f}%. You will fail this class."
            elif attendance_pct < config['thresholds']['warning']:
                message = f"WARNING: {name}, your attendance is {attendance_pct:.1f}%. Please be careful."
            
            if message:
                if config['run_mode'] == "live":
                    log.write(f"[{datetime.now()}] ALERT SENT TO {email}: {message}\n")
                    print(f"Logged alert for {name}")
                else:
                    print(f"[DRY RUN] Email to {email}: {message}")

if __name__ == "__main__":
    run_attendance_check()
PYEOF

# ── Write Helpers/assets.csv ────────────
cat > "${PROJECT_DIR}/Helpers/assets.csv" << 'CSVEOF'
Email,Names,Attendance Count,Absence Count
alice@example.com,Alice Johnson,14,1
bob@example.com,Bob Smith,7,8
charlie@example.com,Charlie Davis,4,11
diana@example.com,Diana Prince,15,0
CSVEOF

# ── Write Helpers/config.json ─────────────────────────────────────────────────
cat > "${PROJECT_DIR}/Helpers/config.json" << 'JSONEOF'
{
    "thresholds": {
        "warning": 75,
        "failure": 50
    },
    "run_mode": "live",
    "total_sessions": 15
}
JSONEOF

# ── Write reports/reports.log ─────────────────────────────────────────────────
cat > "${PROJECT_DIR}/reports/reports.log" << 'LOGEOF'
--- Attendance Report Run: 2026-02-06 18:10:01.468726 ---
[2026-02-06 18:10:01.469363] ALERT SENT TO bob@example.com: URGENT: Bob Smith, your attendance is 46.7%. You will fail this class.
[2026-02-06 18:10:01.469424] ALERT SENT TO charlie@example.com: URGENT: Charlie Davis, your attendance is 26.7%. You will fail this class.
LOGEOF

echo -e "${GREEN}[OK]    Source files written.${NC}"

# STEP 3 – Dynamic Configuration via sed  (Requirement 2)
echo ""
read -rp "$(echo -e "${CYAN}Would you like to update the attendance thresholds? (y/n): ${NC}")" UPDATE_CFG

if [[ "$UPDATE_CFG" =~ ^[Yy]$ ]]; then

    read -rp "$(echo -e "${CYAN}  Enter new WARNING threshold % [default 75]: ${NC}")" NEW_WARN
    NEW_WARN=${NEW_WARN:-75}

    read -rp "$(echo -e "${CYAN}  Enter new FAILURE threshold % [default 50]: ${NC}")" NEW_FAIL
    NEW_FAIL=${NEW_FAIL:-50}

    # Validate: failure must be strictly lower than warning
    if [ "$NEW_FAIL" -ge "$NEW_WARN" ] 2>/dev/null; then
        echo -e "${RED}[ERROR] Failure threshold must be lower than warning threshold.${NC}"
        echo -e "${YELLOW}[WARN]  Keeping defaults (warning=75, failure=50).${NC}"
    else
        # In-place sed replacements targeting exact keys from config.json
        sed -i "s/\"warning\": [0-9]*/\"warning\": ${NEW_WARN}/" \
            "${PROJECT_DIR}/Helpers/config.json"
        sed -i "s/\"failure\": [0-9]*/\"failure\": ${NEW_FAIL}/" \
            "${PROJECT_DIR}/Helpers/config.json"

        echo -e "${GREEN}[OK]    config.json updated → warning=${NEW_WARN}%  failure=${NEW_FAIL}%${NC}"
    fi

else
    echo -e "${YELLOW}[SKIP]  Thresholds left at defaults (warning=75%, failure=50%).${NC}"
fi

# STEP 4 – Environment / Health Check  (Requirement 4)

echo ""
echo -e "${CYAN}[INFO]  Running environment health check...${NC}"

# Check python3 using python3 --version as required
if python3 --version &>/dev/null; then
    PY_VER=$(python3 --version 2>&1)
    echo -e "${GREEN}[OK]    Python3 found: ${PY_VER}${NC}"
else
    echo -e "${YELLOW}[WARN]  python3 not found. Install Python 3 to run attendance_checker.py.${NC}"
fi

# Verify all expected files and directories exist
echo -e "${CYAN}[INFO]  Verifying project structure...${NC}"
ERRORS=0
for path in \
    "${PROJECT_DIR}/attendance_checker.py" \
    "${PROJECT_DIR}/Helpers/assets.csv" \
    "${PROJECT_DIR}/Helpers/config.json" \
    "${PROJECT_DIR}/reports/reports.log"
do
    if [ -e "$path" ]; then
        echo -e "${GREEN}[OK]    Found: ${path}${NC}"
    else
        echo -e "${RED}[FAIL]  Missing: ${path}${NC}"
        ERRORS=$((ERRORS + 1))
    fi
done

if [ "$ERRORS" -eq 0 ]; then
    echo -e "${GREEN}[OK]    All files verified successfully.${NC}"
else
    echo -e "${RED}[ERROR] ${ERRORS} file(s) missing. Setup may be incomplete.${NC}"
fi

# DONE
echo ""
echo -e "${BOLD}${GREEN}╔═══════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}${GREEN}║   Setup complete! Project ready at: '${PROJECT_DIR}'${NC}"
echo -e "${BOLD}${GREEN}╚═══════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "  To run the tracker:"
echo -e "  ${CYAN}cd ${PROJECT_DIR} && python3 attendance_checker.py${NC}"
echo ""
