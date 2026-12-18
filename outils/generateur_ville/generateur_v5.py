"""Motor Empire V5: original, seeded urban plans. Standard library only."""
import argparse
import json
import math
import random
from collections import Counter, defaultdict
from pathlib import Path

Q = ('ouvrier', 'residentiel', 'bourgeois', 'centre', 'industriel', 'touristique')
F = dict(zip(Q, ('ouvrier', 'pavillons', 'bourgeois', 'centre', 'industriel', 'touristique')))
TYPES = ('interieur', 'riviere', 'littoral')
W, H = 26, 22
SIZES = ((1,1),(1,2),(2,1),(2,2),(2,3),(3,2),(3,3))

class ValidationError(ValueError):
    pass

def require(condition, message):
    if not condition:
        raise ValidationError(message)

def rect(p, l=1, h=1):
    return {(p[0]+x,p[1]+y) for x in range(l) for y in range(h)}

def footprint(d):
    return rect((d['i'],d['j']),d['l'],d['h'])

def edge(a,b):
    return tuple(sorted((tuple(a),tuple(b))))

def neighbors(p):
    x,y=p
    return ((x-1,y),(x+1,y),(x,y-1),(x,y+1))

def boundary(d):
    x,y,l,h=(d[k] for k in ('i','j','l','h'))
    return ({edge((i,y),(i+1,y)) for i in range(x,x+l)} |
            {edge((i,y+h),(i+1,y+h)) for i in range(x,x+l)} |
            {edge((x,j),(x,j+1)) for j in range(y,y+h)} |
            {edge((x+l,j),(x+l,j+1)) for j in range(y,y+h)})

def cell_edges(p):
    return boundary(dict(i=p[0],j=p[1],l=1,h=1))

def internal(d):
    return set().union(*(cell_edges(p) for p in footprint(d)))-boundary(d)

def flood(start, adjacent):
    seen={start}
    queue=[start]
    for p in queue:
        for q in adjacent(p):
            if q not in seen:
                seen.add(q)
                queue.append(q)
    return seen

def connected(cells):
    return bool(cells) and flood(min(cells),lambda p: set(neighbors(p)) & cells)==cells

def line(a,b):
    require(a[0]==b[0] or a[1]==b[1],'segment oblique')
    n=abs(a[0]-b[0])+abs(a[1]-b[1])
    dx=(b[0]-a[0])//max(n,1)
    dy=(b[1]-a[1])//max(n,1)
    return {edge((a[0]+i*dx,a[1]+i*dy),(a[0]+(i+1)*dx,a[1]+(i+1)*dy)) for i in range(n)}

def graph(edges):
    adj=defaultdict(set)
    for a,b in edges:
        adj[a].add(b)
        adj[b].add(a)
    return adj

def perimeter(p,w,h):
    return p[0] in (0,w) or p[1] in (0,h)

def exits_of(main,w,h):
    return {p for p,ns in graph(main).items() if perimeter(p,w,h) and any(not perimeter(n,w,h) for n in ns)}

def distance(a,b):
    return abs(a[0]-b[0])+abs(a[1]-b[1])

def water_cells(d):
    """Water occupies whole reserved cells; smooth trace lies inside the reserved band."""
    w,h=d['grille']
    result=set()
    for water in d['eau']:
        trace=water['trace']
        if water['type']=='mer':
            shore=math.floor(min(x for x,y in trace))
            result|={(x,y) for x in range(shore,w) for y in range(h)}
        else:
            river=math.floor(min(y for x,y in trace))
            result|={(x,river) for x in range(w)}
    return result

def urban_links(cells,d):
    links=defaultdict(set)
    for x,y in d['ponts']:
        x=int(x)
        y=math.floor(y)
        for k in (x-1,x):
            a,b=(k,y-1),(k,y+1)
            if a in cells and b in cells:
                links[a].add(b)
                links[b].add(a)
    return links

def enclosed(cells,w,h):
    outside={(x,y) for x in range(-1,w+1) for y in range(-1,h+1)}-cells
    return outside-flood((-1,-1),lambda p: set(neighbors(p)) & outside)

