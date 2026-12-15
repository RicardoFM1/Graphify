# Oil facility pieces (each its own asset prefix). Run after fav_lib. Origins come from OIL_ORIGINS.
import math
from mathutils import Matrix, Vector

RX90 = Matrix.Rotation(math.radians(90), 4, 'X')
RY90 = Matrix.Rotation(math.radians(90), 4, 'Y')
tris = {}

# ============ Oil_Tank: storage tank with helical stair ============
b = B("Oil_Tank", OIL_ORIGINS["Oil_Tank"])
R, H = 10, 16
b.cyl("Concrete", (0, 0, 0.4), R + 1.5, 0.8, 24)
b.cyl("White", (0, 0, 0.8 + H / 2), R, H, 24)
for z in (3.5, 9.5, 15.5):
    b.cyl("MetalDark", (0, 0, 0.8 + z), R + 0.08, 0.35, 24)
b.cyl("Orange", (0, 0, 0.8 + 6.5), R + 0.1, 2.2, 24)
b.cyl("MetalGrey", (0, 0, 0.8 + H + 1.3), R + 0.3, 2.6, 24, 1.2)      # cone roof
b.cyl("MetalDark", (0, 0, 0.8 + H + 2.8), 1.2, 0.8, 10)               # vent
b.text("Red", "OIL", (0, -R - 0.25, 0.8 + 11.8), 3.6, depth=0.5)
# helical stair: 270 degrees, steps tangent to the wall
steps = 40
for i in range(steps):
    t = math.radians(-100 + 270 * i / steps)
    z = 0.8 + 0.6 + (H - 0.6) * i / steps
    rr = R + 1.3
    p = Vector((math.cos(t) * rr, math.sin(t) * rr, z))
    b.box("MetalGrey", p, (2.4, 1.3, 0.25), Matrix.Rotation(t, 4, 'Z'))
    if i % 4 == 0:
        q = Vector((math.cos(t) * (R + 2.6), math.sin(t) * (R + 2.6), z))
        b.strut("Yellow", q, q + Vector((0, 0, 3.2)), 0.2)
for i in range(0, steps - 4, 4):
    t0 = math.radians(-100 + 270 * i / steps)
    t1 = math.radians(-100 + 270 * (i + 4) / steps)
    z0 = 0.8 + 0.6 + (H - 0.6) * i / steps + 3.2
    z1 = 0.8 + 0.6 + (H - 0.6) * (i + 4) / steps + 3.2
    rr = R + 2.6
    b.strut("Yellow", (math.cos(t0) * rr, math.sin(t0) * rr, z0), (math.cos(t1) * rr, math.sin(t1) * rr, z1), 0.18)
# roof railing
for k in range(16):
    t0, t1 = k / 16 * math.tau, (k + 1) / 16 * math.tau
    r2 = R - 0.4
    zt = 0.8 + H + 0.2
    b.strut("Yellow", (math.cos(t0) * r2, math.sin(t0) * r2, zt), (math.cos(t0) * r2, math.sin(t0) * r2, zt + 2.6), 0.18)
    b.strut("Yellow", (math.cos(t0) * r2, math.sin(t0) * r2, zt + 2.6), (math.cos(t1) * r2, math.sin(t1) * r2, zt + 2.6), 0.16)
b.pipe("MetalGrey", (0, -R + 0.2, 2.2), (0, -R - 3, 2.2), 0.7)
b.cyl("Red", (0, -R - 1.6, 2.2), 1.0, 0.3, 10, rot=RX90)               # valve wheel
tris["Oil_Tank"] = finish(b, COL)

# ============ Oil_Pump: pump jack ============
b = B("Oil_Pump", OIL_ORIGINS["Oil_Pump"])
b.box("Concrete", (0, 0, 0.4), (18, 6, 0.8))
b.box("MetalDark", (0, 0, 1.1), (16, 3.2, 0.6))
piv = Vector((0, 0, 10.2))
for sx in (-1, 1):
    for sy in (-1, 1):
        b.strut("Orange", (sx * 3.2, sy * 1.4, 1.4), piv + Vector((0, sy * 0.4, 0)), 0.5)
