"""Read-only Boost checks. Run from this directory with Python 3 and gcloud."""
import datetime as dt, json, pathlib, statistics, subprocess, sys, urllib.request, urllib.error, uuid
ROOT = pathlib.Path(__file__).parent
API = 'https://bigquery.googleapis.com/bigquery/v2/projects/hyphensocial'
TOKEN = subprocess.check_output(['gcloud','auth','print-access-token'],text=True).strip()
def api(path, body=None):
    req = urllib.request.Request(API+path, json.dumps(body).encode() if body else None,
        headers={'Authorization':'Bearer '+TOKEN,'Content-Type':'application/json'})
    try:
        with urllib.request.urlopen(req,timeout=120) as resp: return json.load(resp)
    except urllib.error.HTTPError as err:
        raise RuntimeError(json.load(err)['error']['message']) from None

def run(sql, dry=False):
    options = dict(query=sql,location='US',useLegacySql=False,useQueryCache=False,
                   maximumBytesBilled=str(5*1024**3),timeoutMs=90000)
    plan=api('/queries',dict(options,dryRun=True))
    if dry: return int(plan.get('totalBytesProcessed',0))
    data=api('/queries',dict(options,requestId=str(uuid.uuid4())))
    job=data['jobReference']['jobId']
    while not data['jobComplete']: data=api('/queries/'+job+'?location=US&timeoutMs=60000')
    stat=api('/jobs/'+job+'?location=US')['statistics']
    info=stat['query']
    if info.get('cacheHit'): raise RuntimeError('unexpected cache hit')
    rows=[[f['v'] for f in row['f']] for row in data.get('rows',[])]
    if len(rows)!=int(data.get('totalRows',0)): raise RuntimeError('incomplete page')
    return rows,dict(ms=int(stat['endTime'])-int(stat['startTime']),billed=int(info['totalBytesBilled']),
                     processed=int(info['totalBytesProcessed']),slot_ms=int(info['totalSlotMs']),job=job)

def sql(name): return (ROOT/(name+'.sql')).read_text().strip().rstrip(';')
old=' `boost_performance.revenue_attributed_by_day`'
target='`boost_performance.boost_priced_by_day`'
sample=ROOT/'sample.json'
if not sample.exists():
    rows,job=run(f"""WITH d AS (SELECT * FROM {old} WHERE event_date BETWEEN '2026-11-16' AND '2026-12-15'),
    g AS (SELECT 'brand' category, advertiser_account_id id, SUM(sale_amount) gmv FROM d
    WHERE advertiser_account_id=current_product_owner_account_id AND attributed_ext_ad_id IS NOT NULL GROUP BY 2
    UNION ALL SELECT 'creator',partnership_creator_account_id,SUM(sale_amount) FROM d
    WHERE partnership_creator_account_id IS NOT NULL GROUP BY 2)
    SELECT category,id FROM g WHERE gmv>0 QUALIFY ROW_NUMBER() OVER (PARTITION BY category ORDER BY gmv DESC,id)<=3 ORDER BY 1,2""")
    cohort={k:[int(i) for t,i in rows if t==k] for k in ('brand','creator')}
    if any(len(v)!=3 for v in cohort.values()): raise RuntimeError('missing cohort')
    sample.write_text(json.dumps(dict(cohort=cohort,selection=job),indent=2))
print('Cohort selected',flush=True)
cohort=json.loads(sample.read_text())['cohort']
compare='--compare' in sys.argv
cutoff=next((dt.date.fromisoformat(x.split('=',1)[1]) for x in sys.argv if x.startswith('--ingest-until=')),None)
if cutoff and '--history' not in sys.argv: raise SystemExit('Use --history with an ingest cutoff')
def scoped(source):
    if not cutoff: return source
    return f"(SELECT * FROM {source} WHERE ingest_date IS NULL OR ingest_date < DATE '{cutoff}')"

until=dt.date.fromisoformat(sys.argv[-1]) if len(sys.argv)>1 and not sys.argv[-1].startswith('--') else dt.date(2026,12,15)
since=until-dt.timedelta(days=29)
bounds=f"event_date BETWEEN '{since}' AND '{until}'"
if compare:
    rows,_=run(r"""SELECT REGEXP_EXTRACT(routine_definition,
        r"DATE\(v_snapshot_time\) >= DATE '(\d{4}-\d{2}-\d{2})'")
        FROM billing.INFORMATION_SCHEMA.ROUTINES
        WHERE routine_name='materialize_boost_priced_snapshot'""")
    if len(rows)!=1 or not rows[0][0]:
        raise SystemExit('Daily writer has no configured live boundary. Do not benchmark incomplete data.')
    live=dt.date.fromisoformat(rows[0][0])
    def coverage(condition):
        return f"""SELECT COUNTIF(ingest_date IS NULL OR ingest_date < DATE '{live}'),
               COUNTIF(ingest_date >= DATE '{live}')
            FROM {scoped(target)} WHERE {bounds} AND {condition}"""
    for kind,field in [('brand','advertiser_account_id'),('creator','partnership_creator_account_id')]:
        ids=','.join(str(int(i)) for i in cohort[kind])
        condition=f'{field} IN ({ids})'
        if kind=='brand':condition+=' AND attributed_ext_ad_id IS NOT NULL'
        status,_=run(coverage(condition))
        history_count,live_count=map(int,status[0])
        if not history_count or ('--history' not in sys.argv and not live_count):
            raise SystemExit(f'{kind} sample lacks required history or live rows.')
