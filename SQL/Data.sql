SELECT COUNT(*) AS rows_after_cleaning FROM insurance;

SELECT COUNT(*) AS remaining_duplicate_groups
FROM (
    SELECT 1
    FROM insurance
    GROUP BY age, sex, bmi, children, smoker, region, charges
    HAVING COUNT(*) > 1
);

SELECT
        sex,
        COUNT(*) AS count,
        ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percentage
    FROM insurance
    GROUP BY sex
    ORDER BY count DESC;

SELECT
        smoker,
        COUNT(*) AS count,
        ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percentage
    FROM insurance
    GROUP BY smoker
    ORDER BY count DESC;

SELECT
        region,
        COUNT(*) AS count,
        ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percentage
    FROM insurance
    GROUP BY region
    ORDER BY count DESC;

SELECT
        'age' AS col,
        COUNT(*) AS count,
        ROUND(AVG(age), 2) AS mean,
        ROUND(SQRT((SUM(age * age) - COUNT(*) * AVG(age) * AVG(age)) / (COUNT(*) - 1)), 2) AS std,
        MIN(age) AS min,
        ROUND((SELECT AVG(x) FROM (
                    SELECT age AS x,
                           ROW_NUMBER() OVER (ORDER BY age) AS rn,
                           COUNT(*) OVER () AS n
                    FROM insurance
               ) WHERE rn IN ((n + 1) / 2, (n + 2) / 2)), 2) AS median,
        MAX(age) AS max
    FROM insurance
     UNION ALL 
    SELECT
        'bmi' AS col,
        COUNT(*) AS count,
        ROUND(AVG(bmi), 2) AS mean,
        ROUND(SQRT((SUM(bmi * bmi) - COUNT(*) * AVG(bmi) * AVG(bmi)) / (COUNT(*) - 1)), 2) AS std,
        MIN(bmi) AS min,
        ROUND((SELECT AVG(x) FROM (
                    SELECT bmi AS x,
                           ROW_NUMBER() OVER (ORDER BY bmi) AS rn,
                           COUNT(*) OVER () AS n
                    FROM insurance
               ) WHERE rn IN ((n + 1) / 2, (n + 2) / 2)), 2) AS median,
        MAX(bmi) AS max
    FROM insurance
     UNION ALL 
    SELECT
        'children' AS col,
        COUNT(*) AS count,
        ROUND(AVG(children), 2) AS mean,
        ROUND(SQRT((SUM(children * children) - COUNT(*) * AVG(children) * AVG(children)) / (COUNT(*) - 1)), 2) AS std,
        MIN(children) AS min,
        ROUND((SELECT AVG(x) FROM (
                    SELECT children AS x,
                           ROW_NUMBER() OVER (ORDER BY children) AS rn,
                           COUNT(*) OVER () AS n
                    FROM insurance
               ) WHERE rn IN ((n + 1) / 2, (n + 2) / 2)), 2) AS median,
        MAX(children) AS max
    FROM insurance
     UNION ALL 
    SELECT
        'charges' AS col,
        COUNT(*) AS count,
        ROUND(AVG(charges), 2) AS mean,
        ROUND(SQRT((SUM(charges * charges) - COUNT(*) * AVG(charges) * AVG(charges)) / (COUNT(*) - 1)), 2) AS std,
        MIN(charges) AS min,
        ROUND((SELECT AVG(x) FROM (
                    SELECT charges AS x,
                           ROW_NUMBER() OVER (ORDER BY charges) AS rn,
                           COUNT(*) OVER () AS n
                    FROM insurance
               ) WHERE rn IN ((n + 1) / 2, (n + 2) / 2)), 2) AS median,
        MAX(charges) AS max
    FROM insurance;

WITH ranked AS (
    SELECT
        smoker,
        charges,
        ROW_NUMBER() OVER (PARTITION BY smoker ORDER BY charges) AS rn,
        COUNT(*) OVER (PARTITION BY smoker) AS n
    FROM insurance
)
SELECT
    smoker,
    COUNT(*) AS customers,
    ROUND(AVG(charges), 0) AS avg_charges,
    ROUND(AVG(CASE WHEN rn IN ((n + 1) / 2, (n + 2) / 2) THEN charges END), 0) AS median_charges,
    ROUND(MIN(charges), 0) AS min_charges,
    ROUND(MAX(charges), 0) AS max_charges
