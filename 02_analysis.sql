-- =====================================================================
-- Mozambique Digital Connectivity & Economy (2000-2024)
-- 02_analysis.sql : analysis queries (SQLite 3.35+, window + math functions)
-- Each query starts with a "-- name:" tag so a script can run them one by one.
-- Run 01_schema.sql and load the CSVs from /data first.
-- =====================================================================


-- name: q01_snapshot_by_year
-- Business question: how much did the country change between 2000 and 2024?
SELECT
    year,
    ROUND(internet_users_per_100, 2)        AS internet_per_100,
    ROUND(mobile_subs_per_100, 1)           AS mobile_per_100,
    ROUND(gdp_current_usd / 1e9, 2)         AS gdp_usd_bn,
    ROUND(population / 1e6, 2)              AS population_m,
    ROUND(gdp_per_capita_usd, 0)            AS gdp_per_capita_usd,
    ROUND(internet_users_est / 1e6, 2)      AS internet_users_m
FROM v_enriched
WHERE year IN (2000, 2005, 2010, 2015, 2020, 2024)
ORDER BY year;


-- name: q02_cagr_2010_2024
-- Compound annual growth rate (CAGR) of key metrics, 2010 -> 2024 (14 years)
SELECT
    'Internet users per 100'  AS metric,
    ROUND((POWER(b.internet_users_per_100 / a.internet_users_per_100, 1.0 / 14) - 1) * 100, 1) AS cagr_pct
FROM v_enriched a JOIN v_enriched b ON a.year = 2010 AND b.year = 2024
UNION ALL
SELECT 'GDP (current USD)',
    ROUND((POWER(b.gdp_current_usd / a.gdp_current_usd, 1.0 / 14) - 1) * 100, 1)
FROM v_enriched a JOIN v_enriched b ON a.year = 2010 AND b.year = 2024
UNION ALL
SELECT 'GDP per capita (current USD)',
    ROUND((POWER(b.gdp_per_capita_usd / a.gdp_per_capita_usd, 1.0 / 14) - 1) * 100, 1)
FROM v_enriched a JOIN v_enriched b ON a.year = 2010 AND b.year = 2024
UNION ALL
SELECT 'Population',
    ROUND((POWER(1.0 * b.population / a.population, 1.0 / 14) - 1) * 100, 1)
FROM v_enriched a JOIN v_enriched b ON a.year = 2010 AND b.year = 2024;


-- name: q03_top_internet_gains
-- Which years added the most internet users per 100 people (percentage points)?
SELECT
    RANK() OVER (ORDER BY internet_yoy_pp DESC) AS rank,
    year,
    ROUND(internet_yoy_pp, 2)                  AS gain_pp,
    ROUND(internet_users_per_100, 2)           AS internet_per_100
FROM v_enriched
WHERE internet_yoy_pp IS NOT NULL
ORDER BY rank
LIMIT 5;


-- name: q04_period_summary
-- Compare three periods using CASE + GROUP BY
SELECT
    CASE
        WHEN year BETWEEN 2000 AND 2009 THEN '2000-2009'
        WHEN year BETWEEN 2010 AND 2019 THEN '2010-2019'
        ELSE '2020-2024'
    END                                           AS period,
    COUNT(*)                                      AS years,
    ROUND(AVG(internet_yoy_pp), 2)                AS avg_internet_gain_pp_per_year,
    ROUND(AVG(mobile_subs_per_100), 1)            AS avg_mobile_per_100,
    ROUND(AVG(gdp_yoy_pct) * 100, 1)              AS avg_gdp_growth_pct_usd,
    ROUND(AVG(gdp_per_capita_usd), 0)             AS avg_gdp_per_capita_usd
FROM v_enriched
GROUP BY period
ORDER BY period;


-- name: q05_data_quality_constant_steps
-- Data-quality check: identical year-over-year steps suggest estimated /
-- interpolated values rather than independent annual measurements.
SELECT
    year,
    internet_users_per_100,
    ROUND(internet_yoy_pp, 6) AS yoy_pp
FROM v_enriched
WHERE ROUND(internet_yoy_pp, 6) = 0.5
ORDER BY year;


