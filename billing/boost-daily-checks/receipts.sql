WITH roster AS (
 SELECT source_table FROM UNNEST(['impact_actions', 'awin_transactions', 'cj_commissions', 'rakuten_transactions', 'skimlinks_commissions', 'partnerize_conversions', 'nucleus_links_transactions', 'brand_cycle_conversions', 'amazon_attribution_products', 'amazon_attribution_performance_adgroup', 'amazon_associates_window', 'amazon_associates_creator_connections']) source_table
), landed AS (
 SELECT source_table,snapshot_time,row_count,materialized_at FROM boost_performance.revenue_snapshot_ledger WHERE DATE(snapshot_time)=@day
), priced AS (
 SELECT source_table,snapshot_time,row_count,observation_count,sale_amount,priced_at FROM billing.boost_priced_snapshot_ledger WHERE DATE(snapshot_time)=@day
), frozen AS (
 SELECT source_table,snapshot_time,COUNT(*) n,COUNTIF(is_reporting_only) reports,
 COUNTIF(is_reporting_only IS NULL OR ingest_date IS DISTINCT FROM @day) invalid,
 COUNTIF(is_reporting_only AND (commission_rate_source IS NOT NULL OR commission_delta IS NOT NULL OR usage_fee_delta IS NOT NULL OR usage_withheld_delta IS NOT NULL OR creator_base_delta IS NOT NULL OR billable_base_delta IS NOT NULL)) leaks
 FROM billing.boost_priced_deltas_snapshot WHERE DATE(snapshot_time)=@day GROUP BY 1,2
), eligible AS (
-- Legacy snapshots predate the flag. Held and zero-charge rows still belong to billing.
SELECT
  ingest_date,
  event_date,
  advertiser_account_id,
  advertiser_organization_id,
  partnership_creator_account_id,
  attributed_platform,
  attributed_ext_ad_id,
  affiliate_network,
  retailer,
  ext_product_id,
  retailer_product_id,
  product_name,
  product_ownership,
  quantity,
  sale_amount,
  commission_program_id,
  billing_status,
  billing_reason,
  billable_base_delta,
  commission_rate,
  commission_rate_source,
  usage_rate,
  usage_rate_source,
  commission_delta,
  usage_fee_delta,
  pricing_ruleset,
  retailer_key,
  network_commission,
  usage_withheld_delta,
  creator_base_delta,
  record_key,
  source_table,
  snapshot_time,
  integration_credential_id,
  credential_account_id
FROM `billing.boost_priced_deltas_snapshot`
WHERE is_reporting_only IS NOT TRUE AND DATE(snapshot_time)=@day
), billed AS (
 SELECT * FROM billing.boost_billing_deltas WHERE DATE(snapshot_time)=@day
), receipt_input AS (
 SELECT source_table,snapshot_time, COUNT(*) n, SUM(sale_amount) sales FROM billed GROUP BY 1,2
), expected AS (
 SELECT TO_JSON_STRING(t) val, COUNT(*) copies FROM eligible t GROUP BY 1
), actual AS (
 SELECT TO_JSON_STRING(t) val, COUNT(*) copies FROM billed t GROUP BY 1
), gaps AS (
 SELECT COUNT(*) n FROM expected FULL JOIN actual USING(val) WHERE expected.copies IS DISTINCT FROM actual.copies
), pulls AS (
 SELECT source_table,snapshot_time,l.row_count landed_count,p.observation_count, f.reports, b.n billing_rows,
   l.materialized_at IS NULL OR p.priced_at IS NULL OR p.priced_at < l.materialized_at
   OR p.observation_count IS DISTINCT FROM l.row_count
   OR p.observation_count IS DISTINCT FROM COALESCE(f.n,0)
   OR p.row_count IS DISTINCT FROM COALESCE(b.n,0)
   OR p.sale_amount IS DISTINCT FROM COALESCE(b.sales,0)
   OR COALESCE(f.n,0) != COALESCE(f.reports,0)+COALESCE(b.n,0)
   OR f.invalid>0 OR f.leaks>0 AS invalid
 FROM landed l FULL JOIN priced p USING(source_table,snapshot_time)
 FULL JOIN frozen f USING(source_table,snapshot_time)
 FULL JOIN receipt_input b USING(source_table,snapshot_time)
)
SELECT source_table, COUNT(snapshot_time) pulls,COUNT(DISTINCT snapshot_time) unique_pulls,
 SUM(landed_count) landed_rows, SUM(observation_count) full_rows, SUM(reports) reporting_only,SUM(billing_rows) eligible_rows,
 COUNTIF(invalid OR snapshot_time IS NULL) incomplete, (SELECT n FROM gaps) total_billing_differences
FROM roster FULL JOIN pulls USING(source_table) GROUP BY 1 ORDER BY 1
