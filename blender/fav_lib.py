# Shared helpers for Fish a Vehicle Blender assets.
# Units: 1 Blender unit = 1 Roblox stud (a GLB in metres imports at 1 m = 1 stud).
# Z up, ground at z=0, building fronts face -Y.
# Meshes are named "<Asset>__<ColorKey>"; Studio colours them from PALETTE by that key.
import bpy, bmesh, math
from mathutils import Matrix, Vector

I4 = Matrix.Identity(4)

PALETTE = {
    "WoodLight": (178, 120, 72), "WoodMid": (146, 94, 56), "WoodDark": (98, 64, 42), "Plank": (160, 104, 62),
    "Stone": (150, 144, 160), "Concrete": (172, 168, 162), "ConcreteDark": (118, 116, 118),
    "RoofRust": (164, 72, 54), "RoofRib": (132, 56, 44), "RoofTeal": (64, 110, 122),
    "MetalGrey": (128, 130, 142), "MetalDark": (58, 58, 68), "MetalPurple": (104, 98, 128),
    "Orange": (240, 150, 40), "Yellow": (246, 198, 52), "Red": (214, 58, 42), "White": (236, 234, 226),
    "AwningBlue": (58, 124, 206), "Glass": (84, 134, 160), "Lamp": (255, 214, 140), "SignNeon": (255, 196, 90),
    "Black": (32, 32, 38), "Green": (96, 140, 72), "Rope": (196, 166, 116), "Rubber": (44, 44, 48),
    "Fish": (92, 162, 204), "Flame": (255, 140, 40),
    "PineDark": (52, 112, 66), "PineLight": (80, 142, 72), "Leaf": (98, 156, 64), "LeafLight": (132, 180, 76),
    "GrassBlade": (120, 176, 70), "RockTerrain": (132, 126, 146), "Dirt": (128, 98, 70), "Sand": (198, 176, 128),
    "ContainerRed": (176, 64, 48), "ContainerBlue": (58, 112, 150), "ContainerGreen": (80, 128, 80),
    "Amber": (255, 170, 40),
    "GrassTop": (96, 198, 72), "GrassSide": (74, 160, 60), "Cliff": (146, 128, 120), "CliffDark": (112, 98, 96),
    "PathStone": (96, 90, 96), "PathStoneB": (82, 76, 84), "PathStoneC": (110, 102, 106), "PathBorder": (56, 50, 56),
    "LakeBed": (36, 30, 42), "ArenaDirt": (138, 104, 72), "SignYellow": (255, 208, 64), "SignOutline": (62, 36, 24),
    "Mushroom": (226, 62, 58),
    "SignWhite": (250, 248, 244), "SignOrange": (255, 150, 30), "SignRed": (232, 52, 44), "Gold": (255, 190, 40),
    "Carbon": (38, 40, 48), "RodBlue": (36, 104, 214), "RodRed": (214, 28, 84), "Chrome": (214, 218, 228), "FishLine": (245, 245, 240),
    "FishBlue": (36, 118, 232), "FishDark": (22, 78, 186), "Steel": (196, 202, 214), "SignCharcoal": (54, 54, 62), "ShieldRed": (206, 40, 40),
    "Tan": (204, 176, 120), "TanDark": (156, 130, 86), "Olive": (112, 128, 66), "OliveDark": (80, 94, 50),
    "Canvas": (156, 146, 100), "SteelBlue": (104, 126, 142), "SteelBlueDark": (72, 90, 104),
    "TankGreen": (88, 132, 72), "TankGreenDark": (62, 96, 54), "Gunmetal": (76, 80, 92), "GunmetalDark": (50, 52, 62),
    "Headlight": (255, 236, 170),
}
FONT = "C:/Windows/Fonts/COOPBL.TTF"
FONT_BOLD = "C:/Windows/Fonts/ariblk.ttf"  # heavy sans like the sign reference


def lin(c):
    c /= 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def rot_to(d):
    return Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()


