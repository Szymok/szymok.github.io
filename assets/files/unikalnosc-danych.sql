-- Unikalność danych i duplikaty w SQL: dane testowe i 3 zapytania
-- PostgreSQL 15+ (baza z kodowaniem UTF8). Dane są syntetyczne.

CREATE EXTENSION IF NOT EXISTS unaccent;
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE EXTENSION IF NOT EXISTS fuzzystrmatch;

DROP TABLE IF EXISTS stg_players;

CREATE TABLE stg_players (
    row_id        SERIAL PRIMARY KEY,
    source_system TEXT NOT NULL,
    external_id   TEXT,
    full_name     TEXT NOT NULL,
    birth_date    DATE NOT NULL,
    club_name     TEXT NOT NULL,
    loaded_at     TIMESTAMPTZ NOT NULL
);

INSERT INTO stg_players (source_system, external_id, full_name, birth_date, club_name, loaded_at) VALUES
  ('fbref',         'fb_lewa_01',    'Robert Lewandowski',   '1988-08-21', 'FC Barcelona',       '2025-10-01 08:00:00+00'),
  ('fbref',         'fb_lewa_01',    'Robert Lewandowski',   '1988-08-21', 'FC Barcelona',       '2025-10-02 08:00:00+00'),
  ('transfermarkt', 'tm_38253',      'Robert  Lewandowski ', '1988-08-21', 'Barcelona',          '2025-10-02 09:00:00+00'),
  ('manual_csv',    NULL,            'Robert Lewandowsky',   '1988-08-21', 'FC Barcelona',       '2025-10-02 10:00:00+00'),
  ('fbref',         'fb_ziel_01',    'Piotr Zieliński',      '1994-05-20', 'Inter',              '2025-10-01 08:00:00+00'),
  ('transfermarkt', 'tm_181136',     'piotr zielinski',      '1994-05-20', 'Inter Milan',        '2025-10-02 09:00:00+00'),
  ('fbref',         'fb_suarez_uy',  'Luis Suárez',          '1987-01-24', 'Inter Miami CF',     '2025-10-01 08:00:00+00'),
  ('fbref',         'fb_suarez_co',  'Luis Suárez',          '1997-12-02', 'Sporting CP',        '2025-10-01 08:00:00+00'),
  ('fbref',         'fb_dembele_fr', 'Moussa Dembélé',       '1996-07-12', 'Olympique Lyonnais', '2025-10-01 08:00:00+00'),
  ('manual_csv',    NULL,            'Mousa Dembélé',        '1987-07-16', 'Retired',            '2025-10-01 08:00:00+00');

-- U1: duplikaty klucza źródłowego (GROUP BY) i dwa wskaźniki unikalności
WITH key_groups AS (
    SELECT source_system, external_id, COUNT(*) AS row_cnt
    FROM stg_players
    WHERE external_id IS NOT NULL
    GROUP BY source_system, external_id
)
SELECT
    SUM(row_cnt)                                             AS total_checked_rows,
    COUNT(*)                                                 AS distinct_keys,
    COUNT(*) FILTER (WHERE row_cnt = 1)                      AS singleton_rows,
    COUNT(*) FILTER (WHERE row_cnt > 1)                      AS duplicated_keys,
    COALESCE(SUM(row_cnt - 1) FILTER (WHERE row_cnt > 1), 0) AS excess_duplicate_rows,
    ROUND(100.0 * COUNT(*) / NULLIF(SUM(row_cnt), 0), 2)     AS uniqueness_distinct_pct,
    ROUND(100.0 * COUNT(*) FILTER (WHERE row_cnt = 1)
          / NULLIF(SUM(row_cnt), 0), 2)                      AS uniqueness_singleton_pct
FROM key_groups;

-- U2: normalizacja tekstu + ROW_NUMBER() do wykrywania duplikatów między źródłami
WITH normalized AS (
    SELECT
        row_id, source_system, full_name,
        regexp_replace(btrim(lower(unaccent(normalize(full_name, NFC)))), '\s+', ' ', 'g') AS norm_name,
        birth_date, loaded_at
    FROM stg_players
),
ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (PARTITION BY norm_name, birth_date ORDER BY loaded_at DESC, row_id DESC) AS rn,
        COUNT(*)     OVER (PARTITION BY norm_name, birth_date) AS grp_cnt
    FROM normalized
)
SELECT row_id, source_system, full_name, norm_name, birth_date, rn, grp_cnt
FROM ranked
WHERE grp_cnt > 1
ORDER BY norm_name, rn;

-- U3: dopasowanie rozmyte (pg_trgm + levenshtein) i rola kontekstu (data urodzenia)
WITH normalized AS (
    SELECT
        row_id, full_name,
        regexp_replace(btrim(lower(unaccent(normalize(full_name, NFC)))), '\s+', ' ', 'g') AS norm_name,
        birth_date, loaded_at
    FROM stg_players
),
reps AS (
    SELECT DISTINCT ON (norm_name, birth_date) row_id, full_name, norm_name, birth_date
    FROM normalized
    ORDER BY norm_name, birth_date, loaded_at DESC, row_id DESC
)
SELECT
    p1.row_id AS id_1, p1.full_name AS name_1, p1.birth_date AS dob_1,
    p2.row_id AS id_2, p2.full_name AS name_2, p2.birth_date AS dob_2,
    ROUND(similarity(p1.norm_name, p2.norm_name)::numeric, 4) AS trgm_sim,
    levenshtein(p1.norm_name, p2.norm_name)                   AS lev_dist,
    (p1.birth_date = p2.birth_date)                           AS same_birth_date
FROM reps p1
JOIN reps p2
  ON p1.row_id < p2.row_id
 AND similarity(p1.norm_name, p2.norm_name) >= 0.45
ORDER BY same_birth_date DESC, trgm_sim DESC;
