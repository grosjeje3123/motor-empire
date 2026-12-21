# Découpe les planches GPT de véhicules (train, tracteurs) : fond gris retiré, chaque engin isolé, cisaillement pour
# l'aligner sur l'axe isométrique du jeu (pente 0,63), ancre au milieu de la voie.
#   python3 -I decouper.py <planche.png> <dossier de sortie> <préfixe> <noms séparés par des virgules, ligne par ligne>
import sys, json
import numpy as np
import cv2
from PIL import Image

PENTE = 0.63
TROUS = "--trous" in sys.argv


def fond_lisse(img):
    """Le fond gris (avec son léger dégradé), ajusté sur les pixels qui en ont l'air."""
    h, w, _ = img.shape
    f = img.astype(np.float32)
    gris = np.abs(f - np.median(f[:10].reshape(-1, 3), axis=0)).max(axis=2) < 14
    sat = f.max(axis=2) - f.min(axis=2) < 6
    lisse = cv2.Laplacian(cv2.cvtColor(img, cv2.COLOR_RGB2GRAY), cv2.CV_32F, ksize=3)
    lisse = np.abs(cv2.GaussianBlur(lisse, (0, 0), 3)) < 2.0
    cand = gris & sat & lisse
    ys, xs = np.nonzero(cand)
    sel = np.random.default_rng(0).choice(len(xs), min(40000, len(xs)), replace=False)
    xs, ys = xs[sel] / w, ys[sel] / h
    A = np.stack([np.ones_like(xs), xs, ys, xs * xs, ys * ys, xs * ys], axis=1)
    X, Y = np.meshgrid(np.arange(w) / w, np.arange(h) / h)
    B = np.stack([np.ones_like(X), X, Y, X * X, Y * Y, X * Y], axis=2)
    fond = np.zeros_like(f)
    for c in range(3):
        coef, *_ = np.linalg.lstsq(A, f[ys * h, xs * w, c] if False else f[(ys * h).astype(int), (xs * w).astype(int), c], rcond=None)
        fond[..., c] = B @ coef
    return fond


