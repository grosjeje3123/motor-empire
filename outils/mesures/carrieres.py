#!/usr/bin/env python3
"""0.16a1 : dépouille tests/diag_carrieres.gd.   python3 -I outils/mesures/carrieres.py <journal>..."""
import json, sys, collections, statistics as st
L = [json.loads(l[5:]) for f in sys.argv[1:] for l in open(f) if l.startswith('CARR ')]
n = len(L)
def tri(d): return [k for k, v in sorted(d.items(), key=lambda x: -x[1]) if v >= 0]
garde = remonte = 0; ch = []; vivants = []; rang = collections.defaultdict(list); chef = collections.Counter(); faill = collections.Counter(); avance = []; seul = []; tenus = []
for d in L:
    a = d['ans']; r55, fin = tri(a[5 if len(a) > 5 else -1]), tri(a[-1])
    garde += r55[0] == fin[0]; remonte += r55[-1] == fin[0] and len(r55) > 1
    m = [tri(x)[0] for x in a[1:]]
    # un changement compte si le nouveau premier le reste deux ans
    c = 0; cur = m[0]
    for i in range(1, len(m)):
        if m[i] != cur and (i + 1 >= len(m) or m[i + 1] == m[i]): c += 1; cur = m[i]
    ch.append(c); vivants.append(len(fin)); chef[fin[0]] += 1; seul.append(d['seul'])
    rang[d['corps']].append(fin.index('Minerva') + 1 if 'Minerva' in fin else 9)
    v = [a[-1][k] for k in fin]; avance.append(v[0] / max(1, v[1]) if len(v) > 1 else 9)
    for k, x in a[-1].items():
        if x < 0: faill[k] += 1
p = lambda x: '%d %%' % round(100 * x / n)
print(n, 'carrières')
print('premier fin 1955, premier à la fin   ', p(garde), '  (cible 40–60)')
print('dernier fin 1955, premier à la fin   ', p(remonte), '  (cible 10–20)')
print('changements durables de premier      ', round(st.mean(ch), 1), dict(sorted(collections.Counter(ch).items())), '(cible 2 à 5)')
print('constructeurs en vie à la fin        ', round(st.mean(vivants), 1), dict(sorted(collections.Counter(vivants).items())), '(cible 3 à 5)')
print('avance du premier sur le deuxième    ', 'médiane ×%.2f' % st.median(avance))
print('trimestres seul sur sa carrosserie   ', 'médiane', st.median(seul), 'max', max(seul))
print('premier à la fin                     ', dict(chef)); print('faillites                            ', dict(faill))
for k, v in rang.items(): print('  ouverture %-11s rang moyen %.1f  premier %d/%d' % (k, st.mean(v), v.count(1), len(v)))
print('temps par carrière', round(st.mean(d['ms'] for d in L) / 1000), 's')
