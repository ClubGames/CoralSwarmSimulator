#!/usr/bin/env python3
"""Генератор спрайтов предметов для магазина Coral Swarm Simulator.

Рисует плоские иконки 128x128 (с суперсемплингом x4): инструменты,
баллоны, ласты, рыбок и бусты. Запуск: python3 tools/generate_item_icons.py
"""
from PIL import Image, ImageDraw
import math
import os

S = 4          # supersampling
W = 128 * S
OUT = os.path.join(os.path.dirname(__file__), "..", "icons", "items")


def canvas():
    return Image.new("RGBA", (W, W), (0, 0, 0, 0))


def save(img, name):
    os.makedirs(OUT, exist_ok=True)
    img = img.resize((128, 128), Image.LANCZOS)
    img.save(os.path.join(OUT, name))
    print("icon", name)


def line(d, pts, col, w=6):
    d.line([(x * S, y * S) for x, y in pts], fill=col + (255,), width=w * S, joint="curve")


def poly(d, pts, col, outline=None, ow=3):
    p = [(x * S, y * S) for x, y in pts]
    d.polygon(p, fill=col + (255,))
    if outline:
        d.line(p + [p[0]], fill=outline + (255,), width=ow * S, joint="curve")


def ell(d, box, col, outline=None, ow=3):
    b = [box[0] * S, box[1] * S, box[2] * S, box[3] * S]
    d.ellipse(b, fill=col + (255,) if col else None,
              outline=(outline + (255,)) if outline else None, width=ow * S)


def rrect(d, box, r, col, outline=None, ow=3):
    b = [box[0] * S, box[1] * S, box[2] * S, box[3] * S]
    d.rounded_rectangle(b, radius=r * S, fill=col + (255,) if col else None,
                        outline=(outline + (255,)) if outline else None, width=ow * S)


def circ(d, cx, cy, r, col, outline=None, ow=3):
    ell(d, (cx - r, cy - r, cx + r, cy + r), col, outline, ow)


def darken(c, f=0.75):
    return tuple(max(0, int(v * f)) for v in c)


def lighten(c, f=1.35):
    return tuple(min(255, int(v * f)) for v in c)


BROWN = (122, 78, 42)
DARK = (38, 48, 64)
STEEL = (170, 182, 196)


# ------------------------------ Инструменты ------------------------------

