# 0.15a4 : les carrosseries des années soixante et soixante-dix (jeu complet), dans les quatre séries du jeu.
# Reprend les outils de modélisation des séries « moderne » et « elegance » (gpt_moderne_elegance/generer.py) avec des
# coques tendues, des pavillons à grandes vitres et les détails de chaque époque.
#
#   python3 -m venv /tmp/bpyenv && /tmp/bpyenv/bin/pip install bpy
#   /tmp/bpyenv/bin/python generer.py <dossier de sortie> [nom…]        # noms : moderne60_berline, adler70_coupe…
#
# Mètres, avant vers -X, haut vers +Z (Blender) puis +Y (glTF). Le matériau « Tôle peinte » se repeint au rendu.
import importlib.util, json, os, sys
import bpy
from math import cos, sin, pi

ICI = os.path.dirname(os.path.abspath(__file__))
sp = importlib.util.spec_from_file_location('gpt', os.path.join(ICI, '..', 'gpt_moderne_elegance', 'generer.py'))
G = importlib.util.module_from_spec(sp)
sp.loader.exec_module(G)

CORPS = ['citadine', 'berline', 'break', 'coupe', 'utilitaire']
SERIES = ['moderne', 'elegance', 'montclair', 'adler']
DIMS = {60: {'citadine': (3.50, 1.50, 1.43), 'berline': (4.36, 1.65, 1.43), 'break': (4.50, 1.66, 1.50),
             'coupe': (4.28, 1.64, 1.29), 'utilitaire': (4.20, 1.74, 1.92)},
        70: {'citadine': (3.60, 1.56, 1.37), 'berline': (4.44, 1.71, 1.38), 'break': (4.58, 1.72, 1.45),
             'coupe': (4.30, 1.70, 1.21), 'utilitaire': (4.36, 1.84, 2.02)}}
# Vitrage : base avant, base arrière, haut avant, haut arrière (fractions de la longueur) ; vitres latérales (fractions
# de l'habitacle)
CABINE = {
    60: {'citadine': (.255, .945, .355, .875, [(.075, .53), (.565, .915)]),
         'berline': (.290, .800, .385, .725, [(.075, .475), (.505, .905)]),
         'break': (.285, .968, .375, .925, [(.055, .335), (.355, .605), (.63, .945)]),
         'coupe': (.345, .870, .455, .665, [(.09, .62), (.655, .865)]),
         'utilitaire': (.225, .972, .305, .955, [(.055, .30)])},
    70: {'citadine': (.265, .965, .400, .835, [(.085, .56), (.59, .90)]),
         'berline': (.300, .815, .425, .725, [(.085, .48), (.505, .905)]),
         'break': (.295, .975, .415, .905, [(.065, .345), (.365, .61), (.635, .945)]),
         'coupe': (.350, .930, .495, .665, [(.10, .66)]),
         'utilitaire': (.045, .978, .150, .970, [(.05, .245)])}}
# Hauteurs de caisse le long de la voiture, en fraction de la ceinture : bout du capot, bas du pare-brise, malle, poupe
PROFIL = {60: {'citadine': (.86, .99, .98, .95), 'berline': (.90, .99, .975, .93), 'break': (.90, .99, .98, .95),
               'coupe': (.86, .99, .97, .91), 'utilitaire': (.88, .99, .98, .96)},
          70: {'citadine': (.76, .985, .98, .95), 'berline': (.78, .985, 1.0, .97), 'break': (.78, .985, .99, .97),
               'coupe': (.70, .97, 1.0, .97), 'utilitaire': (.92, 1.0, 1.0, .98)}}


def lin(rows, x):
    if x <= rows[0][0]:
        return rows[0][1:]
    for a, b in zip(rows, rows[1:]):
        if x <= b[0]:
            t = (x - a[0]) / (b[0] - a[0])
            return [a[k] + t * (b[k] - a[k]) for k in range(1, len(a))]
    return rows[-1][1:]


