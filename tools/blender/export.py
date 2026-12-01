# Headless .blend -> GLB (skin + all actions) for Indemma.
# Usage: blender -b file.blend -P export.py -- /abs/out.glb [--only=Obj1,Obj2] [--tex=Mat=image.png,...]
#   --only   export just these objects (e.g. the rig and its mesh, dropping ground planes/lights)
#   --tex    the image to put on a material's base colour, by material name; without it, a material
#            whose base colour has no image gets the file's image whose name contains the material's
#            name (skipping normal, spec, AO and roughness maps), if the mesh has UVs
import bpy, sys, time, os
args = sys.argv[sys.argv.index("--") + 1:]
out = args[0]
only = next((a.split("=", 1)[1].split(",") for a in args if a.startswith("--only=")), None)
tex = dict(kv.split("=", 1) for a in args if a.startswith("--tex=") for kv in a.split("=", 1)[1].split(","))
print("BLENDER", bpy.app.version_string)
for ob in bpy.data.objects:
    extra = ""
    if ob.type == "ARMATURE":
        extra = f" bones={len(ob.data.bones)} action={ob.animation_data.action.name if ob.animation_data and ob.animation_data.action else None}"
    if ob.type == "MESH":
        extra = f" verts={len(ob.data.vertices)} polys={len(ob.data.polygons)} mods={[m.type for m in ob.modifiers]}"
    print(f"OBJ {ob.name} {ob.type} parent={ob.parent.name if ob.parent else None}{extra}")
print("ACTIONS", [(a.name, tuple(round(f) for f in a.frame_range), a.users) for a in bpy.data.actions])

# Some old files parent the armature to its own skinned mesh (dragon-2_80.blend). glTF wants the
# armature above the mesh: swap the relation, keeping world transforms.
for mesh in [o for o in bpy.data.objects if o.type == "MESH"]:
    for mod in mesh.modifiers:
        arm = getattr(mod, "object", None) if mod.type == "ARMATURE" else None
        if arm is not None and arm.parent == mesh:
            mw, aw = mesh.matrix_world.copy(), arm.matrix_world.copy()
            arm.parent = None; arm.matrix_world = aw
            mesh.parent = arm; mesh.matrix_parent_inverse = arm.matrix_world.inverted(); mesh.matrix_world = mw
            print(f"FIX reparented {mesh.name} under {arm.name}")

# The glTF exporter reads only Principled BSDF. Old files (Blender Internal, or 2.7x Diffuse BSDF
# trees) come out white: their colour sits on a Diffuse BSDF, and their images were in texture slots
# the 2.8 conversion dropped, leaving the images in the file but linked to nothing. Give each such
# material a Principled BSDF with the diffuse colour, and an Image Texture on its base colour.
NOT_COLOUR = ("norm", "spec", "ao", "rough", "metal", "bump", "height", "disp")
def find_image(mat):
    if mat.name in tex:
        # Always a fresh load from disk: a packed datablock can carry other pixels than the file
        # its path names (the Forest Monster's "skin_dieing.png" points at tree.png).
        return bpy.data.images.load(os.path.abspath(tex[mat.name]), check_existing=False)
    want = mat.name.lower()
    for img in bpy.data.images:
        base = os.path.basename(img.filepath).lower()
        if want in base and not any(w in base for w in NOT_COLOUR) and img.size[0] > 0:
            return img
    return None
# Files saved by Blender Internal keep a render engine the exporter's material reader does not know.
print("ENGINE", bpy.context.scene.render.engine)
if bpy.context.scene.render.engine not in ("CYCLES", "BLENDER_EEVEE_NEXT", "BLENDER_EEVEE", "BLENDER_WORKBENCH"):
    bpy.context.scene.render.engine = "CYCLES"
    print("FIX render engine -> CYCLES")
