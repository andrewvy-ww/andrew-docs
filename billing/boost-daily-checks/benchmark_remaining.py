"""Measure the other five direct reporting reads against the early history."""
import sys,runpy,statistics,json
from pathlib import Path
root=Path(__file__).parent
sys.argv=['compare.py','--dry-run','--history','--ingest-until=2026-12-15','2026-12-14']
ctx=runpy.run_path(str(root/'compare.py'))
run,scoped,sql,old,target,bounds=(ctx[k] for k in ('run','scoped','sql','old','target','bounds'))
publishers,selection=run(f"""SELECT publisher_account_id
FROM {scoped(old)} WHERE {bounds} AND publisher_account_id=advertiser_account_id
AND attributed_ext_ad_id IS NOT NULL AND attributed_platform IS NOT NULL
GROUP BY 1 ORDER BY SUM(sale_amount) DESC,1 LIMIT 3""")
assert len(publishers)==3
views=['advertiser_ad_gmv_current','publisher_revenue_current','publisher_revenue_reversal_dated','publisher_ad_revenue_current','publisher_ad_revenue_reversal_dated']
results={'selection':selection}
for name in views:
    ids=ctx['cohort']['brand'] if name.startswith('advertiser') else [int(x[0]) for x in publishers]
    queries={}
    for side,src in [('old',old),('new',target)]:
        lens=sql(name).replace(target,scoped(src))
        queries[side]=f"""SELECT account_id,COUNT(*),BIT_XOR(FARM_FINGERPRINT(TO_JSON_STRING(t))) FROM ({lens}) t
        WHERE {bounds} AND account_id IN ({','.join(map(str,ids))}) GROUP BY 1 ORDER BY 1"""
    reference=None
    jobs={'old':[],'new':[]}
    for side in ['old','new','new','old','old','new']:
        rows,metrics=run(queries[side])
        assert len(rows)==3 and (reference is None or rows==reference),name
        reference=rows
        jobs[side].append(metrics)
    med={side:{k:statistics.median(j[k] for j in runs) for k in ('ms','billed','processed','slot_ms')} for side,runs in jobs.items()}
    results[name]={'jobs':jobs,'median':med}
    print(name,med,flush=True)
    (root/'other-2026-12-14-paired-before-2026-12-15.json').write_text(json.dumps(results,indent=2))