def coque(nom, rows, exp, matl):
    """Caisse aux lignes tendues : sections en superellipse, profil en segments droits (les arêtes restent nettes)."""
    x0, x1 = rows[0][0], rows[-1][0]
    xs = sorted(set([round(x0 + i / 56 * (x1 - x0), 4) for i in range(57)] + [round(r[0], 4) for r in rows]))
    xs = [x for i, x in enumerate(xs) if i == 0 or x - xs[i - 1] > .004 or x in [round(r[0], 4) for r in rows]]
    n = 44
    anneaux = []
    for x in xs:
        lo, hi, w = lin(rows, x)
        anneaux.append([(x, w * G.sgnpow(cos(2 * pi * j / n), 2 / exp),
                         (lo + hi) / 2 + (hi - lo) / 2 * G.sgnpow(sin(2 * pi * j / n), 2 / exp)) for j in range(n)])
    return G.loft(nom, anneaux, matl)


def flanc(rows, x, z, exp):
    lo, hi, w = lin(rows, x)
    t = max(-.998, min(.998, (z - (lo + hi) / 2) / ((hi - lo) / 2)))
    return w * (1 - abs(t) ** exp) ** (1 / exp)


def roue(nom, x, y, r, s, an, serie, fam):
    """Pneu, jante en tôle : enjoliveur chromé dans les années 60, jante ajourée sans enjoliveur ensuite."""
    t = .175 if an == 60 else .19
    rac = G.zroot(nom, (x, y, r))
    c = (x, y, r)
    p = [(.62 * r, -t * .47), (.82 * r, -t * .51), (.96 * r, -t * .42), (r, -t * .24), (r, t * .24), (.96 * r, t * .42),
         (.82 * r, t * .51), (.62 * r, t * .47), (.62 * r, -t * .47)]
    pieces = [G.revolve('Pneu', c, p, G.rubber, 'y', 36)]
    pieces.append(G.revolve('Jante', c, [(0, s * t * .40), (.36 * r, s * t * .46), (.60 * r, s * t * .54), (.645 * r, s * t * .47),
                                       (.63 * r, s * t * .34)], G.rim, 'y', 32))
    if an == 60:
        pieces.append(G.uv('Enjoliveur', (x, y + s * t * .52, r), (.40 * r, t * .12, .40 * r), G.chrome))
    else:
        pieces.append(G.uv('Moyeu', (x, y + s * t * .50, r), (.15 * r, t * .10, .15 * r), G.gasket))
        k = 5 if fam == 'coupe' else 8
        for i in range(k):
            a = 2 * pi * i / k
            pieces.append(G.uv('Ajour', (x + .42 * r * cos(a), y + s * t * .49, r + .42 * r * sin(a)),
                             ((.13 if k == 5 else .085) * r, .012, (.13 if k == 5 else .085) * r), G.gasket))
    for o in pieces:
        G.parent(o, rac)


def face_avant(x, W, z, an, serie, fam):
    """Calandre, phares et pare-chocs. x : le nez ; z : le milieu de la face."""
    h = .20 if an == 60 else (.165 if fam != 'coupe' else .12)
    if fam == 'utilitaire' and an == 70:
        h = .19
    noir = G.grille
    large = W * (1.70 if an == 70 else 1.62)
    if serie == 'montclair' and an == 70:
        # une fente étroite sous le capot, la tôle descend entre les phares
        G.box('Fente', (x, 0, z - h * .15), (.05, W * .95, h * .42), noir, .008)
    else:
        G.box('Masque', (x, 0, z), (.05, large, h), noir, .012)
        n = {'moderne': 4, 'elegance': 6, 'montclair': 3, 'adler': 5}[serie]
        barre = G.chrome if an == 60 or serie in ('elegance', 'adler') else G.steel
        for j in range(n):
            zz = z - h * .36 + j * h * .72 / (n - 1)
            G.rod('Lame', (x - .028, -large * .47, zz), (x - .028, large * .47, zz), .0075 if n > 4 else .010, barre, 8)
        if serie == 'elegance':
            G.box('Pont central', (x - .034, 0, z), (.03, .055 if an == 60 else .035, h * 1.04), G.chrome, .008)
        if an == 60 or serie == 'elegance':
            for s in (-1, 1):
                G.rod('Jonc', (x - .022, -large * .5, z + s * h * .5), (x - .022, large * .5, z + s * h * .5), .011, G.chrome, 8)
    rond = an == 60 or serie == 'adler'
    double = serie == 'elegance' or (serie == 'adler' and (an == 70 or fam in ('berline', 'break', 'coupe')))
    for s in (-1, 1):
        if rond:
            r = h * (.44 if double else .56)
            for k in range(2 if double else 1):
                y = s * (W * .80 - k * r * 2.25)
                G.uv('Cerclage phare', (x - .020, y, z), (.040, r * 1.10, r * 1.10), G.chrome)
                G.uv('Optique', (x - .048, y, z), (.026, r * .90, r * .90), G.lamp)
        else:
            l = W * (.40 if not double else .50)
            y = s * (W * .82 - l / 2)
            G.box('Cerclage phare', (x - .012, y, z), (.05, l + .02, h * .84), G.chrome if serie == 'elegance' else noir, .010)
            G.box('Optique', (x - .034, y, z), (.03, l, h * .66), G.lamp, .012)
            if double:
                G.box('Montant', (x - .046, y, z), (.02, .018, h * .70), noir, .002)
        # clignotants
        G.box('Clignotant', (x + .012, s * W * (.80 if an == 60 else .84), z - h * (.86 if an == 60 else .80)), (.05, .13, .045), G.orange, .010)


