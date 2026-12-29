#!/usr/bin/env python3
"""Tab bar candidate comparison mockups (preview only, not integrated).
Same home screen and same 5 tabs; only the tab bar changes.
1 SendaTabBar 2 FabBar 3 UnionTabView 4 native TabView."""
from PIL import Image, ImageDraw, ImageFilter, ImageFont

JP="/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
JP_B="/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
EN="/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
SYM="/usr/share/fonts/truetype/noto/NotoSansSymbols-Bold.ttf"
OUT="/home/hatch/workspace/your_files"
W,H=750,1624
ACCENT=(0,160,200,255)
TABS=[("⌂","ホーム"),("☰","プリセット"),("⚷","キー編集"),("⚒","ツール"),("ⓘ","情報")]
def F(p,s):
    try: return ImageFont.truetype(p,s)
    except Exception: return ImageFont.truetype(EN,s)
def glyph(img,cx,cy,ch,size,fill):
    d=ImageDraw.Draw(img)
    fnt=F(SYM if ch in "⌂⚒ⓘ" else EN,size)
    
    box=d.textbbox((0,0),ch,font=fnt)
    d.text((cx-(box[0]+box[2])/2,cy-(box[1]+box[3])/2),ch,font=fnt,fill=fill)

def screen(dark):
    BG=(0,0,0,255) if dark else (242,242,247,255)
    CARD=(28,28,30,255) if dark else (255,255,255,255)
    INK=(255,255,255,255) if dark else (0,0,0,255)
    SUB=(152,152,160,255) if dark else (120,120,128,255)
    img=Image.new("RGBA",(W,H),BG); d=ImageDraw.Draw(img)
    d.text((56,36),"9:41",font=F(EN,34),fill=INK)
    d.rounded_rectangle([W//2-110,28,W//2+110,82],27,fill=(0,0,0,255))
    d.rounded_rectangle([W-128,42,W-56,70],9,outline=INK,width=3)
    d.rounded_rectangle([W-122,48,W-76,64],5,fill=INK)
    d.text((40,118),"poth0le",font=F(JP_B,64),fill=INK)
    def group(y,rows):
        total=sum(r[0] for r in rows)
        d.rounded_rectangle([40,y,W-40,y+total],26,fill=CARD)
        cy=y
        for h,fn in rows:
            fn(cy); cy+=h
        return y+total
    def icon(x,y,color,ch):
        layer=Image.new("RGBA",(W,H),(0,0,0,0)); ld=ImageDraw.Draw(layer)
        ld.rounded_rectangle([x,y,x+58,y+58],14,fill=color+(215,),outline=(255,255,255,110),width=2)
        ld.rounded_rectangle([x+4,y+3,x+54,y+22],10,fill=(255,255,255,42))
        img.alpha_composite(layer); glyph(img,x+29,y+29,ch,40,(255,255,255,255))
    def row(y,color,ch,title,detail,toggle=None):
        icon(68,y+30,color,ch)
        dd=ImageDraw.Draw(img)
        dd.text((148,y+24),title,font=F(JP,34),fill=INK)
        dd.text((148,y+70),detail,font=F(JP,26),fill=SUB)
        if toggle is None:
            dd.text((W-92,y+34),"›",font=F(JP,48),fill=SUB)
        else:
            dd.ellipse([W-232,y+33,W-184,y+81],outline=ACCENT,width=3)
            dd.text((W-216,y+38),"i",font=F(EN,32),fill=ACCENT)
            dd.rounded_rectangle([W-164,y+28,W-60,y+90],31,fill=(52,199,89,255))
            dd.ellipse([W-118,y+33,W-66,y+85],fill=(255,255,255,255))
    y=group(230,[(118,lambda cy: row(cy,(175,82,222),"✦","AIに相談","ご希望を入力してください"))])+36
    d=ImageDraw.Draw(img); d.text((64,y),"おすすめの設定",font=F(JP,27),fill=SUB); y+=44
    y=group(y,[(118,lambda cy: row(cy,(175,82,222),"☾","AOD低更新モード","iPhone SE向け・更新を最小限に",True))])+14
    d=ImageDraw.Draw(img)
    d.text((64,y),"液晶パネルは60Hzに固定されています。",font=F(JP,26),fill=SUB)
    d.text((64,y+38),"低減できるのは、描画の更新のみです。",font=F(JP,26),fill=SUB); y+=106
    d.text((64,y),"状態",font=F(JP,27),fill=SUB); y+=44
    group(y,[(118,lambda cy: row(cy,(52,199,89),"✔","読み込み済み","キー 940 件 · 適用後は再起動が必要です"))])
    return img

def glass_capsule(img,x0,y0,x1,y1,dark,radius=None):
    radius=radius or (y1-y0)//2
    sh=Image.new("RGBA",(W,H),(0,0,0,0))
    ImageDraw.Draw(sh).rounded_rectangle([x0,y0+10,x1,y1+10],radius,fill=(0,0,0,70))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(18)))
    layer=Image.new("RGBA",(W,H),(0,0,0,0)); ld=ImageDraw.Draw(layer)
    ld.rounded_rectangle([x0,y0,x1,y1],radius,
        fill=(40,40,46,215) if dark else (248,248,252,215),
        outline=(255,255,255,70) if dark else (255,255,255,200),width=2)
    ld.rounded_rectangle([x0+6,y0+5,x1-6,y0+52],radius,
        fill=(255,255,255,34) if dark else (255,255,255,110))
    img.alpha_composite(layer)

