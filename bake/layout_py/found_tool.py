"""The found tool (tools/found_gd/steps/found_tool.gd), the part step 8 runs: the `land` verb. The placement answers are searched on the bake folder's
land from found.json's spaces and moves (the search: the map laid out as a load lays it out, found.json read back as written, the
placements searched), kept for the spaces found.json holds (FoundMatch.placements under their portable ids), checked by laying the map out
again from the answers as found_land.json keeps them (the check: every fit to the bit the search's), written as found_land.json, and the
map laid out with the game's overlay and the answers for overlay.var and the layout's emit.

The search, the check and the game's load read the layers every layout run reads (overlay_load.layout_layers()); in the search and the
check found.json is laid on them as lay_out_from() lays it (overlay_load.lay_found), in place of the one in the list. The layout
itself is the caller's: `relayout(state_of_b3)` lays a layers-1-3 state out to B8 (LayoutPipeline.relayout with prepare_vertical) and
`load(found_land)` lays the game's load out and commits it; one of the found tool, one owner for FEAT.605's steps 1/1s to grow."""
from __future__ import annotations

from bake.layout_py import found_match, layout_found, overlay_bake, overlay_load, space_ids
from bake.layout_py.godot_values import parse_json, var_to_str
from bake.shared import found_layer

CHECK_LINES = 60
CHECK_NAMED = 12


class PlacementCheckFailed(RuntimeError):
    def __init__(self, differences):
        shown = "\n".join(differences[:CHECK_LINES])
        super().__init__("found land: the check FAILED, %d differences:\n%s" % (len(differences), shown))
        self.differences = differences


def portable_id(space, catalogue):
    return overlay_load.portable_space_id(space_ids.bound_space_id(space, catalogue), catalogue)


def read_back(stored):
    return parse_json(layout_found.layout_text(stored))


def tool_state(map_path, project, people, stored, stamps, props=None, props_path="", answers=None):
    """Layers 1-3 as lay_out_from() leaves them: the layout's layers, found.json written and read back with its `stamps`
    (found_layer.stamps() of the same file), the answers (a found_land file) where given (the check), none where not (the search)."""
    from bake.layout_py import layout_load
    return layout_load.load(map_path, project, people, props, props_path, found=read_back(stored), found_stamps=stamps,
                            found_land=answers or {}, search=not answers)


def game_state(map_path, project, people, found_land, props=None, props_path="", land=None):
    """Layers 1-3 of the game's load (BakeLoad.load with the game's overlay): the answers as the land verb made them; `land` the step's land inputs (land_input.of_step, mode 8)."""
    from bake.layout_py import layout_load
    return layout_load.load(map_path, project, people, props, props_path, land=land, found_land=found_land)


def land_answers(layout, stored, catalogue):
    answers = found_match.placements(layout, lambda space: portable_id(space, catalogue))
    held = stored.get("spaces", {})
    return {space: placed for space, placed in answers.items() if space in held}


def land_file(layout, stored, catalogue, data, land_dir):
    return layout_found.land_file(land_answers(layout, stored, catalogue), layout_found.placement_inputs(data), layout_found.land_stamp(land_dir))


def answers_text(answers, rename=str):
    return "\n".join(sorted("%s|%s" % (rename(str(space)), var_to_str(answer).replace("\n", " ")) for space, answer in answers.items()))


def differing_lines(stored_text, rules_text, fields):
    sides = [{}, {}]
    for side, text in enumerate((stored_text, rules_text)):
        for line in (line for line in text.split("\n") if line):
            parts = line.split("|")
            sides[side]["|".join(parts[:fields])] = "|".join(parts[fields:])
    keys = sorted({key for side in sides for key in side if str(sides[0].get(key, "none")) != str(sides[1].get(key, "none"))})
    lines = ["  %s: stored %s; the rules %s" % (key, sides[0].get(key, "none"), sides[1].get(key, "none")) for key in keys[:CHECK_NAMED]]
    if len(keys) > CHECK_NAMED:
        lines.append("  ... and %d more" % (len(keys) - CHECK_NAMED))
    return lines


def land_check(searched_layout, stored_layout, placed):
    differences = []
    if str(placed.get("state", "")) != "stored":
        differences.append("the placements are not read back from the stored form: %s" % placed)
    fits = differing_lines(answers_text(stored_layout.fit_answers), answers_text(searched_layout.fit_answers), 1)
    if fits:
        differences.append("the fit answers differ")
        differences.extend(fits)
    return differences


def land(map_path, project, people, found_path, land_dir, out_dir, relayout, load, props=None, props_path="", inputs=None):
    """The `land` verb: found_land.json and overlay.var into `out_dir`; the game's load (committed) handed back for its emit. `inputs` the
    step's land inputs the game's load lays the map out on (land_input.of_step, mode 8)."""
    stored = layout_found.read(found_path)
    stamps = found_layer.load(found_path, part=found_layer.stamps)
    search = tool_state(map_path, project, people, stored, stamps, props, props_path)
    searched = relayout(search)
    file = land_file(searched.layout, stored, search.catalogue, search.overlay.props["data"], land_dir)
    check = tool_state(map_path, project, people, stored, stamps, props, props_path, file)
    differences = land_check(searched.layout, relayout(check).layout, check.extra["placed"])
    if differences:
        raise PlacementCheckFailed(differences)
    layout_found.write_land(out_dir, file)
    laid = load(game_state(map_path, project, people, file, props, props_path, inputs))
    overlay_bake.write(laid.overlay, laid.catalogue, out_dir, props_path)
    return laid