-- name: q06_biggest_mobile_drops
-- Anomaly detection: largest annual falls in mobile subscriptions per 100 people
SELECT
    year,
    ROUND(mobile_subs_per_100, 1)  AS mobile_per_100,
    ROUND(mobile_yoy_pp, 1)        AS change_pp
FROM v_enriched
WHERE mobile_yoy_pp < 0
ORDER BY mobile_yoy_pp ASC;


-- name: q07_gdp_per_capita_growth
-- GDP per capita (current USD), annual growth and rank of each year's growth
WITH pc AS (
    SELECT
        year,
        gdp_per_capita_usd,
        gdp_per_capita_usd / LAG(gdp_per_capita_usd) OVER (ORDER BY year) - 1 AS pc_yoy
    FROM v_enriched
)
SELECT
    year,
    ROUND(gdp_per_capita_usd, 0)                       AS gdp_per_capita_usd,
    ROUND(pc_yoy * 100, 1)                             AS growth_pct,
    RANK() OVER (ORDER BY pc_yoy DESC)                 AS growth_rank,
    CASE WHEN pc_yoy < 0 THEN 'decline' ELSE 'growth' END AS direction
FROM pc
WHERE pc_yoy IS NOT NULL
ORDER BY year;


-- name: q08_correlations
-- Pearson correlation computed with plain SQL aggregates
WITH g AS (
    SELECT
        year,
        internet_users_per_100,
        mobile_subs_per_100,
        gdp_per_capita_usd,
        internet_yoy_pp,
        gdp_per_capita_usd / LAG(gdp_per_capita_usd) OVER (ORDER BY year) - 1 AS pc_yoy
    FROM v_enriched
),
pairs AS (
    SELECT 'Internet per 100 vs GDP per capita (levels)' AS label,
           internet_users_per_100 AS x, gdp_per_capita_usd AS y FROM g
    UNION ALL
    SELECT 'Mobile per 100 vs GDP per capita (levels)',
           mobile_subs_per_100, gdp_per_capita_usd FROM g
    UNION ALL
    SELECT 'Internet yearly gain (pp) vs GDP per capita growth (changes)',
           internet_yoy_pp, pc_yoy FROM g
    WHERE internet_yoy_pp IS NOT NULL AND pc_yoy IS NOT NULL
),
s AS (
    SELECT label, COUNT(*) AS n, SUM(x) sx, SUM(y) sy, SUM(x*y) sxy, SUM(x*x) sxx, SUM(y*y) syy
    FROM pairs GROUP BY label
)
SELECT
    label,
    n,
    ROUND((n * sxy - sx * sy) / SQRT((n * sxx - sx * sx) * (n * syy - sy * sy)), 3) AS pearson_r
FROM s
ORDER BY label;


-- name: q09_moving_average_internet_gain
-- 3-year moving average smooths the volatile yearly gains
SELECT
    year,
    ROUND(internet_yoy_pp, 2) AS gain_pp,
    ROUND(AVG(internet_yoy_pp) OVER (ORDER BY year ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS gain_pp_3yr_avg
FROM v_enriched
WHERE internet_yoy_pp IS NOT NULL
ORDER BY year;


-- name: q10_electricity_vs_internet
-- JOIN with the electricity table (only 2017-2024 available)
SELECT
    e.year,
    e.electricity_access_pct,
    ROUND(v.internet_users_per_100, 1)                         AS internet_per_100,
    ROUND(v.gdp_per_capita_usd, 0)                             AS gdp_per_capita_usd,
    ROUND((100 - e.electricity_access_pct) / 100.0 * v.population / 1e6, 1) AS people_without_power_m
FROM electricity_access e
JOIN v_enriched v ON v.year = e.year
ORDER BY e.year;


-- name: q11_internet_to_mobile_ratio
-- Depth of connectivity: internet users per 100 relative to mobile subs per 100
-- (rough proxy: subscriptions count SIMs, not unique people)
SELECT
    year,
    ROUND(internet_users_per_100, 1)                        AS internet_per_100,
    ROUND(mobile_subs_per_100, 1)                           AS mobile_per_100,
    ROUND(internet_users_per_100 / mobile_subs_per_100, 2)  AS internet_to_mobile_ratio
FROM v_enriched
WHERE year IN (2005, 2010, 2015, 2020, 2024)
ORDER BY year;
