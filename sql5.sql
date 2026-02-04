SELECT 
    c.country,
    c.total_medals,
    c.unique_medalists,
    ROUND(100.0 * t.top10_medals / c.total_medals, 1) || '%' AS top_10_athletes_share,
    d.athlete_name AS most_decorated_athlete,
    d.medal_total AS medal_count

FROM 
(
    -- Total medals and unique medalists per country
    SELECT 
        m.country,
        COUNT(*) AS total_medals,
        COUNT(DISTINCT m.code_athlete) AS unique_medalists
    FROM medallists m
    WHERE m.is_medallist = 1
    GROUP BY m.country
) c

JOIN 
(
    -- Sum of medals from top 10 athletes per country
    SELECT country, SUM(medal_total) AS top10_medals
    FROM 
    (
        SELECT 
            m.country,
            m.code_athlete,
            COUNT(*) AS medal_total,
            ROW_NUMBER() OVER (
                PARTITION BY m.country 
                ORDER BY COUNT(*) DESC
            ) AS rn
        FROM medallists m
        WHERE m.is_medallist = 1
        GROUP BY m.country, m.code_athlete
    )
    WHERE rn <= 10
    GROUP BY country
) t 
ON c.country = t.country

JOIN 
(
    -- Most decorated athlete per country
    SELECT 
        x.country,
        a.name AS athlete_name,
        x.medal_total
    FROM 
    (
        SELECT 
            m.country,
            m.code_athlete,
            COUNT(*) AS medal_total,
            ROW_NUMBER() OVER (
                PARTITION BY m.country 
                ORDER BY COUNT(*) DESC
            ) AS rn
        FROM medallists m
        WHERE m.is_medallist = 1
        GROUP BY m.country, m.code_athlete
    ) x
    JOIN athletes a 
        ON a.code = x.code_athlete
    WHERE x.rn = 1
) d
ON c.country = d.country;
