#!/usr/bin/env python3
"""0.18a1 — retient les villes les plus différentes parmi les candidates contrôlées, les nomme et les pose dans le jeu.

    python3 choisir.py <dossier des candidates> <rapport.json> <préfixe> <nombre>

Écrit ville/cartes/<préfixe>_NN.json et met à jour ville/cartes/index.json : pour chaque ville, son nom, son paysage, la part
d'îlots de chaque quartier par rapport à la ville d'origine (les acheteurs suivent) et les îlots qu'on peut racheter."""
import json, os, sys
ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
import tirer
from tirer import g

CARTES = os.path.join(ICI, "..", "..", "ville", "cartes")
NOMS = {
    "cote": ["Port-Hardelin", "Saint-Wandry-sur-Mer", "Boisfleury-Plage", "Nordhove", "Ambrecourt-sur-Mer", "Valcornet", "Merlimbourg", "Les Hautes-Dunes",
             "Port-Audrille", "Sainte-Aldève", "Wissemer", "Granvelin", "Malesherque", "Fort-Lambert", "Rochelune-Plage", "Zuydmer",
             "Cap-Marenne", "Saint-Gérolphe", "Blankerque", "Tourvelle-sur-Mer"],
    "riviere": ["Pont-Escaudin", "Saint-Amandin-sur-Lisse", "Marquelette", "Les Deux-Rives", "Haubervin", "Wasquebourg", "Pont-de-Sensée", "Aubrelicourt",
                "Quesnoy-les-Quais", "Vermandelle"],
    "interieur": ["Valmoncel", "Saint-Éloi-les-Bains", "Bruyenne", "Haultcœur", "Montargueil", "Fontenelle-les-Eaux", "Orchimbert", "Cassenoy",
                  "Bellerive-les-Thermes", "Maubrais"],
}


def grille(d):
    m = {}
    for a in d["ilots"] + d["terrains"]:
        if a.get("famille") == "campagne":
            continue
        k = a.get("usage") or a.get("lieu") or a["quartier"]
        for p in g.footprint(a):
            m[p] = k
    return m


def ecart(a, b):
    """Part des cases qui changent d'une ville à l'autre ; un terrain ou une usine déplacés comptent double."""
    s = 0
    for p in set(a) | set(b):
        if a.get(p) != b.get(p):
            s += 2 if "usine" in str(a.get(p)) + str(b.get(p)) or "concession" in (a.get(p), b.get(p)) else 1
    return s


def tailles(a, b):
    return sum(abs(a[q] - (b[q] if b else 1.0)) for q in a)


def bonne(r, prefixe):
    if "illisible" in r or len(r["sites"]) < 3 or not (r["circuit"] and r["place"] and r["eglise"] and r["mine"] and r["cimetiere"]):
        return False
    if r["lieux"] < 8 or r["equip"] < 10 or r["rail"] < 2 or r["routes"] < 1 or len(r["rachetables"]) < (50 if prefixe != "interieur" else 45):
        return False
    if prefixe != "cote":                 # 0.18a2 : sans mer, il faut un champ de foire, une grande rue pour les cortèges, une banque
        return r["banque"] and r["foire"] >= 3 and any(x[2] >= 6 for x in r["fete"]) and r["hotels"] >= 1
    return r["digues"] >= 8


def fiche(d, rachetables):
    c = g.stats(d)["cases_quartiers"]
    par_id = {a["id"]: a for a in d["ilots"]}
    v = tirer.valeurs(d, [dict(par_id[i], usage="concession") for i in rachetables])
    ilots = {}
    for i in rachetables:
        f, a = v[i], par_id[i]
        ilots[i] = [a["i"], a["j"], a["quartier"], f["valeur"], int(f["face_mairie"]), int(f["face_mer"]), int(f["angle"]), int(f["sur_route"]), f["distance_centre"]]
    return {"parts": {q: round(c[q] / tirer.REF[q], 3) for q in tirer.REF}, "rachetables": ilots}


def main():
    dossier, rapport, prefixe, combien = sys.argv[1], json.load(open(sys.argv[2])), sys.argv[3], int(sys.argv[4])
    villes = {}
    for f, r in rapport.items():
        if f != "officielle.json" and bonne(r, prefixe):
            villes[f] = json.load(open(os.path.join(dossier, f), encoding="utf-8"))
    print("%d candidates conformes sur %d" % (len(villes), len(rapport)))
    gr = {f: grille(d) for f, d in villes.items()}
    depart = grille(tirer.OFF)
    parts = {f: {q: n / tirer.REF[q] for q, n in g.stats(d)["cases_quartiers"].items()} for f, d in villes.items()}
    choisies = []
    prises = set()
    while len(choisies) < combien:
        # une ville sur deux est retournée ; jamais deux fois la même graine
        sens = "ab"[(len(choisies) + 1) % 2]
        reste = [f for f in villes if f[1:-6] not in prises and f[-6] == sens]
        if not reste:
            break
        # différentes par la disposition, et par la taille des quartiers (10 % d'écart sur un quartier comptent dix cases)
        f = max(sorted(reste), key=lambda f: min([ecart(gr[f], depart) * 0.8 + 100 * tailles(parts[f], None)]
                                                 + [ecart(gr[f], gr[x]) + 100 * tailles(parts[f], parts[x]) for x in choisies]))
        choisies.append(f)
        prises.add(f[1:-6])
    chemin = os.path.join(CARTES, "index.json")
    index = json.load(open(chemin, encoding="utf-8")) if os.path.exists(chemin) else {"villes": {}}
    if "officielle.json" in rapport:
        index["villes"]["officielle"] = dict({"nom": "La ville d'origine", "paysage": "cote", "fichier": "officielle.json"},
                                             **fiche(tirer.OFF, rapport["officielle.json"]["rachetables"]))
    for k in [k for k in index["villes"] if k.startswith(prefixe + "_")]:
        del index["villes"][k]
    for f in os.listdir(CARTES):
        if f.startswith(prefixe + "_") and len(f) == len(prefixe) + 8:      # riviere_7.json et interieur_7.json : des exemples du générateur
            os.remove(os.path.join(CARTES, f))
    for n, f in enumerate(choisies):
        d = villes[f]
        cle = "%s_%02d" % (prefixe, n + 1)
        json.dump(d, open(os.path.join(CARTES, cle + ".json"), "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
        index["villes"][cle] = dict({"nom": NOMS[prefixe][n], "paysage": prefixe, "fichier": cle + ".json", "graine": f[:-5]},
                                    **fiche(d, rapport[f]["rachetables"]))
        print(cle, NOMS[prefixe][n], f, index["villes"][cle]["parts"], len(rapport[f]["rachetables"]))
    json.dump(index, open(chemin, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"), sort_keys=False)
    e = [ecart(gr[a], gr[b]) for i, a in enumerate(choisies) for b in choisies[:i]]
    print("écart entre deux villes : %d au moins, %d en moyenne ; avec la ville d'origine : %d au moins" % (min(e), sum(e) / len(e), min(ecart(gr[f], depart) for f in choisies)))


if __name__ == "__main__":
    main()
