# Découpe d'une planche de chantier (grille de cases) et redressement par cisaillement (verticales gardées) :
# y' = c·x + b·y, b = 2K / (sa + sb), c = b (sb − sa) / 2 ; sa, sb : pentes des bases dans le dessin GPT.
import sys, json; sys.path.insert(0, '/home/claude/gen/chantier_outils')
from commun import *
import cv2, numpy as np
K = 0.63

def traiter(chemin, cols, lignes, pentes, prefixe, sortie, tol=10, aire_min=120, cases=None):
    im = cv2.imread(chemin)
    H, W = im.shape[:2]
    obj = detourer(im, tol)
    n, labg, st, cen = cv2.connectedComponentsWithStats(obj, connectivity=8)
    groupes = {}
    for i in range(1, n):
        if st[i][4] < aire_min:
            continue
        c = min(cols - 1, int(cen[i][0] / (W / cols))); r = min(lignes - 1, int(cen[i][1] / (H / lignes)))
        groupes.setdefault((r, c), []).append(i)
    infos = {}
    for (r, c), ids in sorted(groupes.items()):
        if cases is not None and (r, c) not in cases:
            continue
        maison = max(ids, key=lambda i: st[i][4])
        tout = poches(im, np.isin(labg, ids).astype(np.uint8), tol) > 0
        ys, xs = np.nonzero(tout)
        x0, x1, y0, y1 = max(0, xs.min() - 4), min(W, xs.max() + 5), max(0, ys.min() - 4), min(H, ys.max() + 5)
        cel = im[y0:y1, x0:x1]; tout = tout[y0:y1, x0:x1]; lab = labg[y0:y1, x0:x1]
        sa, sb = pentes[c] if isinstance(pentes, list) else pentes
        b = 2 * K / (sa + sb); cc = b * (sb - sa) / 2
        A = np.array([[1.0, 0.0], [cc, b]])
        h, w = cel.shape[:2]
        coins = np.array([[0, 0], [w, 0], [0, h], [w, h]], float)
        tc = (A @ coins.T).T
        mn = tc.min(0); mx = tc.max(0)
        M = np.hstack([A, (-mn).reshape(2, 1)]).astype(np.float32)
        Wt, Ht = int(np.ceil(mx[0] - mn[0])) + 2, int(np.ceil(mx[1] - mn[1])) + 2
        src = rgba(cel, tout).astype(np.float32); src[..., :3] *= src[..., 3:4] / 255.0
        out = cv2.warpAffine(src, M, (Wt, Ht), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))
        a = out[..., 3:4]; out[..., :3] = np.where(a > 0, out[..., :3] * 255.0 / np.maximum(a, 1e-3), 0)
        # le mur, sans le bois (perches, planches, charpente) : teinte 20–50°, claire et saturée
        hsv = cv2.cvtColor(cel, cv2.COLOR_BGR2HSV)
        bois = (hsv[..., 0] >= 10) & (hsv[..., 0] <= 25) & (hsv[..., 2] > 140) & (hsv[..., 1] > 50)
        mur = ((lab == maison) & ~bois).astype(np.uint8) * 255
        mur = cv2.morphologyEx(mur, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
        mm = cv2.warpAffine(mur, M, (Wt, Ht), flags=cv2.INTER_NEAREST) > 0
        ys, xs = np.nonzero(out[..., 3] > 20)
        bx0, by0, bx1, by1 = xs.min() - 2, ys.min() - 2, xs.max() + 3, ys.max() + 3
        out = out[by0:by1, bx0:bx1]; mm = mm[by0:by1, bx0:bx1]
        X = extremes(mm)
        (ax, ay), fac, _ = base_mur(mm)
        X['bas'] = (ax, ay); X['gauche'] = (ax - fac, ay)
        nom = '%s_%d_%d' % (prefixe, c + 1, r + 1)
        cv2.imwrite('%s/%s.png' % (sortie, nom), cv2.cvtColor(np.clip(out, 0, 255).astype(np.uint8), cv2.COLOR_RGBA2BGRA))
        infos[nom] = {"ancre": [round(X['bas'][0], 1), round(X['bas'][1], 1)], "facade": round(X['bas'][0] - X['gauche'][0], 1),
                      "profondeur": round(X['droite'][0] - X['bas'][0], 1), "taille": [int(out.shape[1]), int(out.shape[0])], "morceaux": len(ids)}
        print(nom, infos[nom])
    return infos

if __name__ == '__main__':
    mes = json.load(open('/home/claude/godot/motor_empire/outils/batiments/corons/mesures.json'))
    pentes = [(mes[k]['sa'], mes[k]['sb']) for k in range(3)]
    sortie = '/home/claude/godot/motor_empire/assets/chantier'
    infos = traiter('/home/claude/gen/chantier_gpt/corons.png', 3, 4, pentes, 'coron', sortie)
    json.dump(infos, open('/home/claude/gen/chantier_outils/corons.json', 'w'), indent=1)
