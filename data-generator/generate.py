"""生成可复现的电商日志。维表、采集文件和对账清单分开存放。"""
import argparse
import json
import random
from collections import Counter
from datetime import datetime, timedelta
from pathlib import Path

CATEGORIES = "数码 家电 服装 鞋靴 美妆 食品 图书 运动 母婴 家居 珠宝 汽车 玩具 宠物 办公".split()
PROVINCES = "广东 浙江 江苏 四川 上海 北京 山东 湖北 福建 湖南 河南 陕西 安徽".split()
HOURS = [2,1,1,1,1,2,3,4,7,8,10,11,14,10,8,7,7,9,12,15,19,17,10,5]


def write_rows(path, rows):
    with path.open('w', encoding='utf8') as out:
        for row in rows:
            print(json.dumps(row, ensure_ascii=False, separators=(',', ':')), file=out)


def generate(root, size, seed):
    rng = random.Random(seed)
    dims, logs = root / 'dimensions', root / 'input'
    for directory in (dims, logs):
        directory.mkdir(parents=True, exist_ok=True)
    users = {i: dict(user_id=i, province=rng.choice(PROVINCES),
                     device_type=rng.choice(['iOS', 'Android', 'Android', 'Web']))
             for i in range(1, 20001)}
    products = {i: dict(product_id=i, category_id=(i-1)%15+1,
                        product_name=f'{CATEGORIES[(i-1)%15]}商品{i:04}',
                        price=rng.randint(990, 199900)/100)
                for i in range(1, 5001)}
    write_rows(dims/'users.json', users.values())
    write_rows(dims/'products.json', products.values())
    write_rows(dims/'categories.json', (dict(category_id=i, category_name=c)
                                        for i,c in enumerate(CATEGORIES, 1)))
    # 每个用户有一个最早可活跃日期。逐日扩充用户池，避免全部用户在首日出现。
    people = list(users)
    rng.shuffle(people)
    counts = Counter()
    valid = size - size//50
    def rows():
        seq = session = bad = 0
        while seq < valid:
            session += 1
            day = seq * 30 // valid
            uid = people[rng.randrange(3000 + (day+1)*17000//30)]
            # 30% 会话集中在商品 1，供倾斜实验使用。
            pid = 1 if rng.random() < .30 else rng.randint(2, 5000)
            start = datetime(2025,5,1) + timedelta(days=day,
                    hours=rng.choices(range(24), HOURS)[0], seconds=rng.randrange(3300))
            steps = ['impression']
            if rng.random() < .48:
                steps.extend(['click','view'])
                if rng.random() < .15:
                    steps.append('favorite')
                if rng.random() < .45:
                    steps.append('cart')
                    if rng.random() < .55:
                        steps.append('order')
                        if rng.random() < .85:
                            steps.append('payment')
            quantity = rng.randint(1,3)
            for offset, action in enumerate(steps):
                if seq == valid:
                    return
                seq += 1
                event = {**users[uid], **products[pid], 'event_id':f'E{seq:08}',
                         'session_id':f'S{session:08}', 'behavior_type':action,
                         'event_time':str(start + timedelta(seconds=offset*30)),
                         'quantity':quantity,
                         'order_id':f'O{session:08}' if action in ('order','payment') else None}
                counts[action] += 1
                yield event
                # 每条错误样本与有效样本独立计数，不破坏原始行为链。
                while bad < seq*(size-valid)//valid:
                    kind = bad%4
                    bad += 1
                    defect = event.copy()
                    if kind:
                        defect['event_id'] = f'X{bad:08}'
                        defect.update([{}, {'user_id':None}, {'price':-1},
                                       {'event_time':'invalid'}][kind])
                    counts[['duplicate','missing_user','bad_price','bad_time'][kind]] += 1
                    yield defect
    write_rows(logs/'behavior.json', rows())
    manifest = dict(seed=seed, total=size, valid=valid, counts=dict(counts))
    (root/'manifest.json').write_text(json.dumps(manifest, indent=2), encoding='utf8')
    return manifest


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--rows', type=int, default=500000)
    parser.add_argument('--seed', type=int, default=42)
    parser.add_argument('--out', type=Path, default=Path('data'))
    args = parser.parse_args()
    if args.rows < 100:
        parser.error('至少需要 100 条记录')
    print(generate(args.out, args.rows, args.seed))
