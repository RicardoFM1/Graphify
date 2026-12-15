# Compact island terrain as meshes (replaces Roblox Terrain). Run after fav_lib with COL set.
# Authored in ROBLOX coordinates (x, y-up, z) and converted with V(); 1 unit = 1 stud.
# Produces TERRAIN_TRIS and COLLIDERS: [cx, cy, cz, sx, sy, sz, yawDeg] boxes for invisible Studio colliders.
import math, random, bmesh
from mathutils import Vector, Matrix

GRASS_Y, BEACH_Y = 10.0, 5.5
LAKE_C, LAKE_R = (0.0, -8.0), (102.0, 86.0)
RING_R = (120.0, 104.0)
ARENA_C, ARENA_H = (300.0, -275.0), 60.0
BRIDGE_S, BRIDGE_E = (192.0, -168.0), (230.0, -206.0)
PLAZA_C, PLAZA_R = (0.0, 170.0), 22.0
TILE_TOP, BASE_TOP = 10.35, 10.15

b = B("Map_Terrain", (0, 0, 0))
COLLIDERS = []


def V(x, y, z):
    return Vector((x, -z, y))


def island_r(t):
    rx, rz = 240.0, (232.0 if math.sin(t) < 0 else 222.0)
    r = 1 / math.sqrt((math.cos(t) / rx) ** 2 + (math.sin(t) / rz) ** 2)
    ts = math.atan2(BRIDGE_S[1], BRIDGE_S[0])
    d = math.atan2(math.sin(t - ts), math.cos(t - ts))
    r += 34 * math.exp(-(d / 0.2) ** 2)
    return r + 4 * math.sin(3 * t + 1) + 3 * math.sin(7 * t + 2) + 2 * math.sin(13 * t)


def islet_r(t):
    r = 80 / (abs(math.cos(t)) ** 4 + abs(math.sin(t)) ** 4) ** 0.25
    te = math.atan2(BRIDGE_E[1] - ARENA_C[1], BRIDGE_E[0] - ARENA_C[0])
    d = math.atan2(math.sin(t - te), math.cos(t - te))
    return r + 12 * math.exp(-(d / 0.25) ** 2) + 3 * math.sin(5 * t) + 2 * math.sin(11 * t + 1)


def loop(center, rfun, n):
    cx, cz = center
    return [(cx + rfun(2 * math.pi * i / n) * math.cos(2 * math.pi * i / n),
             cz + rfun(2 * math.pi * i / n) * math.sin(2 * math.pi * i / n)) for i in range(n)]


def offset(pts, center, d, rnd=None, jit=0.0):
    cx, cz = center
    out = []
    for x, z in pts:
        dx, dz = x - cx, z - cz
        L = math.hypot(dx, dz)
        k = d + (rnd.uniform(-jit, jit) if rnd else 0)
        out.append((x + dx / L * k, z + dz / L * k))
    return out


def band(g, A, ya, Bp, yb, center, outward, rnd=None, yjit=0.0):
    """Quad strip between two closed rings; faces oriented away from (outward) or toward the centre."""
    bmx = b.bm(g)
    n = len(A)
    va = [bmx.verts.new(V(x, ya, z)) for x, z in A]
    vb = [bmx.verts.new(V(x, yb + (rnd.uniform(-yjit, yjit) if rnd else 0), z)) for x, z in Bp]
    for i in range(n):
        j = (i + 1) % n
        f = bmx.faces.new((va[i], va[j], vb[j], vb[i]))
        f.normal_update()
        mx = sum(v.co.x for v in f.verts) / 4
        my = sum(v.co.y for v in f.verts) / 4
        c = V(center[0], 0, center[1])
        rad = Vector((mx - c.x, my - c.y, 0)).normalized() * (1 if outward else -1)
        if f.normal.dot(rad + Vector((0, 0, 0.5))) < 0:
            f.normal_flip()


def cap(g, rings, y):
    """Flat upward face filling the outer ring minus any inner rings (holes)."""
    bmx = b.bm(g)
    edges = []
    for ring in rings:
        vs = [bmx.verts.new(V(x, y, z)) for x, z in ring]
        edges += [bmx.edges.new((vs[i], vs[(i + 1) % len(vs)])) for i in range(len(vs))]
    res = bmesh.ops.triangle_fill(bmx, use_beauty=True, use_dissolve=False, edges=edges)
    for f in res["geom"]:
        if isinstance(f, bmesh.types.BMFace):
            f.normal_update()
            if f.normal.z < 0:
                f.normal_flip()


