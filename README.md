# 📶 Mozambique Digital Connectivity & Economy (2000–2024)

**An end-to-end data analysis project using SQL, Excel and public World Bank data.**

> **Question:** How fast did internet and mobile connectivity grow in Mozambique over 25 years, and how does that growth relate to the size and income of the economy?

**Tools:** SQL (SQLite) · Excel (formulas, charts, summary tables) · World Bank World Development Indicators
**Author:** Marc Gabriel Nizeyimana · [LinkedIn](https://www.linkedin.com/in/marcgabrielnizeyimana) · [GitHub](https://github.com/marcgabrielnizeyimana)

---

## 🔎 Key findings

| # | Finding | Evidence |
|---|---|---|
| 1 | **Internet use grew from almost zero to about 7.1 million people.** Internet users per 100 people rose from 0.11 (2000) to 20.5 (2024). | Internet users grew **12.1% a year** (2010–2024) vs GDP at 5.1%, population at 3.0% and GDP per capita at 2.0%. |
| 2 | **Adoption is speeding up.** The average yearly gain grew more than fivefold from the 2000s to the 2020s. | 0.29 → 0.98 → **1.61 percentage points per year** (2000–09, 2010–19, 2020–24). The biggest jumps were 2018 (+3.1) and 2022 (+2.6). |
| 3 | **Mobile subscriptions boomed, then fell sharply.** Subscriptions peaked at 75.8 per 100 in 2015 and dropped to 42.2 by 2017. | Falls of −20.9 pp (2016), −12.8 pp (2017) and −7.1 pp (2021). Subscriptions count SIM cards, not people, so this is probably a cleanup of inactive SIMs, but the data cannot confirm the cause. |
| 4 | **Connectivity became deeper, not only wider.** Internet users per 100 relative to mobile subscriptions per 100 went from 0.13 (2010) to **0.41** (2024). | Fewer SIMs per internet user over time. |
| 5 | **Income per person roughly doubled in nominal US$, with big shocks.** GDP per capita went from $327 (2000) to **$657** (2024). | 6 years of decline; the worst was **−27.7% in 2016** (from $697 in 2014 to $441 in 2016, a 37% fall). |
| 6 | **Connectivity and income move together over time, but not year by year.** | Correlation in levels: internet r = 0.46, mobile r = 0.72. Correlation of yearly changes: **r = 0.01**. Both series trend upward, so the level correlations should not be read as cause and effect. |
| 7 | **Electricity access improved, but population growth kept the number of people without power flat.** | Access rose from 24.3% to 36.9% (2017–2024), yet an estimated **21.3 million → 21.9 million** people still lack electricity. |
| 8 | **Data quality flag.** Internet values for 2013–2016 rise by exactly +0.5 points every year. | Suggests estimated or interpolated values, not independent yearly measurements (SQL query `q05`). |

---

## 📊 Charts

### Internet vs mobile
![Internet vs mobile](charts/01_internet_vs_mobile.png)

### Yearly internet gains
![Yearly internet gains](charts/03_internet_yearly_gain.png)

### GDP per capita
![GDP per capita](charts/02_gdp_per_capita.png)

### Internet use vs income
![Internet vs GDP per capita](charts/04_internet_vs_gdp_per_capita.png)

### Electricity access
![Electricity access](charts/05_electricity_access.png)

---

## 🗂️ Project structure

```
mozambique-digital-economy/
├── data/
│   ├── mozambique_indicators_2000_2024.csv   # internet, mobile, GDP, population
│   ├── electricity_access_2017_2024.csv      # electricity access (% of population)
│   └── mozambique.db                         # SQLite database (ready to query)
├── sql/
│   ├── 01_schema.sql                         # tables, constraints, enriched view
│   ├── 02_analysis.sql                       # 11 analysis queries
│   └── results/                              # CSV output of each query
├── excel/
│   └── mozambique_digital_economy.xlsx       # 6 sheets, 230 formulas, 6 charts
├── charts/                                   # PNG charts used in this README
└── README.md
```

---

## 🗄️ SQL: what the queries do

`sql/02_analysis.sql` contains 11 queries that answer specific business questions.

| Query | Business question | SQL techniques |
|---|---|---|
| `q01` | How did the country change between 2000 and 2024? | View, filtering, rounding, unit conversion |
| `q02` | What is the compound growth of each metric (2010–2024)? | `POWER`, self-join, `UNION ALL` |
| `q03` | Which years added the most internet users? | `RANK() OVER`, `LAG` (in the view) |
| `q04` | How do the three decades compare? | `CASE`, `GROUP BY`, `AVG` |
| `q05` | Are there suspicious repeated values? | Data-quality check with `LAG` differences |
| `q06` | When did mobile subscriptions fall? | Anomaly detection |
| `q07` | How volatile is GDP per capita? | CTE, `LAG`, `RANK`, `CASE` |
| `q08` | How strong are the relationships? | Pearson correlation built from `SUM` aggregates |
| `q09` | What is the smoothed trend? | Moving average with `ROWS BETWEEN` |
| `q10` | How does electricity relate to connectivity? | `JOIN` across two tables |
| `q11` | How deep is internet use relative to mobile? | Ratio metric |

**Example: correlation computed in plain SQL**

```sql
WITH s AS (
    SELECT COUNT(*) AS n, SUM(x) sx, SUM(y) sy, SUM(x*y) sxy, SUM(x*x) sxx, SUM(y*y) syy
    FROM (SELECT internet_users_per_100 AS x, gdp_per_capita_usd AS y FROM v_enriched)
)
SELECT ROUND((n*sxy - sx*sy) / SQRT((n*sxx - sx*sx) * (n*syy - sy*sy)), 3) AS pearson_r
FROM s;   -- 0.464
```

**Example: period comparison (`q04`)**

| Period | Avg internet gain (pp/yr) | Avg mobile per 100 | Avg GDP growth (US$) | Avg GDP per capita (US$) |
|---|---|---|---|---|
| 2000–2009 | 0.29 | 8.8 | 8.8% | 423 |
| 2010–2019 | 0.98 | 49.3 | 3.4% | 574 |
| 2020–2024 | 1.61 | 47.2 | 8.3% | 566 |

### Run it yourself

```bash
sqlite3 data/mozambique.db < sql/01_schema.sql
sqlite3 data/mozambique.db <<'EOF'
.mode csv
.import --skip 1 data/mozambique_indicators_2000_2024.csv mozambique_indicators
.import --skip 1 data/electricity_access_2017_2024.csv electricity_access
EOF
sqlite3 -header -column data/mozambique.db < sql/02_analysis.sql
```

(Requires SQLite 3.35 or newer for the math functions `POWER` and `SQRT`.)

---

## 📗 Excel workbook

`excel/mozambique_digital_economy.xlsx`

| Sheet | Content |
|---|---|
| **Overview** | Key results that update from live formulas |
| **Data** | Input data (blue) and derived columns (black): GDP per capita, estimated internet users, yearly changes, growth rates, period label |
| **Summary** | CAGR, correlations (`CORREL`), largest and smallest values (`MAX`, `MIN`, `INDEX/MATCH`), period comparison (`AVERAGEIFS`) |
| **Electricity** | Electricity table joined to the main data with `INDEX/MATCH` |
| **Charts** | 6 charts: lines, columns and scatter |
| **Notes & Sources** | Sources, units and limitations |

Every calculated cell is a formula (230 in total, zero errors), and the Excel results match the SQL results (for example CAGR 12.1% and correlation 0.464).

---

## 🧪 Method

1. **Collected** annual indicators from the World Bank (via FRED and TheGlobalEconomy.com) and stored them as CSV.
2. **Modeled** the data in SQLite with constraints (`CHECK`, primary keys) and a view with derived metrics.
3. **Analyzed** with 11 SQL queries: growth, rankings, period comparison, anomalies, correlations.
4. **Rebuilt** the analysis in Excel with formulas and charts, then **cross-checked** that both tools give the same numbers.
5. **Documented** limitations and data-quality issues.

---

## ⚠️ Limitations

- **GDP is in current US dollars**, so exchange-rate moves and inflation affect it. A weaker local currency can shrink the dollar figure even if the local economy grows. This study does not separate the two.
- **Mobile subscriptions are SIM cards**, not unique people.
- **Correlation is not causation.** Both internet use and GDP per capita trend upward over time.
- **Internet values for 2013–2016 look estimated** (constant +0.5 step).
- **Electricity data covers only 2017–2024** in this project, and the dip from 31.1% (2018) to 29.7% (2019) may reflect a revision of the underlying series.
- National averages hide differences between urban and rural areas and between provinces.

## 🚀 Next steps

- Add inflation and the exchange rate (MZN/USD) to separate real growth from currency effects.
- Add urban vs rural electricity and internet data, and provincial data from the national statistics institute (INE).
- Compare Mozambique with neighbouring countries (South Africa, Tanzania, Malawi, Zambia, Zimbabwe).
- Build an interactive dashboard from the same data.

---

## 📚 Sources

- World Bank, World Development Indicators, via FRED (Federal Reserve Bank of St. Louis):
  [Internet users](https://fred.stlouisfed.org/series/ITNETUSERP2MOZ) ·
  [Mobile subscriptions](https://fred.stlouisfed.org/series/ITCELSETSP2MOZ) ·
  [GDP](https://fred.stlouisfed.org/series/MKTGDPMZA646NWDB) ·
  [Population](https://fred.stlouisfed.org/series/POPTOTMZA647NWDB)
- World Bank, Access to electricity (% of population), indicator `EG.ELC.ACCS.ZS`, read from [TheGlobalEconomy.com](https://www.theglobaleconomy.com/Mozambique/Access_to_electricity/)

Data are public and cited as requested by the sources. GDP and population values are rounded to whole units; internet and mobile values to six decimals.

---

## 🤝 Contact

**Marc Gabriel Nizeyimana** · Aspiring Data Analyst · Maputo, Mozambique
📧 marcgabrielnizeyimana@gmail.com · 💼 [LinkedIn](https://www.linkedin.com/in/marcgabrielnizeyimana) · 🐙 [GitHub](https://github.com/marcgabrielnizeyimana)