b.box("MetalDark", piv, (1.2, 1.6, 1.0))
tilt = Matrix.Rotation(math.radians(-6), 4, 'Y')
b.box("Orange", piv + Vector((0, 0, 0.8)), (15, 0.9, 1.3), tilt)
# horse head at +X
hx = 7.2
head = [(hx - 0.8, 12.6), (hx + 1.6, 12.2), (hx + 2.6, 10.8), (hx + 2.9, 9.0), (hx + 2.6, 7.4), (hx + 1.6, 6.6), (hx + 0.8, 7.6), (hx + 0.2, 9.6)]
b.prism_xz("Orange", head, 0, 1.4)
b.pipe("MetalDark", (hx + 2.7, 0, 8.0), (hx + 2.7, 0, 2.6), 0.08, 4)
b.box("MetalDark", (hx + 2.7, 0, 2.6), (0.8, 0.4, 0.3))
b.cyl("MetalGrey", (hx + 2.7, 0, 1.8), 0.6, 1.4, 10)
b.cyl("Red", (hx + 2.7, 0, 1.3), 0.9, 0.4, 10)
b.cyl("Red", (hx + 2.7, -1.0, 1.9), 0.6, 0.15, 10, rot=RX90)
# crank, counterweights, gearbox, motor at -X
cr = Vector((-5.4, 0, 3.6))
b.box("MetalGrey", cr + Vector((0.4, 0, -1.0)), (3.0, 2.2, 2.4))
for sy in (-1.5, 1.5):
    b.box("MetalDark", cr + Vector((-1.2, sy, 0.6)), (3.6, 0.5, 1.2), Matrix.Rotation(math.radians(35), 4, 'Y'))
    b.cyl("MetalDark", cr + Vector((-2.4, sy, 1.4)), 1.6, 0.6, 12, rot=RX90)
    b.strut("Orange", cr + Vector((-2.2, sy, 1.6)), Vector((-6.6, sy * 0.6, 10.8)), 0.3)
b.box("Green", (-7.2, 0, 2.3), (2.0, 2.0, 1.8))
b.box("Yellow", (-6.2, 1.25, 2.6), (3.0, 0.3, 2.0))
b.box("MetalDark", (-7.6, 0, 9.6), (2.0, 1.2, 1.6))                   # beam tail
tris["Oil_Pump"] = finish(b, COL)

# ============ Oil_Derrick: land rig with flare ============
b = B("Oil_Derrick", OIL_ORIGINS["Oil_Derrick"])
P = 22
DZ = 5.0
for sx in (-1, 1):
    for sy in (-1, 1):
        b.box("Concrete", (sx * 9, sy * 9, 0.6), (3, 3, 1.2))
        b.box("WoodDark", (sx * 9, sy * 9, DZ / 2), (1.6, 1.6, DZ))
for k in range(12):
    b.box("Plank" if k % 2 else "WoodLight", (0, -P / 2 + P / 12 * (k + 0.5), DZ + 0.25), (P, P / 12 - 0.15, 0.5))
for sx in (-1, 1):
    b.box("WoodDark", (sx * (P / 2 - 0.4), 0, DZ - 0.5), (0.8, P, 1.0))
    b.box("WoodDark", (0, sx * (P / 2 - 0.4), DZ - 0.5), (P, 0.8, 1.0))
# stairs from the ground on -Y
for k in range(9):
    b.box("WoodLight", (-6, -P / 2 - 1 - k * 1.0, DZ - 0.5 - k * 0.55), (4, 1.0, 0.3))
b.strut("WoodDark", (-8.1, -P / 2, DZ), (-8.1, -P / 2 - 9.5, 0.3), 0.4)
b.strut("WoodDark", (-3.9, -P / 2, DZ), (-3.9, -P / 2 - 9.5, 0.3), 0.4)
# deck railing
for (a, c) in (((-P / 2, -P / 2), (-8.5, -P / 2)), ((-3.5, -P / 2), (P / 2, -P / 2)), ((P / 2, -P / 2), (P / 2, P / 2)),
               ((P / 2, P / 2), (-P / 2, P / 2)), ((-P / 2, P / 2), (-P / 2, -P / 2))):
    a, c = Vector((*a, DZ + 0.5)), Vector((*c, DZ + 0.5))
    n = max(1, int((c - a).length / 3))
    for i in range(n + 1):
        p = a.lerp(c, i / n)
        b.strut("Yellow", p, p + Vector((0, 0, 2.6)), 0.25)
    b.strut("Yellow", a + Vector((0, 0, 2.6)), c + Vector((0, 0, 2.6)), 0.22)
