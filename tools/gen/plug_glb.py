import bpy
import bmesh
import math

# Malla del plug de la Sex Shop Pulse: perfil torneado (base aleta -> cuello -> bulbo -> punta).
# Se exporta a GLB para usarla como asset del personaje en Godot.

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()

mesh = bpy.data.meshes.new("ButtPlug")
obj = bpy.data.objects.new("ButtPlug", mesh)
bpy.context.collection.objects.link(obj)
bpy.context.view_layer.objects.active = obj
obj.select_set(True)

bm = bmesh.new()
profile = [
    (0.000, 0.000),
    (0.032, 0.000),
    (0.024, 0.012),
    (0.016, 0.040),
    (0.014, 0.070),
    (0.030, 0.100),
    (0.046, 0.135),
    (0.040, 0.170),
    (0.022, 0.200),
    (0.000, 0.215),
]
verts = [bm.verts.new((r, 0.0, h)) for (r, h) in profile]
edges = []
for i in range(len(verts) - 1):
    edges.append(bm.edges.new((verts[i], verts[i + 1])))
bmesh.ops.spin(bm, geom=verts + edges, axis=(0.0, 0.0, 1.0), cent=(0.0, 0.0, 0.0),
               angle=math.tau, steps=18, use_merge=True, use_duplicate=False)
bm.to_mesh(mesh)
bm.free()
for p in mesh.polygons:
    p.use_smooth = True

OUT = r"C:\Users\Usuario\Documents\games\pulse\source\game\assets\models\plug.glb"
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True)
print("PLUG GLB EXPORTED:", OUT)