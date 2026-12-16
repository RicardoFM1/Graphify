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


def rod(name="Rod", blank=(64, 197, 216, 255), grip=(196, 110, 58, 255)):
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
    stick(130, 400, 424, 78, 30, blank)
    stick(96, 438, 196, 330, 56, grip)
    # reel
    d.ellipse(sc([168, 300, 300, 432]), fill=(250, 196, 60, 255), outline=INK, width=W * 2 // 3)
    d.ellipse(sc([212, 344, 256, 388]), fill=(214, 140, 30, 255), outline=INK, width=W // 2)
    d.ellipse(sc([196, 318, 236, 334]), fill=(255, 255, 255, 200))
    # bobber: white top, red bottom
    d.ellipse(sc([386, 300, 478, 392]), fill=(222, 54, 82, 255), outline=INK, width=W // 2)
    d.chord(sc([386, 300, 478, 392]), 180, 360, fill=(255, 255, 255, 255), outline=INK, width=W // 2)
    finish(img, name)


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

# --- Fishing Shop product icons -------------------------------------------------
import math


def star_pts(cx, cy, ro, ri, n=5, rot=-90):
    pts = []
    for k in range(n * 2):
        r = ro if k % 2 == 0 else ri
        a = math.radians(rot + k * 180 / n)
        pts += [(cx + r * math.cos(a)) * S, (cy + r * math.sin(a)) * S]
    return pts


def outlined_poly(d, pts, fill, w=None):
    d.polygon(pts, fill=fill)
    d.line(pts + pts[:2], fill=INK, width=w or W * 2 // 3, joint="curve")


def gear(d, cx, cy, ro, ri, teeth, fill, hole):
    pts = []
    for k in range(teeth * 4):
        a = math.radians(k * 360 / (teeth * 4))
        r = ro if k % 4 in (1, 2) else ri
        pts += [(cx + r * math.cos(a)) * S, (cy + r * math.sin(a)) * S]
    outlined_poly(d, pts, fill)
    d.ellipse(sc([cx - hole, cy - hole, cx + hole, cy + hole]), fill=(0, 0, 0, 0), outline=INK, width=W * 2 // 3)


def bait_worm():
    img = canvas(); d = ImageDraw.Draw(img)
    pts = [(110, 380), (170, 300), (260, 320), (330, 230), (300, 150), (380, 110)]
    flat = [v * S for xy in pts for v in xy]
    d.line(flat, fill=INK, width=96 * S, joint="curve")
    for x, y in (pts[0], pts[-1]):
        d.ellipse(sc([x - 48, y - 48, x + 48, y + 48]), fill=INK)
    d.line(flat, fill=(150, 96, 74, 255), width=66 * S, joint="curve")
    for x, y in (pts[0], pts[-1]):
        d.ellipse(sc([x - 33, y - 33, x + 33, y + 33]), fill=(150, 96, 74, 255))
    for x, y in pts[1:-1]:
        d.ellipse(sc([x - 22, y - 22, x + 22, y + 22]), fill=(60, 40, 40, 255))  # oily band
    d.ellipse(sc([360, 96, 376, 112]), fill=(255, 255, 255, 255))
    d.ellipse(sc([140, 330, 190, 350]), fill=(255, 255, 255, 140))
    finish(img, "Bait_oil_worm")


def bait_gear():
    img = canvas(); d = ImageDraw.Draw(img)
    gear(d, 256, 256, 200, 150, 10, (160, 168, 184, 255), 56)
    d.ellipse(sc([150, 120, 230, 150]), fill=(255, 255, 255, 170))
    finish(img, "Bait_gear_bait")


def bait_spark():
    img = canvas(); d = ImageDraw.Draw(img)
    o = W * 2 // 3
    d.rounded_rectangle(sc([206, 40, 306, 210]), 30 * S, fill=(250, 250, 250, 255), outline=INK, width=o)  # ceramic
    for y in (80, 130, 170):
        d.line(sc([210, y, 302, y]), fill=INK, width=8 * S)
    d.rounded_rectangle(sc([176, 200, 336, 270]), 12 * S, fill=(150, 156, 170, 255), outline=INK, width=o)  # hex nut
    d.rounded_rectangle(sc([212, 262, 300, 380]), 10 * S, fill=(190, 196, 206, 255), outline=INK, width=o)  # thread
    for y in (290, 320, 350):
        d.line(sc([214, y, 298, y + 12]), fill=INK, width=7 * S)
    d.line(sc([256, 380, 256, 420, 300, 420]), fill=INK, width=18 * S, joint="curve")
    outlined_poly(d, [v * S for v in (330, 380, 420, 330, 380, 420, 470, 380, 400, 480, 420, 420)], (64, 197, 216, 255))  # spark
    d.ellipse(sc([226, 60, 250, 120]), fill=(255, 255, 255, 220))
    finish(img, "Bait_spark_lure")


def bait_bolt():
    img = canvas(); d = ImageDraw.Draw(img)
    o = W * 2 // 3
    gold, dark = (255, 196, 50, 255), (214, 140, 30, 255)
    hexpts = [v * S for k in range(6) for v in (256 + 150 * math.cos(math.radians(k * 60)), 130 + 70 * math.sin(math.radians(k * 60)))]
    d.rounded_rectangle(sc([200, 150, 312, 460]), 20 * S, fill=dark, outline=INK, width=o)
    for y in range(200, 450, 40):
        d.line(sc([204, y, 308, y + 18]), fill=INK, width=9 * S)
    hexlow = [v + (40 * S if i % 2 else 0) for i, v in enumerate(hexpts)]
    outlined_poly(d, hexlow, dark)
    outlined_poly(d, hexpts, gold)
    d.ellipse(sc([170, 100, 250, 130]), fill=(255, 255, 255, 200))
    outlined_poly(d, star_pts(420, 300, 50, 20, 4, -90), (255, 255, 220, 255), W // 3)
    finish(img, "Bait_golden_bolt")


def up_speed():  # Quick Line: stopwatch
    img = canvas(); d = ImageDraw.Draw(img)
    o = W * 2 // 3
    d.rounded_rectangle(sc([222, 30, 290, 90]), 12 * S, fill=(222, 54, 82, 255), outline=INK, width=o)
    d.ellipse(sc([76, 80, 436, 440]), fill=(64, 197, 216, 255), outline=INK, width=W)
    d.ellipse(sc([126, 130, 386, 390]), fill=(250, 250, 250, 255), outline=INK, width=o // 2)
    d.pieslice(sc([126, 130, 386, 390]), -90, 30, fill=(255, 214, 120, 255))
    d.line(sc([256, 260, 256, 160]), fill=INK, width=18 * S)
    d.line(sc([256, 260, 330, 300]), fill=INK, width=18 * S)
    d.ellipse(sc([240, 244, 272, 276]), fill=INK)
    d.ellipse(sc([130, 110, 210, 140]), fill=(255, 255, 255, 200))
    finish(img, "Up_FishingSpeed")


def up_luck():  # Lucky Hook: four-leaf clover
    img = canvas(); d = ImageDraw.Draw(img)
    green, dark = (85, 201, 110, 255), (40, 150, 70, 255)
    d.line(sc([256, 260, 300, 470]), fill=INK, width=44 * S)
    d.line(sc([256, 260, 300, 470]), fill=dark, width=22 * S)
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        cx, cy = 256 + dx * 92, 240 + dy * 92
        d.ellipse(sc([cx - 100, cy - 100, cx + 100, cy + 100]), fill=green, outline=INK, width=W * 2 // 3)
    d.ellipse(sc([216, 200, 296, 280]), fill=green)
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        cx, cy = 256 + dx * 92, 240 + dy * 92
        d.line(sc([256, 240, cx, cy]), fill=dark, width=10 * S)
    d.ellipse(sc([130, 110, 190, 140]), fill=(255, 255, 255, 200))
    finish(img, "Up_Luck")


def up_reel():  # Wide Reel
    img = canvas(); d = ImageDraw.Draw(img)
    d.ellipse(sc([66, 66, 446, 446]), fill=(250, 196, 60, 255), outline=INK, width=W)
    d.ellipse(sc([136, 136, 376, 376]), fill=(64, 197, 216, 255), outline=INK, width=W * 2 // 3)
    for r in (100, 80):
        d.arc(sc([256 - r, 256 - r, 256 + r, 256 + r]), 0, 360, fill=(30, 120, 150, 255), width=8 * S)
    d.ellipse(sc([226, 226, 286, 286]), fill=(214, 140, 30, 255), outline=INK, width=W // 2)
    d.line(sc([376, 256, 470, 256]), fill=INK, width=40 * S)
    d.ellipse(sc([440, 216, 500, 296]), fill=(222, 54, 82, 255), outline=INK, width=W // 2)
    d.ellipse(sc([120, 100, 200, 130]), fill=(255, 255, 255, 200))
    finish(img, "Up_ReelStrength")


def up_power():  # Power Crank: lightning bolt
    img = canvas(); d = ImageDraw.Draw(img)
    pts = [v * S for v in (300, 30, 110, 290, 240, 290, 190, 482, 402, 200, 270, 200, 340, 30)]
    outlined_poly(d, pts, (255, 214, 60, 255), W)
    d.line(sc([290, 70, 200, 230]), fill=(255, 255, 220, 255), width=16 * S)
    finish(img, "Up_FishingPower")


rod("Rod_basic_rod", (222, 84, 72, 255), (196, 110, 58, 255))
rod("Rod_intermediate_rod", (48, 120, 230, 255), (60, 60, 72, 255))
rod("Rod_advanced_rod", (255, 196, 50, 255), (120, 70, 190, 255))
for f in (bait_worm, bait_gear, bait_spark, bait_bolt, up_speed, up_luck, up_reel, up_power):
    f()
print("shop icons written")


# --- Map markers / tutorial guide ------------------------------------------------
def arrow_down():
    img = canvas(); d = ImageDraw.Draw(img)
    pts = [v * S for v in (176, 40, 336, 40, 336, 250, 450, 250, 256, 470, 62, 250, 176, 250)]
    outlined_poly(d, pts, (255, 214, 60, 255), W)
    d.line(sc([210, 70, 210, 240]), fill=(255, 255, 220, 255), width=18 * S)
    finish(img, "Arrow_down")


def chevrons():
    # beam texture: two chevrons pointing right (+U = from the player towards the target), no shadow
    w, h = 512, 256
    img = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for x0 in (40, 296):
        pts = [v * S for v in (x0, 30, x0 + 90, 30, x0 + 200, 128, x0 + 90, 226, x0, 226, x0 + 110, 128)]
        d.polygon(pts, fill=(255, 214, 60, 255))
        d.line(pts + pts[:2], fill=INK, width=W // 2, joint="curve")
    OUT.mkdir(parents=True, exist_ok=True)
    img.resize((w, h), Image.LANCZOS).save(OUT / "Guide_chevrons.png")


arrow_down()
chevrons()


# --- Quick-travel buttons ---------------------------------------------------------
def garage():
    img = canvas(); d = ImageDraw.Draw(img)
    o = W * 2 // 3
    outlined_poly(d, [v * S for v in (40, 230, 256, 60, 472, 230, 472, 260, 40, 260)], (222, 54, 82, 255), W)  # roof
    d.rectangle(sc([80, 250, 432, 460]), fill=(230, 230, 236, 255), outline=INK, width=W)
    d.rectangle(sc([140, 300, 372, 460]), fill=(150, 156, 170, 255), outline=INK, width=o)  # door
    for y in (340, 380, 420):
        d.line(sc([146, y, 366, y]), fill=INK, width=9 * S)
    d.ellipse(sc([150, 120, 230, 150]), fill=(255, 255, 255, 170))
    finish(img, "Travel_garage")


def battle():
    img = canvas(); d = ImageDraw.Draw(img)
    for flip in (False, True):
        def X(x):
            return 512 - x if flip else x
        blade = [v * S for v in (X(90), 60, X(140), 40, X(380), 300, X(330), 340)]
        outlined_poly(d, [blade[i] for i in range(len(blade))], (220, 226, 236, 255), W * 2 // 3)
        guard = [v * S for v in (X(300), 360, X(390), 270, X(420), 300, X(330), 390)]
        outlined_poly(d, guard, (250, 196, 60, 255), W * 2 // 3)
        d.line(sc([X(375), 345, X(450), 420]), fill=INK, width=50 * S)
        d.line(sc([X(375), 345, X(450), 420]), fill=(150, 90, 50, 255), width=30 * S)
        d.ellipse(sc([X(440) - 26, 410 - 26, X(440) + 26, 410 + 26]), fill=(250, 196, 60, 255), outline=INK, width=W // 2)
    finish(img, "Travel_battle")


garage()
battle()
