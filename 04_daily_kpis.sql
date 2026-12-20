-- 04_daily_kpis.sql
-- Daily KPI table with a simple anomaly flag: the "monitor KPIs and flag variations" part of the role.
-- A session = user_pseudo_id + the ga_session_id event parameter.
-- Flag = the day's conversion rate is more than 2 standard deviations from its trailing 14-day mean.

WITH base AS (
  SELECT
    PARSE_DATE('%Y%m%d', event_date) AS event_day,
    user_pseudo_id,
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS ga_session_id,
    event_name,
    ecommerce.purchase_revenue_in_usd AS revenue_usd
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
),

daily AS (
  SELECT
    event_day,
    COUNT(DISTINCT user_pseudo_id)                                             AS users,
    COUNT(DISTINCT CONCAT(user_pseudo_id, CAST(ga_session_id AS STRING)))      AS sessions,
    COUNTIF(event_name = 'purchase')                                           AS purchases,
    ROUND(SUM(IF(event_name = 'purchase', revenue_usd, 0)), 2)                 AS revenue_usd,
    COUNT(DISTINCT IF(event_name = 'purchase',
          CONCAT(user_pseudo_id, CAST(ga_session_id AS STRING)), NULL))        AS converting_sessions
  FROM base
  GROUP BY event_day
),

with_rate AS (
  SELECT
    *,
    SAFE_DIVIDE(converting_sessions, sessions) AS conversion_rate
  FROM daily
),

with_baseline AS (
  SELECT
    *,
    AVG(conversion_rate)    OVER w AS cr_mean_14d,
    STDDEV(conversion_rate) OVER w AS cr_std_14d
  FROM with_rate
  WINDOW w AS (ORDER BY event_day ROWS BETWEEN 14 PRECEDING AND 1 PRECEDING)
)

SELECT
  *,
  CASE
    WHEN cr_std_14d IS NULL OR cr_std_14d = 0 THEN 'Not enough history'
    WHEN conversion_rate > cr_mean_14d + 2 * cr_std_14d THEN 'Unusually high'
    WHEN conversion_rate < cr_mean_14d - 2 * cr_std_14d THEN 'Unusually low'
    ELSE 'Normal'
  END AS conversion_flag
FROM with_baseline
ORDER BY event_day;
