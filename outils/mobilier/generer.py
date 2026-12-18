#!/usr/bin/env python3
"""Mobilier urbain des années 1950, dessiné dans la projection du jeu : réverbère, banc (vu de face et de dos),
boîte aux lettres, colonne d'affichage, borne-fontaine. SVG écrits ici, PNG par rsvg-convert, au double de la
taille d'affichage. Affiche pour chaque objet le point d'ancrage (le pied) à reporter dans jeu/mobilier.gd."""
import math, os, subprocess, sys
ici = os.path.dirname(os.path.abspath(__file__))
dest = os.path.join(ici, "..", "..", "assets", "mobilier")
L, K, BLOC, GROS, X2 = 685.0, 0.63, 27.6, 1.4, 2.0
UX = L / 2 / BLOC * GROS * X2            # pixels par mètre, le long d'un axe du plan : en x…
UY = L * K / 2 / BLOC * GROS * X2        # … et en y
Z = L / BLOC * GROS * X2 * 0.72          # hauteur (un peu tassée : la vue plonge)
FONTE, FONTE_CLAIR, FONTE_SOMBRE = "#2f3b34", "#52635a", "#1c2420"

def P(u, v, z=0.0):
    """Mètres (u vers la droite et le bas, v vers la gauche et le bas, z vers le haut) -> pixels."""
    return ((u - v) * UX, (u + v) * UY - z * Z)

def poly(pts, fill, stroke=None, sw=1.0, op=1.0):
    d = " ".join("%.1f,%.1f" % p for p in pts)
    s = ' stroke="%s" stroke-width="%.1f" stroke-linejoin="round"' % (stroke, sw) if stroke else ""
    return '<polygon points="%s" fill="%s"%s opacity="%.2f"/>' % (d, fill, s, op)

def boite(u0, v0, z0, du, dv, dz, haut, gauche, droite, trait=None):
    """Pavé : faces visibles (dessus, face +v à gauche, face +u à droite)."""
    a, b, c, d = P(u0, v0, z0 + dz), P(u0 + du, v0, z0 + dz), P(u0 + du, v0 + dv, z0 + dz), P(u0, v0 + dv, z0 + dz)
    e, f, g = P(u0, v0 + dv, z0), P(u0 + du, v0 + dv, z0), P(u0 + du, v0, z0)
    return poly([d, c, f, e], gauche, trait, 0.8) + poly([c, b, g, f], droite, trait, 0.8) + poly([a, b, c, d], haut, trait, 0.8)

def cylindre(cu, cv, z0, r, h, ident, base="#2f3b34", clair="#5b6d63", sombre="#1a211d"):
    cx, cy0 = P(cu, cv, z0)
    cy1 = cy0 - h * Z
    rx, ry = r * UX * math.sqrt(2), r * UY * math.sqrt(2)
    g = ('<linearGradient id="%s" x1="0" x2="1"><stop offset="0" stop-color="%s"/><stop offset="0.28" stop-color="%s"/>'
         '<stop offset="0.6" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>') % (ident, base, clair, base, sombre)
    corps = '<path d="M%.1f %.1f L%.1f %.1f A%.1f %.1f 0 0 0 %.1f %.1f L%.1f %.1f A%.1f %.1f 0 0 1 %.1f %.1f Z" fill="url(#%s)"/>' % (
        cx - rx, cy1, cx - rx, cy0, rx, ry, cx + rx, cy0, cx + rx, cy1, rx, ry, cx - rx, cy1, ident)
    dessus = '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="%s"/>' % (cx, cy1, rx, ry, clair)
    return "<defs>" + g + "</defs>" + corps + dessus

def ombre(cu, cv, r):
    cx, cy = P(cu + 0.25, cv - 0.05)
    return '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="#000" opacity="0.22"/>' % (cx + r * UX, cy, r * UX * 2.0, r * UY * 1.5)

