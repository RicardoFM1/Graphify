# MVP vehicles (CLAUDE.md §4.1, TASKS V-02). Run after fav_lib with COL set.
# Stylised, generic low-poly military vehicles (no real-brand copies), chunky toon proportions.
# Axes: front = +Y (becomes Roblox -Z / LookVector after GLB export), Z up, ground at z=0, centred on x=0.
# Each vehicle is split into parts named <Vehicle>_<Part>__<ColorKey>:
#   Body, Turret (spins around a vertical axis through PIVOTS[v]["Turret"]),
#   Cannon (pitches around the X axis through PIVOTS[v]["Cannon"]), Wheels or LeftTrack/RightTrack.
# PIVOTS is written to exports/vehicle_pivots.json in Blender coordinates relative to the vehicle origin.
import json, math
from mathutils import Matrix, Vector

RX = rot_to(Vector((1, 0, 0)))   # cylinder axis -> +X (wheels)
RY = rot_to(Vector((0, 1, 0)))   # cylinder axis -> +Y (barrels)
PIVOTS = {}


def prism_yz(b, g, pts, x, width):
    """Side profile polygon [(y, z)] extruded along X, centred on x."""
    bmx = b.bm(g)
    l = [bmx.verts.new(b.o + Vector((x - width / 2, y, z))) for y, z in pts]
    r = [bmx.verts.new(b.o + Vector((x + width / 2, y, z))) for y, z in pts]
    bmx.faces.new(l[::-1])
    bmx.faces.new(r)
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bmx.faces.new((l[i], l[j], r[j], r[i]))


def slab(b, g, a, c, t0, t1, x, width, thick=0.08):
    """Window/plate lying on the profile edge a->c (y, z) between fractions t0..t1, pushed outward."""
    a, c = Vector(a), Vector(c)
    d = c - a
    n = Vector((-d.y, d.x)).normalized()   # outward when the edge runs top-to-front (y up, z down)
    p0, p1 = a + d * t0, a + d * t1
    pts = [p0 + n * 0.01, p1 + n * 0.01, p1 + n * thick, p0 + n * thick]
    prism_yz(b, g, [(p.x, p.y) for p in pts], x, width)


def wheel(b, x, y, z, r, w, rim="MetalGrey", hub="MetalDark"):
    b.cyl("Rubber", (x, y, z), r, w, 12, rot=RX)
    s = 1 if x > 0 else -1
    b.cyl(rim, (x + s * w * 0.42, y, z), r * 0.6, w * 0.22, 10, rot=RX)
    b.cyl(hub, (x + s * w * 0.52, y, z), r * 0.25, w * 0.2, 8, rot=RX)
    for k in range(4):                                     # tread blocks for a toy-like silhouette
        a = k / 4 * math.tau
        b.box("Rubber", (x, y + math.cos(a) * r, z + math.sin(a) * r), (w * 1.02, r * 0.28, r * 0.28),
              Matrix.Rotation(-a, 4, 'X'))


def track(b, x, y0, y1, h, w, wheels, wheel_col="MetalGrey", hub="MetalDark"):
    """Tank track: stadium belt, road wheels on the outer face, grousers on top and bottom."""
    rr = h / 2
    pts = []
    for k in range(7):                                     # front arc
        a = -math.pi / 2 + k / 6 * math.pi
        pts.append((y1 - rr + math.cos(a) * rr, rr + math.sin(a) * rr))
    for k in range(7):                                     # rear arc
        a = math.pi / 2 + k / 6 * math.pi
        pts.append((y0 + rr + math.cos(a) * rr, rr + math.sin(a) * rr))
    prism_yz(b, "Rubber", pts[::-1], x, w)
    s = 1 if x > 0 else -1
    for i in range(wheels):
        y = y0 + rr + (y1 - y0 - 2 * rr) * i / (wheels - 1)
        rw = rr * (0.9 if i in (0, wheels - 1) else 0.72)
        zc = rr if i in (0, wheels - 1) else rr * 0.82
        b.cyl(wheel_col, (x + s * w * 0.5, y, zc), rw, 0.16, 10, rot=RX)
        b.cyl(hub, (x + s * (w * 0.5 + 0.1), y, zc), rw * 0.35, 0.1, 8, rot=RX)
    n = int((y1 - y0 - 2 * rr) / 0.55)
    for i in range(n + 1):
        y = y0 + rr + (y1 - y0 - 2 * rr) * i / n
        b.box("MetalDark", (x, y, h + 0.04), (w * 0.96, 0.18, 0.1))
        b.box("MetalDark", (x, y, -0.02), (w * 0.96, 0.18, 0.1))


