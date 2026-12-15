# Fishing_Shop: 44 x 34 studs, front (door) faces -Y. Run after fav_lib.
import math, random
from mathutils import Matrix, Vector

random.seed(3)
b = B("Fishing_Shop", SHOP_ORIGIN)
W, D, H = 44, 34, 16          # outer footprint, wall height
F = 1.0                       # floor top
hw, hd = W / 2, D / 2
yf = -hd + 0.5                # front wall centre line
yb = hd - 0.5

# ---- base ----
b.box("Concrete", (0, 0, 0.5), (W + 2, D + 2, 1))
b.box("Concrete", (0, -hd - 2, 0.25), (16, 3, 0.5))
z = 0.1
while z < D - 1:
    b.box("Plank" if int(z) % 2 else "WoodLight", (0, -hd + 1 + z + 0.7, F + 0.05), (W - 2, 1.4, 0.1))
    z += 1.5

# ---- walls ----
wz = F + H / 2
b.box("WoodMid", (0, yb, wz), (W, 1, H))
for sx in (-1, 1):
    b.box("WoodMid", (sx * (hw - 0.5), 0, wz), (1, D, H))
# front wall with a door (x -5..5, up to z 12) and two windows (|x| 9..17, z 5..11)
for sx in (-1, 1):
    b.box("WoodMid", (sx * 19.5, yf, wz), (5, 1, H))
    b.box("WoodMid", (sx * 13, yf, F + 2), (8, 1, 4))
    b.box("WoodMid", (sx * 13, yf, F + 13), (8, 1, 6))
    b.box("WoodMid", (sx * 7, yf, wz), (4, 1, H))
b.box("WoodMid", (0, yf, F + 13.5), (10, 1, 5))

# board-and-batten on sides and back
for x in range(-20, 21, 2):
    b.box("WoodDark", (x, hd + 0.1, wz), (0.4, 0.3, H))
for y in range(-15, 16, 2):
    for sx in (-1, 1):
        b.box("WoodDark", (sx * (hw + 0.1), y, wz), (0.3, 0.4, H))
# stone skirt, corner posts, top rim
for (c, s) in (((0, hd + 0.15, F + 1), (W + 0.6, 0.6, 2)),
               ((-hw - 0.15, 0, F + 1), (0.6, D + 0.6, 2)), ((hw + 0.15, 0, F + 1), (0.6, D + 0.6, 2))):
    b.box("Stone", c, s)
for sx in (-1, 1):
    b.box("Stone", (sx * 15.5, -hd - 0.15, F + 1), (13, 0.6, 2))
    for sy in (-1, 1):
        b.box("WoodDark", (sx * hw, sy * hd, F + H / 2 + 0.2), (1.8, 1.8, H + 0.4))
b.box("WoodDark", (0, -hd, F + H), (W + 0.6, 1.4, 1))
b.box("WoodDark", (0, hd, F + H), (W + 0.6, 1.4, 1))
for sx in (-1, 1):
    b.box("WoodDark", (sx * hw, 0, F + H), (1.4, D + 0.6, 1))

# ---- windows ----
for sx in (-1, 1):
    cx = sx * 13
    b.box("Glass", (cx, yf, F + 7), (8, 0.2, 6))
    for (c, s) in (((cx, yf - 0.4, F + 4), (9, 0.8, 0.8)), ((cx, yf - 0.4, F + 10), (9, 0.8, 0.8)),
                   ((cx - 4.25, yf - 0.4, F + 7), (0.8, 0.8, 6.8)), ((cx + 4.25, yf - 0.4, F + 7), (0.8, 0.8, 6.8)),
                   ((cx, yf - 0.35, F + 7), (0.35, 0.5, 6)), ((cx, yf - 0.35, F + 7), (8, 0.5, 0.35))):
        b.box("WoodDark", c, s)
    b.box("WoodLight", (cx, yf - 0.9, F + 3.7), (9.4, 1.4, 0.4))       # sill
    b.box("Green", (cx, yf - 1.2, F + 3.1), (8, 1.2, 1.0))              # planter box
# door frame + mat
for sx in (-1, 1):
    b.box("WoodDark", (sx * 5.3, yf - 0.4, F + 6), (0.8, 1.0, 12))
b.box("WoodDark", (0, yf - 0.4, F + 12.2), (11.4, 1.0, 0.8))
b.box("AwningBlue", (0, yf - 2.2, F + 0.06), (6, 3, 0.12))

