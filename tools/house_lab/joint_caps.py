from __future__ import annotations

import numpy as np

NEAR = 0.02
UP, DOWN = 1.0, -1.0


def joints_of(name, positions):
    low, high = float(positions[:, 1].min()), float(positions[:, 1].max())
    faces = {"foot": ((high, UP),), "shaft": ((low, DOWN), (high, UP)), "head": ((low, DOWN),)}
    return faces[name.removesuffix("-worn").rsplit("-", 1)[-1]]


def open_rim(positions, triangles, level):
    _, welded = np.unique(np.round(positions, 4), axis=0, return_inverse=True)
    welded = welded.reshape(-1)
    edges = {}
    for face in triangles:
        if len({int(welded[i]) for i in face}) < 3:
            continue
        for a, b in ((face[0], face[1]), (face[1], face[2]), (face[2], face[0])):
            edges.setdefault((int(welded[a]), int(welded[b])), []).append((int(a), int(b)))
    rim = []
    for (first, second), ours in edges.items():
        for a, b in ours[len(edges.get((second, first), ())):]:
            if abs(positions[a, 1] - level) < NEAR and abs(positions[b, 1] - level) < NEAR:
                rim.append((a, b))
    return rim, welded


def rim_loops(rim, welded):
    parent = {}

    def find(vertex):
        while parent.setdefault(vertex, vertex) != vertex:
            parent[vertex] = parent[parent[vertex]]
            vertex = parent[vertex]
        return vertex

    for a, b in rim:
        parent[find(int(welded[a]))] = find(int(welded[b]))
    loops = {}
    for a, b in rim:
        loops.setdefault(find(int(welded[a])), []).append((a, b))
    return list(loops.values())


def close_part(part, way):
    positions = np.array([row[:3] for row in part.rows], float)
    level = float(positions[:, 1].max() if way == UP else positions[:, 1].min())
    rim, welded = open_rim(positions, np.array(part.faces), level)

    def laid(row, at):
        part.rows.append((*at, 0.0, way, 0.0, *row[6:]))
        return len(part.rows) - 1

    for loop in rim_loops(rim, welded):
        heart = positions[[a for a, _ in loop]].mean(0)
        for a, b in loop:
            first, second = part.rows[a], part.rows[b]
            part.faces.append((laid(first, heart), laid(second, second[:3]), laid(first, first[:3])))
    return part
