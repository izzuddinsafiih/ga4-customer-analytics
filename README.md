# E-commerce Customer Analytics — GA4 (BigQuery + Power BI)

Customer analytics on Google's public GA4 sample e-commerce dataset (Google Merchandise Store, Nov 2020 – Jan 2021): conversion funnel, weekly cohort retention, RFM customer segmentation and daily KPI monitoring with anomaly flags.

**Tools:** Google BigQuery (SQL), Power BI (DAX), GA4 event data

## Questions

1. Where do users drop out between viewing a product and purchasing? Does it differ by device?
2. How many new users come back in the weeks after their first visit?
3. Which customer segments drive revenue, and which are at risk of churning?
4. Which days had unusual conversion rates, and why?

## Data

- Source: `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
- Period: 2020-11-01 to 2021-01-31
- Grain: one row per event; users identified by `user_pseudo_id`
- Limitations: the data is obfuscated (some values are `<Other>` or NULL); "first seen" means first seen in this window, not the user's real first visit.

## Method

| File | What it does |
|---|---|
| `00_explore.sql` | Date range, event types, nested parameters, revenue check |
| `01_funnel.sql` | Ordered user funnel: view item → add to cart → checkout → purchase, by device |
| `02_cohort_retention.sql` | Weekly cohorts by first-seen week, retention by week number |
| `03_rfm_segmentation.sql` | Recency, frequency and monetary scores (1–5) and named segments |
| `04_daily_kpis.sql` | Daily users, sessions, purchases, revenue, conversion rate, ±2 SD anomaly flag |

## Key findings

<!-- Fill in from YOUR results only. Use real numbers from your queries. -->

1. Funnel: ___% of users who viewed an item purchased; the biggest drop was between ___ and ___.
2. Retention: week-1 retention averaged ___%; the ___ cohort retained best/worst.
3. Segments: ___ (segment) made up ___% of buyers but ___% of revenue.
4. Monitoring: ___ days were flagged; the largest spike was on ___ (possible cause: ___).

## Recommendations

<!-- 2–3 actions a product or marketing team could take, based on the findings. -->

## Dashboard

<!-- Add screenshots of each Power BI page here. -->

## Data glossary

| Metric | Definition |
|---|---|
| User | Distinct `user_pseudo_id` |
| Session | Distinct `user_pseudo_id` + `ga_session_id` |
| Conversion rate | Sessions with a purchase ÷ all sessions |
| Funnel step conversion | Users reaching a step ÷ users reaching the previous step (in order) |
| Cohort | Users grouped by the week (Monday start) they were first seen |
| Retention rate | Active users in week N ÷ cohort size |
| Recency | Days from last purchase to 2021-02-01 |
| Frequency | Number of purchase events |
| Monetary | Total purchase revenue (USD) |