class B:
    """Accumulates geometry per colour key for one asset, offset by origin."""

    def __init__(self, name, origin=(0, 0, 0)):
        self.name = name
        self.o = Vector(origin)
        self.groups = {}

    def bm(self, g):
        assert g in PALETTE, g
        if g not in self.groups:
            self.groups[g] = bmesh.new()
        return self.groups[g]

    def T(self, c):
        return Matrix.Translation(self.o + Vector(c))

    def box(self, g, c, s, rot=I4):
        bmesh.ops.create_cube(self.bm(g), size=1.0, matrix=self.T(c) @ rot @ Matrix.Diagonal((s[0], s[1], s[2], 1)))

    def cyl(self, g, c, r, h, seg=12, r2=None, rot=I4):
        bmesh.ops.create_cone(self.bm(g), cap_ends=True, cap_tris=False, segments=seg, radius1=r,
                              radius2=(r if r2 is None else r2), depth=h, matrix=self.T(c) @ rot)

    def ico(self, g, c, r, scale=(1, 1, 1), jit=0.18, seed=0, sub=2, floor=None):
        """Faceted blob (rocks, foliage). floor clamps vertices to a local z (flat bottoms)."""
        import random
        rnd = random.Random(seed)
        M = self.T(c) @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1))
        res = bmesh.ops.create_icosphere(self.bm(g), subdivisions=sub, radius=r, matrix=M)
        for v in res["verts"]:
            v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * r * jit
            if floor is not None and v.co.z < self.o.z + floor:
                v.co.z = self.o.z + floor

    def cone_j(self, g, c, r1, r2, h, seg=7, jit=0.15, seed=0):
        """Cone with jittered rim, for stylised pine tiers."""
        import random
        rnd = random.Random(seed)
        res = bmesh.ops.create_cone(self.bm(g), cap_ends=True, cap_tris=False, segments=seg, radius1=r1,
                                    radius2=r2, depth=h, matrix=self.T(c))
        for v in res["verts"]:
            rel = v.co - (self.o + Vector(c))
            if rel.z < 0:  # only the lower rim
                k = 1 + rnd.uniform(-jit, jit)
                v.co.x = self.o.x + c[0] + rel.x * k
                v.co.y = self.o.y + c[1] + rel.y * k
                v.co.z += rnd.uniform(-jit, jit) * h * 0.4

    def ring(self, g, c, R, r, seg=12, colors=None, axis="Z"):
        """Torus made of short pipes; colors alternates keys per segment."""
        rot = I4 if axis == "Z" else Matrix.Rotation(math.radians(90), 4, 'X')
        pts = [Vector(c) + (rot @ Vector((math.cos(t) * R, math.sin(t) * R, 0)).to_4d()).to_3d()
               for t in [i / seg * math.tau for i in range(seg + 1)]]
        for i in range(seg):
            self.pipe(colors[i % len(colors)] if colors else g, pts[i], pts[i + 1], r, 6)

    def strut(self, g, a, b, w, h=None):
        a, b = Vector(a), Vector(b)
        d = b - a
        self.box(g, (a + b) / 2, (w, h or w, d.length), rot_to(d))

    def pipe(self, g, a, b, r, seg=8):
        a, b = Vector(a), Vector(b)
        d = b - a
        self.cyl(g, (a + b) / 2, r, d.length, seg, rot=rot_to(d))

    def prism_xz(self, g, pts, y, depth):
        """Extrude a polygon given in the XZ plane, centred on y, by depth along Y."""
        bmx = self.bm(g)
        front = [bmx.verts.new(self.o + Vector((x, y - depth / 2, z))) for x, z in pts]
        back = [bmx.verts.new(self.o + Vector((x, y + depth / 2, z))) for x, z in pts]
        bmx.faces.new(front[::-1])
        bmx.faces.new(back)
        n = len(pts)
        for i in range(n):
            j = (i + 1) % n
            bmx.faces.new((front[i], front[j], back[j], back[i]))

    def prism_xy(self, g, pts, z, h):
        """Extrude a polygon in the XY plane from z to z+h."""
        bmx = self.bm(g)
        lo = [bmx.verts.new(self.o + Vector((x, y, z))) for x, y in pts]
        hi = [bmx.verts.new(self.o + Vector((x, y, z + h))) for x, y in pts]
        bmx.faces.new(lo[::-1])
        bmx.faces.new(hi)
        n = len(pts)
        for i in range(n):
            j = (i + 1) % n
            bmx.faces.new((lo[i], lo[j], hi[j], hi[i]))

    def text(self, g, body, c, size, depth=0.4, facing_neg_y=True, back=False, grow=0.0, max_w=None, font=None, res=2):
        """3D text centred on c. back=True faces +Y. grow thickens glyphs (outline layer). max_w shrinks to fit."""
        cu = bpy.data.curves.new("tmp_text", type='FONT')
        if font:
            cu.font = bpy.data.fonts.load(font, check_existing=True)
        cu.body = body
        cu.size = size
        cu.extrude = depth / 2
        cu.offset = grow
        cu.bevel_depth = 0.0  # bevels multiply glyph tris; flat extrusion keeps signs low-poly
        cu.bevel_resolution = 0
        cu.resolution_u = res
        cu.align_x = 'CENTER'
        cu.align_y = 'CENTER'
        ob = bpy.data.objects.new("tmp_text", cu)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        ev = ob.evaluated_get(dg)
        me = ev.to_mesh()
        tmp = bmesh.new()
        tmp.from_mesh(me)
        ev.to_mesh_clear()
        xs = [v.co.x for v in tmp.verts] or [0]
        ys = [v.co.y for v in tmp.verts] or [0]
        k = min(1.0, max_w / (max(xs) - min(xs))) if max_w and max(xs) > min(xs) else 1.0
        # centre on the real glyph bounds (align_y CENTER is only approximate)
        tmp.transform(Matrix.Translation((-(max(xs) + min(xs)) / 2 * k, -(max(ys) + min(ys)) / 2 * k, 0))
                      @ Matrix.Diagonal((k, k, 1, 1)))
        rx = Matrix.Rotation(math.radians(90), 4, 'X') if facing_neg_y else I4
        if back:
            rx = Matrix.Rotation(math.pi, 4, 'Z') @ rx
        tmp.transform(Matrix.Translation(self.o + Vector(c)) @ rx)
        tm = bpy.data.meshes.new("tmp")
        tmp.to_mesh(tm)
        tmp.free()
        self.bm(g).from_mesh(tm)
        self.__dict__.setdefault("text_groups", set()).add(g)
        bpy.data.meshes.remove(tm)
        bpy.data.objects.remove(ob, do_unlink=True)
        bpy.data.curves.remove(cu)
        return k


