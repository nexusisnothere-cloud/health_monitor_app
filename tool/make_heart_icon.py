#!/usr/bin/env python3
"""
Genera icono pixelado estilo Minecraft:
corazón rojo (8x8 bloques) + cruz verde cúbica, sobre canvas teal (#00696B).

Guarda:
  assets/icon/app_icon.png      → teal sólido (background del launcher)
  assets/icon/app_icon_fg.png   → corazón + cruz (foreground del launcher)
"""

import os
from PIL import Image, ImageDraw

SIZE = 512      # canvas del launcher
BLOCK = 64      # bloques lógicos
TILE = 8        # sprite 8x8

BG = (0, 105, 107, 255)        # teal #00696B
GREEN = (50, 205, 50, 255)     # Minecraft verde
RED = (220, 20, 60, 255)
RED_DARK = (150, 15, 45, 255)
RED_LIGHT = (255, 60, 100, 255)


def blk(img, draw, x, y, color):
    draw.rectangle((x * BLOCK, y * BLOCK,
                    x * BLOCK + BLOCK - 1, y * BLOCK + BLOCK - 1),
                   fill=color)


def main():
    root = os.path.abspath(os.path.join(
        os.path.dirname(__file__), "..", "assets", "icon"))
    os.makedirs(root, exist_ok=True)

    # corazón 8x8 lógico (x, y, color)
    heart = [
        (3, 0, RED),
        (2, 1, RED), (3, 1, RED), (4, 1, RED),
        (1, 2, RED), (2, 2, RED), (3, 2, RED_DARK),
        (4, 2, RED), (5, 2, RED),
        (0, 3, RED), (1, 3, RED_DARK), (2, 3, RED_LIGHT),
        (3, 3, RED_LIGHT), (4, 3, RED_DARK), (5, 3, RED), (6, 3, RED),
        (0, 4, RED), (1, 4, RED_DARK), (2, 4, RED_LIGHT),
        (3, 4, RED_LIGHT), (4, 4, RED_DARK), (5, 4, RED), (6, 4, RED),
        (1, 5, RED), (2, 5, RED), (3, 5, RED),
        (4, 5, RED), (5, 5, RED),
        (2, 6, RED), (3, 6, RED), (4, 6, RED),
        (3, 7, RED),
    ]

    cx, cy = 3, 3  # centro de la cruz
    for dx in (-1, 0, 1):
        heart.append((cx + dx, cy, GREEN))
    for dy in (-1, 0, 1):
        heart.append((cx, cy + dy, GREEN))

    # dibujo sprite
    sprite = Image.new("RGBA", (TILE * BLOCK, TILE * BLOCK), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sprite)
    for x, y, c in heart:
        blk(sd, x, y, c)

    off_x = (SIZE - sprite.size[0]) // 2
    off_y = (SIZE - sprite.size[1]) // 2

    # foreground = corazón+cruz sobre negro (transparente para adaptive_icon)
    fg = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    fg.paste(sprite, (off_x, off_y), sprite)
    fg.save(os.path.join(root, "app_icon_fg.png"))

    # background = teal sólido
    Image.new("RGBA", (SIZE, SIZE), BG).save(os.path.join(root, "app_icon.png"))

    print("OK:", os.path.join(root, "app_icon.png"),
          os.path.join(root, "app_icon_fg.png"))


if __name__ == "__main__":
    main()
