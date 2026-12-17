-- Full GMV attributed to an advertiser's proven ad, keyed to that ad.
--
-- Named for what it measures, not for who reads it. This is EVERY product sold
-- through the ad, whoever owns the product. It is NOT, by itself, the brand's
-- Campaign Manager contract: that measure is account-owned product GMV, which
-- advertiser_product_gmv_current supplies.
--
-- It survives as a SECOND, INDEPENDENT definition of the total that
-- advertiser_product_gmv_current partitions. check:boost-ownership-partition
-- compares the four classes against this view, and a partition compared with
-- its own unfiltered self would prove nothing. That is the role: the control.
--
-- Affiliate commission is deliberately absent. The network pays that money to
-- the publisher, who on a partnership ad is not the advertiser; showing it as
-- the brand's revenue or profit would give it the wrong economic meaning.
-- Self-funded publishers get their commission from publisher_ad_revenue_current
-- instead, where the same account is proven to be both.
SELECT
  event_date,
  click_date,
  advertiser_account_id AS account_id,
  attributed_platform AS platform,
  attributed_ext_ad_id AS ext_ad_id,
  affiliate_network,
  retailer,
  ext_product_id,
  MAX(product_name) AS product_name,
  SUM(quantity) AS quantity,
  SUM(sale_amount) AS sale_amount,
  CAST(NULL AS NUMERIC) AS commission,
  SUM(clicks) AS clicks,
  SUM(add_to_cart_units) AS add_to_cart_units,
  SUM(add_to_cart_revenue) AS add_to_cart_revenue
FROM `boost_performance.boost_priced_by_day`
WHERE advertiser_account_id IS NOT NULL AND attributed_ext_ad_id IS NOT NULL
GROUP BY
  event_date,
  click_date,
  account_id,
  platform,
  ext_ad_id,
  affiliate_network,
  retailer,
  ext_product_id
