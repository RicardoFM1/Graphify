# Prop library. Run after fav_lib with COL set. Each prop is its own asset, laid out on a grid
# starting at x=700 (clear of the buildings). Ground z=0, fronts face -Y, 1 unit = 1 stud.
import math, random
from mathutils import Matrix, Vector

RX90 = Matrix.Rotation(math.radians(90), 4, 'X')
RY90 = Matrix.Rotation(math.radians(90), 4, 'Y')
ORDER = []
TRIS = {}
_slot = [0]


def prop(name):
    i = _slot[0]
    _slot[0] += 1
    ORDER.append(name)
    return B(name, (700 + (i % 8) * 45, (i // 8) * 50, 0))


def done(b):
    TRIS[b.name] = finish(b, COL, bevel=0.05)


# ---------------- nature ----------------
def pine(name, h, seed):
    b = prop(name)
    rnd = random.Random(seed)
    b.cyl("WoodDark", (0, 0, h * 0.18), h * 0.035, h * 0.36, 7, h * 0.022)
    tiers = 5
    for k in range(tiers):
        t = k / tiers
        r = h * (0.28 - 0.19 * t) * rnd.uniform(0.92, 1.08)
        th = h * 0.27
        z = h * (0.18 + 0.15 * k) + th / 2
        c = (rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), z)
        b.cone_j("PineDark" if k % 2 == 0 else "PineLight", c, r, r * 0.15, th, 10, 0.2, seed + k)
        # drooping skirt under each tier gives the branches some thickness
        b.cone_j("PineDark", (c[0], c[1], z - th * 0.45), r * 1.02, r * 0.85, th * 0.12, 10, 0.12, seed + 50 + k)
    b.cone_j("PineLight", (0, 0, h * 0.97), h * 0.05, 0.0, h * 0.1, 6, 0.0, seed)
    done(b)


def leafy(name, seed, h=13):
    b = prop(name)
    rnd = random.Random(seed)
    lean = Vector((rnd.uniform(-0.8, 0.8), rnd.uniform(-0.8, 0.8), 0))
    mid = Vector((0, 0, h * 0.35)) + lean * 0.5
    top = Vector((0, 0, h * 0.55)) + lean
    b.strut("WoodDark", (0, 0, 0), mid, 0.9)
    b.strut("WoodDark", mid, top, 0.7)
    b.strut("WoodDark", mid, mid + Vector((1.8, 0.6, 1.8)), 0.4)
    for k, (dx, dy, dz, r) in enumerate(((0, 0, 0.72, 0.30), (0.22, 0.1, 0.62, 0.22), (-0.2, -0.12, 0.6, 0.23),
                                         (0.05, 0.2, 0.86, 0.2))):
        b.ico("Leaf" if k % 2 == 0 else "LeafLight", top + Vector((dx * h, dy * h, (dz - 0.55) * h)), r * h,
              (1, 1, 0.85), 0.2, seed + k)
    done(b)


def bush(name, seed, flowers=False):
    b = prop(name)
    rnd = random.Random(seed)
    for k in range(4):
        a = k / 4 * math.tau + rnd.uniform(0, 1)
        r = rnd.uniform(1.4, 2.1)
        b.ico("Leaf" if k % 2 else "LeafLight", (math.cos(a) * 1.3, math.sin(a) * 1.3, r * 0.7), r, (1, 1, 0.8), 0.22,
              seed + k, floor=0)
    b.ico("Leaf", (0, 0, 2.0), 1.9, (1, 1, 0.85), 0.2, seed + 9, floor=0)
    if flowers:
        for k in range(9):
            a = rnd.uniform(0, math.tau)
            p = Vector((math.cos(a) * rnd.uniform(1, 2.4), math.sin(a) * rnd.uniform(1, 2.4), rnd.uniform(1.6, 3.2)))
            b.ico(("Red", "Yellow", "White")[k % 3], p, 0.3, jit=0.1, seed=k)
    done(b)


def grass_clump(name):
    b = prop(name)
    rnd = random.Random(5)
    for k in range(9):
        a = k / 9 * math.tau
        h = rnd.uniform(1.4, 2.6)
        lean = rnd.uniform(0.3, 0.9)
        base = Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, 0))
        tip = base + Vector((math.cos(a) * lean, math.sin(a) * lean, h))
        side = Vector((-math.sin(a), math.cos(a), 0)) * 0.22
        bmx = b.bm("GrassBlade")
        vs = [bmx.verts.new(b.o + p) for p in (base - side, base + side, tip)]
        bmx.faces.new(vs)
        vs2 = [bmx.verts.new(b.o + p) for p in (base + side, base - side, tip)]
        bmx.faces.new(vs2)
    done(b)


