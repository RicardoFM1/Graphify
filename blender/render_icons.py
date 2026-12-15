# Vehicle icons (TASKS V-03): 512x512 transparent PNG per vehicle, 3/4 front view, same light for all.
# Run after build_vehicles.py (needs the FAV_Vehicles collection). Writes exports/icons/<Vehicle>.png.
import bpy, math, os
from mathutils import Vector

OUT = r"D:\Fish_a_Vehicle\exports\icons"
os.makedirs(OUT, exist_ok=True)
NAMES = ["Humvee", "MilitaryTruck", "APC", "IFV", "LightTank", "HeavyTank"]
sc = bpy.context.scene
col = bpy.data.collections["FAV_Vehicles"]

saved = dict(cam=sc.camera, x=sc.render.resolution_x, y=sc.render.resolution_y, pct=sc.render.resolution_percentage,
             film=sc.render.film_transparent, path=sc.render.filepath, hidden={o.name: o.hide_render for o in bpy.data.objects})
tmp = bpy.data.collections.new("_Icons")
sc.collection.children.link(tmp)
cam = bpy.data.objects.new("IconCam", bpy.data.cameras.new("IconCam"))
cam.data.type = 'ORTHO'
tmp.objects.link(cam)
for rot, energy in (((50, 0, 140), 4.0), ((65, 0, -60), 1.5)):    # key light from front-right, soft fill
    sun = bpy.data.objects.new("IconSun", bpy.data.lights.new("IconSun", "SUN"))
    sun.data.energy = energy
    sun.rotation_euler = tuple(math.radians(a) for a in rot)
    tmp.objects.link(sun)
sc.camera = cam
sc.render.resolution_x = sc.render.resolution_y = 512
sc.render.resolution_percentage = 100
sc.render.film_transparent = True

for o in bpy.data.objects:
    if o.type == 'MESH':
        o.hide_render = True
for i, n in enumerate(NAMES):
    objs = [o for o in col.objects if o.name.startswith(n + "_")]
    for o in objs:
        o.hide_render = False
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    centre = (lo + hi) / 2
    d = Vector((0.75, 1.0, 0.62)).normalized()                       # front (+Y) three-quarter, from above
    cam.location = centre + d * 60
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    cam.data.ortho_scale = (hi - lo).length * 0.9
    sc.render.filepath = os.path.join(OUT, n + ".png")
    bpy.ops.render.render(write_still=True)
    for o in objs:
        o.hide_render = True

for name, h in saved["hidden"].items():
    if name in bpy.data.objects:
        bpy.data.objects[name].hide_render = h
sc.camera, sc.render.filepath = saved["cam"], saved["path"]
sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = saved["x"], saved["y"], saved["pct"]
sc.render.film_transparent = saved["film"]
for o in list(tmp.objects):
    bpy.data.objects.remove(o, do_unlink=True)
bpy.data.collections.remove(tmp)