# drawworks shed
b.box("MetalPurple", (6, 6, DZ + 3.5), (7, 6, 6))
b.box("RoofTeal", (6, 6, DZ + 6.7), (7.6, 6.6, 0.5))
b.box("Glass", (2.45, 6, DZ + 4.2), (0.1, 3.0, 1.6))
b.box("Lamp", (2.5, 3.2, DZ + 5.6), (0.5, 0.5, 0.5))
# tower
z0, z1, n = DZ + 0.5, DZ + 44, 7
def cnr(i, z):
    t = (z - z0) / (z1 - z0)
    h = 6.5 + (1.8 - 6.5) * t
    sx, sy = ((-1, -1), (1, -1), (1, 1), (-1, 1))[i]
    return Vector((sx * h, sy * h, z))
for s in range(n):
    za = z0 + (z1 - z0) * s / n
    zb = z0 + (z1 - z0) * (s + 1) / n
    for i in range(4):
        j = (i + 1) % 4
        b.strut("WoodDark", cnr(i, za), cnr(i, zb), 0.7)
        b.strut("WoodMid", cnr(i, zb), cnr(j, zb), 0.45)
        b.strut("WoodMid", cnr(i, za), cnr(j, zb), 0.3)
        b.strut("WoodMid", cnr(j, za), cnr(i, zb), 0.3)
    if s in (2, 4):
        b.box("WoodLight", (0, 0, zb + 0.2), (cnr(0, zb).x * -2 + 1.2, cnr(0, zb).x * -2 + 1.2, 0.3))
        for i in range(4):
            b.box("Lamp", cnr(i, zb) + Vector((0, 0, 0.8)), (0.6, 0.6, 0.6))
b.box("Orange", (0, 0, z1 + 0.8), (5, 5, 1.6))                          # crown block
b.cyl("MetalDark", (0, 0, z1 + 2.2), 1.6, 0.5, 14, rot=RY90)            # sheave
b.pipe("MetalDark", (0, 0, z1 + 0.8), (0, 0, DZ + 6), 0.18)             # drill line
b.box("Yellow", (0, 0, DZ + 10), (1.6, 1.6, 2.2))                        # travelling block
b.pipe("MetalGrey", (2.4, 2.4, z1 + 1.6), (2.4, 2.4, z1 + 6.0), 0.5)     # flare stack
b.cyl("MetalDark", (2.4, 2.4, z1 + 6.1), 0.75, 0.4, 10)
b.cyl("Flame", (2.4, 2.4, z1 + 7.6), 1.1, 2.8, 7, 0.1)                   # stylized flame (Studio adds Fire)
b.cyl("SignNeon", (2.4, 2.4, z1 + 7.0), 0.6, 1.6, 7, 0.05)
b.box("Lamp", (0, 0, z1 + 2.9), (0.7, 0.7, 0.7))
tris["Oil_Derrick"] = finish(b, COL)

# ============ Industrial_Crane: crawler crane ============
b = B("Industrial_Crane", OIL_ORIGINS["Industrial_Crane"])
for sy in (-4.2, 4.2):
    b.box("Rubber", (0, sy, 1.6), (16, 2.6, 3.2))
    for k in range(6):
        b.cyl("MetalDark", (-6.2 + k * 2.5, sy + (1.4 if sy > 0 else -1.4), 1.6), 1.0, 0.3, 10, rot=RX90)