def rock(name, size, seed, kind="small"):
    b = prop(name)
    rnd = random.Random(seed)
    if kind == "small":
        b.ico("RockTerrain", (0, 0, size * 0.35), size, (1.3, 1.0, 0.75), 0.22, seed, floor=0)
    elif kind == "large":
        b.ico("RockTerrain", (0, 0, size * 0.45), size, (1.25, 1.0, 0.85), 0.2, seed, floor=0)
        b.ico("Stone", (size * 0.7, size * 0.3, size * 0.3), size * 0.6, (1.1, 1, 0.8), 0.22, seed + 1, floor=0)
        b.ico("Leaf", (0, -0.1 * size, size * 1.05), size * 0.45, (1.4, 1.2, 0.25), 0.15, seed + 2)
    else:  # cliff
        for k in range(3):
            r = size * (1 - 0.18 * k)
            b.ico("RockTerrain" if k % 2 == 0 else "Stone",
                  (rnd.uniform(-1, 1) * size * 0.25, rnd.uniform(-1, 1) * size * 0.2, size * (0.5 + 0.85 * k)), r,
                  (1.2, 1.0, 1.0), 0.2, seed + k, floor=0)
    done(b)


def ground_patch(name):
    b = prop(name)
    rnd = random.Random(8)
    pts = [(math.cos(t) * rnd.uniform(4.5, 6.2), math.sin(t) * rnd.uniform(4.5, 6.2)) for t in
           [k / 12 * math.tau for k in range(12)]]
    b.prism_xy("Dirt", pts, 0, 0.18)
    for k in range(6):
        a = rnd.uniform(0, math.tau)
        b.ico("Stone", (math.cos(a) * rnd.uniform(1, 4), math.sin(a) * rnd.uniform(1, 4), 0.2), rnd.uniform(0.3, 0.6),
              (1.3, 1, 0.6), 0.2, k, floor=0.1)
    done(b)


pine("Pine_Tree", 28, 1)
pine("Pine_Tree_B", 36, 11)
pine("Pine_Tree_C", 22, 21)
leafy("Small_Tree", 3)
leafy("Small_Tree_B", 13, 16)
bush("Bush", 4)
bush("Bush_B", 14, flowers=True)
grass_clump("Grass_Clump")
rock("Small_Rock", 1.4, 31)
rock("Small_Rock_B", 1.8, 32)
rock("Large_Rock", 4.5, 41, "large")
rock("Large_Rock_B", 6.0, 42, "large")
rock("Cliff_Rock", 7.0, 51, "cliff")
ground_patch("Ground_Patch")

# ---------------- industrial ----------------
b = prop("Oil_Barrel")
b.cyl("Red", (0, 0, 1.8), 1.3, 3.6, 14)
for z in (0.12, 1.25, 2.4, 3.55):
    b.cyl("MetalDark", (0, 0, z), 1.36, 0.22, 14)
b.cyl("MetalDark", (0, 0, 3.62), 1.15, 0.06, 14)
b.cyl("MetalGrey", (0.6, 0.2, 3.7), 0.22, 0.2, 8)
b.cyl("White", (0, -1.29, 1.8), 0.5, 0.05, 10, rot=RX90)
done(b)

