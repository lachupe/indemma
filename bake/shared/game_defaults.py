"""The defaults of the records in the game's row files (rooms.var, edges.var): what a field a row does not write answers. The bake's,
their one owner: bake/shared/game_rows.py writes them into the file, bake/edges/records.py makes a new edge from EDGE, and the game reads them
from the file (src/shared/map/world_rows.gd) and holds no copy. This module imports nothing."""

FOUR_FALSE = [False, False, False, False]
FOUR_ZERO = [0.0, 0.0, 0.0, 0.0]
WHITE = [1.0, 1.0, 1.0, 1.0]

ROOM = {
    "look": {}, "masonry": "natural", "cave": False, "under_rock": False, "floor_terrain": "FIELD", "natural_terrain": "", "indoor": False,
    "sky": "open", "look_sky": "open", "deathtrap": False, "undrawn": False, "built": False, "kit": "", "kit_roofed": False, "roof_state": "", "roof_open_side": "", "exits": {}, "closed": "",
    "wall_top": False, "earth_wall_top": False, "watch_platform": False, "wharf": False, "waterfront": {}, "waterfront_deck": {},
    "inside_landing": {}, "quay_sides": [], "natural_city": False, "roofed_city": False, "street_like": False, "many_buildings": False,
    "over_lava": False, "over_water": False, "bridge": False, "water_under": "", "water_kind": "", "water_kinds": FOUR_ZERO,
    "water_edges": FOUR_ZERO, "water_beside": FOUR_ZERO, "keepers": [], "services": [], "guild": "", "text": "", "biome_density": 0.0,
    "natural_ground": False, "encloses": False, "stops_eave": False, "mark_rooms": [], "path_rooms": [], "course_kinds": [], "waded": False,
    "pool": FOUR_ZERO, "roads": {}, "path_arms": [], "sea_cliff": FOUR_FALSE, "sea_edge": FOUR_FALSE, "stated": FOUR_FALSE,
    "climb": FOUR_FALSE, "inlaid": FOUR_FALSE, "maze": False, "watery": False, "shire": False, "wall_look": "", "wall_tint": WHITE,
    "tint_by_culture": False, "culture_tint": WHITE, "aloft": False, "canopy": "", "gnarled": False, "one_tree": False, "tree_model": "", "tree_platform": 0.0, "trunk_outside": {}, "culture": "",
    "read_culture": "", "people": "", "people_by": "", "house_model": "", "smial": False, "home": False, "open_water": False,
    "sea_words": 0.0, "spiral": False, "rock": "", "ceiling_art": False, "edge_styles": [[], [], [], []], "sides": {},
}
EXIT = {
    "visible": False, "door_name": "", "name_from": [], "target": "", "tied": False, "manner": "", "climb_way": "", "into_noride": False,
    "far_end": "", "road": {}, "flag_words": [], "targets": [], "one_way": {}, "back_unmapped": {}, "said": {}, "shifting": False, "way": {},
    "derived_kind": "stairs",
}
EXIT_DOOR = {"secret": False, "seamless": False, "delayed": False, "label": ""}
EDGE = {
    "key": "", "a": "", "b": "", "dir_a": "", "dir_b": "", "exit_a": False, "exit_b": False, "flight_a": "", "flight_b": "", "closure_a": {}, "closure_b": {},
    "passage": "none", "way_kind": "", "door": {}, "doorway_prop": {}, "portal": {}, "arch": {}, "home": {}, "way": {},
    "discovery": {}, "one_way": False, "one_way_kind": "", "high_face": "", "cue": "", "class_pair": "", "kind": "", "kind_by": "",
    "through": False, "beside": "", "far": "", "bent": False, "loop": False, "unmapped": False, "also": [], "runs_a": {}, "runs_b": {},
}