def material(key):
    mat = bpy.data.materials.get("FAV_" + key) or bpy.data.materials.new("FAV_" + key)
    mat.use_nodes = True
    rgb = tuple(lin(c) for c in PALETTE[key])
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = 0.75
    if key in ("Lamp", "SignNeon", "Flame"):
        bsdf.inputs["Emission Color"].default_value = (*rgb, 1)
        bsdf.inputs["Emission Strength"].default_value = 2.0
    mat.diffuse_color = (*rgb, 1)
    return mat


BEVEL = ("WoodLight", "WoodMid", "WoodDark", "Plank", "Stone", "Concrete", "ConcreteDark", "RoofRust",
         "RoofTeal", "MetalGrey", "MetalDark", "MetalPurple", "Orange", "Red", "White",
         "ContainerRed", "ContainerBlue", "ContainerGreen")


def collection(name):
    col = bpy.data.collections.get(name)
    if not col:
        col = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(col)
    return col


def clear_asset(col, asset):
    for o in list(col.objects):
        if o.name.split("__")[0] == asset:
            me = o.data
            bpy.data.objects.remove(o, do_unlink=True)
            if me and me.users == 0:
                bpy.data.meshes.remove(me)


def text_width(body, size, font):
    """Glyph-bounds width of a text line, measured on a throwaway curve."""
    cu = bpy.data.curves.new("tmp_w", type='FONT')
    cu.font = bpy.data.fonts.load(font, check_existing=True)
    cu.body, cu.size = body, size
    ob = bpy.data.objects.new("tmp_w", cu)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.update()
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    me = ev.to_mesh()
    xs = [v.co.x for v in me.vertices] or [0]
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.curves.remove(cu)
    return max(xs) - min(xs)