def layout(typ,rng):
    """Distinct geographic skeletons; seeded offsets, lengths and local growth."""
    dx=rng.choice((-1,0,1))
    dy=rng.choice((-1,0,1))
    if typ=='littoral':
        blocks={'industriel':(6,4,4,9),'ouvrier':(10,6,3,7),'residentiel':(13,2,4,5),
                'centre':(13,7,5,5),'bourgeois':(19,7,2,7),'touristique':(21,5,2,11)}
        first_y=rng.choice((3,4))
        last_y=12
        blocks['industriel']=(6,3,2,11)
        worker_start=rng.choice((5,6,7))
        blocks['ouvrier']=(8,worker_start,5,14-worker_start)
        tourist_start=rng.choice((4,5,6))
        tourist_end=rng.choice((14,15,16,17))
        blocks['touristique']=(21,tourist_start,2,tourist_end-tourist_start)
        bourgeois_start=rng.choice((6,7,8))
        bourgeois_end=rng.choice((13,14,15))
        blocks['bourgeois']=(19,bourgeois_start,2,bourgeois_end-bourgeois_start)
        factories=[(6,first_y),(6,last_y)]
        station=(6,9)
        park=None
        green=(11,3)
        coast=23+dx
        river=None
    elif typ=='riviere':
        blocks={'industriel':(4,9,9,2),'ouvrier':(5,4,8,5),'residentiel':(13,2,4,5),
                'centre':(13,7,7,4),'bourgeois':(13,12,5,4),'touristique':(18,12,4,4)}
        factories=[(4,9),(11,9)]
        station=(7,9)
        park=(19,12)
        green=(11,2)
        coast=None
        river=11+dy
    else:
        blocks={'industriel':(3,12,9,2),'ouvrier':(5,9,7,3),'residentiel':(12,4,4,4),
                'centre':(12,8,5,5),'bourgeois':(17,8,3,5),'touristique':(16,13,4,4)}
        factories=[(3,12),(10,12)]
        station=(6,12)
        park=(17,13)
        green=(10,6)
        coast=river=None
    def shift(p):
        return p[0]+dx,p[1]+dy
    zones={}
    for q,(x,y,l,h) in blocks.items():
        for p in rect(shift((x,y)),l,h):
            zones[p]=q
    if typ=='riviere':
        for p in rect(shift((6,7)),3,2):
            zones[p]='industriel'
    elif typ=='interieur':
        for p in rect(shift((5,14)),3,2):
            zones[p]='industriel'
    if typ=='littoral':
        for p in rect(shift((18,8)),1,3):
            zones[p]='centre'
        main=(line((0,8+dy),(coast,8+dy)) | line((6+dx,0),(6+dx,14+dy)) |
              line((coast,0),(coast,H)) | line(shift((10,8)),shift((10,14))) | line(shift((6,14)),shift((10,14))))
    elif typ=='riviere':
        main=(line((0,9+dy),(W,9+dy)) | line((13+dx,0),(13+dx,H)) |
              line(shift((17,9)),shift((17,14))) | line(shift((17,14)),shift((22,14))))
    else:
        main=(line((0,12+dy),(W,12+dy)) | line((12+dx,0),(12+dx,H)) |
              line(shift((16,12)),shift((16,16))))
    factories=[shift(p) for p in factories]
    green=rect(shift(green),2,2)
    park=shift(park) if park else None
    # Vary silhouettes with bounded accretion and erosion, without changing protected sites.
    protected=set().union(*(rect(p,2,2) for p in factories))
    if park:
        protected|=rect(park,2,2)
    water={(x,y) for x in range(W) for y in range(H) if (coast is not None and x>=coast) or y==river}
    for _ in range(rng.randint(8,18)):
        frontier=sorted({n for p in zones for n in neighbors(p) if n not in zones and n not in green and n not in water and 1<=n[0]<W-1 and 1<=n[1]<H-1})
        rng.shuffle(frontier)
        for p in frontier:
            qs=Counter(zones[n] for n in neighbors(p) if n in zones)
            q=max(qs,key=qs.get)
            if typ=='littoral' and ((q=='industriel' and p[0]>=coast-3) or (q=='bourgeois' and p[0]<coast-4) or (p[0]==coast-1 and q!='touristique')):
                continue
            if q=='industriel' and sum(v=='industriel' for v in zones.values())>=min(26,sum(v=='centre' for v in zones.values())):
                continue
            if len(qs)>1 and rng.random()<.5:
                continue
            zones[p]=q
            break
    return zones,main,factories,green,park,coast,river,shift(station)

