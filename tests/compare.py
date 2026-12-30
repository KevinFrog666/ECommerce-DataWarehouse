"""比较两批报表的多重集合，保留重复行，忽略 JDBC 返回顺序。"""
from collections import Counter
from pathlib import Path
import json
import sys

def read(name):
    doc = json.loads(Path(name).read_text(encoding='utf8'))
    return {key: Counter(json.dumps(row, sort_keys=True) for row in rows)
            for key, rows in doc.items()}

a,b = (read(path) for path in sys.argv[1:3])
assert set(a)==set(b) and len(a)==9
for name in sorted(a):
    assert a[name]==b[name], name
    print(f'PASS ads_{name} {sum(a[name].values())} rows')
