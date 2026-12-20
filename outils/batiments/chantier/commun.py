import cv2, numpy as np

def detourer(im, tol=10, ouvrir=3):
    """Masque des objets : tout ce qui n'est pas le fond clair relié aux bords."""
    c = im.astype(np.int16)
    bg = np.median(np.concatenate([c[0], c[-1], c[:, 0], c[:, -1]]), axis=0)
    d = np.abs(c - bg).max(axis=2)
    n, lab = cv2.connectedComponents((d <= tol).astype(np.uint8), connectivity=4)
    bord = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    obj = (~np.isin(lab, list(bord))).astype(np.uint8)
    if ouvrir:
        obj = cv2.morphologyEx(obj, cv2.MORPH_OPEN, np.ones((ouvrir, ouvrir), np.uint8))
    return obj

def composantes(obj, aire_min=150):
    n, lab, st, _ = cv2.connectedComponentsWithStats(obj, connectivity=8)
    return lab, [(i, st[i]) for i in range(1, n) if st[i][4] >= aire_min]

def rgba(im, masque):
    m8 = (masque.astype(np.uint8) * 255)
    m8 = cv2.erode(m8, np.ones((2, 2), np.uint8))
    al = cv2.GaussianBlur(m8, (3, 3), 0.7)
    out = np.dstack([cv2.cvtColor(im, cv2.COLOR_BGR2RGB), al])
    return out

def extremes(m):
    ys, xs = np.nonzero(m)
    bas = ys.max(); xb = xs[ys == bas].mean()
    g = xs.min(); yg = ys[xs == g].mean()
    d = xs.max(); yd = ys[xs == d].mean()
    return {"bas": (float(xb), float(bas)), "gauche": (float(g), float(yg)), "droite": (float(d), float(yd)), "haut": float(ys.min())}


def poches(im, obj, tol=10, aire=150):
    """Retire les poches de fond enfermées (entre les perches d'un échafaudage) : couleur du fond, assez grandes."""
    c = im.astype(np.int16)
    bg = np.median(np.concatenate([c[0], c[-1], c[:, 0], c[:, -1]]), axis=0)
    d = np.abs(c - bg).max(axis=2)
    n, lab, st, _ = cv2.connectedComponentsWithStats((d <= tol).astype(np.uint8), connectivity=4)
    out = obj.copy()
    for i in range(1, n):
        if st[i][4] >= aire:
            out[lab == i] = 0
    return out

def base_mur(mur, trou=16, haut_min=0.35):
    """Pied du mur, colonne par colonne : bas de la première coulée depuis le haut (trous de moins de « trou »
    pixels enjambés : plateformes d'échafaudage). Rend l'angle avant (x, y) = le point le plus bas de ce profil,
    parmi les colonnes où le mur est assez haut."""
    H, W = mur.shape
    prof = np.full(W, -1)
    hauts = np.zeros(W)
    for x in range(W):
        ys = np.nonzero(mur[:, x])[0]
        if ys.size == 0:
            continue
        y = ys[0]; fin = y
        for v in ys[1:]:
            if v - fin > trou:
                break
            fin = v
        prof[x] = fin; hauts[x] = fin - ys[0]
    ok = (prof >= 0) & (hauts >= haut_min * hauts.max())
    xs = np.nonzero(ok)[0]
    x = xs[np.argmax(prof[xs])]
    gauche = xs.min()
    return (float(x), float(prof[x])), float(x - gauche), prof
