# Lamp_Post: wooden post with a glowing lantern on top. Run after fav_lib with COL set. Origin = ground centre.
import math
from mathutils import Matrix

b = B("Lamp_Post", (1600, 0, 0))
b.box("Stone", (0, 0, 0.3), (1.7, 1.7, 0.6))                       # plinth
b.box("WoodDark", (0, 0, 0.95), (1.15, 1.15, 0.8))                 # foot
b.cyl("WoodDark", (0, 0, 1.45), 0.75, 0.3, 4, 0.5, rot=Matrix.Rotation(math.radians(45), 4, 'Z'))
b.box("WoodMid", (0, 0, 4.6), (0.62, 0.62, 6.2))                   # post
for z in (2.4, 7.2):
    b.box("WoodDark", (0, 0, z), (0.8, 0.8, 0.3))                  # collars
b.cyl("WoodDark", (0, 0, 7.75), 0.45, 0.8, 4, 0.8, rot=Matrix.Rotation(math.radians(45), 4, 'Z'))
# lantern
b.box("MetalDark", (0, 0, 8.25), (1.5, 1.5, 0.25))                 # bottom plate
b.box("Lamp", (0, 0, 9.15), (1.05, 1.05, 1.55))                    # glowing panes
for sx in (-1, 1):
    for sy in (-1, 1):
        b.box("MetalDark", (sx * 0.6, sy * 0.6, 9.15), (0.18, 0.18, 1.7))
for sx in (-1, 1):   # cross bars on each face
    b.box("MetalDark", (sx * 0.56, 0, 9.15), (0.08, 1.1, 0.12))
    b.box("MetalDark", (0, sx * 0.56, 9.15), (1.1, 0.08, 0.12))
b.box("MetalDark", (0, 0, 10.05), (1.6, 1.6, 0.25))                # top plate
b.cyl("MetalDark", (0, 0, 10.6), 1.2, 0.85, 4, 0.18, rot=Matrix.Rotation(math.radians(45), 4, 'Z'))
b.cyl("MetalDark", (0, 0, 11.15), 0.12, 0.3, 6)
b.ico("MetalDark", (0, 0, 11.4), 0.2, jit=0, sub=1)
LAMP_TRIS = finish(b, COL, bevel=0.05)
