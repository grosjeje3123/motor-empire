"""Les antennes de télévision (0.13a1) : pour chaque maison ou immeuble d'habitation de assets/batiments, une seconde
image, la même avec une ou deux antennes « râteau » sur le toit, dans assets/batiments_tv. Le jeu passe de l'une à
l'autre au fil des années (jeu/antennes.gd, jeu/epoque.gd) : pas un dessin de plus à l'écran.
- l'antenne est plantée au sommet de la silhouette (une souche de cheminée, un faîte), jusqu'à deux par image, à
  70 pixels au moins l'une de l'autre ;
- la variante a MARGE (110) pixels de plus en haut, pour que le mât dépasse du toit : le jeu décale l'image d'autant.
    python3 -I outils/epoque/antennes.py assets/batiments assets/batiments_tv /tmp/controle.png"""
import glob
import math
import os
import sys
import cairocffi as cairo
import numpy as np
from PIL import Image

src, sortie, controle = sys.argv[1:4]
MARGE = 110
PREFIXES = ("coron_", "centre_", "villa_", "immeuble_angle", "cafe_angle", "hotel_particulier", "chalet", "angle_artdeco")


def sommets(alpha):
    """Jusqu'à deux sommets du toit : [(x, y)], le plus haut d'abord."""
    h, w = alpha.shape
    plein = alpha > 128
    cols = np.where(plein.any(axis=0))[0]
    haut = np.full(w, h, np.int32)
    haut[cols] = plein[:, cols].argmax(axis=0)
    y0 = int(haut[cols].min())
    limite = y0 + 0.30 * (h - y0)                    # pas d'antenne sur une aile basse
    out = []
    for x in sorted(cols, key=lambda c: haut[c]):
        if haut[x] > limite or len(out) >= 2:
            break
        if x < cols.min() + 14 or x > cols.max() - 14:
            continue
        if any(abs(x - px) < 70 for px, _ in out):
            continue
        # un vrai sommet : pas un point isolé (au moins 5 pixels de large à 6 pixels sous lui)
        y = int(haut[x])
        large = plein[min(h - 1, y + 6), max(0, x - 8):x + 9].sum()
        if large < 5:
            continue
        g = plein[min(h - 1, y + 6)]
        xs = np.where(g[max(0, x - 12):x + 13])[0] + max(0, x - 12)
        out.append((int(round(xs.mean())), y))
    return out


def antenne(ctx, x, y, k):
    """Un râteau des années cinquante : un mât, un bras, cinq brins. k change le sens et la taille."""
    r = np.random.RandomState(k)
    haut = r.uniform(74, 92)
    sens = 1.0 if r.rand() < 0.5 else -1.0
    bras = r.uniform(40, 50)
    ux, uy = sens * 0.894, -0.447                    # le long du bras (une diagonale de la vue)
    vx, vy = -sens * 0.894, -0.447                   # les brins, sur l'autre diagonale
    sx, sy = x, y + 3 - haut
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    for dx, dy, ton, ep in ((1.4, 1.4, (0.10, 0.10, 0.11, 0.70), 1.15), (0, 0, (0.66, 0.68, 0.70, 1.0), 1.0)):
        ctx.set_source_rgba(*ton)
        ctx.set_line_width(4.4 * ep)
        ctx.move_to(x + dx, y + 3 + dy)
        ctx.line_to(sx + dx, sy + dy)
        ctx.stroke()
        # un hauban
        ctx.set_line_width(1.8)
        ctx.move_to(x + dx + sens * 19, y + 3 + dy)
        ctx.line_to(sx + dx, sy + dy + haut * 0.45)
        ctx.stroke()
        ctx.set_line_width(3.6 * ep)
        ax, ay = sx - ux * bras * 0.35, sy - uy * bras * 0.35
        bx, by = sx + ux * bras * 0.65, sy + uy * bras * 0.65
        ctx.move_to(ax + dx, ay + dy)
        ctx.line_to(bx + dx, by + dy)
        ctx.stroke()
        ctx.set_line_width(3.0 * ep)
        for i in range(5):
            t = i / 4.0
            px, py = ax + (bx - ax) * t, ay + (by - ay) * t
            demi = (17.0 - 6.0 * t)
            ctx.move_to(px - vx * demi + dx, py - vy * demi + dy)
            ctx.line_to(px + vx * demi + dx, py + vy * demi + dy)
            ctx.stroke()
    # un reflet clair sur le bras et le haut du mât
    ctx.set_source_rgba(0.80, 0.82, 0.84, 0.9)
    ctx.set_line_width(1.5)
    ctx.move_to(sx - 0.8, sy + haut * 0.5)
    ctx.line_to(sx - 0.8, sy)
    ctx.stroke()


faites = []
for f in sorted(glob.glob(src + "/*.png")):
    nom = os.path.basename(f)
    if not nom.startswith(PREFIXES):
        continue
    im = Image.open(f).convert("RGBA")
    a = np.array(im)[..., 3]
    pts = sommets(a)
    if not nom.startswith(("coron_", "immeuble_angle")):
        pts = pts[:1]                                # une maison, une antenne ; deux pour le grand immeuble et les rangées de corons
    if not pts:
        print(nom, "pas de sommet")
        continue
    w, h = im.size
    grand = Image.new("RGBA", (w, h + MARGE), (0, 0, 0, 0))
    grand.paste(im, (0, MARGE))
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h + MARGE)
    ctx = cairo.Context(surf)
    for i, (x, y) in enumerate(pts):
        antenne(ctx, x + 0.5, y + MARGE, hash(nom) % 1000 + i * 7 if False else sum(map(ord, nom)) + i * 7)
    buf = np.frombuffer(surf.get_data(), np.uint8).reshape(h + MARGE, w, 4).astype(np.float32)   # BGRA prémultiplié
    al = buf[..., 3:4] / 255.0
    rgb = np.where(al > 0, buf[..., [2, 1, 0]] / np.maximum(al, 1e-3), 0)
    dessus = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), buf[..., 3]]).astype(np.uint8), "RGBA")
    # l'antenne passe derrière le bâtiment là où il est plein (le pied du mât est caché par la souche)
    grand = Image.alpha_composite(dessus, grand)
    grand.save("%s/%s" % (sortie, nom))
    faites.append((nom, grand))
    print(nom, pts)
n = len(faites)
cols = 9
lw = max(g.size[0] for _, g in faites)
lh = max(g.size[1] for _, g in faites)
planche = Image.new("RGB", (cols * lw, ((n + cols - 1) // cols) * lh), (150, 165, 180))
for i, (_, g) in enumerate(faites):
    planche.paste(g, ((i % cols) * lw, (i // cols) * lh + lh - g.size[1]), g)
planche.save(controle)
print(n, "images")
