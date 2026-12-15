# Builds the OilPlatform collection (low-poly, one mesh per colour) and exports it as GLB.
# Run inside Blender: exec(open(r"D:\Fish_a_Vehicle\blender\build_oil_platform.py").read())
# Units: metres, Z-up, z=0 is the waterline. 1 m = 1/0.28 studs in Roblox.
import bpy, bmesh, os
from mathutils import Matrix, Vector

COL_NAME = "OilPlatform"
EXPORT = r"D:\Fish_a_Vehicle\exports\OilPlatform.glb"

col = bpy.data.collections.get(COL_NAME)
if col:
    for o in list(col.objects):
        me = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        if me and me.users == 0:
            bpy.data.meshes.remove(me)  # keeps mesh names free of .001 suffixes
else:
    col = bpy.data.collections.new(COL_NAME)
    bpy.context.scene.collection.children.link(col)

COLORS = {
    "Hull": (150, 48, 38), "Trim": (240, 150, 40), "White": (236, 234, 226), "Roof": (112, 150, 92),
    "Dark": (40, 40, 48), "Red": (214, 58, 42), "Steel": (96, 98, 104), "Yellow": (246, 198, 52),
    "Pipe": (130, 132, 138), "Container": (58, 112, 150), "Lamp": (255, 90, 60), "Glass": (60, 82, 104),
}


def lin(c):
    c /= 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


groups = {}


def bm(g):
    if g not in groups:
        groups[g] = bmesh.new()
    return groups[g]


I4 = Matrix.Identity(4)


def box(g, c, s, rot=I4):
    M = Matrix.Translation(Vector(c)) @ rot @ Matrix.Diagonal((s[0], s[1], s[2], 1))
    bmesh.ops.create_cube(bm(g), size=1.0, matrix=M)


def cyl(g, c, r, h, seg=12, r2=None, rot=I4):
    M = Matrix.Translation(Vector(c)) @ rot
    bmesh.ops.create_cone(bm(g), cap_ends=True, cap_tris=False, segments=seg,
                          radius1=r, radius2=(r if r2 is None else r2), depth=h, matrix=M)


def rot_to(d):
    return Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()


def strut(g, a, b, w):
    a, b = Vector(a), Vector(b)
    d = b - a
    box(g, (a + b) / 2, (w, w, d.length), rot_to(d))


def pipe(g, a, b, r, seg=8):
    a, b = Vector(a), Vector(b)
    d = b - a
    cyl(g, (a + b) / 2, r, d.length, seg, rot=rot_to(d))


# ---- hull: legs, bracing, deck ----
DZ = 5.0  # deck top
legs = [(-5.5, -4.2), (5.5, -4.2), (5.5, 4.2), (-5.5, 4.2)]
for x, y in legs:
    cyl("Hull", (x, y, 1.3), 1.0, 4.6, 12)
    cyl("Trim", (x, y, 0.35), 1.06, 0.45, 12)
    cyl("Trim", (x, y, 3.45), 1.12, 0.25, 12)
for i in range(4):
    a, b = legs[i], legs[(i + 1) % 4]
    strut("Hull", (a[0], a[1], 1.6), (b[0], b[1], 1.6), 0.4)
strut("Hull", (-5.5, -4.2, 1.6), (5.5, 4.2, 1.6), 0.3)
strut("Hull", (5.5, -4.2, 1.6), (-5.5, 4.2, 1.6), 0.3)
box("Hull", (0, 0, DZ - 0.8), (15, 12, 1.2))
box("Trim", (0, 0, DZ - 0.1), (15.3, 12.3, 0.2))
box("Steel", (0, 0, DZ + 0.02), (14.9, 11.9, 0.04))
for y in (-4.2, 4.2):
    box("Hull", (0, y, DZ - 1.6), (13, 0.6, 0.5))

# ---- module A (living quarters, -X -Y) ----
# y stops at -1.6 so the gangway corridor (y -1.6..2.0 on the -X edge) stays clear
box("White", (-4.7, -3.65, DZ + 1.6), (5.0, 4.1, 3.2))
box("Roof", (-4.7, -3.65, DZ + 3.27), (5.2, 4.3, 0.14))
for z in (DZ + 0.9, DZ + 2.2):
    for x in (-6.4, -5.3, -4.2, -3.1):
        box("Glass", (x, -5.72, z), (0.62, 0.06, 0.5))
    for y in (-4.8, -3.6, -2.4):
        box("Glass", (-7.22, y, z), (0.06, 0.62, 0.5))
