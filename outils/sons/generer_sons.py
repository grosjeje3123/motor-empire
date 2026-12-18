#!/usr/bin/env python3
"""Sons de Motor Empire, entièrement synthétisés (aucun enregistrement, aucun droit à vérifier).

    python3 outils/sons/generer_sons.py [dossier de sortie, défaut : assets/sons]

Ambiances en boucle (24 s, raccord sans couture : tout est construit modulo la durée) : ville, mer, usine, campagne.
Effets courts : interface, trimestre, caisse, téléphone, tampon, klaxon…
Sortie : OGG Vorbis mono 32 kHz (ffmpeg). Graine fixe : deux exécutions donnent les mêmes fichiers.
"""
import os, subprocess, sys, tempfile, wave
import numpy as np
from scipy import signal

SR = 32000
rng = np.random.default_rng(1950)


def t_(d):
    return np.arange(int(d * SR)) / SR


def filtre(x, f, genre="low", ordre=2):
    if isinstance(f, (tuple, list)):
        w = [min(0.99, v / (SR / 2)) for v in f]
    else:
        w = min(0.99, f / (SR / 2))
    sos = signal.butter(ordre, w, btype=genre, output="sos")
    return signal.sosfilt(sos, x)


def bruit_boucle(n, f, genre="low", ordre=2):
    """Bruit filtré périodique de n échantillons : on filtre trois copies et on garde celle du milieu."""
    b = rng.standard_normal(n)
    y = filtre(np.tile(b, 3), f, genre, ordre)[n:2 * n]
    return y / (np.abs(y).max() + 1e-9)


def env(n, attaque, chute, forme=4.0):
    """Enveloppe : montée linéaire (s), puis décroissance exponentielle de constante chute (s)."""
    t = np.arange(n) / SR
    e = np.minimum(1.0, t / max(attaque, 1e-4)) * np.exp(-np.maximum(0.0, t - attaque) / chute)
    return e


def poser(buf, sig, t0, gain=1.0):
    """Ajoute sig dans buf à l'instant t0 (s), en repliant ce qui dépasse la fin : la boucle reste sans couture."""
    n = len(buf)
    i0 = int(t0 * SR) % n
    idx = (i0 + np.arange(len(sig))) % n
    np.add.at(buf, idx, sig * gain)


def lointain(sig, coupure=2600.0, salle=0.45, mix=0.5):
    """Son entendu de loin : aigus adoucis, petite traîne de réverbération."""
    x = filtre(sig, coupure, "low")
    n = int(salle * SR)
    ri = rng.standard_normal(n) * np.exp(-np.arange(n) / (salle * SR / 5.0))
    ri = filtre(ri, 3000.0, "low") / 40.0
    queue = signal.fftconvolve(x, ri)
    out = np.zeros(len(x) + n)
    out[:len(x)] += x * (1 - mix)
    out[:len(queue)] += queue * mix
    return out


def cloche(f0, duree, partiels, brillance=1.0):
    t = t_(duree)
    y = np.zeros(len(t))
    for ratio, amp, chute in partiels:
        y += amp * np.sin(2 * np.pi * f0 * ratio * t + rng.uniform(0, 6.28)) * np.exp(-t / (chute * brillance))
    y *= np.minimum(1.0, t / 0.002)
    return y / (np.abs(y).max() + 1e-9)


def clic_bois(f=1900.0, duree=0.05, grave=170.0):
    n = int(duree * SR)
    y = filtre(rng.standard_normal(n), (f * 0.6, f * 1.6), "band") * env(n, 0.0008, 0.007)
    y += 0.8 * np.sin(2 * np.pi * grave * t_(duree)) * env(n, 0.001, 0.018)
    return y / (np.abs(y).max() + 1e-9)


def klaxon(f1=392.0, f2=494.0, duree=0.28):
    t = t_(duree)
    y = signal.square(2 * np.pi * f1 * t) + 0.9 * signal.square(2 * np.pi * f2 * t + 1.0)
    y = filtre(y, 2400.0, "low", 2) * (1 + 0.08 * np.sin(2 * np.pi * 27 * t))
    e = np.minimum(1.0, t / 0.012) * np.minimum(1.0, (duree - t) / 0.04)
    return y * e / 2.0


