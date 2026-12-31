# 0.17a1 : couleurs des planches de la fête foraine accordées à la ville (moins vives, un peu plus chaudes), et le disque de la
# grande roue, dessiné de face : le jeu le fait tourner puis le couche dans le plan de la carte (jeu/foraine.gd).
import math, os
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'foraine')
for f in sorted(os.listdir(D)):
    if not f.endswith('.png') or f == 'roue.png':
        continue
    p = os.path.join(D, f)
    im = Image.open(p).convert('RGBA')
    if im.info.get('patine'):
        continue
    a = im.getchannel('A')
    rgb = ImageEnhance.Color(im.convert('RGB')).enhance(.74)
    rgb = ImageEnhance.Brightness(rgb).enhance(.86)
    r, g, b = rgb.split()
    b = b.point(lambda v: int(v * .95))
    out = Image.merge('RGBA', (r, g, b, a))
    out.save(p)

# la roue : 10 m de rayon, 28 px par mètre, quatre fois plus fin puis réduit
PX, S, N = 28, 3, 12
R = 10.0
T = int((2 * R + 1.2) * PX * S)
im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
c = T / 2
P = lambda r, a: (c + r * PX * S * math.cos(a), c + r * PX * S * math.sin(a))
CREME, OMBRE, ROUGE, ACIER, AMP = (232, 222, 196, 255), (126, 116, 98, 255), (142, 48, 40, 255), (150, 148, 140, 255), (255, 233, 170, 255)


def tube(p, q, l, teinte):
    l = l * PX * S
    d.line([p, q], fill=OMBRE, width=int(l + 3))
    d.line([(p[0] - l * .12, p[1] - l * .12), (q[0] - l * .12, q[1] - l * .12)], fill=teinte, width=int(l))


def cercle(r, l, teinte):
    n = 180
    for k in range(n):
        tube(P(r, 2 * math.pi * k / n), P(r, 2 * math.pi * (k + 1) / n), l, teinte)


for k in range(N):
    a = 2 * math.pi * k / N
    h = math.pi / N
    tube(P(1.0, a - .5), P(R, a), .07, ACIER)                  # haubans croisés
    tube(P(1.0, a + .5), P(R, a), .07, ACIER)
for k in range(N):
    a = 2 * math.pi * k / N
    tube(P(.8, a), P(R, a), .20, CREME if k % 2 else ROUGE)
    tube(P(6.4, a), P(8.3, a + math.pi / N), .09, CREME)
    tube(P(6.4, a), P(8.3, a - math.pi / N), .09, CREME)
cercle(6.4, .12, ROUGE)
cercle(8.3, .10, CREME)
cercle(R, .24, CREME)
d.ellipse([c - 1.3 * PX * S, c - 1.3 * PX * S, c + 1.3 * PX * S, c + 1.3 * PX * S], fill=ROUGE, outline=OMBRE, width=6)
for k in range(16):                                            # une étoile d'ampoules au moyeu
    x, y = P(.95, 2 * math.pi * k / 16)
    d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=AMP)
for k in range(72):
    x, y = P(R, 2 * math.pi * k / 72)
    d.ellipse([x - 8, y - 8, x + 8, y + 8], fill=AMP, outline=OMBRE, width=2)
for k in range(N):
    a = 2 * math.pi * k / N
    for r in (2.6, 3.9, 5.2):
        x, y = P(r, a)
        d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=AMP)
im.resize((T // S, T // S), Image.LANCZOS).save(os.path.join(D, 'roue.png'))
print('roue', T // S)
