-- The self-funded publisher lens (publisher_ad_revenue_current's rows and sums)
-- with an Impact reversal counted on the day the fetch observed it instead of
-- back-dated to the sale. Display only: nothing that bills or pays reads it.
--
-- Impact reverses a sale by zeroing its row in place, so the fact holds a
-- negative delta on the sale's event_date with the observation in ingest_date.
-- The fact keeps no change_type, so the sign is the evidence, and only for
-- Impact: other networks post a return as its own dated row, and a history
-- import carries natively negative days (Amazon Associates, 2026-09-10: -$8.0M
-- of sales at lags up to 1,437 days) that must stay on their event_date.
--
-- A fact row moves whole, so every measure still sums once. Measured
-- 2026-11-22: 178 of 5,481,106 Impact rows mix signs across sales and commission.
-- A reversal is dated no earlier than its sale and no later than 120 days after
-- it, so a reader may bound event_date by its reversal_date window, less 120
-- days. Impact is re-pulled for 90 days, the latest reversal seen is day 92
-- (2026-11-22), and a later one would stay on its sale date.
SELECT
  event_date,
  IF(
    affiliate_network = 'impact'
      AND (quantity < 0 OR sale_amount < 0 OR commission < 0)
      AND ingest_date > event_date
      AND ingest_date <= DATE_ADD(event_date, INTERVAL 120 DAY),
    ingest_date,
    event_date
  ) AS reversal_date,
  publisher_account_id AS account_id,
  attributed_platform AS platform,
  attributed_ext_ad_id AS ext_ad_id,
  affiliate_network,
  retailer,
  retailer_key,
  commission_program_id,
  ext_product_id,
  MAX(product_name) AS product_name,
  SUM(quantity) AS quantity,
  SUM(sale_amount) AS sale_amount,
  SUM(commission) AS publisher_commission,
  SUM(add_to_cart_units) AS add_to_cart_units,
  SUM(estimated_commission) AS estimated_commission
FROM `boost_performance.boost_priced_by_day`
WHERE publisher_account_id = advertiser_account_id
  AND attributed_ext_ad_id IS NOT NULL
GROUP BY
  event_date,
  reversal_date,
  account_id,
  platform,
  ext_ad_id,
  affiliate_network,
  retailer,
  retailer_key,
  commission_program_id,
  ext_product_id