def light(b, x, y, z, r=0.22):
    b.cyl("MetalDark", (x, y - 0.04, z), r + 0.06, 0.12, 10, rot=RY)
    b.cyl("Headlight", (x, y + 0.03, z), r, 0.06, 10, rot=RY)


def barrel(b, g, y0, length, r, z, x=0.0, brake=None):
    b.cyl(g, (x, y0 + length / 2, z), r, length, 10, rot=RY)
    if brake:
        b.cyl(brake, (x, y0 + length - 0.25, z), r * 1.6, 0.5, 8, rot=RY)


def parts(name, origin):
    PIVOTS[name] = {"Origin": tuple(origin)}
    return {p: B(f"{name}_{p}", origin) for p in ("Body", "Turret", "Cannon", "Wheels", "LeftTrack", "RightTrack")}


def done(name, P, pivots):
    PIVOTS[name].update(pivots)
    tris = 0
    for b in P.values():
        if b.groups:
            tris += finish(b, COL, bevel=0.0)
    return tris


# ---------------------------------------------------------------- Humvee (Common)
def humvee(o):
    P = parts("Humvee", o)
    b, t, c = P["Body"], P["Turret"], P["Cannon"]
    prof = [(-4.4, 1.0), (-4.4, 2.8), (1.6, 2.8), (4.4, 2.55), (4.75, 1.9), (4.5, 1.0)]
    prism_yz(b, "Tan", prof, 0, 4.6)
    prism_yz(b, "TanDark", [(-4.5, 0.85), (-4.5, 1.15), (4.6, 1.15), (4.6, 0.85)], 0, 4.8)   # rocker strip
    cab = [(-3.9, 2.8), (-3.9, 4.35), (0.7, 4.35), (1.6, 2.8)]
    prism_yz(b, "Tan", cab, 0, 4.3)
    slab(b, "Glass", (0.7, 4.35), (1.6, 2.8), 0.12, 0.85, 0, 3.6)                       # windshield
    for sx in (-1, 1):
        b.box("Glass", (sx * 2.16, -1.6, 3.6), (0.06, 1.7, 0.85))
        b.box("Glass", (sx * 2.16, 0.0, 3.6), (0.06, 1.1, 0.85))
        b.box("TanDark", (sx * 2.17, -0.75, 2.2), (0.06, 0.08, 0.9))                    # door seams
        b.box("TanDark", (sx * 2.17, 0.75, 2.2), (0.06, 0.08, 0.9))
        b.box("Black", (sx * 2.45, 1.0, 3.5), (0.35, 0.12, 0.3))                        # mirrors
        b.box("TanDark", (sx * 1.85, 3.0, 2.75), (1.0, 2.6, 0.12))                     # fender tops
        light(b, sx * 1.55, 4.72, 2.15)
    for i in range(5):
        b.box("Black", (-0.9 + i * 0.45, 4.62, 1.95), (0.2, 0.1, 0.6))                  # grille slots
    b.box("Black", (0, 4.85, 1.15), (4.9, 0.4, 0.45))                                   # bumper
    b.box("Black", (0, -4.55, 1.15), (4.6, 0.3, 0.4))
    b.cyl("Rubber", (0, -4.65, 2.3), 0.75, 0.35, 12, rot=RY)                            # spare wheel
    b.cyl("MetalGrey", (0, -4.85, 2.3), 0.4, 0.1, 10, rot=RY)
    b.box("TanDark", (0, -1.6, 4.42), (3.6, 4.0, 0.14))                                 # roof panel
    b.box("MetalDark", (0, 0, 0.75), (3.0, 7.6, 0.4))                                   # chassis
    for sx in (-1, 1):
        for sy in (-1, 1):
            wheel(P["Wheels"], sx * 2.15, sy * 2.95 + 0.2, 0.95, 0.95, 0.8)
    ty = -1.4
    t.cyl("MetalDark", (0, ty, 4.62), 0.95, 0.3, 12)                                    # gun ring
    t.box("TanDark", (0, ty + 0.65, 5.15), (1.6, 0.14, 0.8))                            # gun shield
    t.box("MetalDark", (0, ty + 0.2, 5.0), (0.35, 0.8, 0.4))                            # mount
    c.box("Black", (0, ty + 0.4, 5.05), (0.32, 0.9, 0.32))                              # MG receiver
    barrel(c, "Black", ty + 0.8, 1.6, 0.07, 5.05)
    c.box("OliveDark", (0.3, ty + 0.3, 4.95), (0.25, 0.4, 0.3))                         # ammo can
    return done("Humvee", P, {"Turret": (0, ty, 4.5), "Cannon": (0, ty + 0.4, 5.05), "Muzzle": (0, ty + 2.4, 5.05)})


