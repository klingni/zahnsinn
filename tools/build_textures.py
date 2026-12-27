#!/usr/bin/env python3
"""Erzeugt die Texturen für Boden, Wand und Holz unter textures/.

Aufruf: python3 tools/build_textures.py  (braucht numpy und Pillow)
Alles ist selbst berechnet, es werden keine fremden Bilder verwendet.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "textures"
SEED = 7

CREAM = (238, 228, 208)
SAGE = (190, 214, 202)
GROUT = (203, 193, 176)
SPECKLES = [(222, 150, 140), (130, 176, 164), (250, 246, 236), (206, 176, 130)]
WALL = (255, 240, 212)
PANEL = (142, 199, 182)
PANEL_LINE = (112, 170, 154)
PANEL_LIGHT = (166, 216, 200)
PANEL_EDGE = (104, 158, 144)
TRIM = (255, 250, 238)

rng = np.random.default_rng(SEED)


def noise(width, height, cells_x, cells_y):
    """Kachelbares weiches Rauschen (0..1)."""
    grid = np.pad(rng.random((cells_y, cells_x)), 2, mode="wrap")
    size = ((cells_x + 4) * width // cells_x, (cells_y + 4) * height // cells_y)
    image = Image.fromarray((grid * 255).astype("uint8")).resize(size, Image.BICUBIC)
    left, top = 2 * width // cells_x, 2 * height // cells_y
    return np.asarray(image).astype(float)[top:top + height, left:left + width] / 255


def to_image(values):
    return Image.fromarray(values.clip(0, 255).astype("uint8"))


def floor_tiles(size=1024):
    """2 x 2 Fliesen in zwei Tönen mit Sprenkeln und weichen Fugen."""
    tile = size // 2
    base = np.zeros((size, size, 3))
    for y in range(2):
        for x in range(2):
            base[y * tile:(y + 1) * tile, x * tile:(x + 1) * tile] = CREAM if (x + y) % 2 == 0 else SAGE
    image = to_image(base * (0.955 + 0.07 * noise(size, size, 6, 6))[..., None])
    draw = ImageDraw.Draw(image)
    for _ in range(420):
        x, y = rng.integers(14, size - 14, 2)
        radius, angle = rng.uniform(2, 5.5), rng.uniform(0, 2 * np.pi)
        points = [(x + np.cos(angle + k * 1.57) * radius * rng.uniform(.6, 1.3),
                   y + np.sin(angle + k * 1.57) * radius * rng.uniform(.6, 1.3)) for k in range(4)]
        below = np.array(image.getpixel((int(x), int(y))))
        color = below * .45 + np.array(SPECKLES[rng.integers(len(SPECKLES))]) * .55
        draw.polygon(points, fill=tuple(color.astype(int)))
    mask = Image.new("L", (size, size), 0)
    mask_draw = ImageDraw.Draw(mask)
    for y in range(2):
        for x in range(2):
            mask_draw.rounded_rectangle(
                [x * tile + 6, y * tile + 6, (x + 1) * tile - 7, (y + 1) * tile - 7], 26, fill=255)
    return Image.composite(image, Image.new("RGB", (size, size), GROUT), mask.filter(ImageFilter.GaussianBlur(1.6)))


def wall_panel(width=512, height=1280, meters=3.0, boards=8):
    """Wand 1,2 m x 3 m: unten Holzvertäfelung mit Leiste, oben Creme."""
    image = Image.new("RGB", (width, height), WALL)
    draw = ImageDraw.Draw(image)

    def row(height_m):
        return int(round(height - height_m * height / meters))

    draw.rectangle([0, row(1.12), width, height], fill=PANEL)
    for i in range(boards):
        x = i * width // boards
        draw.rectangle([x, row(1.12), x + 2, height], fill=PANEL_LINE)
        draw.rectangle([x + 3, row(1.12), x + 5, height], fill=PANEL_LIGHT)
    draw.rectangle([0, row(1.20), width, row(1.10)], fill=TRIM)
    draw.rectangle([0, row(1.10), width, row(1.085)], fill=PANEL_EDGE)
    draw.rectangle([0, row(0.14), width, height], fill=TRIM)
    draw.rectangle([0, row(0.14) - 2, width, row(0.14)], fill=PANEL_EDGE)
    # Zu Boden und Decke hin etwas dunkler (angedeutete Umgebungsverdeckung)
    y = np.linspace(meters, 0, height)
    shade = 1 - 0.10 * np.exp(-y / 0.18) - 0.05 * np.clip((y - 2.4) / 0.6, 0, 1)
    return to_image(np.asarray(image).astype(float) * shade[:, None, None])


def wood_grain(size=512):
    """Holzmaserung in Graustufen, wird mit der Eckpunktfarbe multipliziert."""
    y = np.mgrid[0:size, 0:size][0] / size
    warp = noise(size, size, 3, 8) * 1.6
    grain = 0.90 + 0.055 * np.sin((y * 14 + warp) * 2 * np.pi) + 0.05 * (noise(size, size, 2, 64) - .5) * 2
    return to_image(np.clip(grain, 0, 1) * 255).convert("RGB")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for build in (floor_tiles, wall_panel, wood_grain):
        build().save(OUT / f"{build.__name__}.png", optimize=True)
        print(build.__name__)
