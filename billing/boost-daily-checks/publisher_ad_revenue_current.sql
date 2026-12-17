-- The self-funded publisher lens: GMV and affiliate commission for one account
-- that both published the conversion and owns the ad that drove it.
--
-- Both conditions are required. Publisher evidence alone proves what an account
-- earned, but not that one paid ad earned it, so publisher_revenue_current is
-- where an organic sale belongs. This view exists so a self-funded publisher can
-- keep commission-over-spend ROI and commission-minus-spend profit without
-- restoring commission to every advertiser row, which would put a partnership
-- creator's earnings on the funding brand's dashboard.
--
-- `publisher_commission`, not `revenue`: the same physical column may not mean
-- affiliate commission for one account type and GMV for another.
SELECT
  event_date,
  click_date,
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
  SUM(clicks) AS clicks,
  SUM(add_to_cart_units) AS add_to_cart_units,
  SUM(estimated_quantity) AS estimated_quantity,
  SUM(estimated_sale_amount) AS estimated_sale_amount,
  SUM(estimated_commission) AS estimated_commission
FROM `boost_performance.boost_priced_by_day`
WHERE publisher_account_id = advertiser_account_id
  AND attributed_ext_ad_id IS NOT NULL
GROUP BY
  event_date,
  click_date,
  account_id,
  platform,
  ext_ad_id,
  affiliate_network,
  retailer,
  retailer_key,
  commission_program_id,
  ext_product_id