box("Dark", (-4.7, -1.58, DZ + 0.95), (1.0, 0.06, 1.9))  # door onto the corridor
for i in range(2):  # antenna
    strut("Pipe", (-6.2 + i * 0.6, -4.8, DZ + 3.3), (-6.2 + i * 0.6, -4.8, DZ + 5.6), 0.07)
box("Lamp", (-5.9, -4.8, DZ + 5.7), (0.25, 0.25, 0.25))

# ---- tanks with ladders ----
for (x, y) in ((-4.9, 3.0), (-2.7, 3.9)):
    cyl("White", (x, y, DZ + 2.1), 0.95, 4.2, 16)
    cyl("Dark", (x, y, DZ + 4.25), 0.98, 0.1, 16)
    for z in (DZ + 1.2, DZ + 3.0):
        cyl("Dark", (x, y, z), 0.97, 0.18, 16)
    lx, ly = x, y - 1.0
    strut("Yellow", (lx - 0.22, ly, DZ), (lx - 0.22, ly, DZ + 4.3), 0.06)
    strut("Yellow", (lx + 0.22, ly, DZ), (lx + 0.22, ly, DZ + 4.3), 0.06)
    for k in range(9):
        strut("Yellow", (lx - 0.22, ly, DZ + 0.4 + k * 0.45), (lx + 0.22, ly, DZ + 0.4 + k * 0.45), 0.05)

# ---- module B with helipad (+X +Y) ----
box("White", (4.85, 2.35, DZ + 1.3), (4.7, 6.7, 2.6))
box("Roof", (4.85, 2.35, DZ + 2.67), (4.9, 6.9, 0.14))
for x in (3.4, 4.6, 5.8):
    box("Glass", (x, -1.02, DZ + 1.4), (0.7, 0.06, 0.5))
for y in (0.4, 1.6, 2.8, 4.0, 5.2):
    box("Glass", (7.22, y, DZ + 1.4), (0.06, 0.7, 0.5))
cyl("Dark", (4.85, 2.35, DZ + 2.8), 2.25, 0.12, 8)
cyl("White", (4.85, 2.35, DZ + 2.87), 1.75, 0.03, 24)
cyl("Dark", (4.85, 2.35, DZ + 2.89), 1.55, 0.04, 24)
box("White", (4.4, 2.35, DZ + 2.93), (0.22, 1.4, 0.03))
box("White", (5.3, 2.35, DZ + 2.93), (0.22, 1.4, 0.03))
box("White", (4.85, 2.35, DZ + 2.93), (0.9, 0.22, 0.03))

# ---- module C (workshop, orange) ----
box("Trim", (4.6, -4.1, DZ + 0.9), (3.6, 3.0, 1.8))
box("Roof", (4.6, -4.1, DZ + 1.87), (3.8, 3.2, 0.14))
box("Dark", (4.6, -5.62, DZ + 0.75), (1.6, 0.06, 1.5))

# ---- derrick ----
cx, cy = 0.6, 0.0
box("Trim", (cx, cy, DZ + 0.6), (3.4, 3.4, 1.2))
box("Dark", (cx, cy, DZ + 0.95), (3.44, 3.44, 0.25))
z0, z1, n = DZ + 1.2, DZ + 12.5, 6


def corner(i, z):
    t = (z - z0) / (z1 - z0)
    h = 1.5 + (0.45 - 1.5) * t
    sx, sy = ((-1, -1), (1, -1), (1, 1), (-1, 1))[i]
    return (cx + sx * h, cy + sy * h, z)


for s in range(n):
    za = z0 + (z1 - z0) * s / n
    zb = z0 + (z1 - z0) * (s + 1) / n
    g = "Red" if s % 2 == 0 else "White"
    for i in range(4):
        j = (i + 1) % 4
        strut(g, corner(i, za), corner(i, zb), 0.16)
        strut(g, corner(i, zb), corner(j, zb), 0.12)
        strut(g, corner(i, za), corner(j, zb), 0.08)
        strut(g, corner(j, za), corner(i, zb), 0.08)
box("Red", (cx, cy, z1 + 0.3), (1.5, 1.5, 0.6))
box("Dark", (cx, cy, z1 + 0.75), (0.8, 0.8, 0.3))
box("Lamp", (cx, cy, z1 + 1.05), (0.3, 0.3, 0.3))
pipe("Dark", (cx, cy, DZ + 1.2), (cx, cy, z1), 0.12)
box("Red", (cx, cy, DZ + 5.0), (2.6, 2.6, 0.1))
box("Yellow", (cx - 1.0, cy, DZ + 5.5), (0.06, 2.4, 0.06))


