# 0.17a1 : la fête foraine de 1962, modélisée pour la caméra du jeu (mêmes outils que les voitures).
#   /tmp/bpyenv/bin/python generer.py <dossier de sortie> [nom…]        puis rendre.sh
# Mètres, longueur le long de X, haut vers +Z. Le matériau « Tôle peinte » se repeint au rendu (--peinture).
import importlib.util, os, sys
import bpy
from math import cos, sin, pi

ICI = os.path.dirname(os.path.abspath(__file__))
sp = importlib.util.spec_from_file_location('gpt', os.path.join(ICI, '..', 'vehicules3d', 'gpt_moderne_elegance', 'generer.py'))
G = importlib.util.module_from_spec(sp)
sp.loader.exec_module(G)

R, MOYEU = 10.0, 11.6           # la grande roue : rayon, hauteur de l'axe
N = 14                          # chevaux, chaises : quatorze, pour huit images de rotation (voir rendre.sh)


def teintes():
    global ROUGE, CREME, BLEU, JAUNE, VERT, BOIS, NOIR, AMPOULE, ACIER, PLANCHER, OR
    ROUGE = G.mat('Rouge forain', (.50, .055, .04), .42, .08)
    CREME = G.mat('Crème forain', (.72, .63, .45), .5, .04)
    BLEU = G.mat('Bleu forain', (.06, .17, .34), .45, .08)
    JAUNE = G.mat('Jaune forain', (.70, .42, .06), .45, .06)
    VERT = G.mat('Vert forain', (.05, .22, .13), .45, .06)
    BOIS = G.mat('Bois forain', (.26, .17, .09), .8)
    NOIR = G.mat('Noir forain', (.04, .04, .045), .6, .2)
    AMPOULE = G.mat('Ampoules', (.95, .82, .45), .25, .0)
    ACIER = G.mat('Acier forain', (.50, .50, .47), .45, .5)
    PLANCHER = G.mat('Plancher', (.33, .27, .19), .8)
    OR = G.mat('Dorure', (.66, .45, .13), .35, .55)


def secteurs(nom, r0, z0, r1, z1, n, mats, dec=0.0, creux=0.0):
    """Un cône ou un anneau découpé en n quartiers de couleurs alternées ; creux : la toile pend entre les baleines."""
    for i in range(n):
        a = 2 * pi * (i + dec) / n
        b = 2 * pi * (i + 1 + dec) / n
        m = (a + b) / 2
        k = 1.0 - creux
        v = [(r0 * cos(a), r0 * sin(a), z0), (r1 * cos(a), r1 * sin(a), z1), (r1 * k * cos(m), r1 * k * sin(m), z1), (r1 * cos(b), r1 * sin(b), z1), (r0 * cos(b), r0 * sin(b), z0)]
        o = G.mesh(nom, v, [(0, 1, 2, 3, 4)], mats[i % len(mats)], False)
        s = o.modifiers.new('Épaisseur', 'SOLIDIFY')
        s.thickness = .04


def disque(nom, r, z, h, m, n=48):
    return G.revolve(nom, (0, 0, z), [(0, 0), (r, 0), (r, h), (0, h)], m, 'z', n)


def pied_de_roue(y):
    for s in (-1, 1):
        G.rod('Jambe', (s * 5.6, y, .25), (s * .35, y * .72, MOYEU), .17, CREME, 10)
        G.rod('Jambe', (s * 3.1, y * 1.25, .25), (s * .15, y * .72, MOYEU), .11, ROUGE, 8)
    for f in (.28, .52, .74):
        x = 5.6 + (.35 - 5.6) * f
        z = .25 + (MOYEU - .25) * f
        yy = y + (y * .72 - y) * f
        G.rod('Traverse', (-x, yy, z), (x, yy, z), .08, CREME, 8)
    G.uv('Palier', (0, y * .72, MOYEU), (.55, .18, .55), ROUGE)
    G.uv('Palier', (0, y * .80, MOYEU), (.30, .20, .30), OR)


