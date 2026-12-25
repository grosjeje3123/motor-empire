#!/usr/bin/env python3
"""Trois morceaux originaux, écrits note à note et synthétisés (0.15a7) : une valse musette pour les années cinquante, une
bossa pour les années soixante, une ballade au piano électrique pour les années soixante-dix.
    python3 generer_musique.py <dossier de sortie>      -> musique_1950.ogg, musique_1960.ogg, musique_1970.ogg
Chaque morceau boucle : la réverbération de la fin est repliée sur le début."""
import sys, os, subprocess
import numpy as np
from scipy.signal import fftconvolve, butter, lfilter, sosfilt
from scipy.io import wavfile

SR = 44100
rng = np.random.default_rng(1950)
hz = lambda n: 440.0 * 2 ** ((n - 69) / 12)
NOTES = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def midi(s):
    n = NOTES[s[0]]; i = 1
    if s[1] in '#b':
        n += 1 if s[1] == '#' else -1; i = 2
    return n + 12 * (int(s[i:]) + 1)


def filtre(x, f, genre='low', ordre=2):
    return sosfilt(butter(ordre, f, genre, fs=SR, output='sos'), x)


class Piste:
    def __init__(self, duree):
        self.n = int(duree * SR); self.x = np.zeros((self.n + 6 * SR, 2))

    def poser(self, t, s, vol=1.0, pan=0.0):
        i = int(t * SR)
        if i < 0:
            s = s[-i:]; i = 0
        e = min(len(s), len(self.x) - i)
        if e <= 0:
            return
        self.x[i:i + e, 0] += s[:e] * vol * np.cos((pan + 1) * np.pi / 4)
        self.x[i:i + e, 1] += s[:e] * vol * np.sin((pan + 1) * np.pi / 4)


def corde(n, d, brillance=0.5, amorti=0.996):
    """Karplus-Strong : une corde pincée."""
    f = hz(n); N = int(SR / f - 0.5); L = int(d * SR)
    exc = filtre(rng.uniform(-1, 1, N), min(18000, 900 + 9000 * brillance))
    exc -= exc.mean()
    x = np.zeros(L); x[:min(N, L)] = exc[:L]
    # y[k] = x[k] + a*(0.5*y[k-N] + 0.5*y[k-N-1])
    a = np.zeros(N + 2); a[0] = 1; a[N] = -amorti * 0.5; a[N + 1] = -amorti * 0.5
    y = lfilter([1.0], a, x)
    juste = f / (SR / (N + 0.5))                 # la période est entière : on remet la corde au ton juste
    y = np.interp(np.arange(L) * juste, np.arange(L), y)
    y *= np.minimum(1, np.arange(L)[::-1] / (0.03 * SR))
    return y / (np.abs(y).max() + 1e-9)


def contrebasse(n, d):
    y = filtre(corde(n, d, 0.12, 0.9965), 700) + 0.55 * np.sin(2 * np.pi * hz(n) * np.arange(int(d * SR)) / SR) * np.exp(-np.arange(int(d * SR)) / SR * 2.6)
    return y / np.abs(y).max()


def enveloppe(L, a, r, tenue=1.0):
    e = np.ones(L) * tenue; na = int(a * SR); nr = min(L, int(r * SR))
    e[:na] = np.linspace(0, 1, na)[:L] if na else 1
    e[-nr:] *= np.linspace(1, 0, nr) ** 1.4
    return e


def accordeon(n, d):
    """Deux anches désaccordées de quelques centièmes : la vibration du musette."""
    L = int((d + 0.05) * SR); t = np.arange(L) / SR; y = np.zeros(L)
    for det, g in ((-0.0, 1.0), (0.0062, 0.8), (-0.0055, 0.6)):
        f = hz(n) * (1 + det); p = rng.uniform(0, 1)
        for h in range(1, 14):
            if f * h > 9000: break
            y += g * np.sin(2 * np.pi * (f * h * t + p * h)) / h ** 1.25 * (1.0 if h % 2 else 0.7)
    y *= enveloppe(L, 0.028, 0.06) * (0.85 + 0.15 * np.sin(np.pi * np.minimum(1, t / d)))
    y = filtre(y, 4200) + 0.012 * filtre(rng.normal(0, 1, L), 3000, 'high') * enveloppe(L, 0.02, 0.05)
    return y / np.abs(y).max()


