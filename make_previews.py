#!/usr/bin/env python3
"""poth0le previews from the shipped icon assets (user-supplied artwork).
Does NOT regenerate the app icon; only renders preview sheets."""
from PIL import Image, ImageDraw, ImageFilter, ImageFont

JP = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
JP_B = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
EN = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
OUT = "/home/hatch/workspace/your_files"
ICONSET = "/home/hatch/workspace/poth0le/poth0le/Assets.xcassets/AppIcon.appiconset"

def font(path, size):
    try: return ImageFont.truetype(path, size)
    except Exception: return ImageFont.truetype(EN, size)

def lerp(a, b, t): return tuple(int(a[i] + (b[i]-a[i])*t) for i in range(3))

def rounded_mask(size, radius):
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size-1, size-1], radius, fill=255)
    return m

icons = {
    "normal": Image.open(f"{ICONSET}/icon-1024.png").convert("RGB"),
    "dark": Image.open(f"{ICONSET}/icon-1024-dark.png").convert("RGB"),
}

def paste_rounded(base, icon, xy, size):
    ic = icon.resize((size, size), Image.LANCZOS).convert("RGBA")
    ic.putalpha(rounded_mask(size, int(size*0.225)))
    base.alpha_composite(ic, xy)

# ---- icon preview sheet ----
W, H = 1800, 1080
sheet = Image.new("RGBA", (W, H), (14, 16, 30, 255))
sd = ImageDraw.Draw(sheet)
for y in range(H):
    sd.line([(0, y), (W, y)], fill=lerp((22, 26, 52), (8, 9, 20), y/H)+(255,))
sd.text((90, 64), "poth0le", font=font(EN, 92), fill=(255, 255, 255, 255))
sd.text((94, 172), "アプリアイコン プレビュー", font=font(JP_B, 44), fill=(170, 200, 235, 255))
labels = [("normal", "通常（ライト）"), ("dark", "ダーク")]
for i, (v, label) in enumerate(labels):
    x = (W - (440*2 + 120))//2 + i*560
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([x+8, 300, x+448, 740], 100, fill=(0, 0, 0, 160))
    sheet.alpha_composite(sh.filter(ImageFilter.GaussianBlur(24)))
    paste_rounded(sheet, icons[v], (x, 292), 440)
    tw = sd.textlength(label, font=font(JP_B, 46))
    sd.text((x + (440-tw)/2, 762), label, font=font(JP_B, 46), fill=(255, 255, 255, 255))
    paste_rounded(sheet, icons[v], (x+150, 850), 120)
    sd.text((x+150, 982), "60pt相当", font=font(JP, 30), fill=(150, 165, 195, 255))
sheet.convert("RGB").save(f"{OUT}/poth0le-icon-preview.png")

# ---- home screen mockups ----
# Surrounding apps are mock Liquid Glass tiles with a white
# SF-Symbol-like glyph (preview only; no icon-pack assets).
APPS = [
    ("天気", "☀", (0, 122, 255)), ("カレンダー", "29", (255, 59, 48)),
    ("写真", "✿", (255, 204, 0)), ("カメラ", "◉", (142, 142, 147)),
    ("マップ", "➤", (52, 199, 89)), ("時計", "◷", (0, 0, 0)),
    ("メモ", "✎", (255, 204, 0)), ("リマインダー", "☰", (255, 149, 0)),
    ("ミュージック", "♪", (255, 45, 85)), ("Safari", "◎", (0, 122, 255)),
    ("メール", "✉", (0, 122, 255)), ("設定", "⚙", (142, 142, 147)),
    ("poth0le", None, None), ("ファイル", "▤", (0, 122, 255)),
    ("ヘルスケア", "♥", (255, 45, 85)), ("ウォレット", "▦", (0, 0, 0)),
]
DOCK = [("電話", "☎", (52, 199, 89)), ("Safari", "◎", (0, 122, 255)),
        ("メッセージ", "✦", (52, 199, 89)), ("ミュージック", "♪", (255, 45, 85))]

