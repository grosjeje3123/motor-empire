# 0.18a2 : la péniche des villes de rivière (gabarit Freycinet, 38,5 m sur 5 m), modélisée pour la caméra du jeu.
#   /tmp/bpyenv/bin/python generer.py <dossier de sortie>        puis rendre.sh
# Mètres, longueur le long de X (l'avant vers +X), haut vers +Z ; la ligne d'eau est à z = 0. La coque se repeint (--peinture).
import importlib.util, os, sys, random
import bpy
from math import cos, sin, pi

ICI = os.path.dirname(os.path.abspath(__file__))
sp = importlib.util.spec_from_file_location('gpt', os.path.join(ICI, '..', 'vehicules3d', 'gpt_moderne_elegance', 'generer.py'))
G = importlib.util.module_from_spec(sp)
sp.loader.exec_module(G)
L, W = 38.5, 2.5


def teintes():
    global COQUE, PONT, CREME, BOIS, NOIR, CHARBON, BACHE, ACIER, ROUGE, VERT
    COQUE = G.mat('Coque goudronnée', (.030, .030, .034), .7)
    PONT = G.mat('Pont', (.20, .19, .17), .8)
    CREME = G.mat('Crème marine', (.70, .64, .50), .55)
    BOIS = G.mat('Bois verni', (.30, .16, .07), .5)
    NOIR = G.mat('Noir marine', (.04, .04, .045), .6, .2)
    CHARBON = G.mat('Charbon', (.028, .028, .030), .95)
    BACHE = G.mat('Écoutilles', (.33, .30, .24), .85)
    ACIER = G.mat('Acier marine', (.42, .42, .40), .5, .4)
    ROUGE = G.mat('Rouge marine', (.42, .05, .04), .5)
    VERT = G.mat('Vert marine', (.06, .20, .12), .5)


