# Low-poly wooden signs + small flora. Run after fav_lib with COL set. Each asset on its own slot at x>=1200.
# Fronts face -Y; double-sided signs read from both sides.
import math, random
from mathutils import Matrix, Vector

RX90 = Matrix.Rotation(math.radians(90), 4, 'X')
RY90 = Matrix.Rotation(math.radians(90), 4, 'Y')
SIGN_TRIS = {}
_slot = [0]


def asset(name):
    i = _slot[0]
    _slot[0] += 1
    return B(name, (1200 + (i % 5) * 70, (i // 5) * 70, 0))


def done(b):
    SIGN_TRIS[b.name] = finish(b, COL, bevel=0.08)


def log(b, g, a, c, r, seg=8):
    b.pipe(g, a, c, r, seg)





def rotated(b, fn, M):
    """Run fn, then transform only the geometry it added (by vert count per colour group)."""
    before = {g: len(bm.verts) for g, bm in b.groups.items()}
    fn()
    for g, bm in b.groups.items():
        bm.verts.ensure_lookup_table()
        for v in bm.verts[before.get(g, 0):]:
            v.co = b.o + (M @ (v.co - b.o).to_4d()).to_3d()


# ---------------- Sign_FishingShop: origin = shop front-wall point behind the board centre ----------------
b = asset("Sign_FishingShop")
wood_sign(b, [("FISHING", "SignWhite"), ("SHOP", "SignOrange")], (0, -0.9, 0), 30, 7, 3.8, seed=1)
icon_fish(b, (0, -0.9, 6.0), 8.0)
for x in (-11, 11):   # brackets into the wall
    b.box("MetalDark", (x, -0.3, 3.9), (0.6, 1.2, 0.6))
done(b)

# ---------------- Sign_Garage ----------------
b = asset("Sign_Garage")
wood_sign(b, "GARAGE", (0, -0.9, 0), 32, 7.6, 5.0, seed=2, planks=("SignCharcoal", "MetalDark", "SignCharcoal"), frame="Black")
icon_wrench(b, (0, -0.9, 7.4), 9.0, deg=-22)
for x in (-12, 12):
    b.box("MetalDark", (x, -0.3, 4.2), (0.6, 1.2, 0.6))
done(b)

# ---------------- Spawn_Sign: double-sided log arch ----------------
b = asset("Spawn_Sign")
rnd = random.Random(5)
for sx in (-1, 1):
    x = sx * 17
    b.ico("Stone", (x, 0, 1.2), 3.0, (1.1, 1.1, 0.7), 0.15, 10 + sx, floor=0)
    log(b, "WoodDark", (x, 0, 0), (x, 0, 24.5), 1.4)
    b.cyl("WoodMid", (x, 0, 24.6), 1.45, 0.3, 8)
    b.cyl("WoodLight", (x, 0, 25.0), 1.4, 0.8, 8, 0.2)
    for z in (6, 17):
        b.cyl("Rope", (x, 0, z), 1.5, 0.6, 8)
    b.strut("WoodDark", (x, 0, 15), (x - sx * 5, 0, 19.6), 0.8)        # knee braces
log(b, "WoodDark", (-20, 0, 19.6), (20, 0, 19.6), 1.2)
for x in (-9, 9):
    b.box("WoodDark", (x, 0, 21.0), (1.0, 1.0, 2.6))
wood_sign(b, [("FISH A", "SignWhite"), ("VEHICLE", "SignOrange")], (0, 0, 25.4), 33, 7.2, 4.2, both=True, seed=3)
icon_fish(b, (0, 0, 32.2), 9.0)
done(b)

# ---------------- Arena_Gate: log towers ----------------
b = asset("Arena_Gate")
for sx in (-1, 1):
    x = sx * 15
    for dx, dy, h in ((-1.6, 0.8, 21), (1.6, 0.8, 22.5), (0, -1.4, 23.5)):
        log(b, "WoodDark" if dx else "WoodMid", (x + dx, dy, 0), (x + dx, dy, h), 1.15)
        b.cyl("WoodLight", (x + dx, dy, h + 1.0), 1.15, 2.0, 8, 0.05)
    for z in (5, 15):
        b.cyl("Rope", (x, 0, z), 2.9, 0.6, 10)
    b.strut("WoodMid", (x - 2.4, -2.6, 3), (x + 2.4, -2.6, 11), 0.7)     # X bracing on the front
    b.strut("WoodMid", (x + 2.4, -2.6, 3), (x - 2.4, -2.6, 11), 0.7)
log(b, "WoodDark", (-18, 0, 18.5), (18, 0, 18.5), 1.2)
for k in range(9):   # spikes along the beam
    x = -12 + k * 3
    b.cyl("WoodLight", (x, 0, 20.4), 0.45, 2.4, 6, 0.02)
wood_sign(b, [("BATTLE", "SignWhite"), ("ARENA", "SignRed")], (0, 0, 24.6), 28, 6.4, 3.8, both=True, seed=4,
          planks=("SignCharcoal", "MetalDark", "SignCharcoal"), frame="WoodDark")
icon_shield(b, (0, 0, 32.0), 3.0)
for x in (-8, 8):
    b.box("WoodDark", (x, 0, 20.6), (0.9, 0.9, 3.0))
done(b)

# ---------------- Fishing_Sign ----------------
b = asset("Fishing_Sign")
for sx in (-1, 1):
    log(b, "WoodDark", (sx * 6.0, 0, 0), (sx * 6.0, 0, 8.0), 0.55)
    b.cyl("WoodLight", (sx * 6.0, 0, 8.4), 0.55, 0.8, 8, 0.1)
wood_sign(b, "FISHING", (0, 0, 5.6), 10, 3.6, 2.0, both=True, seed=5)
icon_fish(b, (0, 0, 9.3), 4.4)
done(b)

# ---------------- Direction_Sign: arrows baked for placement at the trunk/ring junction ----------------
b = asset("Direction_Sign")
log(b, "WoodDark", (0, 0, 0), (0, 0, 14), 0.6)
b.cyl("WoodLight", (0, 0, 14.4), 0.6, 0.9, 8, 0.1)
ARROWS = (("SHOP", 150, 12.2, 1), ("GARAGE", 30, 10.0, 2), ("OIL FIELD", 90, 7.8, 0), ("ARENA", 52, 5.6, 1))


def arrow(text, z, seed):
    L, h = 9.5, 1.9
    b.box(("WoodMid", "Plank", "WoodDark")[seed % 3], (0.8 + L / 2 - 0.6, 0, z), (L - 1.2, 0.6, h))
    b.prism_xz(("WoodMid", "Plank", "WoodDark")[seed % 3], [(0.8 + L - 1.2, z - h / 2 - 0.4), (0.8 + L + 0.6, z),
                                                             (0.8 + L - 1.2, z + h / 2 + 0.4)], 0, 0.6)
    sign_text(b, text, (0.8 + L / 2 - 0.4, 0, z), 1.2, L - 2.5, both=True, depth=0.3, off=0.42)


for text, yaw, z, seed in ARROWS:
    rotated(b, lambda: arrow(text, z, seed), Matrix.Rotation(math.radians(yaw), 4, 'Z'))
done(b)

# ---------------- Leaderboard_Board ----------------
b = asset("Leaderboard_Board")
for sx in (-1, 1):
    log(b, "WoodDark", (sx * 9.2, 0.6, 0), (sx * 9.2, 0.6, 17.5), 0.8)
    b.cyl("WoodLight", (sx * 9.2, 0.6, 18.0), 0.8, 1.0, 8, 0.1)
b.box("WoodDark", (0, 0.4, 7.6), (17.6, 0.8, 11.6))
for k in range(5):
    z = 11.6 - k * 2.05
    b.box(("WoodMid", "Plank")[k % 2], (-0.6, -0.15, z), (14.8, 0.5, 1.7),
          Matrix.Rotation(math.radians((-1) ** k * 0.5), 4, 'Y'))
    b.box("Gold" if k < 3 else "MetalGrey", (-6.5, -0.45, z), (1.2, 0.3, 1.2))       # rank badge
    b.text("SignWhite", str(k + 1), (-4.9, -0.55, z), 1.2, depth=0.4, font=FONT_BOLD)
b.box("Lamp", (7.7, -0.2, 7.6), (0.9, 0.5, 9.8))                                      # glowing side strip
wood_sign(b, "TOP CATCHES", (0, 0.4, 15.6), 18, 3.6, 2.2, seed=6)
icon_trophy(b, (0, 0.4, 20.0), 1.8)
done(b)

# ---------------- small flora ----------------
b = asset("Mushroom")
for (x, y, s) in ((0, 0, 1.0), (1.3, 0.6, 0.7), (-0.9, 0.9, 0.55)):
    b.cyl("White", (x, y, 0.55 * s), 0.28 * s, 1.1 * s, 8, 0.22 * s)
    b.ico("Mushroom", (x, y, 1.15 * s), 0.85 * s, (1, 1, 0.55), 0.06, int(s * 10), sub=1, floor=1.05 * s)
    for k in range(3):
        a = k * 2.1 + s
        b.ico("White", (x + math.cos(a) * 0.5 * s, y + math.sin(a) * 0.5 * s, 1.45 * s), 0.13 * s, jit=0, sub=1)
done(b)

b = asset("Flower")
for (x, y, h, g) in ((0, 0, 1.6, "Red"), (0.9, 0.5, 1.2, "Yellow"), (-0.7, 0.7, 1.0, "White")):
    b.strut("GrassBlade", (x, y, 0), (x, y, h), 0.12)
    for k in range(5):
        a = k / 5 * math.tau
        b.cyl(g, (x + math.cos(a) * 0.32, y + math.sin(a) * 0.32, h), 0.26, 0.12, 6)
    b.cyl("Yellow" if g != "Yellow" else "Orange", (x, y, h + 0.05), 0.18, 0.16, 6)
    b.box("GrassBlade", (x + 0.25, y, h * 0.45), (0.5, 0.12, 0.22), Matrix.Rotation(math.radians(30), 4, 'Y'))
done(b)