# ---------------------------------------------------------------- Military Truck (Uncommon)
def truck(o):
    P = parts("MilitaryTruck", o)
    b, t, c = P["Body"], P["Turret"], P["Cannon"]
    b.box("MetalDark", (0, -0.4, 1.35), (2.8, 12.6, 0.5))                               # frame
    prism_yz(b, "Olive", [(4.1, 1.6), (4.1, 3.3), (6.0, 3.15), (6.35, 2.6), (6.3, 1.6)], 0, 4.2)   # hood
    for i in range(6):
        b.box("Black", (-1.25 + i * 0.5, 6.37, 2.35), (0.22, 0.1, 1.0))
    prism_yz(b, "Olive", [(1.5, 1.6), (1.5, 5.3), (3.7, 5.3), (4.2, 4.6), (4.2, 1.6)], 0, 4.8)       # cab
    b.box("Glass", (0, 4.18, 4.0), (4.0, 0.08, 1.0))                                    # windshield
    for sx in (-1, 1):
        b.box("Glass", (sx * 2.42, 3.0, 4.1), (0.06, 1.6, 0.9))
        b.box("OliveDark", (sx * 2.42, 2.5, 2.6), (0.08, 0.08, 1.8))
        b.box("Black", (sx * 2.7, 4.0, 4.3), (0.35, 0.12, 0.5))
        b.box("OliveDark", (sx * 2.15, 5.0, 2.65), (1.1, 2.6, 0.15))                    # fenders
        b.box("OliveDark", (sx * 2.35, -3.4, 2.35), (0.9, 4.2, 0.15))
        light(b, sx * 1.7, 6.42, 2.9)
        b.box("MetalGrey", (sx * 2.5, 0.8, 1.9), (0.3, 1.2, 0.8))                       # fuel tanks
    b.box("Black", (0, 6.6, 1.55), (4.8, 0.4, 0.45))
    b.box("OliveDark", (0, 2.6, 5.38), (4.4, 2.0, 0.15))
    # cargo bed with canvas cover
    b.box("Olive", (0, -3.4, 2.1), (5.0, 9.4, 0.4))
    for sx in (-1, 1):
        b.box("Olive", (sx * 2.42, -3.4, 2.75), (0.16, 9.4, 0.9))
    b.box("Olive", (0, -8.05, 2.75), (5.0, 0.16, 0.9))
    arch = [(-2.5, 3.1)] + [(math.cos(a) * 2.5, 4.6 + math.sin(a) * 1.0) for a in
                            [math.pi - k / 6 * math.pi for k in range(7)]] + [(2.5, 3.1)]
    b.prism_xz("Canvas", arch, -3.6, 8.8)
    for k in range(4):
        b.box("OliveDark", (0, -7.4 + k * 2.6, 5.62), (3.6, 0.15, 0.06))               # canvas straps
    for y in (4.6, -2.2, -4.4):
        for sx in (-1, 1):
            wheel(P["Wheels"], sx * 2.3, y, 1.1, 1.1, 0.9)
    ty = 2.4
    t.cyl("MetalDark", (0, ty, 5.6), 0.85, 0.3, 12)
    t.box("OliveDark", (0, ty + 0.6, 6.05), (1.4, 0.14, 0.7))
    t.box("MetalDark", (0, ty + 0.2, 5.95), (0.35, 0.7, 0.4))
    c.box("Black", (0, ty + 0.4, 6.0), (0.34, 1.0, 0.34))
    barrel(c, "Black", ty + 0.9, 1.9, 0.08, 6.0)
    return done("MilitaryTruck", P, {"Turret": (0, ty, 5.45), "Cannon": (0, ty + 0.4, 6.0), "Muzzle": (0, ty + 2.8, 6.0)})


