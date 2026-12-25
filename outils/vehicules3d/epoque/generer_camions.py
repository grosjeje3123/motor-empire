# 0.15a6 : les véhicules de travail des années soixante-dix (jeu complet) — autobus à grandes baies, camions à cabine
# avancée (plateau bâché, citerne, fourgon frigorifique), camionnette de livraison. Mêmes conventions que generer.py.
#   /tmp/bpyenv/bin/python generer_camions.py <dossier de sortie> [nom…]
import importlib.util, os, sys
import bpy
from math import pi

ICI = os.path.dirname(os.path.abspath(__file__))
sp = importlib.util.spec_from_file_location('ep', os.path.join(ICI, 'generer.py'))
EP = importlib.util.module_from_spec(sp)
sp.loader.exec_module(EP)
G = EP.G


def roues(xs, W, r, t=.24, jumelees=()):
    for i, x in enumerate(xs):
        for s in (-1, 1):
            rac = G.zroot('Roue_%d_%s' % (i, 'G' if s < 0 else 'D'), (x, s * (W - t / 2 + .035), r))
            c = (x, s * (W - t / 2 + .035), r)
            p = [(.62 * r, -t * .47), (.90 * r, -t * .5), (r, -t * .3), (r, t * .3), (.90 * r, t * .5), (.62 * r, t * .47), (.62 * r, -t * .47)]
            pc = [G.revolve('Pneu', c, p, G.rubber, 'y', 32),
                  G.revolve('Jante', c, [(0, s * t * .30), (.30 * r, s * t * .36), (.60 * r, s * t * .52), (.64 * r, s * t * .44)], G.rim, 'y', 28)]
            pc.append(G.uv('Moyeu', (x, c[1] + s * t * .40, r), (.20 * r, t * .16, .20 * r), G.steel))
            for o in pc:
                G.parent(o, rac)


def passages(xs, W, r, larg=.03):
    for x in xs:
        for s in (-1, 1):
            G.revolve('Passage', (x, s * (W + .002), r), [(0, -s * .02), (r * 1.14, -s * .02), (r * 1.14, s * .004), (0, s * .004)], G.gasket, 'y', 32)


def cabine(xav, long, W, bas, haut, peint):
    """Cabine avancée : un cube au pare-brise à peine incliné."""
    xm = xav + long / 2
    G.box('Cabine', (xm, 0, (bas + haut) / 2), (long, 2 * W, haut - bas), peint, .10)
    zb = bas + (haut - bas) * .50
    G.box('Pare-brise', (xav - .012, 0, (zb + haut - .16) / 2), (.05, 2 * W - .22, haut - .16 - zb), G.glass, .05)
    for s in (-1, 1):
        G.box('Vitre', (xm - .08, s * (W + .004), (zb + haut - .16) / 2), (long * .58, .035, haut - .20 - zb), G.glass, .04)
        G.box('Porte', (xm + long * .33, s * (W + .003), (bas + haut) / 2), (.012, .012, (haut - bas) * .86), G.seam, 0)
        G.box('Phare', (xav - .03, s * (W - .30), bas + .36), (.05, .34, .17), G.lamp, .02)
        G.box('Clignotant', (xav - .02, s * (W - .07), bas + .36), (.05, .09, .14), G.orange, .01)
        G.box('Rétroviseur', (xav + .10, s * (W + .16), zb + .28), (.05, .10, .30), G.gasket, .01)
    G.box('Calandre', (xav - .018, 0, bas + .40), (.05, 1.05, .30), G.grille, .02)
    for i in range(4):
        G.rod('Lame', (xav - .05, -.50, bas + .30 + i * .07), (xav - .05, .50, bas + .30 + i * .07), .010, G.steel, 6)
    G.box('Pare-chocs', (xav - .06, 0, bas + .06), (.16, 2 * W * .98, .20), G.gasket, .03)


