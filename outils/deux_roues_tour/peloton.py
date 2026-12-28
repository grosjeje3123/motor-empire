"""0.16a3 : le peloton du Tour. Le coureur de assets/deux_roues/velo_course.png (deux vues) en huit maillots, sur une seule
image : tout le peloton se dessine avec une seule texture.   python3 -I outils/deux_roues_tour/peloton.py"""
from pathlib import Path
import colorsys
import numpy as np
from PIL import Image
A = Path(__file__).resolve().parents[2] / "assets/deux_roues"
src = np.asarray(Image.open(A / "velo_course.png").convert("RGBA")).astype(float)
# jaune (le maillot de tête), rouge, bleu, vert, blanc, orange, violet, bleu nuit
M = [(46, .80, 1.35), (0, .75, 1.0), (212, .60, 1.05), (152, .50, .95), (44, .06, 1.75), (24, .80, 1.3), (285, .40, .9), (220, .50, .55)]
hsv = np.asarray(Image.fromarray(src[..., :3].astype(np.uint8)).convert("HSV")).astype(float)
rouge = ((hsv[..., 0] < 10) | (hsv[..., 0] > 242)) & (hsv[..., 1] > 135) & (hsv[..., 2] > 45)
rouge[int(src.shape[0] * .62):] = False                  # pas les jambes
from scipy.ndimage import binary_closing
plein = binary_closing(rouge, iterations=2) & (hsv[..., 1] > 90) & ((hsv[..., 0] < 14) | (hsv[..., 0] > 236))
plein[int(src.shape[0] * .62):] = False
rouge |= plein
h, l = src.shape[:2]
out = np.zeros((h, l * len(M), 4), np.uint8)
for i, (t, s, v) in enumerate(M):
    im = src.copy()
    val = np.clip(src[..., :3].max(2) * v, 0, 250)
    c = np.array(colorsys.hsv_to_rgb(t / 360, s, 1.0))
    im[..., :3] = np.where(rouge[..., None], val[..., None] * c, im[..., :3])
    out[:, i * l:(i + 1) * l] = im
Image.fromarray(out).save(A / "peloton.png")
print(out.shape)
