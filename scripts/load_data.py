"""Load the UCI diabetes readmission files into a local DuckDB database.

Usage (from the repository root):
    python scripts/load_data.py

Expects diabetic_data.csv and IDS_mapping.csv in data/raw/ and writes
readmission.duckdb to the repository root. Creates four tables:
    encounters             one row per hospital encounter (diabetic_data.csv)
    admission_type         code -> description
    discharge_disposition  code -> description
    admission_source       code -> description
"""

import csv
from pathlib import Path

import duckdb
import pandas as pd

REPO_ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = REPO_ROOT / "data" / "raw"
DB_PATH = REPO_ROOT / "readmission.duckdb"

ENCOUNTERS_CSV = RAW_DIR / "diabetic_data.csv"
MAPPING_CSV = RAW_DIR / "IDS_mapping.csv"

# IDS_mapping.csv stacks three code lists in one file, each starting with
# its own header row. Map each header to the table it should become.
MAPPING_TABLES = {
    "admission_type_id": "admission_type",
    "discharge_disposition_id": "discharge_disposition",
    "admission_source_id": "admission_source",
}


def load_encounters(con: duckdb.DuckDBPyConnection) -> None:
    # '?' marks missing values. 'None' in A1Cresult / max_glu_serum means
    # "test not done" and is kept as a value, not treated as missing.
    # Types are limited to BIGINT/VARCHAR so that Yes/No medication columns
    # are not guessed as BOOLEAN; ICD-9 diagnosis codes (e.g. 'V27') stay text.
    con.execute(f"""
        CREATE OR REPLACE TABLE encounters AS
        SELECT * FROM read_csv(
            '{ENCOUNTERS_CSV.as_posix()}',
            header = true,
            nullstr = '?',
            auto_type_candidates = ['BIGINT', 'VARCHAR'],
            sample_size = -1,
            types = {{'diag_1': 'VARCHAR', 'diag_2': 'VARCHAR', 'diag_3': 'VARCHAR'}}
        )
    """)


def split_mapping_file() -> dict[str, pd.DataFrame]:
    """Split IDS_mapping.csv into one DataFrame per code list."""
    blocks: dict[str, list[tuple[int, str]]] = {}
    current = None
    with open(MAPPING_CSV, newline="", encoding="utf-8") as f:
        for row in csv.reader(f):
            if not row or not row[0].strip():
                continue  # blank or ',' separator line
            code, description = row[0].strip(), row[1].strip()
            if code in MAPPING_TABLES:
                current = MAPPING_TABLES[code]  # header row starts a new block
                blocks[current] = []
            else:
                blocks[current].append((int(code), description))
    return {
        name: pd.DataFrame(rows, columns=["id", "description"])
        for name, rows in blocks.items()
    }


def main() -> None:
    missing = [p.name for p in (ENCOUNTERS_CSV, MAPPING_CSV) if not p.exists()]
    if missing:
        raise SystemExit(
            f"Missing {', '.join(missing)} in {RAW_DIR}. "
            "Download the dataset from the UCI repository and place the files there."
        )

    con = duckdb.connect(str(DB_PATH))
    load_encounters(con)
    for name, df in split_mapping_file().items():
        con.execute(f"CREATE OR REPLACE TABLE {name} AS SELECT * FROM df")

    for table in ["encounters", *MAPPING_TABLES.values()]:
        n = con.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
        print(f"{table:25s} {n:>10,d} rows")
    con.close()
    print(f"\nLoaded into {DB_PATH.name}")


if __name__ == "__main__":
    main()