def temoin(y):
    G.box('Témoin', (0, y, .005), (.01, .01, .01), NOIR, 0)


def roue_arriere():
    pied_de_roue(-1.75)
    G.rod('Axe', (0, -1.5, MOYEU), (0, 1.5, MOYEU), .20, ACIER, 14)
    G.box('Estrade', (0, 0, .16), (11.6, 4.6, .32), PLANCHER, .03)
    G.box('Bord', (0, 2.32, .17), (11.6, .06, .36), ROUGE, .01)
    G.box('Bord', (0, -2.32, .17), (11.6, .06, .36), ROUGE, .01)


def roue_avant():
    pied_de_roue(1.75)
    temoin(-2.1875)
    for i in range(12):                                   # barrière du quai, et la caisse
        if i in (5, 6):
            continue
        G.rod('Poteau', (-5.5 + i, 2.25, .3), (-5.5 + i, 2.25, 1.25), .035, CREME, 6)
    for a, b in ((-5.5, -1.5), (1.5, 5.5)):
        G.rod('Lisse', (a, 2.25, 1.25), (b, 2.25, 1.25), .04, CREME, 6)
        G.rod('Lisse', (a, 2.25, .8), (b, 2.25, .8), .03, CREME, 6)


def nacelle():
    G.revolve('Cuve', (0, 0, 0), [(0, .0), (.42, .02), (.66, .20), (.74, .55), (.72, .62), (.62, .55), (0, .50)], G.paint, 'z', 24)
    G.rod('Mât', (0, 0, .5), (0, 0, 2.05), .035, ACIER, 8)
    G.revolve('Ombrelle', (0, 0, 1.72), [(0, .42), (.35, .33), (.82, .02), (.80, -.05), (0, .20)], G.paint, 'z', 24)
    G.uv('Boule', (0, 0, 2.18), (.07, .07, .07), OR)
    for a in (.4, 2.2, 4.0):                                 # des voyageurs
        G.uv('Buste', (.30 * cos(a), .30 * sin(a), .75), (.17, .17, .26), [BLEU, CREME, VERT][int(a)% 3])
        G.uv('Tête', (.30 * cos(a), .30 * sin(a), 1.10), (.12, .12, .14), G.mat('Peau', (.55, .34, .22), .7))


def cheval(a, r, z, m):
    c, s = cos(a), sin(a)
    P = lambda t, h, o=0.0: ((r + o) * c - t * s, (r + o) * s + t * c, z + h)       # t : vers l'avant (tangente)
    G.rod('Barre', P(0, -.9), (r * c, r * s, 3.35), .028, OR, 6)
    corps = G.uv('Corps', P(0, 0), (.20, .20, .23), m)
    G.rod('Corps', P(-.36, .0), P(.36, .04), .20, m, 10)
    G.rod('Encolure', P(.34, .05), P(.62, .52), .11, m, 8)
    G.rod('Tête', P(.60, .52), P(.88, .36), .085, m, 8)
    G.rod('Queue', P(-.40, .10), P(-.66, -.22), .05, NOIR, 6)
    for t, b in ((-.30, -.52), (.30, .62)):
        for o in (-.10, .10):
            G.rod('Patte', P(t, -.10, o), P(b, -.55, o), .045, m, 6)
    G.box('Selle', P(0, .20), (.26, .26, .08), ROUGE, .02)


def manege():
    disque('Plateau', 4.3, .0, .32, ROUGE)
    disque('Plancher', 4.2, .30, .06, PLANCHER)
    G.revolve('Mât', (0, 0, 0), [(0, .3), (1.0, .3), (1.0, 3.4), (0, 3.4)], CREME, 'z', N)
    for i in range(N):
        a = 2 * pi * i / N
        G.box('Miroir', (1.03 * cos(a), 1.03 * sin(a), 1.9), (.22, .22, 1.7), BLEU, .02)
        cheval(a, 3.45, 1.45, [CREME][0])
        cheval(a + pi / N, 2.35, 1.30, [CREME][0])
        G.uv('Ampoule', (4.62 * cos(a), 4.62 * sin(a), 3.42), (.09, .09, .09), AMPOULE)
        G.uv('Ampoule', (4.62 * cos(a + pi / N), 4.62 * sin(a + pi / N), 3.42), (.09, .09, .09), AMPOULE)
    secteurs('Toit', .35, 5.5, 4.6, 3.75, 2 * N, [ROUGE, CREME])
    secteurs('Lambrequin', 4.6, 3.75, 4.55, 3.30, 2 * N, [CREME, ROUGE])
    G.uv('Boule', (0, 0, 5.62), (.26, .26, .30), OR)
    G.rod('Flèche', (0, 0, 5.6), (0, 0, 6.5), .035, OR, 6)