def shore(P0, center, rnd):
    """Grass lip, stepped low-poly cliff, beach and underwater slope outside ring P0."""
    P1 = offset(P0, center, 1.5)
    P2 = offset(P0, center, 3.0, rnd, 1.0)
    P3 = offset(P0, center, 5.0, rnd, 1.2)
    P4 = offset(P0, center, 14.0, rnd, 2.0)
    P5 = offset(P0, center, 34.0)
    band("GrassSide", P0, GRASS_Y, P1, 8.8, center, True)
    band("Cliff", P1, 8.8, P2, 7.2, center, True, rnd, 0.4)
    band("CliffDark", P2, 7.2, P3, BEACH_Y - 0.1, center, True)
    band("Sand", P3, BEACH_Y - 0.1, P4, BEACH_Y, center, True)
    band("Sand", P4, BEACH_Y, P5, -4.0, center, True)
    for i, (x, z) in enumerate(offset(P0, center, 3.5)):   # chunky boulders break up the cliff line
        if rnd.random() < 0.7:
            r = rnd.uniform(2.2, 4.6)
            b.ico(rnd.choice(("Cliff", "CliffDark", "Cliff")), V(x, rnd.uniform(6.2, 8.2), z), r,
                  (1.4, 1.1, 0.9), 0.22, rnd.randint(0, 999), sub=1)


def scan_colliders(rings, y_top, thick=6.0, step=4.0):
    """Even-odd scanline boxes covering the rings' interior (holes excluded)."""
    zs = [z for r in rings for _, z in r]
    z = math.floor(min(zs)) + step / 2
    while z < max(zs):
        xs = []
        for r in rings:
            for i in range(len(r)):
                (x1, z1), (x2, z2) = r[i], r[(i + 1) % len(r)]
                if (z1 <= z < z2) or (z2 <= z < z1):
                    xs.append(x1 + (z - z1) / (z2 - z1) * (x2 - x1))
        xs.sort()
        for k in range(0, len(xs) - 1, 2):
            a, c = xs[k], xs[k + 1]
            if c - a > 0.5:
                COLLIDERS.append([round((a + c) / 2, 2), y_top - thick / 2, z, round(c - a + 0.6, 2), thick, step, 0])
        z += step


rnd = random.Random(11)

# ---------------- main island ----------------
P0 = loop((0, 0), island_r, 120)
L0 = loop(LAKE_C, lambda t: 1 / math.sqrt((math.cos(t) / LAKE_R[0]) ** 2 + (math.sin(t) / LAKE_R[1]) ** 2)
          + 2 * math.sin(5 * t + 0.5), 56)
cap("GrassTop", [P0, L0], GRASS_Y)
shore(P0, (0, 0), rnd)
L1 = offset(L0, LAKE_C, -1.5)
L2 = offset(L0, LAKE_C, -4.0, rnd, 1.0)
L3 = offset(L0, LAKE_C, -9.0, rnd, 1.5)
L4 = offset(L0, LAKE_C, -15.0)
band("GrassSide", L0, GRASS_Y, L1, 8.8, LAKE_C, False)
band("Cliff", L1, 8.8, L2, 6.4, LAKE_C, False, rnd, 0.4)
band("CliffDark", L2, 6.4, L3, 3.2, LAKE_C, False)
band("CliffDark", L3, 3.2, L4, 2.0, LAKE_C, False)
cap("LakeBed", [L4], 2.0)
scan_colliders([P0, L0], GRASS_Y)
COLLIDERS.append([LAKE_C[0], 1.0, LAKE_C[1], LAKE_R[0] * 2 + 10, 2.0, LAKE_R[1] * 2 + 10, 0])