b = prop("Oil_Pipeline")
b.pipe("MetalGrey", (-10, 0, 3), (10, 0, 3), 0.9, 12)
for x in (-9.8, 0, 9.8):
    b.cyl("Orange", (x, 0, 3), 1.25, 0.5, 12, rot=RY90)
for x in (-6, 6):
    b.box("MetalDark", (x, 0, 1.0), (0.5, 0.5, 2.0))
    b.box("MetalDark", (x, 0, 2.1), (0.5, 2.6, 0.4))
    b.box("Concrete", (x, 0, 0.2), (1.4, 3.0, 0.4))
b.pipe("MetalGrey", (0, 0, 3.9), (0, 0, 5.0), 0.25)
b.ring("Red", (0, 0, 5.1), 0.8, 0.12, 10)
done(b)

b = prop("Metal_Container")
L, Wc, Hc = 20, 8, 8.6
b.box("ContainerBlue", (0, 0, Hc / 2 + 0.2), (L - 0.6, Wc - 0.4, Hc - 0.4))
x = -L / 2 + 1.0
while x < L / 2 - 0.8:
    for sy in (-1, 1):
        b.box("ContainerBlue", (x, sy * (Wc / 2 - 0.1), Hc / 2 + 0.2), (0.6, 0.3, Hc - 1.2))
    x += 1.2
for sx in (-1, 1):
    for sy in (-1, 1):
        b.box("MetalDark", (sx * (L / 2 - 0.3), sy * (Wc / 2 - 0.3), Hc / 2), (0.6, 0.6, Hc))
    b.box("MetalDark", (sx * (L / 2 - 0.3), 0, 0.3), (0.6, Wc, 0.6))
    b.box("MetalDark", (sx * (L / 2 - 0.3), 0, Hc - 0.3), (0.6, Wc, 0.6))
for sy in (-1, 1):
    b.box("MetalDark", (0, sy * (Wc / 2 - 0.3), 0.3), (L, 0.6, 0.6))
    b.box("MetalDark", (0, sy * (Wc / 2 - 0.3), Hc - 0.3), (L, 0.6, 0.6))
for y in (-2.4, -0.8, 0.8, 2.4):  # door locking bars on +X
    b.pipe("MetalGrey", (L / 2 + 0.1, y, 0.8), (L / 2 + 0.1, y, Hc - 0.8), 0.12, 6)
    b.box("MetalGrey", (L / 2 + 0.25, y + 0.3, Hc / 2), (0.15, 0.6, 0.25))
b.box("MetalDark", (L / 2, 0, Hc / 2), (0.1, 0.12, Hc - 1.2))
b.text("White", "FAV", (0, -Wc / 2 - 0.25, Hc / 2 + 0.6), 3.0, depth=0.2)
done(b)

b = prop("Industrial_Lamp")
b.box("Concrete", (0, 0, 0.5), (2.2, 2.2, 1.0))
b.cyl("MetalDark", (0, 0, 8.5), 0.45, 15, 8, 0.3)
b.strut("MetalDark", (0, 0, 15.6), (3.6, 0, 16.2), 0.35)
b.strut("MetalDark", (0, 0, 13.6), (2.0, 0, 15.9), 0.2)
b.box("MetalDark", (3.8, 0, 16.2), (2.4, 1.4, 0.6))
b.box("Lamp", (3.8, 0, 15.85), (2.0, 1.1, 0.15))
b.box("Yellow", (0, 0, 2.0), (0.95, 0.95, 0.5))
done(b)

b = prop("Warning_Sign")
b.pipe("MetalGrey", (0, 0.1, 0), (0, 0.1, 6.5), 0.15, 6)
b.prism_xz("Black", [(-2.0, 4.0), (2.0, 4.0), (0, 7.4)], -0.05, 0.12)
b.prism_xz("Yellow", [(-1.7, 4.2), (1.7, 4.2), (0, 7.0)], -0.12, 0.08)
b.text("Black", "!", (0, -0.2, 5.15), 1.8, depth=0.08)
done(b)