def lames(x, W, z, an, serie, cote):
    """Pare-chocs : lame chromée mince (60), caoutchouc ou métal fin (70). cote : -1 à l'avant, 1 à l'arrière."""
    souple = an == 70 and serie in ('moderne', 'montclair')
    m = G.gasket if souple else G.chrome
    haut = .115 if souple else (.075 if an == 60 else .070)
    G.box('Pare-chocs', (x + cote * .045, 0, z), (.085, W * 1.93, haut), m, .026)
    for s in (-1, 1):
        G.box('Retour', (x - cote * .10, s * W * .955, z), (.27, .05, haut * .96), m, .018)
    if an == 70 and not souple:
        G.box('Bourrelet', (x + cote * .092, 0, z), (.02, W * 1.86, .026), G.gasket, .006)
    if an == 60 and serie == 'adler':
        for s in (-1, 1):
            G.uv('Butoir', (x + cote * .09, s * W * .42, z + .01), (.04, .035, .075), G.chrome)


def voiture(an, serie, fam):
    L, larg, H = DIMS[an][fam]
    if serie == 'adler':
        L, larg = L * 1.02, larg * 1.012
    W = larg / 2
    axe = lambda q: (q - .5) * L
    fourgon = fam == 'utilitaire'
    r = {'citadine': .275, 'coupe': .295 if an == 60 else .285, 'utilitaire': .32}.get(fam, .305)
    lo = .185
    ceint = H * {60: {'coupe': .635, 'utilitaire': .50}, 70: {'coupe': .655, 'utilitaire': .52}}[an].get(fam, .615 if an == 60 else .635)
    f, b, u, v, vitres = CABINE[an][fam]
    nez, base, malle, poupe = PROFIL[an][fam]
    if serie == 'montclair' and fam == 'berline':       # Montclair : berlines à hayon, l'arrière descend d'un trait
        b, v = (.935, .715) if an == 60 else (.955, .730)
        vitres = [(.07, .40), (.425, .74), (.765, .90)]
    if serie == 'adler' and fam == 'berline':           # Adler : la malle longue des voitures de notable
        b, v = b - .02, v - .012
    if serie == 'elegance' and fam == 'coupe' and an == 60:
        b, v = .80, .665
        vitres = [(.09, .86)]
    exp = 5.2 if an == 60 else 7.5
    if serie == 'montclair' and an == 60:
        exp = 4.2
    cap = f if f > .1 else .1
    rows = [(.010, lo + .13, ceint * nez * .90, .86), (.016, lo + .07, ceint * nez * .965, .94), (.040, lo + .02, ceint * nez, .975),
            (min(.16, cap * .7), lo, ceint * (nez + (base - nez) * (.50 if an == 60 else .72 if fam == 'coupe' else .50)), .995), (cap, lo, ceint * base, 1.0),
            (.55, lo, ceint, 1.0), (min(b, .90), lo, ceint * (malle + 1.0) / 2, 1.0), (.945, lo + .02, ceint * malle, .985),
            (.972, lo + .05, ceint * poupe, .96), (.985, lo + .09, ceint * poupe * .97, .93), (.990, lo + .15, ceint * poupe * .90, .86)]
    rows = [(axe(q), a, h, w * W) for q, a, h, w in rows]
    caisse = coque('Coque', rows, exp, G.paint)
    av, ar = {'citadine': (.185, .815), 'coupe': (.20, .80), 'utilitaire': (.19, .80)}.get(fam, (.185, .795))
    if fourgon and an == 70:
        av, ar = .175, .79
    essieux = [axe(av), axe(ar)]
    for x in essieux:
        G.cut_arch(caisse, x, r, larg)
    # habitacle
    pied = ceint * (.90 if not fourgon else .94)
    z = lambda t: pied + t * (H - pied)
    w = .955 if fourgon else (.895 if an == 60 else .905)
    k = w - (.030 if fourgon else (.105 if an == 60 else .135))
    if fam == 'coupe':
        k -= .03
    cab = [(0, f - .010, b + .006, w * .985), (.15, f, b, w), (.47, f + (u - f) * .5, b + (v - b) * .5, (w + k) / 2 + .006),
           (.80, u, v, k), (.90, u + .014, v - .012, k - .028), (.965, u + .032, v - .028, k - .085), (1, u + .062, v - .055, k - .20)]
    cr = [(z(t), axe(a), axe(d), W * y) for t, a, d, y in cab]
    ex = (7.0 if an == 60 else 9.0) if not fourgon else 11.0
    vieux_chrome = G.chrome
    if an == 70 and serie in ('moderne', 'montclair'):
        G.chrome = G.gasket                              # entourages de vitres noirs
    pav, cote, bout = G.cabin('Pavillon', cr, ex)
    if serie == 'elegance':
        toit = G.mat('Pavillon ivoire', (.90, .792, .584), .32, .1) if an == 60 else G.mat('Toit vinyle', (.030, .027, .025), .78)
        pav.data.materials.append(toit)
        for pol in pav.data.polygons:
            if pol.center.z > z(.79):
                pol.material_index = 1
    bas, haut = z(.215 if not fourgon else .16), z(.765)
    if fourgon:
        haut = z(.70)
        bas = z(.12)
    for s in (-1, 1):
        proj = lambda q, h, off, s=s: cote(q, h, s, off)
        for j, (a, d) in enumerate(vitres):
            G.rect_patch('Vitre %d' % j, a, d, bas, haut, proj)
        if fourgon:
            lignes = 9 if serie in ('moderne', 'adler') else 4
            for i in range(lignes):                       # flancs nervurés
                hh = z(.10 + i * .62 / (lignes - 1))
                G.curve('Nervure', [proj(.36 + t * .57 / 24, hh, .004) for t in range(25)], .011, G.paint)
            for q in (.33, .60):
                G.curve('Porte', [proj(q, z(.04 + i * .80 / 16), .006) for i in range(17)], .006, G.seam)
        # portes
        coupures = [vitres[0][0] - .02] + [(vitres[i][1] + vitres[i + 1][0]) / 2 for i in range(len(vitres) - 1)]
        coupures.append(vitres[-1][1] + .015)
        coupures = coupures[:3] if fam in ('berline', 'break') else coupures[:2]
        for j, q in enumerate(coupures):
            x = axe(f + (b - f) * q)
            path = []
            for i in range(19):
                h = lo + .06 + i * (ceint * .95 - lo - .06) / 18
                if all((x - xx) ** 2 + (h - r) ** 2 > (1.16 * r) ** 2 for xx in essieux):
                    path.append((x, s * (flanc(rows, x, h, exp) + .004), h))
            if len(path) > 1:
                G.curve('Joint porte', path, .0042, G.seam)
            if j:
                hh = ceint * .86
                xx = x - .085
                G.box('Poignée', (xx, s * (flanc(rows, xx, hh, exp) + .010), hh), (.12, .022, .026), vieux_chrome if an == 60 or serie in ('elegance', 'adler') else G.gasket, .006)
        # moulure de flanc
        hh = ceint * (.80 if an == 60 else .60)
        qs = [.05 + i * .915 / 40 for i in range(41)]
        pts = [(axe(q), s * (flanc(rows, axe(q), hh, exp) + .008), hh) for q in qs
               if all((axe(q) - xx) ** 2 + (hh - r) ** 2 > (1.17 * r) ** 2 for xx in essieux)]
        if an == 60 and serie != 'montclair':
            G.curve('Filet', pts, .010, vieux_chrome)
        elif an == 70 and not (fourgon and serie == 'montclair'):
            # baguette de protection : en segments, coupée aux passages de roue
            seg = [pts[0]]
            for p in pts[1:]:
                if p[0] - seg[-1][0] > .16:
                    if len(seg) > 1:
                        G.curve('Baguette', seg, .017, G.gasket)
                    seg = []
                seg.append(p)
            if len(seg) > 1:
                G.curve('Baguette', seg, .017, G.gasket)
        if serie == 'adler' and an == 60 and fam in ('berline', 'coupe'):
            # petits ailerons : l'aile arrière dépasse la malle
            ail = coque('Aileron', [(axe(q), ceint * .80, hz * ceint, y) for q, hz, y in
                                    [(.70, .95, .030), (.82, 1.03, .042), (.95, 1.085, .040), (.985, 1.075, .026)]], 3.2, G.paint)
            ail.location.y = s * W * .905
    if fourgon:                                          # gorges du toit
        for i in range(5):
            y = W * (-.56 + i * .28)
            G.rod('Gorge', (axe(u + .10), y, H - .002), (axe(v - .08), y, H - .002), .011, G.paint if serie != 'elegance' else toit, 8)
    for s in (-1, 1):
        p = lambda q, h, off, s=s: bout(q, h, s, off)
        if s == 1 and fourgon:
            G.curve('Portes arrière', [p(0, z(.04 + i * .80 / 18), .010) for i in range(19)], .008, G.seam)
            for c in (-1, 1):
                G.rect_patch('Lunette %d' % c, .12 if c > 0 else -.78, .78 if c > 0 else -.12, z(.22), haut, p)
        else:
            G.rect_patch('Pare-brise' if s == -1 else 'Lunette', -.86, .86, bas, haut, p)
    for c in (-1, 1):                                     # essuie-glaces
        G.curve('Essuie-glace', [bout(c * .40 + t * .34 / 6, bas + (haut - bas) * (.06 + t * .05), -1, .026) for t in range(7)], .007, G.gasket)
    G.chrome = vieux_chrome
    for i, x in enumerate(essieux):
        for s in (-1, 1):
            roue('Roue_' + ('AV' if i == 0 else 'AR') + '_' + ('G' if s == -1 else 'D'), x, s * (W - .10), r, s, an, serie, fam)
    # faces avant et arrière
    xn, xp = axe(.013), axe(.988)
    hn = ceint * nez
    zf = hn * (.76 if an == 60 else .80)
    if fourgon and an == 70:
        zf = hn * .66
    face_avant(xn, W, zf, an, serie, fam)
    zp = max(lo + .15, zf - (.27 if an == 60 else .235))
    lames(xn, W, zp, an, serie, -1)
    hq = ceint * poupe
    zr = hq * .74
    for s in (-1, 1):
        if fourgon or fam == 'break':
            G.box('Feu', (xp + .008, s * W * .845, hq * .80), (.05, .10, .27), G.rear_lamp, .014)
        elif an == 60 and serie == 'moderne' or fam == 'citadine' and an == 60:
            G.uv('Feu cerclé', (xp, s * W * .72, zr), (.035, .085, .085), G.chrome)
            G.uv('Feu', (xp + .020, s * W * .72, zr), (.030, .066, .066), G.rear_lamp)
        elif an == 60 and serie == 'adler':
            G.box('Feu haut', (axe(.985), s * W * .905, ceint * .94), (.05, .055, .20), G.rear_lamp, .014)
        else:
            l = W * (.46 if an == 70 else .36)
            G.box('Feu', (xp + .010, s * (W * .90 - l / 2), zr), (.05, l, .125 if an == 70 else .11), G.rear_lamp, .012)
            G.box('Clignotant arrière', (xp + .013, s * (W * .90 - .05), zr), (.05, .08, .11 if an == 70 else .095), G.orange, .010)
    lames(xp, W, zp + .01, an, serie, 1)
    G.box('Plaque vierge', (xp + .03, 0, zr - .02), (.02, .42, .10), G.cream, .006)
    # capot : arête centrale ou prise d'air
    if an == 60 and not fourgon and serie in ('elegance', 'adler'):
        G.curve('Filet de capot', [(axe(q), 0, lin(rows, axe(q))[1] + .005) for q in [.05 + i * (f - .06) / 22 for i in range(23)]], .006, G.chrome)
    if fam == 'coupe' and serie in ('moderne', 'adler'):
        q = .20 if an == 60 else .24
        G.box('Prise d’air', (axe(q), 0, lin(rows, axe(q))[1] + .012), (.42, .42, .045), G.paint if an == 60 else G.gasket, .018)
    if fam == 'coupe' and an == 70:
        G.box('Becquet', (axe(.962), 0, ceint * malle + .035), (.17, W * 1.62, .035), G.gasket if serie != 'elegance' else G.paint, .012)
        for i in range(5 if serie == 'moderne' else 0):   # persiennes de lunette
            t = .20 + i * .12
            G.curve('Persienne', [bout(-.80 + n * 1.6 / 14, z(t), 1, .030) for n in range(15)], .018, G.gasket)
    if fam == 'break':
        if serie == 'moderne':
            for s in (-1, 1):
                G.rod('Longeron', (axe(.46), s * W * .60, H + .05), (axe(.86), s * W * .60, H + .05), .015, G.chrome if an == 60 else G.gasket)
                for q in (.46, .66, .86):
                    G.rod('Pied', (axe(q), s * W * .60, H - .06), (axe(q), s * W * .60, H + .05), .013, G.chrome if an == 60 else G.gasket)
            for i in range(6):
                xx = axe(.48 + i * .072)
                G.rod('Traverse', (xx, -W * .60, H + .035), (xx, W * .60, H + .035), .010, G.chrome if an == 60 else G.gasket)
        elif serie == 'elegance':
            G.box('Toit ouvrant', (axe(.50), 0, H - .004), (.62, .80, .028), G.glass, .012)
    if fam == 'citadine' and serie == 'moderne' and an == 60:
        G.box('Toit de toile', (axe(.60), 0, H - .004), (.92, .84, .030), G.gasket, .012)
    if fam == 'citadine' and serie == 'adler' and an == 70:
        G.box('Toit ouvrant', (axe(.56), 0, H - .004), (.50, .74, .028), G.gasket, .012)


