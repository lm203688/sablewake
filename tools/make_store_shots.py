#!/usr/bin/env python3
"""Compose App Store frames for Sablewake: Ember Horde.

Usage: make_store_shots.py <raw-shots-dir> <out-dir>
Raw shots are 720x1280 captures. Outputs 8 iPhone 6.9" (1320x2868) and
8 iPad 13" (2064x2752) frames in gothic midnight + ember gold.
"""
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "Lato-Bold.ttf")
FONT_SEMI = os.path.join(ROOT, "assets", "fonts", "Lato-Semibold.ttf")
FONT_REG = os.path.join(ROOT, "assets", "fonts", "Lato-Regular.ttf")

INK = (245, 238, 222)
MUTED = (176, 164, 142)
GOLD = (255, 200, 87)
ORANGE = (255, 138, 61)
VIOLET = (167, 139, 250)
TEAL = (88, 214, 194)
BG0 = (8, 7, 20)
BG1 = (25, 17, 48)
BG2 = (10, 8, 22)

SHOTS = [
    ("01_title.png", "A ONE-THUMB GOTHIC SURVIVOR", "HOLD THE\nNIGHT.", GOLD),
    ("06_combat_boss.png", "THE FINAL BELL", "BREAK THE\nUNLIT KING.", ORANGE),
    ("04_combat_cinder.png", "CINDER CHAINS", "ONE SPARK.\nA DOZEN BLASTS.", ORANGE),
    ("05_levelup.png", "AWAKENINGS", "TURN RELICS\nINTO LEGENDS.", VIOLET),
    ("02_lamplighters.png", "FIVE LAMPLIGHTERS", "CHOOSE YOUR\nCURSE.", TEAL),
    ("07_sanctum.png", "EMBER RITES", "EVERY FALL\nFUELS THE NEXT.", GOLD),
    ("09_bestiary.png", "COMPENDIUM", "KNOW EVERY\nSHADE BY NAME.", VIOLET),
    ("13_victory.png", "DAWN WATCH", "THE VIGIL\nIS KEPT.", GOLD),
]
FOOTER = "PREMIUM  ·  OFFLINE  ·  NO ADS  ·  NO IAP"


def font(path, size):
    return ImageFont.truetype(path, size)


def rounded_mask(size, radius):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=radius, fill=255)
    return m


def vertical_gradient(w, h, top, mid, bottom):
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        if t < 0.5:
            k = t / 0.5
            c = tuple(int(top[i] + (mid[i] - top[i]) * k) for i in range(3))
        else:
            k = (t - 0.5) / 0.5
            c = tuple(int(mid[i] + (bottom[i] - mid[i]) * k) for i in range(3))
        for x in range(w):
            px[x, y] = c
    return img


def add_glow(img, cx, cy, rx, ry, color, strength):
    w, h = img.size
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=color + (int(255 * strength),))
    ov = ov.filter(ImageFilter.GaussianBlur(max(rx, ry) * 0.45))
    return Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")


def rose_window(draw, cx, cy, r, color, alpha):
    c = color + (alpha,)
    for k, rr in ((1.0, 1), (0.86, 2), (0.56, 2), (0.24, 2)):
        draw.ellipse([cx - r * rr, cy - r * rr, cx + r * rr, cy + r * rr], outline=c, width=max(1, int(r * 0.008) + 1))
    n = 12
    for i in range(n):
        a = i * math.tau / n
        draw.line([cx + math.cos(a) * r * 0.24, cy + math.sin(a) * r * 0.24,
                   cx + math.cos(a) * r, cy + math.sin(a) * r], fill=(color + (max(0, alpha - 28),)), width=1)
        a2 = a + math.tau / n / 2
        ex, ey = cx + math.cos(a2) * r * 0.70, cy + math.sin(a2) * r * 0.70
        er = r * 0.075
        draw.ellipse([ex - er, ey - er, ex + er, ey + er], outline=(color + (max(0, alpha - 12),)), width=2)


def embers(draw, w, h, color, count=70, seed=7):
    for i in range(count):
        a = (i * 2.399963 + seed) % math.tau
        rad = (i * 97 % 1000) / 1000.0
        x = (0.5 + math.cos(a) * rad * 0.52) * w
        y = ((i * 53 % 1000) / 1000.0) * h
        s = 2 + (i % 4)
        al = 35 + (i * 17 % 80)
        draw.ellipse([x - s, y - s, x + s, y + s], fill=color + (al,))


