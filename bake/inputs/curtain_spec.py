from __future__ import annotations

WALL_KITS = {
    "grey-castle": {"wall": "urgent_town_wall_stone_module", "tower": "urgent_town_wall_corner_tower",
                    "gate": "icons_old_castle_gatehouse", "corner": None, "stair": "castle_wall_stair_grey",
                    "ruined": ["desolation_models_ruin_wall_mannish_run"],
                    "buildings": ["icons_old_castle_gatehouse", "castle_keep_grey", "castle_wall_stair_grey"]},
    "numenorean-ashlar": {"wall": "p1_wall_ashlar_straight", "tower": "p1_tower_intact", "gate": "p1_gate_arch",
                          "corner": "p1_wall_ashlar_corner", "corner_elbow": 225.0,
                          "leaf": "opening_door_leaf_studded_gate", "leaf_scale": 1.5,
                          "ruined": ["desolation_models_ruin_wall_numenorean_run", "mapedit_models_numenorean_wall_ruined_run"],
                          "buildings": ["fornost_citadel", "fornost_barracks_roofless", "fornost_square_well"]},
}
SIDES = ("north", "east", "south", "west")
CORNERS = {"ne": (1, 1), "nw": (-1, 1), "se": (1, -1), "sw": (-1, -1)}


def number(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool) and v == v and abs(v) != float("inf")


def fault(spec):
    """Why a row's `curtain` is refused ("" when sound). The same rule as GemSchema.curtain_fault()."""
    if not isinstance(spec, dict):
        return "curtain is not an object"
    if spec.get("kit") not in WALL_KITS:
        return "curtain kit is not one of %s" % ", ".join(sorted(WALL_KITS))
    if "courts" in spec:
        if not isinstance(spec["courts"], list) or not spec["courts"]:
            return "curtain courts need a list of rectangles"
        for court in spec["courts"]:
            if not isinstance(court, dict) or not all(isinstance(court.get(k), list) for k in ("centre", "size", "towers", "open")):
                return "curtain court needs centre, size, towers and open"
            if any(len(court[k]) != 2 or not all(map(number, court[k])) for k in ("centre", "size")) or min(court["size"]) <= 0:
                return "invalid curtain rectangle"
            why = fault(dict(kit=spec["kit"], towers=court["towers"], open=court["open"]))
            if why:
                return why
    for key in ("height", "tower_height", "gate_scale"):
        if key in spec and not (number(spec[key]) and spec[key] > 0):
            return "curtain %s is not a number over 0" % key
    if any(c not in CORNERS for c in spec.get("towers", [])):
        return "curtain towers are not among %s" % ", ".join(sorted(CORNERS))
    for stretch in spec.get("open", []):
        if not (isinstance(stretch, list) and len(stretch) == 3 and stretch[0] in SIDES and number(stretch[1]) and number(stretch[2])
                and stretch[1] < stretch[2]):
            return "curtain open is not a list of [side, from, to]"
    if "broken" in spec and not (number(spec["broken"]) and 0 <= spec["broken"] <= 1):
        return "curtain broken is not a share from 0 to 1"
    for stair in spec.get("stairs", []):
        if not (isinstance(stair, list) and len(stair) == 2 and stair[0] in SIDES and number(stair[1])):
            return "curtain stairs is not a list of [side, at]"
    if "gate" in spec and not isinstance(spec["gate"], bool):
        return "curtain gate is not true or false"
    bare = spec.get("bare", [])
    if not isinstance(bare, list) or any(c not in CORNERS for c in bare) or set(bare) & set(spec.get("towers", [])):
        return "curtain bare is not a list of corners (ne, nw, se, sw) without a tower"
    return ""
