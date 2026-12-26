"""Run the whole project, step by step, in the right order.

Run:  python run_all.py
"""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent

STEPS = [
    ("Stage 1: download the data",        ["src/download_data.py"]),
    ("Stage 1: build the database",       ["src/load_db.py"]),
    ("Stage 1: check for missing data",   ["src/run_sql.py", "sql/02_stage1_checks.sql"]),
    ("Stage 2: time on the ball",         ["src/run_sql.py", "sql/03_receipt_times_skillcorner.sql"]),
    ("Stage 2: time on the ball (test)",  ["src/run_sql.py", "sql/04_receipt_times_statsbomb.sql"]),
    ("Stage 2: report",                   ["src/run_sql.py", "sql/05_stage2_report.sql"]),
    ("Stage 2: ten examples by hand",     ["src/make_hand_check.py"]),
    ("Stage 3: pressure groups",          ["src/run_sql.py", "sql/06_pressure_groups.sql"]),
    ("Stage 3: report",                   ["src/run_sql.py", "sql/07_stage3_report.sql"]),
    ("Stage 4: positions and zones",      ["src/run_sql.py", "sql/08_position_and_zone.sql"]),
    ("Stage 4: 95% intervals",            ["src/bootstrap.py"]),
    ("Stage 4: report",                   ["src/run_sql.py", "sql/09_stage4_report.sql"]),
    ("Stage 5: chart",                    ["src/make_chart.py"]),
    ("Coach report and extra charts",     ["src/make_report.py"]),
]

for title, command in STEPS:
    print(title, flush=True)
    # The full reports are saved in outputs/, so their text is hidden here.
    # check=True stops at the first step that fails.
    subprocess.run([sys.executable, *command], cwd=ROOT, check=True, stdout=subprocess.DEVNULL)

print("Finished. See the outputs folder.")