def chaises():
    disque('Socle', 1.5, .0, .45, BLEU)
    G.revolve('Mât', (0, 0, 0), [(0, .4), (.62, .4), (.42, 2.2), (.42, 6.4), (0, 6.4)], CREME, 'z', N)
    for i in range(N):
        a = 2 * pi * i / N
        G.box('Filet', (.50 * cos(a), .50 * sin(a), 3.6), (.07, .07, 4.0), ROUGE, 0)
    secteurs('Toit', .3, 7.9, 3.3, 6.9, 2 * N, [BLEU, CREME])
    secteurs('Fronton', 3.3, 6.9, 3.25, 6.25, 2 * N, [CREME, JAUNE])
    secteurs('Dessous', .4, 6.2, 3.25, 6.25, N, [BOIS])
    G.uv('Boule', (0, 0, 8.05), (.24, .24, .28), OR)
    for i in range(N):
        a = 2 * pi * i / N
        c, s = cos(a), sin(a)
        haut, bas = (3.0, 6.3), (5.0, 2.75)                # la force centrifuge écarte les chaises
        for d in (-.16, .16):
            G.rod('Chaîne', (haut[0] * c - d * s, haut[0] * s + d * c, haut[1]), (bas[0] * c - d * s, bas[0] * s + d * c, bas[1] + .55), .014, ACIER, 4)
        G.box('Siège', (bas[0] * c, bas[0] * s, bas[1]), (.42, .42, .07), ROUGE, .02)
        G.uv('Buste', (bas[0] * c, bas[0] * s, bas[1] + .34), (.17, .17, .28), [CREME][0])
        G.uv('Tête', (bas[0] * .985 * c, bas[0] * .985 * s, bas[1] + .74), (.12, .12, .14), G.mat('Peau', (.55, .34, .22), .7))
        G.uv('Ampoule', (3.34 * c, 3.34 * s, 6.22), (.08, .08, .08), AMPOULE)


def lettres(texte, pos, taille, m, rot):
    bpy.ops.object.text_add(location=pos, rotation=rot)
    o = bpy.context.object
    o.data.body = texte
    o.data.size = taille
    o.data.align_x = 'CENTER'
    o.data.align_y = 'CENTER'
    o.data.extrude = .03
    o.data.offset = .012
    o.data.materials.append(m)
    bpy.ops.object.convert(target='MESH')
    return o


