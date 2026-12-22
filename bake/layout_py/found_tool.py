"""Step 8's layout of the map: the placement answers searched on the step's land from found.json's spaces and moves (the map laid out as a
load lays it out, found.json read back as written), kept for the spaces found.json holds (found_match.placements under their portable ids);
then the map laid out with the game's overlay and those answers, for overlay.var and the layout's pieces.

Both layouts read the layers every layout run reads (overlay_load.shipped()); in the search found.json is laid on them in place of the one
in the list (overlay_load.lay_found). The layout itself is the caller's: `relayout(state_of_b3)` lays a layers-1-3 state out to B8 and
`load(state)` lays the game's load out and commits it."""
from __future__ import annotations

from bake.layout_py import found_match, layout_found, overlay_bake, overlay_load, space_ids
from bake.layout_py.godot_values import parse_json
from bake.shared import found_layer


def portable_id(space, catalogue):
    return overlay_load.portable_space_id(space_ids.bound_space_id(space, catalogue), catalogue)


def read_back(stored):
    return parse_json(layout_found.layout_text(stored))


def tool_state(map_path, project, people, stored, stamps, props=None, props_path=""):
    """Layers 1-3 of the search: the layout's layers, found.json written and read back with its `stamps` (found_layer.stamps() of the same file)."""
    from bake.layout_py import layout_load
    return layout_load.load(map_path, project, people, props, props_path, found=read_back(stored), found_stamps=stamps)


def game_state(map_path, project, people, fits, props=None, props_path="", land=None):
    """Layers 1-3 of the game's load: the answers `fits` as the search made them; `land` the step's land inputs (land_input.of_step, mode 8)."""
    from bake.layout_py import layout_load
    return layout_load.load(map_path, project, people, props, props_path, land=land, fits=fits)


def land_answers(layout, stored, catalogue):
    answers = found_match.placements(layout, lambda space: portable_id(space, catalogue))
    held = stored.get("spaces", {})
    return {space: placed for space, placed in answers.items() if space in held}


def land(map_path, project, people, found_path, out_dir, relayout, load, props=None, props_path="", inputs=None):
    """overlay.var into `out_dir`; the game's load (committed) handed back for its emit. `inputs` the step's land inputs the game's load lays
    the map out on (land_input.of_step, mode 8)."""
    stored = layout_found.read(found_path)
    stamps = found_layer.load(found_path, part=found_layer.stamps)
    search = tool_state(map_path, project, people, stored, stamps, props, props_path)
    fits = land_answers(relayout(search).layout, stored, search.catalogue)
    laid = load(game_state(map_path, project, people, fits, props, props_path, inputs))
    overlay_bake.write(laid.overlay, laid.catalogue, out_dir, props_path)
    return laid
