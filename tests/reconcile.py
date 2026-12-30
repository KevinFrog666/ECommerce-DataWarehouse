"""直接扫描源文件，用 Python 集合与整数分独立验证 MySQL 指标。"""
import json
from collections import defaultdict,Counter
from datetime import date,timedelta
from decimal import Decimal
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from backend.app import report

def ratio(a,b):
    return a/b if b else None

def check():
    db=report()
    active=defaultdict(set)
    paid=defaultdict(Counter)
    taps=defaultdict(set)
    converted=defaultdict(set)
    seen,sessions=set(),set()
    events,gmv,orders=Counter(),Counter(),Counter()
    with open('data/input/behavior.json') as stream:
        for line in stream:
            e=json.loads(line)
            key=e['event_id']
            if key in seen or not e['user_id'] or e['price']<=0 or e['event_time']=='invalid':
                continue
            seen.add(key)
            d=date.fromisoformat(e['event_time'][:10])
            u,c,k=e['user_id'],e['category_id'],e['behavior_type']
            active[d].add(u)
            events[c,k]+=1
            if k=='click':
                sessions.add(e['session_id'])
                taps[c].add(u)
            if k=='payment':
                if e['session_id'] in sessions:
                    converted[c].add(u)
                paid[c][u]+=1
                gmv[d]+=round(e['price']*100)*e['quantity']
                orders[d]+=1
    assert len(active)==len(db['daily'])==len(db['retention'])
    history=set()
    for day,ret in zip(db['daily'],db['retention']):
        d=day['dt']
        assert d==ret['dt']
        fresh=active[d]-history
        history.update(active[d])
        assert (len(active[d]),len(fresh),orders[d],gmv[d])==(day['dau'],day['fresh'],day['orders'],int(day['gmv']*100))
        for offset in (1,7):
            target=d+timedelta(days=offset)
            expected=ratio(len(fresh & active[target]),len(fresh)) if target in active else None
            assert ret['d'+str(offset)]==expected
    assert len(db['category'])==len(taps)
    for row in db['category']:
        c=row['category_id']
        assert row['ctr']==ratio(events[c,'click'],events[c,'impression'])
        assert row['cvr']==ratio(len(converted[c]),len(taps[c]))
        assert row['repurchase']==ratio(sum(v>=2 for v in paid[c].values()),len(paid[c]))
    assert len(seen)==sum(r['events'] for r in db['funnel'])
    print('PASS',len(active),'天',len(taps),'品类',len(history),'活跃用户',sum(orders.values()),'支付单',Decimal(sum(gmv.values()))/100,'元')
    Path('data/report.json').write_text(json.dumps(db,default=str,ensure_ascii=False))

if __name__=='__main__':
    check()