# ---------------- wood ----------------
b = prop("Wooden_Crate")
s = 3.6
b.box("WoodLight", (0, 0, s / 2), (s - 0.3, s - 0.3, s - 0.3))
e = 0.4
for (c, sz) in (((0, 0, e / 2), (s, s, e)), ((0, 0, s - e / 2), (s, s, e))):
    for sx in (-1, 1):
        b.box("WoodDark", (sx * (s - e) / 2, 0, c[2]), (e, s, e))
        b.box("WoodDark", (0, sx * (s - e) / 2, c[2]), (s, e, e))
for sx in (-1, 1):
    for sy in (-1, 1):
        b.box("WoodDark", (sx * (s - e) / 2, sy * (s - e) / 2, s / 2), (e, e, s))
for ang, axis, off in ((45, 'Y', (0, -s / 2 + 0.05, s / 2)), (-45, 'Y', (0, s / 2 - 0.05, s / 2)),
                       (45, 'X', (-s / 2 + 0.05, 0, s / 2)), (-45, 'X', (s / 2 - 0.05, 0, s / 2))):
    sz = (s * 1.2, 0.3, 0.45) if axis == 'Y' else (0.3, s * 1.2, 0.45)
    b.box("WoodDark", off, sz, Matrix.Rotation(math.radians(ang), 4, axis))
for k in range(1, 4):  # plank seams on top
    b.box("WoodMid", (0, -s / 2 + k * s / 4, s - 0.12), (s - 0.6, 0.12, 0.1))
done(b)

b = prop("Wooden_Barrel")
b.cyl("WoodMid", (0, 0, 0.7), 1.25, 1.4, 12, 1.5)
b.cyl("WoodMid", (0, 0, 2.1), 1.5, 1.4, 12, 1.25)
for z in (0.25, 1.4, 2.55):
    b.cyl("MetalDark", (0, 0, z), 1.52 if z == 1.4 else 1.32, 0.22, 12)
b.cyl("WoodLight", (0, 0, 2.78), 1.18, 0.06, 12)
for k in range(12):
    a = k / 12 * math.tau
    b.box("WoodDark", (math.cos(a) * 1.49, math.sin(a) * 1.49, 1.4), (0.06, 0.06, 2.2), Matrix.Rotation(a, 4, 'Z'))
done(b)

b = prop("Wooden_Fence")
for sx in (-1, 1):
    b.box("WoodDark", (sx * 3.8, 0, 2.0), (0.7, 0.7, 4.0))
    b.prism_xz("WoodDark", [(sx * 3.8 - 0.35, 4.0), (sx * 3.8 + 0.35, 4.0), (sx * 3.8, 4.6)], 0, 0.7)
for z, tilt in ((1.4, 1.5), (3.0, -1.0)):
    b.box("WoodMid", (0, -0.45, z), (8.2, 0.3, 0.6), Matrix.Rotation(math.radians(tilt), 4, 'Y'))
b.box("WoodLight", (0, -0.4, 2.2), (8.6, 0.25, 0.45), Matrix.Rotation(math.radians(19), 4, 'Y'))
done(b)

b = prop("Wooden_Platform")
for sx in (-1, 1):
    for sy in (-1, 1):
        b.cyl("MetalGrey", (sx * 3.5, sy * 3.5, 0.1), 1.3, 5.0, 12, rot=RY90)
        for x in (-1.8, 1.8):
            b.cyl("MetalDark", (sx * 3.5 + x, sy * 3.5, 0.1), 1.36, 0.25, 12, rot=RY90)
for sx in (-1, 1):
    b.box("WoodDark", (sx * 5.6, 0, 1.4), (0.8, 12, 0.8))
    b.box("WoodDark", (0, sx * 5.6, 1.4), (12, 0.8, 0.8))
