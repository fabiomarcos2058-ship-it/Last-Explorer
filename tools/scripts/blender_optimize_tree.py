# Blender (background): importa um glTF pesado, reduz a geometria e exporta GLB otimizado.
# Uso: blender -b -P blender_optimize_tree.py -- <in.gltf> <out.glb> <alvo_tris>
import bpy, sys

argv = sys.argv[sys.argv.index("--") + 1:]
src, dst, target = argv[0], argv[1], int(argv[2])

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)

meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)
total = sum(tris(o) for o in meshes)
print("INPUT", total, [(o.name, tris(o), [m.name for m in o.data.materials]) for o in meshes])

ratio = min(1.0, target / max(total, 1))
for o in meshes:
    bpy.context.view_layer.objects.active = o
    mod = o.modifiers.new("dec", "DECIMATE")
    names = " ".join(m.name.lower() for m in o.data.materials if m)
    if "leaf" in names or "leaves" in names:
        # folhas são cartões: remove cartões inteiros em vez de colapsar arestas
        mod.decimate_type = "COLLAPSE"
        mod.ratio = max(ratio * 1.6, 0.01)
        mod.use_collapse_triangulate = True
    else:
        mod.decimate_type = "COLLAPSE"
        mod.ratio = max(ratio * 0.6, 0.005)
    bpy.ops.object.modifier_apply(modifier=mod.name)

print("OUTPUT", sum(tris(o) for o in meshes))
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88)
