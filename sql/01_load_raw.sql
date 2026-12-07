-- =============================================================================
-- 01_load_raw.sql
-- Load diabetic_data.csv (UCI "Diabetes 130-US Hospitals for Years 1999-2008",
-- dataset id 296) into a raw table. No filtering or transformation of values
-- happens here; cohort logic lives in 03_cohort.sql.
--
-- Run from the project root:
--   duckdb data/readmission.duckdb -c ".read sql/01_load_raw.sql"
-- =============================================================================

-- Missing values:
--   The source file codes missing values as '?'. They are converted to NULL on
--   load so that COUNT, IS NULL, and aggregates treat them as missing.
--   A1Cresult = 'None' and max_glu_serum = 'None' mean "test not performed",
--   not missing data, so they are intentionally kept as strings.
--
-- Column types:
--   sample_size = -1 makes DuckDB scan the whole file before inferring types.
--   With the default sample (first ~20k rows), sparse medication columns such as
--   acetohexamide were inferred as BOOLEAN, and the load failed when 'Steady'
--   first appeared at line 26,088.
--   diag_1-3 are ICD-9 codes: labels, not quantities, and they include V/E codes
--   such as 'V57' and 'E909'. They are fixed as VARCHAR regardless of inference.
--   examide, citoglipton, and diabetesMed are fixed as VARCHAR because full-file
--   inference reads their 'Yes'/'No' values as BOOLEAN. Keeping them as strings
--   makes them consistent with the other medication columns.

CREATE OR REPLACE TABLE raw_encounters AS
SELECT *
FROM read_csv(
    'data/raw/diabetic_data.csv',
    nullstr     = '?',
    sample_size = -1,
    types       = {
        'diag_1':      'VARCHAR',
        'diag_2':      'VARCHAR',
        'diag_3':      'VARCHAR',
        'examide':     'VARCHAR',
        'citoglipton': 'VARCHAR',
        'diabetesMed': 'VARCHAR'
    }
);


-- =============================================================================
-- Sanity checks (expected values verified against the source file)
-- =============================================================================

-- Column count (expect 50)
SELECT COUNT(*) AS n_columns
FROM information_schema.columns
WHERE table_name = 'raw_encounters';

-- Rows, distinct patients, and '?' converted to NULL
-- (expect 101,766 rows / 71,518 patients / 2,273 NULLs in race)
SELECT
    COUNT(*)                                AS n_rows,
    COUNT(DISTINCT patient_nbr)             AS n_patients,
    COUNT(CASE WHEN race IS NULL THEN 1 END) AS n_missing_race
FROM raw_encounters;

-- Outcome distribution (expect NO 54,864 / >30 35,545 / <30 11,357)
SELECT
    readmitted,
    COUNT(*) AS n_encounters
FROM raw_encounters
GROUP BY readmitted
ORDER BY n_encounters DESC;