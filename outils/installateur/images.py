"""Les deux images de l'installateur (BMP), tirées de l'icône.
docker run --rm -v "$PWD":/p -w /p/outils/installateur --entrypoint python3 ceep3/montage images.py"""
from PIL import Image, ImageDraw
icone = Image.open("../icone/icone.png").convert("RGBA")
HAUT, MILIEU, BAS = (58, 42, 70), (134, 80, 98), (240, 168, 98)

def ciel(l, h):
    im = Image.new("RGB", (l, h))
    d = ImageDraw.Draw(im)
    for y in range(h):
        t = y / (h - 1)
        a, b, u = (HAUT, MILIEU, t / .6) if t < .6 else (MILIEU, BAS, (t - .6) / .4)
        d.line([(0, y), (l, y)], fill=tuple(round(p + (q - p) * u) for p, q in zip(a, b)))
    return im

E = 4  # dessiné en grand, puis réduit
cote = ciel(164 * E, 314 * E)
d = ImageDraw.Draw(cote)
for x, y, r in [(22, 30, 1.6), (130, 22, 2), (60, 58, 1.1), (146, 76, 1.3), (14, 92, 1.2), (96, 34, 1), (40, 250, 1), (138, 232, 1.2)]:
    d.ellipse([(x - r) * E, (y - r) * E, (x + r) * E, (y + r) * E], fill=(255, 240, 215))
# La planète seule, découpée dans l'icône (cercle et feuilles).
k = 512 * 4
masque = Image.new("L", (k, k), 0)
m = ImageDraw.Draw(masque)
m.ellipse([105 * 4, 181 * 4, 407 * 4, 483 * 4], fill=255)
masque = masque.resize((512, 512), Image.LANCZOS)
feuilles = Image.new("L", (512, 512), 0)
src, dst = icone.load(), feuilles.load()
for y in range(60, 230):
    for x in range(125, 395):
        r, g, b, _ = src[x, y]
        if g > r + 12 and g > b + 12 or r + g + b < 235 and g >= r - 6:
            dst[x, y] = 255
planete = icone.copy()
planete.putalpha(Image.composite(Image.new("L", (512, 512), 255), feuilles, masque))
planete = planete.crop((100, 60, 412, 488))
L = 124 * E
planete = planete.resize((L, L * 428 // 312), Image.LANCZOS)
cote.paste(planete, (20 * E, 76 * E), planete)
cote.resize((164, 314), Image.LANCZOS).save("cote.bmp")

entete = Image.new("RGB", (150 * E, 57 * E), "white")
p = icone.resize((49 * E, 49 * E), Image.LANCZOS)
entete.paste(p, (97 * E, 4 * E), p)
entete.resize((150, 57), Image.LANCZOS).save("entete.bmp")