def passage_voiture(duree=3.4, f0=84.0, sens=1.0):
    """Une voiture qui passe : moteur à quatre temps (harmoniques, léger effet Doppler) et roulement."""
    t = t_(duree)
    c = duree / 2
    e = np.exp(-((t - c) / (duree * 0.19)) ** 2)
    dop = 1.0 - 0.045 * sens * np.tanh((t - c) / 0.35)
    phase = 2 * np.pi * np.cumsum(f0 * dop) / SR
    moteur = sum(a * np.sin(k * phase + p) for k, a, p in ((1, 1.0, 0), (2, 0.7, 1.1), (3, 0.45, 0.3), (4, 0.3, 2.0), (6, 0.15, 0.7)))
    moteur *= 1 + 0.35 * np.sin(phase / 2)                       # battement des cylindres
    roul = filtre(rng.standard_normal(len(t)), (180.0, 1300.0), "band")
    y = (0.5 * moteur / 2.6 + 0.9 * roul / (np.abs(roul).max() + 1e-9)) * e
    return filtre(y, 3200.0, "low")


def gazouillis(n_notes=5, base=3600.0):
    y = np.zeros(int(0.16 * n_notes * SR) + SR // 4)
    pos = 0.0
    for _ in range(n_notes):
        d = rng.uniform(0.05, 0.11)
        t = t_(d)
        f_a = base * rng.uniform(0.85, 1.3)
        f_b = f_a * rng.uniform(0.75, 1.35)
        f = f_a + (f_b - f_a) * (t / d) ** rng.uniform(0.6, 1.6)
        note = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d) ** 1.5
        i = int(pos * SR)
        y[i:i + len(note)] += note
        pos += d + rng.uniform(0.02, 0.09)
    return y


def cri_mouette(longueur=0.42, hauteur=1.0):
    t = t_(longueur)
    x = t / longueur
    f = hauteur * (950 + 750 * np.minimum(1.0, x / 0.18) - 480 * np.maximum(0.0, x - 0.18) / 0.82)
    f *= 1 + 0.012 * np.sin(2 * np.pi * 31 * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph) + 0.55 * np.sin(2 * ph + 0.4) + 0.3 * np.sin(3 * ph + 1.0) + 0.12 * np.sin(4 * ph)
    e = np.minimum(1.0, t / 0.03) * np.minimum(1.0, (longueur - t) / 0.12) ** 1.3
    return filtre(y * e, 4200.0, "low") / 2.0


def mouettes():
    n = int(rng.integers(3, 7))
    y = np.zeros(int(3.2 * SR))
    pos = 0.0
    h = rng.uniform(0.9, 1.15)
    for k in range(n):
        d = 0.5 - 0.035 * k
        c = cri_mouette(max(0.2, d), h * (1 + 0.02 * k))
        i = int(pos * SR)
        y[i:i + len(c)] += c * (1.0 - 0.07 * k)
        pos += d * 0.95 + 0.06
    return y


# ----------------------------------------------------------------------------- ambiances (boucles)
DUREE = 24.0
N = int(DUREE * SR)


