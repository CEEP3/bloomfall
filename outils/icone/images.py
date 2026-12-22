"""grand.svg et petit.svg -> toutes les tailles, l'icône Windows (.ico) et une planche pour juger."""
import cairosvg, io, struct
from PIL import Image
def r(n): return Image.open(io.BytesIO(cairosvg.svg2png(url='petit.svg' if n <= 48 else 'grand.svg', output_width=n*4, output_height=n*4))).convert('RGBA').resize((n, n), Image.LANCZOS)
def octets(n):
    b = io.BytesIO(); r(n).save(b, 'PNG', optimize=True); return b.getvalue()
r(512).save('icone.png', optimize=True); r(192).save('icone-192.png', optimize=True)
c = Image.new('RGBA', (220, 300)); c.paste(r(220), (0, 0)); c.save('chargement.png', optimize=True)      # la barre passe dessous
p = r(180); f = Image.new('RGB', p.size, (138, 85, 96)); f.paste(p, (0, 0), p); f.save('apple-touch-icon.png', optimize=True)
T = [16, 24, 32, 48, 64, 128, 256]; I = [octets(n) for n in T]; o = 6 + 16*len(T); h = struct.pack('<HHH', 0, 1, len(T))
for n, i in zip(T, I): h += struct.pack('<BBBBHHII', n % 256, n % 256, 0, 0, 1, 32, len(i), o); o += len(i)
open('bloomfall.ico', 'wb').write(h + b''.join(I))
P = Image.new('RGB', (1100, 540), (32, 33, 36)); P.paste((241, 243, 244), (560, 270, 1100, 540)); P.paste(r(512), (14, 14), r(512)); x = 580
for n in [16, 24, 32, 48, 64, 128]:
    for y in (40, 310): P.paste(r(n), (x, y), r(n))
    x += n + 24
for k, n in enumerate([16, 32]):
    g = r(n).resize((128, 128), Image.NEAREST)
    for y in (125, 395): P.paste(g, (580 + k*150, y), g)
P.save('/sortie/planche.png')
