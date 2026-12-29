#!/usr/bin/env python3
"""Generate poth0le app icons (normal/dark), preview sheet, home-screen mockups."""
import math, random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

S = 1024
OUT_ICON = "/home/hatch/workspace/poth0le/poth0le/Assets.xcassets/AppIcon.appiconset"
OUT = "/home/hatch/workspace/your_files"
JP = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
JP_B = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
EN = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
EN_R = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"

def font(path, size):
    try: return ImageFont.truetype(path, size)
    except Exception: return ImageFont.truetype(EN, size)

def lerp(a, b, t): return tuple(int(a[i] + (b[i]-a[i])*t) for i in range(3))

def vgrad(size, top, bottom):
    img = Image.new("RGB", (size, size))
    d = ImageDraw.Draw(img)
    for y in range(size):
        d.line([(0, y), (size, y)], fill=lerp(top, bottom, y/size))
    return img

def rounded_mask(size, radius):
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size-1, size-1], radius, fill=255)
    return m

def make_icon(variant):
    if variant == "normal":
        top, bot = (38, 44, 78), (10, 12, 30)
        rim, rim2, glow = (255, 159, 10), (255, 210, 90), (0, 210, 255)
        hole_top, hole_bot = (5, 6, 14), (0, 0, 4)
        crack = (180, 200, 235)
    elif variant == "dark":
        top, bot = (26, 28, 38), (4, 4, 8)
        rim, rim2, glow = (255, 159, 10), (255, 196, 64), (0, 190, 255)
        hole_top, hole_bot = (2, 2, 5), (0, 0, 0)
        crack = (150, 165, 195)

    img = vgrad(S, top, bot).convert("RGBA")
    # asphalt speckle
    rnd = random.Random(42)
    sp = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sp)
    for _ in range(2600):
        x, y = rnd.randrange(S), rnd.randrange(S)
        v = rnd.randrange(90, 200)
        sd.ellipse([x, y, x+rnd.randrange(2, 6), y+rnd.randrange(2, 5)],
                   fill=(v, v, v+10, rnd.randrange(14, 46)))
    img.alpha_composite(sp)

    cx, cy = S//2, int(S*0.54)
    rx, ry = int(S*0.335), int(S*0.235)

    # cyan glow under hole
    glow_img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow_img)
    gd.ellipse([cx-rx-70, cy-ry-50, cx+rx+70, cy+ry+70], fill=glow+(120,))
    img.alpha_composite(glow_img.filter(ImageFilter.GaussianBlur(70)))

    d = ImageDraw.Draw(img)
    # cracks radiating (under rim)
    rnd = random.Random(7)
    for ang_deg in [195, 225, 258, 292, 325, 350, 20, 160]:
        ang = math.radians(ang_deg)
        x, y = cx + math.cos(ang)*rx*0.98, cy + math.sin(ang)*ry*0.98
        pts = [(x, y)]
        a = ang
        for step in range(5):
            a += rnd.uniform(-0.28, 0.28)
            ln = rnd.uniform(38, 78)
            x += math.cos(a)*ln; y += math.sin(a)*ln*0.72
            pts.append((x, y))
        d.line(pts, fill=crack+(150,), width=7, joint="curve")
        d.line(pts, fill=(0, 0, 0, 90), width=2, joint="curve")

    # hole body with vertical gradient via mask
    hole = vgrad(S, hole_top, hole_bot).convert("RGBA")
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).ellipse([cx-rx, cy-ry, cx+rx, cy+ry], fill=255)
    img.paste(hole, (0, 0), mask)
    d = ImageDraw.Draw(img)

    # inner depth rings (glass layers descending)
    for i, (scale, alpha) in enumerate([(0.82, 70), (0.62, 55), (0.42, 45)]):
        d.ellipse([cx-rx*scale, cy-ry*scale+10*i, cx+rx*scale, cy+ry*scale+10*i],
                  outline=glow+(alpha,), width=5)
    # light leaking from bottom of hole
    leak = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(leak).ellipse([cx-rx*0.55, cy+ry*0.05, cx+rx*0.55, cy+ry*0.95],
                                 fill=glow+(95,))
    leak.putalpha(Image.composite(leak.split()[3], Image.new("L", (S, S), 0), mask))
    img.alpha_composite(leak.filter(ImageFilter.GaussianBlur(46)))
    d = ImageDraw.Draw(img)

    # broken rim: thick arc segments, orange (road-work) with gaps
    bbox = [cx-rx, cy-ry, cx+rx, cy+ry]
    for start, end, col, w in [(168, 318, rim, 30), (330, 428, rim2, 26),
                               (20, 92, rim, 22), (104, 152, rim2, 18)]:
        d.arc(bbox, start, end, fill=col+(255,), width=w)
    # rim top highlight (glass specular)
    d.arc([cx-rx+16, cy-ry+12, cx+rx-16, cy+ry-12], 185, 300,
          fill=(255, 255, 255, 190), width=7)

    # small debris stones
    rnd = random.Random(11)
    for _ in range(14):
        ang = rnd.uniform(0, math.tau)
        rr = rnd.uniform(1.08, 1.32)
        x, y = cx + math.cos(ang)*rx*rr, cy + math.sin(ang)*ry*rr
        r = rnd.uniform(7, 17)
        d.ellipse([x-r, y-r*0.7, x+r, y+r*0.7], fill=(200, 208, 228, 200))

    # top glass sheen
    sheen = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(sheen).ellipse([-S*0.35, -S*0.62, S*1.05, S*0.34],
                                  fill=(255, 255, 255, 46))
    img.alpha_composite(sheen.filter(ImageFilter.GaussianBlur(60)))

    # inner border highlight
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([3, 3, S-4, S-4], int(S*0.225), outline=(255, 255, 255, 70), width=3)
    return img.convert("RGB")