def vibraphone(n, d):
    L = int((d + 1.4) * SR); t = np.arange(L) / SR; f = hz(n)
    y = np.sin(2 * np.pi * f * t) * np.exp(-t * 1.5) + 0.28 * np.sin(2 * np.pi * 4 * f * t) * np.exp(-t * 5) + 0.10 * np.sin(2 * np.pi * 9.9 * f * t) * np.exp(-t * 22)
    y *= 1 + 0.22 * np.sin(2 * np.pi * 5.1 * t)
    y *= enveloppe(L, 0.002, 1.1)
    return y / np.abs(y).max()


def piano_electrique(n, d, force=1.0):
    L = int((d + 0.5) * SR); t = np.arange(L) / SR; f = hz(n)
    m = 1.5 * force * np.exp(-t * 3.2) * np.sin(2 * np.pi * f * t) + 0.35 * force * np.exp(-t * 16) * np.sin(2 * np.pi * 14 * f * t)
    y = np.sin(2 * np.pi * f * t + m) * np.exp(-t * (0.8 + n / 90)) * enveloppe(L, 0.003, 0.35)
    return y * (1 + 0.12 * np.sin(2 * np.pi * 4.4 * t))


def flute(n, d):
    L = int((d + 0.08) * SR); t = np.arange(L) / SR; f = hz(n)
    vib = 0.0045 * np.sin(2 * np.pi * 5.0 * t) * np.clip((t - 0.18) / 0.4, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * (1 + vib)) / SR
    y = np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.09 * np.sin(3 * ph) + 0.03 * np.sin(4 * ph)
    souffle = filtre(rng.normal(0, 1, L), [f * 0.9, min(16000, f * 3.2)], 'band')
    y += 0.10 * souffle / (np.abs(souffle).max() + 1e-9) * (1 + 1.5 * np.exp(-t * 20))
    return y / np.abs(y).max() * enveloppe(L, 0.045, 0.09)


def balai(d, haut=2500):
    L = int(d * SR); t = np.arange(L) / SR
    return filtre(rng.normal(0, 1, L), haut, 'high') * np.exp(-t * 9 / d * 0.6) * np.minimum(1, t / 0.012) * 0.3


def caisse():
    L = int(0.16 * SR); t = np.arange(L) / SR
    return (0.7 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 34) + 0.35 * filtre(rng.normal(0, 1, L), 1800, 'high') * np.exp(-t * 26))


def grosse():
    L = int(0.25 * SR); t = np.arange(L) / SR
    return np.sin(2 * np.pi * (48 * t + 5.0 * (1 - np.exp(-t * 28)))) * np.exp(-t * 15)


ACCORDS = {'': (0, 4, 7), 'm': (0, 3, 7), '7': (0, 4, 7, 10), 'm7': (0, 3, 7, 10), 'M7': (0, 4, 7, 11), 'm6': (0, 3, 7, 9),
           'm9': (0, 3, 10, 14), 'M9': (0, 4, 11, 14), '13': (0, 4, 10, 21), '7b9': (0, 4, 10, 13), '9s': (0, 5, 10, 14)}


def accord(nom):
    r = nom[0] + (nom[1] if len(nom) > 1 and nom[1] in '#b' else '')
    return midi(r + '3'), ACCORDS[nom[len(r):]]


def voix(nom, bas, haut):
    """Les notes de l'accord ramenées dans [bas, haut], la plus proche du milieu."""
    r, iv = accord(nom); out = []
    for i in iv:
        n = r + i
        while n < bas: n += 12
        while n > haut: n -= 12
        out.append(n)
    return sorted(set(out))


def melodie(texte):
    """« A4.2 D5.1 -.2 » : hauteur et durée en croches."""
    out = []
    for mot in texte.replace('|', ' ').split():
        h, d = mot.rsplit('.', 1)
        out.append((None if h == '-' else midi(h), int(d)))
    mesures = [sum(int(m.rsplit('.', 1)[1]) for m in b.split()) for b in texte.split('|') if b.strip()]
    assert len(set(mesures)) == 1, mesures       # chaque mesure a son compte
    return out


