"""Carte officielle 0.7 : troisième usine (Adler) et trois terrains de concession de plus.

Part de la carte gelée 0.6 (graine 7, littoral) et remplace quelques îlots par des terrains.
Les facteurs et la valeur des nouveaux terrains sont calculés par les fonctions du générateur V5,
comme pour les terrains d'origine.

    python3 -I outils/carte_07.py outils/officielle_06.json ville/cartes/officielle.json
"""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "generateur_ville"))
import generateur_v5 as g  # noqa: E402

# îlot retiré -> terrain qui le remplace
CONCESSIONS = [  # (id de l'îlot remplacé, id du terrain)
    ("i47", "t17"),   # centre, en face de la mairie (côté est)
    ("i73", "t18"),   # centre, côté quartier bourgeois
    ("i38", "t19"),   # industriel, à côté de la gare
]
USINE = {"id": "t20", "remplace": ["i22", "i23", "i26", "i27"], "desserte": "voie_ferree",
         "usage": "usine_rival_2"}


def main(src, dst):
    d = json.loads(Path(src).read_text())
    par_id = {a["id"]: a for a in d["ilots"]}
    nouveaux = []
    for iid, tid in CONCESSIONS:
        a = par_id[iid]
        assert (a["l"], a["h"]) == (1, 1), iid
        nouveaux.append({"id": tid, "i": a["i"], "j": a["j"], "l": 1, "h": 1, "quartier": a["quartier"],
                         "usage": "concession"})
    cases = [par_id[k] for k in USINE["remplace"]]
    i0, j0 = min(a["i"] for a in cases), min(a["j"] for a in cases)
    assert {(a["i"] - i0, a["j"] - j0) for a in cases} == {(0, 0), (1, 0), (0, 1), (1, 1)}
    assert all(a["quartier"] == "industriel" for a in cases)
    nouveaux.append({"id": USINE["id"], "i": i0, "j": j0, "l": 2, "h": 2, "quartier": "industriel",
                     "usage": USINE["usage"], "desserte": USINE["desserte"]})
    retires = {k for k, _ in CONCESSIONS} | set(USINE["remplace"])
    d["ilots"] = [a for a in d["ilots"] if a["id"] not in retires]

    # mêmes entrées que generateur_v5.validate
    roads, main_ = set(), set()
    for v in d["voies"]:
        e = g.edge(tuple(v["de"]), tuple(v["a"]))
        roads.add(e)
        if v["classe"] == "route":
            main_.add(e)
    shore = math.floor(min(x for x, y in d["eau"][0]["trace"])) if d["type"] == "littoral" else None
    zones = {}
    for a in d["ilots"] + d["terrains"] + nouveaux:
        if a.get("famille") == "campagne":
            continue
        for p in g.footprint(a):
            zones.setdefault(a["quartier"], set()).add(p)
    mairie = next(a for a in d["ilots"] if a.get("lieu") == "mairie_place")
    ordre = ["id", "i", "j", "l", "h", "quartier", "usage", "desserte", "sur_route", "angle", "face_mairie",
             "face_mer", "distance_centre", "valeur"]
    for t in nouveaux:
        f = g.terrain_factors(t, roads, main_, mairie, shore, zones)
        t.update(f, valeur=g.value(f, t.get("desserte")))
        d["terrains"].append({k: t[k] for k in ordre if k in t})

    # contrôles : pas de recouvrement, concessions jamais adjacentes, facteurs cohérents
    occupe = {}
    for a in d["ilots"] + d["terrains"]:
        for p in g.footprint(a):
            assert p not in occupe, (a["id"], occupe.get(p))
            occupe[p] = a["id"]
    conc = set().union(*(g.footprint(a) for a in d["terrains"] if a["usage"] == "concession"))
    for p in conc:
        assert not set(g.neighbors(p)) & conc, ("concessions adjacentes", p)
    for a in d["terrains"]:
        f = g.terrain_factors(a, roads, main_, mairie, shore, zones)
        assert all(a.get(k) == v for k, v in f.items()), a["id"]
        assert a["valeur"] == g.value(f, a.get("desserte")), a["id"]
    d["version_jeu"] = "0.7"
    Path(dst).write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n")
    for t in d["terrains"][-4:]:
        print(t)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