def corner_at(d, main, zone):
    """True at a main-road junction or a convex exterior district corner."""
    adj=graph(main)
    cells=footprint(d)
    for x,y in cells:
        for dx,dy in ((-1,-1),(-1,1),(1,-1),(1,1)):
            if (x+dx,y) in cells or (x,y+dy) in cells:
                continue
            corner=(x+(dx==1),y+(dy==1))
            ns=adj[corner]
            junction=len(ns)>=3 and any(a!=corner[0] for a,b in ns) and any(b!=corner[1] for a,b in ns)
            convex=(x+dx,y) not in zone and (x,y+dy) not in zone and (x+dx,y+dy) not in zone
            if junction or convex:
                return True
    return False


def terrain_factors(d,roads,main,mairie,shore,zones):
    bd=boundary(d)
    return dict(sur_route=bool(bd&main),angle=corner_at(d,main,zones[d['quartier']]),
                face_mairie=bool(bd&boundary(mairie)),face_mer=shore is not None and d['i']+d['l']==shore,
                distance_centre=round(distance((d['i']+d['l']/2,d['j']+d['h']/2),(mairie['i']+mairie['l']/2,mairie['j']+mairie['h']/2)),2))


def value(f, desserte=None):
    bonus={'route_sortie':.80,'quartier_ouvrier':.05,'quai':.35,'voie_ferree':.35}.get(desserte,0)
    return round(min(3,1+.48*f['sur_route']+.28*f['angle']+.42*f['face_mairie']+.45*f['face_mer']+.55*max(0,1-f['distance_centre']/15)+bonus),2)