def reverbere():
    s = ombre(0, 0, 0.28)
    s += cylindre(0, 0, 0.0, 0.26, 0.16, "a")                       # socle
    s += cylindre(0, 0, 0.16, 0.17, 0.75, "b")                      # fût bas, cannelé
    s += cylindre(0, 0, 0.91, 0.20, 0.07, "c")
    s += cylindre(0, 0, 0.98, 0.085, 3.05, "d")                     # fût
    s += cylindre(0, 0, 3.40, 0.13, 0.06, "e")
    x, y = P(0, 0, 3.55)                                            # barre d'appui de l'échelle de l'allumeur
    s += '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="1.5" fill="%s"/>' % (x - 0.42 * UX * 1.4, y - 2.5, 0.84 * UX * 1.4, 5, FONTE)
    s += cylindre(0, 0, 4.03, 0.15, 0.08, "f")
    # lanterne : quatre vitres évasées, chapeau et fleuron
    bx, by = P(0, 0, 4.11)
    hx, hy = P(0, 0, 4.78)
    lb, lh = 0.17 * UX * 1.5, 0.30 * UX * 1.5
    s += '<polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="#f1e6b6" stroke="%s" stroke-width="2.2" stroke-linejoin="round"/>' % (
        bx - lb, by, bx + lb, by, hx + lh, hy, hx - lh, hy, FONTE)
    s += '<polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="#fff8d8" opacity="0.55"/>' % (bx - lb, by, bx - lb * 0.1, by, hx - lh * 0.1, hy, hx - lh, hy)
    s += '<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="2"/>' % (bx, by, hx, hy, FONTE)
    cx, cy = P(0, 0, 5.02)
    s += '<polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="%s"/>' % (hx - lh * 1.18, hy, hx + lh * 1.18, hy, cx, cy, FONTE)
    s += '<polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="%s" opacity="0.8"/>' % (hx - lh * 1.18, hy, hx - lh * 0.2, hy, cx, cy, FONTE_CLAIR)
    s += '<circle cx="%.1f" cy="%.1f" r="3.2" fill="%s"/>' % (cx, cy - 2.5, FONTE)
    return s, (-1.3, 1.0, -0.6, 5.3)

def banc(dos):
    """Banc de 1,9 m le long de u. dos = False : on voit l'assise (il regarde vers +v) ; True : on voit le dossier."""
    bois, bois_c, bois_s = "#7a5636", "#93693f", "#5b3f27"
    s = ""
    cx, cy = P(0.95, 0.25)
    s += '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="#000" opacity="0.18"/>' % (cx + 6, cy + 3, 1.15 * UX, 0.55 * UX * 0.6)
    def pieds():
        t = ""
        for u in (0.12, 1.70):
            t += boite(u, 0.0, 0.0, 0.08, 0.50, 0.44, FONTE_CLAIR, FONTE, FONTE_SOMBRE)
            v_dos = 0.0 if not dos else 0.44
            t += boite(u, v_dos, 0.44, 0.08, 0.06, 0.50, FONTE_CLAIR, FONTE, FONTE_SOMBRE)
        return t
    def assise():
        t = ""
        for k in range(4):
            t += boite(0.0, 0.03 + k * 0.118, 0.44, 1.9, 0.095, 0.04, bois_c, bois, bois_s, "#4a321f")
        return t
    def dossier():
        t = ""
        v = -0.02 if not dos else 0.46
        for k in range(3):
            t += boite(0.0, v, 0.58 + k * 0.135, 1.9, 0.04, 0.10, bois_c, bois if dos else bois_c, bois_s, "#4a321f")
        return t
    s += (pieds() + dossier() + assise()) if not dos else (pieds() + assise() + dossier())
    return s, (-0.75, 2.05, -1.35, 1.15)

def boite_lettres():
    bleu, bleu_c, bleu_s = "#27406b", "#3f5c8f", "#182a49"
    s = ombre(0.2, 0.15, 0.2)
    s += boite(0.10, 0.08, 0.0, 0.20, 0.16, 0.85, bleu_c, bleu, bleu_s)            # pied
    s += boite(0.0, 0.0, 0.85, 0.42, 0.32, 0.62, bleu_c, bleu, bleu_s, "#122038")
    s += boite(-0.03, -0.03, 1.47, 0.48, 0.38, 0.06, bleu_c, bleu, bleu_s, "#122038")
    a, b = P(0.06, 0.32, 1.30), P(0.36, 0.32, 1.30)
    s += '<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#0e1830" stroke-width="2.6"/>' % (a[0], a[1], b[0], b[1])
    a, b, c, d = P(0.08, 0.32, 1.18), P(0.34, 0.32, 1.18), P(0.34, 0.32, 0.98), P(0.08, 0.32, 0.98)
    s += poly([a, b, c, d], "#e8e0c8", None, 0, 0.85)                               # plaque des levées (sans texte)
    return s, (-0.55, 0.75, -0.6, 1.65)

