"""Genera el icono de Health Monitor: corazon blanco expresivo sobre
fondo verde azulado de la marca (#00696B), con pulso/ECG integrado.
Salida: assets/icon/app_icon.png (1024x1024)."""
import math

from PIL import Image, ImageDraw

SIZE = 1024
BG = (0x00, 0x69, 0x6B)          # AppColors.seed
BG_DARK = (0x00, 0x4F, 0x52)     # sombra inferior
FG = (255, 255, 255)             # corazon blanco
ACCENT = (0xB2, 0xFF, 0xF5)      # linea de pulso menta

img = Image.new("RGB", (SIZE, SIZE), BG)
d = ImageDraw.Draw(img, "RGBA")

# Degradado vertical sutil.
for y in range(SIZE):
    t = y / SIZE
    c = tuple(int(BG[i] + (BG_DARK[i] - BG[i]) * t) for i in range(3))
    d.line([(0, y), (SIZE, y)], fill=c)

# Circulo central claro (halo del latido de la bienvenida).
cx = cy = SIZE // 2
d.ellipse([cx - 330, cy - 330, cx + 330, cy + 330],
          fill=(255, 255, 255, 28))

# Corazon parametrico.
def heart(t):
    x = 16 * math.sin(t) ** 3
    y = (13 * math.cos(t) - 5 * math.cos(2 * t)
         - 2 * math.cos(3 * t) - math.cos(4 * t))
    return x, -y

pts = []
N = 220
for i in range(N):
    t = 2 * math.pi * i / N
    x, y = heart(t)
    px = cx + x * 17.5
    py = cy - 40 + y * 17.5
    pts.append((px, py))
d.polygon(pts, fill=FG)

# Linea de pulso (ECG) atravesando el corazon.
pulse = [(cx - 260, cy + 60), (cx - 120, cy + 60), (cx - 70, cy - 30),
         (cx - 10, cy + 130), (cx + 60, cy - 70), (cx + 110, cy + 60),
         (cx + 260, cy + 60)]
d.line(pulse, fill=ACCENT, width=26, joint="curve")
d.line(pulse, fill=BG, width=10, joint="curve")
for p in pulse[1:-1]:
    d.ellipse([p[0] - 7, p[1] - 7, p[0] + 7, p[1] + 7], fill=ACCENT)

img.save("assets/icon/app_icon.png")
print("OK assets/icon/app_icon.png", img.size)
