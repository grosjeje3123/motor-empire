#!/usr/bin/env python3
"""0.18a1 — tire des villes côtières candidates avec le générateur V5, les met au format 0.7 du jeu, et ne garde que celles
dont chaque quartier compte à 20 % près autant d'îlots que la ville d'origine : la quantité de chacun est tirée au sort.

    python3 tirer.py <dossier de sortie> <première graine> <dernière graine>

Chaque ville gardée est écrite deux fois : telle quelle (c<graine>a.json) et retournée (c<graine>b.json : le sud devient le
nord). Le tri se fait ensuite dans le jeu (controler.gd), puis choisir.py retient les plus différentes."""
import json, math, os, random, sys
ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, "..", "generateur_ville"))
import generateur_v5 as g

OFF = json.load(open(os.path.join(ICI, "..", "..", "ville", "cartes", "officielle.json"), encoding="utf-8"))
REF = g.stats(OFF)["cases_quartiers"]
ECART = 0.2
# terrains de concession par quartier : ceux de la ville d'origine, à un près selon le tirage
TERRAINS = {"centre": 4, "touristique": 3, "industriel": 3, "ouvrier": 3, "residentiel": 3, "bourgeois": 2}
USINES = ("usine_joueur", "usine_rival", "usine_rival_2")


def urbaines(d):
    return {p for a in d["ilots"] + d["terrains"] if a.get("famille") != "campagne" for p in g.footprint(a)}


def lisiere(a, urb):
    """Nombre de côtés de cases de la parcelle qui donnent sur la campagne."""
    pied = g.footprint(a)
    return sum(q not in urb for p in pied for q in g.neighbors(p) if q not in pied)


def troisieme_usine(d, rng):
    """Quatre îlots industriels d'une case, en carré et au bord de la ville, laissent la place à la troisième usine."""
    il = d["ilots"]
    urb = urbaines(d)
    at = {p: a for a in il if a.get("famille") != "campagne" for p in g.footprint(a)}
    cand = []
    for (x, y) in at:
        r = g.rect((x, y), 2, 2)
        sur = [at.get(p) for p in r]
        if any(z is None or z["quartier"] != "industriel" or z.get("lieu") for z in sur):
            continue
        if set().union(*(g.footprint(z) for z in sur)) != r:
            continue
        a = {"i": x, "j": y, "l": 2, "h": 2}
        bord = lisiere(a, urb)
        if bord >= 2:
            cand.append((x, y, bord, {z["id"] for z in sur}))
    if not cand:
        return False
    haut = max(c[2] for c in cand)
    x, y, _, ids = rng.choice([c for c in cand if c[2] >= haut - 1])
    d["ilots"] = [a for a in il if a["id"] not in ids]
    d["terrains"].append({"id": "t20", "i": x, "j": y, "l": 2, "h": 2, "quartier": "industriel", "usage": "usine_rival_2",
                          "desserte": "voie_ferree"})
    return True


def terrains(d, rng):
    """Ajoute (ou rend) des terrains de concession jusqu'au nombre tiré pour chaque quartier : 17 à 20 en tout."""
    while True:
        cible = {q: max(2, n + rng.choice((-1, 0, 0, 1, 1))) for q, n in TERRAINS.items()}
        if 17 <= sum(cible.values()) <= 20:
            break
    conc = {(a["i"], a["j"]) for a in d["terrains"] if a["usage"] == "concession"}
    n = {q: 0 for q in cible}
    for a in d["terrains"]:
        if a["usage"] == "concession":
            n[a["quartier"]] += 1
    libres = [k for k in range(1, 60) if "t%d" % k not in {a["id"] for a in d["terrains"]}]
    for q, c in cible.items():
        L = [a for a in d["ilots"] if a.get("quartier") == q and a["l"] * a["h"] == 1 and not a.get("lieu")
             and a["famille"] not in ("campagne", "parc", "gare")]
        rng.shuffle(L)
        for a in L:
            if n[q] >= c:
                break
            p = (a["i"], a["j"])
            if set(g.neighbors(p)) & conc:
                continue
            conc.add(p)
            n[q] += 1
            d["terrains"].append({"id": "t%d" % libres.pop(0), "i": p[0], "j": p[1], "l": 1, "h": 1, "quartier": q, "usage": "concession"})
            d["ilots"] = [b for b in d["ilots"] if b is not a]
    for q, c in cible.items():            # le générateur en a parfois mis plus : ils redeviennent des îlots
        L = [a for a in d["terrains"] if a["usage"] == "concession" and a["quartier"] == q]
        rng.shuffle(L)
        for a in L[:max(0, len(L) - c)]:
            d["terrains"] = [b for b in d["terrains"] if b is not a]
            d["ilots"].append({"id": "r" + a["id"], "i": a["i"], "j": a["j"], "l": 1, "h": 1, "quartier": q, "famille": FAMILLE.get(q, q),
                               "variante": 1, **({"sous_type": "depot"} if q == "industriel" else {})})
            n[q] -= 1
    return all(n[q] >= 2 for q in n)


