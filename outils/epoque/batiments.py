"""Les bâtiments de l'évolution temporelle (0.14a3) : quatre planches de GPT dans outils/epoque/planches.
- immeubles_a.png, immeubles_b.png : les immeubles neufs de la décennie (Reconstruction, logements sociaux, barre,
  pavillon moderne, groupe scolaire), deux tirages de la même planche ;
- commerces.png : les commerces nouveaux (radio-télévision, cinéma, libre-service, station-service, poste, café) ;
- avant_apres.png : quatre commerces en 1950 (rangée du haut) et les mêmes en 1960 (rangée du bas).
Pour chaque bâtiment : détourage, mesure automatique du coin avant et des deux lignes de sol (droites ajustées sur le
bas de la silhouette), puis redressement en deux pièces de part et d'autre de l'arête du coin — chaque face ramenée
à la pente de la ville (0,63), la face de droite élargie quand GPT l'a dessinée trop de face (comme
outils/batiments/equipements/redresser.py). L'image est mise à l'échelle des immeubles du centre (78 pixels par
niveau). Les paires avant/après reçoivent exactement la même transformation, mesurée sur l'état de 1950 : même
emprise, le jeu passe d'une image à l'autre.
Écrit assets/batiments/<nom>.png et affiche les entrées de ville.gd (ancre, largeur gauche, largeur droite).
    python3 -I outils/epoque/batiments.py /tmp/controle
"""
import json
import os
import sys
import cv2
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.join(ICI, "..", "..")
controle = sys.argv[1] if len(sys.argv) > 1 else "/tmp"
K = 0.63
NIVEAU = 78.0          # pixels par niveau dans les images du centre-ville

# planche, colonnes, rangées, [nom, niveaux (du sol au haut de la silhouette à la colonne du coin), corrections à la
# main : coin, pentes « sa » et « sb », élargissement « fd » de la face droite, et pour un toit plat (« plat ») la
# hauteur « h » de l'arête du coin dans la planche et l'échelle « e »]
PLANCHES = [
    ("immeubles_a", 3, 2, [("centre_r1", 4.5, {}), ("recon_angle", 4.3, {}), ("centre_r2", 0, {"plat": True, "fd": 1.25, "h": 398, "e": 0.75}),
                           ("centre_r3", 0, {"plat": True, "fd": 1.5, "h": 398, "e": 0.85}), ("pavillon_moderne", 0, {"plat": True, "h": 112, "e": 0.55}),
                           ("equip_groupe_scolaire", 2.3, {})]),
    ("immeubles_b", 3, 2, [("centre_r4", 4.5, {}), ("recon_angle_b", 0, {"plat": True, "h": 316, "e": 0.80}), ("centre_r5", 0, {"plat": True, "fd": 1.25, "h": 294, "e": 0.82}),
                           ("centre_r6", 0, {"plat": True, "fd": 1.4, "h": 294, "e": 0.95}), ("pavillon_pente", 1.25, {"coin": [687, 1101], "sa": 0.22, "sb": 0.50}),
                           ("groupe_scolaire_b", 2.3, {"coin": [1045, 1100], "sa": 0.24, "sb": 0.55})]),
    ("commerces", 3, 2, [("equip_radio", 3.2, {}), ("equip_cine", 3.6, {}), ("equip_libre_service", 0, {"plat": True, "h": 254, "e": 0.50}),
                         ("equip_station_moderne", 1.6, {"coin": [262, 1062], "sa": 0.20, "sb": 0.62}), ("equip_poste", 0, {"plat": True, "h": 350, "e": 0.60}),
                         ("equip_cafe_tabac", 3.2, {})]),
    # 0.15a1 : les planches de 1960–1975. Toit plat sans « h » : l'arête du coin est déduite de la silhouette (une
    # boîte : hauteur à la colonne du coin moins min(gauche, droite) × (sa + sb)). « emprise » : l'image prend
    # exactement l'emprise au sol d'un bâtiment déjà sorti (le même commerce, redessiné pour 1975).
    ("immeubles_70_b", 3, 2, [("centre_m1", 0, {"plat": True, "taille": 1.25}), ("centre_m2", 0, {"plat": True, "taille": 1.0}),
                              ("centre_m3", 0, {"plat": True, "taille": 1.05}), ("centre_m4", 0, {"plat": True, "taille": 1.0}),
                              ("pavillon_70", 1.7, {}), ("centre_m5", 0, {"plat": True, "taille": 0.9})]),
    ("commerces_70", 3, 2, [("equip_supermarche", 0, {"plat": True, "taille": 1.0}),
                            ("equip_station_70", 0, {"coin": [688, 461], "sa": 0.127, "sb": 0.55, "taille": 0.9}),
                            ("equip_college", 0, {"plat": True, "taille": 1.1}), ("equip_agence_bancaire", 0, {"plat": True, "taille": 0.8}),
                            ("equip_pharmacie", 0, {"plat": True, "taille": 0.75}), ("equip_mjc", 0, {"taille": 0.8})]),
    ("avant_apres", 4, 2, [("equip_cafe", 3.2, {}), ("equip_boulangerie", 3.2, {}), ("equip_epicerie", 3.2, {}), ("equip_atelier", 2.2, {}),
                           ("equip_cafe_1960", 3.2, {"comme": 0}), ("equip_boulangerie_1960", 3.2, {"comme": 1}),
                           ("equip_epicerie_1960", 3.2, {"comme": 2}), ("equip_atelier_1960", 2.2, {"comme": 3})]),
    ("commerces_1975", 4, 1, [("equip_cafe_1975", 3.2, {"emprise": "equip_cafe"}), ("equip_boulangerie_1975", 3.2, {"emprise": "equip_boulangerie"}),
                              ("equip_epicerie_1975", 3.2, {"emprise": "equip_epicerie"}), ("equip_atelier_1975", 2.2, {"emprise": "equip_atelier"})]),
]