def attempt(seed,typ,rng):
    zones,main,factories,green,park,shore,river,station=layout(typ,rng)
    district_cells={q:{p for p,v in zones.items() if v==q} for q in Q}
    urban=set(zones)
    ilots=[]
    terrains=[]
    used=set()
    def add(p,l,h,q,family=None,usage=None,**extra):
        cells=rect(p,l,h)
        require(cells<=urban-used and all(zones[c]==q for c in cells),'placement impossible')
        d=dict(id=('t' if usage else 'i')+str(len(terrains) if usage else len(ilots)),i=p[0],j=p[1],l=l,h=h,quartier=q,**extra)
        if usage:
            d['usage']=usage
            terrains.append(d)
        else:
            d['famille']=family
            ilots.append(d)
        used.update(cells)
        require(not internal(d)&main,'axe dans une parcelle')
        return d
    for p,usage in zip(factories,('usine_joueur','usine_rival')):
        add(p,2,2,'industriel',usage=usage,desserte='route_sortie' if usage=='usine_joueur' else 'quartier_ouvrier')
    add(station,2,2,'industriel','gare',lieu='gare_marchandises')
    center=[p for p,q in zones.items() if q=='centre' and cell_edges(p)&main]
    p=min(center,key=lambda p:distance(p,(sum(x for x,y in center)/len(center),sum(y for x,y in center)/len(center))))
    mairie=add(p,1,1,'centre','centre',lieu='mairie_place')
    if park:
        add(park,2,2,'touristique','parc')
    # Separate concession plots globally, including across district boundaries.
    chosen=set()
    extras=set(rng.sample([q for q in Q if q!='industriel'],rng.randint(0,3)))
    for q in ['centre','touristique']+rng.sample([q for q in Q if q not in ('centre','touristique')],4):
        n=2+(q in extras)
        for k in range(n):
            candidates=sorted(p for p in urban-used if zones[p]==q and not set(neighbors(p))&chosen)
            require(candidates,'concessions non adjacentes impossibles')
            if q=='centre' and k==0:
                candidates=[p for p in candidates if cell_edges(p)&boundary(mairie)]
            if q=='touristique' and shore is not None and k<2:
                candidates=[p for p in candidates if p[0]==shore-1]
            require(candidates,'atout concession impossible')
            rng.shuffle(candidates)
            want_corner=rng.random()<.22
            candidates.sort(key=lambda p:(corner_at(dict(i=p[0],j=p[1],l=1,h=1),main,district_cells[q])!=want_corner, bool(cell_edges(p)&main)==(k!=0)))
            p=candidates[0]
            add(p,1,1,q,usage='concession')
            chosen.add(p)
    # Single blocks by default. Only ordinary two-cell blocks consume the fusion budget.
    ordinary_budget=len(urban-used)//5
    fused=0
    cells=sorted(urban-used, key=lambda p:(p[1],p[0])) if rng.random()<.5 else sorted(urban-used)
    for p in cells:
        if p in used:
            continue
        q=zones[p]
        sizes=rng.sample([(2,1),(1,2)],2) if q!='industriel' and fused+2<=ordinary_budget and rng.random()<.22 else []
        for l,h in sizes+[(1,1)]:
            s=rect(p,l,h)
            d=dict(i=p[0],j=p[1],l=l,h=h)
            if s<=urban-used and all(zones[c]==q for c in s) and not internal(d)&main:
                add(p,l,h,q,F[q])
                fused+=l*h if l*h>1 else 0
                break
    roads=set(main)
    for d in ilots+terrains:
        roads|=boundary(d)
    # Connect districts to principal network over actual streets.
    adj=graph(roads)
    for q in Q:
        targets=set().union(*(boundary(d) for d in ilots+terrains if d['quartier']==q))
        if targets&main:
            continue
        roots=sorted(graph(main))
        prev={p:None for p in roots}
        queue=list(roots)
        for p in queue:
            for n in sorted(adj[p]):
                if n not in prev:
                    prev[n]=p
                    queue.append(n)
        e=min(targets,key=lambda e:min(queue.index(p) for p in e))
        main.add(e)
        p=min(e,key=queue.index)
        while prev[p] is not None:
            n=prev[p]
            main.add(edge(p,n))
            p=n
    for d in terrains:
        f=terrain_factors(d,roads,main,mairie,shore,district_cells)
        d.update(f,valeur=value(f,d.get('desserte')))
    # Iterative DSATUR, with rejection rather than recursive exponential search.
    index={p:i for i,d in enumerate(ilots) for p in footprint(d)}
    adj_blocks=[set() for _ in ilots]
    for p,i in index.items():
        for n in neighbors(p):
            j=index.get(n)
            if j is not None and j!=i and ilots[i]['famille']==ilots[j]['famille']:
                adj_blocks[i].add(j)
    colors={}
    while len(colors)<len(ilots):
        i=max((i for i in range(len(ilots)) if i not in colors),key=lambda i:(len({colors[j] for j in adj_blocks[i] if j in colors}),len(adj_blocks[i]),-i))
        available=[v for v in (1,2,3) if v not in {colors.get(j) for j in adj_blocks[i]}]
        require(available,'coloriage trois variantes')
        colors[i]=rng.choice(available)
        ilots[i]['variante']=colors[i]
    # Independent industrial subtypes; reuse the proper three-coloring with a seeded permutation.
    subtypes=rng.sample(['atelier','entrepot','depot'],3)
    for block in ilots:
        if block['famille']=='industriel':
            block['sous_type']=subtypes[block['variante']-1]
    # Smooth water geometry stays inside reserved grid bands; exact crossing points exported.
    phase=rng.random()*math.tau
    eau=[]
    ponts=[]
    if shore is not None:
        eau=[dict(type='mer',trace=[[shore+.48+.12*math.sin(y*.5+phase),y] for y in range(H+1)])]
    if river is not None:
        trace=[[x,river+.5+.12*math.sin(x*.55+phase)] for x in range(W+1)]
        eau=[dict(type='riviere',trace=trace)]
        ponts=[trace[x] for x in range(W+1) if edge((x,river),(x,river+1)) in roads]
    d=dict(version=5,graine=seed,type=typ,grille=[W,H],ilots=ilots,terrains=terrains,voies=[],eau=eau,ponts=ponts)
    rural=rect((0,0),W,H)-urban-water_cells(d)
    factory_cells=set().union(*(rect(p,2,2) for p in factories))
    near_factory=factory_cells|{n for p in factory_cells for n in neighbors(p)}
    def rural_add(p,l,h,sub,**extra):
        ident='i'+str(len(ilots))
        ilots.append(dict(id=ident,i=p[0],j=p[1],l=l,h=h,famille='campagne',sous_type=sub,parcelle='p'+ident,**extra))
        rural.difference_update(rect(p,l,h))
    require(green<=rural and not green&near_factory,'coin vert')
    gp=min(green)
    rural_add(gp,2,2,'bois',lieu='coin_vert')
    for p in rng.sample(sorted(p for p in rural if cell_edges(p)&roads),3):
        if p in rural:
            rural_add(p,1,1,'ferme')
    while rural:
        p=min(rural)
        sizes=[(3,3),(2,3),(3,2),(2,2),(1,3),(3,1),(2,1),(1,2),(1,1)]
        for l,h in sizes:
            s=rect(p,l,h)
            block=dict(i=p[0],j=p[1],l=l,h=h)
            if s<=rural and not internal(block)&roads:
                noise=math.sin(p[0]*.37+phase)+math.cos(p[1]*.45-phase)
                sub='bois' if noise>1 and not s&near_factory else 'pre' if noise>-.35 else 'champ'
                rural_add(p,l,h,sub)
                break
    d['voies']=[dict(de=list(a),a=list(b),classe='route' if (a,b) in main else 'rue') for a,b in sorted(roads)]
    return d

