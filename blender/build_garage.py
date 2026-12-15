# Vehicle_Garage: steel hangar 64 x 56 studs, big door on the -Y front. Run after fav_lib.
import math
from mathutils import Matrix, Vector

b = B("Vehicle_Garage", GARAGE_ORIGIN)
W, D, H = 64, 56, 26
F = 1.0
hw, hd = W / 2, D / 2
yf, yb = -hd + 0.5, hd - 0.5
DW, DH = 36, 24          # door opening
wz = F + H / 2

# ---- slab and floor markings ----
b.box("Concrete", (0, 0, 0.5), (W + 2, D + 2, 1))
b.box("Concrete", (0, -hd - 4, 0.3), (DW + 6, 8, 0.6))           # apron
b.box("ConcreteDark", (0, 0, F + 0.04), (W - 2, D - 2, 0.08))
for i in range(18):                                               # hazard strip at the threshold
    b.box("Yellow" if i % 2 == 0 else "Black", (-DW / 2 + DW / 18 * (i + 0.5), yf + 1.5, F + 0.1), (DW / 18, 2.0, 0.06))
for y in (-18, -10):                                              # lane arrows toward the turntable
    b.prism_xy("Yellow", [(-2, y - 5), (2, y - 5), (2, y - 1), (4, y - 1), (0, y + 2), (-4, y - 1), (-2, y - 1)], F + 0.08, 0.06)

# ---- walls ----
b.box("MetalPurple", (0, yb, wz), (W, 1, H))
for sx in (-1, 1):
    b.box("MetalPurple", (sx * (hw - 0.5), 0, wz), (1, D, H))
    b.box("MetalPurple", (sx * (DW / 2 + (hw - DW / 2) / 2), yf, wz), (hw - DW / 2, 1, H))
b.box("MetalPurple", (0, yf, F + DH + (H - DH) / 2), (DW, 1, H - DH))
# corrugation ribs
for x in range(-30, 31, 2):
    b.box("MetalDark", (x, hd + 0.15, wz), (0.5, 0.3, H))
for y in range(-26, 27, 2):
    for sx in (-1, 1):
        b.box("MetalDark", (sx * (hw + 0.15), y, wz), (0.3, 0.5, H))