def masque(im, tol=13):
    c = im.astype(np.int16)
    bg = np.median(np.concatenate([c[0], c[-1], c[:, 0], c[:, -1]]), axis=0)
    d = np.abs(c - bg).max(axis=2)
    n, lab = cv2.connectedComponents((d <= tol).astype(np.uint8), connectivity=4)
    bord = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    obj = (~np.isin(lab, list(bord))).astype(np.uint8)
    return cv2.morphologyEx(obj, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)), bg


def robuste(xs, ys):
    p = np.polyfit(xs, ys, 1)
    for _ in range(6):
        r = np.abs(np.polyval(p, xs) - ys)
        ok = r < max(1.5, np.median(r) * 2)
        if ok.sum() < 5:
            break
        p = np.polyfit(xs[ok], ys[ok], 1)
    return p


def mesurer(m):
    """Le coin avant et les pentes des deux lignes de sol, d'après le bas de la silhouette."""
    cols = np.where(m.any(0))[0]
    bot = np.array([np.where(m[:, c])[0].max() for c in cols], float)
    w = cols[-1] - cols[0]
    g = (cols > cols[0] + 0.04 * w) & (cols < cols[0] + 0.24 * w)
    d = (cols < cols[-1] - 0.04 * w) & (cols > cols[-1] - 0.24 * w)
    pl = robuste(cols[g].astype(float), bot[g])
    pr = robuste(cols[d].astype(float), bot[d])
    xc = (pr[1] - pl[1]) / (pl[0] - pr[0])
    return dict(coin=[float(xc), float(np.polyval(pl, xc))], sa=float(pl[0]), sb=float(-pr[0]))