def colonne():
    s = ombre(0, 0, 0.75)
    s += cylindre(0, 0, 0.0, 0.72, 0.22, "a", "#2f4a3a", "#4f6f5b", "#1c2c22")
    s += cylindre(0, 0, 0.22, 0.62, 2.55, "b", "#d9cfb4", "#ece4cc", "#a59b80")       # fût couvert d'affiches
    cx, cy0 = P(0, 0, 0.22)
    rx = 0.62 * UX * math.sqrt(2)
    # affiches : aplats de couleurs passées, sans texte, serrés sur la face visible
    affiches = [(-0.92, 0.30, 0.50, 1.05, "#b8483a"), (-0.40, 0.30, 0.42, 0.80, "#d6b64c"), (0.04, 0.30, 0.46, 1.10, "#3f6a8a"),
                (0.52, 0.30, 0.36, 0.70, "#5c7a4a"), (-0.92, 1.42, 0.44, 1.00, "#e6dcc0"), (-0.46, 1.16, 0.48, 1.25, "#7a3f52"),
                (0.04, 1.46, 0.50, 0.95, "#c9823a"), (0.56, 1.06, 0.34, 1.30, "#e6dcc0")]
    for fx, z0, lw, h, col in affiches:
        x0 = cx + fx * rx
        x1 = x0 + lw * rx
        # la courbure du fût : le bas d'une affiche suit l'ellipse
        def yb(x):
            t = max(-1.0, min(1.0, (x - cx) / rx))
            return math.sqrt(1 - t * t) * 0.62 * UY * math.sqrt(2)
        y0 = cy0 - z0 * Z
        pts = [(x0, y0 + yb(x0)), (x1, y0 + yb(x1)), (x1, y0 + yb(x1) - h * Z), (x0, y0 + yb(x0) - h * Z)]
        ombrage = 0.92 - 0.35 * max(0.0, (x0 + x1) / 2 - cx) / rx
        s += poly(pts, col, "#6b6250", 0.6, ombrage)
        s += poly([(x0 + 3, pts[3][1] + 5), (x1 - 3, pts[2][1] + 5), (x1 - 3, pts[2][1] + 5 + h * Z * 0.22), (x0 + 3, pts[3][1] + 5 + h * Z * 0.22)], "#ffffff", None, 0, 0.16)
    s += cylindre(0, 0, 2.77, 0.80, 0.16, "c", "#2f4a3a", "#4f6f5b", "#1c2c22")       # marquise
    # dôme et fleuron
    dx, dy = P(0, 0, 2.93)
    r1 = 0.66 * UX * math.sqrt(2)
    s += '<path d="M%.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z" fill="#2f4a3a"/>' % (dx - r1, dy, dx - r1 * 0.85, dy - 0.55 * Z, dx, dy - 0.72 * Z, dx + r1 * 0.85, dy - 0.55 * Z, dx + r1, dy)
    s += '<path d="M%.1f %.1f Q%.1f %.1f %.1f %.1f L%.1f %.1f Z" fill="#4f6f5b" opacity="0.8"/>' % (dx - r1, dy, dx - r1 * 0.85, dy - 0.55 * Z, dx, dy - 0.72 * Z, dx - r1 * 0.2, dy)
    s += '<rect x="%.1f" y="%.1f" width="5" height="%.1f" fill="#2f4a3a"/><circle cx="%.1f" cy="%.1f" r="4.5" fill="#2f4a3a"/>' % (dx - 2.5, dy - 0.95 * Z, 0.25 * Z, dx, dy - 0.98 * Z)
    return s, (-1.45, 1.7, -1.1, 4.05)

def fontaine():
    s = ombre(0, 0, 0.22)
    s += cylindre(0, 0, 0.0, 0.22, 0.12, "a", "#2f4a3a", "#55755f", "#1c2c22")
    s += cylindre(0, 0, 0.12, 0.13, 0.95, "b", "#2f4a3a", "#55755f", "#1c2c22")
    s += cylindre(0, 0, 1.07, 0.17, 0.07, "c", "#2f4a3a", "#55755f", "#1c2c22")
    x, y = P(0, 0, 1.14)
    s += '<path d="M%.1f %.1f Q%.1f %.1f %.1f %.1f Z" fill="#2f4a3a"/>' % (x - 9, y, x, y - 0.38 * Z, x + 9, y)
    a, b = P(0, 0.13, 0.80), P(0, 0.42, 0.72)
    s += '<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#1c2c22" stroke-width="5" stroke-linecap="round"/>' % (a[0], a[1], b[0], b[1])
    # grille d'écoulement au sol
    g = P(0, 0.48, 0)
    s += '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="#4a4a48" opacity="0.7"/>' % (g[0], g[1], 0.2 * UX, 0.2 * UY)
    return s, (-0.75, 0.8, -0.6, 1.65)

OBJETS = {"reverbere": reverbere(), "banc_face": banc(False), "banc_dos": banc(True), "boite_lettres": boite_lettres(),
          "colonne": colonne(), "fontaine": fontaine()}
for nom, (corps, (gauche, droite, bas, haut)) in OBJETS.items():
    # cadre : largeurs en mètres « à l'écran » (multiples de UX), bas et haut en mètres de hauteur
    x0, x1 = gauche * UX * 1.5, droite * UX * 1.5
    y0, y1 = -haut * Z, -bas * UY * 2.2
    w, h = math.ceil(x1 - x0), math.ceil(y1 - y0)
    svg = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%.1f %.1f %d %d">%s</svg>' % (w, h, x0, y0, w, h, corps)
    p = subprocess.run(["rsvg-convert", "-o", os.path.join(dest, nom + ".png")], input=svg.encode(), capture_output=True)
    if p.returncode:
        sys.exit(nom + " : " + p.stderr.decode())
    print('"%s": Vector2(%.1f, %.1f),   # %d x %d' % (nom, -x0, -y0, w, h))
