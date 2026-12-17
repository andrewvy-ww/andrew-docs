WITH
  snapshots AS (
    SELECT 'impact_actions' AS source_table, to_ingest_time AS snapshot_time,
      MAX(diff_time) AS last_diff_time
    FROM `hyphensocial.fetchers_event_log.impact_actions`
    WHERE diff_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 35 DAY)
    GROUP BY to_ingest_time
    UNION ALL
    SELECT 'awin_transactions' AS source_table, to_ingest_time AS snapshot_time,
      MAX(diff_time) AS last_diff_time
    FROM `hyphensocial.fetchers_event_log.awin_transactions`
    WHERE diff_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 35 DAY)
    GROUP BY to_ingest_time
    UNION ALL
    SELECT 'cj_commissions' AS source_table, to_ingest_time AS snapshot_time,
      MAX(diff_time) AS last_diff_time
    FROM `hyphensocial.fetchers_event_log.cj_commissions`
    WHERE diff_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 35 DAY)
    GROUP BY to_ingest_time
    UNION ALL
    SELECT 'rakuten_transactions' AS source_table, to_ingest_time AS snapshot_time,
      MAX(diff_time) AS last_diff_time
    FROM `hyphensocial.fetchers_event_log.rakuten_transactions`
    WHERE diff_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 35 DAY)
    GROUP BY to_ingest_time
    UNION ALL
    SELECT 'skimlinks_commissions' AS source_table, to_ingest_time AS snapshot_time,
      MAX(diff_time) AS last_diff_time
    FROM `hyphensocial.fetchers_event_log.skimlinks_commissions`
    WHERE diff_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 35 DAY)
    GROUP BY to_ingest_time
    UNION ALL
    SELECT 'partnerize_conversions' AS source_table, to_ingest_time AS snapshot_time,
      MAX(diff_time) AS last_diff_time
    FROM `hyphensocial.fetchers_event_log.partnerize_conversions`
    WHERE diff_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 35 DAY)
    GROUP BY to_ingest_time
    UNION ALL
    SELECT 'nucleus_links_transactions' AS source_table, to_ingest_time AS snapshot_time,
      MAX(diff_time) AS last_diff_time
    FROM `hyphensocial.fetchers_event_log.nucleus_links_transactions`
    WHERE diff_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 35 DAY)
    GROUP BY to_ingest_time
    UNION ALL
    SELECT 'brand_cycle_conversions' AS source_table, to_ingest_time AS snapshot_time,
      MAX(diff_time) AS last_diff_time
    FROM `hyphensocial.fetchers_event_log.brand_cycle_conversions`
    WHERE diff_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 35 DAY)
    GROUP BY to_ingest_time
    UNION ALL
    SELECT 'amazon_attribution_products' AS source_table, to_ingest_time AS snapshot_time,
      MAX(diff_time) AS last_diff_time
    FROM `hyphensocial.fetchers_event_log.amazon_attribution_products`
    WHERE diff_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 35 DAY)
    GROUP BY to_ingest_time
    UNION ALL
    SELECT 'amazon_attribution_performance_adgroup' AS source_table, to_ingest_time AS snapshot_time,
      MAX(diff_time) AS last_diff_time
    FROM `hyphensocial.fetchers_event_log.amazon_attribution_performance_adgroup`
    WHERE diff_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 35 DAY)
    GROUP BY to_ingest_time
    UNION ALL
    SELECT 'amazon_associates_window' AS source_table, to_ingest_time AS snapshot_time,
      MAX(diff_time) AS last_diff_time
    FROM `hyphensocial.fetchers_event_log.amazon_associates_window`
    WHERE diff_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 35 DAY)
    GROUP BY to_ingest_time
    UNION ALL
    SELECT 'amazon_associates_creator_connections' AS source_table, to_ingest_time AS snapshot_time,
      MAX(diff_time) AS last_diff_time
    FROM `hyphensocial.fetchers_event_log.amazon_associates_creator_connections`
    WHERE diff_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 35 DAY)
    GROUP BY to_ingest_time
  ),
  receipted AS (
    SELECT CONCAT(source, '_', report) AS source_table,
      MAX(snapshot_time) AS latest
    FROM `hyphensocial.fetchers_control.report_run`
    WHERE scope = 'scheduled' AND snapshot_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 35 DAY)
    GROUP BY source_table
  )
, missing AS (SELECT source_table, MIN(snapshot_time) oldest, COUNT(*) n     FROM snapshots
    LEFT JOIN `hyphensocial.boost_performance.revenue_snapshot_ledger` AS ledger
      USING (source_table, snapshot_time)
    WHERE ledger.materialized_at IS NULL
      OR ledger.materialized_at < snapshots.last_diff_time GROUP BY 1)
SELECT source_table, latest, oldest, n     FROM UNNEST(['impact_actions', 'awin_transactions', 'cj_commissions', 'rakuten_transactions', 'skimlinks_commissions', 'partnerize_conversions', 'nucleus_links_transactions', 'brand_cycle_conversions', 'amazon_attribution_products', 'amazon_attribution_performance_adgroup', 'amazon_associates_window', 'amazon_associates_creator_connections']) AS source_table
     LEFT JOIN receipted USING(source_table) LEFT JOIN missing USING(source_table) ORDER BY latest