def glass_tile(size, color, glyph):
    ic = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(ic)
    d.rounded_rectangle([0, 0, size-1, size-1], int(size*0.225),
                        fill=color+(225,), outline=(255, 255, 255, 110), width=3)
    d.rounded_rectangle([6, 4, size-6, int(size*0.36)], int(size*0.18),
                        fill=(255, 255, 255, 38))
    fnt = font(JP_B if glyph.isdigit() else EN, int(size*0.5))
    if glyph in "♪⚙":
        fnt = font("/usr/share/fonts/truetype/noto/NotoSansSymbols-Bold.ttf", int(size*0.5))
    box = d.textbbox((0, 0), glyph, font=fnt)
    d.text(((size-(box[0]+box[2]))/2, (size-(box[1]+box[3]))/2),
           glyph, font=fnt, fill=(255, 255, 255, 255))
    return ic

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
    blob = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bd = ImageDraw.Draw(blob)
    bd.ellipse([-300, 200, 700, 1200], fill=(255, 120, 180, 90 if not dark else 60))
    bd.ellipse([500, 1300, 1500, 2300], fill=(60, 200, 255, 90 if not dark else 70))
    img.alpha_composite(blob.filter(ImageFilter.GaussianBlur(140)))
    d = ImageDraw.Draw(img)
    d.text((84, 54), "9:41", font=font(EN, 52), fill=(255, 255, 255, 255))
    d.rounded_rectangle([W-190, 62, W-84, 102], 12, outline=(255, 255, 255, 220), width=4)
    d.rounded_rectangle([W-182, 70, W-112, 94], 7, fill=(255, 255, 255, 255))
    d.text((84, 210), "12月29日 火曜日", font=font(JP_B, 54), fill=(255, 255, 255, 235))
    d.text((80, 270), "9:41", font=font(EN, 190), fill=(255, 255, 255, 255))
    icon = 168; gap_x = (W - 4*icon) // 5; start_y = 620; row_h = 292
    for i, (name, glyph, color) in enumerate(APPS):
        col, row = i % 4, i // 4
        x = gap_x + col*(icon+gap_x); y = start_y + row*row_h
        if name == "poth0le":
            paste_rounded(img, icons["dark" if dark else "normal"], (x, y), icon)
            ImageDraw.Draw(img).rounded_rectangle(
                [x-10, y-10, x+icon+10, y+icon+10], int(icon*0.27),
                outline=(255, 210, 60, 255), width=7)
        else:
            img.alpha_composite(glass_tile(icon, color, glyph), (x, y))
        d = ImageDraw.Draw(img)
        f = font(JP, 38)
        tw = d.textlength(name, font=f)
        d.text((x+(icon-tw)/2+2, y+icon+14+2), name, font=f, fill=(0, 0, 0, 110))
        d.text((x+(icon-tw)/2, y+icon+14), name, font=f, fill=(255, 255, 255, 255))
    for i in range(3):
        cx = W//2 + (i-1)*44
        d.ellipse([cx-9, H-420, cx+9, H-402],
                  fill=(255, 255, 255, 255 if i == 1 else 120))
    dock = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(dock).rounded_rectangle([36, H-360, W-36, H-84], 84,
                                           fill=(255, 255, 255, 52 if not dark else 34))
    img.alpha_composite(dock)
    for i, (name, glyph, color) in enumerate(DOCK):
        x = gap_x + i*(icon+gap_x); y = H-330
        img.alpha_composite(glass_tile(icon, color, glyph), (x, y))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([W//2-170, H-46, W//2+170, H-30], 8, fill=(255, 255, 255, 230))
    return img

light = home_screen(False); dark_img = home_screen(True)
light.convert("RGB").save(f"{OUT}/poth0le-homescreen-light.png")
dark_img.convert("RGB").save(f"{OUT}/poth0le-homescreen-dark.png")
combo = Image.new("RGB", (1170*2+60, 2532), (18, 18, 24))
combo.paste(light.convert("RGB"), (0, 0)); combo.paste(dark_img.convert("RGB"), (1230, 0))
combo.save(f"{OUT}/poth0le-homescreen-preview.png")
print("previews done")
