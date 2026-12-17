WITH current_source AS (
 SELECT TO_JSON_STRING(STRUCT(record_key, event_date, advertiser_account_id, advertiser_organization_id, partnership_creator_account_id, commission_program_id, sale_amount, billable_base_delta, commission_delta, ingest_date, snapshot_time)) k, COUNT(*) n
 FROM billing.boost_priced_deltas_snapshot
 WHERE ingest_date BETWEEN '2026-11-01' AND '2026-12-16' AND billing_status='billable' AND commission_rate_source='publisher_rev_share' GROUP BY 1
), filtered AS (
 SELECT TO_JSON_STRING(STRUCT(record_key, event_date, advertiser_account_id, advertiser_organization_id, partnership_creator_account_id, commission_program_id, sale_amount, billable_base_delta, commission_delta, ingest_date, snapshot_time)) k, COUNT(*) n
 FROM billing.boost_billing_deltas
 WHERE ingest_date BETWEEN '2026-11-01' AND '2026-12-16' AND billing_status='billable' AND commission_rate_source='publisher_rev_share' GROUP BY 1
)
SELECT SUM(a.n) snapshot_rows,SUM(b.n) billing_rows,COUNTIF(a.n IS DISTINCT FROM b.n) mismatches FROM current_source a FULL JOIN filtered b USING(k)