def pill(img,x0,y0,x1,y1,dark):
    layer=Image.new("RGBA",(W,H),(0,0,0,0)); pd=ImageDraw.Draw(layer)
    pd.rounded_rectangle([x0,y0,x1,y1],(y1-y0)//2,
        fill=(255,255,255,52) if dark else (0,0,0,20),
        outline=(255,255,255,70) if dark else (255,255,255,170),width=2)
    pd.rounded_rectangle([x0+5,y0+3,x1-5,y0+34],(y1-y0)//2,
        fill=(255,255,255,34) if dark else (255,255,255,95))
    img.alpha_composite(layer)

def items(img,x0,x1,y0,active,dark,labels=True,icon_size=40):
    seg=(x1-x0)/5; d=ImageDraw.Draw(img)
    for i,(ch,label) in enumerate(TABS):
        cx=x0+seg*(i+0.5)
        col=ACCENT if i==active else (150,150,160,255)
        glyph(img,cx,y0+(40 if labels else 62),ch,icon_size,col)
        if labels:
            fnt=F(JP_B if i==active else JP,23); tw=d.textlength(label,font=fnt)
            d.text((cx-tw/2,y0+74),label,font=fnt,fill=col)
        if i==1:  # staged badge, same in all candidates
            bx,by=cx+26,y0+(16 if labels else 34)
            d.ellipse([bx-17,by-17,bx+17,by+17],fill=(255,59,48,255))
            tw=d.textlength("3",font=F(EN,24)); d.text((bx-tw/2,by-15),"3",font=F(EN,24),fill=(255,255,255,255))
    d.rounded_rectangle([W//2-110,H-38,W//2+110,H-26],6,
        fill=(255,255,255,200) if dark else (0,0,0,200))

def tabbar(img,kind,dark):
    active=0
    if kind==1:  # SendaTabBar: icon-only, draggable glass lens, side action
        x0,x1,y0,y1=54,596,H-190,H-70
        glass_capsule(img,x0,y0,x1,y1,dark)
        seg=(x1-x0)/5
        pill(img,int(x0+seg*active+10),y0+12,int(x0+seg*(active+1)-10),y1-12,dark)
        items(img,x0,x1,y0,active,dark,labels=False,icon_size=44)
        # separate trailing action button
        glass_capsule(img,616,y0,716,y1,dark)
        glyph(img,666,(y0+y1)//2,"+",44,ACCENT)
    elif kind==2:  # FabBar: native-like bar + tinted FAB circle
        x0,x1,y0,y1=30,586,H-196,H-72
        glass_capsule(img,x0,y0,x1,y1,dark)
        seg=(x1-x0)/5
        pill(img,int(x0+seg*active+12),y0+12,int(x0+seg*(active+1)-12),y1-12,dark)
        items(img,x0,x1,y0,active,dark,labels=True,icon_size=38)
        layer=Image.new("RGBA",(W,H),(0,0,0,0)); ld=ImageDraw.Draw(layer)
        ld.ellipse([606,y0,720,y1],fill=ACCENT[:3]+(235,),outline=(255,255,255,140),width=2)
        ld.ellipse([616,y0+6,710,y0+56],fill=(255,255,255,70))
        img.alpha_composite(layer)
        glyph(img,663,(y0+y1)//2,"+",52,(255,255,255,255))
    elif kind==3:  # UnionTabView: custom items, icon+label, sliding indicator
        x0,x1,y0,y1=30,W-30,H-196,H-72
        glass_capsule(img,x0,y0,x1,y1,dark)
        seg=(x1-x0)/5
        pill(img,int(x0+seg*active+14),y0+12,int(x0+seg*(active+1)-14),y1-12,dark)
        items(img,x0,x1,y0,active,dark,labels=True,icon_size=42)
    else:  # native TabView
        x0,x1,y0,y1=30,W-30,H-196,H-72
        glass_capsule(img,x0,y0,x1,y1,dark)
        seg=(x1-x0)/5
        pill(img,int(x0+seg*active+14),y0+12,int(x0+seg*(active+1)-14),y1-12,dark)
        items(img,x0,x1,y0,active,dark,labels=True,icon_size=40)

NAMES=[(1,"1 SendaTabBar","アイコンのみ・ドラッグできるレンズ"),
       (2,"2 FabBar","純正風バー＋色付きFAB"),
       (3,"3 UnionTabView","カスタム項目・スライドする選択ピル"),
       (4,"4 純正TabView","iOS純正のLiquid Glassタブバー")]
for dark in (False,True):
    scale=0.62; tw,th=int(W*scale),int(H*scale)
    sheet=Image.new("RGB",(tw*2+60,th*2+190),(28,28,32))
    d=ImageDraw.Draw(sheet)
    for i,(kind,name,note) in enumerate(NAMES):
        img=screen(dark); tabbar(img,kind,dark)
        x=20+(i%2)*(tw+20); y=20+(i//2)*(th+85)
        small=img.convert("RGB").resize((tw,th),Image.LANCZOS)
        mask=Image.new("L",(tw,th),0)
        ImageDraw.Draw(mask).rounded_rectangle([0,0,tw-1,th-1],54,fill=255)
        sheet.paste(small,(x,y),mask)
        d.text((x,y+th+10),name,font=F(JP_B,34),fill=(255,255,255))
        d.text((x,y+th+52),note,font=F(JP,24),fill=(190,190,200))
    suffix="-dark" if dark else "-light"
    sheet.save(f"{OUT}/poth0le-tabbar-compare{suffix}.png")
print("done")
