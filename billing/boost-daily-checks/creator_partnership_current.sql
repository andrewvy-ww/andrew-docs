-- The partnership-creator lens: what a creator's partnership creative produced,
-- and for which sponsoring brand.
--
-- Reads the creator revenue_attributed already derived. No ad/creative join
-- here: repeating it is how a sale gets cloned, and doing it once is the whole
-- point of deriving it upstream.
--
-- All attributed products, with no product-owner filter. That is the existing
-- Creator Partnership contract: a partnership ad's full attributed sales count,
-- including products the sponsoring brand does not own.
--
-- `affiliate_commission` is what the network recorded, nothing more. The creator
-- display earning is NOT calculated here: it is a pricing policy over these
-- facts, the rate that policy should use is an open commercial decision, and a
-- rate stamped into attributed revenue cannot be re-priced or reconciled later.
-- Callers apply the rate; this view supplies the base and the identities.
SELECT
  event_date,
  click_date,
  partnership_creator_account_id,
  advertiser_account_id,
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
  SUM(commission) AS affiliate_commission,
  SUM(clicks) AS clicks,
  SUM(add_to_cart_units) AS add_to_cart_units
FROM `boost_performance.boost_priced_by_day`
WHERE partnership_creator_account_id IS NOT NULL
GROUP BY
  event_date,
  click_date,
  partnership_creator_account_id,
  advertiser_account_id,
  platform,
  ext_ad_id,
  affiliate_network,
  retailer,
  retailer_key,
  commission_program_id,
  ext_product_id