def terrains_usine(d):
    """Trois champs de deux cases sur deux au bord des rues : les terrains où l'on pourra bâtir une autre usine (le jeu les
    choisit près des cités, vers la mer et près de la zone industrielle : Ville._choisir_terrains_usine)."""
    urb = urbaines(d)
    rural = {p: a for a in d["ilots"] if a.get("famille") == "campagne" for p in g.footprint(a)}
    zones = {}
    for a in d["ilots"] + d["terrains"]:
        if a.get("famille") != "campagne":
            for p in g.footprint(a):
                zones.setdefault(a["quartier"], []).append(p)
    centre = {q: (sum(p[0] for p in l) / len(l), sum(p[1] for p in l) / len(l)) for q, l in zones.items()}
    # les routes et les chemins qui traversent la campagne : une arête entre deux cases de campagne
    coupe = set()
    for v in d["voies"]:
        (x0, y0), (x1, y1) = v["de"], v["a"]
        if x0 == x1:
            cotes = [(x0 - 1, min(y0, y1)), (x0, min(y0, y1))]
        else:
            cotes = [(min(x0, x1), y0 - 1), (min(x0, x1), y0)]
        if not any(c in urb for c in cotes):
            coupe.update(cotes)
    # le circuit d'essai garde le grand champ de six cases le plus proche de la zone industrielle
    def dist(a, q):
        return math.hypot(a["i"] + a["l"] / 2 - centre[q][0], a["j"] + a["h"] / 2 - centre[q][1])
    grands = [a for a in d["ilots"] if a.get("sous_type") in ("champ", "pre") and a["l"] * a["h"] == 6
              and any(max(abs(p[0] - u[0]), abs(p[1] - u[1])) <= 2 for p in g.footprint(a) for u in urb)]
    reserve = set()
    for a in sorted(grands, key=lambda a: dist(a, "industriel"))[:2]:
        reserve |= g.footprint(a)
    num = 0
    for q in ("ouvrier", "touristique", "industriel"):
        best = None
        for (x, y) in rural:
            r = g.rect((x, y), 2, 2)
            if any(p not in rural or p in reserve or p in coupe or rural[p]["sous_type"] not in ("champ", "pre") for p in r):
                continue
            bord = sum(n in urb for p in r for n in g.neighbors(p))
            if bord < 1:
                continue
            sc = dist({"i": x, "j": y, "l": 2, "h": 2}, q) - 0.4 * bord
            if best is None or sc < best[0]:
                best = (sc, r, (x, y))
        if best is None:
            return False
        r = best[1]
        touches = {rural[p]["id"]: rural[p] for p in r}
        d["ilots"] = [a for a in d["ilots"] if a["id"] not in touches]
        reste = {p: a["sous_type"] for a in touches.values() for p in g.footprint(a) if p not in r}
        nouveaux = [(best[2], 2, 2, "champ" if q != "touristique" else "pre")]
        while reste:
            p0 = min(reste)
            for l, h in ((2, 3), (3, 2), (2, 2), (1, 2), (2, 1), (1, 1)):
                c = g.rect(p0, l, h)
                if all(reste.get(z) == reste[p0] for z in c):
                    break
            nouveaux.append((p0, l, h, reste[p0]))
            for z in c:
                del reste[z]
        for (x, y), l, h, sous in nouveaux:
            num += 1
            a = {"id": "u%d" % num, "i": x, "j": y, "l": l, "h": h, "famille": "campagne", "sous_type": sous, "parcelle": "pu%d" % num}
            d["ilots"].append(a)
            for z in g.footprint(a):
                rural[z] = a
        reserve |= r
    return True


