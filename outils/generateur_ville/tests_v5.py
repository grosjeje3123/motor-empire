"""Batch tests on serialized maps and independent corruption checks."""
import argparse
import copy
import hashlib
import json
import statistics
import time
from collections import Counter
from pathlib import Path
from generateur_v5 import generate, validate, stats, TYPES, footprint, ValidationError, neighbors, boundary, edge, internal


def urban(d):
    return [a for a in d['ilots'] if a['famille']!='campagne']


def rural(d):
    return [a for a in d['ilots'] if a['famille']=='campagne']


def mutate(d,name):
    d=copy.deepcopy(d)
    u=urban(d)
    t=d['terrains']
    if name=='famille inconnue':
        u[0]['famille']='inconnue'
    elif name=='famille incompatible':
        next(a for a in u if a['quartier']=='ouvrier')['famille']='bourgeois'
    elif name=='valeur négative':
        t[0]['valeur']=-1
    elif name=='trou campagne':
        d['ilots'].remove(rural(d)[0])
    elif name=='sortie coupée':
        d['voies'].remove(next(v for v in d['voies'] if v['classe']=='route' and any(x==0 for x,y in (v['de'],v['a']))))
    elif name=='superposition':
        u[1]['i'],u[1]['j']=u[0]['i'],u[0]['j']
    elif name=='hors grille':
        u[0]['i']=-1
    elif name=='variante invalide':
        u[0]['variante']=4
    elif name=='variantes voisines':
        index={p:a for a in u for p in footprint(a)}
        a,b=next((a,index[n]) for p,a in index.items() for n in neighbors(p) if n in index and a is not index[n] and a['famille']==index[n]['famille'])
        b['variante']=a['variante']
    elif name=='usine absente':
        t.pop(0)
    elif name=='concession absente':
        q=Counter(a['quartier'] for a in t if a['usage']=='concession')
        t.remove(next(a for a in t if a['usage']=='concession' and q[a['quartier']]==2))
    elif name=='usine mauvais quartier':
        t[0]['quartier']='centre'
    elif name=='mairie absente':
        next(a for a in u if a.get('lieu')=='mairie_place').pop('lieu')
    elif name=='sous-type inconnu':
        rural(d)[0]['sous_type']='inconnu'
    elif name=='quartier inconnu':
        u[0]['quartier']='inconnu'
    elif name=='classe inconnue':
        d['voies'][0]['classe']='autoroute'
    elif name=='facteur altéré':
        t[0]['face_mer']=not t[0]['face_mer']
    elif name=='pont retiré':
        d['ponts'].pop()
    elif name=='îlot eau':
        u[0]['i']=d['grille'][0]-1
    elif name=='carte vide':
        d['ilots']=[]
        d['terrains']=[]
    elif name=='ferme sans desserte':
        roads={edge(v['de'],v['a']) for v in d['voies']}
        next(a for a in rural(d) if not boundary(a)&roads)['sous_type']='ferme'
    elif name=='id dupliqué':
        u[1]['id']=u[0]['id']
    elif name=='voie dans parcelle':
        a=next(a for a in u if internal(a))
        x,y=next(iter(internal(a)))
        d['voies'].append(dict(de=list(x),a=list(y),classe='rue'))
    elif name=='rue entre voisins supprimée':
        idx={p:a for a in u+t for p in footprint(a)}
        shared=set()
        for (x,y),a in idx.items():
            for X,Y in ((x+1,y),(x,y+1)):
                b=idx.get((X,Y))
                if b is not None and a is not b:
                    shared.add(edge((X,y),(X,y+1)) if X!=x else edge((x,Y),(x+1,Y)))
        d['voies'].remove(next(v for v in d['voies'] if v['classe']=='rue' and edge(v['de'],v['a']) in shared))
    elif name=='sous-type industriel invalide':
        next(a for a in u if a['famille']=='industriel')['sous_type']='inconnu'
    elif name=='sous-types industriels identiques':
        idx={p:a for a in u if a['famille']=='industriel' for p in footprint(a)}
        a,b=next((a,idx[n]) for p,a in idx.items() for n in neighbors(p) if n in idx and a is not idx[n])
        b['sous_type']=a['sous_type']
    elif name=='gare absente':
        next(a for a in u if a.get('lieu')=='gare_marchandises').pop('lieu')
    elif name=='dessertes identiques':
        t[1]['desserte']=t[0]['desserte']
    elif name=='angle falsifié':
        t[0]['angle']=not t[0]['angle']
    else:
        raise ValueError(name)
    return d