b.box("MetalDark", (0, 0, 2.4), (5, 6, 1.6))
b.cyl("MetalDark", (0, 0, 3.6), 3.6, 0.8, 16)
b.box("Orange", (-1.5, 0, 6.0), (11, 6.4, 4.2))                          # house
b.box("Orange", (-7.6, 0, 5.6), (3.2, 6.8, 3.6))                         # counterweight
b.box("MetalDark", (-7.6, 0, 5.6), (3.3, 6.9, 0.4))
b.box("Orange", (3.4, -3.6, 6.4), (3.6, 2.4, 5.0))                       # cab
b.box("Glass", (5.25, -3.6, 7.2), (0.1, 2.0, 2.4))
b.box("Glass", (3.4, -4.85, 7.2), (2.8, 0.1, 2.4))
b.box("Yellow", (-1.5, 3.25, 6.6), (9, 0.1, 0.5))
# lattice boom: 4 chords from the foot, 60 degrees up toward +X
foot = Vector((3.2, 0, 6.5))
dirv = Vector((math.cos(math.radians(58)), 0, math.sin(math.radians(58))))
L = 46
tip = foot + dirv * L
up = Vector((-dirv.z, 0, dirv.x))
side = Vector((0, 1, 0))
def chord(u, v, t):
    w = 1.4 * (1 - 0.45 * t)
    return foot + dirv * (L * t) + up * (u * w) + side * (v * w)
corners = ((1, 1), (1, -1), (-1, -1), (-1, 1))
segs = 12
for k in range(segs):
    t0, t1 = k / segs, (k + 1) / segs
    for i, (u, v) in enumerate(corners):
        u2, v2 = corners[(i + 1) % 4]
        b.strut("Orange", chord(u, v, t0), chord(u, v, t1), 0.35)
        b.strut("Orange", chord(u, v, t0), chord(u2, v2, t1), 0.18)
b.box("Orange", tip + dirv * 0.6, (2.0, 2.4, 2.0))
b.cyl("MetalDark", tip + dirv * 1.2, 1.1, 2.6, 12, rot=RX90)
# mast + pendant line
mast = foot + Vector((-4, 0, 8))
b.strut("Orange", foot + Vector((-2.5, 1.2, 0)), mast, 0.5)
b.strut("Orange", foot + Vector((-2.5, -1.2, 0)), mast, 0.5)
b.strut("MetalDark", mast, tip, 0.12)
b.strut("MetalDark", mast, Vector((-7.6, 0, 7.4)), 0.12)
# hook
hk = Vector((tip.x + 1.0, 0, 14))
b.strut("MetalDark", tip + dirv * 1.2, hk + Vector((0, 0, 1.6)), 0.1)
b.box("Yellow", hk + Vector((0, 0, 0.8)), (1.6, 1.2, 1.8))
b.cyl("MetalDark", hk + Vector((0, 0, -0.6)), 0.7, 0.4, 10, rot=RX90)
b.box("Lamp", tip + dirv * 2.0 + Vector((0, 0, 1.0)), (0.5, 0.5, 0.5))
tris["Industrial_Crane"] = finish(b, COL)

# ============ Oil_ControlRoom: site cabin ============
b = B("Oil_ControlRoom", OIL_ORIGINS["Oil_ControlRoom"])
b.box("Concrete", (0, 0, 0.5), (18, 12, 1))
b.box("White", (0, 0, 5), (16, 10, 8))
b.box("MetalGrey", (0, 0, 9.3), (17, 11, 0.6))
for x in range(-7, 8, 2):
    b.box("MetalGrey", (x, -5.1, 5), (0.3, 0.3, 8))
for x in (-5, -1.5):
    b.box("Glass", (x, -5.15, 5.6), (2.6, 0.1, 2.2))
    b.box("MetalDark", (x, -5.3, 4.4), (3.0, 0.5, 0.25))
b.box("MetalDark", (4.5, -5.15, 4.0), (2.4, 0.1, 5.8))                  # door
b.box("Lamp", (4.5, -5.6, 7.4), (0.8, 0.5, 0.4))
for k in range(3):
    b.box("Concrete", (4.5, -6.3 - k * 1.0, 0.75 - k * 0.25), (3.2, 1.0, 0.5))
b.box("Orange", (0, -5.3, 8.3), (16.2, 0.4, 0.8))
b.box("MetalGrey", (-4, 2, 10.4), (3, 2.4, 1.6))                         # AC unit
b.cyl("MetalDark", (-4, 2, 11.25), 0.9, 0.1, 10)
b.strut("MetalGrey", (5, 3, 9.6), (5, 3, 15), 0.15)
b.box("Red", (5, 3, 15.2), (0.4, 0.4, 0.4))
b.text("SignNeon", "CONTROL", (-3.2, -5.6, 8.3), 0.7, depth=0.2)
tris["Oil_ControlRoom"] = finish(b, COL)

OIL_TRIS = tris