def creer(nom, sortie):
    serie, fam = nom.split('_')
    an = int(serie[-2:])
    G.clear()
    G.materials((.014, .146, .066))
    G.rim = G.mat('Jante acier', (.52, .54, .55) if an == 60 else (.40, .42, .43), .42, .35)
    G.grille = G.mat('Fond de calandre', (.018, .020, .018), .6)
    G.lamp = G.mat('Phares verre', (.86, .85, .78), .18, .10)
    voiture(an, serie[:-2], fam)
    exporter(nom, sortie)


def exporter(nom, sortie):
    rac = G.zroot(nom)
    bpy.context.view_layer.update()
    for o in list(bpy.context.scene.objects):
        if o != rac and o.parent is None:
            G.parent(o, rac)
    for o in list(rac.children_recursive):
        if o.type not in {'MESH', 'CURVE'}:
            continue
        bpy.ops.object.select_all(action='DESELECT')
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.convert(target='MESH')
    for groupe in [rac] + [o for o in rac.children if o.type == 'EMPTY']:
        membres = [o for o in groupe.children if o.type == 'MESH']
        if not membres:
            continue
        bpy.ops.object.select_all(action='DESELECT')
        for o in membres:
            o.select_set(True)
        bpy.context.view_layer.objects.active = membres[0]
        bpy.ops.object.join()
    bpy.ops.object.select_all(action='DESELECT')
    for o in [rac] + list(rac.children_recursive):
        o.select_set(True)
    bpy.context.view_layer.objects.active = rac
    bpy.ops.export_scene.gltf(filepath=os.path.join(sortie, nom + '.glb'), export_format='GLB', use_selection=True,
                              export_yup=True, export_apply=True)
    print('OK', nom, flush=True)


if __name__ == '__main__':
    sortie = os.path.abspath(sys.argv[1])
    os.makedirs(sortie, exist_ok=True)
    for an in (60, 70):
        for serie in SERIES:
            for fam in CORPS:
                nom = '%s%d_%s' % (serie, an, fam)
                if len(sys.argv) < 3 or nom in sys.argv[2:] or serie + str(an) in sys.argv[2:]:
                    creer(nom, sortie)
