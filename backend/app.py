"""只读报表接口，固定 SQL 表名，数据库口令仅留在服务端。"""
from pathlib import Path
import pymysql
from fastapi import FastAPI
from fastapi.responses import FileResponse

ROOT = Path(__file__).resolve().parents[1]
web = ROOT/'frontend'
config = dict(line.split('=',1) for line in (ROOT/'.env').read_text().splitlines() if '=' in line)
app = FastAPI(title='电商离线分析')

@app.get('/api/report')
def report():
    result = {}
    with pymysql.connect(host='127.0.0.1',port=13306, user='analyst',
                         password=config['MYSQL_PASSWORD'],database='ecommerce',
                         cursorclass=pymysql.cursors.DictCursor) as db:
        with db.cursor() as cur:
            for key in 'daily retention category product quality funnel province device hour'.split():
                cur.execute('SELECT * FROM ads_'+key)
                result[key] = sorted(cur.fetchall(), key=lambda row:str(row.get('dt','')))
    return result

@app.get('/')
def home():
    return FileResponse(web/'index.html')

@app.get('/vue.js')
def vue():
    return FileResponse(web/'node_modules/vue/dist/vue.global.prod.js')

@app.get('/echarts.js')
def echarts():
    return FileResponse(web/'node_modules/echarts/dist/echarts.min.js')
