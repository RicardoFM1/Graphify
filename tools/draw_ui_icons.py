# Draws the HUD button icons (cartoon style of references/UI: thick dark outline,
# saturated fill, soft shading, white highlight, drop shadow) to exports/icons/ui/*.png.
# Run: python tools/draw_ui_icons.py   (needs Pillow)
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

S = 4  # supersampling
N = 512
OUT = Path(__file__).resolve().parent.parent / "exports" / "icons" / "ui"
INK = (27, 31, 59, 255)
W = 26 * S  # outline width


def canvas():
    return Image.new("RGBA", (N * S, N * S), (0, 0, 0, 0))


def sc(box):
    return [v * S for v in box]


def finish(img, name):
    # drop shadow from the alpha, offset down-right
    a = img.split()[3]
    shadow = Image.new("RGBA", img.size, (27, 31, 59, 0))
    shadow.putalpha(a.point(lambda v: int(v * 0.35)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(6 * S))
    base = Image.new("RGBA", img.size, (0, 0, 0, 0))
    base.alpha_composite(shadow, (8 * S, 14 * S))
    base.alpha_composite(img)
    OUT.mkdir(parents=True, exist_ok=True)
    base.resize((N, N), Image.LANCZOS).save(OUT / f"{name}.png")


def rrect(d, box, r, fill, outline=True):
    d.rounded_rectangle(sc(box), r * S, fill=fill, outline=INK if outline else None, width=W if outline else 0)


def backpack():
    img = canvas()
    d = ImageDraw.Draw(img)
    brown, dark, light = (196, 110, 58, 255), (150, 76, 38, 255), (226, 150, 92, 255)
    # top handle
    d.rounded_rectangle(sc([196, 44, 316, 150]), 50 * S, outline=INK, width=W + 12 * S)
    d.rounded_rectangle(sc([196, 44, 316, 150]), 50 * S, outline=dark, width=12 * S)
    # body
    rrect(d, [92, 108, 420, 468], 96, brown)
    d.rounded_rectangle(sc([300, 130, 398, 446]), 60 * S, fill=dark)  # side shading
    rrect(d, [92, 108, 420, 468], 96, None)
    # flap
    rrect(d, [104, 120, 408, 262], 80, light)
    d.ellipse(sc([150, 146, 214, 176]), fill=(255, 255, 255, 200))  # highlight
    # front pocket
    rrect(d, [150, 300, 362, 438], 44, dark)
    d.rounded_rectangle(sc([150, 300, 362, 346]), 24 * S, fill=brown, outline=INK, width=W // 2)
    # buckle
    rrect(d, [228, 232, 284, 300], 14, (250, 196, 60, 255))
    finish(img, "Inventory")


def book():
    img = canvas()
    d = ImageDraw.Draw(img)
    red, dark, light = (222, 54, 82, 255), (160, 30, 58, 255), (250, 110, 130, 255)
    # pages block (bottom-right offset gives the thickness)
    rrect(d, [130, 120, 440, 452], 30, (246, 238, 222, 255))
    for y in (392, 412, 432):
        d.line(sc([150, y, 420, y]), fill=(200, 190, 170, 255), width=5 * S)
    # cover
    rrect(d, [76, 70, 390, 406], 32, red)
    d.rounded_rectangle(sc([76, 70, 142, 406]), 32 * S, fill=dark)  # spine
    rrect(d, [76, 70, 390, 406], 32, None)
    d.line(sc([142, 84, 142, 392]), fill=INK, width=W // 2)
    # cover label + emblem
    rrect(d, [184, 130, 350, 214], 18, (250, 196, 60, 255))
    d.ellipse(sc([238, 268, 302, 332]), fill=light, outline=INK, width=W // 2)
    d.ellipse(sc([170, 92, 250, 116]), fill=(255, 255, 255, 190))  # highlight
    # bookmark ribbon
    d.polygon(sc([318, 396, 358, 396, 358, 480, 338, 458, 318, 480]), fill=(64, 197, 216, 255), outline=INK)
    d.line(sc([318, 396, 318, 480, 338, 458, 358, 480, 358, 396]), fill=INK, width=W // 2, joint="curve")
    finish(img, "Bestiary")


def coin():
    img = canvas()
    d = ImageDraw.Draw(img)
    gold, dark, light = (250, 196, 60, 255), (214, 140, 30, 255), (255, 226, 120, 255)
    d.ellipse(sc([56, 84, 456, 484]), fill=dark, outline=INK, width=W)  # rim / thickness
    d.ellipse(sc([56, 28, 456, 428]), fill=gold, outline=INK, width=W)
    d.ellipse(sc([126, 110, 386, 370]), fill=dark)  # inner ring
    d.ellipse(sc([140, 124, 372, 356]), fill=gold)
    # star emblem
    import math
    cx, cy, ro, ri = 256, 242, 86, 38
    pts = []
    for k in range(10):
        r = ro if k % 2 == 0 else ri
        a = math.radians(-90 + k * 36)
        pts += [(cx + r * math.cos(a)) * S, (cy + r * math.sin(a)) * S]
    d.polygon(pts, fill=light, outline=INK)
    d.line(pts + pts[:2], fill=INK, width=W // 2, joint="curve")
    d.ellipse(sc([120, 86, 200, 120]), fill=(255, 255, 255, 210))  # highlight
    finish(img, "Coin")


def rod():
    img = canvas()
    d = ImageDraw.Draw(img)

    def stick(x0, y0, x1, y1, w, fill):
        # outlined capsule: dark wide stroke + round caps, then the coloured core
        for width, col in ((w + 2 * W // S // 2, INK), (w, fill)):
            d.line(sc([x0, y0, x1, y1]), fill=col, width=width * S)
            for x, y in ((x0, y0), (x1, y1)):
                r = width / 2
                d.ellipse(sc([x - r, y - r, x + r, y + r]), fill=col)

    d.line(sc([424, 78, 432, 318]), fill=INK, width=10 * S)  # line
    stick(130, 400, 424, 78, 30, (64, 197, 216, 255))  # blank
    stick(96, 438, 196, 330, 56, (196, 110, 58, 255))  # cork grip
    # reel
    d.ellipse(sc([168, 300, 300, 432]), fill=(250, 196, 60, 255), outline=INK, width=W * 2 // 3)
    d.ellipse(sc([212, 344, 256, 388]), fill=(214, 140, 30, 255), outline=INK, width=W // 2)
    d.ellipse(sc([196, 318, 236, 334]), fill=(255, 255, 255, 200))
    # bobber: white top, red bottom
    d.ellipse(sc([386, 300, 478, 392]), fill=(222, 54, 82, 255), outline=INK, width=W // 2)
    d.chord(sc([386, 300, 478, 392]), 180, 360, fill=(255, 255, 255, 255), outline=INK, width=W // 2)
    finish(img, "Rod")


def trophy():
    img = canvas()
    d = ImageDraw.Draw(img)
    gold, dark, light, red = (250, 196, 60, 255), (214, 140, 30, 255), (255, 226, 120, 255), (222, 54, 82, 255)
    o = W * 2 // 3

    def box(b, r, fill):
        d.rounded_rectangle(sc(b), r * S, fill=fill, outline=INK, width=o)

    # handles: dark ring with a gold ring centred inside it
    for b in ([64, 100, 204, 260], [308, 100, 448, 260]):
        d.ellipse(sc(b), outline=INK, width=44 * S)
        d.ellipse(sc([b[0] + 12, b[1] + 12, b[2] - 12, b[3] - 12]), outline=gold, width=20 * S)
    # cup bowl
    d.chord(sc([116, -60, 396, 320]), 0, 180, fill=gold)
    d.arc(sc([116, -60, 396, 320]), 0, 180, fill=INK, width=o)
    d.rectangle(sc([120, 60, 392, 132]), fill=gold)
    d.line(sc([118, 60, 118, 132]), fill=INK, width=o)
    d.line(sc([394, 60, 394, 132]), fill=INK, width=o)
    box([100, 48, 412, 96], 18, light)  # rim
    d.ellipse(sc([150, 116, 210, 142]), fill=(255, 255, 255, 210))  # highlight
    # stem + base
    box([228, 300, 284, 366], 10, dark)
    box([156, 356, 356, 412], 16, gold)
    box([124, 404, 388, 462], 16, red)
    finish(img, "Trophy")

backpack()
book()
coin()
rod()
trophy()
print("written to", OUT)
