# Headless MPFB2 human -> game-ready GLB (skin, deform bones only, no animations).
#
#   blender -b -P make_human.py -- --out=/abs/dwarf.glb --height=1.25 \
#       --macros=gender:1,age:0.6,muscle:0.9,weight:0.9,height:0,proportions:0.3 \
#       [--rig=game_engine] [--proxy=proxy741|none] [--decimate=0.15] [--color=0.8,0.6,0.5]
#
# --proxy=none keeps MPFB's base mesh (13k quads); --decimate collapses whatever body is exported.
import bpy, sys, time, resource, addon_utils

T0 = time.time()
args = dict(a.lstrip("-").split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
OUT = args["out"]
RIG = args.get("rig", "game_engine")
PROXY = args.get("proxy", "proxy741")
TARGET_HEIGHT = float(args["height"]) if "height" in args else None
DECIMATE = float(args["decimate"]) if "decimate" in args else None
COLOR = [float(c) for c in args.get("color", "0.80,0.62,0.52").split(",")] + [1.0]
macros = {"gender": 0.5, "age": 0.5, "muscle": 0.5, "weight": 0.5, "proportions": 0.5,
          "height": 0.5, "cupsize": 0.5, "firmness": 0.5,
          "race": {"asian": 0.33, "caucasian": 0.33, "african": 0.33}}
for pair in filter(None, args.get("macros", "").split(",")):
    key, value = pair.split(":")
    (macros["race"] if key in macros["race"] else macros)[key] = float(value)

MODULE = "bl_ext.blender_org.mpfb"
print("ADDON_ENABLE", bpy.ops.preferences.addon_enable(module=MODULE), addon_utils.check(MODULE))
from bl_ext.blender_org.mpfb.services.humanservice import HumanService
from bl_ext.blender_org.mpfb.services.objectservice import ObjectService

def clear_scene():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials):
        for block in list(coll):
            if block.users == 0:
                coll.remove(block)

def evaluated_z_extent(ob):
    deps = bpy.context.evaluated_depsgraph_get()
    mesh = ob.evaluated_get(deps).to_mesh()
    zs = [(ob.matrix_world @ v.co).z for v in mesh.vertices]
    ob.evaluated_get(deps).to_mesh_clear()
    return min(zs), max(zs)

def evaluated_triangles(ob):
    deps = bpy.context.evaluated_depsgraph_get()
    mesh = ob.evaluated_get(deps).to_mesh()
    mesh.calc_loop_triangles()
    count = len(mesh.loop_triangles)
    ob.evaluated_get(deps).to_mesh_clear()
    return count

def build(scale):
    clear_scene()
    info = HumanService._create_default_human_info_dict()
    info["phenotype"] = macros
    info["rig"] = RIG
    info["proxy"] = "" if PROXY == "none" else PROXY + ".proxy"
    info["name"] = "Human"
    settings = HumanService.get_default_deserialization_settings()
    settings.update(scale=scale, subdiv_levels=0, load_clothes=False, override_skin_model="NONE")
    return HumanService.deserialize_from_dict(info, settings)

def visible_body(basemesh):
    # With a proxy, the base mesh is masked away entirely: measure the proxy.
    return ObjectService.find_object_of_type_amongst_nearest_relatives(basemesh, "Proxymeshes") or basemesh

scale = 0.1
basemesh = build(scale)
low, high = evaluated_z_extent(visible_body(basemesh))
print(f"HEIGHT natural {high - low:.3f} m (macros {macros})")
if TARGET_HEIGHT:
    scale = 0.1 * TARGET_HEIGHT / (high - low)
    basemesh = build(scale)
    low, high = evaluated_z_extent(visible_body(basemesh))
    print(f"HEIGHT rebuilt at scale {scale:.4f}: {high - low:.3f} m")

rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
proxy = ObjectService.find_object_of_type_amongst_nearest_relatives(basemesh, "Proxymeshes")
print("OBJECTS", [(o.name, o.type, o.parent.name if o.parent else None, [m.type for m in o.modifiers]) for o in bpy.data.objects])
base_mask = [m for m in basemesh.modifiers if m.type == "MASK" and m.invert_vertex_group]
for m in base_mask: m.show_viewport = False
print("TRIS basemesh (helpers masked)", evaluated_triangles(basemesh), "proxy", evaluated_triangles(proxy) if proxy else None)

body = basemesh
if proxy is not None:
    bpy.data.objects.remove(basemesh, do_unlink=True)
    body = proxy
else:
    # Bake away the helper geometry (the MASK modifier) and the shape keys so the body is plain.
    bpy.context.view_layer.objects.active = body
    if body.data.shape_keys:
        body.shape_key_add(name="final", from_mix=True)
        for key in list(body.data.shape_keys.key_blocks):
            if key.name != "final":
                body.shape_key_remove(key)
        body.shape_key_remove(body.data.shape_keys.key_blocks["final"])
    for mod in list(body.modifiers):
        if mod.type == "MASK":
            bpy.ops.object.modifier_apply(modifier=mod.name)
    # Helper vertex groups would otherwise be exported as (unused) extra skin joints? No: glTF only
    # takes groups named after bones, but drop them to keep the file small.
    bone_names = {b.name for b in rig.data.bones}
    for group in list(body.vertex_groups):
        if group.name not in bone_names:
            body.vertex_groups.remove(group)
body.name = "Body"

if DECIMATE:
    before = evaluated_triangles(body)
    mod = body.modifiers.new("Decimate", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = DECIMATE
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.modifier_move_to_index(modifier=mod.name, index=0)  # before the armature
    bpy.ops.object.modifier_apply(modifier=mod.name)
    print(f"DECIMATE ratio {DECIMATE}: tris {before} -> {evaluated_triangles(body)}")

# Flat shading, one plain material.
for poly in body.data.polygons:
    poly.use_smooth = False
material = bpy.data.materials.new("Skin")
material.diffuse_color = COLOR
material.use_nodes = True
material.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = COLOR
body.data.materials.clear()
body.data.materials.append(material)

deform = [b.name for b in rig.data.bones if b.use_deform]
print("BONES all", len(rig.data.bones), "deform", len(deform))
print("DEFORM_BONES", " ".join(f"{b.name}<{b.parent.name if b.parent else '-'}" for b in rig.data.bones if b.use_deform))
print("TRIS exported body", evaluated_triangles(body), "verts", len(body.data.vertices))

bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
body.select_set(True)
bpy.context.view_layer.objects.active = rig
t = time.time()
print("EXPORT", bpy.ops.export_scene.gltf(
    filepath=OUT,
    export_format="GLB",
    use_selection=True,
    export_apply=True,           # bake remaining modifiers (the armature one is kept as the skin)
    export_skins=True,
    export_def_bones=True,       # deform bones only
    export_animations=False,
    export_morph=False,
    export_yup=True,
    export_materials="EXPORT",
), f"{time.time() - t:.2f}s", OUT)
print(f"TIMING total {time.time() - T0:.1f}s in-script; peak RSS {resource.getrusage(resource.RUSAGE_SELF).ru_maxrss / 1024:.0f} MB")