def autos():
    L, W, H = 12.0, 7.0, 3.2
    G.box('Piste', (0, 0, .18), (L, W, .36), NOIR, .02)
    G.box('Bord', (0, 0, .30), (L + .5, W + .5, .26), JAUNE, .05)
    G.box('Tôle', (0, 0, .44), (L - .3, W - .3, .04), ACIER, 0)
    for x in (-L / 2, -L / 6, L / 6, L / 2):
        for y in (-W / 2, W / 2):
            G.rod('Colonne', (x, y, .4), (x, y, H), .10, CREME, 10)
            G.uv('Boule', (x, y, H + .95), (.13, .13, .13), AMPOULE)
    G.box('Toit', (0, 0, H + .10), (L + .7, W + .7, .20), CREME, .03)
    for i in range(12):
        G.box('Bande', (-L / 2 + .5 + i * (L / 12), 0, H + .22), (L / 24, W + .5, .04), ROUGE, 0)
    for s in (-1, 1):                                          # le fronton court sur les quatre côtés
        G.box('Fronton', (0, s * (W / 2 + .36), H + .42), (L + .8, .10, .90), BLEU, .02)
        G.box('Fronton', (s * (L / 2 + .36), 0, H + .42), (.10, W + .8, .90), BLEU, .02)
        for i in range(25):
            G.uv('Ampoule', (-L / 2 - .2 + i * (L + .4) / 24, s * (W / 2 + .42), H + .92), (.07, .07, .07), AMPOULE)
        for i in range(15):
            G.uv('Ampoule', (s * (L / 2 + .42), -W / 2 - .2 + i * (W + .4) / 14, H + .92), (.07, .07, .07), AMPOULE)
    lettres('AUTOS TAMPONNEUSES', (0, W / 2 + .43, H + .40), .78, JAUNE, (pi / 2, 0, pi))
    lettres('AUTOS TAMPONNEUSES', (0, -W / 2 - .43, H + .40), .78, JAUNE, (pi / 2, 0, 0))
    lettres('PALACE', (L / 2 + .43, 0, H + .40), .80, JAUNE, (pi / 2, 0, pi / 2))
    lettres('PALACE', (-L / 2 - .43, 0, H + .40), .80, JAUNE, (pi / 2, 0, -pi / 2))
    T = [ROUGE, VERT, JAUNE, BLEU, CREME, ROUGE, VERT, JAUNE]
    for i, (x, y, a) in enumerate([(-4.4, 2.0, .4), (-2.2, 2.4, 2.8), (.6, 1.8, 1.2), (3.2, 2.3, -.5), (4.9, .6, 2.0), (-3.3, -.4, -1.2), (1.8, -.2, .2), (-.6, .3, 3.6)]):
        c, s = cos(a), sin(a)
        o = G.box('Auto', (x, y, .82), (1.75, 1.0, .52), T[i], .20)
        o.rotation_euler[2] = a
        G.rod('Perche', (x - .6 * c, y - .6 * s, 1.0), (x - .75 * c, y - .75 * s, H), .02, ACIER, 5)
        G.uv('Buste', (x, y, 1.25), (.20, .20, .28), [CREME, BLEU, ROUGE][i % 3])
        G.uv('Tête', (x, y, 1.66), (.13, .13, .15), G.mat('Peau', (.55, .34, .22), .7))


