WITH base_info AS (
    SELECT
        COALESCE(at.country_code, md.country_code) AS country_code,
        COALESCE(at.country, md.country) AS country,
        COALESCE(at.code, md.code_athlete) AS athlete_code,
        (julianday('2024-07-26') - julianday(COALESCE(at.birth_date, md.birth_date))) / 365.25 AS age
    FROM athletes at
    LEFT JOIN medallists md
        ON at.code = md.code_athlete
    WHERE COALESCE(at.birth_date, md.birth_date) IS NOT NULL
),

country_stats AS (
    SELECT
        country_code,
        country,
        COUNT(*) AS athlete_count,
        ROUND(AVG(age), 1) AS avg_age,
        CAST(ROUND(MIN(age), 0) AS INTEGER) AS min_age,
        CAST(ROUND(MAX(age), 0) AS INTEGER) AS max_age,
        SUM(age) AS sum_age,
        SUM(age * age) AS sq_age,
        -- Variance instead of std dev
        ROUND((SUM(age * age) * 1.0 / COUNT(*)) - (AVG(age) * AVG(age)), 2) AS age_variance
    FROM base_info
    GROUP BY country_code, country
),

medals_info AS (
    SELECT
        country_code,
        COUNT(*) AS total_medals
    FROM medallists
    WHERE is_medallist = 1
    GROUP BY country_code
),

combined AS (
    SELECT
        cs.country_code,
        cs.country,
        cs.athlete_count,
        cs.avg_age,
        cs.min_age,
        cs.max_age,
        cs.age_variance,
        COALESCE(mi.total_medals, 0) AS total_medals,
        CASE
            WHEN cs.athlete_count > 0 THEN ROUND(COALESCE(mi.total_medals, 0) * 1.0 / cs.athlete_count, 3)
            ELSE 0
        END AS medals_per_athlete
    FROM country_stats cs
    LEFT JOIN medals_info mi USING(country_code)
),

age_quartiles AS (
    SELECT
        *,
        NTILE(4) OVER (ORDER BY age_variance) AS quartile
    FROM combined
    WHERE age_variance IS NOT NULL
)

SELECT
    country_code,
    country,
    athlete_count,
    avg_age,
    age_variance,
    min_age,
    max_age,
    total_medals,
    ROUND(medals_per_athlete, 2) AS medals_per_athlete,
    CASE quartile
        WHEN 4 THEN 'High'
        WHEN 3 THEN 'Medium-High'
        WHEN 2 THEN 'Medium-Low'
        ELSE 'Low'
    END AS age_diversity_quartile
FROM age_quartiles
ORDER BY quartile DESC;
