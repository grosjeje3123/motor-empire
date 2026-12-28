"""0.16a3 : la caravane du Tour et les avions (planche de GPT, deux vues par véhicule) -> assets/vehicules/tour_<nom>.png et
avion2_<nom>.png : deux cases côte à côte (vers nous, puis de dos), comme les deux-roues du jeu. Affiche la case et le pied.
   python3 -I outils/deux_roues_tour/vehicules.py"""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
ICI = Path(__file__).resolve().parent
S = ICI.parents[1] / "assets/vehicules"
NOMS = [["avion2_helice", "avion2_fleche"], ["avion2_delta", "tour_suiveuse"], ["tour_moto", "tour_bouteille"], ["tour_podium", "tour_balai"]]
im = np.asarray(Image.open(ICI / "vehicules.png").convert("RGB")).astype(np.float32)
fond = cv2.GaussianBlur(cv2.morphologyEx(im, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8)), (0, 0), 1)
fond = np.median(im[:12].reshape(-1, 3), 0)
ec = np.abs(im - fond).max(2)
vide = (cv2.GaussianBlur(ec, (0, 0), 0.8) < 7).astype(np.uint8)
n, et, st, _ = cv2.connectedComponentsWithStats(vide, connectivity=4)
bord = set(np.unique(np.concatenate([et[0], et[-1], et[:, 0], et[:, -1]]))) - {0}
ext = np.isin(et, [k for k in range(1, n) if k in bord or st[k, 4] > 40]).astype(np.uint8)
pres = cv2.dilate(ext, np.ones((5, 5), np.uint8)) > 0
a = np.where(ext > 0, 0, np.where(pres, np.clip(ec / 34, 0, 1), 1)).astype(np.float32)
n, et, st, ce = cv2.connectedComponentsWithStats((a > 0.3).astype(np.uint8))
c = np.clip((im - (1 - a[..., None]) * fond) / np.maximum(a[..., None], 0.06), 0, 255)
for li in range(4):
    for co in range(2):
        nom = NOMS[li][co]
        vues = []
        for v in range(2):
            x0, x1, y0, y1 = 384 * (2 * co + v), 384 * (2 * co + v + 1), 256 * li, 256 * (li + 1)
            # les morceaux dont le centre est dans la case (certains débordent un peu)
            ks = [k for k in range(1, n) if st[k, 4] > 6 and x0 <= ce[k][0] < x1 and y0 <= ce[k][1] < y1]
            m = np.isin(et, ks)
            ys, xs = np.nonzero(m)
            b = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
            vues.append(np.dstack([c, np.where(cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0, a, 0) * 255])[b[1]:b[3], b[0]:b[2]])
        L = max(v.shape[1] for v in vues) + 6
        H = max(v.shape[0] for v in vues) + 6
        L += L % 2
        out = np.zeros((H, 2 * L, 4), np.uint8)
        for i, v in enumerate(vues):
            x = i * L + (L - v.shape[1]) // 2
            y = (H - 3 - v.shape[0]) if "avion" not in nom else (H - v.shape[0]) // 2
            out[y:y + v.shape[0], x:x + v.shape[1]] = v.round()
        Image.fromarray(out).save(S / f"{nom}.png")
        print(nom, "case", (L, H))
