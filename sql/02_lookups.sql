-- 02_lookups.sql
-- Build three lookup tables from IDS_mapping.csv.
--
-- IDS_mapping.csv is not a single table: it stacks three code lists
-- (admission_type_id, discharge_disposition_id, admission_source_id),
-- each with its own header row, separated by a line containing only ','.
-- It is read line by line (with line numbers, so the order is deterministic)
-- and each line is assigned to the block whose header precedes it.

CREATE OR REPLACE TEMP TABLE ids_lines AS
WITH raw AS (
    SELECT string_split(replace(content, chr(13), ''), chr(10)) AS lines  -- tolerate Windows line endings
    FROM read_text('data/raw/IDS_mapping.csv')
),
numbered AS (
    SELECT
        generate_subscripts(lines, 1) AS line_no,
        unnest(lines)                 AS line
    FROM raw
),
parsed AS (
    SELECT
        line_no,
        line,
        -- the code is everything before the first comma (codes never contain commas)
        trim(split_part(line, ',', 1)) AS code,
        -- the description is everything after the first comma; it may be quoted
        -- because some descriptions contain commas
        trim(trim(substr(line, strpos(line, ',') + 1)), '"') AS description
    FROM numbered
)
SELECT
    *,
    -- running count of header rows -> 1, 2, 3 for the three blocks
    sum(CASE WHEN code LIKE '%\_id' ESCAPE '\' THEN 1 ELSE 0 END)
        OVER (ORDER BY line_no) AS block_no
FROM parsed;

-- Keep only data rows: drop header rows, separator rows (','), and blank lines.
CREATE OR REPLACE TEMP VIEW ids_codes AS
SELECT block_no, CAST(code AS INTEGER) AS id, description
FROM ids_lines
WHERE regexp_matches(code, '^[0-9]+$');

CREATE OR REPLACE TABLE admission_type AS
SELECT id, description FROM ids_codes WHERE block_no = 1 ORDER BY id;

CREATE OR REPLACE TABLE discharge_disposition AS
SELECT id, description FROM ids_codes WHERE block_no = 2 ORDER BY id;

CREATE OR REPLACE TABLE admission_source AS
SELECT id, description FROM ids_codes WHERE block_no = 3 ORDER BY id;

-- Guard: make sure the three blocks were assigned in the expected order.
-- (Each header row should open exactly the block number listed here.)
CREATE OR REPLACE TEMP VIEW ids_block_check AS
SELECT block_no, code AS header
FROM ids_lines
WHERE code LIKE '%\_id' ESCAPE '\';