def section(xs, z0, z1, m, nom, retrait=0.0):
    """Une tranche de coque : le contour vu de dessus (xs : [(x, demi-largeur)…]) extrudé de z0 à z1."""
    haut = [(x, w - retrait) for x, w in xs] + [(x, -(w - retrait)) for x, w in reversed(xs)]
    n = len(haut)
    v = [(x, y, z0) for x, y in haut] + [(x, y, z1) for x, y in haut]
    f = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    me = bpy.data.meshes.new(nom)
    me.from_pydata(v, [], f)
    me.update()
    o = bpy.data.objects.new(nom, me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(m)
    return o


def contour():
    xs = []
    for k in range(9):                       # l'arrière, rond et plein
        a = pi / 2 * k / 8
        xs.append((-L / 2 + 1.7 * (1 - sin(a)) if k else -L / 2 + 1.7, W * (1 - .0 * a)))
    xs = [(-L / 2, .9), (-L / 2 + .25, 1.55), (-L / 2 + .7, 2.05), (-L / 2 + 1.5, 2.4), (-L / 2 + 2.6, W)]
    xs += [(L / 2 - 2.6, W), (L / 2 - 1.5, 2.35), (L / 2 - .8, 1.9), (L / 2 - .3, 1.25), (L / 2, .5)]
    return xs


def peniche(charge):
    c = contour()
    section(c, -.15, .95, COQUE, 'Coque')
    section(c, .95, 1.22, G.paint, 'Lisse')
    section(c, 1.22, 1.30, CREME, 'Liston')
    section(c, 1.30, 1.33, PONT, 'Pont', .10)
    # la cale : hiloires, puis charbon ou écoutilles de bois
    x0, x1 = -9.8, 14.6
    for s in (-1, 1):
        G.box('Hiloire', ((x0 + x1) / 2, s * 1.92, 1.62), (x1 - x0, .10, .62), NOIR, .01)
    for x in (x0, x1):
        G.box('Hiloire', (x, 0, 1.62), (.10, 3.94, .62), NOIR, .01)
    if charge == 'charbon':
        r = random.Random(3)
        G.box('Fond', ((x0 + x1) / 2, 0, 1.60), (x1 - x0 - .1, 3.80, .50), CHARBON, .01)
        for k in range(9):
            x = x0 + 1.6 + k * (x1 - x0 - 3.2) / 8
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=1.0, location=(x, r.uniform(-.12, .12), 1.72))
            o = bpy.context.object
            o.scale = (r.uniform(1.7, 2.1), 1.72, r.uniform(.75, 1.05))
            for v in o.data.vertices:
                v.co *= 1 + r.uniform(-.045, .045)
            o.data.materials.append(CHARBON)
    else:
        n = 22
        for k in range(n):
            x = x0 + (k + .5) * (x1 - x0) / n
            for s in (-1, 1):
                b = G.box('Écoutille', (x, s * .96, 2.12), ((x1 - x0) / n - .05, 2.02, .07), BACHE, .01)
                bpy.context.object.rotation_euler[0] = -s * .22
        G.box('Faîte', ((x0 + x1) / 2, 0, 2.36), (x1 - x0, .16, .10), BOIS, .01)
    # à l'arrière : le logement et la marquise du marinier ; devant, le rouf d'avant et le guindeau
    G.box('Logement', (-13.0, 0, 1.95), (4.6, 3.7, 1.20), CREME, .06)
    G.box('Toit du logement', (-13.0, 0, 2.60), (4.8, 3.9, .12), VERT, .04)
    G.box('Marquise', (-16.2, 0, 2.55), (1.9, 3.1, 2.40), BOIS, .05)
    for s in (-1, 1):
        G.box('Vitre', (-16.2, s * 1.56, 3.05), (1.5, .03, .80), G.glass, .02)
        for x in (-14.4, -13.0, -11.6):
            G.box('Hublot', (x, s * 1.86, 2.02), (.62, .03, .42), G.glass, .02)
        G.box('Rideau', (-13.0, s * 1.865, 1.50), (4.4, .02, .16), VERT, .01)
        for x in (-6.0, 2.0, 10.0):
            G.tyre('Défense', x, s * (W + .02), .72, .16, s)
        for x in (-17.6, 16.4):
            G.rod('Bitte', (x, s * 1.25, 1.33), (x, s * 1.25, 1.75), .13, NOIR, 10)
    for x in (-15.23, -17.17):
        G.box('Vitre', (x, 0, 3.05), (.03, 2.6, .80), G.glass, .02)
    G.box('Toit de marquise', (-16.2, 0, 3.80), (2.3, 3.5, .12), CREME, .04)
    G.rod('Cheminée', (-14.6, 1.1, 2.6), (-14.6, 1.1, 3.7), .11, NOIR, 10)
    G.box('Rouf avant', (16.0, 0, 1.68), (1.5, 2.5, .70), G.paint, .05)
    G.box('Toit du rouf', (16.0, 0, 2.06), (1.7, 2.7, .10), CREME, .03)
    G.rod('Mât couché', (13.9, .0, 2.55), (4.6, .0, 2.72), .09, BOIS, 10)
    G.rod('Guindeau', (17.5, -.8, 1.62), (17.5, .8, 1.62), .20, ACIER, 12)
    G.box('Niche', (-10.6, 1.0, 1.60), (.9, .8, .55), ROUGE, .03)


if __name__ == '__main__':
    sortie = os.path.abspath(sys.argv[1])
    os.makedirs(sortie, exist_ok=True)
    for nom in ('charbon', 'ecoutilles'):
        G.clear()
        G.materials((.5, .06, .05))
        teintes()
        peniche(nom)
        bpy.ops.object.select_all(action='SELECT')
        bpy.ops.export_scene.gltf(filepath=os.path.join(sortie, 'peniche_%s.glb' % nom), export_format='GLB', export_apply=True, export_yup=True)
        print('modèle', nom)