for k in range(8):
    b.box("Plank" if k % 2 else "WoodLight", (-5.25 + k * 1.5, 0, 2.0), (1.35, 12, 0.4))
for sx in (-1, 1):
    b.box("MetalDark", (sx * 5.2, -5.2, 2.4), (0.8, 0.4, 0.4))
done(b)

b = prop("Dock_Pillar")
b.cyl("WoodDark", (0, 0, 6), 0.8, 12, 9)
b.cyl("WoodMid", (0, 0, 12.15), 0.95, 0.3, 9)
for z in (8.2, 9.0):
    b.cyl("Rope", (0, 0, z), 0.88, 0.3, 9)
b.ring("Rope", (0, -0.9, 8.6), 0.7, 0.12, 8, axis="X")
done(b)

# ---------------- fishing ----------------
b = prop("Fishing_Buoy")  # z=0 is the waterline
b.cyl("Red", (0, 0, -0.4), 1.6, 1.6, 12, 1.3)
b.cyl("White", (0, 0, 0.7), 1.3, 0.8, 12, 1.0)
b.cyl("Red", (0, 0, 2.1), 1.0, 2.0, 12, 0.35)
b.cyl("MetalDark", (0, 0, 3.2), 0.45, 0.25, 8)
b.box("Lamp", (0, 0, 3.6), (0.5, 0.5, 0.6))
b.ring("MetalDark", (0, 0, 3.15), 0.6, 0.08, 8, axis="X")
done(b)

b = prop("Fishing_Platform")  # floating, deck top at z=2.2
for sx in (-1, 1):
    for sy in (-1, 1):
        b.cyl("Orange", (sx * 5, sy * 3.8, 0.0), 1.2, 5.0, 12, rot=RY90)
for k in range(11):
    b.box("Plank" if k % 2 else "WoodLight", (-7.5 + k * 1.5, 0, 2.0), (1.38, 12, 0.4))
for sx in (-1, 1):
    b.box("WoodDark", (sx * 8.1, 0, 1.5), (0.8, 12.4, 0.8))
for (a, c) in (((-8, 5.8), (8, 5.8)), ((8, 5.8), (8, -1)), ((-8, 5.8), (-8, -1))):
    a, c = Vector((*a, 2.2)), Vector((*c, 2.2))
    n = max(1, int((c - a).length / 2.6))
    for i in range(n + 1):
        p = a.lerp(c, i / n)
        b.box("WoodDark", p + Vector((0, 0, 1.4)), (0.4, 0.4, 2.8))
    b.strut("WoodMid", a + Vector((0, 0, 2.7)), c + Vector((0, 0, 2.7)), 0.35)
b.box("WoodMid", (0, 4.2, 3.6), (6, 1.4, 0.35))           # bench
for x in (-2.6, 2.6):
    b.box("WoodDark", (x, 4.2, 2.9), (0.4, 1.2, 1.2))
for x in (-6, 6):  # rod holders with rods
    b.pipe("MetalGrey", (x, -5.6, 2.2), (x, -5.9, 4.0), 0.18, 6)
    b.pipe("Red" if x < 0 else "AwningBlue", (x, -5.8, 3.0), (x, -9.5, 10.5), 0.1, 6)
b.cyl("AwningBlue", (5.5, 2.8, 3.0), 0.9, 1.6, 10, 1.05)  # bucket
b.box("Red", (-5.2, 3.4, 2.75), (2.2, 1.4, 1.0))           # tackle box
b.box("Yellow", (-5.2, 3.4, 3.3), (2.3, 1.5, 0.12))
done(b)

# Fishing_Sign, Spawn_Sign, Leaderboard_Board and Arena_Gate live in build_signs.py
b = prop("Fishing_Equipment_Display")
for sx in (-1, 1):
    for sy in (-1, 1):
        b.box("WoodDark", (sx * 3.2, sy * 1.0, 3.2), (0.5, 0.5, 6.4))
