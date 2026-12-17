-- The inclusive publisher lens (publisher_revenue_current's rows and sums, organic
-- earnings included) with an Impact reversal counted on the day the fetch
-- observed it. The rule and its reasons are in
-- publisher_ad_revenue_reversal_dated.sql; a test keeps the two expressions equal.
-- Display only: nothing that bills or pays reads it.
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
  affiliate_network,
  retailer,
  retailer_key,
  commission_program_id,
  ext_product_id,
  MAX(product_name) AS product_name,
  SUM(quantity) AS quantity,
  SUM(sale_amount) AS sale_amount,
  SUM(commission) AS commission,
  SUM(add_to_cart_units) AS add_to_cart_units,
  SUM(estimated_commission) AS estimated_commission
FROM `boost_performance.boost_priced_by_day`
WHERE publisher_account_id IS NOT NULL
GROUP BY
  event_date,
  reversal_date,
  account_id,
  affiliate_network,
  retailer,
  retailer_key,
  commission_program_id,
  ext_product_id
