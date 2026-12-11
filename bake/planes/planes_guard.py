"""A planes tile that fails fails the bake (FIX.291). The 2026-10-25 combined trial: 13 tiles of the planes stage raised a KeyError
(a fault of FIX.271's), kept the land they had, and the bake went on; the release's verify passed over the land those tiles never
solved. The stage records each tile in planes_faces.json (`tiles`: {key, cells, failed, trace} for a failed one; `failed`: their
keys). world_bake.planes_stage() stops the bake on any (failures()), and --verify reads the record (tiles_status())."""
from __future__ import annotations


def failures(report):
    """The failed tiles of a planes stage's report (planes_faces.json): a message naming each (key, cells, its error), or None."""
    rows = [r for r in (report or {}).get("tiles") or [] if r.get("failed")]
    keys = [str(k) for k in (report or {}).get("failed") or []]
    if not rows and not keys:
        return None
    named = {str(r.get("key")) for r in rows}
    lines = ["  %s %s: %s" % (r.get("key"), r.get("cells"), str(r.get("failed"))[:300]) for r in rows]
    lines += ["  %s: (no row)" % k for k in keys if k not in named]
    return "planes and faces: %d tiles failed and kept the land they had; the bake stops (FIX.291):\n%s" % (len(lines), "\n".join(lines))


def tiles_status(report):
    """(tiles solved, [failed keys]) of a planes stage's report, or None where the run kept no record of its tiles."""
    tiles = (report or {}).get("tiles")
    if not tiles:
        return None
    failed = [str(r.get("key")) for r in tiles if r.get("failed")]
    return len(tiles) - len(failed), failed
