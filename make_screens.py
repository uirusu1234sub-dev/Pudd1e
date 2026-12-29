#!/usr/bin/env python3
"""poth0le 2.2 screen previews: plain system grouped background,
Settings-style rows, floating Liquid Glass tab bar (mockup image only —
the app itself uses the real system material)."""
from PIL import Image, ImageDraw, ImageFilter, ImageFont

JP = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
JP_B = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
EN = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
OUT = "/home/hatch/workspace/your_files"
ICON = "/home/hatch/workspace/poth0le/poth0le/Assets.xcassets/AppIcon.appiconset/icon-1024.png"

import os
DARK = os.environ.get("POTH0LE_DARK") == "1"
W, H = 750, 1624
BG = (0, 0, 0, 255) if DARK else (242, 242, 247, 255)
CARD = (28, 28, 30, 255) if DARK else (255, 255, 255, 255)
INK = (255, 255, 255, 255) if DARK else (0, 0, 0, 255)
SUB = (152, 152, 160, 255) if DARK else (120, 120, 128, 255)
SEP = (56, 56, 60, 255) if DARK else (220, 220, 225, 255)
ACCENT = (0, 160, 200, 255)

def F(p, s):
    try: return ImageFont.truetype(p, s)
    except Exception: return ImageFont.truetype(EN, s)

CURRENT = [None]
# Preview mock only: the app itself renders real SF Symbols via
# Image(systemName:). Here each SF Symbol is approximated by a
# white unicode glyph centered in a Liquid Glass squircle, same
# 58px size and center for every row.
GLYPHS = {
    "sparkles": "✦", "moon.zzz.fill": "☾", "leaf.fill": "☘",
    "wand.and.stars": "✧", "heart.fill": "♥", "capsule.fill": "▬",
    "camera.aperture": "◉", "flask.fill": "⚗", "sun.max.fill": "☀",
    "clock.fill": "◷", "1.circle.fill": "❶",
    "checkmark.seal.fill": "✔", "folder.fill": "▤",
    "app.badge.fill": "▦", "person.crop.rectangle.stack.fill": "♟",
    "clock.arrow.circlepath": "↻", "arrow.left.arrow.right": "⇄",
    "iphone": "▯", "gauge.with.dots.needle.67percent": "◐",
    "info.circle.fill": "ⓘ", "star.fill": "★",
    "gearshape.fill": "⚙", "wrench.and.screwdriver.fill": "⚒",
    "key.fill": "⚿", "slider.horizontal.3": "☰", "house.fill": "⌂",
}
SYM_FONT = "/usr/share/fonts/truetype/noto/NotoSansSymbols-Bold.ttf"
def glyph_font(ch, size):
    if ch in "⚗⚙♪⌂⚑ⓘ":
        return F(SYM_FONT, size)
    if ch in "⚿":
        return F("/usr/share/fonts/truetype/noto/NotoSansSymbols2-Regular.ttf", size)
    return F(EN, size)
def draw_glyph(img, cx, cy, symbol, size, fill=(255,255,255,255)):
    ch = GLYPHS.get(symbol, "✦")
    d = ImageDraw.Draw(img); fnt = glyph_font(ch, size)
    box = d.textbbox((0, 0), ch, font=fnt)
    d.text((cx-(box[0]+box[2])/2, cy-(box[1]+box[3])/2), ch, font=fnt, fill=fill)