# ---- gable roof, ridge along Y ----
a = math.radians(28)
rise = hw * math.tan(a)
zr = F + H + 0.5 + rise
ov = 3.0
half = hw + ov
L = D + 4
for sx in (-1, 1):
    cx = sx * half / 2
    cz = zr - (half / 2) * math.tan(a)
    rot = Matrix.Rotation(sx * a, 4, 'Y')  # +a tilts +X downward
    b.box("RoofRust", (cx, 0, cz + 0.4), (half / math.cos(a), L, 0.8), rot)
    # corrugation ribs
    for y in range(-int(L / 2) + 1, int(L / 2), 2):
        b.box("RoofRib", (cx, y, cz + 0.85), (half / math.cos(a), 0.35, 0.25), rot)
    # fascia boards under the eaves
    ex = sx * (half - 0.2)
    b.box("WoodDark", (ex, 0, zr - half * math.tan(a) + 0.1), (0.5, L, 1.0))
b.box("RoofRib", (0, 0, zr + 0.9), (1.4, L + 0.2, 0.9))  # ridge cap
# gable walls front and back
tri = [(-hw, F + H), (hw, F + H), (0, zr - 0.2)]
for y in (yf, yb):
    b.prism_xz("WoodMid", tri, y, 1)
for x in range(-18, 19, 3):
    top = zr - 0.2 - abs(x) * math.tan(a)
    if top > F + H + 0.6:
        b.box("WoodDark", (x, yb + 0.6, (F + H + top) / 2), (0.4, 0.3, top - F - H))

# the gable sign is the separate Sign_FishingShop asset (build_signs.py)

# ---- striped awning with scalloped edge ----
aw_z0, aw_z1, aw_out = F + 13.6, F + 11.2, 5.0
ang = math.atan2(aw_z0 - aw_z1, aw_out)
n = 16
wseg = 40 / n
for i in range(n):
    x = -20 + wseg * (i + 0.5)
    g = "AwningBlue" if i % 2 == 0 else "White"
    b.box(g, (x, yf - 0.5 - aw_out / 2, (aw_z0 + aw_z1) / 2), (wseg, aw_out / math.cos(ang), 0.3),
          Matrix.Rotation(ang, 4, 'X'))
    b.prism_xz(g, [(x - wseg / 2, aw_z1 - 0.1), (x + wseg / 2, aw_z1 - 0.1), (x, aw_z1 - 1.3)], yf - 0.5 - aw_out, 0.2)
for x in (-19, -7, 7, 19):
    b.strut("WoodDark", (x, yf - 0.6, F + 10.5), (x, yf - 0.5 - aw_out + 0.4, aw_z1 - 0.2), 0.4)
# wall lanterns by the door
for sx in (-1, 1):
    x = sx * 6.6
    b.box("MetalDark", (x, yf - 0.9, F + 9.0), (0.4, 0.8, 0.4))
    b.box("MetalDark", (x, yf - 1.4, F + 8.6), (1.0, 1.0, 0.2))
    b.box("Lamp", (x, yf - 1.4, F + 7.9), (0.7, 0.7, 1.2))
    b.box("MetalDark", (x, yf - 1.4, F + 7.2), (1.0, 1.0, 0.2))
# stove pipe
b.cyl("MetalDark", (13, 9, zr - 2), 0.8, 9, 10)
b.cyl("MetalDark", (13, 9, zr + 2.8), 1.3, 0.5, 10, 0.4)

# ---- interior ----
# ceiling beams
for y in (-10, -3, 4, 11):
    b.box("WoodDark", (0, y, F + H - 0.6), (W - 2, 0.8, 1.0))
# counter
b.box("WoodMid", (0, 8, F + 2.2), (20, 3, 4.4))
b.box("WoodLight", (0, 7.9, F + 4.6), (21, 3.8, 0.5))
for x in range(-9, 10, 3):
    b.box("WoodDark", (x, 6.45, F + 2.2), (0.3, 0.2, 4.0))
b.box("MetalDark", (-6, 8.2, F + 5.4), (2.4, 2.0, 1.2))     # cash register
b.box("Glass", (-6, 7.5, F + 6.3), (2.0, 0.2, 1.0))
b.box("Red", (4, 8.0, F + 5.2), (2.6, 1.6, 0.8))           # tackle box
b.box("Yellow", (4, 8.0, F + 5.65), (2.7, 1.7, 0.15))