# ---------------------------------------------------------------- APC 8x8 (Rare)
def apc(o):
    P = parts("APC", o)
    b, t, c = P["Body"], P["Turret"], P["Cannon"]
    hull = [(-6.3, 1.0), (-6.6, 2.4), (-6.2, 3.7), (4.8, 3.7), (6.7, 2.5), (6.2, 1.0)]
    prism_yz(b, "SteelBlue", hull, 0, 5.0)
    prism_yz(b, "SteelBlueDark", [(-6.2, 3.7), (-6.2, 3.95), (4.6, 3.95), (4.8, 3.7)], 0, 4.0)     # roof deck
    for sx in (-1, 1):
        b.box("SteelBlueDark", (sx * 2.55, -0.6, 2.55), (0.12, 11.6, 0.18))            # side chine
        for y in (-4.5, -1.5, 1.5):
            b.box("Glass", (sx * 2.52, y, 3.25), (0.06, 0.7, 0.35))                     # vision blocks
        light(b, sx * 1.8, 6.4, 2.6, 0.18)
        b.box("MetalDark", (sx * 1.2, -6.45, 3.0), (0.6, 0.15, 1.0))
    slab(b, "Glass", (4.8, 3.7), (6.7, 2.5), 0.12, 0.45, 0, 2.8)                        # driver window
    b.box("SteelBlueDark", (-1.0, -6.62, 2.4), (2.4, 0.1, 1.8))                         # rear door
    for y in (-4.0, 2.6):
        b.cyl("SteelBlueDark", (1.1 if y > 0 else -1.1, y, 4.02), 0.55, 0.14, 10)       # hatches
    b.box("MetalDark", (2.4, -5.2, 4.1), (0.3, 1.2, 0.3))                               # exhaust
    b.box("MetalDark", (0, 0, 1.0), (3.0, 12.0, 0.5))
    for y in (4.3, 1.9, -1.6, -4.0):
        for sx in (-1, 1):
            wheel(P["Wheels"], sx * 2.75, y, 1.0, 1.0, 0.8)
    ty = 0.6
    t.prism_xy("SteelBlueDark", [(-1.4, ty - 1.3), (1.4, ty - 1.3), (1.7, ty - 0.3), (1.2, ty + 1.3),
                                 (-1.2, ty + 1.3), (-1.7, ty - 0.3)], 3.95, 0.95)
    t.box("SteelBlue", (0, ty - 0.2, 5.0), (2.4, 2.0, 0.12))
    t.box("Glass", (0.9, ty + 1.0, 4.6), (0.5, 0.1, 0.3))
    for sx in (-1, 1):
        t.box("MetalDark", (sx * 1.75, ty + 0.5, 4.5), (0.25, 0.6, 0.5))                # smoke launchers
    c.box("SteelBlueDark", (0, ty + 1.45, 4.45), (0.8, 0.5, 0.6))                       # mantlet
    barrel(c, "MetalDark", ty + 1.6, 3.0, 0.12, 4.45)
    return done("APC", P, {"Turret": (0, ty, 3.95), "Cannon": (0, ty + 1.3, 4.45), "Muzzle": (0, ty + 4.6, 4.45)})


