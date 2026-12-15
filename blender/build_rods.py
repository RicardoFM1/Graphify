# Fishing rods (Basic / Intermediate / Advanced). Run after fav_lib with COL set.
# Style follows references/rod1.jfif: telescopic spinning rod, black EVA foam grips with a coloured
# foam fore grip, chrome rings on the reel seat, glossy coloured blank with black collars at every
# telescopic joint and a black tip section; black spinning reel with coloured spool, silver bail wire
# and a black crank with a flat paddle knob. Tiers differ by accent colour and trim detail.
#
# Each rod lies along +X, reel hanging below (-Z). Local origin = the hand: centre of the reel seat.
# Butt at x=-1.65, tip at x=+5.65 (~7.3 studs, sized for a ~5 stud Roblox character).
# Meshes are named Rod_<Tier>__<ColorKey>; Studio splits the GLB by the prefix and adds the tip attachment.
import math, bpy
from mathutils import Matrix, Vector

RX = rot_to(Vector((1, 0, 0)))   # cylinder axis -> +X
RY = rot_to(Vector((0, 1, 0)))   # cylinder axis -> +Y
TIP_X, BLANK_X0 = 5.6, 1.0

THEMES = {
    # accent = coloured foam, blank and spool; ring = seat rings / trims; guides = number of line guides
    "Basic": dict(accent="RodRed", ring="Chrome", foam="Rubber", dark="Black", spool="RodRed",
                  bail="Chrome", guides=5, sections=4, double_bands=False),
    "Intermediate": dict(accent="RodBlue", ring="Chrome", foam="Rubber", dark="Black", spool="RodBlue",
                         bail="Chrome", guides=6, sections=5, double_bands=False),
    "Advanced": dict(accent="Gold", ring="Gold", foam="Rubber", dark="Carbon", spool="Gold",
                     bail="Chrome", guides=7, sections=5, double_bands=True),
}


def tube(b, g, x0, x1, r0, r1=None, seg=12, z=0.0):
    """Tapered cylinder along X from x0 (radius r0) to x1 (radius r1)."""
    b.cyl(g, ((x0 + x1) / 2, 0, z), r0, x1 - x0, seg, r2=(r0 if r1 is None else r1), rot=RX)


def ring_yz(b, g, x, z, R, r, seg=12, a0=0.0, a1=math.tau):
    """Wire ring (or arc a0..a1) in the YZ plane around (x, 0, z): line guides, bail."""
    pts = [Vector((x, math.cos(a) * R, z + math.sin(a) * R))
           for a in [a0 + (a1 - a0) * i / seg for i in range(seg + 1)]]
    for p, q in zip(pts, pts[1:]):
        b.pipe(g, p, q, r, 6)


def foam(b, g, x0, x1, r0, r1, seg=14):
    """EVA foam grip: tapered body with slightly rounded shoulders at both ends."""
    e = 0.03
    tube(b, g, x0, x0 + e, r0 - 0.012, r0, seg)
    tube(b, g, x0 + e, x1 - e, r0, r1, seg)
    tube(b, g, x1 - e, x1, r1, r1 - 0.012, seg)


def blank_sections(t):
    """Telescopic sections [(x0, x1, r0, r1)], each thinner than the one below it."""
    n = t["sections"]
    L = (TIP_X - BLANK_X0) / n
    out = []
    for i in range(n):
        r0 = 0.05 - 0.0075 * i
        out.append((BLANK_X0 + i * L, BLANK_X0 + (i + 1) * L, r0, r0 - 0.004))
    return out


def blank_r(t, x):
    for x0, x1, r0, r1 in blank_sections(t):
        if x <= x1:
            return r0 + (r1 - r0) * (x - x0) / (x1 - x0)
    return blank_sections(t)[-1][3]


def reel(b, t):
    zc = -0.62
    acc, dark, ring = t["spool"], t["dark"], t["ring"]
    # foot on the seat + long stem angled slightly forward (as in the reference)
    b.box(dark, (0.0, 0, -0.085), (0.5, 0.11, 0.035))
    b.strut(dark, (0.0, 0, -0.09), (0.06, 0, -0.42), 0.07, 0.12)
    b.strut(dark, (0.0, 0, -0.09), (-0.08, 0, -0.38), 0.05, 0.1)          # rear brace
    # gearbox body with side covers
    b.cyl(dark, (-0.05, 0, zc), 0.23, 0.2, 16, rot=RY)
    for s in (-1, 1):
        b.cyl(dark, (-0.05, s * 0.11, zc), 0.2, 0.03, 16, rot=RY)
        b.cyl(ring, (-0.05, s * 0.128, zc), 0.07, 0.012, 12, rot=RY)       # cover trim disc
    tube(b, dark, -0.33, -0.2, 0.08, 0.13, seg=12, z=zc)                   # rear cap
    b.ico(dark, (-0.34, 0, zc), 0.07, (0.5, 1, 1), 0, sub=1)
    # rotor cup (black) then the coloured spool with wound line
    tube(b, dark, 0.15, 0.31, 0.16, 0.215, seg=16, z=zc)
    tube(b, acc, 0.31, 0.34, 0.2, seg=16, z=zc)                            # rear lip
    tube(b, "FishLine", 0.34, 0.48, 0.17, 0.175, seg=16, z=zc)             # wound line
    tube(b, acc, 0.48, 0.52, 0.205, 0.19, seg=16, z=zc)                    # front lip
    if t["double_bands"]:
        tube(b, dark, 0.497, 0.505, 0.207, seg=16, z=zc)
    tube(b, acc, 0.52, 0.58, 0.1, 0.09, seg=12, z=zc)                      # spool cap
    tube(b, dark, 0.58, 0.66, 0.07, 0.06, seg=8, z=zc)                     # drag knob
    # silver bail: arms on the rotor, wire arc over the spool, line roller
    for s in (-1, 1):
        b.strut(t["bail"], (0.22, s * 0.2, zc), (0.42, s * 0.235, zc), 0.03)
        b.cyl(dark, (0.22, s * 0.205, zc), 0.045, 0.05, 8, rot=RY)
    ring_yz(b, t["bail"], 0.42, zc, 0.235, 0.014, 16, math.radians(-8), math.radians(188))
    b.cyl(ring, (0.42, -0.225, zc + 0.03), 0.032, 0.05, 8, rot=RY)
    # black crank on the -Y side with a flat paddle knob
    b.cyl(dark, (-0.05, -0.17, zc), 0.045, 0.1, 8, rot=RY)
    b.strut(dark, (-0.05, -0.21, zc), (-0.02, -0.26, zc - 0.2), 0.04, 0.07)
    b.strut(dark, (-0.02, -0.26, zc - 0.2), (-0.1, -0.28, zc - 0.4), 0.04, 0.07)
    b.cyl(dark, (-0.1, -0.33, zc - 0.4), 0.025, 0.1, 6, rot=RY)            # knob axle
    b.ico(dark, (-0.1, -0.39, zc - 0.42), 0.1, (0.75, 0.3, 1.0), 0, sub=2)  # paddle


