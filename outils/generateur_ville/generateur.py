"""Motor Empire V3 — génération indépendante, JSON compatible V2."""
import random, json, argparse, math
from pathlib import Path
from collections import Counter, defaultdict, deque
Q=['ouvrier','residentiel','bourgeois','centre','industriel','touristique']
F=dict(zip(Q,['ouvrier','pavillons','bourgeois','centre','industriel','touristique']))
TYPES=['interieur','riviere','littoral']; W,H=22,20

def rect(p,l=1,h=1):return {(p[0]+a,p[1]+b) for a in range(l) for b in range(h)}
def footprint(d):return rect((d['i'],d['j']),d['l'],d['h'])
def edge(a,b):return tuple(sorted((tuple(a),tuple(b))))
def boundary(d):
 x,y,l,h=[d[k] for k in ('i','j','l','h')]
 return {edge((a,b),(c,e)) for (a,b),(c,e) in [*(((a,y),(a+1,y)) for a in range(x,x+l)),*(((a,y+h),(a+1,y+h)) for a in range(x,x+l)),*(((x,b),(x,b+1)) for b in range(y,y+h)),*(((x+l,b),(x+l,b+1)) for b in range(y,y+h))]}
def neighbors(p):
 x,y=p;return [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]
def flood(start,nb):
 seen={start};queue=[start]
 for p in queue:
  for q in nb(p):
   if q not in seen:seen.add(q);queue.append(q)
 return seen

def line(a,b):
 assert a[0]==b[0] or a[1]==b[1]
 n=abs(a[0]-b[0])+abs(a[1]-b[1]);dx=(b[0]-a[0])//max(1,n);dy=(b[1]-a[1])//max(1,n)
 return {edge((a[0]+k*dx,a[1]+k*dy),(a[0]+(k+1)*dx,a[1]+(k+1)*dy)) for k in range(n)}
def road_path(*points):return set().union(*(line(a,b) for a,b in zip(points,points[1:])))
def graph(edges):
 adj=defaultdict(set)
 for a,b in edges:adj[a].add(b);adj[b].add(a)
 return adj

def dry(p,typ):
 x,y=p
 return 0<=x<W and 0<=y<H and (typ!='littoral' or x<19) and (typ!='riviere' or y!=16)

