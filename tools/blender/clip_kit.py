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


def own_skin(arm, meshes, found_legs):
    """Every vertex of a leg or a head keeps only the bones near it: a weight on a leg's or a head's bone, or any weight
    below the thigh of a leg under the body, goes when its bone lies further off than the nearest one by more than a tenth
    of the body; a foot keeps no weight on another leg at all; a vertex left with none follows its nearest bone. Returns
    the number of vertices mended."""
    bones = arm.data.bones
    limb = {}
    thighs = {leg["bones"][0] for leg in found_legs}
    for i, leg in enumerate(found_legs):
        first = bones[leg["bones"][0]]
        for b in [first] + first.children_recursive:
            limb[b.name] = i
    shins = {n for n in limb if n not in thighs}
    for b in bones:
        if "head" in b.name.lower():
            limb.setdefault(b.name, "head")
    pts = [m.matrix_world @ v.co for m in meshes for v in m.data.vertices]
    size = max(max(p[i] for p in pts) - min(p[i] for p in pts) for i in range(3))
    root = next(b.name for b in bones if b.parent is None)
    spans = {b.name: (arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local) for b in bones}

    def distance(p, name):
        a, b = spans[name]
        d = b - a
        t = max(0.0, min(1.0, (p - a).dot(d) / max(d.length_squared, 1e-12)))
        return (p - a - d * t).length

    below = {i: min(z for a, b in [spans[leg["bones"][0]]] for z in (a.z, b.z)) for i, leg in enumerate(found_legs)
             if leg["style"] == "hang"}

    def feet(m, nearest):
        """Which leg each vertex below the thighs is part of: a piece of connected skin belongs to the leg its upper part
        lies on, so toes that cross under the other foot stay with their own; feet grown together go by the nearest bone."""
        up = list(range(len(m.data.vertices)))

        def top(i):
            while up[i] != i:
                up[i] = up[up[i]]
                i = up[i]
            return i

        low = {i for i, n in nearest.items() if n in shins}
        seen = {}
        for i in low:
            up[top(i)] = top(seen.setdefault(tuple(round(c, 5) for c in m.data.vertices[i].co), i))
        for e in m.data.edges:
            a, b = e.vertices
            if a in low and b in low:
                up[top(a)] = top(b)
        pieces = {}
        for i in low:
            pieces.setdefault(top(i), []).append(i)
        out = {}
        for piece in pieces.values():
            piece.sort(key=lambda i: -(m.matrix_world @ m.data.vertices[i].co).z)
            votes = [limb[nearest[i]] for i in piece[:max(1, len(piece) // 5)]]
            leg = max(set(votes), key=votes.count)
            grown = votes.count(leg) < 0.9 * len(votes)
            for i in piece:
                out[i] = limb[nearest[i]] if grown else leg
        return out

    mended = 0
    for m in meshes:
        names = {g.index: g.name for g in m.vertex_groups}
        near = {v.index: min((n for n in spans if n != root), key=lambda n: distance(m.matrix_world @ v.co, n))
                for v in m.data.vertices}
        foot = feet(m, near)
        for v in m.data.vertices:
            p = m.matrix_world @ v.co
            nearest = near[v.index]
            leg = foot.get(v.index)
            if leg is not None and limb[nearest] != leg:
                nearest = min((n for n in shins if limb[n] == leg), key=lambda n: distance(p, n))
            closest = distance(p, nearest)
            held = {names[g.group]: g.weight for g in v.groups if g.weight > 0.0 and names[g.group] in spans}
            wrong = [n for n in held if (n in limb or (nearest in shins and p.z < below.get(limb[nearest], p.z))) and limb.get(n) != limb.get(nearest)
                     and (distance(p, n) > closest + 0.1 * size or (leg is not None and isinstance(limb.get(n), int)))]
            if not wrong:
                continue
            for n in wrong:
                m.vertex_groups[n].remove([v.index])
                del held[n]
            if sum(held.values()) < 1e-4:
                held = {nearest: 1.0}
            total = sum(held.values())
            for n, w in held.items():
                (m.vertex_groups.get(n) or m.vertex_groups.new(name=n)).add([v.index], w / total, "REPLACE")
            mended += 1
    return mended


def apart(one, other):
    """How differently two vertices follow the bones, 0 (alike) to 2 (no bone shared); each a {bone: share}."""
    return sum(abs(one.get(n, 0.0) - other.get(n, 0.0)) for n in one.keys() | other.keys())


def ease_seams(meshes, rounds=12, rings=4, most=4):
    """Where two joined vertices follow quite different bones, the skin between them stretches into flat blades: spread
    their weights over the connected skin around, so the change runs over a few rings of it. Skin that only touches is
    left alone. Returns the number of vertices eased."""
    eased = 0
    for m in meshes:
        names = {g.index: g.name for g in m.vertex_groups}
        point, at = {}, []
        for v in m.data.vertices:
            at.append(point.setdefault(tuple(round(c, 5) for c in v.co), len(point)))
        held = [None] * len(point)
        for v in m.data.vertices:
            total = sum(g.weight for g in v.groups) or 1.0
            held[at[v.index]] = {names[g.group]: g.weight / total for g in v.groups if g.weight > 0.0}
        beside = [set() for _ in held]
        for e in m.data.edges:
            a, b = (at[i] for i in e.vertices)
            if a != b:
                beside[a].add(b)
                beside[b].add(a)

        soft = {a for a in range(len(held)) if any(apart(held[a], held[b]) > 1.0 for b in beside[a])}
        for _ in range(rings):
            soft |= {b for a in soft for b in beside[a]}
        for _ in range(rounds):
            new = {}
            for a in soft:
                mix = {n: w * 0.5 for n, w in held[a].items()}
                for b in beside[a]:
                    for n, w in held[b].items():
                        mix[n] = mix.get(n, 0.0) + 0.5 * w / len(beside[a])
                new[a] = mix
            for a, mix in new.items():
                held[a] = mix
        for v in m.data.vertices:
            if at[v.index] not in soft or not beside[at[v.index]]:
                continue
            keep = sorted(held[at[v.index]].items(), key=lambda t: -t[1])[:most]
            total = sum(w for _, w in keep)
            for g in [g.group for g in v.groups]:
                m.vertex_groups[g].remove([v.index])
            for n, w in keep:
                m.vertex_groups[n].add([v.index], w / total, "REPLACE")
            eased += 1
    return eased