def valeurs(d, parcelles=None):
    """Facteurs et valeur des terrains (g.value), avec les mêmes règles que la ville d'origine."""
    roads, main = set(), set()
    for v in d["voies"]:
        e = g.edge(tuple(v["de"]), tuple(v["a"]))
        roads.add(e)
        if v["classe"] == "route":
            main.add(e)
    mer = [e for e in d["eau"] if e.get("type") == "mer"]
    shore = math.floor(min(x for x, y in mer[0]["trace"])) if mer else 10 ** 6
    zones = {}
    for a in d["ilots"] + d["terrains"]:
        if a.get("famille") != "campagne":
            for p in g.footprint(a):
                zones.setdefault(a["quartier"], set()).add(p)
    m = next(a for a in d["ilots"] if a.get("lieu") == "mairie_place")
    out = {}
    for t in parcelles if parcelles is not None else d["terrains"]:
        f = g.terrain_factors(t, roads, main, m, shore, zones)
        out[t["id"]] = dict(f, valeur=g.value(f, t.get("desserte")))
    return out


def retourner(d):
    H = d["grille"][1]
    d = json.loads(json.dumps(d))
    for a in d["ilots"] + d["terrains"]:
        a["j"] = H - a["j"] - a["h"]
    for v in d["voies"]:
        for k in ("de", "a"):
            v[k][1] = H - v[k][1]
        if v["de"] > v["a"]:
            v["de"], v["a"] = v["a"], v["de"]
    for e in d["eau"]:
        e["trace"] = [[x, H - y] for x, y in e["trace"]][::-1]
    for p in d["ponts"]:
        p[1] = H - p[1]
    return d


FAMILLE = {"residentiel": "pavillons"}
CALMES = ("bourgeois", "touristique", "residentiel", "centre")


def doser(d, rng):
    """Donne à chaque quartier la quantité d'îlots tirée pour cette ville, à 20 % près de celle de la ville d'origine : aux
    limites entre deux quartiers, des îlots passent de l'un à l'autre. La ville garde sa forme et ses rues."""
    def compte():
        return g.stats(d)["cases_quartiers"]
    total = sum(compte().values())
    ref = sum(REF.values())
    for _ in range(4000):
        cible = {q: REF[q] * rng.uniform(1 - ECART + 0.01, 1 + ECART - 0.01) for q in REF}
        if abs(sum(cible.values()) - total) <= 2.5:
            break
    else:
        return False                      # une ville trop grande ou trop petite
    cible = {q: round(v) for q, v in cible.items()}
    for _ in range(400):
        c = compte()
        manque = sorted((q for q in REF if c[q] < cible[q]), key=lambda q: c[q] / cible[q])
        trop = [q for q in REF if c[q] > cible[q]]
        if not manque or not trop:
            break
        at = {p: a for a in d["ilots"] + d["terrains"] if a.get("famille") != "campagne" for p in g.footprint(a)}
        zones = {}
        for p, a in at.items():
            zones.setdefault(a["quartier"], set()).add(p)

        def candidats(de, vers):
            out = []
            for p in zones[de]:
                a = at[p]
                if a["l"] * a["h"] != 1 or a.get("usage") or a.get("lieu") or a.get("famille") in ("parc", "gare"):
                    continue
                vois = [at[n] for n in g.neighbors(p) if n in at]
                n = sum(v["quartier"] == vers for v in vois)
                if n == 0:
                    continue
                dur = [v for v in vois if v["quartier"] == "industriel"]
                if vers in CALMES and vers != "centre" and dur or vers == "industriel" and any(v["quartier"] in ("bourgeois", "touristique", "residentiel", "centre") for v in vois):
                    continue
                reste = zones[de] - {p}
                if not reste or not g_connexe(reste, zones[de]):
                    continue
                propres = sum(v["quartier"] == de for v in vois)
                out.append((n - propres + rng.random() * 0.9, p))
            return out
        fait = False
        for vers in manque:
            # le chemin le plus court d'un quartier trop grand jusqu'à celui-ci, de voisin en voisin
            pere, file = {vers: None}, [vers]
            bout = None
            while file and bout is None:
                q = file.pop(0)
                for de in sorted(REF, key=lambda x: -c[x] / cible[x]):
                    if de not in pere and candidats(de, q):
                        pere[de] = q
                        file.append(de)
                        if de in trop:
                            bout = de
                            break
            if bout is None:
                continue
            de = bout
            while pere[de] is not None:
                l = candidats(de, pere[de])
                if not l:
                    break
                a = at[max(l)[1]]
                nouveau = pere[de]
                a["quartier"] = nouveau
                a["famille"] = FAMILLE.get(nouveau, nouveau)
                a.pop("sous_type", None)
                a["variante"] = rng.choice((1, 2))
                if nouveau == "industriel":
                    a["variante"] = 1
                    pris = {at[n].get("sous_type") for n in g.neighbors(max(l)[1]) if n in at}
                    a["sous_type"] = next(x for x in ("atelier", "entrepot", "depot") if x not in pris or x == "depot")
                fait = True
                de = nouveau
            if fait:
                break
        if not fait:
            break
    c = compte()
    return all(abs(c[q] / REF[q] - 1) <= ECART + 1e-9 for q in REF)