def masque(img, fond):
    f = img.astype(np.float32)
    d = np.abs(f - fond).max(axis=2)
    tex = cv2.Laplacian(cv2.cvtColor(img, cv2.COLOR_RGB2GRAY), cv2.CV_32F, ksize=3)
    tex = cv2.GaussianBlur(np.abs(tex), (0, 0), 1.5)
    dur = (d > 13) | (tex > 16)
    dur = cv2.morphologyEx(dur.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    # boucher les trous intérieurs (toits gris, vitres) : tout ce qui n'est pas relié au bord de l'image
    h, w = dur.shape
    remp = dur.copy() * 255
    m2 = np.zeros((h + 2, w + 2), np.uint8)
    cv2.floodFill(remp, m2, (0, 0), 128)
    plein = (remp != 128).astype(np.uint8)
    if TROUS:
        # des trous au fond gris (le rabatteur de la moissonneuse, ajouré) : on les rouvre s'ils sont grands
        trous = ((plein == 1) & (dur == 0)).astype(np.uint8)
        k, lab, stats, _ = cv2.connectedComponentsWithStats(trous, 8)
        for i in range(1, k):
            if stats[i, cv2.CC_STAT_AREA] > 120:
                plein[lab == i] = 0
    plein = cv2.morphologyEx(plein, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    return plein, d


def composants(plein, n):
    k, lab, stats, _ = cv2.connectedComponentsWithStats(plein, 8)
    idx = sorted(range(1, k), key=lambda i: -stats[i, cv2.CC_STAT_AREA])[:n]
    return [(lab == i, stats[i]) for i in idx]


def detourer(img, fond, m, d):
    """Alpha adouci au bord, couleur décontaminée du gris du fond."""
    dist = cv2.distanceTransform(m.astype(np.uint8), cv2.DIST_L2, 3)
    a = np.clip(dist / 1.6, 0, 1)
    # au bord, l'alpha suit aussi l'écart au fond
    a = np.where(dist < 2.0, np.minimum(a, np.clip((d - 6) / 22, 0, 1)) * 0.5 + a * 0.5, a)
    a = cv2.GaussianBlur(a.astype(np.float32), (0, 0), 0.6) * m
    f = img.astype(np.float32)
    coul = np.where(a[..., None] > 0.05, (f - (1 - a[..., None]) * fond) / np.maximum(a[..., None], 0.05), f)
    coul = np.clip(coul, 0, 255)
    return np.dstack([coul, a * 255]).astype(np.uint8)


def pente_axe(rgba):
    """Pente de la ligne de contact au sol (le bas de l'engin, colonne par colonne)."""
    a = rgba[..., 3] > 128
    h, w = a.shape
    xs, ys = [], []
    for x in range(w):
        col = np.nonzero(a[:, x])[0]
        if len(col):
            xs.append(x)
            ys.append(col.max())
    xs, ys = np.array(xs), np.array(ys)
    lo, hi = np.percentile(xs, 15), np.percentile(xs, 85)
    sel = (xs > lo) & (xs < hi)
    p = np.polyfit(xs[sel], ys[sel], 1)
    return p[0], xs, ys


def cisailler(rgba, pente_cible, pente):
    """Cisaillement vertical (les verticales restent verticales) : y' = y + k (x - x0)."""
    h, w = rgba.shape[:2]
    k = pente_cible - pente
    marge = int(abs(k) * w) + 4
    M = np.float32([[1, 0, 0], [k, 1, marge if k < 0 else 0]])
    out = cv2.warpAffine(rgba, M, (w, h + marge), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_CONSTANT, borderValue=(0, 0, 0, 0))
    return out


def rogner(rgba, bord=3):
    a = rgba[..., 3]
    ys, xs = np.nonzero(a > 4)
    y0, y1, x0, x1 = max(ys.min() - bord, 0), ys.max() + bord + 1, max(xs.min() - bord, 0), xs.max() + bord + 1
    return rgba[y0:y1, x0:x1]


def main():
    src, dossier, prefixe, noms = [a for a in sys.argv[1:] if a != "--trous"][:4]
    lignes = [l.split(",") for l in noms.split("/")]
    n = sum(len(l) for l in lignes)
    img = np.asarray(Image.open(src).convert("RGB"))
    fond = fond_lisse(img)
    plein, d = masque(img, fond)
    comps = composants(plein, n)
    # ranger par ligne puis colonne
    comps.sort(key=lambda c: c[1][cv2.CC_STAT_TOP] + c[1][cv2.CC_STAT_HEIGHT] / 2)
    rangees = []
    i = 0
    for l in lignes:
        r = comps[i:i + len(l)]
        r.sort(key=lambda c: c[1][cv2.CC_STAT_LEFT])
        rangees.append(r)
        i += len(l)
    infos = {}
    for l, r in zip(lignes, rangees):
        for nom, (m, st) in zip(l, r):
            x, y, w, h = st[0], st[1], st[2], st[3]
            m2 = cv2.erode(m.astype(np.uint8), np.ones((3, 3), np.uint8))       # un pixel de moins : pas de liseré gris
            rgba = detourer(img, fond, m2, d)
            rgba = rgba[max(y - 6, 0):y + h + 6, max(x - 6, 0):x + w + 6]
            p, _, _ = pente_axe(rgba)
            rgba = rogner(cisailler(rgba, PENTE, p))
            p2, xs, ys = pente_axe(rgba)
            # ancre : le milieu de la ligne de contact, ramené au milieu de la voie (un peu en haut à droite)
            xm = (xs.min() + xs.max()) / 2
            ym = np.polyval(np.polyfit(xs, ys, 1), xm)
            Image.fromarray(rgba).save(f"{dossier}/{prefixe}_{nom}.png")
            longueur_axe = float((xs.max() - xs.min()) * np.sqrt(1 + PENTE ** 2))
            infos[nom] = {"taille": [int(rgba.shape[1]), int(rgba.shape[0])], "contact": [float(xm), float(ym)],
                          "pente_avant": float(p), "pente_apres": float(p2), "longueur_axe": longueur_axe}
            print(nom, infos[nom])
    json.dump(infos, open(f"{dossier}/{prefixe}_reperes.json", "w"), indent=1)


main()