def sign_text(b, segs, c, size, max_w, both=False, depth=0.55, font=None, off=0.3):
    """One centred line made of (word, colour) segments, on the -Y face (and +Y face when both)."""
    font = font or FONT_BOLD
    if isinstance(segs, str):
        segs = [(segs, "SignWhite")]
    gap = size * 0.32
    ws = [text_width(t, size, font) for t, _ in segs]
    total = sum(ws) + gap * (len(segs) - 1)
    k = min(1.0, max_w / total)
    cx, cy, cz = c
    x = -total * k / 2
    for (t, g), w in zip(segs, ws):
        dx = x + w * k / 2
        for back in ((False, True) if both else (False,)):
            s = 1 if back else -1
            b.text(g, t, (cx + (-dx if back else dx), cy + s * off, cz), size * k, depth=depth, back=back, font=font)
        x += (w + gap) * k


def wood_sign(b, text, c, w, h, size, both=False, seed=0, planks=("WoodMid", "Plank", "WoodMid"), frame="WoodDark"):
    """Chunky plank board in the XZ plane centred on c (thickness along Y), framed, nailed, white bold text."""
    import random
    rnd = random.Random(seed)
    cx, cy, cz = c
    b.box(frame, (cx, cy, cz), (w - 0.4, 0.5, h - 0.4))                       # back panel seen through the seams
    n = max(2, round(h / 1.7))
    ph = h / n
    for i in range(n):
        z = cz - h / 2 + ph * (i + 0.5)
        tilt = Matrix.Rotation(math.radians(rnd.uniform(-1.0, 1.0)), 4, 'Y')
        b.box(planks[(i + seed) % len(planks)], (cx + rnd.uniform(-0.2, 0.2), cy, z), (w - 0.2, 0.8, ph - 0.14), tilt)
        for sx in (-1, 1):
            for sy in ((-1, 1) if both else (-1,)):
                b.box("MetalDark", (cx + sx * (w / 2 - 0.9), cy + sy * 0.45, z), (0.3, 0.12, 0.3))
    for sz in (-1, 1):                                                           # frame
        b.box(frame, (cx, cy, cz + sz * (h / 2 + 0.3)), (w + 1.4, 1.1, 0.8))
        b.box(frame, (cx + sz * (w / 2 + 0.3), cy, cz), (0.8, 1.1, h + 1.4))
    if text:
        sign_text(b, text, (cx, cy, cz), size, w - 3.0, both)


