#!/usr/bin/env python3
"""Fond animé original : une carte en courbes de niveau dont le relief respire lentement. Boucle parfaite de 20 s.
genere-fond.py [sortie.mp4]            la vidéo
genere-fond.py image.png 0             une seule image, à l'instant 0 (en images)"""
import numpy as np, os, subprocess, sys
W, H, FPS, DUREE = 1920, 1080, 24, 20
N = FPS * DUREE
TAU = 2 * np.pi
rng = np.random.default_rng(21)
y, x = np.mgrid[0:H, 0:W].astype(np.float32) / H
# Relief : des ondes larges, chacune tourne un nombre entier de fois par boucle pour que la fin rejoigne le début
ondes = []
for _ in range(11):
    a, f = rng.random() * TAU, rng.uniform(.35, 1.5)
    ondes.append(((np.cos(a) * x + np.sin(a) * y) * TAU * f + rng.random() * TAU, rng.choice([-1, 1]), .9 / (f + .35)))
c = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32)
BAS, HAUT, LIGNE, FORTE = c("10171e"), c("1d2b36"), c("33485a"), c("4fc3a1")

def image(n):
    t = n / N
    h = sum(p * np.sin(ph + .55 * np.sin(TAU * t * s + k)) for k, (ph, s, p) in enumerate(ondes))
    v = h * 2.2
    dy, dx = np.gradient(v)
    pente = np.sqrt(dx * dx + dy * dy) + 1e-4
    def courbe(pas, epais):   # distance en pixels à la courbe la plus proche, donc un trait d'épaisseur constante
        d = np.abs((v / pas + .5) % 1 - .5) * pas / pente
        return np.clip(epais - d, 0, 1)[..., None]
    k = np.clip((h + 4) / 8, 0, 1)[..., None]
    im = BAS * (1 - k) + HAUT * k
    fine, forte = courbe(1, 1.1), courbe(5, 1.6)
    im = im * (1 - .7 * fine) + LIGNE * .7 * fine
    im = im * (1 - .75 * forte) + FORTE * .75 * forte
    return np.clip(im + .5, 0, 255).astype(np.uint8)

sortie = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/Pictures/Fonds-animes/courbes.mp4")
if len(sys.argv) > 2:
    from PIL import Image
    Image.fromarray(image(int(sys.argv[2]))).save(sortie); sys.exit()
os.makedirs(os.path.dirname(os.path.abspath(sortie)), exist_ok=True)
p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                      "-c:v", "libx264", "-preset", "medium", "-crf", "20", "-pix_fmt", "yuv420p", "-movflags", "+faststart", sortie], stdin=subprocess.PIPE)
for n in range(N): p.stdin.write(image(n).tobytes())
p.stdin.close(); sys.exit(p.wait())
