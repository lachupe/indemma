import numpy as np

BUILT_KINDS = ("built", "floor", "bridge")


def cell_classes(box, plates):
    """(built, water, room) bool arrays of the box's cells, rows north to south: a built room's, a room of water's, any room's."""
    nx, ny = box["east"] - box["west"] + 1, box["north"] - box["south"] + 1
    built, water, room = np.zeros((ny, nx), bool), np.zeros((ny, nx), bool), np.zeros((ny, nx), bool)
    for p in plates.values():
        cj, ci = box["north"] - int(round(p["c"][1])), int(round(p["c"][0])) - box["west"]
        if not (0 <= cj < ny and 0 <= ci < nx):
            continue
        room[cj, ci] = True
        if p.get("kind") in BUILT_KINDS or p.get("class") == "city":
            built[cj, ci] = True
        elif "water" in p or p.get("class") == "water":
            water[cj, ci] = True
    return built, water, room
