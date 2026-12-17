-- Financial control from the creator partnership report at 63f3b3915.
-- Compare eligible frozen inputs to the filtered billing view. Group signed
-- earnings separately from affiliate commission and preserve missing rates.
WITH eligible AS (
  SELECT *, billing_status = 'billable' AND commission_rate_source != 'unresolved' AS priced
  FROM {source}
  WHERE {bounds} AND partnership_creator_account_id IN ({creators})
    AND billing_status IN ('billable','unpriced')
)
SELECT event_date, partnership_creator_account_id, advertiser_account_id,
       attributed_ext_ad_id, retailer_key, commission_program_id, affiliate_network,
       COUNT(*) AS observations, SUM(sale_amount) AS gmv, SUM(quantity) AS units,
       SUM(IF(priced, IF(commission_rate_source='publisher_rev_share',
          IFNULL(billable_base_delta,0)*7/100,
          IFNULL(commission_delta,0)+IFNULL(creator_base_delta,0)), NULL)) AS earned,
       SUM(IF(priced,0,IFNULL(sale_amount,0))) AS unpriced_gmv
FROM eligible
GROUP BY 1,2,3,4,5,6,7