def wrap(draw, text, fnt, max_w):
    out = []
    for line in text.split("\n"):
        if not line:
            out.append("")
            continue
        words = line.split(" ")
        cur = ""
        for wd in words:
            test = (cur + " " + wd).strip()
            if draw.textlength(test, font=fnt) <= max_w or not cur:
                cur = test
            else:
                out.append(cur)
                cur = wd
        if cur:
            out.append(cur)
    return out


def compose(shot_path, caption, accent, w, h, layout):
    img = vertical_gradient(w, h, BG0, BG1, BG2)
    cx = w // 2
    # Rose window & ember atmosphere behind everything.
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    rose_window(od, cx, layout["rose_y"], layout["rose_r"], (224, 184, 120), 38)
    embers(od, w, h, (255, 200, 120), count=56, seed=11)
    img = Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")
    img = add_glow(img, cx, layout["head_y"] + layout["glow_dy"], layout["glow_rx"], layout["glow_ry"], accent, 0.20)
    draw = ImageDraw.Draw(img, "RGBA")

    f_kick = font(FONT_SEMI, layout["kicker"])
    f_head = font(FONT_BOLD, layout["head"])
    f_foot = font(FONT_SEMI, layout["foot"])

    # Kicker with side rules.
    kw = draw.textlength(caption, font=f_kick)
    ky = layout["kicker_y"]
    draw.text(((w - kw) / 2, ky), caption, font=f_kick, fill=accent + (255,))
    gap = layout["kicker"] * 1.4
    for side in (-1, 1):
        x0 = cx + side * (kw / 2 + gap)
        x1 = cx + side * (kw / 2 + gap + layout["rule_len"])
        draw.line([x0, ky + layout["kicker"] * 0.62, x1, ky + layout["kicker"] * 0.62], fill=accent + (190,), width=max(2, layout["kicker"] // 8))

    # Headline.
    lines = wrap(draw, layout["headline_text"], f_head, w - layout["margin"] * 2)
    y = layout["head_y"]
    for i, line in enumerate(lines):
        lw = draw.textlength(line, font=f_head)
        col = (255, 246, 228) if i == 0 else accent
        draw.text(((w - lw) / 2, y), line, font=f_head, fill=col + (255,), stroke_width=2, stroke_fill=(10, 8, 20, 240))
        y += int(layout["head"] * 0.98)

    # Divider under headline.
    dy = y + layout["rule_gap"]
    draw.line([cx - layout["rule_half"], dy, cx + layout["rule_half"], dy], fill=GOLD + (120,), width=2)
    for side in (-1, 1):
        px = cx + side * (layout["rule_half"] + layout["rule_half"] * 0.16)
        draw.polygon([(px, dy - 7), (px + 7, dy), (px, dy + 7), (px - 7, dy)], fill=GOLD + (220,))

    # Screenshot with bezel.
    shot = Image.open(shot_path).convert("RGB")
    sw, sh = layout["shot_w"], layout["shot_h"]
    shot = shot.resize((sw, sh), Image.LANCZOS)
    x = (w - sw) // 2
    sy = layout["shot_y"]
    # Warm glow behind.
    g2 = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(g2).rounded_rectangle([x - layout["halo"], sy - layout["halo"] // 2, x + sw + layout["halo"], sy + sh + layout["halo"]],
                                         radius=layout["radius"] + 30, fill=accent + (76,))
    g2 = g2.filter(ImageFilter.GaussianBlur(layout["halo"] * 0.8))
    img = Image.alpha_composite(img.convert("RGBA"), g2).convert("RGB")
    # Shadow.
    shd = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(shd).rounded_rectangle([x - 16, sy + 30, x + sw + 16, sy + sh + 48], radius=layout["radius"] + 16, fill=(0, 0, 0, 190))
    shd = shd.filter(ImageFilter.GaussianBlur(30))
    img = Image.alpha_composite(img.convert("RGBA"), shd).convert("RGB")
    # Bezel outlines then screenshot.
    draw = ImageDraw.Draw(img, "RGBA")
    b = layout["border"]
    draw.rounded_rectangle([x - b * 2, sy - b * 2, x + sw + b * 2 - 1, sy + sh + b * 2 - 1], radius=layout["radius"] + b * 2,
                           fill=(14, 11, 26, 255), outline=GOLD + (230,), width=b)
    draw.rounded_rectangle([x - b, sy - b, x + sw + b - 1, sy + sh + b - 1], radius=layout["radius"] + b,
                           outline=(10, 8, 20, 255), width=b)
    img.paste(shot, (x, sy), rounded_mask((sw, sh), layout["radius"]))
    # Corner studs.
    for cxx, cyy, colr in ((x, sy, GOLD), (x + sw, sy, TEAL), (x, sy + sh, ORANGE), (x + sw, sy + sh, VIOLET)):
        rr = b * 2.3
        draw.ellipse([cxx - rr - 5, cyy - rr - 5, cxx + rr + 5, cyy + rr + 5], fill=(12, 10, 24, 255), outline=colr + (245,), width=max(2, b // 2))
        draw.ellipse([cxx - rr * 0.55, cyy - rr * 0.55, cxx + rr * 0.55, cyy + rr * 0.55], fill=colr + (255,))

    # Extra side ornaments on iPad canvas.
    if layout.get("side_art"):
        for side in (-1, 1):
            ox = cx + side * layout["side_x"]
            oy = sy + sh // 2
            draw.arc([ox - layout["side_r"], oy - layout["side_r"] * 1.6, ox + layout["side_r"], oy + layout["side_r"] * 1.6],
                     -90 if side > 0 else 90, 90 if side > 0 else 270, fill=GOLD + (60,), width=3)
            draw.arc([ox - layout["side_r"] * 0.62, oy - layout["side_r"] * 1.25, ox + layout["side_r"] * 0.62, oy + layout["side_r"] * 1.25],
                     0, 360, fill=(143, 139, 216, 60), width=2)
            for k in range(5):
                py = oy - layout["side_r"] * 0.9 + k * layout["side_r"] * 0.45
                px = ox + side * (k % 2) * 26
                draw.ellipse([px - 5, py - 5, px + 5, py + 5], fill=(255, 200, 120, 110))

    # Footer.
    fw = draw.textlength(FOOTER, font=f_foot)
    fy = layout["foot_y"]
    draw.text(((w - fw) / 2, fy), FOOTER, font=f_foot, fill=MUTED + (255,))
    for side in (-1, 1):
        px = cx + side * (fw / 2 + layout["foot"] * 1.6)
        draw.polygon([(px, fy + layout["foot"] * 0.25), (px + 7, fy + layout["foot"] * 0.62), (px, fy + layout["foot"] * 1.0), (px - 7, fy + layout["foot"] * 0.62)],
                     fill=(GOLD if side < 0 else ORANGE) + (220,))
    return img


def main():
    if len(sys.argv) < 3:
        print("usage: make_store_shots.py <raw-shots-dir> <out-dir>")
        sys.exit(2)
    src, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    iphone = dict(kicker=21, kicker_y=58, rule_len=84, head=96, head_y=104, margin=70,
                  rule_gap=26, rule_half=210, shot_y=470, shot_w=1188, shot_h=2112, radius=50,
                  border=7, halo=30, foot=21, foot_y=2792, rose_y=1280, rose_r=760,
                  glow_ry=210, glow_rx=520, glow_dy=150)
    ipad = dict(kicker=30, kicker_y=66, rule_len=130, head=112, head_y=128, margin=110,
                rule_gap=30, rule_half=320, shot_y=540, shot_w=1008, shot_h=1792, radius=48,
                border=9, halo=44, foot=27, foot_y=2652, rose_y=1460, rose_r=1050,
                glow_ry=260, glow_rx=760, glow_dy=190, side_art=True, side_x=790, side_r=230)
    for i, (name, kicker, headline, accent) in enumerate(SHOTS, 1):
        path = os.path.join(src, name)
        if not os.path.isfile(path):
            print("missing screenshot:", path)
            sys.exit(1)
        for tag, size, layout in (("iphone", (1320, 2868), iphone), ("ipad", (2064, 2752), ipad)):
            l = dict(layout)
            l["headline_text"] = headline
            img = compose(path, kicker, accent, size[0], size[1], l)
            dst = os.path.join(out, "%s-%02d.png" % (tag, i))
            img.save(dst, optimize=True)
        print("wrote %02d %s" % (i, name))


if __name__ == "__main__":
    main()