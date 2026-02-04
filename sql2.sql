WITH male_info AS (
    SELECT
        country_code AS country,
        COUNT(*) AS total_medals,
        RANK() OVER (
            ORDER BY COUNT(*) DESC
        ) AS male_rank
    FROM medallists
    WHERE gender = 'Male'
    GROUP BY country_code
),

male_sports AS (
    SELECT
        country_code AS country,
        discipline AS sport,
        RANK() OVER (
            PARTITION BY country_code
            ORDER BY COUNT(*) DESC
        ) AS sport_rank
    FROM medallists
    WHERE gender = 'Male'
    GROUP BY country_code, discipline
),

female_info AS (
    SELECT
        country_code AS country,
        COUNT(*) AS total_medals,
        RANK() OVER (
            ORDER BY COUNT(*) DESC
        ) AS female_rank
    FROM medallists
    WHERE gender = 'Female'
    GROUP BY country_code
),

female_sports AS (
    SELECT
        country_code AS country,
        discipline AS sport,
        RANK() OVER (
            PARTITION BY country_code
            ORDER BY COUNT(*) DESC
        ) AS sport_rank
    FROM medallists
    WHERE gender = 'Female'
    GROUP BY country_code, discipline
),

top_country AS (
    SELECT
        m.country AS country,
        m.male_rank,
        f.female_rank,
        m.total_medals AS male_medals,
        f.total_medals AS female_medals
    FROM male_info m
    INNER JOIN female_info f
        ON m.country = f.country
    WHERE
        m.male_rank <= 10
        AND f.female_rank <= 10
)

SELECT
    t.country,
    t.male_rank,
    t.female_rank,
    t.male_medals,
    t.female_medals,
    CASE
        WHEN t.male_medals > t.female_medals THEN 'Male'
        WHEN t.male_medals < t.female_medals THEN 'Female'
        ELSE 'Equal'
    END AS dominant_gender,
    (
        SELECT ms.sport
        FROM male_sports ms
        WHERE
            ms.country = t.country
            AND ms.sport_rank = 1
    ) AS top_male_sport,
    (
        SELECT fs.sport
        FROM female_sports fs
        WHERE
            fs.country = t.country
            AND fs.sport_rank = 1
    ) AS top_female_sport
FROM top_country t;