FROM ranked
GROUP BY smoker;

SELECT
    CASE
        WHEN age < 30 THEN '18-29'
        WHEN age < 40 THEN '30-39'
        WHEN age < 50 THEN '40-49'
        ELSE '50-64'
    END AS age_group,
    COUNT(*) AS customers,
    ROUND(AVG(charges), 0) AS avg_charges
FROM insurance
GROUP BY age_group
ORDER BY age_group;

SELECT
    CASE
        WHEN age < 30 THEN '18-29'
        WHEN age < 40 THEN '30-39'
        WHEN age < 50 THEN '40-49'
        ELSE '50-64'
    END AS age_group,
    ROUND(AVG(CASE WHEN smoker = 'no'  THEN charges END), 0) AS avg_non_smoker,
    ROUND(AVG(CASE WHEN smoker = 'yes' THEN charges END), 0) AS avg_smoker
FROM insurance
GROUP BY age_group
ORDER BY age_group;

SELECT
    CASE
        WHEN bmi <= 18.5 THEN '1-Underweight'
        WHEN bmi <= 25   THEN '2-Normal'
        WHEN bmi <= 30   THEN '3-Overweight'
        ELSE '4-Obese'
    END AS bmi_category,
    COUNT(*) AS customers,
    ROUND(AVG(charges), 0) AS avg_charges
FROM insurance
GROUP BY bmi_category
ORDER BY bmi_category;

SELECT
    smoker,
    CASE
        WHEN bmi <= 18.5 THEN '1-Underweight'
        WHEN bmi <= 25   THEN '2-Normal'
        WHEN bmi <= 30   THEN '3-Overweight'
        ELSE '4-Obese'
    END AS bmi_category,
    COUNT(*) AS customers,
    ROUND(AVG(charges), 0) AS avg_charges
FROM insurance
GROUP BY smoker, bmi_category
ORDER BY smoker, bmi_category;

SELECT
    CASE WHEN bmi >= 30 THEN 'BMI >= 30' ELSE 'BMI < 30' END AS bmi_group,
    COUNT(*) AS customers,
    ROUND(AVG(charges), 0) AS avg_charges
FROM insurance
WHERE smoker = 'yes'
GROUP BY bmi_group;

SELECT
        smoker,
        'age' AS feature,
        ROUND((n * sxy - sx * sy) / SQRT((n * sxx - sx * sx) * (n * syy - sy * sy)), 2) AS corr_with_charges
    FROM (
        SELECT
            smoker,
            COUNT(*) * 1.0 AS n,
            SUM(age) AS sx,
            SUM(charges) AS sy,
            SUM(age * charges) AS sxy,
            SUM(age * age) AS sxx,
            SUM(charges * charges) AS syy
        FROM insurance
        GROUP BY smoker
    )
     UNION ALL 
    SELECT
        smoker,
        'bmi' AS feature,
        ROUND((n * sxy - sx * sy) / SQRT((n * sxx - sx * sx) * (n * syy - sy * sy)), 2) AS corr_with_charges
    FROM (
        SELECT
            smoker,
            COUNT(*) * 1.0 AS n,
            SUM(bmi) AS sx,
            SUM(charges) AS sy,
            SUM(bmi * charges) AS sxy,
            SUM(bmi * bmi) AS sxx,
            SUM(charges * charges) AS syy
        FROM insurance
        GROUP BY smoker
    )
     ORDER BY smoker, feature;

SELECT sex, COUNT(*) AS customers, ROUND(AVG(charges), 0) AS avg_charges,
       ROUND(100.0 * SUM(smoker = 'yes') / COUNT(*), 1) AS smoker_pct
FROM insurance
GROUP BY sex;

SELECT children, COUNT(*) AS customers, ROUND(AVG(charges), 0) AS avg_charges,
       ROUND(100.0 * SUM(smoker = 'yes') / COUNT(*), 1) AS smoker_pct
FROM insurance
GROUP BY children
ORDER BY children;

SELECT region, COUNT(*) AS customers, ROUND(AVG(charges), 0) AS avg_charges,
       ROUND(AVG(charges) - (SELECT AVG(charges) FROM insurance), 0) AS diff_from_overall,
       ROUND(100.0 * SUM(smoker = 'yes') / COUNT(*), 1) AS smoker_pct
