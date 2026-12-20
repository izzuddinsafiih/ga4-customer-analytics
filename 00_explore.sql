-- 00_explore.sql
-- Day 1: get to know the GA4 sample e-commerce dataset (Google Merchandise Store, obfuscated).
-- Run each query separately in the BigQuery console. Check "bytes processed" before running.

-- 1. Date range and size
SELECT
  MIN(PARSE_DATE('%Y%m%d', event_date)) AS first_date,
  MAX(PARSE_DATE('%Y%m%d', event_date)) AS last_date,
  COUNT(*)                              AS events,
  COUNT(DISTINCT user_pseudo_id)        AS users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`;

-- 2. Which events exist, and how often
SELECT
  event_name,
  COUNT(*)                       AS events,
  COUNT(DISTINCT user_pseudo_id) AS users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY event_name
ORDER BY events DESC;

-- 3. What keys sit inside event_params (nested data: you need UNNEST)
SELECT
  ep.key,
  COUNT(*) AS occurrences
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`,
  UNNEST(event_params) AS ep
WHERE _TABLE_SUFFIX = '20201201'          -- one day only, to keep it cheap
GROUP BY ep.key
ORDER BY occurrences DESC;

-- 4. Purchases and revenue sanity check
SELECT
  COUNT(*)                                   AS purchase_events,
  COUNT(DISTINCT ecommerce.transaction_id)   AS distinct_transactions,
  ROUND(SUM(ecommerce.purchase_revenue_in_usd), 2) AS revenue_usd
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE event_name = 'purchase';
