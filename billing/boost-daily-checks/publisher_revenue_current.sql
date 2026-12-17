-- Current affiliate earnings by publisher account. Advertiser evidence never
-- changes this account, so creator commission stays with the publisher relation.
SELECT
  event_date,
  click_date,
  publisher_account_id AS account_id,
  match_kind,
  utm_term,
  affiliate_network,
  retailer,
  retailer_key,
  commission_program_id,
  ext_product_id,
  MAX(product_name) AS product_name,
  SUM(quantity) AS quantity,
  SUM(sale_amount) AS sale_amount,
  SUM(commission) AS commission,
  SUM(clicks) AS clicks,
  SUM(add_to_cart_units) AS add_to_cart_units,
  SUM(estimated_quantity) AS estimated_quantity,
  SUM(estimated_sale_amount) AS estimated_sale_amount,
  SUM(estimated_commission) AS estimated_commission
FROM `boost_performance.boost_priced_by_day`
WHERE publisher_account_id IS NOT NULL
GROUP BY
  event_date,
  click_date,
  account_id,
  match_kind,
  utm_term,
  affiliate_network,
  retailer,
  retailer_key,
  commission_program_id,
  ext_product_id