icons = {v: make_icon(v) for v in ("normal", "dark")}
icons["normal"].save(f"{OUT_ICON}/icon-1024.png")
icons["dark"].save(f"{OUT_ICON}/icon-1024-dark.png")

def paste_rounded(base, icon, xy, size):
    ic = icon.resize((size, size), Image.LANCZOS).convert("RGBA")
    ic.putalpha(rounded_mask(size, int(size*0.225)))
    base.alpha_composite(ic, xy)

# ---- preview sheet ----
W, H = 1800, 1080
sheet = vgrad(W, (16, 18, 34), (6, 7, 16)).convert("RGBA") if False else None
sheet = Image.new("RGBA", (W, H), (14, 16, 30, 255))
sd = ImageDraw.Draw(sheet)
for y in range(H):
    sd.line([(0, y), (W, y)], fill=lerp((22, 26, 52), (8, 9, 20), y/H)+(255,))
sd.text((90, 64), "poth0le", font=font(EN, 92), fill=(255, 255, 255, 255))
sd.text((94, 172), "アプリアイコン プレビュー", font=font(JP_B, 44), fill=(170, 200, 235, 255))
labels = [("normal", "通常"), ("dark", "ダーク")]
for i, (v, label) in enumerate(labels):
    x = 110 + i*560
    # shadow
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([x+8, 300, x+448, 740], 100, fill=(0, 0, 0, 160))
    sheet.alpha_composite(sh.filter(ImageFilter.GaussianBlur(24)))
    paste_rounded(sheet, icons[v], (x, 292), 440)
    tw = sd.textlength(label, font=font(JP_B, 46))
    sd.text((x + (440-tw)/2, 762), label, font=font(JP_B, 46), fill=(255, 255, 255, 255))
    # small size check
    paste_rounded(sheet, icons[v], (x+150, 850), 120)
    sd.text((x+150, 982), "60pt相当", font=font(JP, 30), fill=(150, 165, 195, 255))
sheet.convert("RGB").save(f"{OUT}/poth0le-icon-preview.png")

# ---- home screen mockups ----
APPS = [
    ("天気", (48, 120, 246), "☀"), ("カレンダー", (245, 245, 247), "29"),
    ("写真", (245, 245, 247), "✿"), ("カメラ", (60, 60, 66), "◎"),
    ("マップ", (120, 220, 140), "➤"), ("時計", (20, 20, 24), "◷"),
    ("メモ", (250, 240, 200), "≡"), ("リマインダー", (245, 245, 247), "●"),
    ("ミュージック", (250, 60, 90), "♪"), ("Safari", (245, 245, 247), "◐"),
    ("メール", (50, 120, 250), "✉"), ("設定", (150, 150, 158), "⚙"),
    ("poth0le", None, None), ("ファイル", (245, 245, 247), "▤"),
    ("ヘルスケア", (245, 245, 247), "♥"), ("ウォレット", (20, 20, 24), "▭"),
]
DOCK = [("電話", (60, 200, 90), "☎"), ("Safari", (245, 245, 247), "◐"),
        ("メッセージ", (60, 210, 90), "…"), ("ミュージック", (250, 60, 90), "♪")]