def stand(texte, a, b, lots):
    """Une baraque ouverte vers +Y ; a et b : les couleurs de l'auvent."""
    L, W, H = 4.6, 2.3, 2.5
    G.box('Plancher', (0, 0, .10), (L, W, .20), PLANCHER, .02)
    G.box('Fond', (0, -W / 2 + .05, H / 2 + .1), (L, .10, H), a, .01)
    for s in (-1, 1):
        G.box('Joue', (s * (L / 2 - .05), -.15, H / 2 + .1), (.10, W - .3, H), CREME, .01)
    G.box('Comptoir', (0, W / 2 - .18, .62), (L, .36, 1.0), a, .02)
    G.box('Tablette', (0, W / 2 - .16, 1.15), (L + .1, .50, .07), CREME, .01)
    G.box('Toit', (0, -.1, H + .14), (L + .3, W + .1, .12), CREME, .02)
    n = 12
    for i in range(n):                                         # auvent rayé, qui descend vers l'avant
        x0 = -L / 2 - .15 + i * (L + .3) / n
        x1 = x0 + (L + .3) / n
        m = a if i % 2 == 0 else b
        G.mesh('Auvent', [(x0, W / 2 - .1, H + .22), (x1, W / 2 - .1, H + .22), (x1, W / 2 + .95, H - .28), (x0, W / 2 + .95, H - .28)], [(0, 1, 2, 3)], m, False).modifiers.new('E', 'SOLIDIFY').thickness = .03
        G.mesh('Festons', [(x0, W / 2 + .95, H - .28), (x1, W / 2 + .95, H - .28), ((x0 + x1) / 2, W / 2 + .97, H - .56)], [(0, 1, 2)], m, False).modifiers.new('E', 'SOLIDIFY').thickness = .03
    G.box('Enseigne', (0, W / 2 - .10, H + .62), (L * .86, .10, .72), b if b is not CREME else BLEU, .03)
    lettres(texte, (0, W / 2 - .03, H + .60), .58, CREME if b is not JAUNE else ROUGE, (pi / 2, 0, pi))
    for i in range(9):
        G.uv('Ampoule', (-L * .43 + i * L * .86 / 8, W / 2 - .04, H + 1.02), (.07, .07, .07), AMPOULE)
    T = [ROUGE, JAUNE, BLEU, VERT, CREME]
    if lots == 'tir':
        for i in range(9):
            G.revolve('Cible', (-1.9 + i * .47, -W / 2 + .16, 1.75 + .34 * (i % 2)), [(0, 0), (.17, 0), (.17, .04), (0, .04)], T[i % 2 * 4], 'y', 14)
    elif lots == 'lots':
        for i in range(16):
            G.uv('Peluche', (-1.9 + (i % 8) * .54, -W / 2 + .30, 1.35 + .62 * (i // 8)), (.20, .18, .24), T[(i * 2) % 5])
    else:
        for i in range(10):
            G.uv('Barbe à papa', (-1.8 + i * .40, W / 2 - .15, 1.45), (.15, .15, .19), G.mat('Rose', (.72, .34, .38), .8))
            G.rod('Bâton', (-1.8 + i * .40, W / 2 - .15, 1.15), (-1.8 + i * .40, W / 2 - .15, 1.40), .015, CREME, 5)
    G.uv('Buste', (.5, 0, 1.45), (.24, .20, .36), CREME)
    G.uv('Tête', (.5, 0, 1.95), (.14, .14, .16), G.mat('Peau', (.55, .34, .22), .7))


def caravane():
    L, W, H = 5.6, 1.08, 1.15
    rows = [(-L / 2, .95, 1.85, .60), (-L / 2 + .35, .62, 2.35, .98), (-1.0, .55, 2.55, W), (1.0, .55, 2.55, W), (L / 2 - .35, .62, 2.35, .98), (L / 2, .95, 1.85, .60)]
    G.body_loft('Caisse', rows, 4.4, 41, G.paint)
    for s in (-1, 1):
        G.box('Bandeau', (0, s * (W + .005), 1.18), (L - 1.0, .03, .12), CREME, .01)
        for x in (-1.45, 0, 1.45):
            G.box('Vitre', (x, s * (W + .008), 1.80), (.92, .03, .52), G.glass, .02)
        G.tyre('Roue', 0.35, s * (W - .12), .30, .16, s)
    G.rod('Timon', (-L / 2 + .2, 0, .55), (-L / 2 - .9, 0, .45), .05, NOIR, 8)
    G.box('Lanterneau', (0, 0, 2.62), (1.3, .8, .14), CREME, .03)


MODELES = {'roue_arriere': roue_arriere, 'roue_avant': roue_avant, 'nacelle': nacelle, 'manege': manege, 'chaises': chaises, 'autos': autos,
           'stand_tir': lambda: stand('TIR', ROUGE, CREME, 'tir'), 'stand_loterie': lambda: stand('LOTERIE', VERT, JAUNE, 'lots'),
           'stand_confiserie': lambda: stand('CONFISERIE', BLEU, CREME, 'sucre'), 'caravane': caravane}

if __name__ == '__main__':
    sortie = os.path.abspath(sys.argv[1])
    os.makedirs(sortie, exist_ok=True)
    for nom, f in MODELES.items():
        if len(sys.argv) > 2 and nom not in sys.argv[2:]:
            continue
        G.clear()
        G.materials((.5, .06, .05))
        teintes()
        f()
        bpy.ops.object.select_all(action='SELECT')
        bpy.ops.export_scene.gltf(filepath=os.path.join(sortie, nom + '.glb'), export_format='GLB', export_apply=True, export_yup=True)
        print('modèle', nom)
