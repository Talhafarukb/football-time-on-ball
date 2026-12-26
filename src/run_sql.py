"""Run a .sql file against the database, print each result and save a copy.

Run:  python src/run_sql.py sql/02_stage1_checks.sql
"""
import re
import sqlite3
import sys
from pathlib import Path

import pandas as pd

from download_data import ROOT

DB = ROOT / "data" / "football.db"


def split_statements(text: str) -> list[str]:
    """Split a file into complete SQL statements (each ends with ';')."""
    statements, current = [], ""
    for line in text.splitlines(keepends=True):
        current += line
        if sqlite3.complete_statement(current):
            statements.append(current)
            current = ""
    return statements


def main(sql_file: Path) -> None:
    report = []
    con = sqlite3.connect(DB)
    try:
        for statement in split_statements(sql_file.read_text(encoding="utf-8")):
            title = re.search(r"-- CHECK: (.+)", statement)
            if title:
                table = pd.read_sql_query(statement, con)
                body = "(no rows)" if table.empty else table.to_string(index=False)
                report.append(f"{title.group(1)}\n{body}\n")
            else:
                con.execute(statement)
        con.commit()
    finally:
        con.close()

    if not report:  # a file that only builds tables
        print(f"Done: {sql_file.name}")
        return
    text = "\n".join(report)
    print(text)
    (ROOT / "outputs" / f"{sql_file.stem}.txt").write_text(text, encoding="utf-8")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