def ambiance_ville():
    b = 0.50 * bruit_boucle(N, 260.0, "low", 2)                  # grondement lointain de la ville
    b += 0.07 * bruit_boucle(N, (500.0, 2200.0), "band", 1)      # air
    lent = 0.75 + 0.25 * np.sin(2 * np.pi * np.arange(N) / N * 2 + 1.0)
    b *= lent
    for k, (t0, f0, sens, g) in enumerate(((0.8, 82, 1, 0.55), (5.6, 96, -1, 0.42), (9.9, 74, 1, 0.6), (14.2, 104, -1, 0.38),
                                             (18.1, 88, 1, 0.5), (21.4, 78, -1, 0.34))):
        poser(b, passage_voiture(rng.uniform(3.0, 4.2), f0, sens), t0, g)
    poser(b, lointain(np.concatenate([klaxon(), np.zeros(int(0.09 * SR)), klaxon(duree=0.2)]), 1900.0, 0.5, 0.6), 7.3, 0.16)
    poser(b, lointain(klaxon(330.0, 415.0, 0.35), 1500.0, 0.6, 0.7), 19.6, 0.10)
    sonnette = cloche(2650.0, 0.6, ((1.0, 1.0, 0.16), (1.51, 0.5, 0.11), (2.4, 0.25, 0.06)))
    drin = np.zeros(int(1.0 * SR))
    for i0 in (0.0, 0.17):
        drin[int(i0 * SR):int(i0 * SR) + len(sonnette)] += sonnette * (1 + 0.5 * np.sin(2 * np.pi * 24 * t_(0.6)))
    poser(b, lointain(drin, 5000.0, 0.25, 0.3), 12.4, 0.085)
    eglise = cloche(233.0, 5.0, ((0.5, 0.5, 2.2), (1.0, 1.0, 1.6), (1.19, 0.55, 1.1), (1.5, 0.3, 0.9), (2.0, 0.5, 0.7),
                                  (2.51, 0.22, 0.45), (3.01, 0.15, 0.35), (4.1, 0.08, 0.2)))
    poser(b, lointain(eglise, 1800.0, 0.8, 0.6), 2.9, 0.085)
    poser(b, lointain(eglise, 1800.0, 0.8, 0.6), 6.4, 0.07)
    for t0, base in ((4.3, 3900), (11.0, 3300), (16.4, 4200), (22.3, 3600)):
        poser(b, gazouillis(int(rng.integers(3, 7)), base), t0, 0.035)
    return b


def ambiance_mer():
    b = np.zeros(N)
    grave = bruit_boucle(N, 900.0, "low", 2)
    ecume = bruit_boucle(N, (1800.0, 6500.0), "band", 1)
    a = np.zeros(N)
    e = np.zeros(N)
    for t0, force in ((0.0, 1.0), (6.3, 0.8), (11.7, 1.0), (18.2, 0.9)):
        d = 7.5
        t = t_(d)
        vague = np.where(t < 2.6, (t / 2.6) ** 2.2, np.exp(-(t - 2.6) / 1.5))        # la vague enfle puis s'écroule
        mousse = np.where(t < 2.4, 0.0, np.minimum(1.0, (t - 2.4) / 0.35) * np.exp(-(t - 2.75).clip(0) / 1.9))
        poser(a, vague, t0, force)
        poser(e, mousse, t0, force)
    b += grave * (0.10 + 0.55 * a) + ecume * (0.02 + 0.30 * e)
    b += 0.10 * bruit_boucle(N, (300.0, 900.0), "band", 1) * (0.7 + 0.3 * np.sin(2 * np.pi * np.arange(N) / N * 3))   # vent du large
    poser(b, lointain(mouettes(), 3800.0, 0.5, 0.45), 3.4, 0.11)
    poser(b, lointain(mouettes(), 3200.0, 0.7, 0.6), 14.6, 0.07)
    poser(b, lointain(cri_mouette(0.5, 0.9), 3500.0, 0.6, 0.55), 21.0, 0.06)
    return b


def ambiance_usine():
    b = 0.32 * bruit_boucle(N, 420.0, "low", 2)
    t = np.arange(N) / SR
    ronfle = sum(a * np.sin(2 * np.pi * f * t) for f, a in ((50.0, 1.0), (100.0, 0.7), (150.0, 0.35), (200.0, 0.2)))   # moteurs : fréquences entières → périodique
    b += 0.10 * ronfle * (1 + 0.15 * np.sin(2 * np.pi * 0.25 * t))
    presse = np.sin(2 * np.pi * 58 * t_(0.5)) * env(int(0.5 * SR), 0.004, 0.09)
    presse += 0.6 * filtre(rng.standard_normal(int(0.5 * SR)), (200.0, 1500.0), "band") * env(int(0.5 * SR), 0.002, 0.05)
    for k in range(16):                                         # la presse d'emboutissage : un coup toutes les 1,5 s
        poser(b, presse, k * 1.5 + 0.2, 0.34)
        poser(b, clic_bois(900.0, 0.08, 140.0), k * 1.5 + 0.95, 0.07)
    for t0 in (3.1, 9.4, 16.0, 20.7):                           # tintements de tôle
        f = rng.uniform(700, 1500)
        poser(b, lointain(cloche(f, 0.7, ((1.0, 1.0, 0.12), (2.76, 0.6, 0.07), (5.4, 0.3, 0.04))), 4500.0, 0.35, 0.4), t0, 0.09)
    for t0 in (5.5, 13.2):                                      # riveteuse
        r = np.zeros(int(0.9 * SR))
        for k in range(11):
            c = clic_bois(1400.0, 0.04, 220.0)
            i = int(k * 0.075 * SR)
            r[i:i + len(c)] += c
        poser(b, lointain(r, 3500.0, 0.3, 0.35), t0, 0.11)
    for t0 in (7.8, 18.6):                                      # jet de vapeur
        d = 1.6
        s = filtre(rng.standard_normal(int(d * SR)), 2500.0, "high") * env(int(d * SR), 0.12, 0.45)
        poser(b, s / (np.abs(s).max() + 1e-9), t0, 0.06)
    return b


