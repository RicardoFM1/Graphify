# Renders a preview of a target point without touching the user's camera/objects for long.
# Expects PREVIEW_TARGET, PREVIEW_CAM, PREVIEW_PATH in globals.
import bpy, math
from mathutils import Vector

sc = bpy.context.scene
pc = bpy.data.collections.get("_Preview") or bpy.data.collections.new("_Preview")
if pc.name not in sc.collection.children:
    sc.collection.children.link(pc)
for o in list(pc.objects):
    bpy.data.objects.remove(o, do_unlink=True)
cam = bpy.data.objects.new("PreviewCam", bpy.data.cameras.new("PreviewCam"))
pc.objects.link(cam)
cam.location = Vector(PREVIEW_CAM)
cam.rotation_euler = (Vector(PREVIEW_TARGET) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = 35
cam.data.clip_end = 2000
sun = bpy.data.objects.new("PreviewSun", bpy.data.lights.new("PreviewSun", "SUN"))
pc.objects.link(sun)
sun.data.energy = 4
sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
prev_cam = sc.camera
cube = bpy.data.objects.get("Cube")
prev_hide = cube.hide_render if cube else None
if cube:
    cube.hide_render = True
sc.camera = cam
sc.render.resolution_x, sc.render.resolution_y = 1280, 900
sc.render.resolution_percentage = 60
sc.render.filepath = PREVIEW_PATH
bpy.ops.render.render(write_still=True)
sc.camera = prev_cam
if cube:
    cube.hide_render = prev_hide
for o in list(pc.objects):
    bpy.data.objects.remove(o, do_unlink=True)
bpy.data.collections.remove(pc)
