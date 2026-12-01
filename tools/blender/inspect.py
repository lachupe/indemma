"""Prints what a .blend or imported scene holds: each object (type, parent, collections, size), its modifiers, vertex
groups, materials and animation tracks. No flags; writes nothing.

    $BLENDER_BIN -b FILE.blend -P tools/blender/inspect.py
"""
import bpy
for ob in bpy.data.objects:
    print("OBJ", ob.name, ob.type, "parent=", ob.parent.name if ob.parent else None, "ptype=", ob.parent_type, "hide_render=", ob.hide_render, "coll=", [c.name for c in ob.users_collection], "dims=", tuple(round(v,2) for v in ob.dimensions))
    for m in ob.modifiers:
        print("   MOD", m.type, m.name, getattr(m, "object", None) and m.object.name, getattr(m,"node_group",None) and m.node_group.name)
    if ob.type=="MESH": print("   vgroups", len(ob.vertex_groups), "mats", [s.material.name if s.material else None for s in ob.material_slots])
    if ob.animation_data:
        ad=ob.animation_data; print("   anim action", ad.action, "tracks", [(t.name,[s.action.name for s in t.strips]) for t in ad.nla_tracks])