def generic_icon(size, color, glyph):
    ic = Image.new("RGBA", (size, size), color+(255,))
    d = ImageDraw.Draw(ic)
    for y in range(size):
        t = y/size
        d.line([(0, y), (size, y)], fill=lerp(
            tuple(min(255, int(c*1.12)) for c in color),
            tuple(int(c*0.82) for c in color), t)+(255,))
    dark_text = sum(color) > 560
    f = font(JP_B if glyph.isdigit() else EN, int(size*0.46))
    tw = d.textlength(glyph, font=f)
    d.text(((size-tw)/2, size*0.24), glyph, font=f,
           fill=(30, 30, 36, 255) if dark_text else (255, 255, 255, 255))
    ic.putalpha(rounded_mask(size, int(size*0.225)))
    return ic

def home_screen(dark):
    W, H = 1170, 2532
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    top, bot = ((24, 20, 54), (6, 10, 28)) if dark else ((120, 180, 250), (250, 205, 190))
    for y in range(H):
        d.line([(0, y), (W, y)], fill=lerp(top, bot, y/H)+(255,))
    # wallpaper blobs
    blob = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bd = ImageDraw.Draw(blob)
    bd.ellipse([-300, 200, 700, 1200], fill=(255, 120, 180, 90 if not dark else 60))
    bd.ellipse([500, 1300, 1500, 2300], fill=(60, 200, 255, 90 if not dark else 70))
    img.alpha_composite(blob.filter(ImageFilter.GaussianBlur(140)))
    d = ImageDraw.Draw(img)
    # status bar
    d.text((84, 54), "9:41", font=font(EN, 52), fill=(255, 255, 255, 255))
    d.rounded_rectangle([W-190, 62, W-84, 102], 12, outline=(255, 255, 255, 220), width=4)
    d.rounded_rectangle([W-182, 70, W-112, 94], 7, fill=(255, 255, 255, 255))
    # date + clock widget-ish
    d.text((84, 210), "12月29日 火曜日", font=font(JP_B, 54), fill=(255, 255, 255, 235))
    d.text((80, 270), "9:41", font=font(EN, 190), fill=(255, 255, 255, 255))
    # grid
    icon = 168; gap_x = (W - 4*icon) // 5; start_y = 620; row_h = 292
    for i, (name, color, glyph) in enumerate(APPS):
        col, row = i % 4, i // 4
        x = gap_x + col*(icon+gap_x); y = start_y + row*row_h
        if name == "poth0le":
            paste_rounded(img, icons["dark" if dark else "normal"], (x, y), icon)
            # highlight ring
            ImageDraw.Draw(img).rounded_rectangle(
                [x-10, y-10, x+icon+10, y+icon+10], int(icon*0.27),
                outline=(255, 210, 60, 255), width=7)
        else:
            img.alpha_composite(generic_icon(icon, color, glyph), (x, y))
        d = ImageDraw.Draw(img)
        f = font(JP, 38)
        tw = d.textlength(name, font=f)
        d.text((x+(icon-tw)/2+2, y+icon+14+2), name, font=f, fill=(0, 0, 0, 110))
        d.text((x+(icon-tw)/2, y+icon+14), name, font=f, fill=(255, 255, 255, 255))
    # page dots
    for i in range(3):
        cx = W//2 + (i-1)*44
        d.ellipse([cx-9, H-420, cx+9, H-402],
                  fill=(255, 255, 255, 255 if i == 1 else 120))
    # dock (Liquid Glass)
    dock = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(dock).rounded_rectangle([36, H-360, W-36, H-84], 84,
                                           fill=(255, 255, 255, 52 if not dark else 34))
    img.alpha_composite(dock)
    for i, (name, color, glyph) in enumerate(DOCK):
        x = gap_x + i*(icon+gap_x); y = H-330
        img.alpha_composite(generic_icon(icon, color, glyph), (x, y))
    # home indicator
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([W//2-170, H-46, W//2+170, H-30], 8, fill=(255, 255, 255, 230))
    return img

light = home_screen(False); dark_img = home_screen(True)
light.convert("RGB").save(f"{OUT}/poth0le-homescreen-light.png")
dark_img.convert("RGB").save(f"{OUT}/poth0le-homescreen-dark.png")

# combined side-by-side
combo = Image.new("RGB", (1170*2+60, 2532), (18, 18, 24))
combo.paste(light.convert("RGB"), (0, 0)); combo.paste(dark_img.convert("RGB"), (1230, 0))
combo.save(f"{OUT}/poth0le-homescreen-preview.png")
print("done")