def camion(genre):
    L, W, r = 7.2, 1.16, .46
    couleurs = {'plateau': (.42, .10, .045), 'citerne': (.62, .60, .55), 'fourgon': (.055, .20, .36)}
    peint = G.mat('Laque cabine', couleurs[genre], .34, .1)
    xav = -L / 2
    cabine(xav, 1.75, W, .62, 2.62, peint)
    G.box('Châssis', (.55, 0, .74), (L - 1.6, .95, .20), G.frame, .02)
    G.box('Réservoir', (-.75, -W + .22, .66), (.80, .38, .36), G.steel, .05)
    G.box('Batteries', (-.75, W - .22, .66), (.60, .36, .34), G.frame, .03)
    x0, x1 = xav + 1.95, L / 2
    xm, lg = (x0 + x1) / 2, x1 - x0
    if genre == 'plateau':
        G.box('Plateau', (xm, 0, .98), (lg, 2 * W, .16), G.steel, .02)
        toile = G.mat('Bâche', (.12, .20, .13), .85)
        G.box('Bâche', (xm, 0, 1.95), (lg - .04, 2 * W - .04, 1.80), toile, .12)
        for i in range(6):
            x = x0 + .25 + i * (lg - .5) / 5
            for s in (-1, 1):
                G.rod('Sangle', (x, s * (W - .005), 1.08), (x, s * (W - .005), 2.72), .012, G.canvas, 6)
        for s in (-1, 1):
            G.box('Ridelle', (xm, s * W, 1.18), (lg, .04, .34), G.wood, .01)
    elif genre == 'citerne':
        inox = G.mat('Inox', (.60, .62, .63), .25, .7)
        prof = [(0, -lg / 2), (.55, -lg / 2 + .02), (.90, -lg / 2 + .14), (.98, -lg / 2 + .32), (.98, lg / 2 - .32), (.90, lg / 2 - .14), (.55, lg / 2 - .02), (0, lg / 2)]
        G.revolve('Cuve', (xm, 0, 1.86), prof, inox, 'x', 40)
        for i in range(4):
            x = x0 + .5 + i * (lg - 1.0) / 3
            G.revolve('Cerclage', (x, 0, 1.86), [(.975, -.03), (1.0, -.03), (1.0, .03), (.975, .03)], G.steel, 'x', 40)
        for i in range(2):
            G.revolve('Trou d’homme', (xm - .8 + i * 1.6, 0, 2.84), [(0, -.02), (.24, -.02), (.24, .10), (0, .10)], G.steel, 'z', 20)
        G.box('Passerelle', (xm, 0, 2.86), (lg * .8, .34, .03), G.frame, 0)
        bande = G.mat('Bande', (.55, .07, .05), .4)
        for s in (-1, 1):
            G.box('Bande', (xm, s * .985, 1.86), (lg * .72, .02, .22), bande, .005)
    else:
        blanc = G.mat('Caisse blanche', (.78, .77, .72), .5)
        G.box('Caisse', (xm, 0, 2.02), (lg, 2 * W + .08, 2.12), blanc, .05)
        G.box('Groupe froid', (x0 - .12, 0, 2.62), (.34, 1.3, .62), G.steel, .05)
        bande = G.mat('Bande', couleurs['fourgon'], .4)
        for s in (-1, 1):
            G.box('Bande', (xm, s * (W + .042), 1.86), (lg * .94, .012, .34), bande, 0)
        for z in (1.05, 3.04):
            for s in (-1, 1):
                G.box('Rive', (xm, s * (W + .042), z), (lg, .03, .07), G.steel, .005)
        G.box('Portes', (x1 + .012, 0, 2.02), (.012, .02, 1.9), G.seam, 0)
    G.box('Traverse arrière', (x1 - .02, 0, .86), (.10, 2 * W, .18), G.frame, .01)
    for s in (-1, 1):
        G.box('Feu', (x1 + .04, s * (W - .22), .86), (.05, .32, .14), G.rear_lamp, .01)
        G.box('Garde-boue', (x1 - 1.35, s * (W - .16), 1.0), (1.15, .30, .05), G.gasket, .02)
    essieux = [xav + 1.0, x1 - 1.35]
    passages([essieux[0]], W, r)
    roues(essieux, W, r)