# ---------------------------------------------------------------- IFV (Epic)
def ifv(o):
    P = parts("IFV", o)
    b, t, c = P["Body"], P["Turret"], P["Cannon"]
    hull = [(-6.0, 0.9), (-6.1, 3.6), (4.6, 3.6), (6.5, 2.3), (5.6, 0.9)]
    prism_yz(b, "Olive", hull, 0, 4.0)
    for sx in (-1, 1):
        b.box("OliveDark", (sx * 2.65, -0.4, 2.35), (1.45, 12.2, 0.14))                # track fenders
        b.box("Olive", (sx * 2.65, -0.4, 1.75), (1.5, 9.0, 1.1))                       # side skirts
        b.box("OliveDark", (sx * 3.41, -0.4, 1.75), (0.06, 9.0, 0.12))
        light(b, sx * 1.4, 6.0, 2.5, 0.16)
        b.box("MetalGrey", (sx * 1.5, -6.15, 2.6), (0.5, 0.15, 0.8))
    slab(b, "Glass", (4.6, 3.6), (6.5, 2.3), 0.1, 0.3, -0.9, 1.0)
    b.box("OliveDark", (0, -6.08, 2.2), (2.6, 0.1, 1.9))                               # rear ramp
    b.cyl("OliveDark", (-1.0, 3.6, 3.68), 0.5, 0.14, 10)
    for i in range(3):                                                                  # camo patches
        b.box("Tan", (0.6 - i * 0.9, -3.0 + i * 2.4, 3.62), (1.2, 1.0, 0.04))
    track(P["LeftTrack"], -2.65, -6.1, 6.2, 2.0, 1.3, 6)
    track(P["RightTrack"], 2.65, -6.1, 6.2, 2.0, 1.3, 6)
    ty = -0.6
    t.prism_xy("OliveDark", [(-1.6, ty - 1.8), (1.6, ty - 1.8), (1.9, ty - 0.2), (1.3, ty + 1.5),
                             (-1.3, ty + 1.5), (-1.9, ty - 0.2)], 3.6, 1.15)
    t.prism_xy("Olive", [(-1.4, ty - 1.6), (1.4, ty - 1.6), (1.6, ty - 0.2), (1.1, ty + 1.3),
                         (-1.1, ty + 1.3), (-1.6, ty - 0.2)], 4.75, 0.15)
    t.box("MetalGrey", (2.05, ty - 0.3, 4.5), (0.5, 1.8, 0.5))                         # missile pod
    t.cyl("Red", (2.05, ty + 0.62, 4.5), 0.16, 0.06, 8, rot=RY)
    t.box("MetalDark", (-0.9, ty - 0.6, 5.1), (0.6, 0.6, 0.35))                        # sight
    t.box("Glass", (-0.9, ty - 0.29, 5.1), (0.45, 0.04, 0.22))
    c.box("OliveDark", (0, ty + 1.65, 4.2), (0.7, 0.5, 0.55))
    barrel(c, "MetalDark", ty + 1.8, 3.6, 0.11, 4.2)
    c.cyl("MetalDark", (0, ty + 3.2, 4.2), 0.17, 0.5, 8, rot=RY)
    return done("IFV", P, {"Turret": (0, ty, 3.6), "Cannon": (0, ty + 1.5, 4.2), "Muzzle": (0, ty + 5.4, 4.2)})


# ---------------------------------------------------------------- Light Tank (Legendary)
def light_tank(o):
    P = parts("LightTank", o)
    b, t, c = P["Body"], P["Turret"], P["Cannon"]
    hull = [(-6.0, 0.9), (-6.2, 3.0), (4.2, 3.0), (6.6, 2.0), (5.8, 0.9)]
    prism_yz(b, "TankGreen", hull, 0, 4.2)
    for sx in (-1, 1):
        b.box("TankGreenDark", (sx * 2.9, -0.3, 2.35), (1.6, 12.4, 0.14))
        b.box("MetalDark", (sx * 2.9, -0.3 + 2.0, 2.6), (0.9, 1.2, 0.35))             # stowage boxes
        light(b, sx * 1.5, 6.15, 2.25, 0.16)
    b.box("MetalDark", (0, -6.18, 2.0), (3.0, 0.2, 1.0))
    for i in range(4):
        b.box("TankGreenDark", (-1.2 + i * 0.8, -4.8, 3.06), (0.5, 2.0, 0.08))         # engine grille
    track(P["LeftTrack"], -2.9, -6.0, 6.3, 2.1, 1.5, 6)
    track(P["RightTrack"], 2.9, -6.0, 6.3, 2.1, 1.5, 6)
    ty = 0.0
    t.cyl("TankGreen", (0, ty, 3.6), 2.6, 1.2, 8, r2=2.0)
    t.box("TankGreen", (0, ty - 2.5, 3.55), (2.8, 1.6, 0.95))                          # bustle
    t.cyl("TankGreenDark", (-0.9, ty - 0.6, 4.3), 0.6, 0.3, 10)                        # commander cupola
    t.cyl("TankGreenDark", (0.9, ty - 0.4, 4.25), 0.5, 0.2, 10)
    t.box("Yellow", (0, ty - 3.31, 3.6), (1.2, 0.04, 0.35))                            # trim stripe
    for sx in (-1, 1):
        t.box("MetalDark", (sx * 2.1, ty + 0.8, 3.9), (0.35, 0.8, 0.45))
    c.box("TankGreenDark", (0, ty + 2.3, 3.6), (1.2, 0.7, 0.8))                        # mantlet
    barrel(c, "TankGreenDark", ty + 2.6, 4.6, 0.17, 3.6, brake="MetalDark")
    c.cyl("TankGreenDark", (0, ty + 4.6, 3.6), 0.25, 0.8, 10, rot=RY)                 # evacuator
    return done("LightTank", P, {"Turret": (0, ty, 3.0), "Cannon": (0, ty + 2.2, 3.6), "Muzzle": (0, ty + 7.2, 3.6)})