def finir(p, nom, dossier, salle=0.9, mouille=0.22):
    L = int(salle * 2.2 * SR); t = np.arange(L) / SR
    x = p.x
    out = np.zeros((len(x) + L, 2))
    for c in range(2):
        rep = filtre(rng.normal(0, 1, L), 5200) * np.exp(-t * 3.2 / salle); rep[:int(0.012 * SR)] = 0
        rep /= np.sqrt((rep ** 2).sum())
        w = fftconvolve(filtre(x[:, c], 180, 'high'), rep)
        out[:len(x), c] += x[:, c]; out[:len(w), c] += mouille * w[:len(out)]
    boucle = out[:p.n].copy(); reste = out[p.n:]
    while len(reste):                      # la queue revient sur le début : la boucle ne s'entend pas
        k = min(len(reste), p.n); boucle[:k] += reste[:k]; reste = reste[k:]
    for c in range(2):
        boucle[:, c] = filtre(np.concatenate([boucle[-SR:, c], boucle[:, c]]), 45, 'high')[SR:]
    boucle = np.tanh(boucle / np.sqrt((boucle ** 2).mean()) * 0.11 * 1.1) / 1.1
    boucle *= 0.8 / np.abs(boucle).max() if np.abs(boucle).max() > 0.8 else 1
    wav = os.path.join(dossier, nom + '.wav'); wavfile.write(wav, SR, (boucle * 32767).astype(np.int16))
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', wav, '-c:a', 'libvorbis', '-q:a', '3', os.path.join(dossier, nom + '.ogg')], check=True)
    os.remove(wav)
    print(nom, '%.1f s' % (p.n / SR), 'crête %.2f' % np.abs(boucle).max(), 'moyenne %.3f' % np.sqrt((boucle ** 2).mean()), os.path.getsize(os.path.join(dossier, nom + '.ogg')) // 1024, 'ko')


humain = lambda s=0.008: rng.normal(0, s)


def valse(dossier):
    q = 60 / 148; c = q / 2
    A = "A4.2 D5.1 E5.1 F5.2 | A5.4 F5.2 | E5.1 F5.1 E5.1 D#5.1 E5.2 | C#5.4 A4.2 | A4.1 C#5.1 E5.1 G5.1 Bb5.2 | A5.2 G5.2 E5.2 | F5.3 E5.1 D5.2 | D5.4 -.2 |" \
        "F#5.2 A5.1 F#5.1 D5.2 | C6.4 A5.2 | Bb5.1 A5.1 G5.1 F#5.1 G5.2 | D5.4 Bb4.2 | A4.1 D5.1 F5.1 A5.1 F5.1 D5.1 | C#5.1 E5.1 G5.1 E5.1 C#5.1 A4.1 | D5.4 -.2 | A4.2 B4.2 C#5.2"
    Ab = A.replace("| D5.4 -.2 | A4.2 B4.2 C#5.2", "| D5.4 -.2 | C5.2 Bb4.2 G4.2")
    A2 = "A4.1 D5.1 F5.1 E5.1 D5.1 F5.1 | A5.3 G#5.1 A5.2 | E5.1 G5.1 Bb5.1 A5.1 G5.1 E5.1 | C#5.4 E5.2 | A5.1 G5.1 E5.1 C#5.1 Bb4.1 C#5.1 | E5.2 G5.2 C#5.2 | D5.1 E5.1 F5.1 E5.1 D5.1 C#5.1 | D5.4 -.2 |" \
         "D5.1 F#5.1 A5.1 C6.1 A5.1 F#5.1 | D5.4 C5.2 | Bb4.1 D5.1 G5.1 Bb5.1 G5.1 D5.1 | Bb5.4 G5.2 | F5.1 E5.1 D5.1 F5.1 A5.1 D6.1 | C#6.1 Bb5.1 G5.1 E5.1 C#5.1 E5.1 | D5.4 -.2 | A4.2 B4.2 C#5.2"
    B = "C5.4 C5.2 | A5.4 G5.2 | Bb5.2 A5.2 G5.2 | E5.6 | G5.2 F5.2 E5.2 | D5.2 E5.2 Bb4.2 | C5.1 F5.1 A5.1 C6.1 A5.2 | F5.4 -.2 |" \
        "D5.2 F5.2 Bb5.2 | A5.1 Bb5.1 A5.1 G5.1 F5.2 | C6.4 A5.2 | F#5.2 A5.2 D5.2 | G5.2 Bb5.2 D6.2 | C6.2 Bb5.2 E5.2 | F5.4 -.2 | E5.2 C#5.2 A4.2"
    hA = "Dm Dm A7 A7 A7 A7 Dm Dm D7 D7 Gm Gm Dm A7 Dm A7".split(); hAb = hA[:-1] + ["C7"]
    hB = "F F C7 C7 C7 C7 F F Bb Bb F D7 Gm C7 F A7".split()
    formes = [(A, hA), (Ab, hAb), (B, hB), (A2, hA)]
    p = Piste(64 * 3 * q); m0 = 0
    for k, (mel, har) in enumerate(formes):
        t = m0 * 3 * q
        for n, d in melodie(mel):
            if n is not None:
                p.poser(t + humain(0.006), accordeon(n, d * c * 0.93), 0.17, -0.12)
            t += d * c
        for i, h in enumerate(har):
            tb = (m0 + i) * 3 * q; r, iv = accord(h)
            bas = r - 12 if i % 2 == 0 else r - 12 + (7 if r - 12 + 7 < 50 else -5)
            p.poser(tb + humain(), contrebasse(bas, 1.5 * q), 0.34, 0.05)
            for b in (1, 2):
                for j, n in enumerate(voix(h, 52, 66)):
                    p.poser(tb + b * q + j * 0.006 + humain(0.005), corde(n, 0.30, 0.45, 0.985), 0.085 * (1.0 if b == 1 else 0.8), 0.35)
                p.poser(tb + b * q + humain(0.004), balai(0.16), 0.13, 0.3)
        m0 += 16
    finir(p, 'musique_1950', dossier, 0.8, 0.20)


def bossa(dossier):
    q = 60 / 124; c = q / 2
    A = "C5.3 A4.1 C5.2 D5.2 | E5.5 -.3 | D5.3 Bb4.1 D5.2 F5.2 | E5.3 D5.1 Bb4.2 -.2 | C5.3 E5.1 G5.2 E5.2 | F#5.2 Eb5.2 C5.2 A4.2 | Bb4.3 D5.1 F5.2 A5.2 | G5.4 E5.2 -.2"
    A2 = "C5.3 A4.1 C5.2 D5.2 | E5.3 F5.1 E5.2 C5.2 | D5.3 Bb4.1 D5.2 F5.2 | E5.3 G5.1 Bb5.2 -.2 | A5.3 G5.1 E5.2 C5.2 | Eb5.2 F#5.2 A5.2 C6.2 | Bb5.3 A5.1 G5.2 E5.2 | F5.6 -.2"
    B = "D5.2 F5.2 A5.4 | Db5.2 F5.2 G5.4 | E5.2 G5.2 C6.4 | A5.2 F#5.2 Eb5.2 D5.2 | B4.2 D5.2 F5.2 A5.2 | G5.6 -.2 | F5.3 D5.1 Bb4.2 D5.2 | E5.2 C5.2 D5.2 E5.2"
    R = "-.8 | -.4 C5.1 E5.1 G5.2 | F5.3 D5.1 Bb4.4 | -.4 E5.2 G5.2 | E5.6 -.2 | -.2 F#5.2 A5.4 | G5.2 F5.2 D5.2 Bb4.2 | A4.6 -.2"
    hA = "FM7 FM7 Gm7 C7 Am7 D7b9 Gm7 C7".split(); hA2 = hA[:-1] + ["FM7"]
    hB = "BbM7 Bbm6 Am7 D7b9 G7 G7 Gm7 C7".split(); hR = "FM7 FM7 Gm7 C7 Am7 D7b9 Gm7 FM7".split()
    formes = [(A, hA), (A2, hA2), (B, hB), (A2, hA2), (R, hR)]
    p = Piste(40 * 4 * q); m0 = 0
    motif = [(0, 1), (3, 1), (4, .7), (6, .9), (7, .5)], [(1, .8), (3, 1), (5, .7), (6, 1)]      # la main droite de la bossa, sur deux mesures
    for mel, har in formes:
        t = m0 * 4 * q
        for n, d in melodie(mel):
            if n is not None:
                p.poser(t + humain(), vibraphone(n, d * c), 0.20, -0.25)
            t += d * c
        for i, h in enumerate(har):
            tb = (m0 + i) * 4 * q; r, iv = accord(h); f = r - 12
            quinte = f + 7 if f + 7 < 52 else f - 5
            for x, n, v in ((0, f, 1.0), (3, f, 0.5), (4, quinte, 0.9), (7, quinte, 0.5)):
                p.poser(tb + x * c + humain(), contrebasse(n, 1.4 * c if x in (3, 7) else 2.6 * c), 0.30 * v, 0.05)
            for x, v in motif[i % 2]:
                for j, n in enumerate(voix(h, 53, 69)):
                    p.poser(tb + x * c + j * 0.004 + humain(0.005), corde(n, 0.42, 0.28, 0.991), 0.085 * v, 0.3)
            for x in range(8):
                p.poser(tb + x * c + humain(0.004), balai(0.07, 5200), 0.17 if x % 2 == 0 else 0.10, 0.45)
            for x in ((0, 3, 6) if i % 2 == 0 else (2, 5)):
                s = corde(88, 0.03, 0.9, 0.9)
                p.poser(tb + x * c + humain(0.003), filtre(s, 1500, 'high'), 0.05, -0.45)
        m0 += 8
    finir(p, 'musique_1960', dossier, 1.1, 0.26)


def ballade(dossier):
    q = 60 / 90; c = q / 2
    A = "-.2 B4.2 D5.2 F#5.2 | E5.5 C#5.1 A4.2 | F#5.6 E5.2 | -.8 | -.2 B4.2 D5.2 G5.2 | F#5.4 E5.2 C#5.2 | A5.6 F#5.2 | D#5.4 -.4"
    A2 = "-.2 B4.2 D5.2 F#5.2 | A5.5 G5.1 E5.2 | F#5.4 D5.2 E5.2 | C#5.6 -.2 | -.2 E5.2 G5.2 B5.2 | A5.4 F#5.2 E5.2 | D5.6 -.2 | -.8"
    B = "B5.4 A5.2 G5.2 | F#5.4 C#5.4 | G5.4 F#5.2 E5.2 | D5.4 E5.4 | B5.4 D6.2 B5.2 | A5.4 F#5.2 C#5.2 | E5.6 G5.2 | A5.4 -.4"
    hA = "Em9 A13 DM9 DM9 Em9 A13 F#m7 B7b9".split(); hA2 = "Em9 A13 DM9 F#m7 Em9 A13 DM9 DM9".split()
    hB = "GM7 F#m7 Em7 A9s GM7 F#m7 Em9 A13".split()
    p = Piste(28 * 4 * q); m0 = 0
    for k, (mel, har) in enumerate([(A, hA), (A2, hA2), (B, hB), (" | ".join(A2.split(" | ")[4:]), hA2[4:])]):
        t = m0 * 4 * q
        for n, d in melodie(mel):
            if n is not None:
                p.poser(t + humain(0.01), flute(n, d * c * 0.95), 0.15, -0.15)
            t += d * c
        for i, h in enumerate(har):
            tb = (m0 + i) * 4 * q; r, iv = accord(h)
            for x, d, v in ((0, 2.4 * q, 1.0), (5, 0.9 * q, 0.55), (7, 0.5 * q, 0.4)):
                for j, n in enumerate(voix(h, 55, 72)):
                    p.poser(tb + x * c + j * 0.007 + humain(), piano_electrique(n, d, 0.6 + 0.5 * v), 0.085 * v, 0.28)
            f = r - 12 if r - 12 >= 40 else r
            for x, n, d in ((0, f, 2.6), (3, f, 0.9), (4, f + 7 if f + 7 < 54 else f - 5, 1.6), (6, f + 12 if f < 44 else f, 0.9)):
                p.poser(tb + x * c + humain(), contrebasse(n, d * c), 0.30 * (1.0 if x in (0, 4) else 0.6), 0.0)
            for x in (0, 5):
                p.poser(tb + x * c + humain(0.004), grosse(), 0.26 if x == 0 else 0.17, 0.0)
            for x in (2, 6):
                p.poser(tb + x * c + humain(0.004), caisse(), 0.11, 0.1)
            for x in range(8):
                p.poser(tb + x * c + humain(0.003), balai(0.05, 7000), 0.13 if x % 2 == 0 else 0.08, 0.4)
        m0 += len(har)
    finir(p, 'musique_1970', dossier, 1.4, 0.30)


if __name__ == '__main__':
    d = sys.argv[1]
    valse(d); bossa(d); ballade(d)