for x in list(range(-30, -DW // 2, 2)) + list(range(DW // 2 + 2, 31, 2)):
    b.box("MetalDark", (x, -hd - 0.15, wz), (0.5, 0.3, H))
# concrete plinth, orange columns and top band
b.box("Concrete", (0, hd + 0.3, F + 1.5), (W + 0.6, 0.8, 3))
for sx in (-1, 1):
    b.box("Concrete", (sx * (hw + 0.3), 0, F + 1.5), (0.8, D + 0.6, 3))
    b.box("Concrete", (sx * (DW / 2 + (hw - DW / 2) / 2), -hd - 0.3, F + 1.5), (hw - DW / 2, 0.8, 3))
for x in (-hw, -DW / 2 - 1.2, DW / 2 + 1.2, hw):
    b.box("Orange", (x, -hd - 0.4, wz + 0.5), (2.4, 2.0, H + 1))
for x in (-hw, -hw / 3, hw / 3, hw):
    b.box("Orange", (x, hd + 0.4, wz + 0.5), (2.4, 2.0, H + 1))
for y in (-hd / 3, hd / 3):
    for sx in (-1, 1):
        b.box("Orange", (sx * (hw + 0.4), y, wz + 0.5), (2.0, 2.4, H + 1))
for (c, s) in (((0, -hd - 0.3, F + H + 0.6), (W + 1.5, 1.6, 1.2)), ((0, hd + 0.3, F + H + 0.6), (W + 1.5, 1.6, 1.2)),
               ((-hw - 0.3, 0, F + H + 0.6), (1.6, D + 1.5, 1.2)), ((hw + 0.3, 0, F + H + 0.6), (1.6, D + 1.5, 1.2))):
    b.box("Orange", c, s)
# hazard stripes on the door jambs
for sx in (-1, 1):
    for k in range(12):
        b.box("Yellow" if k % 2 == 0 else "Black", (sx * (DW / 2 - 0.2), -hd - 1.45, F + 1 + k * 2), (1.0, 0.2, 2.0))

# ---- roller shutter, half open ----
b.cyl("MetalGrey", (0, yf - 0.4, F + DH + 0.6), 1.6, DW + 1, 14, rot=Matrix.Rotation(math.radians(90), 4, 'Y'))
for k in range(7):
    z = F + DH - 0.7 - k * 1.0
    b.box("MetalGrey", (0, yf - 0.1, z), (DW, 0.3, 0.9))
    b.box("MetalDark", (0, yf - 0.2, z - 0.48), (DW, 0.3, 0.1))
b.box("MetalDark", (0, yf - 0.1, F + DH - 7.5), (DW, 0.5, 0.5))

# ---- low gable roof (ridge along Y) with skylights ----
a = math.radians(14)
rise = hw * math.tan(a)
zr = F + H + 1.2 + rise
half = hw + 2.0
L = D + 3
for sx in (-1, 1):
    rot = Matrix.Rotation(sx * a, 4, 'Y')
    cx = sx * half / 2
    cz = zr - (half / 2) * math.tan(a)
    b.box("MetalDark", (cx, 0, cz + 0.4), (half / math.cos(a), L, 0.8), rot)
    for y in range(-24, 25, 12):
        b.box("Glass", (sx * 8, y, zr - 8 * math.tan(a) + 0.85), (6 / math.cos(a), 8, 0.2), rot)
    for y in range(-int(L / 2) + 1, int(L / 2), 3):
        b.box("MetalGrey", (cx, y, cz + 0.85), (half / math.cos(a), 0.3, 0.2), rot)
b.box("Orange", (0, 0, zr + 0.9), (1.6, L + 0.2, 0.8))
for y in (yf, yb):
    b.prism_xz("MetalPurple", [(-hw, F + H), (hw, F + H), (0, zr - 0.3)], y, 1)

# the front sign is the separate Sign_Garage asset (build_signs.py)

# ---- wall lamps ----
for x in (-DW / 2 - 4, DW / 2 + 4):
    b.box("MetalDark", (x, yf - 1.3, F + 18), (2.4, 1.6, 0.6))
    b.box("Lamp", (x, yf - 1.6, F + 17.5), (1.8, 1.2, 0.3))

# ---- interior: trusses ----
for y in (-20, -7, 7, 20):
    zb = F + H - 0.5
    b.box("MetalDark", (0, y, zb), (W - 2, 0.6, 0.6))
    pts = []
    for i in range(9):
        x = -hw + 1 + (W - 2) * i / 8
        pts.append((x, F + H + rise - abs(x) * math.tan(a) + 0.3))
    for i in range(8):
        (x0, z0), (x1, z1) = pts[i], pts[i + 1]
        b.strut("MetalDark", (x0, y, z0), (x1, y, z1), 0.5)
        b.strut("MetalDark", (x1, y, zb), (x1, y, z1), 0.35)
        b.strut("MetalDark", (x0, y, zb) if i < 4 else (x1, y, zb), (x1, y, z1) if i < 4 else (x0, y, z0), 0.3)
# spotlights hung on the middle trusses, aimed at the turntable
for (x, y) in ((-10, -7), (10, -7), (0, 20)):
    p = Vector((x, y, F + H - 1.4))
    t = Vector((0, 6, F))
    d = (t - p).normalized()
    b.strut("MetalDark", (x, y, F + H - 0.5), p, 0.25)
    b.cyl("MetalDark", p + d * 0.6, 1.0, 1.8, 10, 0.7, rot_to(d))
    b.cyl("Lamp", p + d * 1.5, 0.75, 0.15, 10, rot=rot_to(d))

# ---- display: turntable + side pads ----
tc = (0, 6)
b.cyl("MetalDark", (tc[0], tc[1], F + 0.6), 11.5, 1.2, 32)
b.cyl("Yellow", (tc[0], tc[1], F + 1.1), 11.8, 0.3, 32)   # top 1.25: clears the dark disc top (1.2), no coplanar faces
b.cyl("MetalGrey", (tc[0], tc[1], F + 1.25), 10.6, 0.1, 32)
for k in range(8):
    t = k / 8 * math.tau
    b.box("MetalDark", (tc[0] + math.cos(t) * 7, tc[1] + math.sin(t) * 7, F + 1.32), (2.4, 0.4, 0.06),
          Matrix.Rotation(t, 4, 'Z'))
for sx in (-1, 1):
    px = sx * 19.5   # keeps the left pad clear of the workbench and tool chest
    b.box("MetalGrey", (px, 10, F + 0.35), (13, 18, 0.7))
    for (c, s) in (((px, 1, F + 0.75), (13.4, 0.5, 0.15)), ((px, 19, F + 0.75), (13.4, 0.5, 0.15)),
                   ((px - 6.6, 10, F + 0.75), (0.5, 18, 0.15)), ((px + 6.6, 10, F + 0.75), (0.5, 18, 0.15))):
        b.box("Yellow", c, s)

# ---- workshop corner (back left) ----
b.box("MetalDark", (-hw + 1.2, 18, F + 9), (0.4, 12, 7))                 # tool board
for k, g in enumerate(("Orange", "Red", "MetalGrey", "Orange", "Red", "MetalGrey")):
    b.box(g, (-hw + 1.5, 13.5 + k * 1.8, F + 9 + (k % 2) * 1.2), (0.3, 0.4, 3.2 - (k % 3) * 0.6))
b.box("WoodMid", (-hw + 3, 18, F + 3.6), (4, 12, 0.6))                    # workbench top
for y in (12.6, 23.4):
    b.box("MetalDark", (-hw + 3, y, F + 1.6), (3.6, 0.6, 3.2))
b.box("Red", (-hw + 3, 5, F + 2.6), (3.6, 4, 5.2))                        # tool chest
for k in range(4):
    b.box("MetalGrey", (-hw + 4.85, 5, F + 1 + k * 1.2), (0.1, 3.2, 0.12))
for k in range(4):                                                         # tyre stacks
    for j, y in enumerate((-12, -16)):
        b.cyl("Rubber", (hw - 4, y, F + 0.75 + k * 1.5), 2.0, 1.4, 14)
        b.cyl("MetalGrey", (hw - 4, y, F + 0.75 + k * 1.5), 1.0, 1.45, 10)

GARAGE_TRIS = finish(b, COL)
