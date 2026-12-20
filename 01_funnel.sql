-- 01_funnel.sql
-- Conversion funnel: view_item -> add_to_cart -> begin_checkout -> purchase
-- User-level, ordered ("closed") funnel: a user counts at a step only if they also
-- reached every earlier step, and reached this step at or after the previous one.
-- Output is in long format (one row per device x step) so Power BI's Funnel visual can use it directly.

WITH events AS (
  SELECT
    user_pseudo_id,
    device.category AS device_category,
    event_name,
    event_timestamp
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
    AND event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

-- First time each user hit each step
user_steps AS (
  SELECT
    user_pseudo_id,
    ANY_VALUE(device_category) AS device_category,
    MIN(IF(event_name = 'view_item',      event_timestamp, NULL)) AS t_view,
    MIN(IF(event_name = 'add_to_cart',    event_timestamp, NULL)) AS t_cart,
    MIN(IF(event_name = 'begin_checkout', event_timestamp, NULL)) AS t_checkout,
    MIN(IF(event_name = 'purchase',       event_timestamp, NULL)) AS t_purchase
  FROM events
  GROUP BY user_pseudo_id
),

-- Flag how far each user got, in order
user_flags AS (
  SELECT
    user_pseudo_id,
    device_category,
    t_view IS NOT NULL                                   AS s1,
    t_view IS NOT NULL AND t_cart >= t_view              AS s2,
    t_view IS NOT NULL AND t_cart >= t_view
      AND t_checkout >= t_cart                           AS s3,
    t_view IS NOT NULL AND t_cart >= t_view
      AND t_checkout >= t_cart AND t_purchase >= t_checkout AS s4
  FROM user_steps
),

by_device AS (
  SELECT
    device_category,
    COUNTIF(s1) AS view_item,
    COUNTIF(s2) AS add_to_cart,
    COUNTIF(s3) AS begin_checkout,
    COUNTIF(s4) AS purchase
  FROM user_flags
  GROUP BY device_category
)

SELECT
  device_category,
  step.step_order,
  step.step_name,
  step.users,
  -- conversion from the first step, and from the previous step
  SAFE_DIVIDE(step.users, view_item) AS pct_of_first_step,
  SAFE_DIVIDE(step.users, step.prev_users) AS pct_of_previous_step
FROM by_device,
  UNNEST([
    STRUCT(1 AS step_order, 'View item'      AS step_name, view_item      AS users, view_item      AS prev_users),
    STRUCT(2,               'Add to cart',                 add_to_cart,             view_item),
    STRUCT(3,               'Begin checkout',              begin_checkout,          add_to_cart),
    STRUCT(4,               'Purchase',                    purchase,                begin_checkout)
  ]) AS step
ORDER BY device_category, step.step_order;
