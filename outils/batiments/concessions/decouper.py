"""0.16a2 : les concessions de 1965 et de 1973 (images de GPT, 1254 px, fond gris uni) -> assets/plaques.
Pour chacune : le dessin détouré, rouge de marque passé en gris, et le calque de marque (gris clair, teinté en jeu).
   python3 -I outils/batiments/concessions/decouper.py"""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image

ICI = Path(__file__).resolve().parent
SORTIE = ICI.parents[2] / "assets/plaques"


def adoucir(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def reduire(rgba):
    """Réduction en couleurs prémultipliées : pas de liseré du fond."""
    p = rgba.astype(np.float32)
    p[..., :3] *= p[..., 3:] / 255
    q = cv2.resize(p, (640, 640), interpolation=cv2.INTER_AREA)
    a = q[..., 3:]
    q[..., :3] = np.where(a > 0.5, q[..., :3] * 255 / np.maximum(a, 0.5), 0)
    return np.clip(q + 0.5, 0, 255).astype(np.uint8)


for an in ("1965", "1973"):
    im = np.asarray(Image.open(ICI / f"{an}.png").convert("RGB")).copy()
    h, l = im.shape[:2]
    # fond : ce qui touche le bord et lui ressemble
    lisse = cv2.bilateralFilter(im, 5, 12, 3)
    masque = np.zeros((h + 2, l + 2), np.uint8)
    for x, y in [(2, 2), (l - 3, 2), (2, h - 3), (l - 3, h - 3), (l // 2, 2)]:
        cv2.floodFill(lisse, masque, (x, y), 0, (3,) * 3, (3,) * 3, 4 | cv2.FLOODFILL_MASK_ONLY | (255 << 8))
    dedans = cv2.morphologyEx(255 - masque[1:-1, 1:-1], cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
    n, et, st, _ = cv2.connectedComponentsWithStats(dedans)
    dedans = np.where(et == 1 + int(np.argmax(st[1:, 4])), 255, 0).astype(np.uint8)
    dedans = cv2.morphologyEx(cv2.copyMakeBorder(dedans, 20, 20, 20, 20, cv2.BORDER_CONSTANT), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))[20:-20, 20:-20]
    # l'acrotère clair se confond avec le fond : son bord est convexe, on le redresse
    x0, x1, y0, y1 = {"1965": (890, 1180, 215, 480), "1973": (560, 1190, 150, 440)}[an]
    pts = np.argwhere(dedans[y0:y1, x0:x1] > 0)[:, ::-1].astype(np.int32) + [x0, y0]
    cv2.fillConvexPoly(dedans, cv2.convexHull(pts.astype(np.int32)), 255)
    dedans = cv2.erode(dedans, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3)))
    alpha = cv2.GaussianBlur(dedans, (0, 0), 0.8)
    # rouge de marque
    f = im.astype(np.float32)
    r, autre = f[..., 0], np.maximum(f[..., 1], f[..., 2])
    rouge = adoucir((r - autre) / np.maximum(r, 1), 0.36, 0.58) * adoucir(r, 45, 75)
    noyau = cv2.morphologyEx((rouge > 0.6).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, et, st, _ = cv2.connectedComponentsWithStats(noyau)
    fauteuils = np.zeros((h, l), bool)
    if an == "1965":
        fauteuils[640:730, 770:1070] = True          # leur cuir brun n'est pas la couleur de la marque
    grands = np.isin(et, [i for i in range(1, n) if st[i, 4] > 500 and i not in et[fauteuils]]).astype(np.uint8)
    grands[725:840, 505:812] |= (rouge[725:840, 505:812] > 0.15).astype(np.uint8)      # le filet du plateau, tout autour
    rouge *= cv2.dilate(grands, np.ones((9, 9), np.uint8))
    gris = np.clip(r / np.percentile(r[grands > 0], 90) * 218, 0, 255)
    base = f.copy()
    # sous le calque et sur ses bords, plus rien de rouge
    fort = np.clip(cv2.GaussianBlur(cv2.dilate(rouge, np.ones((3, 3), np.uint8)), (0, 0), 1.0), 0, 1)[..., None]
    base = base * (1 - fort) + np.repeat((0.6 * autre + 0.4 * r)[..., None], 3, 2) * fort
    Image.fromarray(reduire(np.dstack([base, alpha]))).save(SORTIE / f"concession_{an}.png")
    calque = np.dstack([gris, gris, gris, np.clip(cv2.GaussianBlur(rouge, (0, 0), 0.7) * 255, 0, 255) * (alpha / 255.0)])
    Image.fromarray(reduire(calque)).save(SORTIE / f"concession_{an}_marque.png")
    # panneau de l'enseigne : la plage claire que le rouge entoure
    clair = ((grands == 0) & (f.min(2) > 185) & (f[..., 0] - f[..., 2] > 8) & (alpha > 200)).astype(np.uint8)
    trou = cv2.morphologyEx(clair, cv2.MORPH_OPEN, np.ones((25, 25), np.uint8))
    n, et, st, _ = cv2.connectedComponentsWithStats(trou)
    i = 1 + int(np.argmax([st[k, 4] * (300 < st[k, 1] < 420 and st[k, 0] > 600) for k in range(1, n)]))
    (cx, cy), (w, hh), ang = cv2.minAreaRect(np.argwhere(et == i)[:, ::-1].astype(np.float32))
    k = 640 / 1254
    print(an, "enseigne : centre", round(cx * k, 1), round(cy * k, 1), "côtés", round(w * k, 1), round(hh * k, 1), "angle", round(ang, 1), "boîte", (st[i, :4] * k).round(1))
