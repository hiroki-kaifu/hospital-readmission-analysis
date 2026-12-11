-- =============================================================================
-- 02_lookup_tables.sql
-- Build three lookup tables from IDS_mapping.csv, which maps the numeric codes
-- in diabetic_data.csv to text descriptions:
--   lkp_admission_type         (8 rows)   e.g. Emergency, Elective
--   lkp_discharge_disposition  (30 rows)  e.g. Discharged to home, Expired
--   lkp_admission_source       (25 rows)  e.g. Emergency Room, Physician Referral
--
-- Requires raw_encounters from 01_load_raw.sql (used in the final check).
--
-- Run from the project root:
--   duckdb data/readmission.duckdb -c ".read sql/02_lookup_tables.sql"
-- =============================================================================

-- File layout:
--   IDS_mapping.csv holds all three code tables stacked vertically in one file.
--   Each block starts with its own header row (e.g. "admission_type_id,description"),
--   and blocks are separated by a line containing only ",". Some descriptions
--   have a leading space. The raw file is split here in SQL rather than edited
--   by hand, so the whole pipeline can be reproduced from the original download.
--
-- Placeholder descriptions:
--   Some IDs have descriptions such as 'NULL', 'Not Mapped', 'Not Available', or
--   'Unknown/Invalid'. These are text strings, not SQL NULLs. They are kept
--   exactly as in the source here; how to treat them is decided in 03_cohort.sql.


-- -----------------------------------------------------------------------------
-- Step 1: Read the file and number each block
-- -----------------------------------------------------------------------------
-- Every row is read as text (header = false, all_varchar = true), including the
-- three header rows. Header rows are the ones whose first column is not empty
-- and cannot be converted to an integer. A running count of header rows then
-- gives each row its block number (1, 2, or 3). Separator rows inherit the
-- block number above them and are dropped in Step 2.
--
-- Note: row_number() OVER () relies on DuckDB keeping the file's row order,
-- which is its default behavior when reading a single file.

CREATE OR REPLACE TEMP TABLE ids_blocked AS
WITH raw AS (
    SELECT
        row_number() OVER () AS line_no,
        column0              AS id_raw,
        column1              AS description_raw
    FROM read_csv('data/raw/IDS_mapping.csv', header = false, all_varchar = true)
),
flagged AS (
    SELECT
        *,
        CASE
            WHEN id_raw IS NOT NULL AND TRY_CAST(id_raw AS INTEGER) IS NULL THEN 1
            ELSE 0
        END AS is_header                                      -- 1 = header row, 0 = anything else
    FROM raw
),
blocked AS (
    SELECT
        *,
        SUM(is_header) OVER (ORDER BY line_no) AS block_no    -- running count of headers so far
    FROM flagged
)
SELECT *
FROM blocked;


-- -----------------------------------------------------------------------------
-- Step 2: Build one lookup table per block
-- -----------------------------------------------------------------------------
-- Drop header and separator rows, convert IDs to integers, and strip the
-- leading spaces in descriptions. CAST (not TRY_CAST) is used on purpose:
-- only data rows remain, so a value that fails to convert should stop the
-- script rather than silently become NULL. ID column names match
-- raw_encounters so the joins in later scripts are easy to read.

CREATE OR REPLACE TABLE lkp_admission_type AS
SELECT
    CAST(id_raw AS INTEGER) AS admission_type_id,
    TRIM(description_raw)   AS description
FROM ids_blocked
WHERE block_no = 1
  AND is_header = 0          -- drop the header row
  AND id_raw IS NOT NULL     -- drop the separator row
ORDER BY admission_type_id;

CREATE OR REPLACE TABLE lkp_discharge_disposition AS
SELECT
    CAST(id_raw AS INTEGER) AS discharge_disposition_id,
    TRIM(description_raw)   AS description
FROM ids_blocked
WHERE block_no = 2
  AND is_header = 0
  AND id_raw IS NOT NULL
ORDER BY discharge_disposition_id;

CREATE OR REPLACE TABLE lkp_admission_source AS
SELECT
    CAST(id_raw AS INTEGER) AS admission_source_id,
    TRIM(description_raw)   AS description
FROM ids_blocked
WHERE block_no = 3
  AND is_header = 0
  AND id_raw IS NOT NULL
ORDER BY admission_source_id;


-- -----------------------------------------------------------------------------
-- Checks
-- -----------------------------------------------------------------------------

-- 1. Row counts. Expected: 8 / 30 / 25 (the number of data rows in each block).
SELECT 'lkp_admission_type' AS table_name, COUNT(*) AS n_rows FROM lkp_admission_type
UNION ALL
SELECT 'lkp_discharge_disposition', COUNT(*) FROM lkp_discharge_disposition
UNION ALL
SELECT 'lkp_admission_source', COUNT(*) FROM lkp_admission_source;

-- 2. Column types and a sample of values. Expected: the ID column is INTEGER,
--    and descriptions have no leading space (this block had 16 such rows).
DESCRIBE lkp_admission_source;
SELECT * FROM lkp_admission_source LIMIT 5;

-- 3. Anti-join: every ID in raw_encounters should have a lookup row.
--    LEFT JOIN keeps all encounters; a NULL lookup ID means no match was found.
--    Expected: 0 for all three columns.
SELECT 'admission_type_id' AS id_column, COUNT(*) AS n_unmatched
FROM raw_encounters e
LEFT JOIN lkp_admission_type l
       ON e.admission_type_id = l.admission_type_id
WHERE l.admission_type_id IS NULL

UNION ALL

SELECT 'discharge_disposition_id', COUNT(*)
FROM raw_encounters e
LEFT JOIN lkp_discharge_disposition l
       ON e.discharge_disposition_id = l.discharge_disposition_id
WHERE l.discharge_disposition_id IS NULL

UNION ALL

SELECT 'admission_source_id', COUNT(*)
FROM raw_encounters e
LEFT JOIN lkp_admission_source l
       ON e.admission_source_id = l.admission_source_id
WHERE l.admission_source_id IS NULL;