# ---------------- sign icons: standing in the XZ plane, thickness along Y, readable from both sides ----------------
def icon_fish(b, c, L, g="FishBlue", fin="FishDark"):
    """Chunky stylised fish facing +X, total length L: lofted body, forked tail, fins, big eyes."""
    cx, cy, cz = c
    bl = L * 0.72                                   # body length; the tail takes the rest
    x0 = cx - L / 2 + L * 0.28                      # body starts where the tail ends
    T = (0.0, 0.12, 0.3, 0.5, 0.7, 0.85, 0.95)      # stations tail -> nose; half height / half width per station
    HH = (0.07, 0.11, 0.22, 0.28, 0.27, 0.21, 0.12)
    HW = (0.035, 0.055, 0.10, 0.13, 0.13, 0.10, 0.06)
    SEG = 10
    bmx = b.bm(g)
    rings = []
    for t, hh, hw in zip(T, HH, HW):
        x = x0 + t * bl
        rings.append([bmx.verts.new(b.o + Vector((x, cy + math.sin(a) * hw * L, cz + math.cos(a) * hh * L)))
                      for a in [i / SEG * math.tau for i in range(SEG)]])
    nose = bmx.verts.new(b.o + Vector((x0 + bl, cy, cz - 0.02 * L)))
    for r0, r1 in zip(rings, rings[1:]):
        for i in range(SEG):
            j = (i + 1) % SEG
            bmx.faces.new((r0[i], r0[j], r1[j], r1[i]))
    for i in range(SEG):
        bmx.faces.new((rings[-1][i], rings[-1][(i + 1) % SEG], nose))
    bmx.faces.new(rings[0][::-1])                   # closed shell, so recalc_face_normals orients it
    th = L * 0.05
    b.prism_xz(fin, [(x0 + 0.04 * L, cz + 0.03 * L), (x0 - 0.2 * L, cz + 0.27 * L), (x0 - 0.28 * L, cz + 0.24 * L),
                     (x0 - 0.16 * L, cz), (x0 - 0.28 * L, cz - 0.24 * L), (x0 - 0.2 * L, cz - 0.27 * L),
                     (x0 + 0.04 * L, cz - 0.03 * L)], cy, th)                          # forked tail
    b.prism_xz(fin, [(x0 + 0.3 * bl, cz + 0.2 * L), (x0 + 0.62 * bl, cz + 0.25 * L),
                     (x0 + 0.22 * bl, cz + 0.4 * L)], cy, th)                          # dorsal fin
    b.prism_xz(fin, [(x0 + 0.35 * bl, cz - 0.2 * L), (x0 + 0.55 * bl, cz - 0.22 * L),
                     (x0 + 0.3 * bl, cz - 0.33 * L)], cy, th)                          # belly fin
    ex, ez = x0 + 0.8 * bl, cz + 0.06 * L
    for s in (-1, 1):
        b.prism_xz(fin, [(x0 + 0.58 * bl, cz - 0.04 * L), (x0 + 0.4 * bl, cz - 0.1 * L), (x0 + 0.46 * bl, cz + 0.01 * L)],
                   cy + s * 0.125 * L, th * 0.6)                                       # side fins
        b.ico("White", (ex, cy + s * 0.105 * L, ez), 0.065 * L, (1, 0.55, 1), 0, sub=1)
        b.ico("Black", (ex + 0.012 * L, cy + s * 0.13 * L, ez), 0.035 * L, (1, 0.5, 1), 0, sub=1)


def _spin_y(b, fn, c, deg):
    """Run fn, then rotate only what it added about the Y axis through c (local coords)."""
    before = {g: len(bm.verts) for g, bm in b.groups.items()}
    fn()
    M = (Matrix.Translation(b.o + Vector(c)) @ Matrix.Rotation(math.radians(deg), 4, 'Y')
         @ Matrix.Translation(-(b.o + Vector(c))))
    for g, bm in b.groups.items():
        bm.verts.ensure_lookup_table()
        for v in bm.verts[before.get(g, 0):]:
            v.co = M @ v.co


def icon_wrench(b, c, L, deg=-35):
    """Open-end wrench of length L."""
    cx, cy, cz = c

    def build():
        b.box("Steel", (cx, cy, cz), (L * 0.62, 0.7, L * 0.13))
        b.cyl("Steel", (cx - L * 0.36, cy, cz), L * 0.15, 0.8, 6, rot=Matrix.Rotation(math.radians(90), 4, 'X'))
        b.cyl("MetalDark", (cx - L * 0.36, cy, cz), L * 0.06, 0.9, 6, rot=Matrix.Rotation(math.radians(90), 4, 'X'))
        b.box("Steel", (cx + L * 0.33, cy, cz), (L * 0.1, 0.8, L * 0.3))
        for s in (-1, 1):
            b.box("Steel", (cx + L * 0.42, cy, cz + s * L * 0.11), (L * 0.16, 0.8, L * 0.08))
    _spin_y(b, build, c, deg)