def check_earnings():
    sources=['(SELECT * FROM `billing.boost_priced_deltas_snapshot` WHERE is_reporting_only IS NOT TRUE)',
             '`billing.boost_billing_deltas`']
    parts=[sql('creator_earnings').format(source=scoped(source),bounds=bounds,creators=','.join(map(str,cohort['creator']))) for source in sources]
    result,stats=run(f'''WITH a AS ({parts[0]}), b AS ({parts[1]})
    SELECT (SELECT COUNT(DISTINCT partnership_creator_account_id) FROM a),
      (SELECT COUNT(*) FROM (SELECT * FROM a EXCEPT DISTINCT SELECT * FROM b)),
      (SELECT COUNT(*) FROM (SELECT * FROM b EXCEPT DISTINCT SELECT * FROM a))''')
    print('Earnings control: creators, old only, new only',result,stats,flush=True)
    if result!=[['3','0','0']]:raise SystemExit('Missing earnings control or mismatch')
if "--dry-run" not in sys.argv: check_earnings()
if '--earnings-only' in sys.argv: sys.exit(0)
regressions=[]
for kind,view,key in [('brand','advertiser_product_gmv_current','account_id'),('creator','creator_partnership_current','partnership_creator_account_id')]:
    ids=','.join(str(int(i)) for i in cohort[kind])
    reports={}
    for mode,source in [('old',old),('new',target)]:
        if sql(view).count(target)!=1: raise ValueError('Expected one direct daily source')
        lens=sql(view).replace(target,scoped(source))
        reports[mode]=f'SELECT * FROM ({lens}) WHERE {bounds} AND {key} IN ({ids})'
    def bag(q): return f'SELECT TO_JSON_STRING(t) AS detail, COUNT(*) copies FROM ({q}) t GROUP BY 1'
    verify=f"""WITH a AS ({bag(reports['old'])}), b AS ({bag(reports['new'])})
    SELECT (SELECT SUM(copies) FROM a), (SELECT COUNT(*) FROM (SELECT * FROM a EXCEPT DISTINCT SELECT * FROM b)),
           (SELECT COUNT(*) FROM (SELECT * FROM b EXCEPT DISTINCT SELECT * FROM a))"""
    run(verify,dry=True)
    if "--dry-run" in sys.argv: continue
    if compare:
        diff,stats=run(verify)
        print(kind,'differences',diff,stats['job'],flush=True)
        if not diff[0][0] or int(diff[0][0])==0 or diff[0][1:]!=['0','0']:raise SystemExit('report differences')
    jobs={'old':[],'new':[]}
    for mode in ('old','new','new','old','old','new') if compare else ('old',)*3:
        # Touch every report field while keeping row data inside BigQuery.
        result,metrics=run(f"""SELECT {key},COUNT(*),BIT_XOR(FARM_FINGERPRINT(TO_JSON_STRING(t)))
        FROM ({reports[mode]}) t GROUP BY 1 ORDER BY 1""")
        if len(result)!=len(cohort[kind]):raise SystemExit('Missing account')
        jobs[mode].append(metrics)
        print(kind,mode,metrics,flush=True)
    med={side:{k:statistics.median(j[k] for j in runs) for k in ('ms','billed','processed','slot_ms')} for side,runs in jobs.items() if runs}
    print(kind,med,flush=True)
    flags=[]
    if compare:
        for k in ('ms','billed','slot_ms'):
            if med['new'][k]>1.5*med['old'][k] and (k!='ms' or med['new'][k]-med['old'][k]>1000):
                flags.append(k)
    suffix='paired' if compare else 'baseline'
    if cutoff: suffix+=f'-before-{cutoff}'
    (ROOT/f'{kind}-{until}-{suffix}.json').write_text(json.dumps(dict(since=str(since),until=str(until),jobs=jobs,median=med,review=flags),indent=2))
    if flags: regressions.append((kind,flags))

if regressions: raise SystemExit(f'Investigate before cutover: {regressions}')
