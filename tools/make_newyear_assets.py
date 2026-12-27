#!/usr/bin/env python3
"""Новогодние ассеты Coral Swarm Simulator из сгенерированного арта.

Вход: icons/icon_newyear_raw.png (новогодняя редактура логотипа).
Выход:
  - icon.png и icons/icon_{192,144,96,72,48}.png — полноразмерные иконки;
  - icons/logo_newyear.png — логотип с прозрачными углами (круг без фона);
  - icons/boot_splash_newyear.png — экран загрузки 1280x720 с надписью.
Запуск: python3 tools/make_newyear_assets.py
"""
import os

from PIL import Image, ImageDraw, ImageEnhance, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
RAW = os.path.join(ROOT, "icons", "icon_newyear_raw.png")
FONT_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FONT_REG = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
SPLASH_BG = (4, 26, 41)


def circle_logo(img, size):
    """Квадрат -> круг с прозрачными углами (антиалиас через суперсемплинг)."""
    base = img.convert("RGBA").resize((size, size), Image.LANCZOS)
    ss = 4
    mask_big = Image.new("L", (size * ss, size * ss), 0)
    md = ImageDraw.Draw(mask_big)
    md.ellipse([0, 0, size * ss - 1, size * ss - 1], fill=255)
    mask = mask_big.resize((size, size), Image.LANCZOS)
    base.putalpha(mask)
    return base


def cover_crop(img, tw, th):
    """Обрезка под целевой размер с сохранением пропорций (cover)."""
    w, h = img.size
    scale = max(tw / w, th / h)
    nw, nh = int(w * scale + 0.5), int(h * scale + 0.5)
    resized = img.resize((nw, nh), Image.LANCZOS)
    x0 = (nw - tw) // 2
    y0 = (nh - th) // 2
    return resized.crop((x0, y0, x0 + tw, y0 + th))


def make_splash(raw):
    w, h = 1280, 720
    bg = cover_crop(raw.convert("RGB"), w, h)
    bg = ImageEnhance.Brightness(bg).enhance(0.58)
    # Затемнение книзу под текст.
    grad = Image.linear_gradient("L").resize((1, h)).convert("L")
    dark = Image.new("RGB", (w, h), (2, 10, 18))
    strip = Image.new("L", (w, h), 0)
    sp = strip.load()
    gp = grad.load()
    for y in range(h):
        a = int(gp[0, y] / 255 * 150) if y > h * 0.55 else 0
        for x in range(w):
            sp[x, y] = a
    bg = Image.composite(dark, bg, strip)
    splash = bg.convert("RGBA")

    logo = circle_logo(raw, 470)
    splash.alpha_composite(logo, ((w - 470) // 2, 36))

    draw = ImageDraw.Draw(splash)
    title_font = ImageFont.truetype(FONT_BOLD, 64)
    sub_font = ImageFont.truetype(FONT_REG, 30)
    title = "С Новым годом!"
    tw = draw.textlength(title, font=title_font)
    draw.text(((w - tw) / 2, 530), title, font=title_font, fill=(255, 255, 255),
              stroke_width=4, stroke_fill=(4, 30, 48))
    sub = "Coral Swarm Simulator"
    sw = draw.textlength(sub, font=sub_font)
    draw.text(((w - sw) / 2, 620), sub, font=sub_font, fill=(170, 225, 255),
              stroke_width=2, stroke_fill=(4, 30, 48))
    return splash


def main():
    raw = Image.open(RAW)
    # Полноразмерные иконки для лаунчеров (Android маскирует сам).
    raw.convert("RGBA").resize((512, 512), Image.LANCZOS).save(os.path.join(ROOT, "icon.png"))
    for size in (192, 144, 96, 72, 48):
        raw.convert("RGBA").resize((size, size), Image.LANCZOS).save(
            os.path.join(ROOT, "icons", f"icon_{size}.png"))
        print("icon", size)
    # Логотип без фона (прозрачные углы).
    logo = circle_logo(raw, 1024)
    logo.save(os.path.join(ROOT, "icons", "logo_newyear.png"))
    print("logo_newyear.png (transparent corners)")
    # Экран загрузки.
    splash = make_splash(raw)
    splash.save(os.path.join(ROOT, "icons", "boot_splash_newyear.png"))
    print("boot_splash_newyear.png 1280x720")
    # Проверка прозрачности углов логотипа.
    corner = logo.getpixel((4, 4))
    center = logo.getpixel((512, 512))
    print("logo corner alpha:", corner[3], "| center alpha:", center[3])


if __name__ == "__main__":
    main()
