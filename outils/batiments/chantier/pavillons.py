import sys; sys.path.insert(0, '/home/claude/gen/chantier_outils')
from commun import *
import cv2, numpy as np
ref = cv2.imread('/home/claude/godot/motor_empire/assets/ilots/pavillons.png', cv2.IMREAD_UNCHANGED)
R = extremes(ref[..., 3] > 128)
ta = (R['bas'][1] - R['gauche'][1]) / (R['bas'][0] - R['gauche'][0])
tb = (R['bas'][1] - R['droite'][1]) / (R['droite'][0] - R['bas'][0])
largeur_ref = R['droite'][0] - R['gauche'][0]
H, W = ref.shape[:2]
for k, n in enumerate(['pav_fondations', 'pav_murs_palissade', 'pav_murs_grilles', 'pav_toits'], 1):
    im = cv2.imread('/home/claude/gen/chantier_gpt/%s.png' % n)
    obj = detourer(im, 12)
    lab, comps = composantes(obj, 2000)
    big = max(comps, key=lambda c: c[1][4])
    m = lab == big[0]
    X = extremes(m)
    sa = (X['bas'][1] - X['gauche'][1]) / (X['bas'][0] - X['gauche'][0])
    sb = (X['bas'][1] - X['droite'][1]) / (X['droite'][0] - X['bas'][0])
    b = (ta + tb) / (sa + sb); c = ta - b * sa
    s = largeur_ref / (X['droite'][0] - X['gauche'][0])
    A = s * np.array([[1.0, 0.0], [c, b]])
    t = np.array(R['bas']) - A @ np.array(X['bas'])
    M = np.hstack([A, t.reshape(2, 1)]).astype(np.float32)
    src = rgba(im, m).astype(np.float32)
    src[..., :3] *= src[..., 3:4] / 255.0              # prémultiplié pour un rééchantillonnage propre
    out = cv2.warpAffine(src, M, (W, H), flags=cv2.INTER_AREA, borderValue=(0, 0, 0, 0))
    a = out[..., 3:4]
    out[..., :3] = np.where(a > 0, out[..., :3] * 255.0 / np.maximum(a, 1e-3), 0)
    out = np.clip(out, 0, 255).astype(np.uint8)
    cv2.imwrite('/home/claude/godot/motor_empire/assets/chantier/pavillons_%d.png' % k, cv2.cvtColor(out, cv2.COLOR_RGBA2BGRA))
    print(n, 'sa %.3f sb %.3f -> b %.3f c %.3f s %.3f' % (sa, sb, b, c, s), extremes(out[..., 3] > 128))
print('ref', R)
