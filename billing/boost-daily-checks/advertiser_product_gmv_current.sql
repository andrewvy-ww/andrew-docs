-- GRAIN: proven-ad daily revenue partitioned by canonical purchased-brand owner.
-- Payment credentials do not establish ownership. Daily owner slots preserve
-- product-first / confirmed-DTC fallback; unresolved money remains explicit.
SELECT
  event_date,
  click_date,
  advertiser_account_id AS account_id,
  advertiser_organization_id AS organization_id,
  attributed_platform AS platform,
  attributed_ext_ad_id AS ext_ad_id,
  CASE
    WHEN retailer_key IN (
        SELECT retailer_key FROM `adservice.retailer`
        WHERE storefront_account_id IS NOT NULL
      )
      AND current_product_owner_account_id = advertiser_account_id
      THEN 'advertiser_d2c'
    WHEN current_product_owner_account_id = advertiser_account_id
      THEN 'advertiser_account'
    WHEN current_product_organization_id = advertiser_organization_id
      THEN 'advertiser_organization_sibling'
    WHEN current_product_organization_id IS NOT NULL
      AND advertiser_organization_id IS NOT NULL
      THEN 'cross_organization'
    ELSE 'unresolved_owner'
  END AS product_ownership,
  affiliate_network,
  retailer,
  retailer_key,
  commission_program_id,
  ext_product_id,
  retailer_product_id,
  current_product_owner_account_id,
  current_product_organization_id,
  MAX(product_name) AS product_name,
  SUM(quantity) AS quantity,
  SUM(sale_amount) AS sale_amount,
  SUM(clicks) AS clicks,
  SUM(add_to_cart_units) AS add_to_cart_units,
  SUM(add_to_cart_revenue) AS add_to_cart_revenue
FROM `boost_performance.boost_priced_by_day`
WHERE advertiser_account_id IS NOT NULL
  AND attributed_ext_ad_id IS NOT NULL
GROUP BY
  event_date,
  click_date,
  account_id,
  organization_id,
  platform,
  ext_ad_id,
  product_ownership,
  affiliate_network,
  retailer,
  retailer_key,
  commission_program_id,
  ext_product_id,
  retailer_product_id,
  current_product_owner_account_id,
  current_product_organization_id
