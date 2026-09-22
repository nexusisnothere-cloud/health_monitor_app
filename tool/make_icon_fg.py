"""Genera el foreground adaptativo: corazon + pulso sobre fondo
transparente, centrado y con margen de zona segura (66dp de 108dp).
Salida: assets/icon/app_icon_fg.png (1024x1024)."""
import math

from PIL import Image, ImageDraw

SIZE = 1024
FG = (255, 255, 255, 255)
BG = (0, 105, 107, 255)
ACCENT = (178, 255, 245, 255)

img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
d = ImageDraw.Draw(img)

cx = cy = SIZE // 2
# Halo.
d.ellipse([cx - 260, cy - 260, cx + 260, cy + 260],
          fill=(255, 255, 255, 30))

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
    pts.append((cx + x * 13.5, cy - 30 + y * 13.5))
d.polygon(pts, fill=FG)

pulse = [(cx - 200, cy + 46), (cx - 92, cy + 46), (cx - 54, cy - 23),
         (cx - 8, cy + 100), (cx + 46, cy - 54), (cx + 85, cy + 46),
         (cx + 200, cy + 46)]
d.line(pulse, fill=ACCENT, width=20, joint="curve")
d.line(pulse, fill=BG, width=8, joint="curve")
for p in pulse[1:-1]:
    d.ellipse([p[0] - 6, p[1] - 6, p[0] + 6, p[1] + 6], fill=ACCENT)

img.save("assets/icon/app_icon_fg.png")
print("OK assets/icon/app_icon_fg.png", img.size)
