WITH discipline_medals AS (
    SELECT
        country_code,
        discipline,
        COUNT(*) AS medals_per_discipline
    FROM medals
    WHERE medal_type IS NOT NULL
    GROUP BY country_code, discipline
)
SELECT
    country_code AS country,
    COUNT(discipline) AS total_sports,
    SUM(medals_per_discipline) AS total_medals,
    GROUP_CONCAT(discipline || ': ' || medals_per_discipline, ', ') AS medal_distribution
FROM discipline_medals
GROUP BY country_code
ORDER BY total_sports DESC, total_medals DESC
LIMIT 10;