# back-wall shelving with goods
ITEMS = ("Orange", "AwningBlue", "Red", "Green", "Yellow", "White")
for x0 in (-15, 0, 15):
    for sx in (-1, 1):
        b.box("WoodDark", (x0 + sx * 5.5, yb - 1.6, F + 6.5), (0.5, 2.4, 13))
    for zz in (F + 1.0, F + 4.6, F + 8.2, F + 11.8):
        b.box("WoodLight", (x0, yb - 1.6, zz), (11.5, 2.4, 0.35))
        if zz < F + 11:
            x = x0 - 4.6
            while x < x0 + 4.4:
                w = random.choice((1.0, 1.4, 1.8))
                h = random.choice((1.2, 1.8, 2.4))
                if random.random() < 0.35:
                    b.cyl(random.choice(ITEMS), (x + 0.5, yb - 1.8, zz + 0.18 + h / 2), 0.5, h, 8)
                else:
                    b.box(random.choice(ITEMS), (x + w / 2, yb - 1.8, zz + 0.18 + h / 2), (w, 1.6, h))
                x += w + 0.35

# rod rack on the left wall (-X)
rx = -hw + 1.6
b.box("WoodDark", (rx, -2, F + 0.6), (2.0, 18, 1.2))
b.box("WoodDark", (rx - 0.6, -2, F + 9.0), (0.8, 18, 0.6))
RODS = ("Red", "AwningBlue", "Yellow", "Green", "Orange", "MetalDark", "White", "Red")
for i, y in enumerate(range(-10, 7, 2)):
    g = RODS[i % len(RODS)]
    base = Vector((rx + 0.2, y, F + 1.2))
    tip = Vector((rx - 0.5, y, F + 13.5))
    b.pipe(g, base, tip, 0.14, 6)
    b.pipe("WoodLight", base, base + (tip - base) * 0.18, 0.24, 6)      # cork grip
    b.cyl("MetalGrey", base + (tip - base) * 0.22 + Vector((0.45, 0, 0)), 0.5, 0.4, 10,
          rot=Matrix.Rotation(math.radians(90), 4, 'Y'))                  # reel

# right wall (+X): rods on pegs and a trophy fish
wx = hw - 1.2
for k, zz in enumerate((F + 5, F + 8, F + 11)):
    for y in (-8, 4):
        b.box("WoodDark", (wx + 0.3, y, zz), (0.6, 0.4, 0.4))
    b.pipe(RODS[k + 2], (wx - 0.1, -10, zz + 0.35), (wx - 0.1, 7, zz + 0.35), 0.14, 6)
b.box("WoodDark", (wx + 0.4, -1, F + 14), (0.4, 7, 3.6))
b.box("Fish", (wx - 0.1, -1.6, F + 14), (0.6, 4.0, 1.6), Matrix.Rotation(math.radians(8), 4, 'X'))
b.box("Fish", (wx - 0.1, 1.0, F + 14.2), (0.4, 1.4, 2.2), Matrix.Rotation(math.radians(30), 4, 'X'))  # tail
b.box("Black", (wx - 0.45, -3.2, F + 14.3), (0.1, 0.4, 0.4))                                       # eye

# barrel with rods by the door
bc = Vector((-17, -11, F))
b.cyl("WoodMid", bc + Vector((0, 0, 2.2)), 1.6, 4.4, 12)
for zz in (0.8, 3.6):
    b.cyl("MetalDark", bc + Vector((0, 0, zz)), 1.65, 0.3, 12)
for i in range(5):
    t = i / 5 * math.tau
    p = bc + Vector((math.cos(t) * 0.8, math.sin(t) * 0.8, 3.0))
    b.pipe(RODS[i], p, p + Vector((math.cos(t) * 1.5, math.sin(t) * 1.5, 9)), 0.13, 6)

# pendant lamps
for x in (-12, 0, 12):
    b.pipe("MetalDark", (x, 0, F + H - 1.2), (x, 0, F + H - 4.0), 0.06, 4)
    b.cyl("MetalDark", (x, 0, F + H - 4.4), 1.6, 1.0, 10, 0.4)
    b.box("Lamp", (x, 0, F + H - 5.0), (0.8, 0.8, 0.6))

SHOP_TRIS = finish(b, COL)
