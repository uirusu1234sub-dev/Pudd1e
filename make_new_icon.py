#!/usr/bin/env python3
"""Build poth0le icon from the user-approved artwork.

Approved image: dark icon left, light icon right on a pale backdrop.
- Legacy appiconset PNGs are cropped from the approved artwork.
- The real iOS 26 icon is an Icon Composer package (AppIcon.icon):
  background fill + a flat hole-shape layer + a rim layer, each with
  light/dark specializations, rendered by the system as
  Liquid Glass (specular / translucency / refractivity / shadow).
  The hole outline is traced from the approved artwork's shape.
"""
import json, os
from PIL import Image, ImageDraw, ImageFilter

SRC = "/home/hatch/workspace/imagine_media/media-generation-ai-apple-ios-26-liquid-glass-0-2d86c904-4f6a-4f14-a1b8-e2e3c808dcd7.webp"
ROOT = "/home/hatch/workspace/poth0le/poth0le"
ICONSET = f"{ROOT}/Assets.xcassets/AppIcon.appiconset"
PKG = f"{ROOT}/AppIcon.icon"

im = Image.open(SRC).convert("RGB")
# Squircle bounds measured from the artwork (dark left, light right).
dark_box = (90, 462, 746, 1138)
light_box = (854, 462, 1510, 1138)

def crop1024(box):
    c = im.crop(box)
    # square it (676x676) and upscale
    return c.resize((1024, 1024), Image.LANCZOS)

light = crop1024(light_box)
dark = crop1024(dark_box)
os.makedirs(ICONSET, exist_ok=True)
light.save(f"{ICONSET}/icon-1024.png")
dark.save(f"{ICONSET}/icon-1024-dark.png")

# Hole outline traced from the approved artwork (1024 canvas, organic blob
# leaning diagonally, top peak, right bulge, lower-left bulge).
HOLE = ("M 512 252 "
        "C 580 252 640 300 700 360 "
        "C 772 432 792 520 748 600 "
        "C 706 676 622 706 556 756 "
        "C 492 804 420 796 366 736 "
        "C 316 680 262 640 248 566 "
        "C 232 480 292 420 360 372 "
        "C 420 330 448 252 512 252 Z")

def hole_svg(fill, stroke=None, stroke_width=0):
    extra = f' stroke="{stroke}" stroke-width="{stroke_width}"' if stroke else ""
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" '
            f'viewBox="0 0 1024 1024"><path d="{HOLE}" fill="{fill}"{extra}/></svg>\n')

os.makedirs(f"{PKG}/Assets", exist_ok=True)
# Flat white artwork; color comes from fill-specializations in icon.json.
open(f"{PKG}/Assets/hole.svg", "w").write(hole_svg("#ffffff"))
open(f"{PKG}/Assets/rim.svg", "w").write(hole_svg("none", "#ffffff", 10))

def srgb(r, g, b, a=1.0):
    return f"extended-srgb:{r:.5f},{g:.5f},{b:.5f},{a:.5f}"

icon = {
    "fill-specializations": [
        {"value": {"linear-gradient": [srgb(0.99, 0.995, 1.0), srgb(0.86, 0.91, 0.96)]}},
        {"appearance": "dark",
         "value": {"linear-gradient": [srgb(0.10, 0.16, 0.26), srgb(0.02, 0.03, 0.06)]}},
    ],
    "groups": [
        {
            "name": "Pothole Depth",
            "layers": [
                {"name": "Hole", "image-name": "hole.svg", "glass": True,
                 "fill-specializations": [
                     {"value": {"linear-gradient": [srgb(0.82, 0.88, 0.93), srgb(0.62, 0.71, 0.80)]}},
                     {"appearance": "dark",
                      "value": {"linear-gradient": [srgb(0.07, 0.12, 0.22), srgb(0.01, 0.02, 0.05)]}},
                 ]},
            ],
            "lighting": "combined",
            "shadow": {"kind": "neutral", "opacity": 0.35},
            "specular": True,
            "translucency": {"enabled": True, "value": 0.35},
            "refractivity": {"enabled": True, "depth": 0.6, "strength": 0.7},
            "blur-material": 0.4,
        },
        {
            "name": "Pothole Rim",
            "layers": [
                {"name": "Rim", "image-name": "rim.svg", "glass": True,
                 "fill-specializations": [
                     {"value": {"solid": srgb(1.0, 1.0, 1.0, 0.9)}},
                     {"appearance": "dark",
                      "value": {"solid": srgb(0.55, 0.75, 1.0, 0.9)}},
                 ]},
            ],
            "lighting": "combined",
            "shadow": {"kind": "none", "opacity": 0.0},
            "specular": "inside",
            "translucency": {"enabled": True, "value": 0.5},
            "refractivity": {"enabled": True, "depth": 0.4, "strength": 0.5},
        },
    ],
    "supported-platforms": {"squares": ["iOS"]},
}
open(f"{PKG}/icon.json", "w").write(json.dumps(icon, indent=2) + "\n")

print("icon assets done")
