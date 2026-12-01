"""What the clip scripts share (ARCH.21): the easing curve, the keyed envelope and the triangle budget.

Plain Python except decimate(), which imports bpy when it runs, so the others are unit-tested outside Blender
(tests/test_blender_kit.py). A script gets them by `from clip_kit import ...` after putting its own folder on sys.path.
"""


def ease(s, kind="smooth"):
    s = max(0.0, min(1.0, s))
    if kind == "in":
        return s * s * s
    if kind == "out":
        return 1 - (1 - s) ** 3
    if kind == "lin":
        return s
    return s * s * (3 - 2 * s)


def env(t, keys):
    """keys: [(time, value[, ease into this key])...] -> value at t."""
    if t <= keys[0][0]:
        return keys[0][1]
    for a, b in zip(keys, keys[1:]):
        if t <= b[0]:
            return a[1] + (b[1] - a[1]) * ease((t - a[0]) / (b[0] - a[0]), b[2] if len(b) > 2 else "smooth")
    return keys[-1][1]


def decimate(meshes, max_tris):
    """Cut the meshes to at most max_tris triangles (Decimate, collapse), skin weights kept, before anything is keyed:
    the bodies' budget (tests/creatures_smoke.gd: small animals 800, the rest about 3,000; 2026-10-09)."""
    import bpy
    total = sum(len(p.vertices) - 2 for m in meshes for p in m.data.polygons)
    if max_tris <= 0 or total <= max_tris:
        return total
    for m in meshes:
        bpy.ops.object.select_all(action="DESELECT")
        m.select_set(True)
        bpy.context.view_layer.objects.active = m
        mod = m.modifiers.new("Budget", "DECIMATE")
        mod.ratio = max_tris / total * 0.97
        bpy.ops.object.modifier_move_to_index(modifier="Budget", index=0)
        bpy.ops.object.modifier_apply(modifier="Budget")
    return sum(len(p.vertices) - 2 for m in meshes for p in m.data.polygons)
