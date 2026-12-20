-- 03_rfm_segmentation.sql
-- RFM customer segmentation for users who purchased at least once.
--   Recency   = days from the user's last purchase to the analysis date (day after the data ends)
--   Frequency = number of purchase events
--   Monetary  = total purchase revenue in USD
-- R and M are scored 1-5 with NTILE (5 = best). F is scored with fixed rules, because most
-- users buy once and NTILE would split identical values into different scores at random.
-- Check first: if many purchases have NULL revenue in this obfuscated data, note it in the README.

WITH params AS (
  SELECT DATE '2021-02-01' AS analysis_date   -- day after the data ends
),

purchases AS (
  SELECT
    user_pseudo_id,
    PARSE_DATE('%Y%m%d', event_date)            AS purchase_date,
    IFNULL(ecommerce.purchase_revenue_in_usd, 0) AS revenue_usd
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
    AND event_name = 'purchase'
),

rfm AS (
  SELECT
    user_pseudo_id,
    DATE_DIFF((SELECT analysis_date FROM params), MAX(purchase_date), DAY) AS recency_days,
    COUNT(*)                                          AS frequency,
    ROUND(SUM(revenue_usd), 2)                        AS monetary_usd
  FROM purchases
  GROUP BY user_pseudo_id
),

scored AS (
  SELECT
    *,
    NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,  -- most recent buyers get 5
    CASE
      WHEN frequency >= 4 THEN 5
      WHEN frequency = 3  THEN 4
      WHEN frequency = 2  THEN 3
      ELSE 1
    END                                        AS f_score,
    NTILE(5) OVER (ORDER BY monetary_usd ASC)  AS m_score   -- biggest spenders get 5
  FROM rfm
)

SELECT
  *,
  CONCAT(CAST(r_score AS STRING), CAST(f_score AS STRING), CAST(m_score AS STRING)) AS rfm_code,
  CASE
    WHEN r_score >= 4 AND f_score >= 3 AND m_score >= 4 THEN 'Champions'
    WHEN f_score >= 3 AND r_score >= 3                  THEN 'Loyal customers'
    WHEN r_score >= 4 AND f_score = 1                   THEN 'New customers'
    WHEN r_score <= 2 AND (f_score >= 3 OR m_score >= 4) THEN 'At risk'
    WHEN r_score <= 2                                   THEN 'Hibernating'
    ELSE 'Needs attention'
  END AS segment
FROM scored
ORDER BY monetary_usd DESC;