def guide(b, t, x, R, h, double):
    """Chrome line guide under the blank: ring of radius R centred h below the axis."""
    r = blank_r(t, x)
    zc = -h
    ring_yz(b, "Chrome", x, zc, R, max(0.011, R * 0.13), 12)
    legs = ((-0.08, 0.06) if double else (-0.06,))
    for dx in legs:
        b.strut(t["dark"], (x + dx, 0, -r * 0.6), (x, 0, zc + R), 0.016)
    tube(b, t["dark"], x - 0.1, x + (0.08 if double else 0.02), r + 0.008, seg=10)   # wrap over the foot
    tube(b, t["ring"], x - 0.105, x - 0.095, r + 0.011, seg=10)


def build_rod(tier, origin):
    t = THEMES[tier]
    b = B("Rod_" + tier, origin)
    acc, dark, ring, f = t["accent"], t["dark"], t["ring"], t["foam"]
    # butt cap with an accent ring
    tube(b, dark, -1.66, -1.58, 0.088, 0.1)
    b.ico(dark, (-1.66, 0, 0), 0.088, (0.3, 1, 1), 0, sub=1)
    tube(b, acc, -1.58, -1.55, 0.1)
    # rear grip: black foam
    foam(b, f, -1.55, -0.52, 0.094, 0.086)
    tube(b, ring, -0.52, -0.46, 0.082)                                      # chrome ring
    # reel seat: black barrel, hoods and chrome rings
    tube(b, dark, -0.46, 0.38, 0.066)
    tube(b, dark, -0.46, -0.3, 0.08, 0.072)                                 # rear hood
    tube(b, dark, 0.18, 0.28, 0.072, 0.08)                                  # front hood
    for x in (-0.3, 0.17, 0.28, 0.34):
        tube(b, ring, x, x + 0.035, 0.084)
    # fore grip: coloured foam, black winding check
    foam(b, f if tier == "Advanced" else acc, 0.4, 0.98, 0.082, 0.066)
    if tier == "Advanced":
        for x in (0.48, 0.86):
            tube(b, acc, x, x + 0.03, 0.08 - (x - 0.4) * 0.027)
    tube(b, dark, 0.98, 1.04, 0.062, 0.056)
    # telescopic blank: coloured glossy sections, black top section, black collar at each joint
    secs = blank_sections(t)
    for i, (x0, x1, r0, r1) in enumerate(secs):
        tube(b, dark if i == len(secs) - 1 else acc, x0, x1, r0, r1, seg=10)
        if i < len(secs) - 1:
            tube(b, dark, x1 - 0.07, x1 + 0.01, r1 + 0.012, r1 + 0.008, seg=10)
            if t["double_bands"]:
                tube(b, "Chrome", x1 - 0.085, x1 - 0.07, r1 + 0.013, seg=10)
    # hook keeper
    ring_yz(b, "Chrome", 1.2, -blank_r(t, 1.2) - 0.03, 0.03, 0.01, 8)
    # guides: big near the reel, shrinking toward the tip
    n = t["guides"]
    for i in range(n):
        k = i / (n - 1)
        x = 1.75 + (TIP_X - 0.4 - 1.75) * (k ** 0.9)
        R = 0.15 - 0.105 * k
        guide(b, t, x, R, blank_r(t, x) + R + 0.06 - 0.03 * k, double=(k < 0.35))
    # tip top
    tube(b, dark, TIP_X - 0.06, TIP_X + 0.01, blank_r(t, TIP_X) + 0.006, seg=8)
    ring_yz(b, "Chrome", TIP_X + 0.03, -0.045, 0.035, 0.01, 10)
    reel(b, t)
    finish(b, COL, bevel=0.0)


for i, tier in enumerate(("Basic", "Intermediate", "Advanced")):
    build_rod(tier, (2400, i * 3.0, 3))

# ---- export (all three rods in one GLB; Studio splits them by name prefix) ----
EXPORT = r"D:\Fish_a_Vehicle\exports\FAV_Rods.glb"
for o in bpy.context.view_layer.objects:
    o.select_set(False)
objs = [o for o in COL.objects if o.name.startswith("Rod_")]
for o in objs:
    o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
bpy.ops.export_scene.gltf(filepath=EXPORT, export_format='GLB', use_selection=True, export_apply=True, export_yup=True)
for o in objs:
    o.select_set(False)
