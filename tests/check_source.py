"""不依赖生成器的统计逻辑，逐行检查原始样本的质量与支付链路。"""
from collections import Counter
from datetime import datetime
from pathlib import Path
import json
import sys

root = Path(sys.argv[1] if len(sys.argv) > 1 else "data")
manifest = json.loads((root/'manifest.json').read_text())
seen, days, users, paid = set(), set(), set(), set()
orders, counts = {}, Counter()
with (root/'input/behavior.json').open(encoding='utf8') as stream:
    for line in stream:
        row = json.loads(line)
        key = row['event_id']
        if key in seen:
            counts['duplicate'] += 1
            continue
        seen.add(key)
        if not row['user_id']:
            counts['missing_user'] += 1
            continue
        if row['price'] <= 0:
            counts['bad_price'] += 1
            continue
        try:
            ts = datetime.fromisoformat(row['event_time'])
        except ValueError:
            counts['bad_time'] += 1
            continue
        days.add(ts.date())
        users.add(row['user_id'])
        kind, oid = row['behavior_type'], row['order_id']
        counts[kind] += 1
        detail = (row['user_id'], row['product_id'], row['quantity'], row['price'])
        if kind == 'order':
            assert oid and oid not in orders
            orders[oid] = detail, ts
        if kind == 'payment':
            assert oid not in paid and orders[oid][0] == detail and orders[oid][1] < ts
            paid.add(oid)
assert counts == manifest['counts'] and sum(counts.values()) == manifest['total']
valid = sum(counts[k] for k in 'impression click view favorite cart order payment'.split())
assert valid == manifest['valid']
print(f'通过：共 {sum(counts.values())} 行，有效 {valid} 行，覆盖 {len(days)} 天，活跃用户 {len(users)} 人，支付订单 {len(paid)} 笔。')