def autobus():
    L, W, H, r = 9.4, 1.23, 2.95, .47
    vert = G.mat('Laque autobus', (.045, .20, .13), .34, .08)
    creme = G.mat('Crème autobus', (.72, .66, .50), .42)
    G.box('Bas', (0, 0, .86), (L, 2 * W, .92), vert, .08)
    G.box('Haut', (0, 0, 2.08), (L - .02, 2 * W - .03, 1.72), creme, .12)
    # baies : une longue bande vitrée, des montants minces
    zb, zh = 1.42, 2.44
    for s in (-1, 1):
        G.box('Baie', (.10, s * (W - .012), (zb + zh) / 2), (L - .72, .035, zh - zb), G.glass, .03)
        for i in range(1, 7):
            G.box('Montant', (-L / 2 + .45 + i * (L - .8) / 7, s * (W + .004), (zb + zh) / 2), (.055, .02, zh - zb), creme, 0)
        G.box('Filet', (0, s * (W + .004), 1.32), (L - .1, .016, .05), G.chrome, 0)
    # deux portes à soufflet du côté du trottoir (à droite en roulant vers -X : +Y)
    for x in (-L / 2 + .95, .85):
        G.box('Porte', (x, W + .006, 1.42), (1.10, .03, 2.0), G.glass, .02)
        for k in (-1, 0, 1):
            G.box('Battant', (x + k * .53, W + .016, 1.42), (.045, .02, 2.0), G.gasket, 0)
    G.box('Pare-brise', (-L / 2 - .004, 0, 1.90), (.05, 2 * W - .22, 1.12), G.glass, .06)
    G.box('Girouette', (-L / 2 - .010, 0, 2.66), (.05, 1.5, .26), G.gasket, .01)
    G.box('Lunette', (L / 2 + .002, 0, 2.02), (.04, 2 * W - .5, .72), G.glass, .06)
    for s in (-1, 1):
        G.box('Phare', (-L / 2 - .02, s * (W - .34), .92), (.05, .36, .18), G.lamp, .02)
        G.box('Clignotant', (-L / 2 - .015, s * (W - .09), .92), (.05, .08, .14), G.orange, .01)
        G.box('Feu', (L / 2 + .015, s * (W - .16), 1.0), (.04, .14, .34), G.rear_lamp, .01)
    G.box('Pare-chocs', (-L / 2 - .04, 0, .52), (.12, 2 * W - .04, .20), G.steel, .03)
    G.box('Pare-chocs arrière', (L / 2 + .04, 0, .52), (.12, 2 * W - .04, .20), G.steel, .03)
    for x in (-2.6, 0, 2.6):
        G.box('Trappe', (x, 0, H - .005), (.80, .72, .07), G.steel, .02)
    essieux = [-L / 2 + 2.15, L / 2 - 2.35]
    passages(essieux, W, r)
    roues(essieux, W, r)


def camionnette():
    L, W, H, r = 5.0, .98, 2.35, .34
    beige = G.mat('Laque camionnette', (.60, .52, .36), .4, .05)
    xav = -L / 2
    cabine(xav, 1.45, W, .38, 2.08, beige)
    G.box('Caisse', (.62, 0, 1.36), (L - 1.30, 2 * W + .04, 1.96), beige, .07)
    for s in (-1, 1):
        for i in range(5):
            G.box('Nervure', (.70, s * (W + .022), .80 + i * .30), (L - 1.8, .018, .05), beige, .005)
        G.box('Rail', (.60, s * (W + .024), 1.96), (L - 1.7, .02, .035), G.steel, 0)
        G.box('Feu', (L / 2 - .02, s * (W - .10), .92), (.05, .12, .28), G.rear_lamp, .01)
    G.box('Portes', (L / 2 - .025, 0, 1.36), (.012, .02, 1.7), G.seam, 0)
    essieux = [xav + .95, L / 2 - 1.05]
    passages(essieux, W, r)
    roues(essieux, W, r, .20)


MODELES = {'autobus70': autobus, 'camion70_plateau': lambda: camion('plateau'), 'camion70_citerne': lambda: camion('citerne'),
           'camion70_fourgon': lambda: camion('fourgon'), 'camionnette70': camionnette}

if __name__ == '__main__':
    sortie = os.path.abspath(sys.argv[1])
    os.makedirs(sortie, exist_ok=True)
    for nom, f in MODELES.items():
        if len(sys.argv) > 2 and nom not in sys.argv[2:]:
            continue
        G.clear()
        G.materials((.5, .5, .5))
        G.rim = G.mat('Jante acier', (.40, .42, .43), .42, .35)
        G.grille = G.mat('Fond de calandre', (.018, .020, .018), .6)
        G.lamp = G.mat('Phares verre', (.86, .85, .78), .18, .10)
        f()
        EP.exporter(nom, sortie)
