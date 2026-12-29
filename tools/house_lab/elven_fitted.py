from __future__ import annotations

from tools.house_lab import block_roof, elven_dress, elven_roofs


def dress(name: str, size: tuple, finish: dict, rows: list[dict]) -> list[dict]:
    looks = elven_roofs.read(elven_roofs.LOOKS_PATH)
    place = looks["places"][finish["place"]]
    local = elven_roofs.looks_for(looks, place)
    look = elven_dress.worn(place, "")
    shape = elven_roofs.shape_for(local, place, look, "")
    profile = block_roof.Profile(**shape["profile"])
    cell = block_roof.Cell(name, 0.0, 0.0, *(float(axis) / block_roof.CELL_UNITS for axis in size))
    cover = block_roof.covers([cell], set())[0]
    surface = elven_roofs.finish_of(local, shape, look)
    roof = elven_dress.rows_of(cover, profile, surface, wearer=elven_dress.Wearer(name))
    body = []
    for row in rows:
        if row["layer"] == "roof":
            if not row["part"].startswith("chimney"):
                continue
            if row["part"] == "chimney_foot":
                across = 0 if "north" in cover.gables else 2
                row["origin"][1] = round(profile.height(abs(row["origin"][across]), cover.half), 4)
        if row["part"] == "blind_glass" and finish.get("unglazed"):
            continue
        if row["material"] == "timber":
            row.update(material="carved_wood", colour=finish["frame"])
        elif row["material"] == "shutter":
            row["colour"] = finish["shutter"]
        body.append(row)
    return body + roof
