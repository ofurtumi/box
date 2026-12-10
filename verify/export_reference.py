# Exports the evaluated top / bottom / Clip meshes of the reference blend as STL in mm.
# Usage: Blender -b reference/box-v4end.blend --python verify/export_reference.py -- <outdir>
import bpy, sys
out = sys.argv[sys.argv.index("--") + 1]
for name in ("bottom", "top", "Clip"):
    bpy.ops.object.select_all(action='DESELECT')
    ob = bpy.data.objects[name]
    ob.hide_set(False); ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.wm.stl_export(filepath=f"{out}/ref_{name.lower()}.stl", export_selected_objects=True,
                          apply_modifiers=True, global_scale=10.0, use_scene_unit=False,
                          forward_axis='Y', up_axis='Z')