# ---------------- arena islet ----------------
Q0 = loop(ARENA_C, islet_r, 72)
h = ARENA_H + 4
SQ = [(ARENA_C[0] + sx * h, ARENA_C[1] + sz * h) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
cap("GrassTop", [Q0, SQ], GRASS_Y)
bmx = b.bm("ArenaDirt")
f = bmx.faces.new([bmx.verts.new(V(x, GRASS_Y, z)) for x, z in SQ])
f.normal_update()
if f.normal.z < 0:
    f.normal_flip()
shore(Q0, ARENA_C, rnd)
scan_colliders([Q0], GRASS_Y)

# ---------------- stone paths ----------------
PATHS = []


def ellipse_pts(c, r, n, t0=0.0, t1=2 * math.pi):
    return [(c[0] + r[0] * math.cos(t0 + (t1 - t0) * i / n), c[1] + r[1] * math.sin(t0 + (t1 - t0) * i / n))
            for i in range(n + 1)]


PATHS.append((ellipse_pts(LAKE_C, RING_R, 72), 12))                    # ring road
PATHS.append(([(0, PLAZA_C[1] - PLAZA_R + 2), (0, 77)], 12))           # trunk to the south dock
PATHS.append(([(-100, -8), (-158, -8)], 12))                           # shop + west dock
PATHS.append(([(100, -8), (163, -8)], 12))                             # garage + east dock
PATHS.append(([(0, -94), (0, -150)], 12))                              # oil facility + catwalk
t = -0.75
ne0 = (LAKE_C[0] + RING_R[0] * math.cos(t), LAKE_C[1] + RING_R[1] * math.sin(t))
PATHS.append(([ne0, (BRIDGE_S[0] - 2, BRIDGE_S[1] + 2)], 10))          # to the arena bridge
gate = (ARENA_C[0] - 38, ARENA_C[1] + ARENA_H)
PATHS.append(([(BRIDGE_E[0] - 2, BRIDGE_E[1] + 2), (gate[0], gate[1] + 4), (gate[0], gate[1] - 6)], 12))

tiles = {}


def tile_free(x, z):
    cx, cz = int(x // 3), int(z // 3)
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            for (tx, tz) in tiles.get((cx + i, cz + j), ()):
                if (tx - x) ** 2 + (tz - z) ** 2 < 2.7 ** 2:
                    return False
    return True


def tile(x, z, yaw):
    if not tile_free(x, z):
        return
    tiles.setdefault((int(x // 3), int(z // 3)), []).append((x, z))
    s = rnd.uniform(2.45, 2.75)
    top = TILE_TOP + rnd.uniform(0, 0.06)
    rot = Matrix.Rotation(-(yaw + math.radians(rnd.uniform(-5, 5))), 4, 'Z')
    b.box(rnd.choice(("PathStone", "PathStoneB", "PathStoneC")), V(x, top - 0.25, z), (s, rnd.uniform(2.45, 2.75), 0.5), rot)


# plaza first so roads stop at its edge
b.cyl("PathBorder", V(PLAZA_C[0], BASE_TOP - 0.25, PLAZA_C[1]), PLAZA_R + 1.5, 0.5, 40)
COLLIDERS.append([PLAZA_C[0], TILE_TOP - 0.25, PLAZA_C[1], (PLAZA_R + 1) * 2, 0.5, (PLAZA_R + 1) * 2, 0])
for i in range(-8, 9):
    for j in range(-8, 9):
        x, z = PLAZA_C[0] + i * 3 + 1.5, PLAZA_C[1] + j * 3 + 1.5
        if math.hypot(x - PLAZA_C[0], z - PLAZA_C[1]) < PLAZA_R - 1.2:
            tile(x, z, 0)

for pts, w in PATHS:
    for a, c in zip(pts, pts[1:]):
        dx, dz = c[0] - a[0], c[1] - a[1]
        L = math.hypot(dx, dz)
        if L < 0.1:
            continue
        ux, uz = dx / L, dz / L
        yaw = math.atan2(dz, dx)
        mid = ((a[0] + c[0]) / 2, (a[1] + c[1]) / 2)
        rot = Matrix.Rotation(-yaw, 4, 'Z')
        b.box("PathBorder", V(mid[0], BASE_TOP - 0.25, mid[1]), (L + 1.2, w + 1.6, 0.5), rot)
        COLLIDERS.append([round(mid[0], 2), TILE_TOP - 0.25, round(mid[1], 2), round(L + 1.2, 2), 0.5, w + 1.6,
                          round(-math.degrees(yaw), 2)])
        cols = int(w // 3)
        rows = max(1, int(L // 3))
        for r_ in range(rows):
            s_ = (r_ + 0.5) * L / rows
            for k in range(cols):
                o = (k - (cols - 1) / 2) * 3
                tile(a[0] + ux * s_ - uz * o, a[1] + uz * s_ + ux * o, yaw)

TERRAIN_TRIS = finish(b, COL, bevel=0, recalc=False)
OUTLINE_MAX = max(math.hypot(x, z) for x, z in P0)