def icon_sword(b, c, L, deg):
    cx, cy, cz = c

    def build():
        b.box("Steel", (cx, cy, cz + L * 0.12), (L * 0.11, 1.5, L * 0.7))   # thicker than the shield so it shows on both faces
        b.prism_xz("Steel", [(cx - L * 0.055, cz + L * 0.47), (cx + L * 0.055, cz + L * 0.47), (cx, cz + L * 0.58)], cy, 1.5)
        b.box("Gold", (cx, cy, cz - L * 0.24), (L * 0.36, 1.7, L * 0.07))
        b.box("WoodDark", (cx, cy, cz - L * 0.34), (L * 0.08, 1.5, L * 0.16))
        b.ico("Gold", (cx, cy, cz - L * 0.45), L * 0.06, (1, 2.2, 1), 0, sub=1)
    _spin_y(b, build, c, deg)


def icon_shield(b, c, s):
    """Red shield with gold rim and two crossed swords, height ~2s."""
    cx, cy, cz = c
    pts = lambda k: [(cx - s * k, cz + 0.7 * s * k), (cx + s * k, cz + 0.7 * s * k), (cx + s * k, cz - 0.1 * s * k),
                     (cx, cz - s * k), (cx - s * k, cz - 0.1 * s * k)]
    b.prism_xz("Gold", pts(1.15), cy, 0.7)
    b.prism_xz("ShieldRed", pts(1.0), cy, 1.0)
    for d in (45, -45):
        icon_sword(b, (cx, cy, cz - 0.05 * s), s * 1.9, d)


def icon_trophy(b, c, s):
    """Gold cup on a plinth, height ~2s."""
    cx, cy, cz = c
    b.box("WoodDark", (cx, cy, cz - 0.85 * s), (0.9 * s, 0.9 * s, 0.3 * s))
    b.box("Gold", (cx, cy, cz - 0.62 * s), (0.6 * s, 0.6 * s, 0.18 * s))
    b.cyl("Gold", (cx, cy, cz - 0.38 * s), 0.1 * s, 0.35 * s, 8)
    b.cyl("Gold", (cx, cy, cz + 0.25 * s), 0.22 * s, 0.95 * s, 10, r2=0.62 * s)
    b.cyl("Amber", (cx, cy, cz + 0.73 * s), 0.55 * s, 0.03 * s, 10)
    for sx in (-1, 1):
        b.ring("Gold", (cx + sx * 0.6 * s, cy, cz + 0.32 * s), 0.25 * s, 0.07 * s, 8, axis="Y")


def finish(b, col, bevel=0.12, recalc=True):
    clear_asset(col, b.name)
    tris = 0
    for g, bmx in b.groups.items():
        name = f"{b.name}__{g}"
        me = bpy.data.meshes.new(name)
        if recalc and g not in getattr(b, "text_groups", ()):  # text shells aren't closed; recalc flips them at random
            bmesh.ops.recalc_face_normals(bmx, faces=bmx.faces)
        for f in bmx.faces:
            f.smooth = False  # flat normals: smooth-flagged text faces imported into Roblox with smeared shading
        bmx.to_mesh(me)
        bmx.free()
        me.materials.append(material(g))
        ob = bpy.data.objects.new(name, me)
        col.objects.link(ob)
        if g in BEVEL and bevel > 0:
            m = ob.modifiers.new("Bevel", "BEVEL")
            m.width = bevel
            m.segments = 1
            m.limit_method = "ANGLE"
        dg = bpy.context.evaluated_depsgraph_get()
        ev = ob.evaluated_get(dg).to_mesh()
        ev.calc_loop_triangles()
        n = len(ev.loop_triangles)
        ob.evaluated_get(dg).to_mesh_clear()
        assert n < 18000, f"{name} has {n} tris"
        tris += n
    b.groups = {}
    return tris