NAMES=['famille inconnue','famille incompatible','valeur négative','trou campagne','sortie coupée','superposition','hors grille','variante invalide','variantes voisines','usine absente','concession absente','usine mauvais quartier','mairie absente','sous-type inconnu','quartier inconnu','classe inconnue','facteur altéré','carte vide','ferme sans desserte','id dupliqué','voie dans parcelle','rue entre voisins supprimée','sous-type industriel invalide','sous-types industriels identiques','gare absente','dessertes identiques','angle falsifié']


def mutation_suite():
    results=[]
    for typ in TYPES:
        for seed in (7,17,42):
            d,_=generate(seed,typ)
            names=NAMES+(['pont retiré'] if typ=='riviere' else ['îlot eau'] if typ=='littoral' else [])
            for name in names:
                broken=mutate(d,name)
                try:
                    validate(broken)
                    results.append(dict(type=typ,graine=seed,mutation=name,detectee=False))
                except ValidationError as e:
                    results.append(dict(type=typ,graine=seed,mutation=name,detectee=True,raison=str(e)))
            d['extension_future']='acceptée'
            validate(d)
    return results


def batch(n):
    rows=[]
    for typ in TYPES:
        seeds=list(range(n))+[-1,10**6,2**31-1,123456789,2**63+42]
        for seed in seeds:
            start=time.perf_counter()
            try:
                d,report=generate(seed,typ)
                text=json.dumps(d,sort_keys=True,ensure_ascii=False)
                validate(json.loads(text))
                elapsed=time.perf_counter()-start
                shape=set().union(*(footprint(a) for a in urban(d)+d['terrains']))
                x0=min(x for x,y in shape)
                y0=min(y for x,y in shape)
                signature=hashlib.sha256(str(sorted((x-x0,y-y0) for x,y in shape)).encode()).hexdigest()
                if seed in (7,17,42,-1):
                    again,_=generate(seed,typ)
                    if json.dumps(again,sort_keys=True,ensure_ascii=False)!=text:
                        raise RuntimeError('non reproductible')
                rows.append(dict(**stats(d),**report,ms=round(elapsed*1000,2),contour=signature,ok=True))
            except Exception as e:
                rows.append(dict(type=typ,graine=seed,ok=False,erreur=str(e)))
        ok=[r for r in rows if r['type']==typ and r['ok']]
        print(typ,len(ok),'/',len(seeds),'essais moyen',round(statistics.mean(r['tentatives'] for r in ok),3),'max',max(r['tentatives'] for r in ok),flush=True)
    return rows

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--graines',type=int,default=300)
    p.add_argument('--mutations-seules',action='store_true')
    p.add_argument('--output',default='resultats_tests.json')
    a=p.parse_args()
    muts=mutation_suite()
    rows=[] if a.mutations_seules else batch(a.graines)
    summary={}
    for typ in TYPES:
        ok=[r for r in rows if r['type']==typ and r['ok']]
        if not ok:
            continue
        summary[typ]=dict(n=len(ok),premier_essai=sum(r['tentatives']==1 for r in ok)/len(ok),tentatives_moyennes=statistics.mean(r['tentatives'] for r in ok),tentatives_max=max(r['tentatives'] for r in ok),part_fusion_moyenne=statistics.mean(r['part_fusion'] for r in ok),part_fusion_max=max(r['part_fusion'] for r in ok),cases_quartiers={q:dict(min=min(r['cases_quartiers'][q] for r in ok),moyenne=statistics.mean(r['cases_quartiers'][q] for r in ok),max=max(r['cases_quartiers'][q] for r in ok)) for q in ok[0]['cases_quartiers']},facteurs_moyens={k:statistics.mean(r['facteurs'][k] for r in ok) for k in ok[0]['facteurs']},ecart_usines_min=min(r['ecart_usines'] for r in ok),ms_moyen=statistics.mean(r['ms'] for r in ok))
    out=dict(cartes=rows,mutations=muts,synthese=summary,mode_optimise=not __debug__)
    Path(a.output).write_text(json.dumps(out,ensure_ascii=False,indent=2),encoding='utf8')
    missed=[m for m in muts if not m['detectee']]
    print('mutations:',len(muts)-len(missed),'/',len(muts),'non détectées:',missed,flush=True)
    if missed or any(not r['ok'] for r in rows):
        raise SystemExit(1)