def attempt(seed,typ,r):
 # Axes fixés AVANT les îlots; leurs prolongements relient effectivement le bord.
 cy=r.choice([8,9,10]);cx=r.choice([9,10,11]);root=(cx,cy)
 if typ=='littoral':
  coast=19;fy=r.choice([2,3]); factories=[(17,fy),(17,fy+3)]
  main=road_path((0,cy),(coast,cy))|road_path((cx,0),root)|road_path((coast,0),(coast,H))
  # Noyau, faubourgs en rubans, front de mer habité et industrie au nord.
  required=rect((cx-2,cy-2),5,4)|rect((cx+3,cy-1),coast-cx-3,2)
  required|=rect((17,fy),2,cy-fy+2)|rect((18,cy+1),1,r.choice([5,6]))
  wx=r.choice([2,3,4]);required|=rect((wx,cy-1),cx-2-wx,2)
  ny=r.choice([2,3,4]);required|=rect((cx-1,ny),2,cy-2-ny)
  # Faubourg méridional intérieur, pour la transition vers les villas.
  required|=rect((cx-1,cy+2),2,r.choice([3,4]))
  anchors={'centre':(cx,cy),'ouvrier':(cx-5,cy),'residentiel':(cx-1,cy-4),'bourgeois':(cx,cy+4),'industriel':(17.5,fy+2),'touristique':(18,cy+3)}
  forced={p:'industriel' for p in rect((17,fy),2,5)}
  forced.update({p:'touristique' for p in required if p[0]==18 and p[1]>=cy})
  eligible=lambda p: dry(p,typ) and 1<=p[0]<=18 and 1<=p[1]<=18
 else:
  fx1=r.choice([5,6,7]);fx2=r.choice([13,14]);fy=r.choice([12,13]);factories=[(fx1,fy),(fx2,fy)]
  main=road_path((0,cy),(fx2,cy))|road_path((cx,0),root)|road_path((fx1,cy),(fx1,H))|road_path((fx2,cy),(fx2,H))
  required=rect((cx-2,cy-2),5,4)
  wx=r.choice([2,3,4]);required|=rect((wx,cy-1),cx-2-wx,2)
  ny=r.choice([2,3,4]);required|=rect((cx-1,ny),2,cy-2-ny)
  required|=rect((fx1,cy),2,fy+2-cy)|rect((fx2,cy),2,fy+2-cy)
  required|=rect((fx1,fy+1),fx2+2-fx1,1)
  required|=rect((cx+3,cy-1),r.choice([3,4,5]),2)
  anchors={'centre':(cx,cy),'ouvrier':(fx1-2,cy+1),'residentiel':(cx-1,cy-4),'bourgeois':(cx+4,cy-3),'industriel':((fx1+fx2)/2,fy+1),'touristique':(fx2+3,cy+1)}
  forced={p:'industriel' for p in rect((fx1,fy+1),fx2+2-fx1,1)}
  for p in factories:forced.update({c:'industriel' for c in rect(p,2,2)})
  eligible=lambda p:dry(p,typ) and 1<=p[0]<=20 and 1<=p[1]<=(15 if typ=='riviere' else 17)
 # Preserve one green finger from the periphery, deliberately near the urban core.
 if typ=='littoral':
  gx=cx-3;gy=cy+r.choice([2,3]);green={ (gx,y) for y in range(gy, H-1)}
 else:
  gx=cx+r.choice([2,3]);gy=cy-3;green={(gx,y) for y in range(1,gy+1)}
 green={p for p in green if eligible(p) and p not in required}
 if not green or not all(eligible(p) for p in required):raise ValueError('empreinte')
 if len(flood(next(iter(required)),lambda p:[q for q in neighbors(p) if q in required]))!=len(required):raise ValueError('socle disjoint')
 cells=set(required);target=r.randint(87,95)
 if len(cells)>target:raise ValueError('socle trop grand')
 # Add contiguous cells, with preference for shared sides and for the neighbourhood of an axis.
 while len(cells)<target:
  frontier=sorted({b for a in cells for b in neighbors(a) if b not in cells and b not in green and eligible(b)})
  if not frontier:raise ValueError('croissance bloquee')
  def score(p):
   x,y=p; shared=sum(q in cells for q in neighbors(p)); near=bool(boundary(dict(i=x,j=y,l=1,h=1))&main)
   return 1.0+shared*.9+near*.7+r.random()*2.2
  cells.add(max(frontier,key=score))
 # Anchor jitter, without losing the imposed industrial and maritime functions.
 anchors={q:(x+r.uniform(-.6,.6),y+r.uniform(-.6,.6)) for q,(x,y) in anchors.items()}
 zones={p:forced.get(p,min(Q,key=lambda q:(p[0]-anchors[q][0])**2+(p[1]-anchors[q][1])**2)) for p in cells}
 if any(sum(q==v for v in zones.values())<5 for q in Q):raise ValueError('quartier trop petit')
 used=set();ilots=[];terrains=[]
 def add(p,l,h,q,f,usage=None):
  s=rect(p,l,h)
  if not s<=cells-used or not all(zones[t]==q for t in s):raise ValueError('placement')
  d=dict(id=('t' if usage else 'i')+str(len(terrains) if usage else len(ilots)),i=p[0],j=p[1],l=l,h=h,quartier=q)
  if usage:d.update(usage=usage,valeur=0);terrains.append(d)
  else:d.update(famille=f,variante=1);ilots.append(d)
  used.update(s)
  return d
 for p,usage in zip(factories,['usine_joueur','usine_rival']):add(p,2,2,'industriel','industriel',usage)
 p=min((p for p in cells-used if zones[p]=='centre'),key=lambda p:(abs(p[0]-cx)+abs(p[1]-cy),p));add(p,1,1,'centre','centre')['lieu']='mairie_place'
 extras=set(r.sample(Q,r.randint(0,3)))
 for q in Q:
  ps=sorted(p for p in cells-used if zones[p]==q);r.shuffle(ps)
  # Un terrain attractif et un terrain secondaire, si possible.
  ps.sort(key=lambda p:not bool(boundary(dict(i=p[0],j=p[1],l=1,h=1))&main))
  n=2+(q in extras)
  if len(ps)<n:raise ValueError('concessions')
  chosen=[ps[0],ps[-1]]+([ps[1]] if n==3 else [])
  for p in chosen:add(p,1,1,q,F[q],'concession')
 # Merge only if no major road is swallowed by the new block.
 ps=sorted(cells-used);r.shuffle(ps)
 for p in ps:
  if p in used:continue
  q=zones[p];l,h=1,1
  if r.random()<.30:
   for a,b in r.sample([(2,1),(1,2),(2,2)],3):
    s=rect(p,a,b);bd=boundary(dict(i=p[0],j=p[1],l=a,h=b))
    if s<=cells-used and all(zones[t]==q for t in s) and not (set().union(*(boundary(dict(i=x,j=y,l=1,h=1)) for x,y in s))-bd)&main:l,h=a,b;break
  add(p,l,h,q,F[q])
 # Streets on parcel boundaries only; no road inside a merged block.
 edges=set(main)
 for d in ilots+terrains:edges.update(boundary(d))
 for d in ilots+terrains:
  s=footprint(d);inner=set().union(*(boundary(dict(i=x,j=y,l=1,h=1)) for x,y in s))-boundary(d)
  if inner&edges:raise ValueError('route interne')
 adj=graph(edges)
 if len(flood(root,lambda p:adj[p]))!=len(adj):raise ValueError('voirie disjointe')
 # Supplement the principal network to serve each economic district (no new road geometry).
 for q in Q:
  targets=set().union(*(boundary(d) for d in ilots+terrains if d['quartier']==q))
  if targets&main:continue
  roots=sorted(graph(main));prev={a:None for a in roots};queue=list(roots)
  for a in queue:
   for b in sorted(adj[a]):
    if b not in prev:prev[b]=a;queue.append(b)
  e=min(targets,key=lambda e:(min(queue.index(a) for a in e),e));main.add(e);a=min(e,key=queue.index)
  while prev[a] is not None:b=prev[a];main.add(edge(a,b));a=b
 for d in terrains:d['valeur']=round(1+(.5 if d['quartier']=='centre' else 0)+(.4 if boundary(d)&main else 0)+r.random()*.15,2)
 # Rural land uses are explicit cells, with no automatic streets. Same six economic keys.
 rural=[(x,y) for x in range(W) for y in range(H) if dry((x,y),typ) and (x,y) not in cells]
 farms=set(r.sample([p for p in rural if any(q in cells for q in neighbors(p))] or rural,3))
 phase=r.random()*6.28
 for x,y in rural:
  p=(x,y);noise=math.sin(x*.45+phase)+math.cos(y*.55-phase)
  sub='ferme' if p in farms else 'bois' if noise>1.0 else 'pre' if p in green or noise>-.35 else 'champ'
  q=min(Q,key=lambda q:(x-anchors[q][0])**2+(y-anchors[q][1])**2)
  ilots.append(dict(id='i'+str(len(ilots)),i=x,j=y,l=1,h=1,famille='campagne',quartier=q,variante=1,sous_type=sub))
 # DSATUR variant coloring by family, including countryside. Three colors; retry if necessary.
 index={p:i for i,d in enumerate(ilots) for p in footprint(d)}
 nb=[set() for d in ilots]
 for p,i in index.items():
  for b in neighbors(p):
   j=index.get(b)
   if j is not None and j!=i and ilots[i]['famille']==ilots[j]['famille']:nb[i].add(j)
 colors={}
 def color():
  if len(colors)==len(ilots):return True
  i=max((i for i in range(len(ilots)) if i not in colors),key=lambda i:(len({colors[j] for j in nb[i] if j in colors}),len(nb[i]),-i))
  for c in r.sample([1,2,3],3):
   if all(colors.get(j)!=c for j in nb[i]):
    colors[i]=c
    if color():return True
    del colors[i]
  return False
 if not color():raise ValueError('variantes')
 for i,d in enumerate(ilots):d['variante']=colors[i]
 eau=[];ponts=[]
 if typ=='littoral':eau=[dict(type='mer',trace=[[19.42+.13*math.sin(y*.5+seed%1000),y] for y in range(H+1)])]
 if typ=='riviere':
  trace=[[x,16.5+.13*math.sin(x*.55+seed%1000)] for x in range(W+1)];eau=[dict(type='riviere',trace=trace)];ponts=[trace[fx1],trace[fx2]]
 return dict(graine=seed,type=typ,grille=[W,H],ilots=ilots,terrains=terrains,voies=[dict(de=a,a=b,classe='route' if (a,b) in main else 'rue') for a,b in sorted(edges)],eau=eau,ponts=ponts)

