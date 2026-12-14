"""从项目根目录运行。检查文档相对链接、表格列数与经济附录的提案算例。"""
from pathlib import Path
import re, math
docs=[Path('README.md'),*Path('docs').glob('*.md')]
links=0
for doc in docs:
 text=doc.read_text(encoding="utf8")
 for link in re.findall(r'\]\(([^)]+)\)',text):
  if "://" in link:continue
  assert (doc.parent/link).exists(),(doc,link)
  links+=1
 cols=0
 for i,line in enumerate(text.splitlines(),1):
  if not line.startswith('|'):
   cols=0
   continue
  if not cols:cols=line.count('|')
  assert cols==line.count('|'),(doc,i,line)
print(len(docs),"markdown files,",links,"valid links")
text=Path("docs/经济与资产设计.md").read_text(encoding="utf8")
def row(name):
 line=next(x for x in text.splitlines() if x.startswith('| '+name+' |'))
 return [x.strip() for x in line.strip('|').split('|')][1:]
def number(x):return int(x.replace(',',''))
def values(name,n):return list(map(number,row(name)[:n]))
products=[values(n,8) for n in ['街角饮品柜','社区洗衣房','长租公寓单元','联合办公层']]
for d in products:assert d[3]-d[2]==d[4]
for name,amounts in [('两柜、洗衣房、一个长租单元',[2,1,1,0]),('一个长租单元、联合办公按客流',[0,0,1,1]),('同一组合，办公改签固定合同',[0,0,1,1]),('两个长租单元、洗衣房',[0,1,2,0])]:
 totals=[sum(count*(780 if name.startswith('同一') and i==3 and j>0 else products[i][j]) for i,count in enumerate(amounts)) for j in [0,4,5,6,7]]
 assert totals==values(name,5),(totals,name)
 print(totals,'covers all 4:',min(totals[1:])>=1365)
assert 2670+4*(1380-1365)==2730
assert sum(products[3][4:])==3490 and 4*780==3120
for i,n in enumerate(['云帆科技','星火创意','远湾资本']):
 base=number(row(n)[0])
 assert 850+5*base-1365==number(row(n)[-1])
 assert math.ceil((16800+2730)/(5*(base+340)-1365))==[14,15,10][i]
print('All economic examples verified')