def base():
    img = Image.new("RGBA", (W, H), BG)
    d = ImageDraw.Draw(img)
    d.text((56, 36), "9:41", font=F(EN, 34), fill=INK)
    d.rounded_rectangle([W-128, 42, W-56, 70], 9, outline=(INK[0], INK[1], INK[2], 160), width=3)
    d.rounded_rectangle([W-122, 48, W-76, 64], 5, fill=INK)
    # Dynamic Island
    d.rounded_rectangle([W//2-110, 28, W//2+110, 82], 27, fill=(0, 0, 0, 255))
    return img

def title(img, text, y=118):
    ImageDraw.Draw(img).text((40, y), text, font=F(JP_B, 64), fill=INK)

def section_header(img, text, y):
    ImageDraw.Draw(img).text((64, y), text, font=F(JP, 27), fill=SUB)
    return y + 44

def footer(img, text, y, max_w=W-128):
    d = ImageDraw.Draw(img); fnt = F(JP, 26)
    lines, cur = [], ""
    for ch in text:
        if d.textlength(cur+ch, font=fnt) > max_w and cur:
            lines.append(cur); cur = ch
        else:
            cur += ch
    if cur: lines.append(cur)
    for line in lines:
        d.text((64, y), line, font=fnt, fill=SUB); y += 38
    return y

def group(img, y, rows):
    CURRENT[0] = img
    """rows: list of callables(draw, x, y, w) -> height"""
    heights = [r[0] for r in rows]
    total = sum(heights)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(layer).rounded_rectangle([40, y, W-40, y+total], 26, fill=CARD)
    img.alpha_composite(layer)
    d = ImageDraw.Draw(img)
    cy = y
    for i, (h, fn) in enumerate(rows):
        fn(d, 40, cy, W-80)
        cy += h
        if i < len(rows) - 1:
            d.line([(128, cy), (W-64, cy)], fill=SEP, width=2)
    return y + total

def icon_square(d, x, y, glyph, color):
    # SF Symbol (mock glyph) centered in a Liquid Glass squircle:
    # exactly 58x58, glyph center == plate center, every row.
    img = CURRENT[0]
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.rounded_rectangle([x, y, x+58, y+58], 14,
                         fill=color+(215,),
                         outline=(255, 255, 255, 120), width=2)
    ld.rounded_rectangle([x+4, y+3, x+54, y+22], 10,
                         fill=(255, 255, 255, 42))
    img.alpha_composite(layer)
    draw_glyph(img, x+29, y+29, glyph, 42)

def toggle(d, x, y, on=True):
    d.rounded_rectangle([x, y, x+104, y+62], 31,
                        fill=(52, 199, 89, 255) if on else (220, 220, 225, 255))
    kx = x+72 if on else x+32
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([kx-26, y+7, kx+26, y+59], fill=(0, 0, 0, 60))
    # shadow drawn by caller image; approximate with gray ring
    d.ellipse([kx-26, y+5, kx+26, y+57], fill=(255, 255, 255, 255),
              outline=(0, 0, 0, 30), width=2)

def info_button(d, cx, cy, caution=False):
    col = ACCENT
    d.ellipse([cx-24, cy-24, cx+24, cy+24], outline=col, width=3)
    t = "i"
    fnt = F(EN, 34); tw = d.textlength(t, font=fnt)
    d.text((cx-tw/2, cy-22), t, font=fnt, fill=col)

def row_toggle(glyph, color, name, detail, on, caution=False, info=True):
    def fn(d, x, y, w):
        icon_square(d, x+28, y+30, glyph, color)
        # truncate title so it never runs under the info button / switch
        fnt = F(JP, 34); label = name
        while d.textlength(label, font=fnt) > w-340 and len(label) > 1:
            label = label[:-1]
        d.text((x+108, y+24), label, font=fnt, fill=INK)
        if detail:
            sub = detail; sf = F(JP, 26)
            while d.textlength(sub, font=sf) > w-340 and len(sub) > 1:
                sub = sub[:-1]
            d.text((x+108, y+70), sub, font=sf, fill=SUB)
        if info: info_button(d, x+w-178, y+57, caution)
        toggle(d, x+w-140, y+28, on)
    return (118 if detail else 92, fn)

def row_nav(glyph, color, name, detail=None):
    # Same geometry as row_toggle: 118/92 heights, icon at +28/+30,
    # text at +108, title +24, detail +70 — one grid everywhere.
    def fn(d, x, y, w):
        icon_square(d, x+28, y+30, glyph, color)
        d.text((x+108, y+24), name, font=F(JP, 34), fill=INK)
        if detail:
            d.text((x+108, y+70), detail, font=F(JP, 26), fill=SUB)
        d.text((x+w-52, y+34), "›", font=F(JP, 48), fill=(190, 190, 198, 255))
    return (118 if detail else 92, fn)

def row_value(name, value):
    def fn(d, x, y, w):
        d.text((x+28, y+27), name, font=F(JP, 33), fill=INK)
        fnt = F(JP, 33); tw = d.textlength(value, font=fnt)
        d.text((x+w-28-tw, y+27), value, font=fnt, fill=SUB)
    return (92, fn)

def search_pill(img, y, placeholder):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.rounded_rectangle([40, y, W-40, y+76], 38, fill=(44, 44, 48, 220) if DARK else (255, 255, 255, 210),
                         outline=(255, 255, 255, 28) if DARK else (0, 0, 0, 28), width=2)
    img.alpha_composite(layer)
    d = ImageDraw.Draw(img)
    d.ellipse([72, y+22, 102, y+52], outline=SUB, width=4); d.line([(98, y+48), (112, y+62)], fill=SUB, width=5); d.text((128, y+20), placeholder, font=F(JP, 31), fill=SUB)
    return y + 96

def tabbar(img, active):
    # iOS 26/27 floating Liquid Glass tab bar (mock): translucent
    # capsule, top highlight, rim light, soft shadow, selected
    # tab on its own glass pill, ready-made iOS 27 tab icons all
    # the same 46px size, centered over their labels.
    tabs = [("house.fill", "ホーム"), ("slider.horizontal.3", "プリセット"),
            ("key.fill", "キー編集"), ("wrench.and.screwdriver.fill", "ツール"),
            ("info.circle.fill", "情報")]
    x0, x1, y0, y1 = 30, W-30, H-196, H-72
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([x0, y0+10, x1, y1+10], 62, fill=(0, 0, 0, 70))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(18)))
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.rounded_rectangle([x0, y0, x1, y1], 62,
                         fill=(40, 40, 46, 215) if DARK else (248, 248, 252, 215),
                         outline=(255, 255, 255, 70) if DARK else (255, 255, 255, 200), width=2)
    ld.rounded_rectangle([x0+6, y0+5, x1-6, y0+52], 56,
                         fill=(255, 255, 255, 34) if DARK else (255, 255, 255, 110))
    img.alpha_composite(layer)
    seg = (x1-x0)/5
    # selected glass pill
    pill = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    pd = ImageDraw.Draw(pill)
    px0 = x0 + seg*active + 14; px1 = x0 + seg*(active+1) - 14
    pd.rounded_rectangle([px0, y0+12, px1, y1-12], 44,
                         fill=(255, 255, 255, 46) if DARK else (0, 0, 0, 18),
                         outline=(255, 255, 255, 60) if DARK else (255, 255, 255, 160), width=2)
    pd.rounded_rectangle([px0+5, y0+14, px1-5, y0+48], 46,
                         fill=(255, 255, 255, 30) if DARK else (255, 255, 255, 90))
    img.alpha_composite(pill)
    d = ImageDraw.Draw(img)
    for i, (symbol, label) in enumerate(tabs):
        cx = x0 + seg*(i+0.5)
        draw_glyph(img, cx, y0+40, symbol, 40,
                   fill=ACCENT if i == active else (150, 150, 160, 255))
        d = ImageDraw.Draw(img)
        f2 = F(JP_B if i == active else JP, 23); tw = d.textlength(label, font=f2)
        col = ACCENT if i == active else (150, 150, 160, 255)
        d.text((cx-tw/2, y0+74), label, font=f2, fill=col)
    d.rounded_rectangle([W//2-110, H-38, W//2+110, H-26], 6,
                        fill=(255, 255, 255, 200) if DARK else (0, 0, 0, 200))

def apply_bar(img):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.rounded_rectangle([36, H-330, W-36, H-216], 52,
                         fill=(44, 44, 48, 225) if DARK else (255, 255, 255, 215), outline=(255, 255, 255, 36) if DARK else (0, 0, 0, 36), width=2)
    ld.rounded_rectangle([44, H-326, W-44, H-282], 44,
                         fill=(255, 255, 255, 26) if DARK else (255, 255, 255, 90))
    img.alpha_composite(layer)
    d = ImageDraw.Draw(img)
    d.text((72, H-292), "変更 3 件", font=F(JP_B, 34), fill=INK)
    
    d.rounded_rectangle([W-356, H-308, W-216, H-238], 35,
                        fill=(72, 72, 76, 255) if DARK else (255, 255, 255, 160),
                        outline=(255, 255, 255, 40) if DARK else (0, 0, 0, 40), width=2)
    d.text((W-332, H-290), "取り消す", font=F(JP, 29), fill=INK)
    d.rounded_rectangle([W-200, H-308, W-64, H-238], 35, fill=ACCENT)
    d.text((W-188, H-290), "適用する", font=F(JP_B, 29), fill=(255, 255, 255, 255))

# ---- Home ----
def home():
    img = base(); title(img, "poth0le")
    d = ImageDraw.Draw(img)
    y = 230
    y = group(img, y, [row_nav("sparkles", (175, 82, 222), "AIに相談",
                               "ご希望を入力してください")]) + 36
    y = section_header(img, "おすすめの設定", y)
    y = group(img, y, [row_toggle("moon.zzz.fill", (175, 82, 222), "AOD低更新モード",
                                  "iPhone SE向け・更新を最小限に", True, True)]) + 14
    y = footer(img, "液晶パネルは60Hzに固定されています。低減できるのは、描画の更新のみです。", y) + 30
    y = section_header(img, "状態", y)
    y = group(img, y, [
        row_nav("checkmark.seal.fill", (52, 199, 89), "読み込み済み", "キー 940 件 · 適用後は再起動が必要です"),
        row_value("プリセット", "40件"),
        row_value("バックアップ", "2件"),
    ])
    apply_bar(img)
    tabbar(img, 0)
    return img

# ---- AI ----
def ai():
    img = base(); title(img, "AIに相談")
    y = section_header(img, "ご希望を入力してください", 224)
    def input_row(d, x, yy, w):
        d.text((x+28, yy+30), "バッテリーの持ちを良くしたい", font=F(JP, 34), fill=INK)
    def ask_row(d, x, yy, w):
        d.rounded_rectangle([x+28, yy+18, x+300, yy+92], 37, fill=(175, 82, 222, 255))
        d.text((x+74, yy+36), "AIに相談", font=F(JP_B, 32), fill=(255, 255, 255, 255))
    y = group(img, y, [(104, input_row), (112, ask_row)]) + 14
    y = footer(img, "ご希望を入力してください。", y) + 30
    y = section_header(img, "案内", y)
    def msg_row(d, x, yy, w):
        d.text((x+28, yy+26), "ご希望に合う設定をご案内します。", font=F(JP, 32), fill=INK)
        d.text((x+28, yy+74), "まずはAOD低更新モードをお試しください。", font=F(JP, 32), fill=INK)
    y = group(img, y, [
        (132, msg_row),
        row_toggle("moon.zzz.fill", (175, 82, 222), "AOD低更新モード",
                   "iPhone SE向け・更新を最小限に", True, True),
        row_toggle("leaf.fill", (88, 86, 214), "省電力パック", "AOD低更新＋低電力描画", False, True),
        row_nav("gauge.with.dots.needle.67percent", (52, 199, 89), "バッテリーと温度", "残量と温度"),
    ]) + 14
    y = footer(img, "使用エンジン：Apple Foundation Models", y) + 30
    y = section_header(img, "AIの利用状況", y)
    y = group(img, y, [
        row_value("オンデバイスAI", "利用できます"),
    ])
    tabbar(img, 0)
    return img

# ---- Presets ----
def presets():
    img = base(); title(img, "プリセット")
    d = ImageDraw.Draw(img)
    d.text((W-190, 138), "すべて解除", font=F(JP, 32), fill=ACCENT)
    y = search_pill(img, 216, "プリセットを検索") + 16
    y = section_header(img, "パック", y)
    y = group(img, y, [
        row_toggle("leaf.fill", (88, 86, 214), "省電力パック", "AOD低更新＋低電力描画", True, True),
        row_toggle("wand.and.stars", (88, 86, 214), "Proモデル向けパック", "常時表示、充電上限など", False, True),
        row_toggle("heart.fill", (88, 86, 214), "iPhone SE向けパック", "AOD低更新＋充電上限", True, True),
    ]) + 34
    y = section_header(img, "常時表示", y)
    y = group(img, y, [
        row_toggle("moon.zzz.fill", (175, 82, 222), "AOD低更新モード", "iPhone SE向け・更新を最小限に", True, True),
        row_toggle("clock.fill", (175, 82, 222), "常時表示（AOD）", "ロック画面を常時点灯", True, True),
        row_toggle("1.circle.fill", (175, 82, 222), "フリップブック件数 1", "更新が最も少なくなります", True, True),
    ]) + 34
    y = section_header(img, "ディスプレイ", y)
    y = group(img, y, [
        row_toggle("capsule.fill", (0, 122, 255), "Dynamic Island", "Dynamic Islandを有効化", True),
    ])
    tabbar(img, 1)
    return img

# ---- Keys ----
def keys():
    img = base(); title(img, "キー編集")
    y = search_pill(img, 216, "キー名・日本語名で検索") + 16
    y = group(img, y, [row_toggle("star.fill", (255, 204, 0), "お気に入りだけ表示", None, False, info=False)]) + 34
    rows_data = [
        ("常時表示（AOD）", "2OOJf1VhaM7NxfRok3HbWQ", "1", True),
        ("Dynamic Island", "YlEtTtHlNesRBMal1CqRaA", "1", True),
        ("生成モデルシステム", "I3lidq+FVH2CeOi/ARa0tg", "true", False),
        ("地域コード", "h63QSdBCiT/z0WU6rdQv6Q", "LL", False),
        ("フリップブック件数", "qqrspu7CpuPdZwSDxNY+Fg", "予約中 → 1", True),
        ("充電上限", "37NVydb//GP/GrhuTN+exg", "1", False),
    ]
    rows = []
    for name, key, val, fav in rows_data:
        def make(name=name, key=key, val=val, fav=fav):
            def fn(d, x, yy, w):
                d.text((x+28, yy+20), name, font=F(JP, 33), fill=INK)
                d.text((x+28, yy+66), key, font=F(EN, 23), fill=SUB)
                col = ACCENT if "予約中" in val else SUB
                d.text((x+28, yy+100), val, font=F(JP, 27), fill=col)
                if fav:
                    draw_glyph(CURRENT[0], x+w-54, yy+66, "star.fill", 40, fill=(255, 204, 0, 255))
                else:
                    d.text((x+w-76, yy+44), "☆", font=F(JP, 44),
                           fill=(190, 190, 198, 255))
            return (146, fn)
        rows.append(make())
    group(img, y, rows)
    tabbar(img, 2)
    return img

# ---- Tools ----
def tools():
    img = base(); title(img, "ツール")
    y = section_header(img, "閲覧", 224)
    y = group(img, y, [
        row_nav("folder.fill", (0, 122, 255), "ファイルブラウザ", "読み取り専用"),
        row_nav("app.badge.fill", (88, 86, 214), "アプリとキャッシュ", "キャッシュ整理"),
    ]) + 34
    y = section_header(img, "管理", y)
    y = group(img, y, [
        row_nav("person.crop.rectangle.stack.fill", (175, 82, 222), "プロファイル", "保存と共有"),
        row_nav("clock.arrow.circlepath", (52, 199, 89), "バックアップ", "作成、復元、書き出し"),
        row_nav("arrow.left.arrow.right", (48, 176, 199), "変更の差分", "適用前の確認"),
    ]) + 34
    y = section_header(img, "端末", y)
    y = group(img, y, [
        row_nav("iphone", (142, 142, 147), "デバイス情報", "機種、OS、容量"),
        row_nav("gauge.with.dots.needle.67percent", (52, 199, 89), "バッテリーと温度", "残量と温度"),
        row_nav("gauge.with.dots.needle.67percent", (0, 122, 255), "画面更新の測定", "描画フレームレートの実測"),
    ]) + 34
    y = section_header(img, "その他", y)
    group(img, y, [
        row_nav("sparkles", (175, 82, 222), "AIに相談", "ご希望を入力してください"),
    ]) if y < H-420 else None
    tabbar(img, 3)
    return img

# ---- About ----
def about():
    img = base(); title(img, "情報")
    y = section_header(img, "poth0le 2.6.0", 224)
    def text_row(lines):
        def fn(d, x, yy, w):
            cy = yy + 24
            for line in lines:
                d.text((x+28, cy), line, font=F(JP, 31), fill=INK); cy += 46
        return (48 + 46*len(lines), fn)
    y = group(img, y, [
        row_value("名前の由来", "ⓘ"),
        row_value("ご利用いただける機能", "ⓘ"),
        row_value("ご利用いただけない機能", "ⓘ"),
    ]) + 34
    y = section_header(img, "バージョン", y)
    y = group(img, y, [
        row_value("ライセンス", "GNU GPL v3"),
        row_value("対応", "iOS 26以降"),
    ]) + 34
    y = section_header(img, "クレジット", y)
    y = group(img, y, [row_value("クレジット", "ⓘ")]) + 14
    footer(img, "ご自身の端末でのみご利用ください。MobileGestaltのplistは、外部に共有しないでください。", y)
    tabbar(img, 4)
    return img

screens = [("home", home()), ("ai", ai()), ("presets", presets()),
           ("keys", keys()), ("tools", tools()), ("about", about())]
suffix = "-dark" if DARK else ""
for name, img in screens:
    img.convert("RGB").save(f"{OUT}/poth0le-screen-{name}{suffix}.png")

scale = 0.62
tw, th = int(W*scale), int(H*scale)
sheet = Image.new("RGB", (tw*3+80, th*2+120), (28, 28, 32))
labels = ["ホーム", "AIに相談", "プリセット", "キー編集", "ツール", "情報"]
d = ImageDraw.Draw(sheet)
for i, ((name, img), label) in enumerate(zip(screens, labels)):
    x = 20 + (i % 3)*(tw+20); y = 20 + (i//3)*(th+60)
    small = img.convert("RGB").resize((tw, th), Image.LANCZOS)
    mask = Image.new("L", (tw, th), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, tw-1, th-1], 54, fill=255)
    sheet.paste(small, (x, y), mask)
    fnt = F(JP_B, 34); twd = d.textlength(label, font=fnt)
    d.text((x+(tw-twd)/2, y+th+12), label, font=fnt, fill=(255, 255, 255))
sheet.save(f"{OUT}/poth0le-screens-preview{suffix}.png")
print("done")
