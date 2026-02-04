-- Step 1: Collect basic athlete height information for medallists
WITH base_info AS (
    SELECT
        m.discipline,        -- Sport / discipline
        m.gender,            -- Male or Female
        a.height             -- Athlete height in cm
    FROM medallists m
    JOIN athletes a
        ON m.code_athlete = a.code
    WHERE a.height IS NOT NULL
      AND a.height > 0      -- Only consider valid positive heights
),

-- Step 2: Rank athletes by height within each discipline and gender
discipline_rank AS (
    SELECT
        discipline,
        gender,
        height,
        ROW_NUMBER() OVER (
            PARTITION BY discipline, gender
            ORDER BY height
        ) AS rn,               -- Rank within discipline/gender
        COUNT(*) OVER (PARTITION BY discipline, gender) AS cnt -- Total athletes in group
    FROM base_info
),

-- Step 3: Determine Q1 (20th percentile) and Q3 (80th percentile) heights per group
quartiles AS (
    SELECT
        discipline,
        gender,
        -- 20th percentile height
        MIN(CASE WHEN rn = MAX(1, CAST(0.20 * cnt AS INT)) THEN height END) AS q1,
        -- 80th percentile height
        MIN(CASE WHEN rn = MAX(1, CAST(0.80 * cnt AS INT)) THEN height END) AS q3,
        cnt AS total_athletes
    FROM discipline_rank
    GROUP BY discipline, gender, cnt
),

-- Step 4: Compute medal counts and average height per discipline and gender
medals_info AS (
    SELECT
        discipline,
        gender,
        COUNT(*) AS medal_count,         -- Number of medallists
        ROUND(AVG(height), 1) AS avg_height_cm -- Average height
    FROM base_info
    GROUP BY discipline, gender
),

-- Step 5: Count how many medallists fall within the ideal height range (Q1–Q3)
in_range AS (
    SELECT
        b.discipline,
        b.gender,
        COUNT(*) AS range_count
    FROM base_info b
    JOIN quartiles q
        ON b.discipline = q.discipline
       AND b.gender = q.gender
    WHERE b.height >= q.q1
      AND b.height <= q.q3
    GROUP BY b.discipline, b.gender
)

-- Step 6: Combine all information into final report
SELECT
    m.discipline,
    m.gender,
    m.avg_height_cm,                                  -- Average medallist height
    m.medal_count,                                    -- Total medallists
    q.q1 || '-' || q.q3 AS ideal_height_range,       -- Q1–Q3 ideal range
    ROUND(100.0 * r.range_count / m.medal_count, 1) AS pct_in_ideal_range -- % in ideal range
FROM medals_info m
JOIN quartiles q
    ON m.discipline = q.discipline
   AND m.gender = q.gender
JOIN in_range r
    ON m.discipline = r.discipline
   AND m.gender = r.gender
ORDER BY m.discipline, m.gender;                     -- Sort for readability