def ambiance_campagne():
    t = np.arange(N) / SR
    vent = bruit_boucle(N, (220.0, 700.0), "band", 1)
    b = 0.30 * vent * (0.55 + 0.45 * np.sin(2 * np.pi * t / DUREE * 2) ** 2)
    b += 0.10 * bruit_boucle(N, 180.0, "low", 2)
    for t0, base, n in ((1.2, 3200, 6), (4.7, 4300, 4), (8.3, 2900, 7), (12.9, 3900, 5), (16.0, 4600, 3), (19.5, 3100, 6), (22.1, 4000, 4)):
        poser(b, lointain(gazouillis(n, base), 6000.0, 0.3, 0.3), t0, 0.07)
    return b


# ----------------------------------------------------------------------------- effets
def effets():
    e = {}
    e["clic"] = clic_bois() * 0.5
    n = int(0.16 * SR)
    e["papier"] = filtre(rng.standard_normal(n), (1800.0, 6000.0), "band") * np.sin(np.pi * np.arange(n) / n) ** 2 * 0.35
    v = np.zeros(int(0.3 * SR))
    c = clic_bois(1200.0, 0.06, 110.0)
    v[:len(c)] += c
    v[int(0.07 * SR):int(0.07 * SR) + len(c)] += clic_bois(700.0, 0.06, 80.0) * 0.9
    e["valider"] = v * 0.6
    t = t_(0.11)
    buzz = filtre(signal.square(2 * np.pi * 150 * t), 900.0, "low") * np.minimum(1.0, t / 0.01) * np.minimum(1.0, (0.11 - t) / 0.03)
    e["erreur"] = np.concatenate([buzz, np.zeros(int(0.05 * SR)), buzz * 0.9]) * 0.32
    # trimestre : retour de chariot d'une machine à écrire, puis son timbre
    tr = np.zeros(int(1.5 * SR))
    pos = 0.0
    for k in range(9):
        c = clic_bois(2400.0, 0.03, 300.0)
        i = int(pos * SR)
        tr[i:i + len(c)] += c * 0.5
        pos += 0.05 - 0.003 * k
    timbre = cloche(2100.0, 1.0, ((1.0, 1.0, 0.28), (2.71, 0.45, 0.16), (5.2, 0.2, 0.08)))
    i = int(0.46 * SR)
    tr[i:i + len(timbre)] += timbre * 0.55
    e["trimestre"] = tr * 0.55
    # caisse enregistreuse : mécanique, puis deux timbres et un tintement de monnaie
    ca = np.zeros(int(1.6 * SR))
    c1 = clic_bois(800.0, 0.08, 120.0)
    ca[:len(c1)] += c1
    c2 = clic_bois(1500.0, 0.05, 200.0)
    i = int(0.09 * SR)
    ca[i:i + len(c2)] += c2 * 0.8
    for i0, f0, g in ((0.16, 1319.0, 1.0), (0.27, 1976.0, 0.85)):
        s = cloche(f0, 1.1, ((1.0, 1.0, 0.34), (2.0, 0.3, 0.2), (2.76, 0.35, 0.15), (5.4, 0.12, 0.07)))
        i = int(i0 * SR)
        ca[i:i + len(s)] += s * g * 0.6
    for k in range(5):
        s = cloche(rng.uniform(3200, 5200), 0.25, ((1.0, 1.0, 0.05), (1.6, 0.5, 0.03)))
        i = int((0.42 + 0.045 * k + rng.uniform(0, 0.02)) * SR)
        ca[i:i + len(s)] += s * 0.12
    e["caisse"] = ca * 0.5
    # perte : deux notes graves qui descendent
    pe = np.zeros(int(1.0 * SR))
    for i0, f0 in ((0.0, 196.0), (0.3, 155.6)):
        t = t_(0.6)
        s = sum(a * np.sin(2 * np.pi * f0 * k * t) for k, a in ((1, 1.0), (2, 0.5), (3, 0.3), (4, 0.12)))
        s = filtre(s, 1100.0, "low") * np.minimum(1.0, t / 0.03) * np.exp(-t / 0.28)
        i = int(i0 * SR)
        pe[i:i + len(s)] += s
    e["perte"] = pe * 0.22
    # téléphone à cadran : deux timbres frappés une vingtaine de fois par seconde
    d = 1.0
    t = t_(d)
    frappe = np.zeros(len(t))
    coup = cloche(1.0, 0.2, ((1250.0, 1.0, 0.06), (1640.0, 0.9, 0.05), (2500.0, 0.3, 0.03), (3300.0, 0.2, 0.02)))
    for k in range(int(d * 21)):
        i = int(k / 21.0 * SR)
        fin = min(len(frappe), i + len(coup))
        frappe[i:fin] += coup[:fin - i] * (1.0 if k % 2 == 0 else 0.85)
    frappe *= np.minimum(1.0, (d - t) / 0.02)
    e["telephone"] = np.concatenate([frappe, np.zeros(int(0.3 * SR))]) * 0.22
    # tampon : un coup sourd sur le bureau, le papier
    n = int(0.35 * SR)
    ta = np.sin(2 * np.pi * 75 * t_(0.35)) * env(n, 0.002, 0.06) + 0.5 * filtre(rng.standard_normal(n), (300.0, 2500.0), "band") * env(n, 0.001, 0.02)
    e["tampon"] = ta / np.abs(ta).max() * 0.6
    # papier froissé
    n = int(0.6 * SR)
    fr = np.zeros(n)
    for k in range(14):
        m = int(rng.uniform(0.02, 0.06) * SR)
        i = int(rng.uniform(0, 0.5) * SR)
        s = filtre(rng.standard_normal(m), (2500.0, 9000.0), "band") * np.hanning(m)
        fr[i:i + m] += s[:max(0, min(m, n - i))] * rng.uniform(0.4, 1.0)
    e["froisse"] = fr / np.abs(fr).max() * 0.32
    # chantier : trois coups de marteau
    ch = np.zeros(int(0.9 * SR))
    for k, g in enumerate((1.0, 0.85, 0.95)):
        s = clic_bois(1100.0, 0.09, 150.0)
        i = int(k * 0.26 * SR)
        ch[i:i + len(s)] += s * g
    e["chantier"] = ch * 0.55
    # klaxon : « pouêt-pouêt »
    e["klaxon"] = np.concatenate([klaxon(), np.zeros(int(0.08 * SR)), klaxon(duree=0.34)]) * 0.33
    return e