def redresser(im, m, bg, r, niveaux):
    """Détoure, redresse et met à l'échelle : renvoie l'image RGBA et [ancre x, ancre y, gauche, droite]."""
    h, w = im.shape[:2]
    cols = np.where(m.any(0))[0]
    rows = np.where(m.any(1))[0]
    al = cv2.GaussianBlur(cv2.erode(m * 255, np.ones((2, 2), np.uint8)), (3, 3), 0.7)
    rgba = np.dstack([im, al]).astype(np.float32)
    # la couleur du bord débarrassée du gris du fond
    a01 = np.clip(al.astype(np.float32) / 255.0, 0.25, 1.0)[..., None]
    bord = ((al > 5) & (al < 250))[..., None]
    rgba[..., :3] = np.where(bord, np.clip((rgba[..., :3] - bg.astype(np.float32) * (1.0 - a01)) / a01, 0, 255), rgba[..., :3])
    rgba[..., :3] *= rgba[..., 3:4] / 255.0
    xc, yc = r["coin"]
    gauche, droite = xc - cols[0], cols[-1] - xc
    fd = float(np.clip(gauche / (1.6 * droite), 1.0, 2.2)) if "fd" not in r else r["fd"]
    # la hauteur de l'arête du coin : du sol au haut de la silhouette, à la colonne du coin
    xi = int(np.clip(round(xc), cols[0], cols[-1]))
    arete = float(r["h"]) if "h" in r else yc - np.where(m[:, xi])[0].min()     # toit plat : mesurée à la main (« h »)
    if r.get("plat") and "h" not in r:
        arete -= min(gauche, droite) * (r["sa"] + r["sb"])                       # … ou déduite de la silhouette (0.15a1)
        r["h"] = arete
    e = NIVEAU * niveaux / arete if "e" not in r else r["e"]
    C = np.array([xc, yc], float)
    A_g = e * np.array([[1.0, 0.0], [K - r["sa"], 1.0]])
    A_d = e * np.array([[fd, 0.0], [r["sb"] - fd * K, 1.0]])
    box = np.array([[cols[0], rows[0]], [cols[-1], rows[0]], [cols[0], rows[-1]], [cols[-1], rows[-1]]], float)
    allp = np.vstack([(A @ (box - C).T).T for A in (A_g, A_d)])
    mn = allp.min(0) - 4
    mx = allp.max(0) + 4
    if r.get("plat"):
        mn[1] -= 0.9 * (mx[1] - mn[1])           # le toit redressé monte plus haut que la boîte des murs
        mn[0] -= 0.3 * (mx[0] - mn[0])
        mx[0] += 0.3 * (mx[0] - mn[0])
    W, H = int(mx[0] - mn[0]), int(mx[1] - mn[1])
    Ct = -mn
    inter = cv2.INTER_AREA if e < 0.8 else cv2.INTER_LINEAR
    couches = [cv2.warpAffine(rgba, np.hstack([A, (Ct - A @ C).reshape(2, 1)]).astype(np.float32), (W, H),
                              flags=inter, borderValue=(0, 0, 0, 0)) for A in (A_g, A_d)]
    X = np.arange(W)[None, :].repeat(H, 0)
    Y = np.arange(H)[:, None].repeat(W, 1)
    res = np.where((X > Ct[0])[..., None], couches[1], couches[0])
    if r.get("plat"):
        # toit plat : une troisième pièce, le plan du toit, qui envoie les deux bords du toit sur les deux bords
        # redressés — sans elle le toit se plie le long de l'arête du coin. Elle se raccorde aux murs sur les rives.
        gs = np.column_stack([[-1.0, -r["sa"]], [1.0, -r["sb"]]])
        gt = e * np.column_stack([[-1.0, -K], [fd, -fd * K]])
        A_r = gt @ np.linalg.inv(gs)
        T = np.array([xc, yc - arete], float)
        Tt = Ct + np.array([0.0, -arete * e])
        toit = cv2.warpAffine(rgba, np.hstack([A_r, (Tt - A_r @ T).reshape(2, 1)]).astype(np.float32), (W, H),
                              flags=inter, borderValue=(0, 0, 0, 0))
        rive = Tt[1] - K * np.abs(X - Tt[0]) + 1.0          # au-dessus de la rive redressée : le toit
        res = np.where((Y < rive)[..., None], toit, res)
    a = res[..., 3:4]
    col = np.where(a > 0, res[..., :3] * 255.0 / np.maximum(a, 1e-3), 0)
    res = np.dstack([np.clip(col, 0, 255), a]).astype(np.uint8)
    ys, xs = np.where(res[..., 3] > 8)
    bx0, by0 = max(xs.min() - 2, 0), max(ys.min() - 2, 0)
    res = res[by0:ys.max() + 3, bx0:xs.max() + 3]
    anc = Ct - [bx0, by0]
    return res, [float(anc[0]), float(anc[1]), float(gauche * e), float(droite * fd * e)], dict(fd=fd, e=e)