# ---------------------------------------------------------------- Heavy Tank (Mythical)
def heavy_tank(o):
    P = parts("HeavyTank", o)
    b, t, c = P["Body"], P["Turret"], P["Cannon"]
    hull = [(-7.4, 1.0), (-7.6, 3.4), (5.0, 3.4), (7.8, 2.2), (7.0, 1.0)]
    prism_yz(b, "Gunmetal", hull, 0, 5.0)
    for sx in (-1, 1):
        b.box("GunmetalDark", (sx * 3.45, -0.3, 2.7), (2.0, 15.4, 0.16))
        b.box("Gunmetal", (sx * 4.2, -0.3, 1.85), (0.3, 13.4, 1.5))                   # armour skirts
        for k in range(6):
            b.box("GunmetalDark", (sx * 4.38, -6.0 + k * 2.3, 1.85), (0.06, 0.1, 1.4))
        b.box("Gold", (sx * 4.37, -0.3, 2.45), (0.06, 13.0, 0.16))                    # gold trim
        light(b, sx * 1.9, 7.4, 2.4, 0.2)
    b.box("GunmetalDark", (0, -7.62, 2.3), (4.0, 0.2, 1.5))
    for i in range(5):
        b.box("GunmetalDark", (-1.6 + i * 0.8, -5.8, 3.46), (0.5, 2.4, 0.08))
    track(P["LeftTrack"], -3.4, -7.4, 7.6, 2.4, 1.7, 7, wheel_col="GunmetalDark", hub="Gold")
    track(P["RightTrack"], 3.4, -7.4, 7.6, 2.4, 1.7, 7, wheel_col="GunmetalDark", hub="Gold")
    ty = -0.6
    t.prism_xy("Gunmetal", [(-2.4, ty - 3.4), (2.4, ty - 3.4), (3.1, ty - 0.8), (2.6, ty + 2.2),
                            (1.0, ty + 3.0), (-1.0, ty + 3.0), (-2.6, ty + 2.2), (-3.1, ty - 0.8)], 3.4, 1.7)
    t.prism_xy("GunmetalDark", [(-2.1, ty - 3.1), (2.1, ty - 3.1), (2.7, ty - 0.8), (2.3, ty + 1.9),
                                (0.9, ty + 2.6), (-0.9, ty + 2.6), (-2.3, ty + 1.9), (-2.7, ty - 0.8)], 5.1, 0.2)
    t.cyl("Gunmetal", (-1.2, ty - 1.2, 5.5), 0.7, 0.4, 10)
    t.cyl("Gold", (-1.2, ty - 1.2, 5.72), 0.45, 0.06, 10)
    t.box("Gold", (0, ty - 3.42, 4.3), (3.0, 0.06, 0.25))
    for sx in (-1, 1):
        t.box("Gold", (sx * 2.95, ty - 0.8, 4.3), (0.08, 2.5, 0.25))
        t.box("GunmetalDark", (sx * 2.7, ty + 1.2, 4.7), (0.4, 1.0, 0.5))
    c.box("GunmetalDark", (0, ty + 3.1, 4.25), (1.6, 0.8, 1.1))
    barrel(c, "GunmetalDark", ty + 3.4, 6.4, 0.24, 4.25, brake="Gold")
    c.cyl("GunmetalDark", (0, ty + 6.0, 4.25), 0.34, 1.0, 10, rot=RY)
    return done("HeavyTank", P, {"Turret": (0, ty, 3.4), "Cannon": (0, ty + 3.0, 4.25), "Muzzle": (0, ty + 9.8, 4.25)})


BUILDERS = [humvee, truck, apc, ifv, light_tank, heavy_tank]
VEH_ORIGIN = Vector((2600, 0, 0))
report = {}
for i, fn in enumerate(BUILDERS):
    report[fn.__name__] = fn(VEH_ORIGIN + Vector((i * 22, 0, 0)))

with open(r"D:\Fish_a_Vehicle\exports\vehicle_pivots.json", "w") as f:
    json.dump(PIVOTS, f, indent=1)

EXPORT = r"D:\Fish_a_Vehicle\exports\FAV_Vehicles.glb"
for o in bpy.context.view_layer.objects:
    o.select_set(False)
objs = list(COL.objects)
for o in objs:
    o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
bpy.ops.export_scene.gltf(filepath=EXPORT, export_format='GLB', use_selection=True, export_apply=True, export_yup=True)
for o in objs:
    o.select_set(False)
