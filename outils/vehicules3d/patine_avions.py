"""0.16a3 : patine des avions rendus par rendre_avions.sh : teintes sourdes, tôles un peu inégales, contour adouci."""
from pathlib import Path
import cv2
import numpy as np
A = Path(__file__).resolve().parents[2] / "assets/vehicules"
r = np.random.default_rng(1952)
for m in ("helice", "fleche", "delta"):
    im = cv2.imread(str(A / f"avion_{m}.png"), cv2.IMREAD_UNCHANGED).astype(np.float32)
    c, a = im[..., :3], im[..., 3:]
    gris = c.mean(2, keepdims=True)
    c = gris + (c - gris) * 0.70
    taches = cv2.resize(r.normal(0, 1, (160, 160)).astype(np.float32), (1280, 1280), interpolation=cv2.INTER_CUBIC)
    grain = cv2.GaussianBlur(r.normal(0, 1, (1280, 1280)).astype(np.float32), (0, 0), 0.8)
    c = c * (0.90 + 0.035 * taches + 0.05 * grain)[..., None] * np.array([0.95, 0.99, 1.02], np.float32)
    bord = cv2.erode(a, np.ones((3, 3), np.uint8)).reshape(a.shape)          # un trait sombre et fin sur le contour
    c = np.where((a > 0) & (bord < 200), c * 0.72, c)
    cv2.imwrite(str(A / f"avion_{m}.png"), np.dstack([np.clip(c, 0, 255), a]).astype(np.uint8))
