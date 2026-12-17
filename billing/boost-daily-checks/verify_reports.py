"""Compare every group in all seven reporting views for a closed ingest window."""
import sys
from pathlib import Path
import runpy
dry='--dry-run' in sys.argv
sys.argv=['compare.py','--dry-run','--history','--ingest-until=2026-12-15','2026-12-14']
ctx=runpy.run_path(str(Path(__file__).with_name('compare.py')))
run,scoped,sql,old,target,bounds=(ctx[k] for k in ('run','scoped','sql','old','target','bounds'))
views=['advertiser_ad_gmv_current','advertiser_product_gmv_current','creator_partnership_current','publisher_revenue_current','publisher_revenue_reversal_dated','publisher_ad_revenue_current','publisher_ad_revenue_reversal_dated']
for view in views:
    template=sql(view)
    if template.count(target)!=1:raise ValueError(view)
    def bag(src):
        query=template.replace(target,scoped(src))
        return f'SELECT TO_JSON_STRING(t) AS detail,COUNT(*) copies FROM ({query}) t WHERE {bounds} GROUP BY 1'
    check=f'''WITH a AS ({bag(old)}), b AS ({bag(target)})
    SELECT SUM(a.copies),SUM(b.copies),COUNTIF(a.copies IS DISTINCT FROM b.copies)
    FROM a FULL JOIN b USING(detail)'''
    if dry: print(view,run(check,dry=True),flush=True);continue
    result,stats=run(check)
    print(view,result,stats,flush=True)
    before,after,diffs=result[0]
    if before!=after or not before or int(before)<1 or int(diffs): raise SystemExit('Check '+view)
