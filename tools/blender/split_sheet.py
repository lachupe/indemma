"""Split a Meshy "kit sheet" (many props generated as one mesh, standing in rows) into one GLB per object.

    $BLENDER_BIN -b --factory-startup -P tools/blender/split_sheet.py -- SHEET.glb OUT_DIR

Splits the mesh into its connected parts, groups the parts whose front-view boxes overlap (within 4 mm on the
sheet) into objects, and writes OUT_DIR/groups.json (number, triangles, parts, x and z of the box's corner on
the sheet, width, depth, height) and OUT_DIR/objNN.glb for every object of 500 triangles or more. Each export
carries the sheet's whole texture atlas; decimate, shrink the texture (meshy_finish.py) and size it by hand
before use. Small props that stood touching come out as one "cluster" to split by hand. docs/current/assets-and-models.md, "Meshy kits".
"""
import bpy, bmesh, json, sys, os
argv = sys.argv[sys.argv.index("--") + 1:]
src, out = argv[0], argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ob = [o for o in bpy.data.objects if o.type == "MESH"][0]
me = ob.data
bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
# connected components over faces (by shared verts)
parent = list(range(len(bm.verts)))
def find(a):
    while parent[a] != a:
        parent[a] = parent[parent[a]]; a = parent[a]
    return a
for e in bm.edges:
    a, b = find(e.verts[0].index), find(e.verts[1].index)
    if a != b: parent[a] = b
comp = {}
for f in bm.faces:
    r = find(f.verts[0].index)
    c = comp.setdefault(r, {"faces": [], "min": [1e9]*3, "max": [-1e9]*3})
    c["faces"].append(f.index)
    for v in f.verts:
        for i in range(3):
            c["min"][i] = min(c["min"][i], v.co[i]); c["max"][i] = max(c["max"][i], v.co[i])
parts = list(comp.values())
print("PARTS", len(parts))
# Group parts whose boxes overlap (with a small margin) as seen along the sheet's thinnest axis: an upright sheet
# (a kit standing in rows, Blender's Y the thin depth) is grouped on X and Z; a sheet Meshy laid flat as a diorama
# (Z, up, the thin one) on X and Y.
lo = [min(p["min"][k] for p in parts) for k in range(3)]
hi = [max(p["max"][k] for p in parts) for k in range(3)]
thin = min(range(3), key=lambda k: hi[k] - lo[k])
A, B = [k for k in range(3) if k != thin]
print("PLANE", "XYZ"[A] + "XYZ"[B], "thin", "XYZ"[thin])
m = 0.004
gp = list(range(len(parts)))
def g(a):
    while gp[a] != a:
        gp[a] = gp[gp[a]]; a = gp[a]
    return a
order = sorted(range(len(parts)), key=lambda i: parts[i]["min"][A])
for ii, i in enumerate(order):
    for j in order[ii+1:]:
        if parts[j]["min"][A] > parts[i]["max"][A] + m: break
        a, b = parts[i], parts[j]
        if a["min"][B] <= b["max"][B] + m and b["min"][B] <= a["max"][B] + m:
            ri, rj = g(i), g(j)
            if ri != rj: gp[ri] = rj
groups = {}
for i, p in enumerate(parts):
    G = groups.setdefault(g(i), {"faces": [], "min": [1e9]*3, "max": [-1e9]*3, "parts": 0})
    G["faces"] += p["faces"]; G["parts"] += 1
    for k in range(3):
        G["min"][k] = min(G["min"][k], p["min"][k]); G["max"][k] = max(G["max"][k], p["max"][k])
gl = sorted(groups.values(), key=lambda G: (-round(G["max"][2], 1), G["min"][0]))
report = []
os.makedirs(out, exist_ok=True)
for n, G in enumerate(gl):
    tris = sum(len(bm.faces[f].verts) - 2 for f in G["faces"])
    size = [round(G["max"][k] - G["min"][k], 3) for k in range(3)]
    report.append({"n": n, "tris": tris, "parts": G["parts"], "x": round(G["min"][0], 3), "z": round(G["min"][2], 3), "w": size[0], "d": size[1], "h": size[2]})
json.dump(report, open(os.path.join(out, "groups.json"), "w"), indent=1)
# export the larger groups as their own GLB (texture kept), for inspection
keep = [n for n, r in enumerate(report) if r["tris"] >= 500]
for n in keep:
    G = gl[n]
    nb = bmesh.new()
    sub = bm.copy()
    fs = set(G["faces"])
    sub.faces.ensure_lookup_table()
    bmesh.ops.delete(sub, geom=[f for f in sub.faces if f.index not in fs], context="FACES")
    nm = bpy.data.meshes.new("obj%02d" % n); sub.to_mesh(nm); sub.free()
    for mat in me.materials: nm.materials.append(mat)
    no = bpy.data.objects.new("obj%02d" % n, nm); bpy.context.scene.collection.objects.link(no)
    bpy.ops.object.select_all(action="DESELECT"); no.select_set(True); bpy.context.view_layer.objects.active = no
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, "obj%02d.glb" % n), export_format="GLB", use_selection=True, export_image_format="JPEG")
    bpy.data.objects.remove(no)
print("GROUPS", len(report), "exported", len(keep))
for r in report[:60]: print("G", json.dumps(r))