# ---- cranes ----
def crane(px, py, tx, ty):
    cyl("Trim", (px, py, DZ + 1.1), 0.45, 2.2, 12)
    cyl("Dark", (px, py, DZ + 2.25), 0.6, 0.15, 12)
    box("Trim", (px, py, DZ + 2.8), (1.3, 1.1, 1.0))
    box("Glass", (px + 0.66 * (1 if tx > px else -1), py, DZ + 2.9), (0.05, 0.8, 0.5))
    base = Vector((px, py, DZ + 3.0))
    tip = Vector((tx, ty, DZ + 8.5))
    side = (tip - base).cross(Vector((0, 0, 1))).normalized() * 0.28
    strut("Trim", base + side, tip, 0.18)
    strut("Trim", base - side, tip, 0.18)
    for k in range(1, 6):
        t = k / 6
        p = base.lerp(tip, t)
        strut("Trim", p + side * (1 - t), p - side * (1 - t), 0.07)
    box("Lamp", tip + Vector((0, 0, 0.15)), (0.22, 0.22, 0.22))
    strut("Dark", tip, (tx, ty, DZ + 5.6), 0.04)
    box("Dark", (tx, ty, DZ + 5.4), (0.3, 0.3, 0.4))
    cyl("Dark", (tx, ty, DZ + 5.05), 0.15, 0.3, 8)


crane(-6.6, 5.2, -9.4, 7.6)
crane(6.8, -5.4, 9.8, -7.4)


# ---- railings (gap on -X for the gangway) ----
def rail(a, b):
    a, b = Vector(a), Vector(b)
    n = max(1, int((b - a).length / 1.5))
    for i in range(n + 1):
        p = a.lerp(b, i / n)
        strut("Yellow", (p.x, p.y, DZ), (p.x, p.y, DZ + 0.95), 0.07)
    for z in (DZ + 0.95, DZ + 0.5):
        strut("Yellow", (a.x, a.y, z), (b.x, b.y, z), 0.06)


hx, hy = 7.3, 5.8
rail((-hx, -hy), (hx, -hy)); rail((hx, -hy), (hx, hy)); rail((hx, hy), (-hx, hy))
rail((-hx, hy), (-hx, 1.7)); rail((-hx, -1.3), (-hx, -hy))

# ---- pipes, containers, barrels ----
pipe("Pipe", (-2.2, 3.9, DZ + 0.5), (-0.9, 3.9, DZ + 0.5), 0.18)
pipe("Pipe", (-0.9, 3.9, DZ + 0.5), (-0.9, 1.8, DZ + 0.5), 0.18)
pipe("Pipe", (-4.0, 3.0, DZ + 0.35), (-3.6, 3.9, DZ + 0.35), 0.14)
pipe("Pipe", (2.3, -1.6, DZ + 0.3), (2.3, 5.5, DZ + 0.3), 0.14)
pipe("Pipe", (2.0, -1.6, DZ + 0.3), (2.0, 5.5, DZ + 0.3), 0.14)
box("Container", (-0.8, -4.6, DZ + 0.6), (2.6, 1.2, 1.2))
box("Hull", (1.9, -4.6, DZ + 0.5), (1.6, 1.1, 1.0))
for (x, y, g) in ((-0.6, 5.0, "Red"), (0.1, 5.1, "Trim"), (-0.3, 4.4, "Red"), (6.6, -2.2, "Trim")):
    cyl(g, (x, y, DZ + 0.45), 0.3, 0.9, 10)

# ---- objects, materials, bevels ----
objs = []
for g, b in groups.items():
    me = bpy.data.meshes.new("OilPlatform_" + g)
    b.to_mesh(me)
    b.free()
    mat = bpy.data.materials.get("OP_" + g) or bpy.data.materials.new("OP_" + g)
    mat.use_nodes = True
    rgb = tuple(lin(c) for c in COLORS[g])
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*rgb, 1)
    mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.7
    mat.diffuse_color = (*rgb, 1)
    me.materials.append(mat)
    ob = bpy.data.objects.new("OilPlatform_" + g, me)
    col.objects.link(ob)
    if g in ("Hull", "White", "Trim", "Roof", "Container"):
        mod = ob.modifiers.new("Bevel", "BEVEL")
        mod.width = 0.035
        mod.segments = 1
        mod.limit_method = "ANGLE"
    objs.append(ob)

# ---- export ----
os.makedirs(os.path.dirname(EXPORT), exist_ok=True)
for o in bpy.context.view_layer.objects:
    o.select_set(False)
for o in objs:
    o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
bpy.ops.export_scene.gltf(filepath=EXPORT, export_format='GLB', use_selection=True,
                          export_apply=True, export_yup=True)
for o in objs:
    o.select_set(False)