FROM insurance
GROUP BY region
ORDER BY avg_charges DESC;

SELECT region, COUNT(*) AS customers, ROUND(AVG(charges), 0) AS avg_charges
FROM insurance
WHERE smoker = 'no'
GROUP BY region
ORDER BY avg_charges DESC;

SELECT sex, COUNT(*) AS customers, ROUND(AVG(charges), 0) AS avg_charges
FROM insurance
WHERE smoker = 'no'
GROUP BY sex;

SELECT children, COUNT(*) AS customers, ROUND(AVG(charges), 0) AS avg_charges
FROM insurance
WHERE smoker = 'no'
GROUP BY children
ORDER BY children;

WITH ordered AS (
        SELECT bmi AS x, ROW_NUMBER() OVER (ORDER BY bmi) - 1 AS rn
        FROM insurance
    ),
    pos AS (
        SELECT (COUNT(*) - 1) * 0.25 AS p1, (COUNT(*) - 1) * 0.75 AS p3 FROM insurance
    ),
    quart AS (
        SELECT
            (SELECT x FROM ordered WHERE rn = CAST(p1 AS INT))
              + (p1 - CAST(p1 AS INT)) * ((SELECT x FROM ordered WHERE rn = CAST(p1 AS INT) + 1)
                                          - (SELECT x FROM ordered WHERE rn = CAST(p1 AS INT))) AS q1,
            (SELECT x FROM ordered WHERE rn = CAST(p3 AS INT))
              + (p3 - CAST(p3 AS INT)) * ((SELECT x FROM ordered WHERE rn = CAST(p3 AS INT) + 1)
                                          - (SELECT x FROM ordered WHERE rn = CAST(p3 AS INT))) AS q3
        FROM pos
    )
    SELECT
        'bmi' AS col,
        ROUND(q1, 2) AS q1,
        ROUND(q3, 2) AS q3,
        q3 + 1.5 * (q3 - q1) AS upper_bound,
        (SELECT COUNT(*) FROM insurance WHERE bmi > q3 + 1.5 * (q3 - q1)) AS outliers
    FROM quart;

WITH ordered AS (
        SELECT charges AS x, ROW_NUMBER() OVER (ORDER BY charges) - 1 AS rn
        FROM insurance
    ),
    pos AS (
        SELECT (COUNT(*) - 1) * 0.25 AS p1, (COUNT(*) - 1) * 0.75 AS p3 FROM insurance
    ),
    quart AS (
        SELECT
            (SELECT x FROM ordered WHERE rn = CAST(p1 AS INT))
              + (p1 - CAST(p1 AS INT)) * ((SELECT x FROM ordered WHERE rn = CAST(p1 AS INT) + 1)
                                          - (SELECT x FROM ordered WHERE rn = CAST(p1 AS INT))) AS q1,
            (SELECT x FROM ordered WHERE rn = CAST(p3 AS INT))
              + (p3 - CAST(p3 AS INT)) * ((SELECT x FROM ordered WHERE rn = CAST(p3 AS INT) + 1)
                                          - (SELECT x FROM ordered WHERE rn = CAST(p3 AS INT))) AS q3
        FROM pos
    )
    SELECT
        'charges' AS col,
        ROUND(q1, 2) AS q1,
        ROUND(q3, 2) AS q3,
        q3 + 1.5 * (q3 - q1) AS upper_bound,
        (SELECT COUNT(*) FROM insurance WHERE charges > q3 + 1.5 * (q3 - q1)) AS outliers
    FROM quart;

SELECT smoker, COUNT(*) AS outliers
FROM insurance
WHERE charges > 34524.777625
GROUP BY smoker;

SELECT region, age, sex, bmi, children, smoker, ROUND(charges, 0) AS charges
FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY region ORDER BY charges DESC) AS rk
    FROM insurance
)
WHERE rk = 1
ORDER BY charges DESC;

SELECT
    id, age, smoker, ROUND(charges, 0) AS charges,
    ROUND(AVG(charges) OVER (PARTITION BY smoker), 0) AS group_avg,
    ROUND(charges - AVG(charges) OVER (PARTITION BY smoker), 0) AS diff_from_group
FROM insurance
ORDER BY diff_from_group DESC
LIMIT 10;
