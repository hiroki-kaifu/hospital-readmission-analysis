-- 01_load_raw.sql
-- Load the UCI encounter file into DuckDB as-is (one row per hospital encounter).
-- Run from the repository root (paths are relative to it).
--
-- Notes on the raw file:
--   * Missing values are coded as '?'; they are read as NULL.
--   * In max_glu_serum and A1Cresult, 'None' means "test not performed".
--     It is kept as a category, NOT converted to NULL, because whether a test
--     was done is itself informative (and is the exposure in the HbA1c analysis).
--   * diag_1..diag_3 hold ICD-9 codes, which include letters (e.g. 'V27', 'E888'),
--     so they are forced to VARCHAR rather than letting the sniffer guess a number.
--   * Type detection is limited to BIGINT or VARCHAR. Otherwise the sniffer reads
--     the 'No'/'Yes' medication columns as BOOLEAN and then fails on values such
--     as 'Steady' or 'Up' that appear only far into the file.

CREATE OR REPLACE TABLE encounters_raw AS
SELECT *
FROM read_csv(
    'data/raw/diabetic_data.csv',
    header = true,
    nullstr = '?',
    auto_type_candidates = ['BIGINT', 'VARCHAR'],
    sample_size = -1,
    types = {
        'diag_1': 'VARCHAR',
        'diag_2': 'VARCHAR',
        'diag_3': 'VARCHAR',
        'max_glu_serum': 'VARCHAR',
        'A1Cresult': 'VARCHAR'
    }
);
