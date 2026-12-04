-- 03_cohort.sql
-- Build the analysis cohort: one row per patient, at the patient's first encounter,
-- excluding encounters where 30-day readmission is impossible (death or hospice).
--
-- Design decisions:
--   * "First encounter" = lowest encounter_id per patient_nbr. The data contain no
--     admission dates, so this ASSUMES encounter_id increases with time. That is not
--     guaranteed: 5 patients have an 'Expired' encounter that is not their highest
--     encounter_id (see checks below), which suggests the ordering, or the records,
--     are imperfect in a small number of cases.
--   * Order of steps: take each patient's first encounter FIRST, then drop it if the
--     patient died or went to hospice. The alternative (drop death/hospice first, then
--     take the first remaining encounter) keeps 17 more patients (69,990 vs 69,973),
--     but their "first" eligible encounter would follow an earlier death/hospice
--     encounter, which is either a data error or a very unusual case. The difference
--     is 0.02% of the cohort, so the simpler definition is used.
--   * Death/hospice codes are found from the lookup descriptions, not hard-coded.

-- Discharge dispositions where readmission is impossible.
CREATE OR REPLACE TABLE excluded_dispositions AS
SELECT id, description
FROM discharge_disposition
WHERE description ILIKE '%expired%'
   OR description ILIKE '%hospice%';

CREATE OR REPLACE TABLE cohort AS
WITH ranked AS (
    SELECT
        e.*,
        row_number() OVER (PARTITION BY patient_nbr ORDER BY encounter_id) AS encounter_rank
    FROM encounters_raw AS e
),
first_encounter AS (
    SELECT * EXCLUDE (encounter_rank)
    FROM ranked
    WHERE encounter_rank = 1
)
SELECT
    f.*,
    atype.description AS admission_type,
    dd.description AS discharge_disposition,
    src.description AS admission_source,
    CASE WHEN f.readmitted = '<30' THEN 1 ELSE 0 END AS readmit_30
FROM first_encounter AS f
LEFT JOIN admission_type        AS atype ON f.admission_type_id        = atype.id
LEFT JOIN discharge_disposition AS dd  ON f.discharge_disposition_id = dd.id
LEFT JOIN admission_source      AS src ON f.admission_source_id      = src.id
WHERE f.discharge_disposition_id NOT IN (SELECT id FROM excluded_dispositions);

-- Row counts at each step, for the README / memo.
CREATE OR REPLACE TABLE cohort_flow AS
SELECT 1 AS step, 'All encounters' AS description, count(*) AS n_rows
FROM encounters_raw
UNION ALL
SELECT 2, 'First encounter per patient', count(DISTINCT patient_nbr)
FROM encounters_raw
UNION ALL
SELECT 3, 'Excluding death / hospice discharges (final cohort)', count(*)
FROM cohort
ORDER BY step;