def main():
    os.makedirs(controle, exist_ok=True)
    sortie = {}
    vus = []
    for planche, nc, nr, liste in PLANCHES:
        im = cv2.imread(os.path.join(ICI, "planches", planche + ".png"))
        H, W = im.shape[:2]
        obj, bg = masque(im)
        n, lab, st, cen = cv2.connectedComponentsWithStats(obj, connectivity=8)
        par = {}
        for j in range(1, n):
            if st[j][4] < 400:
                continue
            k = min(int(cen[j][1] * nr / H), nr - 1) * nc + min(int(cen[j][0] * nc / W), nc - 1)
            par.setdefault(k, []).append(j)
        mesures = {}
        reglages = {}
        print("# %s" % planche)
        for k, (nom, niveaux, corr) in enumerate(liste):
            m = np.isin(lab, par[k]).astype(np.uint8)
            r = mesurer(m)
            r.update({c: v for c, v in corr.items() if c not in ("comme", "emprise", "taille")})
            if "taille" in corr:
                # l'emprise voulue, en cases de la ville (gauche + droite = taille × 309), comme les immeubles de 0.14a3
                cs = np.where(m.any(0))[0]
                ga, dr = r["coin"][0] - cs[0], cs[-1] - r["coin"][0]
                r.setdefault("fd", float(np.clip(ga / (1.6 * dr), 1.0, 2.2)))
                r["e"] = corr["taille"] * 309.0 / (ga + dr * r["fd"])
            if "emprise" in corr:
                ref = sortie[corr["emprise"]]
                cs = np.where(m.any(0))[0]
                r["e"] = ref[2] / (r["coin"][0] - cs[0])
                r["fd"] = ref[3] / ((cs[-1] - r["coin"][0]) * r["e"])
            if "comme" in corr:
                # même transformation que l'état de 1950 ; seul le coin est celui de cette image-ci
                ref = mesures[corr["comme"]]
                r = dict(coin=r["coin"], sa=ref["sa"], sb=ref["sb"], plat=ref.get("plat", False), **reglages[corr["comme"]])
            mesures[k] = r
            res, anc, reglages[k] = redresser(im, m, bg, r, niveaux)
            if "comme" in corr:
                anc[2], anc[3] = sortie[liste[corr["comme"]][0]][2:4]      # la même emprise, au pixel près
            if "emprise" in corr:
                anc[2], anc[3] = sortie[corr["emprise"]][2:4]
            cv2.imwrite(os.path.join(RACINE, "assets", "batiments", nom + ".png"), res)
            sortie[nom] = [round(v, 1) for v in anc]
            print('\t"%s": [Vector2(%.1f, %.1f), %.1f, %.1f, %.2f],     # pentes %.2f / %.2f, face droite x %.2f, échelle %.2f, %d x %d' % (
                nom, anc[0], anc[1], anc[2], anc[3], (anc[2] + anc[3]) / 309.0, r["sa"], r["sb"], reglages[k]["fd"], reglages[k]["e"], res.shape[1], res.shape[0]))
            c = res.copy()
            g, d = anc[2], anc[3]
            for p, q in [((anc[0], anc[1]), (anc[0] - g, anc[1] - g * K)), ((anc[0], anc[1]), (anc[0] + d, anc[1] - d * K))]:
                cv2.line(c, (int(p[0]), int(p[1])), (int(q[0]), int(q[1])), (0, 0, 255, 255), 1)
            vus.append(c)
    json.dump(sortie, open(os.path.join(ICI, "ancres_batiments.json"), "w"), indent=1)
    x = y = hmax = 0
    out = np.zeros((5200, 2400, 3), np.uint8)
    out[:] = (96, 140, 110)
    for r in vus:
        h, w = r.shape[:2]
        if x + w + 8 > out.shape[1]:
            x, y, hmax = 0, y + hmax + 8, 0
        a = r[..., 3:4].astype(np.float32) / 255.0
        out[y:y + h, x:x + w] = (out[y:y + h, x:x + w] * (1 - a) + r[..., :3] * a).astype(np.uint8)
        x += w + 8
        hmax = max(hmax, h)
    cv2.imwrite(os.path.join(controle, "batiments.jpg"), out[:y + hmax + 8])


main()