for z in (1.2, 3.6):
    b.box("WoodLight", (0, 0, z), (6.9, 2.4, 0.3))
b.box("WoodDark", (0, 0, 6.5), (7.4, 2.8, 0.4))
for k, (g, x) in enumerate((("Red", -2.2), ("Yellow", 0), ("AwningBlue", 2.2))):
    b.box(g, (x, 0, 1.9), (1.8, 1.4, 1.1))
    b.box("MetalDark", (x, -0.71, 2.2), (0.6, 0.05, 0.2))
b.cyl("Green", (-1.6, 0, 4.4), 0.6, 1.3, 8)
b.cyl("Orange", (0.4, 0, 4.2), 0.5, 0.9, 8)
b.box("WoodMid", (2.2, 0, 4.3), (1.6, 1.2, 1.1))
for k in range(5):  # hanging net
    b.strut("Rope", (-3.0 + k * 1.5, 1.25, 6.2), (-3.0 + k * 1.5, 1.25, 3.9), 0.06)
for z in (4.4, 5.2, 6.0):
    b.strut("Rope", (-3.0, 1.25, z), (3.0, 1.25, z), 0.06)
b.ring("Red", (3.7, 0, 4.0), 1.0, 0.25, 12, colors=("Red", "White", "White"), axis="X")
done(b)

b = prop("Fishing_Rod_Display")
b.box("WoodDark", (0, 0, 0.4), (6.4, 2.0, 0.8))
b.box("WoodDark", (0, 0.6, 5.2), (6.4, 0.5, 0.5))
for sx in (-1, 1):
    b.box("WoodDark", (sx * 3.0, 0.6, 2.8), (0.5, 0.5, 5.2))
for k, g in enumerate(("Red", "AwningBlue", "Yellow", "Green", "Orange", "White")):
    x = -2.5 + k
    base = Vector((x, -0.2, 0.8))
    tip = Vector((x, 0.9, 11.5))
    b.pipe(g, base, tip, 0.1, 6)
    b.pipe("WoodLight", base, base + (tip - base) * 0.16, 0.18, 6)
    b.cyl("MetalGrey", base + (tip - base) * 0.2 + Vector((0, -0.35, 0)), 0.35, 0.3, 8, rot=RX90)
b.box("White", (2.6, -1.05, 0.5), (0.9, 0.05, 0.5))
done(b)

# ---------------- decor ----------------
b = prop("Traffic_Cone")
b.box("Black", (0, 0, 0.12), (2.0, 2.0, 0.24))
b.cyl("Orange", (0, 0, 1.45), 0.85, 2.4, 12, 0.15)
b.cyl("White", (0, 0, 1.2), 0.63, 0.35, 12, 0.57)
b.cyl("White", (0, 0, 1.9), 0.45, 0.3, 12, 0.4)
done(b)

b = prop("Rope")
for k, (R, z) in enumerate(((1.4, 0.2), (1.1, 0.2), (0.8, 0.2), (1.25, 0.55), (0.95, 0.55))):
    b.ring("Rope", (0, 0, z), R, 0.2, 12)
b.pipe("Rope", (1.3, 0.3, 0.2), (2.6, -0.8, 0.2), 0.2, 6)
done(b)

b = prop("Metal_Chain")
for sx in (-1, 1):
    b.cyl("MetalDark", (sx * 4.5, 0, 1.6), 0.45, 3.2, 10)
    b.cyl("Yellow", (sx * 4.5, 0, 2.5), 0.47, 0.5, 10)
    b.cyl("MetalDark", (sx * 4.5, 0, 3.3), 0.55, 0.2, 10)
n = 16
for i in range(n):
    t = (i + 0.5) / n
    x = -4.2 + 8.4 * t
    z = 2.9 - 1.2 * math.sin(math.pi * t)
    rot = Matrix.Rotation(math.radians(90 if i % 2 else 0), 4, 'X')
    b.box("MetalGrey", (x, 0, z), (0.7, 0.14, 0.32), rot)