exported = [o for o in bpy.data.objects if o.type == "MESH" and (not only or o.name in only)]
for mesh in exported:
    for slot in mesh.material_slots:
        mat = slot.material
        if mat is None or not mat.use_nodes or mat.node_tree is None:
            continue
        nodes, links = mat.node_tree.nodes, mat.node_tree.links
        output = next((n for n in nodes if n.type == "OUTPUT_MATERIAL" and n.is_active_output), None) or \
                 next((n for n in nodes if n.type == "OUTPUT_MATERIAL"), None)
        if output is None:
            continue
        # One output only, and ours the active one: the exporter reads the active output, and old
        # files carry a second output (Blender Internal's) that may still be the active one.
        keep = output.name
        for name in [n.name for n in nodes if n.type == "OUTPUT_MATERIAL" and n.name != keep]:
            nodes.remove(nodes[name])
        output = nodes[keep]          # removing nodes stales Python references to the others
        output.is_active_output = True
        output.target = "ALL"
        shader = next((l.from_node for l in links if l.to_node == output and l.to_socket.name == "Surface"), None)
        if shader is None or shader.type != "BSDF_PRINCIPLED":
            principled = nodes.new("ShaderNodeBsdfPrincipled")
            if shader is not None and "Color" in shader.inputs:
                principled.inputs["Base Color"].default_value = shader.inputs["Color"].default_value
                for l in list(links):
                    if l.to_node == shader and l.to_socket.name == "Color":
                        links.new(l.from_socket, principled.inputs["Base Color"])
            for l in list(links):
                if l.to_node == output and l.to_socket.name == "Surface":
                    links.remove(l)
            links.new(principled.outputs["BSDF"], output.inputs["Surface"])
            print(f"FIX {mat.name}: {shader.type if shader else 'nothing'} -> Principled BSDF")
            shader = principled
        base = shader.inputs["Base Color"]
        if not base.is_linked and mesh.data.uv_layers:
            img = find_image(mat)
            if img is not None:
                node = nodes.new("ShaderNodeTexImage"); node.image = img
                links.new(node.outputs["Color"], base)
                print(f"FIX {mat.name}: base colour <- {img.name} ({img.filepath})")
                # An image with an alpha channel is a cutout (leaf cards): the exporter writes
                # alphaMode MASK when a Round node sits between the image's alpha and the shader's.
                if img.depth == 32 and img.alpha_mode != "NONE" and "Alpha" in shader.inputs and not shader.inputs["Alpha"].is_linked:
                    rnd = nodes.new("ShaderNodeMath"); rnd.operation = "ROUND"
                    links.new(node.outputs["Alpha"], rnd.inputs[0]); links.new(rnd.outputs[0], shader.inputs["Alpha"])
                    print(f"FIX {mat.name}: alpha cutout from {img.name}")

for mesh in exported:
    for slot in mesh.material_slots:
        mat = slot.material
        if mat is not None and mat.use_nodes and mat.node_tree:
            print("MAT", mat.name, "outputs", [(n.name, n.is_active_output, n.target) for n in mat.node_tree.nodes if n.type == "OUTPUT_MATERIAL"],
                  "links", [(l.from_node.name, l.to_node.name, l.to_socket.name) for l in mat.node_tree.links])

if only:
    for ob in bpy.context.view_layer.objects:
        ob.select_set(ob.name in only)
t = time.time()
res = bpy.ops.export_scene.gltf(
    filepath=out,
    export_format="GLB",
    use_selection=bool(only),
    export_apply=False,          # keep the armature modifier as a skin (True bakes all modifiers)
    export_skins=True,
    export_def_bones=False,      # creature rigs: keep every bone
    export_animations=True,
    export_animation_mode="ACTIONS",
    export_force_sampling=True,  # bakes constraint (IK) driven motion into keys
    export_frame_range=False,    # each action at its own range
    export_yup=True,
    export_materials="EXPORT",
)
print("EXPORT", res, f"{time.time()-t:.2f}s ->", out)
