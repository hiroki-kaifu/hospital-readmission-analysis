"""Run the numbered SQL scripts in sql/ against the project DuckDB database.

Usage (from the repository root):
    python scripts/run_sql.py            # run every sql/NN_*.sql in order
    python scripts/run_sql.py 03         # run only scripts whose name starts with 03
"""

import sys
from pathlib import Path

import duckdb

REPO_ROOT = Path(__file__).resolve().parents[1]
DB_PATH = REPO_ROOT / "data" / "readmission.duckdb"
SQL_DIR = REPO_ROOT / "sql"


def main(prefixes: list[str]) -> None:
    scripts = sorted(SQL_DIR.glob("[0-9][0-9]_*.sql"))
    if prefixes:
        scripts = [s for s in scripts if s.name.startswith(tuple(prefixes))]
    if not scripts:
        sys.exit("No matching SQL scripts found.")

    # Paths inside the SQL files are relative to the repository root.
    con = duckdb.connect(str(DB_PATH))
    con.execute(f"SET file_search_path = '{REPO_ROOT.as_posix()}'")
    try:
        for script in scripts:
            print(f"Running {script.name} ...")
            con.execute(script.read_text(encoding="utf-8"))
    finally:
        con.close()
    print(f"Done. Database: {DB_PATH}")


if __name__ == "__main__":
    main(sys.argv[1:])
