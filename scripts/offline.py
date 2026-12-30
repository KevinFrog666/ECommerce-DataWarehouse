"""将对账通过的本次报表与前端依赖打包，便于在无网络教室演示。"""
from pathlib import Path
import json
html=Path('frontend/index.html').read_text()
for name,src in [('vue','vue/dist/vue.global.prod.js'),('echarts','echarts/dist/echarts.min.js')]:
    js=(Path('frontend/node_modules')/src).read_text().replace('</script',r'<\/script')
    html=html.replace(f'<script src="/{name}.js"></script>',f'<script>{js}</script>')
data=Path('data/report.json').read_text().replace('</',r'<\/')
assert 'window.snapshot' in html

html=html.replace('<title>', '<script>window.snapshot='+data+'</script><title>',1).replace('刷新','重载快照').replace('离线报表','离线快照')
assert 'window.snapshot={' in html and '<script src=' not in html
Path('data/电商经营分析.html').write_text(html)