def g_connexe(reste, avant):
    """Le quartier privé d'une case ne se coupe pas en plus de morceaux qu'avant."""
    def morceaux(z):
        z, n = set(z), 0
        while z:
            n += 1
            pile = [z.pop()]
            while pile:
                for v in g.neighbors(pile.pop()):
                    if v in z:
                        z.discard(v)
                        pile.append(v)
        return n
    return morceaux(reste) <= morceaux(avant)


def degager_gare(d):
    """La voie ferrée sort de la gare vers l'est ou l'ouest : il lui faut la campagne au bout. Une gare enclavée change de place
    avec ce qui la sépare du bord de la ville (usines comprises), sans toucher aux rues."""
    s = next(a for a in d["ilots"] if a.get("famille") == "gare")
    at = {p: a for a in d["ilots"] + d["terrains"] if a.get("famille") != "campagne" for p in g.footprint(a)}
    rangs = range(s["j"], s["j"] + s["h"])
    W = d["grille"][0]
    if any(all((x, y) not in at for x in cote for y in rangs) for cote in (range(0, s["i"]), range(s["i"] + s["l"], W))):
        return True
    for sens in (-1, 1):
        x = s["i"] - 1 if sens < 0 else s["i"] + s["l"]
        cote = []
        while 0 <= x < W and any((x, y) in at for y in rangs):
            cote.append(x)
            x += sens
        au_dela = range(0, x + 1) if sens < 0 else range(x, W)
        if len(cote) > 5 or not all((c, y) in at for c in cote for y in rangs) or any((c, y) in at for c in au_dela for y in rangs):
            continue
        touches = {at[(c, y)]["id"]: at[(c, y)] for c in cote for y in rangs}
        if any(not (a["j"] in rangs and a["j"] + a["h"] - 1 in rangs and a["i"] in cote and a["i"] + a["l"] - 1 in cote) or a.get("lieu") for a in touches.values()):
            continue
        for a in touches.values():
            a["i"] -= sens * s["l"]
        s["i"] += sens * len(cote)
        urb = urbaines(d)
        if all(lisiere(a, urb) >= 2 for a in d["terrains"] if a["usage"] in USINES):
            return True
        for a in touches.values():        # une usine se retrouverait enfermée : on remet tout en place
            a["i"] += sens * s["l"]
        s["i"] -= sens * len(cote)
    # sinon, elle échange sa place avec quatre îlots ordinaires du bord de la ville, au plus près
    cand = []
    for (x, y) in at:
        r = g.rect((x, y), 2, 2)
        sur = {at[p]["id"]: at[p] for p in r if p in at}
        if any(p not in at for p in r) or set().union(*(g.footprint(a) for a in sur.values())) != r:
            continue
        if any(a.get("usage") or a.get("lieu") or a.get("quartier") not in ("industriel", "ouvrier") or a["famille"] in ("gare", "parc") for a in sur.values()):
            continue
        if not any(all((c, v) not in at for c in cote for v in (y, y + 1)) for cote in (range(0, x), range(x + 2, W))):
            continue
        cand.append((math.hypot(x - s["i"], y - s["j"]), x, y, set(sur)))
    if not cand:
        return False
    _, x, y, ids = min(cand, key=lambda c: c[:3])
    d["ilots"] = [a for a in d["ilots"] if a["id"] not in ids]
    genres = ("atelier", "entrepot", "depot", "atelier")
    for k, (dx, dy) in enumerate(((0, 0), (1, 0), (0, 1), (1, 1))):
        d["ilots"].append({"id": "g%d" % k, "i": s["i"] + dx, "j": s["j"] + dy, "l": 1, "h": 1, "quartier": "industriel", "famille": "industriel",
                           "variante": 1, "sous_type": genres[k]})
    s["i"], s["j"] = x, y
    return True