def validate(d):
    """Independent checks on exported data, including under python -O."""
    require(isinstance(d,dict) and {'version','graine','type','grille','ilots','terrains','voies','eau','ponts'}<=d.keys(),'clés manquantes')
    require(d['version']==5 and d['type'] in TYPES,'version ou type')
    w,h=d['grille']
    require(type(w)==int and type(h)==int and w>0 and h>0,'grille')
    full=rect((0,0),w,h)
    typ=d['type']
    waters=d['eau']
    require(len(waters)==(0 if typ=='interieur' else 1),'hydrographie')
    shore=river=None
    if waters:
        t=waters[0]
        expected='mer' if typ=='littoral' else 'riviere'
        require(t['type']==expected,'type eau')
        trace=t['trace']
        if typ=='littoral':
            require(len(trace)==h+1 and all(y==i and math.isfinite(x) for i,(x,y) in enumerate(trace)),'trace côte')
            shore=math.floor(min(x for x,y in trace))
            require(0<shore<w and all(shore+.25<=x<=shore+.75 for x,y in trace),'bande littorale')
        else:
            require(len(trace)==w+1 and all(x==i and math.isfinite(y) for i,(x,y) in enumerate(trace)),'trace rivière')
            river=math.floor(min(y for x,y in trace))
            require(0<river<h-1 and all(river+.25<=y<=river+.75 for x,y in trace),'bande rivière')
    water=water_cells(d)
    roads=set()
    main=set()
    for v in d['voies']:
        a,b=tuple(v['de']),tuple(v['a'])
        require(all(type(k)==int for k in a+b) and len(a)==len(b)==2 and distance(a,b)==1,'segment non unitaire')
        require(all(0<=x<=w and 0<=y<=h for x,y in (a,b)),'voie hors grille')
        e=edge(a,b)
        require(e not in roads and v['classe'] in ('rue','route'),'classe ou doublon voie')
        roads.add(e)
        if v['classe']=='route':
            main.add(e)
        if shore is not None:
            require(max(a[0],b[0])<=shore,'route sur mer')
    adj=graph(roads)
    ma=graph(main)
    require(bool(adj) and flood(min(adj),lambda p:adj[p])==set(adj),'voirie non connexe')
    require(bool(ma) and flood(min(ma),lambda p:ma[p])==set(ma),'axes non connexes')
    exits=exits_of(main,w,h)
    require(3<=len(exits)<=4,'nombre sorties')
    require(all(len(ns)>=2 or perimeter(p,w,h) for p,ns in adj.items()),'route en impasse intérieure')
    occ={}
    urban={}
    rural={}
    zones=defaultdict(set)
    served=set()
    ids=set()
    parcel_ids=set()
    for dct in d['ilots']+d['terrains']:
        require(dct['id'] not in ids,'id dupliqué')
        ids.add(dct['id'])
        require(all(type(dct[k])==int for k in ('i','j','l','h')),'coordonnées non entières')
        s=footprint(dct)
        require(bool(s) and s<=full-water and not s&occ.keys(),'recouvrement, eau ou hors grille')
        occ.update({p:dct for p in s})
        fam=dct.get('famille')
        is_rural=fam=='campagne'
        if is_rural:
            require(1<=dct['l']<=3 and 1<=dct['h']<=3,'taille campagne')
            require(dct.get('sous_type') in ('champ','pre','ferme','bois') and 'quartier' not in dct and 'variante' not in dct,'campagne invalide')
            require(isinstance(dct.get('parcelle'),str) and dct['parcelle'] not in parcel_ids,'identifiant parcelle rurale')
            parcel_ids.add(dct['parcelle'])
            rural.update({p:dct for p in s})
            if dct['sous_type']=='ferme':
                require(bool(boundary(dct)&roads),'ferme non desservie')
        else:
            q=dct.get('quartier')
            require(q in Q,'quartier inconnu')
            require((dct['l'],dct['h']) in SIZES,'taille îlot')
            zones[q]|=s
            urban.update({p:dct for p in s})
            if 'famille' in dct:
                require(fam in {*F.values(),'parc','gare'},'famille inconnue')
                require(fam==F[q] or fam in ('parc','gare'),'famille incompatible avec quartier')
                require(dct.get('variante') in (1,2,3),'variante')
                if fam in ('parc','gare'):
                    require((dct['l'],dct['h']) in ((2,2),(2,3),(3,2),(3,3)),'taille lieu unique')
            else:
                require(dct.get('usage') in ('concession','usine_joueur','usine_rival'),'usage terrain')
                require(type(dct.get('valeur')) in (int,float) and 1<=dct['valeur']<=3,'valeur terrain')
            require(bool(boundary(dct)&roads),'parcelle non desservie')
            if boundary(dct)&main:
                served.add(q)
        require(not internal(dct)&roads,'route dans parcelle')
    require(set(occ)==full-water,'couverture incomplète')
    require(bool(rural) and bool(urban),'campagne/ville absente')
    require(served==set(Q),'quartier sans route')
    built=[a for a in d['ilots'] if a['famille']!='campagne']
    ordinary=[a for a in built if a['famille'] not in ('parc','gare') and a.get('lieu')!='mairie_place']
    require(all((a['l'],a['h']) in ((1,1),(1,2),(2,1)) for a in ordinary),'fusion ordinaire trop grande')
    require(sum(len(footprint(a)) for a in ordinary if len(footprint(a))>1)<=.2*sum(len(footprint(a)) for a in ordinary),'trop de fusions')
    require(20<=len(zones['industriel'])<=26 and len(zones['industriel'])<=len(zones['centre']),'taille industrielle')
    stations=[a for a in built if a.get('lieu')=='gare_marchandises']
    require(len(stations)==1 and stations[0]['famille']=='gare' and stations[0]['quartier']=='industriel' and (stations[0]['l'],stations[0]['h']) in ((2,2),(2,3)),'gare marchandises')
    require(all(a.get('sous_type') in ('atelier','entrepot','depot') for a in built if a['famille']=='industriel'),'sous-type industriel')
    factories=[a for a in d['terrains'] if a['usage'].startswith('usine')]
    require(sorted(a['usage'] for a in factories)==['usine_joueur','usine_rival'],'usines manquantes')
    f_cells=set().union(*(footprint(a) for a in factories))
    for a in factories:
        require(a['quartier']=='industriel' and (a['l'],a['h'])==(2,2) and bool(boundary(a)&main),'usine mal placée')
        require(any(n not in zones['industriel'] for p in footprint(a) for n in neighbors(p)),'usine hors lisière')
    require(all(not (set(neighbors(p))|{p})&f_cells for p,a in rural.items() if a['sous_type']=='bois'),'bois contre usine')
    for p,a in urban.items():
        for n in neighbors(p):
            b=urban.get(n)
            if b and a is not b:
                x,y=p
                X,Y=n
                shared=edge((max(x,X),y),(max(x,X),y+1)) if x!=X else edge((x,max(y,Y)),(x+1,max(y,Y)))
                require(shared in roads,'rue manquante entre parcelles')
                if a.get('famille')==b.get('famille')=='industriel':
                    require(a['sous_type']!=b['sous_type'],'sous-types industriels voisins')
            if b and a is not b and a.get('famille')==b.get('famille') and 'variante' in a:
                require(a['variante']!=b['variante'],'variantes voisines')
    links=urban_links(set(urban),d)
    require(flood(min(urban),lambda p:(set(neighbors(p))&urban.keys())|links[p])==set(urban),'ville disjointe')
    require(not enclosed(set(urban),w,h),'vide enclavé')
    xs,ys=zip(*urban)
    require(len(urban)<=.70*(max(xs)-min(xs)+1)*(max(ys)-min(ys)+1),'contour trop rectangulaire')
    counts=Counter(a['quartier'] for a in d['terrains'] if a['usage']=='concession')
    require(all(counts[q] in (2,3) for q in Q) and sum(counts.values())<=15,'nombre concessions')
    for q in Q:
        require(len(zones[q])>=8 and connected(zones[q]),'quartier petit ou disjoint : '+q)
        # V5 cap 26 and two 2x2 factories conflict with the V4 one-third cap (10 cells require 30).
        require(sum(len(footprint(a)) for a in d['terrains'] if a['quartier']==q and (q!='industriel' or a['usage']=='concession'))*3<=len(zones[q]),'trop de terrains : '+q)
    concessions=set().union(*(footprint(a) for a in d['terrains'] if a['usage']=='concession'))
    require(all(not set(neighbors(p))&concessions for p in concessions),'concessions adjacentes')
    require(all((a['l'],a['h'])==(1,1) for a in d['terrains'] if a['usage']=='concession'),'taille concession')
    mairies=[a for a in built if a.get('lieu')=='mairie_place']
    require(len(mairies)==1 and mairies[0]['quartier']=='centre','mairie')
    for a in d['terrains']:
        f=terrain_factors(a,roads,main,mairies[0],shore,zones)
        require(all(a.get(k)==v for k,v in f.items()) and a['valeur']==value(f,a.get('desserte')),'facteurs de valeur incohérents')
    shops=[a for a in d['terrains'] if a['usage']=='concession']
    require(any(a['face_mairie'] for a in shops),'concession face mairie absente')
    require(typ!='littoral' or sum(a['face_mer'] for a in shops)>=2,'concessions face mer insuffisantes')
    require(.15<=sum(a['angle'] for a in d['terrains'])/len(d['terrains'])<=.35,'part angles hors cible')
    require({a.get('desserte') for a in factories}=={'route_sortie','quartier_ouvrier'},'dessertes usines identiques ou inconnues')
    require(abs(factories[0]['valeur']-factories[1]['valeur'])>=.25-1e-8,'écart valeur usines')
    worker_site=next(a for a in factories if a['desserte']=='quartier_ouvrier')
    require(any(n in zones['ouvrier'] for p in footprint(worker_site) for n in neighbors(p)),'site ouvrier sans ouvriers')
    exit_site=next(a for a in factories if a['desserte']=='route_sortie')
    # A straight principal axis from the site to the map edge, not just any connected street.
    def along_exit(e):
        a,b=e
        dx,dy=b[0]-a[0],b[1]-a[1]
        for p,sign in ((a,-1),(b,1)):
            while not perimeter(p,w,h):
                n=(p[0]+sign*dx,p[1]+sign*dy)
                if edge(p,n) not in main:
                    break
                p=n
            if p in exits:
                return True
        return False
    require(any(along_exit(e) for e in boundary(exit_site)&main),'site sans axe de sortie direct')
    greens=[a for a in d['ilots'] if a.get('lieu')=='coin_vert']
    require(len(greens)==1 and greens[0].get('sous_type')=='bois' and min(greens[0]['l'],greens[0]['h'])>=2,'coin vert')
    green_cells=footprint(greens[0])
    require(any(n in urban for p in green_cells for n in neighbors(p)),'coin vert hors ville')
    # A genuine thick urban core, not a one-cell arterial ribbon.
    require(any(rect(p,3,3)<=urban.keys() for p in zones['centre']),'centre trop mince')
    if typ=='littoral':
        front={p for p in zones['touristique'] if p[0]==shore-1}
        require(bool(front) and sum((x-1,y) in zones['touristique'] for x,y in front)*2>=len(front),'front touristique trop mince')
        require(all(edge((shore,y),(shore,y+1)) in main for x,y in front),'promenade absente')
        require(not any(x>=shore-1 for x,y in zones['industriel']),'industrie sur promenade')
        require(sum(n in zones['ouvrier'] for p in zones['industriel'] for n in neighbors(p))>=3,'industrie sans ouvriers')
        require(all(x>=shore-4 for x,y in zones['bourgeois']) and any(n in zones['touristique'] for p in zones['bourgeois'] for n in neighbors(p)),'bourgeois loin du littoral')
        require(distance((factories[0]['i'],factories[0]['j']),(factories[1]['i'],factories[1]['j']))>=6,'usines trop proches')
        require(any(n in zones['ouvrier'] for p in footprint(factories[1]) for n in neighbors(p)),'usine rivale loin ouvriers')
        require(math.dist((factories[0]['i'],factories[0]['j']),(factories[1]['i'],factories[1]['j']))>=6,'écart euclidien usines')
        require(any((edge((factories[0]['i'],y),(factories[0]['i'],y+1)) in main) for y in range(factories[0]['j'],factories[0]['j']+2)),'usine joueur hors axe de sortie')
    else:
        require(any(a['quartier']=='touristique' and a['famille'] in ('parc','gare') for a in built),'lieu touristique absent')
    expected=[]
    if typ=='riviere':
        for a,b in roads:
            if a[0]==b[0] and a[1]==river and b[1]==river+1:
                expected.append(tuple(waters[0]['trace'][a[0]]))
        require(len(expected)>=1,'aucun pont')
        require(sum(y in (river-1,river+1) for x,y in urban)>=4,'ville loin rivière')
        require(any(y in (river-1,river+1) for x,y in zones['industriel']),'industrie loin rivière')
        require(sum(y>river for x,y in urban)>=6 and sum(y<river for x,y in urban)>=6,'rive inhabitée')
        for x,y in expected:
            for bank,sign in ((river,-1),(river+1,1)):
                reach=flood((int(x),bank),lambda p:{q for q in adj[p] if (q[1]-bank)*sign>=0})
                require(bool(reach&exits) or any(set().union(*boundary(a))&reach for a in built if (a['j']-bank)*sign>=0),'pont sans destination')
    require(set(expected)==set(map(tuple,d['ponts'])) and len(expected)==len(d['ponts']),'pont incohérent')
    return True

