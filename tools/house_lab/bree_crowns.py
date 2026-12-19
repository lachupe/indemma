from __future__ import annotations

import gzip
import json
from collections import deque
from dataclasses import replace
from pathlib import Path

from tools.house_lab import bree
from tools.house_lab import parts as P
from tools.house_lab import plan

ROOT = Path(__file__).resolve().parents[2]
OUT_PATH = ROOT / "data" / "house_kit" / "bree_crowns.json"
EDGES_PATH = ROOT / "data" / "world" / "edges.json.gz"
ROOMS_PATH = ROOT / "data" / "world" / "rooms.json.gz"

CROWN_PARTS = frozenset((
    "chimney", "chimney_pot", "gable_beam", "gable_post", "bargeboard",
    "dormer_wall", "dormer_roof", "thatch_eave",
))

NAMED_ANCHORS = {
    "117079": (bree._prancing_pony, (40.0, 24.0), False),
    "117613": (bree._towering_stable, (8.0, 8.0), False),
    "117691": (bree._harrys_manor, (7.0, 5.0), False),
    "117690": (bree._small_green_house, (8.0, 8.0), True),
    "117705": (bree._white_timber_house, (8.0, 8.0), True),
    "117658": (bree._bakery, (8.0, 8.0), True),
    "117657": (bree._bazaar, (8.0, 8.0), True),
    "117655": (bree._rope_carver, (8.0, 8.0), True),
    "117654": (bree._fletcher, (8.0, 8.0), True),
    "117650": (bree._armour_shop, (8.0, 8.0), True),
    "117649": (bree._bill_ferny, (8.0, 8.0), True),
    "117660": (bree._dainty_home, (8.0, 8.0), True),
    "117662": (bree._rangers_retreat, (8.0, 8.0), True),
    "117681": (bree._shaded_stone, (8.0, 8.0), True),
    "117682": (bree._planning_office, (8.0, 8.0), True),
    "117684": (bree._clints_house, (8.0, 8.0), True),
    "117704": (bree._tanner_workshop, (8.0, 8.0), True),
}

SKIP_ANCHORS = frozenset((
    "117641", "117644", "117645", "117646", "117647",
    "117694", "117695", "119725", "119731", "117687",
    "120172", "117699", "117701", "119463", "117652",
))

AUTO_PATTERNS = (
    "wilder_mann", "andreaskreuz_sill", "kopfband", "raute",
    "baluster_sill", "k_brace", "close_stud", "strebe",
    "double_rail", "fussband", "herringbone", "square_grid",
)
AUTO_PAINTS = ("warm_cream", "ochre", "pale_blue", "sage", "cream", "yellow", "weathered")
AUTO_COVERINGS = (("shingle", 56.0, "gable"), ("thatch", 54.0, "gable"), ("shingle", 48.0, "half"), ("thatch", 52.0, "hip"))


def _compact_placement(p: dict, ox: float, oy: float, oz: float) -> dict:
    o = p["origin"]
    out = {
        "key": p["key"],
        "part": p["part"],
        "shape": p["shape"],
        "role": p["role"],
        "layer": p["layer"],
        "origin": [round(o[0] - ox, 4), round(o[1] - oy, 4), round(o[2] - oz, 4)],
        "size": [round(v, 4) for v in p["size"]],
        "yaw": round(float(p["yaw"]), 2),
        "pitch": round(float(p["pitch"]), 2),
        "material": p.get("material", ""),
    }
    if p.get("roll"):
        out["roll"] = round(float(p["roll"]), 2)
    if p.get("colour"):
        out["colour"] = p["colour"]
    if p.get("apex") is not None and p.get("apex") != 0.5:
        out["apex"] = round(float(p["apex"]), 4)
    if p.get("shape") == "hull":
        out["points"] = [[round(v[0], 4), round(v[1], 4), round(v[2], 4)] for v in p["points"]]
        out["faces"] = p["faces"]
    return out


def _extract_crown(fixture: plan.Fixture, anchor_xz: tuple[float, float], roof_only: bool) -> dict:
    doc = plan.build(fixture, 0)
    ox, oz = anchor_xz
    oy = float(P.LEVEL)
    kept = []
    for p in doc["placements"]:
        if p["role"] in ("reserve", "clear"):
            continue
        is_roof = p["layer"] == "roof" or p["part"] in CROWN_PARTS
        is_upper = int(p.get("storey", 0)) >= 1
        if (roof_only and is_roof) or (not roof_only and (is_upper or is_roof)):
            kept.append(_compact_placement(p, ox, oy, oz))
    return {
        "key": fixture.key,
        "family": fixture.family,
        "old": bool(fixture.old),
        "placements": kept,
    }


def _auto_single_fixture(rid: str, idx: int) -> plan.Fixture:
    cov, pitch, ends = AUTO_COVERINGS[idx % len(AUTO_COVERINGS)]
    pat = AUTO_PATTERNS[idx % len(AUTO_PATTERNS)]
    paint = AUTO_PAINTS[idx % len(AUTO_PAINTS)]
    infill = "plaster" if idx % 3 != 0 else "plank"
    win = "bay" if idx % 4 == 0 else "multipane" if idx % 2 == 0 else "shuttered"
    storeys = 2 if idx % 3 != 2 else 1
    base = bree._westhill_house(f"bree-{rid}", f"Bree house {rid}", storeys, infill, paint, pat, win)
    return replace(
        base,
        roof="x" if idx % 2 == 0 else "z",
        roof_ends=ends,
        look=plan.Look(pitch=pitch, covering=cov),
    )


def build_crowns() -> dict:
    with gzip.open(EDGES_PATH, "rt", encoding="utf-8") as handle:
        ed = json.load(handle)
    with gzip.open(ROOMS_PATH, "rt", encoding="utf-8") as handle:
        rooms = json.load(handle)["rooms"]

    bree_rows = ed["frames"]["space:bree"]["rooms"]
    roofed = {rid: row for rid, row in bree_rows.items() if row[4] == 0 and row[8] == "roofed"}

    seen: set[str] = set()
    anchors: list[tuple[str, int]] = []
    for rid in sorted(roofed, key=int):
        if rid in seen:
            continue
        comp = []
        q = deque([rid])
        seen.add(rid)
        while q:
            cur = q.popleft()
            comp.append(cur)
            exs = (rooms.get(cur) or {}).get("exits") or {}
            for d in ("north", "south", "east", "west"):
                t = str((exs.get(d) or {}).get("target", ""))
                if t in roofed and t not in seen:
                    seen.add(t)
                    q.append(t)
        comp.sort(key=int)
        anchors.append((comp[0], len(comp)))

    crowns = {}
    for idx, (anchor, count) in enumerate(anchors):
        if anchor in SKIP_ANCHORS:
            continue
        if anchor in NAMED_ANCHORS:
            fn, axz, roof_only = NAMED_ANCHORS[anchor]
            crowns[anchor] = _extract_crown(fn(), axz, roof_only)
        elif count == 1:
            fix = _auto_single_fixture(anchor, idx)
            roof_only = max(r.storey for r in fix.rooms) == 0
            crowns[anchor] = _extract_crown(fix, (8.0, 8.0), roof_only)

    return {"schema": "house-kit-crowns-1", "crowns": crowns}


def main() -> None:
    doc = build_crowns()
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
    total_pieces = sum(len(v["placements"]) for v in doc["crowns"].values())
    print(f"wrote {OUT_PATH}: {len(doc['crowns'])} Bree crowns, {total_pieces} pieces")


if __name__ == "__main__":
    main()
