-- 02_cohort_retention.sql
-- Weekly cohort retention.
-- Cohort = the week (Monday start) of a user's first event in the dataset.
-- week_number 0 = the first week; retention_rate = active users that week / cohort size.
-- Note: the dataset starts on 2020-11-01, so "first event" means first seen in this window,
-- not necessarily the user's real first visit. Say so in your README.

WITH activity AS (
  SELECT DISTINCT
    user_pseudo_id,
    DATE_TRUNC(PARSE_DATE('%Y%m%d', event_date), WEEK(MONDAY)) AS activity_week
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
),

cohorts AS (
  SELECT
    user_pseudo_id,
    MIN(activity_week) AS cohort_week
  FROM activity
  GROUP BY user_pseudo_id
),

cohort_sizes AS (
  SELECT cohort_week, COUNT(*) AS cohort_users
  FROM cohorts
  GROUP BY cohort_week
)

SELECT
  c.cohort_week,
  DATE_DIFF(a.activity_week, c.cohort_week, WEEK(MONDAY)) AS week_number,
  s.cohort_users,
  COUNT(DISTINCT a.user_pseudo_id)                          AS active_users,
  SAFE_DIVIDE(COUNT(DISTINCT a.user_pseudo_id), s.cohort_users) AS retention_rate
FROM cohorts AS c
JOIN activity AS a     USING (user_pseudo_id)
JOIN cohort_sizes AS s USING (cohort_week)
GROUP BY c.cohort_week, week_number, s.cohort_users
ORDER BY c.cohort_week, week_number;