def generate(seed,typ,limit=200):
    """Return map AND transparent rejection report; no hidden success count."""
    require(typ in TYPES,'type inconnu')
    rng=random.Random(seed)
    rejected=Counter()
    for k in range(1,limit+1):
        try:
            d=attempt(seed,typ,rng)
            validate(d)
            return d,dict(tentatives=k,rejets=dict(rejected))
        except ValidationError as exc:
            rejected[str(exc)]+=1
    raise RuntimeError(f'{typ} / {seed}: {dict(rejected)}')

def stats(d):
    urban=set().union(*(footprint(a) for a in d['ilots']+d['terrains'] if a.get('famille')!='campagne'))
    xs,ys=zip(*urban)
    main={edge(v['de'],v['a']) for v in d['voies'] if v['classe']=='route'}
    ordinary=[a for a in d['ilots'] if a['famille'] not in ('campagne','parc','gare') and a.get('lieu')!='mairie_place']
    built_cells=sum(a['l']*a['h'] for a in ordinary)
    fused_cells=sum(a['l']*a['h'] for a in ordinary if a['l']*a['h']>1)
    districts={q:sum(a['l']*a['h'] for a in d['ilots']+d['terrains'] if a.get('quartier')==q) for q in Q}
    factors={k:round(sum(bool(a[k]) for a in d['terrains'])/len(d['terrains']),4) for k in ('sur_route','angle','face_mairie','face_mer')}
    factors['distance_centre_moyenne']=round(sum(a['distance_centre'] for a in d['terrains'])/len(d['terrains']),2)
    factory_values=[a['valeur'] for a in d['terrains'] if a['usage'].startswith('usine')]
    return dict(part_fusion=round(fused_cells/built_cells,4),cases_quartiers=districts,facteurs=factors,ecart_usines=round(abs(factory_values[0]-factory_values[1]),2),graine=d['graine'],type=d['type'],batis=sum(a['famille']!='campagne' for a in d['ilots']),
                cases_urbaines=len(urban),campagne=sum(a['famille']=='campagne' for a in d['ilots']),
                concessions=sum(a['usage']=='concession' for a in d['terrains']),sorties=len(exits_of(main,*d['grille'])),
                vide_rectangle=round(100*(1-len(urban)/((max(xs)-min(xs)+1)*(max(ys)-min(ys)+1))),1),ponts=len(d['ponts']),voies=len(d['voies']))

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--type',choices=TYPES,default='littoral')
    parser.add_argument('--seed',type=int,default=7)
    parser.add_argument('--output',default='carte.json')
    args=parser.parse_args()
    d,report=generate(args.seed,args.type)
    Path(args.output).write_text(json.dumps(d,ensure_ascii=False,indent=2),encoding='utf8')
    print(stats(d),report)