def tool_net(i):
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    ring_cols = [(150, 160, 172), (90, 200, 225), (110, 215, 235), (140, 225, 250),
                 (160, 235, 255), (255, 205, 80), (255, 225, 120), (255, 240, 170)]
    ring_c = ring_cols[i]
    # рукоять по диагонали
    line(d, [(30, 100), (78, 52)], BROWN, 9)
    # ободок
    cx, cy, r = 88, 40, 30 + i
    d.ellipse([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S],
              outline=ring_c + (255,), width=(6 + i // 2) * S)
    # сеть: крест-накрест внутри
    mesh = (210, 240, 250, 160)
    for k in range(-2, 3):
        off = k * 12
        d.line([((cx - r + 4 + off) * S, (cy - r + 4) * S), ((cx + r - 4 + off) * S, (cy + r - 4) * S)], fill=mesh, width=2 * S)
        d.line([((cx - r + 4) * S, (cy - r + 4 + off) * S), ((cx + r - 4) * S, (cy + r - 4 + off) * S)], fill=mesh, width=2 * S)
    circ(d, cx - r + 6, cy - r + 6, 4, (255, 255, 255))
    return img


def tool_fork(i, col, prong_len=34):
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    dark = darken(col)
    line(d, [(34, 102), (66, 70)], darken(BROWN, 0.8) if i % 2 else BROWN, 9)
    circ(d, 70, 66, 10, col, dark, 2)
    for dx, tilt in [(-16, -14), (0, 0), (16, 14)]:
        x0, y0 = 70 + dx * 0.5, 60
        x1, y1 = 70 + dx + tilt * 0.4, 60 - prong_len
        line(d, [(x0, y0), (x1, y1)], col, 7)
        poly(d, [(x1 - 5, y1 + 6), (x1, y1 - 8), (x1 + 5, y1 + 6)], lighten(col))
    return img


def tool_harpoon(i):
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    line(d, [(26, 104), (84, 46)], (70, 90, 110), 8)
    line(d, [(84, 46), (102, 28)], STEEL, 7)
    poly(d, [(100, 22), (116, 30), (102, 44)], (200, 215, 230), DARK, 2)
    poly(d, [(96, 32), (88, 26), (94, 20)], STEEL)  # зазубрина
    circ(d, 30, 100, 6, (140, 60, 50))
    return img


def tool_spear(col, gem):
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    line(d, [(28, 106), (76, 58)], (90, 100, 130), 8)
    poly(d, [(70, 22), (100, 44), (82, 80), (58, 60)], col, darken(col), 3)
    poly(d, [(73, 32), (91, 48), (79, 70), (65, 56)], lighten(col))
    circ(d, 74, 56, 7, gem)
    for sx, sy in [(46, 40), (104, 78), (96, 34)]:
        line(d, [(sx, sy), (sx + 8, sy - 8)], (255, 255, 255), 3)
    return img


def tool_staff():
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    line(d, [(40, 112), (76, 24)], (150, 105, 45), 8)
    line(d, [(40, 112), (76, 24)], (215, 165, 70), 3)
    # навершие: полукруги-волны и сфера
    for r in (22, 15):
        d.arc([(64 - r) * S, (20 - r) * S, (88 + r) * S, (46 + r) * S], start=200, end=520, fill=(255, 205, 80, 255), width=5 * S)
    circ(d, 76, 26, 12, (110, 225, 255), (255, 215, 110), 3)
    circ(d, 72, 21, 4, (255, 255, 255))
    poly(d, [(76, 44), (68, 58), (84, 58)], (255, 205, 80))
    return img


def make_tools():
    save(tool_net(0), "tool_0.png")
    save(tool_net(1), "tool_1.png")
    save(tool_fork(2, (255, 120, 165), 30), "tool_2.png")
    save(tool_fork(3, (255, 105, 70), 38), "tool_3.png")
    save(tool_harpoon(4), "tool_4.png")
    save(tool_spear((95, 210, 245), (255, 120, 180)), "tool_5.png")
    save(tool_fork(6, (255, 196, 60), 42), "tool_6.png")
    save(tool_staff(), "tool_7.png")


# ------------------------------ Баллоны -----------------------------------

def backpack(i, col):
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    w = 40 + i * 3
    x0, x1 = 64 - w // 2, 64 + w // 2
    y0, y1 = 30, 106
    rrect(d, (x0, y0, x1, y1), 16, col, darken(col, 0.6), 3)
    # блик
    rrect(d, (x0 + 8, y0 + 10, x0 + 8 + w // 4, y1 - 22), 8, lighten(col, 1.25))
    # вентиль и ручка
    rrect(d, (58, 18, 70, 32), 4, STEEL, DARK, 2)
    d.arc([(48) * S, 6 * S, 80 * S, 24 * S], start=180, end=360, fill=DARK + (255,), width=4 * S)
    # манометр
    circ(d, 64, 52, 11, (240, 250, 255), DARK, 3)
    line(d, [(64, 52), (71, 45)], (220, 60, 60), 3)
    # ремни
    for yy in (74, 92):
        line(d, [(x0 + 3, yy), (x1 - 3, yy)], darken(col, 0.65), 5)
    if i >= 5:
        circ(d, x0 + 4, y0 + 6, 4, (255, 255, 255))
        for sx, sy in [(x1 - 10, y0 + 12), (x0 + 12, y1 - 8)]:
            line(d, [(sx, sy), (sx + 7, sy - 7)], (255, 255, 255), 3)
    return img


def make_backpacks():
    cols = [(175, 185, 198), (140, 200, 235), (85, 205, 240), (60, 215, 195),
            (70, 140, 240), (255, 196, 60), (255, 130, 180), (185, 120, 245)]
    for i, c in enumerate(cols):
        save(backpack(i, c), f"backpack_{i}.png")


# ------------------------------ Ласты -------------------------------------

def fin_pair(col):
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    dark = darken(col, 0.7)
    for off in (0, 1):
        cx = 42 + off * 46
        pts = [(cx - 12, 92), (cx - 16, 52), (cx - 4, 26), (cx + 12, 30), (cx + 16, 62), (cx + 12, 92)]
        poly(d, pts, col, dark, 3)
        # рёбра
        for k in range(3):
            yy = 44 + k * 16
            line(d, [(cx - 11, yy), (cx + 11, yy)], lighten(col, 1.2), 3)
    # перемычка
    rrect(d, (30, 94, 98, 106), 5, dark)
    return img


def make_fins():
    cols = [(255, 205, 60), (255, 150, 50), (240, 80, 80), (255, 120, 185),
            (170, 110, 240), (80, 210, 245), (255, 196, 60)]
    for i, c in enumerate(cols):
        save(fin_pair(c), f"fin_{i}.png")


# ------------------------------ Рыбки и бусты -----------------------------

def fish(col, crown=False):
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    dark = darken(col, 0.72)
    # хвост
    poly(d, [(86, 64), (112, 42), (108, 64), (112, 86)], darken(col, 0.85), dark, 3)
    # тело
    ell(d, (22, 40, 96, 88), col, dark, 3)
    # брюшко
    ell(d, (36, 62, 84, 84), lighten(col, 1.3))
    # полоски
    for xx in (58, 72):
        d.arc([(xx - 16) * S, 42 * S, (xx + 16) * S, 86 * S], start=270, end=90, fill=dark + (255,), width=5 * S)
    # плавник сверху
    poly(d, [(52, 42), (66, 26), (80, 42)], darken(col, 0.85), dark, 2)
    # глаз
    circ(d, 44, 58, 8, (255, 255, 255))
    circ(d, 43, 59, 4.5, (20, 30, 45))
    circ(d, 41, 56, 1.8, (255, 255, 255))
    # рот
    d.arc([26 * S, 62 * S, 40 * S, 74 * S], start=300, end=80, fill=dark + (255,), width=3 * S)
    if crown:
        gold = (255, 196, 60); gd = (190, 130, 30)
        for k, xx in enumerate((48, 64, 80)):
            poly(d, [(xx - 8, 40), (xx, 20), (xx + 8, 40)], gold, gd, 2)
        rrect(d, (40, 36, 88, 46), 4, gold, gd, 2)
        circ(d, 64, 24, 4, (255, 110, 140))
    return img


def shell_icon():
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    cx, cy = 64, 78
    col = (255, 190, 120); dark = (180, 110, 60)
    poly(d, [(28, 88), (64, 34), (100, 88)], col, dark, 3)
    for k in range(-3, 4):
        ang = math.radians(90 + k * 16)
        x1 = cx + math.cos(ang) * 44
        y1 = 88 - math.sin(ang) * 44 + (88 - cy) - 10
        line(d, [(cx, 84), (x1, y1)], dark, 3)
    # дуги веера
    for r in (20, 32, 44):
        d.arc([(cx - r) * S, (88 - r) * S, (cx + r) * S, (88 + r) * S], start=180, end=360, fill=dark + (255,), width=3 * S)
    circ(d, cx, 86, 9, (255, 225, 180), dark, 3)
    return img


def star_icon(col=(95, 215, 255)):
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    cx, cy = 64, 64
    pts = []
    for k in range(10):
        r = 42 if k % 2 == 0 else 19
        a = math.radians(-90 + k * 36)
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    poly(d, pts, col, darken(col, 0.65), 3)
    circ(d, cx, cy, 8, lighten(col, 1.3))
    for sx, sy in [(24, 28), (106, 34), (98, 100)]:
        line(d, [(sx - 6, sy), (sx + 6, sy)], (255, 255, 255), 3)
        line(d, [(sx, sy - 6), (sx, sy + 6)], (255, 255, 255), 3)
    return img


def both_icon():
    img = shell_icon()
    st = star_icon()
    img.alpha_composite(st.crop((52, 0, 128, 76)), (52, 0))
    return img


def main():
    make_tools()
    make_backpacks()
    make_fins()
    save(fish((110, 220, 250)), "helper.png")
    save(fish((255, 196, 60), crown=True), "golden.png")
    save(shell_icon(), "boost_shells.png")
    save(star_icon(), "boost_xp.png")
    save(both_icon(), "boost_both.png")
    print("done:", len(os.listdir(OUT)), "icons")


if __name__ == "__main__":
    main()