done(b)

b = prop("Warning_Light")
b.pipe("MetalGrey", (0, 0, 0), (0, 0, 4.0), 0.15, 6)
b.cyl("MetalDark", (0, 0, 4.15), 0.55, 0.3, 10)
b.cyl("Amber", (0, 0, 4.7), 0.5, 0.8, 10, 0.35)
b.cyl("MetalDark", (0, 0, 5.15), 0.4, 0.12, 10)
b.box("Concrete", (0, 0, 0.2), (1.2, 1.2, 0.4))
done(b)

b = prop("Small_Lantern")
b.box("WoodDark", (0, 0, 2.8), (0.5, 0.5, 5.6))
b.box("WoodDark", (0.9, 0, 5.4), (2.0, 0.35, 0.35))
b.pipe("MetalDark", (1.6, 0, 5.2), (1.6, 0, 4.7), 0.04, 4)
b.box("MetalDark", (1.6, 0, 4.0), (0.9, 0.9, 0.15))
b.box("Lamp", (1.6, 0, 3.55), (0.6, 0.6, 0.8))
for sx in (-1, 1):
    for sy in (-1, 1):
        b.box("MetalDark", (1.6 + sx * 0.4, sy * 0.4, 3.55), (0.1, 0.1, 0.9))
b.box("MetalDark", (1.6, 0, 3.1), (0.9, 0.9, 0.15))
b.cyl("MetalDark", (1.6, 0, 4.3), 0.7, 0.45, 4, 0.1, rot=Matrix.Rotation(math.radians(45), 4, 'Z'))
done(b)

b = prop("Industrial_Flag")
b.box("Concrete", (0, 0, 0.3), (1.6, 1.6, 0.6))
b.pipe("MetalGrey", (0, 0, 0.6), (0, 0, 18), 0.18, 8)
b.ico("Yellow", (0, 0, 18.2), 0.35, jit=0.0)
for k in range(4):
    x0 = 0.2 + k * 1.6
    ang = math.radians(12 if k % 2 == 0 else -12)
    b.box("Orange", (x0 + 0.8, 0, 15.8), (1.65, 0.12, 3.6), Matrix.Rotation(ang, 4, 'Z'))
    b.box("White", (x0 + 0.8, 0, 15.8), (1.66, 0.14, 0.7), Matrix.Rotation(ang, 4, 'Z'))
done(b)

# ---------------- spawn & arena set pieces ----------------
b = prop("Concrete_Barrier")
prof = [(-1.4, 0), (1.4, 0), (1.4, 0.3), (0.6, 1.2), (0.45, 3.2), (-0.45, 3.2), (-0.6, 1.2), (-1.4, 0.3)]
bmx = b.bm("Concrete")
L2 = 4.0
front = [bmx.verts.new(b.o + Vector((-L2, y, z))) for y, z in prof]
back = [bmx.verts.new(b.o + Vector((L2, y, z))) for y, z in prof]
bmx.faces.new(front)
bmx.faces.new(back[::-1])
for i in range(len(prof)):
    j = (i + 1) % len(prof)
    bmx.faces.new((front[i], back[i], back[j], front[j]))
for x in (-2.5, 0, 2.5):
    b.box("Yellow", (x, -0.52, 2.4), (1.2, 0.1, 0.5), Matrix.Rotation(math.radians(-4), 4, 'X'))
done(b)

b = prop("Sandbag_Wall")
rnd = random.Random(77)
for row in range(3):
    for k in range(5 - (row == 2)):
        x = -4.4 + k * 2.2 + (1.1 if row % 2 else 0)
        b.ico("Sand", (x, rnd.uniform(-0.1, 0.1), 0.5 + row * 0.95), 1.15, (1.0, 0.75, 0.48), 0.12, row * 10 + k)
done(b)

PROP_ORDER = ORDER
PROP_TRIS = TRIS