def generate(seed,typ):
 if typ not in TYPES:raise ValueError(typ)
 r=random.Random(seed)
 for k in range(200):
  try:
   d=attempt(seed,typ,r);validate(d);return d
  except (ValueError,AssertionError) as e:last=e
 raise RuntimeError(f'graine {seed}, {typ}: {last}')

def validate(d):
 W,H=d['grille'];typ=d['type'];roads=set();mains=set()
 assert set(d)=={'graine','type','grille','ilots','terrains','voies','eau','ponts'},'schema'
 for v in d['voies']:
  a,b=tuple(v['de']),tuple(v['a']);assert all(0<=x<=W and 0<=y<=H for x,y in (a,b));assert sum(abs(x-y) for x,y in zip(a,b))==1,'segment non unitaire'
  e=edge(a,b);assert e not in roads;roads.add(e);assert v['classe'] in ('rue','route')
  if v['classe']=='route':mains.add(e)
 adj=graph(roads);ma=graph(mains);assert len(flood(next(iter(adj)),lambda p:adj[p]))==len(adj),'reseau disjoint'
 assert len(flood(next(iter(ma)),lambda p:ma[p]))==len(ma),'routes principales disjointes'
 border=lambda p:p[0] in (0,W) or p[1] in (0,H)
 exits={p for p in ma if border(p) and any(not border(q) for q in ma[p])};assert 3<=len(exits)<=4,'sorties'
 urban={};occ={};served=set();countryside=set();built=[]
 ids=set()
 for a in d['ilots']+d['terrains']:
  assert a['id'] not in ids;ids.add(a['id']);assert a['quartier'] in Q
  s=footprint(a);assert (a['l'],a['h']) in ((1,1),(1,2),(2,1),(2,2),(2,3),(3,3))
  rural=a.get('famille')=='campagne'
  if rural:assert a['sous_type'] in ('champ','pre','ferme','bois');countryside|=s
  elif 'famille' in a:built.append(a)
  if 'famille' in a:assert a['variante'] in (1,2,3)
  for x,y in s:
   assert 0<=x<W and 0<=y<H and (x,y) not in occ,'recouvrement/hors grille'
   occ[x,y]=a
   if not rural:urban[x,y]=a
   for w in d['eau']:
    if w['type']=='mer':assert x+1<=min(p[0] for p in w['trace'][y:y+2]),'ilot sur mer'
    else:
     ys=[p[1] for p in w['trace'][x:x+2]];assert y+1<=min(ys)-.25 or y>=max(ys)+.25,'ilot sur riviere'
  if not rural:
   access=boundary(a)&roads;assert access,'desserte'
   if access&mains:served.add(a['quartier'])
   inner=set().union(*(boundary(dict(i=x,j=y,l=1,h=1)) for x,y in s))-boundary(a);assert not inner&roads,'route dans ilot'
 assert served==set(Q),'quartier sans route'
 assert len(flood(next(iter(urban)),lambda p:[q for q in neighbors(p) if q in urban]))==len(urban),'ville disjointe'
 for (i,j),a in occ.items():
  for p in [(i+1,j),(i,j+1)]:
   b=occ.get(p)
   if b and a is not b and 'variante' in a and 'variante' in b and a['famille']==b['famille']:assert a['variante']!=b['variante'],'variantes adjacentes'
 xs=[x for x,y in urban];ys=[y for x,y in urban];area=(max(xs)-min(xs)+1)*(max(ys)-min(ys)+1)
 assert len(urban)<=.70*area,'contour trop rectangulaire'
 assert countryside and any(q in urban for p in countryside for q in neighbors(p)),'campagne absente'
 assert 40<=len(built)<=70,'nombre ilots batis'
 counts=Counter(t['quartier'] for t in d['terrains'] if t['usage']=='concession')
 assert all(counts[q] in (2,3) for q in Q) and sum(counts.values())<=15,'concessions'
 factories=[t for t in d['terrains'] if t['usage'].startswith('usine')]
 assert sorted(t['usage'] for t in factories)==['usine_joueur','usine_rival']
 for t in factories:
  assert t['quartier']=='industriel' and (t['l'],t['h'])==(2,2) and boundary(t)&mains,'usine'
  assert any(urban.get(n,{}).get('quartier')!='industriel' for p in footprint(t) for n in neighbors(p) if n not in footprint(t)),'usine hors lisiere'
  # A route from the factory frontage to an external exit, staying on principal roads.
  a=next(iter(boundary(t)&mains))[0];assert flood(a,lambda p:ma[p])&exits
 assert sum(a.get('lieu')=='mairie_place' and a['quartier']=='centre' for a in built)==1
 crossed=set()
 for w in d['eau']:
  for a,b in roads:
   if w['type']=='riviere' and a[0]==b[0] and a[1]<w['trace'][a[0]][1]<b[1]:
    p=tuple(w['trace'][a[0]]);assert list(p) in d['ponts'],'franchissement sans pont';crossed.add(p)
    # On opposite bank, route must lead to the map edge or another urban block, without re-crossing.
    reach=flood(b,lambda p:[q for q in adj[p] if q[1]>=b[1]])
    assert any(border(p) for p in reach) or any(set().union(*boundary(t))&reach for t in d['ilots']+d['terrains'] if t.get('famille')!='campagne' and t['j']>=b[1]),'pont sans destination'
   if w['type']=='mer':assert max(a[0],b[0])<min(p[0] for p in w['trace']),'route sur mer'
 assert crossed==set(map(tuple,d['ponts'])),'pont inutilise'
 if typ=='littoral':
  shore=math.floor(min(p[0] for p in d['eau'][0]['trace']));tour=[a for a in d['ilots'] if a['quartier']=='touristique' and a['famille']!='campagne']
  assert any(a['i']+a['l']==shore and any(e in mains and e[0][0]==e[1][0]==shore for e in boundary(a)) for a in tour),'front de mer'
 return True

def stats(d):
 urban=set().union(*(footprint(a) for a in d['ilots']+d['terrains'] if a.get('famille')!='campagne'));xs=[x for x,y in urban];ys=[y for x,y in urban]
 ma=graph({edge(v['de'],v['a']) for v in d['voies'] if v['classe']=='route'});w,h=d['grille'];border=lambda p:p[0] in (0,w) or p[1] in (0,h)
 return dict(graine=d['graine'],type=d['type'],batis=sum(a['famille']!='campagne' for a in d['ilots']),campagne=sum(a['famille']=='campagne' for a in d['ilots']),concessions=sum(a['usage']=='concession' for a in d['terrains']),sorties=sum(border(p) and any(not border(q) for q in ma[p]) for p in ma),vide_rectangle=round(100*(1-len(urban)/((max(xs)-min(xs)+1)*(max(ys)-min(ys)+1))),1),ponts=len(d['ponts']),voies=len(d['voies']))

if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--type',choices=TYPES,default='littoral');p.add_argument('--seed',type=int,default=7);p.add_argument('--output',default='carte.json');a=p.parse_args();d=generate(a.seed,a.type);Path(a.output).write_text(json.dumps(d,ensure_ascii=False,indent=2));print(stats(d))
