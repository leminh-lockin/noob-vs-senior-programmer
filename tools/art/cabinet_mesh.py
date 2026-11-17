"""Render and export one of six cabinet silhouettes."""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
out = Path(args[0])
out.mkdir(parents=True, exist_ok=True)
variant = int(args[1]) if len(args) > 1 else 0
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)

def material(name, color):
    value = bpy.data.materials.new(name)
    value.diffuse_color = (*color, 1)
    value.use_nodes = True
    value.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value = (*color, 1)
    return value

ink = material("Ink", (.045, .02, .012))
cream = material("Ivory enamel", (.92, .71, .44))
amber = material("Amber enamel", (.95, .35, .018))
oxide = material("Oxide red", (.43, .061, .033))
width, bevel = [(1.65, .08), (1.8, .12), (1.72, .17), (1.85, .07), (1.55, .14), (1.75, .095)][variant]

def block(name, loc, dimensions, mat, edge=bevel):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    mesh = bpy.context.object
    mesh.name = name
    mesh.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    mesh.data.materials.append(mat)
    if edge:
        modifier = mesh.modifiers.new("Stamped edge", "BEVEL")
        modifier.width = edge
        modifier.segments = 2
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    return mesh

block("Pedestal", (0, 0, .68), (width, .95, 1.37), oxide)
block("Kickplate", (0, -.49, .32), (width*.85, .09, .55), ink)
block("Screen housing", (0, .08, 1.79), (width, .81, 1.2), amber)
block("Enamel bezel", (0, -.37, 1.82), (width*.84, .14, .83), cream)
block("Screen face", (0, -.46, 1.85), (width*.71, .08, .63), ink)
for k in range(3):
    block("Scanline", (-.22, -.509, 1.70+k*.115), (.48-k*.08, .024, .035), amber, .008)
deck = block("Control deck", (0, -.49, 1.29), (width, .57, .19), cream)
deck.rotation_euler.x = -.14
for j in range(3):
    block("Key cap", (-.33+j*.32, -.59, 1.413), (.18, .17, .07), oxide if j else amber, .025)
for side in [-1, 1]:
    block("Side reinforcement", (side*width*.51, 0, .73), (.08, 1.02, 1.31), ink, .02)

meshes = [object for object in bpy.context.scene.objects if object.type == "MESH"]
triangles = sum(len(poly.vertices)-2 for mesh in meshes for poly in mesh.data.polygons)
assert triangles < 10000, triangles
bpy.ops.object.select_all(action="DESELECT")
for mesh in meshes:
    mesh.select_set(True)
prefix = out / f"cabinet-{variant}"
bpy.ops.export_scene.fbx(filepath=str(prefix.with_suffix(".fbx")), use_selection=True, object_types={"MESH"})
print("CABINET_TRIANGLES", triangles)

block("Backdrop", (0, 0, -.07), (200, 200, .1), ink, 0)
def aim(object, target):
    object.rotation_euler = (Vector(target)-object.location).to_track_quat("-Z", "Y").to_euler()
bpy.ops.object.camera_add(location=(3.6, -5.8, 3.25))
camera = bpy.context.object
aim(camera, (0, 0, 1.15))
camera.data.type = "ORTHO"
camera.data.ortho_scale = 3.55
for loc, power, tint in [((1, -4, 5), 460, (1, .78, .53)), ((-3, -1, 3), 380, (1, .92, .73)), ((3, 3, 4), 650, (1, .5, .2))]:
    bpy.ops.object.light_add(type="AREA", location=loc)
    light = bpy.context.object
    light.data.energy = power
    light.data.color = tint
    light.data.shape = "DISK"
    light.data.size = 3.5
    aim(light, (0, 0, 1))
scene = bpy.context.scene
scene.camera = camera
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 400
scene.render.resolution_y = 400
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = str(prefix.with_suffix(".png"))
bpy.ops.render.render(write_still=True)
