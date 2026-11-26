-- =====================================================================
-- Mozambique Digital Connectivity & Economy (2000-2024)
-- 01_schema.sql : tables + an enriched view (SQLite dialect)
-- Load the CSVs from /data (see README) before running 02_analysis.sql
-- =====================================================================

DROP VIEW  IF EXISTS v_enriched;
DROP TABLE IF EXISTS electricity_access;
DROP TABLE IF EXISTS mozambique_indicators;

CREATE TABLE mozambique_indicators (
    year                  INTEGER PRIMARY KEY,
    internet_users_per_100 REAL    NOT NULL CHECK (internet_users_per_100 >= 0),
    mobile_subs_per_100    REAL    NOT NULL CHECK (mobile_subs_per_100 >= 0),
    gdp_current_usd        REAL    NOT NULL CHECK (gdp_current_usd > 0),
    population             INTEGER NOT NULL CHECK (population > 0)
);

CREATE TABLE electricity_access (
    year                 INTEGER PRIMARY KEY,
    electricity_access_pct REAL NOT NULL CHECK (electricity_access_pct BETWEEN 0 AND 100)
);

-- Enriched view: derived metrics reused by every analysis query
CREATE VIEW v_enriched AS
SELECT
    year,
    internet_users_per_100,
    mobile_subs_per_100,
    gdp_current_usd,
    population,
    gdp_current_usd * 1.0 / population                        AS gdp_per_capita_usd,
    internet_users_per_100 / 100.0 * population               AS internet_users_est,
    internet_users_per_100 - LAG(internet_users_per_100) OVER (ORDER BY year) AS internet_yoy_pp,
    mobile_subs_per_100    - LAG(mobile_subs_per_100)    OVER (ORDER BY year) AS mobile_yoy_pp,
    gdp_current_usd * 1.0 / LAG(gdp_current_usd) OVER (ORDER BY year) - 1      AS gdp_yoy_pct
FROM mozambique_indicators;
