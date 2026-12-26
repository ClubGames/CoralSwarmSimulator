#!/usr/bin/env python3
"""Процедурные текстуры Coral Swarm Simulator (Pillow, без внешних ассетов).

256x256 тайлящиеся текстуры: песок, скала, каменная кладка, дерево и
каустика для водной поверхности. Запуск: python3 tools/generate_textures.py
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

SIZE = 256
OUT = os.path.join(os.path.dirname(__file__), "..", "textures")


def seeded():
    return random.Random(20261226)


def noise_field(cells, rng):
    """Поле шума с периодической решёткой — тайлится без швов."""
    grid = [[rng.random() for _ in range(cells)] for _ in range(cells)]
    img = Image.new("F", (SIZE, SIZE))
    px = img.load()
    for y in range(SIZE):
        gy = y / SIZE * cells
        y0 = int(gy) % cells
        y1 = (y0 + 1) % cells
        fy = gy - int(gy)
        fy = fy * fy * (3 - 2 * fy)
        for x in range(SIZE):
            gx = x / SIZE * cells
            x0 = int(gx) % cells
            x1 = (x0 + 1) % cells
            fx = gx - int(gx)
            fx = fx * fx * (3 - 2 * fx)
            top = grid[y0][x0] * (1 - fx) + grid[y0][x1] * fx
            bot = grid[y1][x0] * (1 - fx) + grid[y1][x1] * fx
            px[x, y] = top * (1 - fy) + bot * fy
    return img


def fbm(rng, octaves=(4, 8, 16, 32, 64), weights=(0.45, 0.28, 0.16, 0.08, 0.03)):
    total = Image.new("F", (SIZE, SIZE), 0.0)
    tp = total.load()
    wsum = sum(weights[:len(octaves)])
    for cells, w in zip(octaves, weights):
        layer = noise_field(cells, rng)
        lp = layer.load()
        for y in range(SIZE):
            for x in range(SIZE):
                tp[x, y] += lp[x, y] * w / wsum
    return total


def tinted(noise, base, lo, hi):
    img = Image.new("RGB", (SIZE, SIZE))
    px = img.load()
    np_ = noise.load()
    for y in range(SIZE):
        for x in range(SIZE):
            f = lo + (hi - lo) * np_[x, y]
            px[x, y] = tuple(max(0, min(255, int(c * f))) for c in base)
    return img


def save(img, name):
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name))
    print("texture", name)


def make_sand():
    rng = seeded()
    img = tinted(fbm(rng), (240, 234, 214), 0.84, 1.04)
    d = ImageDraw.Draw(img)
    for _ in range(5200):
        x, y = rng.randrange(SIZE), rng.randrange(SIZE)
        if rng.random() < 0.55:
            col = (196, 186, 158)
        else:
            col = (255, 252, 240)
        d.ellipse([x, y, x + 1, y + 1], fill=col)
    for _ in range(26):  # редкие розовые ракушки-крошки
        x, y = rng.randrange(SIZE), rng.randrange(SIZE)
        d.ellipse([x, y, x + 3, y + 2], fill=(238, 190, 175))
    save(img, "sand.png")


def make_rock():
    rng = seeded()
    img = tinted(fbm(rng), (158, 155, 150), 0.68, 1.18)
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(46):  # трещины случайным блужданием
        x, y = rng.randrange(SIZE), rng.randrange(SIZE)
        ang = rng.random() * math.tau
        for _ in range(rng.randrange(18, 55)):
            nx = x + math.cos(ang) * 2
            ny = y + math.sin(ang) * 2
            if abs(nx - x) < 6 and abs(ny - y) < 6:
                d.line([(x, y), (nx % SIZE, ny % SIZE)], fill=(88, 86, 84, 200), width=1)
            x, y = nx % SIZE, ny % SIZE
            ang += rng.uniform(-0.7, 0.7)
    for _ in range(900):
        x, y = rng.randrange(SIZE), rng.randrange(SIZE)
        d.ellipse([x, y, x + 1, y + 1], fill=(120, 118, 112, 160))
    save(img, "rock.png")


def make_stone():
    rng = seeded()
    img = Image.new("RGB", (SIZE, SIZE), (112, 106, 100))
    d = ImageDraw.Draw(img)
    rows = 4
    rh = SIZE // rows
    for r in range(rows):
        offset = (SIZE // 6) if r % 2 else 0
        bw = SIZE // 3
        for c in range(-1, 5):
            x0 = c * bw + offset - bw // 2
            y0 = r * rh
            shade = rng.randrange(-16, 17)
            base = (172 + shade, 168 + shade, 160 + shade)
            for ox in (-SIZE, 0, SIZE):
                d.rounded_rectangle([x0 + ox + 3, y0 + 3, x0 + ox + bw - 3, y0 + rh - 3],
                                    radius=8, fill=base)
                d.line([(x0 + ox + 8, y0 + 6), (x0 + ox + bw - 8, y0 + 6)],
                       fill=(196, 192, 184), width=3)
    d2 = ImageDraw.Draw(img, "RGBA")
    for _ in range(1200):
        x, y = rng.randrange(SIZE), rng.randrange(SIZE)
        d2.ellipse([x, y, x + 1, y + 1], fill=(130, 126, 118, 130))
    save(img, "stone.png")


def make_wood():
    rng = seeded()
    img = Image.new("RGB", (SIZE, SIZE), (140, 98, 58))
    d = ImageDraw.Draw(img, "RGBA")
    planks = 4
    ph = SIZE // planks
    for p in range(planks):
        y0 = p * ph
        shade = rng.randrange(-14, 15)
        d.rectangle([0, y0, SIZE, y0 + ph], fill=(148 + shade, 104 + shade, 62 + shade))
        for _ in range(16):  # волокна древесины
            yy = y0 + rng.randrange(4, ph - 4)
            pts = []
            for x in range(0, SIZE + 1, 16):
                pts.append((x, yy + math.sin(x * 0.05 + p) * 2))
            d.line(pts, fill=(110, 74, 40, 120), width=1)
        d.line([(0, y0 + ph - 1), (SIZE, y0 + ph - 1)], fill=(84, 56, 32), width=3)
        if rng.random() < 0.7:  # сучок
            kx, ky = rng.randrange(SIZE), y0 + ph // 2
            d.ellipse([kx - 5, ky - 3, kx + 5, ky + 3], outline=(96, 64, 36), width=2)
    save(img, "wood.png")


def make_surface():
    rng = seeded()
    layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(110):
        cx, cy = rng.randrange(SIZE), rng.randrange(SIZE)
        rx, ry = rng.randrange(12, 44), rng.randrange(8, 26)
        for ox in (-SIZE, 0, SIZE):
            for oy in (-SIZE, 0, SIZE):
                d.ellipse([cx + ox - rx, cy + oy - ry, cx + ox + rx, cy + oy + ry],
                          outline=(230, 250, 255, 150), width=3)
    layer = layer.filter(ImageFilter.GaussianBlur(1.6))
    sharp = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d2 = ImageDraw.Draw(sharp)
    for _ in range(60):
        cx, cy = rng.randrange(SIZE), rng.randrange(SIZE)
        rx, ry = rng.randrange(6, 20), rng.randrange(4, 12)
        for ox in (-SIZE, 0, SIZE):
            for oy in (-SIZE, 0, SIZE):
                d2.ellipse([cx + ox - rx, cy + oy - ry, cx + ox + rx, cy + oy + ry],
                           outline=(255, 255, 255, 170), width=2)
    out = Image.alpha_composite(layer, sharp)
    save(out, "surface.png")


def main():
    make_sand()
    make_rock()
    make_stone()
    make_wood()
    make_surface()
    print("done")


if __name__ == "__main__":
    main()