def rive_sud(d, rng):
    """Ville de rivière : l'autre rive n'a que des villas ; un lotissement de pavillons y prend la place des plus éloignées du pont."""
    c = g.stats(d)["cases_quartiers"]
    trop = c["bourgeois"] + c["touristique"] - round((REF["bourgeois"] + REF["touristique"]) * rng.uniform(0.86, 1.1))
    if trop < 3:
        return True
    at = {(a["i"], a["j"]): a for a in d["ilots"] if a.get("quartier") == "bourgeois" and a["l"] * a["h"] == 1 and not a.get("lieu") and a["famille"] == "bourgeois"}
    autres = [p for a in d["ilots"] + d["terrains"] if a.get("quartier") == "touristique" for p in g.footprint(a)]
    if not at or not autres:
        return False
    loin = lambda p: min(math.hypot(p[0] - q[0], p[1] - q[1]) for q in autres)
    pris = [max(sorted(at), key=loin)]
    while len(pris) < trop:
        bord = sorted({n for p in pris for n in g.neighbors(p) if n in at and n not in pris}, key=lambda n: (-sum(m in pris for m in g.neighbors(n)), -loin(n)))
        if not bord:
            break
        pris.append(bord[0])
    for p in pris:
        at[p]["quartier"], at[p]["famille"], at[p]["variante"] = "residentiel", "pavillons", rng.choice((1, 2))
    return True


def ville(graine, type_="littoral"):
    try:
        d, _ = g.generate(graine, type_)
    except RuntimeError:
        return None
    rng = random.Random("ville:%s:%d" % (type_, graine))
    if type_ != "littoral" and not degager_gare(d) or type_ == "riviere" and not rive_sud(d, rng):
        return None
    base = d
    for _ in range(6):                    # le dosage tire au sort : quelques essais par ville
        d = json.loads(json.dumps(base))
        if doser(d, rng) and troisieme_usine(d, rng) and terrains(d, rng) and terrains_usine(d):
            break
    else:
        return None
    urb = urbaines(d)
    if any(lisiere(a, urb) < 2 for a in d["terrains"] if a["usage"] in USINES):
        return None                       # les usines toujours en périphérie
    v = valeurs(d)
    for t in d["terrains"]:
        t.update(v[t["id"]])
    d["version_jeu"] = "0.7"
    if type_ != "littoral":
        d["reserve"] = 2                  # 0.18a2 : banque et équipements toujours posés (Ville._choisir_lieux)
    return d


if __name__ == "__main__":
    out, a, b = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    type_ = sys.argv[4] if len(sys.argv) > 4 else "littoral"
    os.makedirs(out, exist_ok=True)
    n = 0
    for s in range(a, b + 1):
        d = ville(s, type_)
        if d is None:
            continue
        n += 1
        for suffixe, x in (("a", d), ("b", retourner(d))):
            json.dump(x, open(os.path.join(out, "%s%d%s.json" % (type_[0], s, suffixe)), "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
    print("%d villes gardées sur %d" % (n, b - a + 1))
