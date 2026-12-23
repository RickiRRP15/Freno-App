"""Genera el ícono de Freno (1024x1024, sin transparencia)."""
import sys
from PIL import Image, ImageDraw, ImageFilter

S = 2048  # se dibuja al doble y se reduce para suavizar bordes
img = Image.new("RGB", (S, S))
px = img.load()
# Fondo: degradado diagonal oscuro
top = (34, 14, 24)
bot = (8, 8, 14)
for y in range(S):
    t = y / (S - 1)
    row = tuple(int(top[i] * (1 - t) + bot[i] * t) for i in range(3))
    for x in range(S):
        px[x, y] = row

# Resplandor naranja detrás del anillo
glow = Image.new("RGB", (S, S), (0, 0, 0))
gd = ImageDraw.Draw(glow)
gd.ellipse((S*0.18, S*0.18, S*0.82, S*0.82), fill=(255, 90, 50))
glow = glow.filter(ImageFilter.GaussianBlur(S * 0.09))
img = Image.blend(img, glow, 0.35)

# Anillo con degradado naranja -> rosa
ring = Image.new("L", (S, S), 0)
rd = ImageDraw.Draw(ring)
c = S / 2
R = S * 0.34
w = S * 0.075
rd.ellipse((c - R, c - R, c + R, c + R), fill=255)
rd.ellipse((c - R + w, c - R + w, c + R - w, c + R - w), fill=0)
grad = Image.new("RGB", (S, S))
gp = grad.load()
a = (255, 104, 50)
b = (255, 58, 118)
for y in range(S):
    for x in range(0, S, 1):
        t = (x + y) / (2 * S)
        gp[x, y] = tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3))
img.paste(grad, (0, 0), ring)

# Dos barras de pausa blancas, redondeadas
d = ImageDraw.Draw(img)
bw = S * 0.075
bh = S * 0.30
gap = S * 0.055
r = bw / 2
for cx in (c - gap - bw / 2, c + gap + bw / 2):
    d.rounded_rectangle((cx - bw / 2, c - bh / 2, cx + bw / 2, c + bh / 2), radius=r, fill=(255, 255, 255))

img = img.resize((1024, 1024), Image.LANCZOS)
img.save(sys.argv[1])
print("ok", sys.argv[1])
