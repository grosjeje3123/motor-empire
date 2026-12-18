#!/usr/bin/env python3
"""Pictogrammes de la barre des bâtiments et emblèmes de marque : SVG écrits ici, PNG blancs sur fond
transparent (teintés dans le jeu). Demande rsvg-convert."""
import math, os, subprocess, sys
ici = os.path.dirname(os.path.abspath(__file__))
racine = os.path.join(ici, "..", "..", "assets")

ICONES = {
    "ville": "M3 21V10l5-3v14M8 21V4l7 3v14M15 21V11l6 2v8M2 21h20",
    "usine": "M3 21V11l5 3v-3l5 3v-3l5 3V5h3v16zM7 17h2M12 17h2M17 17h2",
    "etudes": "M12 3v4M12 7l-6 14M12 7l6 14M8 15h8M10 3h4",
    "reseau": "M3 10l2-5h14l2 5M4 10v10h16V10M3 10h18M9 20v-6h6v6",
    "catalogue": "M4 5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2zM4 19V5M9 8h6M9 12h6",
    "finances": "M3 9l9-5 9 5M5 9v9M9 9v9M15 9v9M19 9v9M3 20h18",
    "equipe": "M8 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6M2 20c0-3 3-5 6-5s6 2 6 5M17 11a2.5 2.5 0 1 0 0-5M16 15c3 0 6 2 6 5",
}

def pol(cx, cy, r, n, a0=-90.0):
    return " ".join("%.2f,%.2f" % (cx + r * math.cos(math.radians(a0 + 360.0 * i / n)), cy + r * math.sin(math.radians(a0 + 360.0 * i / n))) for i in range(n))

def etoile(cx, cy, r1, r2, n, a0=-90.0):
    pts = []
    for i in range(2 * n):
        r = r1 if i % 2 == 0 else r2
        a = math.radians(a0 + 180.0 * i / n)
        pts.append("%.2f,%.2f" % (cx + r * math.cos(a), cy + r * math.sin(a)))
    return " ".join(pts)

def engrenage():
    d = []
    n = 10
    for i in range(n):
        a = 360.0 * i / n
        for da, r in ((-9, 34), (-6, 44), (6, 44), (9, 34)):
            t = math.radians(a + da)
            d.append("%.2f,%.2f" % (50 + r * math.cos(t), 50 + r * math.sin(t)))
    return '<polygon points="%s"/><circle cx="50" cy="50" r="13" fill="#000"/>' % " ".join(d)

def soleil():
    s = '<path d="M14 70a36 36 0 0 1 72 0z"/>'
    for i in range(7):
        t = math.radians(180 + 30 * i)
        x1, y1 = 50 + 42 * math.cos(t), 70 + 42 * math.sin(t)
        x2, y2 = 50 + 56 * math.cos(t), 70 + 56 * math.sin(t)
        s += '<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#fff" stroke-width="6" stroke-linecap="round"/>' % (x1, y1, x2, y2)
    return s + '<rect x="8" y="76" width="84" height="7" rx="2"/>'

def laurier():
    s = ""
    for cote in (-1, 1):
        for i in range(7):
            t = math.radians(90 + cote * (22 + 23 * i))
            x, y = 50 + 34 * math.cos(t), 52 + 34 * math.sin(t)
            rot = math.degrees(t) + cote * 62
            s += '<ellipse cx="%.1f" cy="%.1f" rx="11" ry="4.6" transform="rotate(%.1f %.1f %.1f)"/>' % (x, y, rot, x, y)
    return s + '<polygon points="%s"/>' % etoile(50, 50, 15, 6.4, 5)

EMBLEMES = {
    # écu barré
    "ecu": '<path d="M16 12h68v34c0 24-16 38-34 44C32 84 16 70 16 46z"/><path d="M22 60 78 20v14L28 70z" fill="#000"/>',
    "engrenage": engrenage(),
    "soleil": soleil(),
    "laurier": laurier(),
    # tour crénelée
    "tour": '<path d="M26 12h10v10h9V12h10v10h9V12h10v24l-8 8v34h8v10H26V78h8V44l-8-8z"/><path d="M44 88V68a6 6 0 0 1 12 0v20z" fill="#000"/>',
    # chouette (l'oiseau de Minerve)
    "chouette": '<path d="M18 16l14 8c11-6 25-6 36 0l14-8-4 22c3 6 4 12 4 18 0 20-14 32-32 32S18 76 18 56c0-6 1-12 4-18z"/>'
                '<circle cx="36" cy="44" r="12.5" fill="#000"/><circle cx="64" cy="44" r="12.5" fill="#000"/>'
                '<circle cx="36" cy="44" r="5.5"/><circle cx="64" cy="44" r="5.5"/>'
                '<path d="M50 52l-6 10h12z" fill="#000"/>',
    "ancre": '<circle cx="50" cy="19" r="9"/><circle cx="50" cy="19" r="4" fill="#000"/><rect x="46" y="26" width="8" height="58"/>'
             '<rect x="32" y="36" width="36" height="8" rx="2"/>'
             '<path d="M14 58c2 20 16 32 36 32s34-12 36-32l-12 6c-3 10-11 16-24 16s-21-6-24-16z"/>',
    # rose des vents
    "rose": '<polygon points="%s"/><polygon points="%s" fill="#000"/><polygon points="%s"/><circle cx="50" cy="50" r="5" fill="#000"/>'
            % (etoile(50, 50, 30, 9, 4, -45), etoile(50, 50, 31, 8, 4, -45), etoile(50, 50, 44, 9, 4)),
}

def rendre(svg, sortie, px):
    p = subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px), "-o", sortie], input=svg.encode(), capture_output=True)
    if p.returncode:
        sys.exit(p.stderr.decode())

for nom, d in ICONES.items():
    svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="%s" fill="none" stroke="#fff" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/></svg>' % d
    rendre(svg, os.path.join(racine, "icones", nom + ".png"), 96)
for nom, corps in EMBLEMES.items():
    # le noir sert de « trou » : masque, pour que l'emblème reste d'une seule teinte une fois coloré
    svg = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><defs><mask id="m"><rect width="100" height="100" fill="#000"/>'
           '<g fill="#fff">%s</g></mask></defs><rect width="100" height="100" fill="#fff" mask="url(#m)"/></svg>') % corps
    rendre(svg, os.path.join(racine, "emblemes", nom + ".png"), 192)
print("fini")