def ecrire(nom, x, dossier, normaliser=None):
    x = np.asarray(x, dtype=float)
    if normaliser is not None:
        x = x / (np.sqrt(np.mean(x ** 2)) + 1e-9) * normaliser
    pic = np.abs(x).max()
    if pic > 0.89:
        x = np.tanh(x / pic * 1.5) / np.tanh(1.5) * 0.89
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        chemin = f.name
    with wave.open(chemin, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    sortie = os.path.join(dossier, nom + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", chemin, "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", sortie], check=True)
    os.unlink(chemin)
    return dict(nom=nom, duree=round(len(x) / SR, 2), pic=round(float(np.abs(x).max()), 3), rms=round(float(np.sqrt(np.mean(x ** 2))), 4),
                ko=round(os.path.getsize(sortie) / 1024))


if __name__ == "__main__":
    dossier = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sons")
    os.makedirs(dossier, exist_ok=True)
    bilan = []
    for nom, f in (("ambiance_ville", ambiance_ville), ("ambiance_mer", ambiance_mer), ("ambiance_usine", ambiance_usine),
                   ("ambiance_campagne", ambiance_campagne)):
        bilan.append(ecrire(nom, f(), dossier, normaliser=0.085))
    for nom, x in effets().items():
        bilan.append(ecrire(nom, x, dossier))
    for b in bilan:
        print(b)
