# deploy_agent_GithubUsername

Automated Project Bootstrapping Script for the **Student Attendance Tracker** application.

---

## What This Script Does

`setup_project.sh` is a shell-based "Project Factory" that:

1. Creates a fully structured workspace named `attendance_tracker_{input}` with all required subdirectories.
2. Writes all four application source files into their correct locations using heredocs.
3. Lets you interactively update attendance thresholds, applying changes to `config.json` using `sed` in-place editing.
4. Traps `Ctrl+C` (SIGINT) mid-setup — archiving whatever was created before cleaning up.
5. Runs a health check to confirm `python3` is installed and all files are in place.

---

## Project Structure Created

```
attendance_tracker_{input}/
├── attendance_checker.py      # Main application logic
├── Helpers/
│   ├── assets.csv             # Student names, emails, attendance counts
│   └── config.json            # Warning/failure thresholds and run mode
└── reports/
    └── reports.log            # Pre-seeded sample report output
```

---

## How to Run

### 1. Clone the repository
```bash
git clone https://github.com/YourUsername/deploy_agent_GithubUsername.git
cd deploy_agent_GithubUsername
```

### 2. Make the script executable
```bash
chmod +x setup_project.sh
```

### 3. Execute the script
```bash
./setup_project.sh
```

You will be prompted to:
- **Enter a project identifier** — e.g. `john` creates `attendance_tracker_john/`
- **Update thresholds (y/n)** — if yes, enter new warning % and failure %

### 4. Run the attendance tracker
```bash
cd attendance_tracker_{input}
python3 attendance_checker.py
```

Results are printed to the terminal and written to `reports/reports.log`. Any existing log is automatically archived with a timestamp before each new run.

---

## How to Trigger the Archive Feature

The archive feature activates when you press **`Ctrl+C`** while the script is running (before it finishes).

**What happens step by step:**
1. The `trap` catches the `SIGINT` signal.
2. The partially-created project directory is compressed into `attendance_tracker_{input}_archive.tar.gz`.
3. The incomplete directory is deleted to keep the workspace clean.
4. The script exits with status `1`.

**To test it deliberately:**
```bash
./setup_project.sh
# Enter an identifier when prompted, then press Ctrl+C at any point
```

Expected output:
```
[WARN]  Interrupt detected (SIGINT). Cleaning up...
[INFO]  Bundling 'attendance_tracker_test' → 'attendance_tracker_test_archive.tar.gz'
[INFO]  Removing incomplete directory 'attendance_tracker_test'
[OK]    Archive saved as 'attendance_tracker_test_archive.tar.gz'
[EXIT]  Setup aborted by user.
```

To inspect the archive contents afterwards:
```bash
tar -tzf attendance_tracker_test_archive.tar.gz
```

---

## Threshold Configuration

The default values written to `config.json` are:

| Key       | Default | Meaning                                        |
|-----------|---------|------------------------------------------------|
| `warning` | 75%     | Student receives a WARNING alert               |
| `failure` | 50%     | Student receives an URGENT/FAIL alert          |

These can be updated interactively during setup. The script uses `sed -i` to edit `config.json` in-place and validates that the failure threshold is always lower than the warning threshold.

You can also toggle between `"run_mode": "live"` (writes alerts to log) and `"run_mode": "dry_run"` (prints to console only) by editing `Helpers/config.json` directly.

---

## Requirements

- Bash 4+
- `python3` (for running the attendance checker)
- Standard Unix tools: `sed`, `tar`, `mkdir`

---

## Files

| File                | Description                    |
|---------------------|--------------------------------|
| `setup_project.sh`  | Master bootstrap script        |
| `README.md`         | This file                      |

---

## Video Walkthrough

> 🎥 [Link to run-through video](#)  
> [https://youtu.be/TQUgb9R1mPM](https://youtu.be/TQUgb9R1mPM)
