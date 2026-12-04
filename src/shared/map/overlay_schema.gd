class_name OverlaySchema
extends RefCounted

# What an overlay file may say: its sections, the fields a room's or a space's entry may set and what counts
# as a valid value of each, the names of the things a room holds and where they stand. A file is checked
# against this as it is read (OverlayIO.read_file()), so a typo in an authored file is reported instead of
# silently doing nothing. These were MapOverlay's own constants and functions; they moved here as they were
# (docs/current/architecture.md, "Split files"). Callers ask OverlaySchema itself; MapOverlay keeps AUTO and FOOTPRINT_REACH as aliases.
#
# Threads: constants and pure functions only; any thread may ask.

## The overlay's schema, the one number (docs/current/map-layout.md, "The overlay"; SpaceSchema is the shape it holds): a
## space has a `front` and a `frame`, a room one place (`position`, or `local`), a file is written as 4. A file of schema 1, 2 or 3
## is read once into 4 (migrate_v1(), convert_v2(), SpaceSchema.spaces_from_v3(), rooms_from_v3()) and never rewritten
## by the reader; a save writes 4.
const SCHEMA: int = 4
## Schema 3 (docs/current/map-layout.md, "The overlay"): a room's `position.at` is the CENTRE of its rectangle, in
## cells, floats; `size.cells` floats from MapLayout.ROOM_SIZE_MIN to ROOM_SIZE_MAX; `scale` how large its
## contents are drawn; spaces in the layout's old shape. A schema-2 file is converted as it is read (convert_v2()) to this
## and then read into SCHEMA. What still stamps it: the generated layers (tools/overlay_layer.py), the shipped files of
## that shape, an empty found layer (FoundLayer.empty()).
const SCHEMA_V3: int = 3

## Seeds, laid by MapOverlay.DEFAULTS under every readings layer and the hand layer, so any reading or hand line wins field by
## field (the user, 2026-11-01: Pandora only seeds positions). PANDORA_SEED_LAYER: Pandora 2015's first positions
## (tools/pandora_place.py), split out of the hand layer 2026-11-02; the bake reads none of it. The relief layers (tools/relief_read.py,
## docs/current/map-knowledge.md "The relief reading"): the ledge's climbs (`origin: "relief"`) and how large the 3D view draws steep rooms (ReliefScale). Never edited by hand.
const PANDORA_SEED_LAYER: String = "res://data/overlays/pandora_seed.json"
const RELIEF_CLIMBS_LAYER: String = "res://data/overlays/relief_climbs.json"
const RELIEF_SCALE_LAYER: String = "res://data/overlays/relief_scale.json"
## The game's own overlay, the hand layer over every shipped one (the one place its path is written): what the explorer
## opens by default and what a tool or a capture shows the world with unless told another. It ships and is read from
## res:// only; the props editor saves its changes under EDITS_DIR (ADR 0183: no build writes the checkout). No test
## names it (tests/overlay_source_smoke.gd).
const GAME_OVERLAY: String = "res://data/world_overlay.json"
## Where the props editor saves an overlay it opened from res:// (OverlayDocument.save_target()): this machine's user folder.
const EDITS_DIR: String = "user://overlays"
## The shipped layer tools/readings_climbs.py writes from the room readings' ways up and down in the open (TODO FIX.125,
## P4): a `climb` (`origin: "reading"`, the grade and the kind with the reader's quote as `evidence`) on the lower room
## of every pair of outdoor rooms side by side on MMapper's grid that no other layer gives a climb. MapOverlay.DEFAULTS
## lays it over the seeds (PANDORA_SEED_LAYER, RELIEF_CLIMBS_LAYER) and under readings.json and the hand layer: a reading wins over a seed, a hand over all.
const READINGS_CLIMBS_LAYER: String = "res://data/overlays/readings_climbs.json"
## The shipped layer tools/readings_sides.py writes from the room readings' quoted `blocked` rows (TODO Y.2,
## archive: readings-proposals/sides.md (git tag docs-archive-2026-10-21) step 1): `boundaries` on closed sides only, in the kinds drawn today (rock for
## cliffs and rock, hedge for growth, stone for built walls only), each room's `note` its provenance. MapOverlay.DEFAULTS
## lays it under readings.json and every other hand layer, so a hand side wins. Its `side_kinds` (TODO FIX.69(a)) names
## what a side is beyond the coarse kind: `sea_edge`, a shore room's side onto open water, written with `boundaries`
## "none" there. Never edited by hand.
const READINGS_SIDES_LAYER: String = "res://data/overlays/readings_sides.json"
## The shipped props layer (FEAT.126): tools/props_bake.py decides every room's props once from its whole reading (the
## prop rows, the feature rows, the exits) and the props registry, and writes them as `baked_props` per room, with the
## room's forest look as `variant`. The client draws this layer and decides nothing: a room it does not hold gets no
## props. MapOverlay.DEFAULTS lays it under readings.json and every other hand layer, so a hand's `add`, `hand`, `remove`,
## `place` and `suppress` win. Gzipped (the bake's own text is 12 MB). Never edited by hand.
const PROPS_LAYER: String = "res://data/overlays/props.json.gz"
## The shipped layer tools/readings_water.py writes from the room readings' quoted `water.current` rows (TODO Y.9,
## archive: readings-proposals/the-rest.md (git tag docs-archive-2026-10-21) rank 5): per room of water a `water_pace`, its base pace in WaterFlow.solve(),
## smoothed along the water, with its provenance. MapOverlay.DEFAULTS lays it under readings.json and every other hand
## layer, so a hand's `water_pace` wins. Never edited by hand.
const READINGS_WATER_LAYER: String = "res://data/overlays/readings_water.json"
## The shipped layer tools/readings_skies.py writes from the proofreading's accepted classes (TODO Y.8,
## archive: proofreading/review.md (git tag docs-archive-2026-10-21) group A2-A8): per room the `sky`, `environment` or `up_a_tree` its reading says (cave water
## inside and under rock, INDOORS-typed open places outdoors, burrows and dwarven halls under rock, hollow trees roofed,
## rooms on branches aloft), each room's `note` its provenance. MapOverlay.DEFAULTS lays it under readings.json (A1, Map
## Editing's town roofs) and every other hand layer, so a hand wins. Never edited by hand.
const READINGS_SKIES_LAYER: String = "res://data/overlays/readings_skies.json"
## The shipped layer tools/readings_ceilings.py writes from the cloud room heights' proposals (TODO FEAT.18, step 1,
## data/world/readings/ceilings.json): per room of a hall read as high, very high or out of sight
## the `ceiling_rise` proposed for it, each room's `note` its provenance. MapOverlay.DEFAULTS lays it under readings.json
## and every other hand layer, so a hand's `ceiling_rise` (the statues' halls) wins. Never edited by hand.
const READINGS_CEILINGS_LAYER: String = "res://data/overlays/readings_ceilings.json"
## The shipped layer tools/place_envelopes.py writes from the reread of the indoor vast places (TODO FEAT.29, phase 2:
## data/world/special_places_briefs.jsonl) and its hand entries: per room of a vast place its `envelope` and, where the
## brief says the ceiling is out of sight, `ceiling_unseen`, each room's `note` its provenance. MapOverlay.DEFAULTS lays
## it over READINGS_CEILINGS_LAYER and under readings.json and every other hand layer, so a hand wins. Never edited by
## hand.
const PLACES_ENVELOPES_LAYER: String = "res://data/overlays/places_envelopes.json"
## The shipped layer tools/readings_places.py writes from the stored PLACE readings and their accept list
## (data/world/readings/places_accept.json; archive: tasks/place-readings/APPLY-2026-10-08.md (git tag docs-archive-2026-10-21)): per room the `sky` its place's
## reading gives it (with `building` where a cellar stays a room of its house), each room's `note` its provenance (the
## place, the basis, the quote). MapOverlay.DEFAULTS lays it over the single-room readings' skies, which it may correct,
## and under readings.json and every other hand layer, so a hand wins. Never edited by hand.
const READINGS_PLACES_LAYER: String = "res://data/overlays/readings_places.json"
## The same tool's few lines laid OVER the hand layer (the accept list's `"over": true` rows): a room where
## a hand's entry and the place reading now say the same in other words (the Chasm Trail's "rock instead of a hewn
## vault", which is what `masonry: hewn` draws). Loaded after the hand layer. Never edited by hand.
const READINGS_PLACES_OVER_LAYER: String = "res://data/overlays/readings_places_over.json"
## The shipped layer tools/readings_light.py writes from the room readings' quoted light looks that filter the daylight
## (TODO Y.5, first step: dim, gloomy, dappled places outdoors): per room a `gloom` (MapLighting.gloom_of(), under the
## open sky only and scaled by the sun) and a slight `saturation`, a place's rim at half; and (second step) a named
## source's `lamp` (RoomLamps; a DARK room's written `dark` and, since the third step, drawn as any: the room keeps no
## daylight, the flag stands) and a tint's or a bright look's `palette` nudge, never darker; each room's `note` its provenance. MapOverlay.DEFAULTS lays it under
## readings.json and every hand layer, so a hand wins. Never edited by hand.
const READINGS_LIGHT_LAYER: String = "res://data/overlays/readings_light.json"
## The shipped layer tools/readings_mist.py writes from the room readings' quoted mist and fog rows (TODO Y.11, first
## step: data only): per room of a misty place under the open sky a `mist` {density, sides, origin, evidence}. Nothing
## reads it yet. MapOverlay.DEFAULTS lays it under readings.json and every hand layer. Never edited by hand.
const READINGS_MIST_LAYER: String = "res://data/overlays/readings_mist.json"
## The shipped layer tools/readings_ground.py writes from the room readings' quoted particle and ground-cover rows (TODO
## Y.12, first step: data only): per room `particles` and `ground_cover` {kind, amount, origin, evidence}. Nothing reads
## them yet. MapOverlay.DEFAULTS lays it under readings.json and every hand layer. Never edited by hand.
const READINGS_GROUND_LAYER: String = "res://data/overlays/readings_ground.json"
## The shipped layer tools/readings_place.py writes from the room readings' quoted place kinds (TODO FIX.73, first step:
## data only): per room a `waterfront` {kind, deck, water_sides, ruined?, evidence}. MapOverlay.DEFAULTS lays it under
## readings.json and every hand layer. Never edited by hand.
const READINGS_PLACE_LAYER: String = "res://data/overlays/readings_place.json"
## The shipped layer tools/readings_materials.py writes from the room readings' built materials, inner walls, floors and
## provenance (TODO Y.21, archive: readings-proposals/materials.md (git tag docs-archive-2026-10-21)): per room `materials` {walls, floor, family, tone,
## culture, state, rug, how, evidence} in the closed vocabulary below. Drawn since step 2 (2026-10-05): its family, or
## else its culture, sets the room's masonry over the region's (MaterialRule.masonry_of(), MapOverlay.resolve()), its walls
## and floor pick their looks (RoomMaterials), and a rug its words name stands as a rug prop (the props layer, builder `rug`).
## MapOverlay.DEFAULTS lays it under readings.json and every hand layer, so a hand's `masonry` wins. Never edited by hand.
const READINGS_MATERIALS_LAYER: String = "res://data/overlays/readings_materials.json"
## The house census's models (FIX.797 H1, ADR 0232): the model FEAT.271's rules (tools/house_waves.py) chose for a building no
## hand line names a model for, frozen where the one chooser (DoorLook.building_model()) does not yet reach it: per room a
## `house_model` with its `note`, per space a `model` with its `evidence`. Same fields as the hand layer, so the layers' order alone
## decides: MapOverlay.DEFAULTS lays it over readings.json and under the hand layer, so a hand's model wins and the chooser answers
## only where neither says. Written only by tools/house_waves.py write_census(); it only shrinks. Never edited by hand.
const HOUSE_CENSUS_LAYER: String = "res://data/overlays/house_census.json"

## The sections an overlay file has, each keyed by what its entries are about. `spaces` is keyed by
## the space's id and validated by space_error(), not as a room.
const GROUPS: Array[String] = ["terrain", "regions", "areas", "rooms", "spaces"]

## How far a prop placed by hand may stand from its room's middle, east or north. A room is
## sixteen units across in its own frame, however large it is drawn; kept here rather than
## read from MapRoomView so that the schema can be validated without the renderer.
const ROOM_HALF: float = 8.0
## Where something stands, wherever that is written: `at`, east and north of the room's middle
## and optionally height above the floor; `facing`, the compass bearing its front faces, in
## degrees; `scale`, how much larger or smaller than its kind it is drawn.
const PLACEMENT_KEYS: Array[String] = ["at", "facing", "scale"]
## What a hand's place for a way up or down ("exit:up", "exit:down") may carry besides: `reach`, how far it climbs, in
## units (RoomWays.reach_of()), up to two storeys.
const WAY_PLACEMENT_KEYS: Array[String] = ["at", "facing", "scale", "reach"]
## What a prop written out as an object may carry: its name under "prop", where it stands, and
## why it is in the room -- `origin`, one of ORIGINS, and the `evidence` that earned it.
const PLACED_KEYS: Array[String] = ["prop", "at", "facing", "scale", "origin", "evidence", "n", "where"]
## Why a prop is in a room. "words" and "reading" were earned by the room's own text, by the
## rules or by a reader; "hand" was put there by someone; "seeded" was scattered at random from
## the region's accents. A prop in a room's own list that does not say is reported as listed,
## origin unknown, rather than claimed for any of these.
const ORIGINS: Array[String] = ["words", "reading", "hand", "seeded", "flag"]
## The looks of an outdoor door (MapPresentation.door_look()): growth, rock (a boulder rolled aside in a bank of rock), ground (a
## burrow), fence (a post-and-rail gate), "" (a built way in the kit's stone), inlay (a hidden door in a smooth rock face with a
## picture in faint lines, InlayDoor: the West-gate of Moria, MAPEDIT.77 c), rockdoor (the same face and doors, no picture: a cave's).
const DOOR_LOOK_INLAY: String = "inlay"
const DOOR_LOOK_ROCKDOOR: String = "rockdoor"
const INLAID_LOOKS: Array[String] = [DOOR_LOOK_INLAY, DOOR_LOOK_ROCKDOOR]
const DOOR_LOOKS: Array[String] = ["growth", "rock", "ground", "fence", "wall", "stone", DOOR_LOOK_INLAY, DOOR_LOOK_ROCKDOOR]
## How small and how large a hand may make a door's face (`door_sizes`, MapPresentation.stated_side()).
const DOOR_SIZE_RANGE := Vector2(0.25, 2.0)
## Fields merged key by key when layered, not replaced whole (a space's `anchor`, `footprint`: a hand writes where it went).
const KEYED_FIELDS: Array[String] = ["boundaries", "door_leaves", "door_looks", "door_sizes", "one_sided_doors", "side_kinds", "place", "fingerprints", "portals"]
## How the things in a room are named, in `place` and `remove`: where each is defined, then what
## it is. "baked:chest#0" is the first chest the props layer holds for the room, "reading:bridge#0" a
## reader's `add`, "list:well#0" one in the room's own list, "hand:bench#1" the second bench a hand
## added, and "seed:crate#0" a seeded accent; "exit:up", "spot:player" and "slot:quadrant:nw"
## are the room's places (see RoomLayout).
const ITEM_KINDS: Array[String] = ["baked", "reading", "list", "hand", "seed", "exit", "spot", "slot"]

const TERRAINS: Array[String] = [
	"FIELD", "FOREST", "HILLS", "WATER", "ROAD", "MOUNTAINS", "INDOORS", "CITY",
	"BRUSH", "SHALLOW", "TUNNEL", "CAVERN", "UNDERWATER", "RAPIDS",
]

## Fields an overlay may set, and what counts as a valid value. Anything absent is
## rejected rather than ignored, so a typo in an authored file is reported instead of
## silently doing nothing.
const FIELDS: Dictionary = {
	"region": "name",
	"biome": "name",
	"masonry": "masonry",
	# Who built the places of a region (MATERIAL_CULTURES): an input of the people step (bake/folk.py, facts.json place.people),
	# the chain's last level; the game reads a room's people from its record (PlacePeople), never this word. A region's.
	"culture": "culture",
	"ground_color": "color",
	"palette": "color",
	"saturation": "scale",
	"environment": "environment",
	# What is over the room: open ground, a roof, or rock. The map cannot always tell a
	# dwarven delving from a cellar, so a reader may say which. See MapLighting.
	"sky": "sky",
	# The sky a room is DRAWN under, for the look alone (the user, 2026-10-10, TODO B.6 P3b: "Look-only sky"): the
	# light from above, a roof or a ceiling, the dark of rock. It wins over `sky` for the look (RoomSky.look_sky_of(),
	# SkyRule.look_sky()) and is read by nothing that decides spaces, frames or the layout, which keep reading `sky`.
	# MUME's sun flag still wins: a SUNDEATH room stays under the open sky, a NO_SUNDEATH room is never drawn open by
	# it. A room's own entry only; its `note` keeps the reading's quote as provenance.
	"look_sky": "sky",
	# Whether this room is the inside of a building, which is what earns it a lid over the
	# street. Derived from the sky where it is not stated; see MapBuildings.
	"building": "flag",
	"road_style": "road_style",
	# What a town's streets are laid in where their words do not say (STREET_FLOORS; MaterialRule.street_floor()): an
	# area's statement for its rooms of terrain CITY (data/overlays/regions.json, `areas`), or a room's own. Without
	# one a street is paved, as ever. The user, 2026-10-08, of Bree: "the city doesn't really have that many paved
	# roads, does it? ... make an exception in this case".
	"streets": "streets",
	# An area that is one complex (ComplexRule, FIX.537): one people's halls and mines under one mountain. With the area's `culture`
	# every walled room of it wears that people's kit, or the natural rock where its own words or its type say so.
	"complex": "flag",
	# A side's kind per compass side (BOUNDARY_KINDS). "none" on a side with no way through it is no border at all, from either
	# room's copy, unless the other states another kind (MapPresentation.hand_none(); the user, 2026-10-20: "a way to NOT draw
	# the "wall" for some exit"). A hand's goes in readings.json with its `note`; taking it out undoes it.
	"boundaries": "boundaries",
	# What closes a town's outer edge (TODO FIX.57, the user: "by the town's words"): the kind of a street's side with
	# no way out that faces no room of the town (MapPresentation.local_boundary()), where it is not the town's own wall.
	# An area's (MapOverlay.town_edge()): Bree's is "hedge"; "fence" (TOWN_EDGE_KINDS) is a hedge's place drawn as Y.10's
	# post-and-rail fence (MapPresentation.side_style()), the Shire's villages' and the Stoor village's (2026-10-15).
	"town_edge": "town_edge",
	# What an elven place's roofs are, where its words name other than the elven grey slate (MapRoof.ELVEN_LOOKS, MapRoof.elven_lid_look()):
	# a region's or a room's. Rivendell's "white_tile" (the user, 2026-11-29: "White tile, wood on pavilions").
	"elven_roof": "elven_roof",
	# What the door on a side is hung as, where the map gives the door no name or a hand knows better: per compass side
	# a door's name as MUME would give it ("woodengate", "irongate"), read in the name's place wherever a leaf is chosen
	# by it (MapPresentation.leaf_name(): door_family(), a wall kit's named leaves). Never shown as the door's name.
	"door_leaves": "door_leaves",
	# What an OUTDOOR door on a side is made of, where the name and the words are silent or a hand knows better (docs/current/room-rendering.md, "Doors",
	# "Where the look comes from", first answer; D2, the user, 2026-10-17): per compass side one of DOOR_LOOKS, read from either room of the
	# edge, the first answer of MapPresentation.door_look().
	"door_looks": "door_looks",
	# A door's face scale per compass side (DOOR_SIZE_RANGE, 1 unsaid; InlayDoor alone; MAPEDIT.226 round 2: "way too massive").
	"door_sizes": "door_sizes",
	# A door the map flags HIDDEN on both rooms' ways through a side that is a secret from this room only, where the map
	# lacks the NO_MATCH flag that says so (MapPresentation.one_sided_face(); MAPEDIT.132, A Slimy Tunnel's way back
	# south into A Damp Passage, an ordinary door from the passage): per compass side of the room the door is hidden
	# from, the evidence. Drawn as the map's one-sided secrets are, a wall from this room and a door from the room across.
	"one_sided_doors": "one_sided_doors",
	# What a side is, finer than its `boundaries` kind (TODO FIX.69(a), Y.10): per compass side {"kind" (SIDE_KINDS),
	# optionally "height" (low, high or a number), "along" (SIDE_ALONG), "gate" (fence and hedge), "seen" (a gate in plain sight the map flags HIDDEN, built whatever
	# Discovery mode has found: MapPresentation.seen_gate()) and "evidence"}. `sea_edge`: a shore room's side onto open water, no wall, the water drawn out from it
	# (MapPresentation.sea_edge(), InstanceSurround's sea); tools/readings_sides.py writes it with `boundaries` "none".
	# A sea edge with "cliff" true is a cliff top's: a face of rock from the floor's edge down to the sea (SeaCliffs).
	"side_kinds": "side_kinds",
	"tree_scale": "scale",
	"vegetation": "scale",
	"variant": "variant",
	# A dark wood (MapTerrain.dress_deep_forest()): whether its trees' crowns close overhead as a roof
	# that opens when looked down on, how tall they stand ([least, most] in room units), the share of
	# them dead, how many webs are strung between them, the chance of eyes watching from the edge, and
	# how dark it is under them (MapLighting). See data/overlays/regions.json.
	"canopy": "scale",
	"tree_height": "span",
	"dead_trees": "scale",
	"cobwebs": "variant",
	"eyes": "scale",
	"gloom": "scale",
	# The forest band past a wood's rooms (TODO 2.13; ForestBand, MapFiller): a region's {band, keep, seeds, kinds,
	# height, dead, canopy}. See data/overlays/regions.json.
	"filler": "filler",
	# How much snow lies in a cold place when MUME has said nothing of it: a mountain range's, Angmar's. What GroundCover
	# believes before a report, scaled by the season (GroundCover.climate_snow()); a report always wins.
	"snow": "scale",
	# How a region's rock looks and its mountains are formed (FEAT.91 package 14; a region's, or an area's over its region's):
	# {rock: a colour; strata_dip: 0..2; form: {ridge, spires, knolls: 0..2, terrace, relief: 0..1}; evidence}. The land shader
	# reads the rock and the dip (RegionRock.region_rock_image()), the bake the form (bake/regions.py, mountain.py).
	"land": "land",
	# Kinds MapProps must not place in the room, whether derived or authored.
	"suppress": "names",
	"accents": "names",
	# What stands in the room, as kind[:appearance][@side] names from data/props/rules.json.
	# Stated for a room, it replaces what RoomProps would have derived. An entry is a name, or
	# an object with the name under "prop" and PLACED_KEYS saying where a hand put it.
	"props": "props",
	# Props stated beside what the words earn: each replaces any derived prop of its own kind
	# (and, for a span, any other span) and leaves the rest of the room's props alone. For
	# the one thing a reader corrects in a room without restating everything else in it.
	"add": "props",
	# What the props bake decided stand in the room (OverlaySchema.PROPS_LAYER): items as `props` has them, with what the bake
	# knows beside them (BAKED_KEYS). Only that layer writes it; a hand replaces it with `props` or changes it with `add`,
	# `hand`, `remove`, `place` and `suppress`.
	"baked_props": "baked_props",
	# Props a hand added beside whatever else stands in the room. Unlike `add` they replace
	# nothing; a hand that wants something gone takes it out with `remove`. A line with an `anchor` is an exact hand item
	# (ADR 0210, exact_hand_error()); a line without one is a legacy line, read until the freeze rewrites it
	# (tests/test_hand_lines_legacy.py ratchets their count down).
	"hand": "hand_props",
	# Single things taken out of the room by id, whatever put them there: one of the barrels
	# the words earned, a reader's prop, a seeded accent. `suppress` takes out a whole kind.
	"remove": "removals",
	# Where the things stand that the room's own lists do not place: a prop the words earned, a
	# reader's, a seeded accent, and the room's places -- its ways up and down, the spots where
	# people stand, the slots the rules use. Keyed by id; merged one thing at a time.
	"place": "places",
	# What each thing a `place` or `remove` names was when the change was made, as a short hash:
	# see fingerprint(). A change whose thing has since become something else is reported rather
	# than applied to whatever now has its id.
	"fingerprints": "fingerprints",
	# Set by hand on a room whose entry was edited by hand. The bake tool's --all leaves such
	# a room alone; only naming the room explicitly writes it again.
	"curated": "flag",
	"landmark": "landmark",
	"note": "text",
	# Recorded so that a reimport can tell whether a room id still means the same room.
	# Never used for lookup: see stable_key().
	"server_id": "text",
	# What the ways up and down are, where a hand has said: {"up": "ladder", "down": "hole"},
	# each one of RoomWays.KINDS. Unsaid, the room's words decide; see RoomWays.
	"ways": "ways",
	# How far a room stands off its level, in room units (a room is 16 across, a storey 4.6), set by
	# hand over what the words and rules raise it by (MapElevation); null keeps it on its level. Read
	# from a room's own entry only.
	"elevation": "elevation",
	# The room's way UP drawn as a ledge (docs/current/ground-and-ways.md, "Spaces: raised rooms and mild miniatures", TODO R.3): this room is the lower of two outdoor rooms
	# MMapper drew side by side that a way up joins, and the way is a long ramp along a flank of this room up to the
	# face the upper room stands on, not a way of a whole storey standing in the room. {"rise": units} -- how far the
	# upper floor is to stand over this one (Pandora's dz times 2.3, or a height fact); MapElevation raises the upper
	# room by what the land does not already give -- with, where a hand says them, "run" (the ramp's length in units)
	# and "along" (where its middle line crosses the shared side, in units from the side's middle, east or north
	# positive), "kind" (what it is drawn as, one of CLIMB_KINDS: a path of rock, stairs hewn in it, or no ledge but
	# a slope of the ground or a steep bank at the side; where it is not said, derived from the rooms' words, their terrain and the rise,
	# GroundWays.choose()), and "origin" and "evidence" as a position has them. null: no ledge, whatever a layer under says.
	# Read from a room's own entry only (MapElevation's Solver).
	"climb": "climb",
	# Where a hand put the room in its frame, over MMapper's own coordinate, which never changes
	# (docs/current/editor-and-map-edits.md, "Hand positions the map moved"): {"at": [east, north, storey]} in cells of
	# the world (a place in a space is the room's `local`), `was` where the layout put it when the hand moved it; or
	# {"keep": true}, which keeps it where the layout puts it, out of the way of the rules that move rooms. A room has one
	# place: this or its `local` (SpaceSchema.put_place()). Read from a room's own entry only (MapLayout.apply_spaces()).
	"position": "position",
	# Where the room stands in the space that holds it (FEAT.83, docs/tasks/archive/space-model/DESIGN.md 2.1): {"space": that
	# space's id, "at": [east, north, storey] in cells of its frame, "was": where the space's layout put it then}.
	# Applied only while that space holds the room; a room in another frame has it reported stale
	# (MapLayout.places.stale). Written by the editor's steps that move the room there (SpaceSchema.put_place()) and
	# where a change to a space's rooms would move another room of it (OpsMembership.pin_others()). {"space"} alone where
	# only the room's `size` was made there. Read from a room's own entry only.
	"local": "local",
	# How many cells of its frame a hand drew the room over, east and north from its own
	# (docs/current/editor-and-map-edits.md, "Rooms and Spaces with the pointer"): {"cells": [2, 1]} in the world, with
	# "in": "local" in the space its `local` names (SpaceSchema.put_size()). Read from a room's own entry only.
	"size": "size",
	# How large the room's contents are drawn -- its walls' height, its props, its door -- over 0 and up to 1
	# (docs/current/map-layout.md, "Rooms as rectangles"); unsaid, the square root of its area up to 1
	# (MapLayout.scale_of()). Read from a room's own entry only.
	"scale": "room_scale",
	# A room of steep country drawn as a mild miniature (ReliefScale, TODO R.2 L4-B): 0.70 to 1.0, unsaid 1.0. Read from a room's own entry only.
	"relief_scale": "relief_scale",
	# A room of water's base pace for WaterFlow.solve(), in place of its terrain's (WaterFlow.PACE): a number from 0 to
	# 4, or {"pace", "origin", "evidence"} as tools/readings_water.py writes it from the readings' current (TODO Y.9).
	# The direction is never this field's: FLOW exits and solve() decide it. Read from a room's own entry only.
	"water_pace": "water_pace",
	# Where a room's waterfall stands (TODO Y.15): {"side": "" or a compass side, "partner": "across" | "down" | "up",
	# "role": "" | "top" | "foot", and optionally "basis", "origin", "evidence"} as tools/readings_water.py writes it from
	# the readings' quoted waterfall rows; src/runtime/world/waterfalls.gd draws it where the drawn ground drops. Read from a
	# room's own entry only.
	"waterfall": "waterfall",
	# A misty place's low ground mist (TODO Y.11): {"density": 0 to 0.5, "sides": "all" | "water" | ["north", ...], and
	# optionally "origin" and "evidence"} as tools/readings_mist.py writes it from the readings' mist and fog rows; the
	# sheets that draw it are maze_mist.gd's place mist (archive: readings-proposals/ambience.md (git tag docs-archive-2026-10-21)).
	"mist": "mist",
	# The light a room's words name (TODO Y.5, second step): {"kind": torch | fire | campfire | lamp | fungus | lava | glow,
	# optionally "from" (a compass side or corner, above, below), "dark" (the room is MMapper's DARK; drawn all the same), "origin",
	# "evidence"} as tools/readings_light.py writes it; MapRoomView.build_lamp() hangs it (RoomLamps).
	"lamp": "lamp",
	# What a room's words say moves in its air and lies on its ground (TODO Y.12): {"kind", optionally "amount", "origin",
	# "evidence"} as tools/readings_ground.py writes them from the readings (drips, spray, falling leaves; fallen leaves,
	# mud, puddles, snow); src/runtime/world/place_cover.gd and place_particles.gd draw them.
	# A pier, jetty, dock, landing or quay the room's words name (TODO FIX.73): {"kind", "deck" (planks, logs or stone),
	# "water_sides" (compass sides), "ruined" (optional, true where the words say so), "evidence"} as
	# tools/readings_place.py writes it. Drawn by MapPresentation.waterfront_deck(), quay_sides(), wharf_sides() and
	# inside_landing().
	"waterfront": "waterfront",
	"particles": "reading_kind",
	"ground_cover": "reading_kind",
	# What a room's walls and floor are made of, who built it and how worn it is (TODO Y.21): {"walls" (MATERIAL_WALLS),
	# "floor" (MATERIAL_FLOORS), "family" (MASONRY: the CaveKit family of a stone kind), "tone" (MATERIAL_TONES), "culture"
	# (MATERIAL_CULTURES), "state" (MATERIAL_STATES), "roof" (MATERIAL_ROOFS: RoomCeiling's timber or vault, ARCH.26),
	# "rug" (the quote of a rug the room's words name), "floor_look" (a dwarven room's floor: grand or common, FEAT.313; a hall kind, FEAT.420: ruby, homes, shrine, market), "how" (per field
	# its basis, MATERIAL_BASES) and "evidence"}, any of them, as tools/readings_materials.py writes it. Read from a room's
	# own entry only (MaterialRule, RoomMaterials).
	"materials": "materials",
	# A room of an instance from which the real outside is seen (TODO 1.16, docs/current/world-streaming.md, "The instance surround"; formerly "Rooms
	# that look out"): {"side": "east"} -- the side its opening faces -- and optionally "note". A hand
	# entry for each such room (a Moria hall over the Redhorn Pass), not a rule. Parsed and kept by
	# InstanceSurround; not drawn yet.
	"looks_out": "looks_out",
	# Whether the room stands up a tree, said by hand over what its words and its ways say
	# (MapRoomView.stands_aloft()): true puts it up a tree, false keeps it on the ground. For the single
	# room the rules misread (data/overlays/readings.json), not a rule. Read from a room's own entry only.
	"up_a_tree": "flag",
	# The stair model a hand chose for a way of the room: {"up": "<piece>"}, a way piece of
	# data/props/imported_pieces.json, or "built" to keep the built steps (RoomWaysBuilder.chosen_model()). On a
	# ledge of stairs (a `climb`) the model is laid over the hewn steps from their foot to the rim
	# (RoomWaysBuilder.ledge_stair(): the marble stair before Moria's east gate, docs/current/map-layout.md, "Named places"). Read from a
	# room's own entry only.
	"way_models": "way_models",
	# The room's floor is BUILT and stands on a plate of its own, as a building's floor does (GroundHeight.built_floor()), whatever its
	# terrain says: a raised terrace of a miniature a stair climbs to (The Great Gates, 17903, 4.6 over the Threshold in one cell; the
	# user, 2026-10-21: "built floor, own plate"). The land stays flat under the miniature (tools/surface_bake.py
	# miniature_terraces()); the room draws its floor at its own height over it, and the ways up and down read that floor, not the
	# land (GroundWays.end_of()). true, or {"origin", "evidence"}; false or null for none. Read from a room's own entry only.
	"built_floor": "built_floor",
	"house_model": "house_model", "house_inside": "flag", "no_exits": "no_exits",   # house_inside: ADR 0093; no_exits: MAPEDIT.888, a wrong way
	# The room is part of a building drawn where it stands, its model the one chooser's (FIX.797 step 3b, DoorLook.building_model()):
	# {"icon": house | hut | tower | chapel, "with": the overlay key of the building's first room}. The rooms of one building share
	# `with`, which seeds the pick. tools/house_waves.py writes it for the waves' in-place rows; a hand's `house_model` wins over it.
	"house_in_place": "house_in_place",
	# How far the ceiling over the room rises in its middle, in metres, said by hand over what its kind and its words
	# give (RoomCeiling.outline_of(): 1 to 3): for the hall a colossal statue stands in (indemma-knowledge proposals/statues/
	# prominent-statues.md, "The huge ones"), which a ceiling at the walls' height would hide from the knees up. The
	# rooms of one hall take the same rise, so their vault runs through. Read from a room's own entry only.
	"ceiling_rise": "rise",
	# The hall the room's ceiling is one with (TODO FEAT.18, step 2): rooms that name the same hall and open onto each
	# other share one ceiling, its ridge or its dome over them all (RoomCeiling.hall_of()); the readings' hall id
	# (tools/readings_ceilings.py), or any word a hand gives its rooms. Read from a room's own entry only.
	"ceiling_hall": "text",
	# The ceiling is out of sight (TODO FEAT.18, step 2: the readings' `out_of_sight`, "a ceiling lost in the darkness
	# above"): the walls go up as far as they may and over them is the dark, no vault, no rock and no light on it
	# (RoomCeiling.outline_of(), "unseen"). A `ceiling_rise` said for the room wins. Read from a room's own entry only.
	"ceiling_unseen": "flag",
	# The visible surroundings of a vast place past its walkable rectangle (TODO FEAT.29, phase 2): {"place" (the same on
	# every room of a group), "preset" (ENVELOPE_PRESETS), "reach" (world units past the rectangle; a room is Grid.SIZE),
	# "edge" (ENVELOPE_EDGES), "dressing" (ENVELOPE_DRESSING), optionally "glow" {"color" (hex), "strength", "at"
	# (ENVELOPE_GLOW_AT)} and "pitch" (a hall's pillar rows), "origin" (reading | hand) and "evidence" (a quote)} as
	# tools/place_envelopes.py writes it. PlaceEnvelope draws it; MapRoomView.open_wide() opens the sides between drawn
	# rooms of one place; InstanceSurround's rock stands at its reach. Read from a room's own entry only.
	"envelope": "envelope",
	# How a hand wants the trodden path of a long way out of the room drawn (PathRules, docs/current/ground-and-ways.md, "Trodden paths"): {"east":
	# "straight"} -- the way by that side keeps to the middles of the sides it crosses, where a course otherwise crosses
	# each side at a point of its own (PathRules.crossing_offset()) and so swings to either side of its line. Said on
	# either room of the way, for the side it leaves that room by. For the one way a walk found wrong, not a rule.
	# Read from a room's own entry only.
	"path_course": "path_course", "trodden": "trodden",   # trodden: per side, the style of a track a hand draws on a way the map gives no road (FEAT.120: under the Great Causeway); either room says it
}

## Whether underground rock was cut by hand or left as it was found. Moria is worked;
## a goblin warren is not.
## `hewn` is rock cut by hand (a mine, a tunnel, a barrow's passage: a place reading's `made: hewn`): the place's own
## rock on straight walls under a cut roof. MapOverlay.resolve() turns it into the pieces it is drawn in (`natural`
## with `hewn: true`, or a culture's hewn wall kit on its base), so nothing past resolve() meets a third stone.
const MASONRY: Array[String] = ["natural", "worked", "hewn"]
## The vocabulary of a room's `materials` (TODO Y.21, tools/readings_materials.py's WALLS, FLOORS, TONES, CULTURES and
## STATES; tests/room_materials_smoke.gd holds the two to each other): what the walls and the floor are made of, a stone's
## colour, who built the place, how worn it is, and on what each was said.
const MATERIAL_WALLS: Array[String] = ["dressed_stone", "rough_stone", "hewn_rock", "living_rock", "marble", "brick",
	"timber", "wattle", "earth", "hide", "living_wood"]
const MATERIAL_FLOORS: Array[String] = ["flagstones", "cobbles", "tiles", "marble", "planks", "earth", "rushes", "carpet",
	"rock", "sand", "broken"]
const MATERIAL_TONES: Array[String] = ["pale", "dark", "grey", "red", "warm", "green"]
const MATERIAL_CULTURES: Array[String] = ["dwarven", "numenorean", "elven", "silvan", "mannish", "dunlending", "hobbit",
	"orcish", "trollish"]
## "defiled" (2026-10-06): what orcs have spoiled, the readings' own state, read by WallKitRule.kit_for().
const MATERIAL_STATES: Array[String] = ["ruined", "forgotten", "abandoned", "neglected", "worn", "defiled"]
const MATERIAL_BASES: Array[String] = ["stated", "implied", "lore", "desc", "building", "region", "road"]
## What a roofed room's ceiling is built of (ARCH.26, tools/readings_materials.py's ROOFS; RoomCeiling.roof_of()).
const MATERIAL_ROOFS: Array[String] = ["timber", "stone"]
const ENVIRONMENTS: Array[String] = ["interior", "outdoor"]
## Kept here rather than read from MapLighting so that the schema can be validated
## without the renderer; the two lists mean the same three skies.
const SKY_NAMES: Array[String] = ["open", "roofed", "underground"]
const ROAD_STYLES: Array[String] = ["trail", "dirt", "gravel", "paved"]
## What a street may be said to be laid in (a room's or an area's `streets`): packed earth, sand and gravel, cobbles,
## broken paving (stones cracked or under mud, FIX.116), or paving, which a room says to keep its paving in a town whose streets are said to be something else.
const STREET_FLOORS: Array[String] = ["earth", "sand", "cobbles", "broken", "paved"]
const BOUNDARY_SIDES: Array[String] = ["west", "north", "east", "south"]
## What a hand may say of a long way's trodden path (a room's `path_course`).
const PATH_COURSES: Array[String] = ["straight"]
const BOUNDARY_KINDS: Array[String] = ["stone", "rock", "hedge", "none"]
## What an area may say closes its town's outer edge (`town_edge`): a coarse kind, or "fence" (FIX.57, "by the town's
## words": a town that names no wall closes with fences), drawn over the coarse kind hedge as the fence side kind, or "low_wall"
## (elven towns that name no wall, 2026-10-15) or "town_wall" (Settlements.TOWN_WALLS): the town's stone drawn as that side kind.
const TOWN_EDGE_KINDS: Array[String] = ["stone", "rock", "hedge", "none", "fence", "low_wall", "town_wall"]
## What an elven place may say its roofs are (`elven_roof`; MapRoof.ELVEN_LOOKS draws each).
const ELVEN_ROOFS: Array[String] = ["white_tile"]
## The kinds a side may be in `side_kinds`: sea_edge (FIX.69(a)), and the finer kinds of a closed side (TODO Y.10, drawn
## as RoomBands' bands): cliff, crag (a low broken rock band where the words say cliff and the land is level) and scree
## over `boundaries` rock, ruin_wall over stone, thorns, wood_edge, brush, fence, bank (a soft earthen or grassy rise where
## the words say slope or bank) and hedge over hedge (fence and hedge with `gate` true: a door in open country drawn as a
## wooden gate in that band). Over stone as well, built by RoomSides as a run of pieces (LowWallRun), not a band: parapet
## (a wall top's battlement, FIX.71), low_wall (a waist-high garden wall, a town edge of FIX.57) and earth_wall (the
## turf crest of Caras Galadhon's green earth wall, 2026-10-15), palisade (a palisaded settlement's outer ring, FEAT.200) and town_wall (a walled town's, Settlements.TOWN_WALLS). open_water: a room of water's side onto inland water no room
## holds -- a river's carved channel beside it, the Lhun mouth (MAPEDIT.46/59) -- open with no bank, and not the sea (its colour).
const SIDE_KINDS: Array[String] = ["sea_edge", "open_water", "cliff", "crag", "scree", "ruin_wall", "thorns", "wood_edge", "brush", "fence",
	"bank", "hedge", "parapet", "low_wall", "earth_wall", "palisade", "town_wall"]
## How high a side kind stands (`height`): from the words, or a number.
const SIDE_HEIGHTS: Array[String] = ["low", "high"]
## The part of a side a side kind keeps to (`along`), where the words say so: half or the end of it towards a compass way.
const SIDE_ALONG: Array[String] = ["west half", "east half", "north half", "south half", "west end", "east end",
	"north end", "south end"]
const SLOTS: Array[String] = [
	"floor_nw", "floor_ne", "floor_sw", "floor_se", "floor_center", "edge_north",
	"edge_south", "edge_east", "edge_west",
]

static func empty() -> Dictionary:
	return {"schema": SCHEMA, "world": "mume", "terrain": {}, "regions": {}, "areas": {}, "rooms": {}, "spaces": {}}

## What an entry of the `spaces` section may say, and what counts as a valid value. Only what a
## hand or a rule writes: the members, frames, footprint and scale that are worked out from them are
## MapLayout's, never stored (docs/current/map-layout.md, "The overlay").
##
##   name       what the editor and tools/spaces.gd call it
##   aliases    players' nicknames for it (FEAT.83, DESIGN 4.3), which every space lookup finds it by as by its name; a
##              hand's name or alias wins over a rule's name (SpaceNames)
##   family     what kind of space it is, one lower-case word (house, cave, patch, stack, legend, path ...): stored with
##              the space and read by `family` alone, never from its id (FEAT.83, docs/tasks/archive/space-model/DESIGN.md 2.1);
##              not `kind`, which is its model's kind
##   rooms      its members by room key, `mume:<server id>`, `fp:<fingerprint>` or, read from older
##              files, the map id; `add` and `remove` are a hand's changes to what a rule found; `house_join` the
##              added rooms of a building that joined the place (FEAT.271), rooms of the bake's land until the join
##   rule, seed the rule that finds its members (MapLayout.RULES), and the room it starts from
##   anchor     {"room", "side", "to"}: the room it is entered from, the compass side of that room it
##              lies on (or "up" or "down" for a space entered by a stair or a shaft), and the member
##              that side leads to
##   footprint  {"at": [east, north], "size": [east-west, north-south], "facing": bearing}, in room
##              units (a room is 16 across) round the anchor room's middle; any of the three. Or
##              {"own": true}: a miniature standing in its own rooms' cells, at full size, where they are
##              free (MapLayout.place_in_own_cells())
##   display    portal, miniature, hidden or group; unsaid, the fit check decides. A group is drawn nowhere: its
##              rooms are ordinary rooms of the frame round it, with lines of that frame (R4, `sdraw group`)
##   icon       what a portal is drawn as (MapLayout.ICONS); unsaid, its rooms decide
##   model      a model file drawn as a portal's outside instead of its icon's own shape: the res:// path of an
##              imported .glb (MODEL_SUFFIX), fitted whole into the footprint and stood on its ground
##              (PortalIcon.build_model()); the icon still says what kind of place it is. Unsaid, a ruin, a castle,
##              a tower or an evil place's gate may be drawn by a Meshy model of it (EntranceModels); "built"
##              (MODEL_BUILT) keeps the icon's own shape
##   footing    how its `model` meets the land (FOOTINGS), the land cut away under its footprint and the model its ground
##              there, with no foot or plate (FIX.308): "cut", sunk level so the top of its own banks (`model_rim`)
##              meets the land along its footprint's edge -- a sunken place, Rivendell's valley with its own river;
##              "draped", laid on the land's slope as a town's is (Placement.drape()), the land kept under it -- Fornost's
##              Old Castle in its ruins on its granite hill
##   model_ruins  true: the `model` stands in a ruin's broken ring of walls and roofless houses on the whole footprint
##              (TownModel.ruins())
##   town_gate  a town's main gate (TOWN_GATES): "great", a great gatehouse with tall towers, a storey over the way through
##              and a portcullis (TownModel.great_gatehouse())
##   model_rim  with footing "cut": the height of the top of the model's own banks over its bottom, a share of its
##              height (0..1)
##   walls      what its rooms' indoor walls are for, where their words state no wall of their own (SPACE_WALLS, FIX.793 S2a):
##              "dungeon", a dungeon, prison, crypt or cellar, drawn in the dungeon kit (WallKitRule.built_of()); unsaid, its
##              builders' indoor wall
##   kind       what kind of place it is (SPACE_KINDS, S-15): a hand's word over the rules' (the Last Bridge Fortress, a keep); "wreck", a ship's
##              wreck lying on a sea bed (ShipModel.wreck_pieces(), MAPEDIT.6)
##   scale      what a miniature's rooms are drawn at, over what the footprint gives
##              Each of these three may also be "auto" (AUTO): unsaid, whatever a layer under says
##   origin, evidence  why it exists: "rule" or "hand", and what earned it
##   state      "rejected": a candidate turned down, kept so that the rule does not offer it again;
##              "accepted" over a layer that turned it down
##   members    of a rejection of a rules' space found.json does not hold: the rooms it turns down, by room key, which
##              keep the space apart from S-18's one-place merge (SpaceRules.listed_apart_rooms(); FEAT.83 step 5a: the
##              rules mint that space's id only after S-18 has run)
##   floor      what the dry ground of its rooms under rock is laid with (FLOORS, SpaceFloor): "cave", the cave's own
##              rock whatever each room's terrain says (a goblin city's guard rooms are INDOORS on the map and were
##              cobbled like a street), and rock, not a house, in a cell its rooms left (MapWindow.sync_masses());
##              "rooms", each room's own ground, which is also what unsaid means and is there
##              so that a layer can take back a "cave" said under it. It says nothing of heights: the rooms of a
##              space drawn as a frame stand level on their storeys whatever it says (docs/current/map-knowledge.md,
##              "The Pandora map")
##   below      "shown": with the body in the space, its storeys under the body's are drawn too, down to its lowest
##              (BELOW, Storeys.below_shown()): a shaft seen down its void. The storeys over the body's stay undrawn.
##              Unsaid or "hidden", one storey at a time, as everywhere else. "seen", for a miniature only: its storeys
##              under the entrance's are drawn from the entrance's storey and outside it too, and the floor of an
##              entrance-storey room over them is see-through (Storeys.seen_below()): a wreck seen through the sea
##   layout     which rooms its local layout, its box and so its fit count (LAYOUTS, LayoutPlacement.counted_rooms()):
##              "held", the rooms it holds, which is also what unsaid means; "named", every room it names, those a
##              smaller space took from it too, so that the rooms it still holds stand where they stood before that
##              space was made. Written by tools/pandora_place.py for the space an area's rooms leave (`place.leaves`)
##   taken_by   with layout "named": the spaces nested inside it whose rooms it still counts, the ones that took
##              rooms from it (ids of spaces). A room it names that a space outside it holds is counted anyway; one a
##              space nested in it holds is counted only where that space is named here, since a nested space holds
##              its rooms whether or not the other took any (Tharbad: the dungeons' space stands inside the town, under
##              The Cellar; the town's inn, towers and houses are not counted, as without the dungeons' entry).
##              Written by tools/pandora_place.py for a left space the area's space stands inside (`place.leaves`
##              {"space", "inside": true})
##
## The rules (SpaceRules) find most spaces at every load and write none of this; an entry under the id
## of a space they found says only what a hand changed about it, laid over what they found.
const SPACE_FIELDS: Dictionary = {
	"name": "name", "family": "family", "rooms": "keys", "add": "keys", "remove": "keys", "house_join": "keys", "rule": "rule", "seed": "key",
	"front": "way", "into": "key", "portals": "portals", "display": "display", "icon": "icon", "scale": "space_scale",
	"origin": "space_origin", "evidence": "text", "state": "state", "note": "text", "ground": "terrain",
	"floor": "floor", "heights": "heights", "layout": "layout", "kind": "space_kind", "taken_by": "space_ids",
	"model": "model", "below": "below",
	"model_height": "model_height",
	"model_scale": "model_scale",
	"model_shift": "model_shift",
	"stairwell_model": "model",
	"footing": "space_footing",
	"model_rim": "model_rim",
	"model_ruins": "space_flag", "house_model": "space_flag", "house_under": "space_flag", "house_apart": "space_flag",
	"town_gate": "town_gate",
	"earthworks": "earthworks",
	"frame": "frame", "parent": "space_parent",
	# Its stored number (FEAT.106, SpaceSchema.number_of()): what settles a tie of the placing order and seeds its looks.
	"number": "space_number",
	"aliases": "aliases",
	"walls": "space_walls",
	"members": "keys",
	# FEAT.118: "rooms" makes a miniature's rooms land rooms of the bake, each at its own floor (LayoutLand.land_rooms());
	# "seat" keeps one that P2's rule would take on its seat.
	"land": "space_land",
}
## What a space's `model` must be: a res:// path to a .glb the project has imported.
const MODEL_PREFIX: String = "res://"
const MODEL_SUFFIX: String = ".glb"
## A space's `model` that keeps its icon's own shape where a Meshy model of the place would be drawn (EntranceModels).
const MODEL_BUILT: String = "built"
## What a space's `heights` may say. "stated": the rooms of the space stand at the heights the layers say, 0 where
## none says one: the client's own rule (SpaceElevation.Solver.find_pairs()) raises no room of it. For a space placed
## from a map that knows the heights (tools/pandora_place.py), where that rule raised rooms on top of Pandora's storeys.
const HEIGHTS: Array[String] = ["stated"]
## What a space's `footing` may say, the land cut away under its footprint and its model its ground there (GroundEdges.cuts_land()):
## "cut", the model sunk level by its banks (ModelFooting.seat()); "draped", its ground laid on the land's slope.
const FOOTINGS: Array[String] = ["cut", "draped"]
## What a town's main gate may be drawn as (TownModel.walled()): "great", a great gatehouse.
const TOWN_GATES: Array[String] = ["great"]
## What a space's `kind` may say: the kinds the rules name (S-15, SpaceRules.KIND_ICON), a hand's word over theirs.
## A room's `envelope` (TODO FEAT.29): its presets, its edges, the dressing it may hold, where its glow may stand and its
## origins; and the reach, a hall's pitch and a glow's strength, in their ranges (tools/place_envelopes.py mirrors them).
const ENVELOPE_PRESETS: Array[String] = ["cavern", "hall", "chasm"]
const ENVELOPE_EDGES: Array[String] = ["dark", "rock", "drop"]
const ENVELOPE_DRESSING: Array[String] = ["stalagmite", "boulder", "rubble", "pillar_row", "water"]
const ENVELOPE_GLOW_AT: Array[String] = ["middle", "north", "east", "south", "west", "northeast", "northwest", "southeast",
	"southwest", "below"]
const ENVELOPE_ORIGINS: Array[String] = ["reading", "hand"]
const ENVELOPE_REACH := Vector2(4.0, 96.0)
const ENVELOPE_PITCH := Vector2(4.0, 32.0)
const ENVELOPE_STRENGTH_MOST: float = 2.0
## What an envelope says of one side of its room (its `sides`, by compass side): "edge" -- "wall" (the rock stands at
## the room's edge, curving and broken: the words give a near wall), "rim" (a ragged walkable rim, broken ground past it
## going into the dark), "drop" (the ground falls away: a chasm's) or "open" (the floor fades into the dark, the
## preset's own) -- and optionally "recesses" (blocked passage mouths pressed into a wall, 0 to ENVELOPE_RECESSES_MOST),
## "door" ("boulder": the side's door is a boulder closing a mouth in the rock), "origin" and "evidence".
const ENVELOPE_SIDE_EDGES: Array[String] = ["wall", "rim", "drop", "open"]
const ENVELOPE_RECESSES_MOST: int = 6
const ENVELOPE_DOORS: Array[String] = ["boulder"]
## A room lamp's kinds and where its words may put it (the field `lamp`; RoomLamps draws them).
const LAMP_KINDS: Array[String] = ["torch", "fire", "campfire", "lamp", "fungus", "lava", "glow", "wall_torches"]
const LAMP_FROM: Array[String] = ["north", "east", "south", "west", "northeast", "northwest", "southeast", "southwest",
	"above", "below"]
const SPACE_KINDS: Array[String] = ["dark tower", "tower", "gate", "keep", "temple", "barrow", "mine", "cave", "inn", "hut",
	"house", "stair", "shaft", "door", "path", "town", "village", "wreck"]
## What a space's `floor` may say (SpaceFloor.CAVE, SpaceFloor.ROOMS).
const FLOORS: Array[String] = ["cave", "rooms"]
## What a space's `below` may say (Storeys.below_shown()). "shown": while the body is in the space, its storeys under
## the body's are drawn with it, down to its lowest, so that a shaft is seen down its void; "hidden", a storey alone
## (or with its town under it), which is also what unsaid means and is there so that a layer can take back a "shown"
## said under it; "seen", a miniature's storeys under its entrance's drawn with it, seen through a see-through floor
## (Storeys.seen_below()).
const BELOW: Array[String] = ["shown", "hidden", "seen"]
## What a space's `layout` may say (LayoutPlacement.counted_rooms()).
const LAYOUT_NAMED: String = "named"
## "over": a perch and its foot (SpaceRules, an open space) laid out as any miniature is, so that the perch stands over
## its foot on the same spot, a storey up, and not beside it: a flet up the ladder of its tree (the user, 2026-10-09,
## of the trees a place reading says are climbed straight up: "Over the foot"). LayoutPlacement.lay_out().
const LAYOUT_OVER: String = "over"
const LAYOUTS: Array[String] = ["held", LAYOUT_NAMED, LAYOUT_OVER]
## "pandora": a space whose rooms are placed by the user's 2015 Pandora map (tools/pandora_place.py wrote them into
## data/overlays/pandora.json; retired 2026-10-24, FEAT.109: its lines are the hand layer's, data/world/readings/retired/), with `evidence` "pandora:mume2015: ..." (docs/current/map-knowledge.md, "The Pandora map").
const SPACE_ORIGINS: Array[String] = ["rule", "hand", "pandora"]
const SPACE_WALLS: Array[String] = ["dungeon"]
const SPACE_STATES: Array[String] = [SpaceIds.REJECTED, SpaceSchema.ACCEPTED]
## What a layer writes for a space's display, icon or scale to leave it unsaid over a layer under it that
## says it: the shipped layer's "portal" comes back at the next load from a user's layer that only drops
## the field, since a save writes nothing for a field it does not have. MapLayout.resolve_entry() takes it
## as the field not said at all (without_auto()), and a save writes it only over a layer that says the
## field (difference()).
const AUTO: String = "auto"
const AUTO_FIELDS: Array[String] = ["display", "icon", "scale"]

## The Model field's choices: Auto, then every model a space may be drawn as.
static func model_choices() -> Array:
	var choices: Array = [["auto", "Auto", ""]]
	for icon: String in MapLayout.ICONS:
		choices.append([icon, icon.replace("_", " ").capitalize(), icon])
	return choices

## A space's entry with every "auto" of AUTO_FIELDS taken out, as if the field were not said: the entry
## itself where it has none, else a copy.
static func without_auto(entry: Dictionary) -> Dictionary:
	var result: Dictionary = entry
	for field: String in AUTO_FIELDS:
		var value: Variant = entry.get(field)
		if value is String and value == AUTO:
			if is_same(result, entry):
				result = entry.duplicate(true)
			result.erase(field)
	return result
## How large a Portal may be, in room units (a front Portal's fit, OpsPortals.size_footprint()).
const FOOTPRINT_REACH: float = 256.0
## What a Portal a hand set may look (overlay schema 4, SpaceSchema): the front's "none" (nothing drawn at the main way)
## or "door" (a legend's home), another way's "model" or "none".
const PORTAL_LOOKS: Array[String] = ["none", "door", "model"]

## Returns "" when an entry of the `spaces` section is usable, or a description of the first
## problem. A layer may say one field of a space and leave the rest to the layers under it.
## `members` lists the rooms a rejection turns down (SpaceRules.listed_apart_rooms()) and nothing else: a hand's own space
## lists its rooms as `rooms` (SpaceSchema.hand_picks_rooms()). An entry that is not turned down and says `members` is
## refused, since the layout would read it as asking for a rules' space by its id and bind none of its rooms
## (FIX.660: Farthing Lane's instance, 2026-11-25, was so ignored).
static func space_error(patch: Dictionary) -> String:
	if patch.has("members") and not SpaceIds.is_rejected(patch):
		return "'members' only lists the rooms a rejection (\"state\": \"rejected\") turns down; a hand's space lists its rooms as 'rooms'"
	for key: String in patch:
		if not SPACE_FIELDS.has(key):
			return "Unknown field '%s'" % key
		if not valid_space_value(str(SPACE_FIELDS[key]), patch[key]):
			if key == "model":
				return "Invalid value for 'model': %s is not the res:// path of an existing .glb" % str(patch[key])
			return "Invalid value for '%s'" % key
	return ""

## Whether `key` names a way a Portal serves (overlay schema 4, SpaceIds.way_key()): "<room key> <direction>", a
## compass side or up or down.
static func valid_way(key: Variant) -> bool:
	if not key is String:
		return false
	var way: PackedStringArray = SpaceIds.way_of(str(key))
	return valid_room_key(way[0]) and (way[1] in BOUNDARY_SIDES or way[1] in MapLayout.VERTICAL)

## Whether a space's `portals` (SPACE_FIELDS) are well formed (overlay schema 4, SpaceSchema; DESIGN 2.1): what a hand set,
## keyed by the way each serves (valid_way(); SpaceSchema.MAIN_WAY for the main way's, whichever it is), each of
##   at        its middle, absolute, [east, north] in cells of the frame it stands in: the front's footprint, another
##             way's model where a hand stood it (FEAT.84)
##   size      the front's footprint [width, depth] in cells, more than nothing, at most FOOTPRINT_REACH units
##   facing    the bearing it faces, in degrees; own: the front's fit is its rooms' own cells (place_in_own_cells())
##   look      PORTAL_LOOKS: the front's "none" (nothing drawn at the main way) or "door" (a legend's home), another
##             way's "model" (the place's model stands there) or "none" (a plain way in, which also stops the rules' model)
##   stands    "room": the front's model stands on its outside room's floor, not on the land of its own cells
##             (LayoutPlacement's `floor_by`; the Dwarven Guard Tower east of End of the Worn Trail, 2026-10-08)
##   icon, model, evidence  another way's model and why; `sized` its width in metres (2 to 32, a great gate),
##             `sized_front` how much of its depth stands inside the room (0 to 1), `sink` how far it is sunk under the
##             room's floor (0 to 4 metres, its own platform's height: the East Gate of Moria, MAPEDIT.13), both with `sized`.
## A model stands across a compass side (SpaceEntries.place_side_doors()): a way up or down takes none of its own.
static func valid_portals(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key: Variant in value:
		if not (key is String and key == SpaceSchema.MAIN_WAY) and not valid_way(key):
			return false
		if not value[key] is Dictionary:
			return false
		var said: Dictionary = value[key]
		var across: bool = str(key) == SpaceSchema.MAIN_WAY or SpaceIds.way_of(str(key))[1] in BOUNDARY_SIDES
		for field: Variant in said:
			var given: Variant = said[field]
			match str(field):
				"at":
					if not given is Array or (given as Array).size() != 2 or not finite_number(given[0]) or not finite_number(given[1]):
						return false
				"size":
					if not given is Array or (given as Array).size() != 2:
						return false
					for axis: Variant in given:
						if not finite_number(axis) or float(axis) <= 0.0 or float(axis) * SpaceSchema.UNITS > FOOTPRINT_REACH:
							return false
				"offset":
					# SpaceSchema.OFFSET: a layer of schema 3's place round the room its way leaves from, room units, read once (a save writes `at`).
					if not given is Array or (given as Array).size() != 2:
						return false
					for axis: Variant in given:
						if not finite_number(axis) or absf(float(axis)) > FOOTPRINT_REACH:
							return false
				"facing":
					if not finite_number(given):
						return false
				"own":
					if not given is bool:
						return false
				"claim":
					# the `size` is the layout's claim on the land only, a rule's (tools/house_spaces.py), never the drawn box: the bake's
					# near rule sizes the model (bake/building_size.py, FIX.797 slice 2); a person's size has no claim and is drawn
					if not (given is bool and given and said.has("size")):
						return false
				"look":
					if not given in PORTAL_LOOKS:
						return false
				"stands":
					if not (given is String and given == "room"):
						return false
				"icon":
					if not given in MapLayout.ICONS or not across:
						return false
				"model":
					if not valid_model(given) or not across:
						return false
				"evidence":
					if not given is String:
						return false
				"sized":
					if not across or not finite_number(given) or float(given) < 2.0 or float(given) > 32.0:
						return false
				"sized_front":
					if not finite_number(given) or float(given) < 0.0 or float(given) > 1.0 or not said.has("sized"):
						return false
				"sink":
					if not finite_number(given) or float(given) < 0.0 or float(given) > 4.0 or not said.has("sized"):
						return false
				_:
					return false
	return true

## What one of a space's `entrances` is drawn as: its `display`, else "portal" where it names an icon or a model, else "plain".
## A hand's `at` or `facing` alone (FEAT.84, another way's Portal moved or turned in the editor) is "rule": the model the
## rules stand there, where the hand put it.
static func entrance_display(entrance: Dictionary) -> String:
	if entrance.has("display"):
		return str(entrance["display"])
	if entrance.has("icon") or entrance.has("model"):
		return "portal"
	return "rule" if entrance.has("at") or entrance.has("facing") else "plain"

## The displays an entrance may have: a model of the place, a plain way, or the rules' model placed by a hand.
const ENTRANCE_DISPLAYS: Array[String] = ["portal", "plain", "rule"]

## Whether a space's `model` names a model the project has: a res:// path ending .glb that the resource
## loader finds (the imported file, which an exported game has too), or "built" for the icon's own shape.
static func valid_model(value: Variant) -> bool:
	if not value is String:
		return false
	var path: String = value
	if path == MODEL_BUILT:
		return true
	return path.begins_with(MODEL_PREFIX) and path.to_lower().ends_with(MODEL_SUFFIX) and ResourceLoader.exists(path)

static func valid_space_value(kind: String, value: Variant) -> bool:
	if kind in ["display", "icon", "space_scale"] and value is String and value == AUTO:
		return true
	match kind:
		"name":
			return value is String and not (value as String).strip_edges().is_empty()
		"text":
			return value is String
		"key":
			return valid_room_key(value)
		"keys":
			if not value is Array:
				return false
			for key: Variant in value:
				if not valid_room_key(key):
					return false
			return true
		"rule":
			return value in MapLayout.RULES
		"display":
			return value in SpaceSchema.DISPLAYS.values()
		"icon":
			return value in MapLayout.ICONS
		"space_origin":
			return value in SPACE_ORIGINS
		"terrain":
			return value in TERRAINS
		"state":
			return value in SPACE_STATES
		"space_kind":
			return value in SPACE_KINDS
		"family":
			return value is String and (value as String).is_valid_ascii_identifier() and value == (value as String).to_lower()
		# Players' nicknames for the space (FEAT.83, docs/tasks/archive/space-model/DESIGN.md 4.3: "vellum" for the troll place west of
		# the Slag Pit): a list of words, each found by every space lookup as its name is (SpaceNames). A hand's, set by salias.
		"aliases":
			if not value is Array:
				return false
			for alias: Variant in value:
				if not alias is String or (alias as String).strip_edges().is_empty():
					return false
			return true
		"floor":
			return value in FLOORS
		"heights":
			return value in HEIGHTS
		"below":
			return value is String and value in BELOW
		"layout":
			return value in LAYOUTS
		"space_ids":
			if not value is Array:
				return false
			for id: Variant in value:
				if not id is String or (id as String).strip_edges().is_empty():
					return false
			return true
		# The numbers the space's own frame is laid out by, no room (FEAT.83, docs/tasks/archive/space-model/DESIGN.md 2.3;
		# LayoutPlacement.frame_numbers()): {"base": [x, y, z]}, the MMapper cell its storey 0 is chosen by (a perch's
		# foot's), and for a perch "toward": [x, y, 0], the way its row runs. Seeded once, when the space is made or its
		# rooms change (OpsMembership); unsaid, seeded from the room its way in leads into at every load until the rekey.
		"frame":
			return SpaceIds.valid_frame(value)
		# The space it is drawn in, "" for the world (FEAT.83, DESIGN 2.5): stored, not derived from a room.
		"space_parent":
			return value is String
		"space_scale":
			return finite_number(value) and float(value) > 0.0 and float(value) <= 1.0
		"space_number":
			return finite_number(value) and float(value) >= 0.0 and float(value) == floorf(float(value))
		"space_land":
			return value is String and value in ["rooms", "seat"]
		"space_footing":
			return value is String and value in FOOTINGS
		"town_gate":
			return value is String and value in TOWN_GATES
		"space_flag":
			return value is bool
		"space_walls":
			return value in SPACE_WALLS
		# With footing "cut": where the top of the model's own banks lies over its bottom, a share of its height.
		"model_rim":
			return finite_number(value) and float(value) >= 0.0 and float(value) <= 1.0
		"model":
			return valid_model(value)
		# How tall the `model` stands at most, in world units (LocalSpaceRoot.build_shell()): a tall narrow model (a
		# tower) is fitted to its storeys, not stretched up to fill the footprint's width.
		"model_height":
			return finite_number(value) and float(value) > 0.0
		# How much larger than its footprint the `model` is drawn: a miniature's shell (LocalSpaceRoot.build_shell()), its
		# front kept on the footprint's front, a landmark a hand wants seen, larger than the rooms under it (MAPEDIT.28's
		# Decaying Tower); a portal's model (PortalIcon), centred on it: Rivendell's valley over the hole cut for it.
		"model_scale":
			return finite_number(value) and float(value) > 0.0 and float(value) <= 3.0
		# How far the `model` stands off the middle of its footprint, [x, z] in the place's own frame (east and south
		# where the frame is the world's): Bree's gate tower "more to the right" (the user, 2026-10-10).
		"model_shift":
			return value is Array and (value as Array).size() == 2 and finite_number(value[0]) and finite_number(value[1])
		# A place's earthworks drawn in the ground round its rooms (SurroundMesh.earthworks_of(), FIX.212: Caras
		# Galadhon's green wall and its fosse): {"storey": the storey of the place whose ground they shape, "bank": {"line":
		# [[east, north], ...] cells of the place's frame, "top": its height over that storey's floor}, "fosse": {"line",
		# "depth": how deep under it}, "spans": [room keys a fosse is dug under: a bridge]}; either of bank and fosse.
		"earthworks":
			return valid_earthworks(value)
		# The main way (overlay schema 4, SpaceSchema): "<outside room> <direction>" (valid_way()); discovery, its name, a
		# miniature's window go by it. Its Portal and the others are `portals` (valid_portals()).
		"way":
			return valid_way(value)
		"portals":
			return valid_portals(value)
	return false

## Whether a value names a room as the overlay keys rooms: `mume:<server id>`, `fp:<fingerprint>`, a map
## id, or an old `local:<export's hash>:<map id>`, which is read to be written again as a fingerprint.
static func valid_room_key(value: Variant) -> bool:
	if not value is String:
		return false
	var key: String = value
	if key.begins_with(MapCatalogue.FINGERPRINT_PREFIX):
		return MapCatalogue.valid_fingerprint(key.trim_prefix(MapCatalogue.FINGERPRINT_PREFIX))
	if key.begins_with(MapCatalogue.LOCAL_PREFIX):
		var rest: String = key.trim_prefix(MapCatalogue.LOCAL_PREFIX)
		var cut: int = rest.rfind(":")
		if cut < 0 or not (rest.left(cut).is_empty() or rest.left(cut).is_valid_hex_number()):
			return false
		key = rest.substr(cut + 1)
	elif key.begins_with(OverlayKeys.SERVER_PREFIX):
		key = key.trim_prefix(OverlayKeys.SERVER_PREFIX)
	return key.is_valid_int() and int(key) >= 0 and str(int(key)) == key

## Returns "" when the patch is usable, or a description of the first problem.
static func patch_error(patch: Dictionary) -> String:
	for key: String in patch:
		if not FIELDS.has(key):
			return "Unknown field '%s'" % key
		if not valid_value(str(FIELDS[key]), patch[key]):
			return "Invalid value for '%s'%s" % [key, (": " + hand_error(patch[key])) if str(FIELDS[key]) == "hand_props" else ""]
	return ""

## Whether `value` is a Dictionary of compass sides (BOUNDARY_SIDES), each side's word passing `ok`.
static func per_side(value: Variant, ok: Callable) -> bool:
	return value is Dictionary and (value as Dictionary).keys().all(func(side: Variant) -> bool: return side is String \
			and side in BOUNDARY_SIDES and ok.call(value[side]))

static func valid_value(kind: String, value: Variant) -> bool:
	match kind:
		"color":
			return value is String and Color.html_is_valid(value)
		"environment":
			return value in ENVIRONMENTS
		"sky":
			return value in SKY_NAMES
		"looks_out":
			# "all": a room open all round (a roof over its land, Elostirion's), the world seen past every side.
			if not value is Dictionary or not str((value as Dictionary).get("side", "")) in ["north", "east", "south", "west", "all"]:
				return false
			for part: Variant in value:
				if not part in ["side", "note", "sees"]:
					return false
			# `sees`: the landmarks (data/landmarks.json ids) the hand says are seen from the room besides those its foot sees.
			if (value as Dictionary).has("sees"):
				if not value["sees"] is Array or (value["sees"] as Array).is_empty():
					return false
				for each: Variant in value["sees"]:
					if not each is String or (each as String).is_empty():
						return false
			return not (value as Dictionary).has("note") or value["note"] is String
		"masonry":
			return value in MASONRY
		"boundary_kind":
			return value is String and value in BOUNDARY_KINDS
		"town_edge":
			return value is String and value in TOWN_EDGE_KINDS
		"elven_roof":
			return value is String and value in ELVEN_ROOFS
		"culture":
			return value is String and value in MATERIAL_CULTURES
		"road_style":
			return value in ROAD_STYLES
		"streets":
			return value is String and value in STREET_FLOORS
		"name":
			return value is String and not (value as String).strip_edges().is_empty()
		"text":
			return value is String
		"rise":
			return (value is float or value is int) and float(value) >= 0.0 and float(value) <= 20.0
		"scale":
			if not (value is float or value is int):
				return false
			var number: float = float(value)
			return is_finite(number) and number >= 0.0 and number <= 4.0
		"variant":
			return (value is int or value is float) and int(value) >= 0 and int(value) < 64
		"span":
			if not value is Array or (value as Array).size() != 2:
				return false
			for number: Variant in value:
				if not (number is float or number is int) or float(number) < 0.5 or float(number) > 40.0:
					return false
			return float(value[0]) <= float(value[1])
		"names":
			if not value is Array:
				return false
			for entry: Variant in value:
				if not entry is String:
					return false
			return true
		"flag": return value is bool
		"filler":
			return valid_filler(value)
		"land":
			return valid_land(value)
		"props":
			if not value is Array:
				return false
			for entry: Variant in value:
				if not valid_prop(entry):
					return false
			return true
		"hand_props":
			return hand_error(value).is_empty()
		"baked_props":
			if not value is Array:
				return false
			for entry: Variant in value:
				if not valid_baked(entry):
					return false
			return true
		"removals":
			if not value is Array:
				return false
			for item: Variant in value:
				# Only what the room's own lists did not put there: those are edited in the list.
				if not item is String or not valid_item_id(item) or not str(item).get_slice(":", 0) in ["baked", "reading", "seed"]:
					return false
			return true
		"fingerprints":
			if not value is Dictionary:
				return false
			for item: Variant in value:
				if not item is String or not valid_item_id(item) or not str(item).get_slice(":", 0) in ["baked", "reading", "seed"]:
					return false
				if not value[item] is String or (value[item] as String).is_empty():
					return false
			return true
		"places":
			if not value is Dictionary:
				return false
			for item: Variant in value:
				if not item is String or not valid_item_id(item) or str(item).get_slice(":", 0) in ["list", "hand"]:
					return false
				var way: bool = item in ["exit:up", "exit:down"]
				if not value[item] is Dictionary or not valid_placement(value[item], WAY_PLACEMENT_KEYS if way else PLACEMENT_KEYS):
					return false
				if way and (value[item] as Dictionary).has("reach") and not (finite_number(value[item]["reach"])
						and float(value[item]["reach"]) > 0.0 and float(value[item]["reach"]) <= 2.0 * Grid.LEVEL_HEIGHT):
					return false
			return true
		"boundaries":
			return per_side(value, func(word: Variant) -> bool: return word is String and word in BOUNDARY_KINDS)
		"trodden": return per_side(value, func(style: Variant) -> bool: return style is String and style in ROAD_STYLES)
		"door_looks":
			return per_side(value, func(word: Variant) -> bool: return word is String and word in DOOR_LOOKS)
		"door_sizes":
			return per_side(value, func(scale: Variant) -> bool: return finite_number(scale) \
					and float(scale) >= DOOR_SIZE_RANGE.x and float(scale) <= DOOR_SIZE_RANGE.y)
		"door_leaves", "one_sided_doors":
			return per_side(value, func(word: Variant) -> bool: return word is String and not (word as String).strip_edges().is_empty())
		"side_kinds":
			if not value is Dictionary:
				return false
			for side: Variant in value:
				var entry: Variant = value[side]
				# A word of another type than a list's is refused by its type first: asking a typed Array[String] for a
				# number is an engine error, and the refusal came of that (tests/waterfront_smoke.gd, 2026-10-08).
				if not side is String or not side in BOUNDARY_SIDES or not entry is Dictionary or not entry.get("kind") is String or not entry.get("kind") in SIDE_KINDS:
					return false
				for part: Variant in entry:
					if not part in ["kind", "height", "evidence", "along", "gate", "cliff", "seen"]:
						return false
				if entry.has("height") and not finite_number(entry["height"]) and not (entry["height"] is String and entry["height"] in SIDE_HEIGHTS):
					return false
				if entry.has("along") and not (entry["along"] is String and entry["along"] in SIDE_ALONG):
					return false
				if entry.has("gate") and not (entry["gate"] is bool and entry.get("kind") in ["fence", "hedge"]):
					return false
				# A gate in plain sight the map flags HIDDEN (MapPresentation.seen_gate(), MAPEDIT.24): only with a gate.
				if entry.has("seen") and not (entry["seen"] is bool and bool(entry.get("gate", false))):
					return false
				# A sea edge from a cliff top (the user, 2026-10-04): a face of rock down to the sea, the side still open.
				if entry.has("cliff") and not (entry["cliff"] is bool and entry.get("kind") == "sea_edge"):
					return false
				if not entry.get("evidence", "") is String:
					return false
			return true
		"ways": return RoomWays.valid_ways(value)
		"no_exits": return LayoutPipeline.valid_no_exits(value)
		# A model a hand gives the house a room is in, standing over its rooms (MapRoof.named_house_model()).
		"house_model":
			return value is String and str(value).begins_with("res://") and str(value).ends_with(".glb") and ResourceLoader.exists(str(value))
		"house_in_place":
			return value is Dictionary and str((value as Dictionary).get("icon", "")) in IN_PLACE_ICONS \
				and not str((value as Dictionary).get("with", "")).is_empty() and (value as Dictionary).size() == 2
		"built_floor":
			if value == null or value is bool:
				return true
			if not value is Dictionary:
				return false
			for key: Variant in value:
				if not str(key) in ["origin", "evidence"] or not value[key] is String:
					return false
			return true
		"way_models":
			if not value is Dictionary:
				return false
			for direction: Variant in value:
				if not direction in ["up", "down"] or not value[direction] is String or str(value[direction]).is_empty():
					return false
			return true
		"path_course":
			if not value is Dictionary or (value as Dictionary).is_empty():
				return false
			for side: Variant in value:
				if not side in BOUNDARY_SIDES:
					return false
				if value[side] is Array:
					# The course's own cells, [[x, y], ...], from the cell beside the room to the one beside the other.
					if (value[side] as Array).is_empty():
						return false
					for cell: Variant in value[side]:
						if not cell is Array or (cell as Array).size() != 2:
							return false
				elif not value[side] in PATH_COURSES:
					return false
			return true
		"elevation":
			# Two storeys up or down at most; null for none.
			return value == null or (finite_number(value) and absf(float(value)) <= 9.2)
		"climb":
			return value == null or valid_climb(value)
		"position":
			return valid_position(value)
		"local":
			return valid_local(value)
		"size":
			return valid_size(value)
		"room_scale":
			return finite_number(value) and float(value) > 0.0 and float(value) <= 1.0
		"relief_scale":
			return finite_number(value) and float(value) >= 0.7 and float(value) <= 1.0
		"waterfront":
			if not value is Dictionary or not value.get("kind") in ["pier", "jetty", "dock", "landing", "quay", "vessel"] \
					or not value.get("deck", "planks") in ["planks", "logs", "stone"] or not value.get("ruined", false) is bool \
					or not value.get("hull", "ship") in ["ship", "ferry"]:
				return false
			for side: Variant in value.get("water_sides", []):
				if not side in BOUNDARY_SIDES:
					return false
			for part: Variant in value:
				# `hull`: a vessel's ("ship" by default, the deck over the whole cell; "ferry", a small hull in a river's
				# channel with gangplanks to its banks: PropLooks.deck_look(), TODO FIX.113).
				if not part in ["kind", "deck", "water_sides", "ruined", "evidence", "hull"]:
					return false
			return value.get("evidence", "") is String
		"reading_kind":
			if not value is Dictionary or not value.get("kind") is String or (value["kind"] as String).is_empty():
				return false
			for part: Variant in value:
				if not part in ["kind", "amount", "family", "origin", "evidence"] or not value[part] is String:
					return false
			return true
		"mist":
			if not value is Dictionary or not finite_number(value.get("density")) \
					or float(value["density"]) < 0.0 or float(value["density"]) > 0.5:
				return false
			var sides: Variant = value.get("sides", "all")
			if sides is String:
				if not sides in ["all", "water"]:
					return false
			elif sides is Array:
				for side: Variant in sides:
					if not side in BOUNDARY_SIDES:
						return false
			else:
				return false
			for part: Variant in value:
				if not part in ["density", "sides", "origin", "evidence"] or (part in ["origin", "evidence"] and not value[part] is String):
					return false
			return true
		"materials":
			return valid_materials(value)
		"waterfall":
			if not value is Dictionary or not value.get("side", "") in ["", "west", "north", "east", "south"] \
					or not value.get("partner", "across") in ["across", "down", "up"] \
					or not value.get("role", "") in ["", "top", "foot"]:
				return false
			if value.get("partner", "across") != "across" and str(value.get("side", "")).is_empty():
				return false
			# A hand's `corner` (a fall across the corner two rooms meet at, Waterfalls.place()): the side's neighbour
			# that names the corner, with an `across` partner and a side. A hand's `behind`: "opening", a dark opening in
			# the rock behind the falling water (Waterfalls.opening_mesh(), MAPEDIT.25).
			if value.has("corner"):
				var side: int = BOUNDARY_SIDES.find(str(value.get("side", "")))
				var corner: int = BOUNDARY_SIDES.find(str(value["corner"]))
				if side < 0 or corner < 0 or side % 2 == corner % 2 or value.get("partner", "across") != "across":
					return false
			if value.has("behind") and value["behind"] != "opening":
				return false
			# A hand's `width` (units: a massive fall's sheet, wider than its water's own, at most the side) and `along` (where its middle
			# stands on the side, -0.5 its west or south end to 0.5 its east or north end: the same from both rooms; Waterfalls.measure()).
			for part: Variant in value:
				if part in ["width", "along"]:
					if not finite_number(value[part]) or (part == "width" and (float(value[part]) <= 0.0 or float(value[part]) > Grid.SIZE)) \
							or (part == "along" and absf(float(value[part])) > 0.5):
						return false
					continue
				if not part in ["side", "partner", "role", "basis", "origin", "evidence", "corner", "behind"] or not value[part] is String:
					return false
			return true
		"envelope":
			return valid_envelope(value)
		"lamp":
			if not value is Dictionary or not str((value as Dictionary).get("kind", "")) in LAMP_KINDS:
				return false
			for part: Variant in value:
				if not part in ["kind", "from", "dark", "origin", "evidence"] \
						or (part == "from" and not str(value[part]) in LAMP_FROM) \
						or (part == "dark" and not value[part] is bool) \
						or (part in ["origin", "evidence"] and not value[part] is String):
					return false
			return true
		"water_pace":
			if value is Dictionary:
				for part: Variant in value:
					if not part in ["pace", "origin", "evidence"] or (part != "pace" and not value[part] is String):
						return false
				value = (value as Dictionary).get("pace")
			return finite_number(value) and float(value) >= 0.0 and float(value) <= 4.0
		"landmark":
			if not value is Dictionary or not value.get("family") is String:
				return false
			return not value.has("slot") or value["slot"] in SLOTS
	return false

## A room's `envelope` (TODO FEAT.29): every part in its vocabulary or range, a place, an origin and a quote.
static func valid_envelope(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var envelope: Dictionary = value
	for part: Variant in envelope:
		if not part in ["place", "preset", "reach", "edge", "dressing", "glow", "pitch", "mist", "sides", "origin", "evidence"]:
			return false
	if not envelope.get("place") is String or str(envelope["place"]).is_empty() \
			or not envelope.get("preset") in ENVELOPE_PRESETS or not envelope.get("edge") in ENVELOPE_EDGES \
			or not envelope.get("origin") in ENVELOPE_ORIGINS \
			or not envelope.get("evidence") is String or str(envelope["evidence"]).is_empty():
		return false
	if not finite_number(envelope.get("reach")) or float(envelope["reach"]) < ENVELOPE_REACH.x \
			or float(envelope["reach"]) > ENVELOPE_REACH.y:
		return false
	if not envelope.get("dressing", []) is Array:
		return false
	for item: Variant in envelope.get("dressing", []):
		if not item in ENVELOPE_DRESSING:
			return false
	if envelope.has("pitch") and (not finite_number(envelope["pitch"]) or float(envelope["pitch"]) < ENVELOPE_PITCH.x
			or float(envelope["pitch"]) > ENVELOPE_PITCH.y):
		return false
	if envelope.has("mist") and not envelope["mist"] is bool:
		return false
	if envelope.has("sides"):
		if not envelope["sides"] is Dictionary:
			return false
		for side: Variant in envelope["sides"]:
			if not side in BOUNDARY_SIDES or not valid_envelope_side(envelope["sides"][side]):
				return false
	if envelope.has("glow"):
		if not envelope["glow"] is Dictionary:
			return false
		var glow: Dictionary = envelope["glow"]
		for part: Variant in glow:
			if not part in ["color", "strength", "at"]:
				return false
		if not glow.get("color") is String or str(glow["color"]).length() != 6 or not str(glow["color"]).is_valid_hex_number():
			return false
		var strength: Variant = glow.get("strength", 1.0)
		if not finite_number(strength) or float(strength) <= 0.0 or float(strength) > ENVELOPE_STRENGTH_MOST:
			return false
		if not glow.get("at", "middle") in ENVELOPE_GLOW_AT:
			return false
	return true

## One side of an envelope (its `sides`): an edge, and its recesses, its door, origin and quote in their vocabulary.
static func valid_envelope_side(value: Variant) -> bool:
	if not value is Dictionary or not (value as Dictionary).get("edge") in ENVELOPE_SIDE_EDGES:
		return false
	for part: Variant in value:
		match str(part):
			"edge":
				pass
			"recesses":
				# A whole number (JSON reads numbers as floats).
				if not finite_number(value[part]) or float(value[part]) != floorf(float(value[part])) \
						or float(value[part]) < 0.0 or float(value[part]) > ENVELOPE_RECESSES_MOST:
					return false
			"door":
				if not value[part] in ENVELOPE_DOORS:
					return false
			"origin":
				if not value[part] in ENVELOPE_ORIGINS:
					return false
			"evidence":
				if not value[part] is String or str(value[part]).is_empty():
					return false
			_:
				return false
	return true

## A room's `materials` (TODO Y.21): each field in its vocabulary, `how` naming only fields that are there, `rug` and
## `evidence` text.
static func valid_materials(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var lists: Dictionary = {"walls": MATERIAL_WALLS, "floor": MATERIAL_FLOORS, "family": MASONRY, "tone": MATERIAL_TONES,
		"culture": MATERIAL_CULTURES, "state": MATERIAL_STATES, "roof": MATERIAL_ROOFS, "floor_look": ["grand", "common", "ruby", "homes", "shrine", "market"]}
	for part: Variant in value:
		if lists.has(part):
			if not value[part] in lists[part]:
				return false
		elif part in ["rug", "evidence"]:
			if not value[part] is String:
				return false
		elif part == "how":
			if not value[part] is Dictionary:
				return false
			for field: Variant in value[part]:
				if not field in ["walls", "floor", "culture", "state", "roof"] or not value.has(field) \
						or not value[part][field] in MATERIAL_BASES:
					return false
		else:
			return false
	return true

## How far from MMapper's origin a room may be put, in rooms, east or north, and how many storeys up
## or down: a typo is refused rather than sending a room off the map.
const POSITION_REACH: float = 100000.0
const POSITION_STOREYS: float = SpaceIds.POSITION_STOREYS

## Who wrote a room's `position` or `size` line where a command did it for a hand, with the command as its
## `evidence` (R4): "macro" for msquash, mpack and sdraw group, "relax" for the relax solver (phase 3); and "pandora"
## for a line from the user's 2015 Pandora map (tools/pandora_place.py generated them; since FEAT.109 hand-layer lines), its `evidence`
## "pandora:mume2015:<Pandora room id>", or how the room was derived from a neighbour where Pandora has no room for it;
## and "relief" for a `climb` line tools/relief_read.py wrote from its reading of the rooms' texts
## (docs/current/map-knowledge.md, "The relief reading"), its `evidence` "relief:<area>: <the two rooms, the step, why it is a climb>".
const LINE_ORIGINS: Array[String] = ["hand", "macro", "relax", "pandora", "relief", "reading"]

## Whether a room's position or size line's provenance, `origin` or `evidence`, says something valid.
static func valid_provenance(key: String, value: Variant) -> bool:
	if key == "origin":
		return value in LINE_ORIGINS
	return value is String

## The least and the most a ledge may be asked to rise, in units: under the least the ground runs on as a slope and
## no ledge is wanted; the most is three storeys (the land may give what a raising, held to MapElevation.HAND_REACH,
## cannot). How long it may be asked to be, and how far off the middle of the side it may cross.
const CLIMB_RISE: Vector2 = Vector2(0.3, 13.8)
const CLIMB_RUN: Vector2 = Vector2(3.0, 12.5)
const CLIMB_ALONG: float = 6.5
## What a climb may be said to be drawn as: RoomWays.LEDGE_KINDS, which tests/ledge_smoke.gd holds this to (the
## schema lies below the rules that read it).
const CLIMB_KINDS: Array[String] = ["path", "stairs", "slope", "bank"]
## Where a path may be said to be laid, RoomWays.LEDGE_LAYS: along a flank of the lower room, or along the face as a
## serpentine of up to CLIMB_LANES lanes (RoomWays.LEDGE_LANES_MOST). Its `run` is then one lane's length and its
## `along` where it comes over the rim.
const CLIMB_LAYS: Array[String] = ["flank", "face"]
const CLIMB_LANES: int = 3
## A climb's `seed`, where a hand pins it: one of RoomWays.LEDGE_SEEDS (tests/ledge_smoke.gd holds this to it), which
## the pair's ledge makes its choices by in place of the one its two rooms give.
const CLIMB_SEEDS: int = 9973

## A room's `climb`: {"rise": units} with an optional `kind`, `run`, `along`, `lay`, `lanes` and `seed`, and `origin` and `evidence` where a tool
## wrote it (valid_provenance()).
static func valid_climb(value: Variant) -> bool:
	if not value is Dictionary or not finite_number((value as Dictionary).get("rise")):
		return false
	var entry: Dictionary = value
	for key: Variant in entry:
		match str(key):
			"rise":
				if float(entry[key]) < CLIMB_RISE.x or float(entry[key]) > CLIMB_RISE.y:
					return false
			"run":
				if not finite_number(entry[key]) or float(entry[key]) < CLIMB_RUN.x or float(entry[key]) > CLIMB_RUN.y:
					return false
			"along":
				if not finite_number(entry[key]) or absf(float(entry[key])) > CLIMB_ALONG:
					return false
			"kind":
				if not entry[key] in CLIMB_KINDS:
					return false
			"lay":
				if not entry[key] in CLIMB_LAYS:
					return false
			"lanes":
				if not finite_number(entry[key]) or float(entry[key]) != floorf(float(entry[key])) or float(entry[key]) < 1.0 or float(entry[key]) > CLIMB_LANES:
					return false
			"seed":
				if not finite_number(entry[key]) or float(entry[key]) != floorf(float(entry[key])) or float(entry[key]) < 0.0 or float(entry[key]) >= CLIMB_SEEDS:
					return false
			"origin", "evidence":
				if not valid_provenance(str(key), entry[key]):
					return false
			_:
				return false
	return true

## A room's `local` (FIELDS): a space's id and a position in its frame, as `position` has them; the space alone where
## only the room's size was made there.
static func valid_local(value: Variant) -> bool:
	if not value is Dictionary or not (value as Dictionary).get("space") is String or str(value["space"]).strip_edges().is_empty():
		return false
	var position: Dictionary = (value as Dictionary).duplicate()
	position.erase("space")
	return position.is_empty() or (position.has("at") and not position.has("keep") and valid_position(position))

static func valid_position(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var entry: Dictionary = value
	for key: Variant in entry:
		match str(key):
			"at", "was":
				var at: Variant = entry[key]
				if not at is Array or (at as Array).size() < 2 or (at as Array).size() > 3:
					return false
				for index: int in range((at as Array).size()):
					var axis: Variant = at[index]
					if not finite_number(axis) or absf(float(axis)) > (POSITION_STOREYS if index == 2 else POSITION_REACH):
						return false
			"keep", "over", "afloat":
				# `over`: a bridge a hand stood in the cell of a dry room it spans (LayoutLand.rivers_under()).
				# `afloat`: a vessel a hand stood on the river of its cell (LayoutLand.afloat_by_hand(), TODO FIX.113).
				if not entry[key] is bool:
					return false
			"origin", "evidence":
				if not valid_provenance(str(key), entry[key]):
					return false
			_:
				return false
	return entry.has("at") or bool(entry.get("keep", false))

## A room's `size`: {"cells": [east, north]}, cells of its frame from MapLayout.ROOM_SIZE_MIN to
## ROOM_SIZE_MAX (floats), "in": "local" where it counts in the space the room's `local` names, and `grow: "ne"` on
## a line converted from schema 2 that grows the room east and north from its cell (convert_v2()).
static func valid_size(value: Variant) -> bool:
	if not value is Dictionary or not (value as Dictionary).get("cells") is Array:
		return false
	for key: Variant in value:
		if str(key) in ["origin", "evidence"]:
			if not valid_provenance(str(key), value[key]):
				return false
		elif not str(key) in ["cells", "in", "grow"]:
			return false
	if (value as Dictionary).has("in") and value["in"] != "local":
		return false
	if (value as Dictionary).has("grow") and value["grow"] != "ne":
		return false
	var cells: Array = value["cells"]
	if cells.size() != 2:
		return false
	for axis: Variant in cells:
		if not finite_number(axis) or float(axis) < MapLayout.ROOM_SIZE_MIN - 0.0001 or float(axis) > MapLayout.ROOM_SIZE_MAX + 0.0001:
			return false
	return true

## A region's `filler` block (ForestBand): its band (1 to 5), the share kept at each distance, the terrains of its seed
## rooms, its kinds of tree, how tall ([least, most]), the share dead, and whether a dark wood's crowns.
## The form knobs a `land` may say and their ranges (bake/regions.py FORM_RANGE, the same).
const LAND_FORM: Dictionary = {"ridge": Vector2(0.0, 2.0), "spires": Vector2(0.0, 2.0), "knolls": Vector2(0.0, 2.0), "terrace": Vector2(0.0, 1.0), "relief": Vector2(0.0, 1.0)}  # bake/regions.py FORM_RANGE

## A region's or an area's `land` (FIELDS): colours where it says them, a dip of 0..2, the form's knobs in their ranges, an evidence.
static func valid_land(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key: Variant in value:
		match str(key):
			"rock":
				if not (value[key] is String and Color.html_is_valid(value[key])):
					return false
			"strata_dip":
				if not finite_number(value[key]) or float(value[key]) < 0.0 or float(value[key]) > 2.0:
					return false
			"form":
				if not value[key] is Dictionary:
					return false
				for knob: Variant in value[key]:
					var span: Variant = LAND_FORM.get(str(knob))
					if span == null or not finite_number(value[key][knob]) or float(value[key][knob]) < (span as Vector2).x \
							or float(value[key][knob]) > (span as Vector2).y:
						return false
			"evidence":
				if not value[key] is String:
					return false
			_:
				return false
	return true

static func valid_filler(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key: Variant in value:
		var part: Variant = value[key]
		match str(key):
			"band":
				if not (part is int or part is float) or int(part) < 1 or int(part) > 5:
					return false
			"keep":
				if not part is Array or (part as Array).is_empty():
					return false
				for share: Variant in part:
					if not (share is int or share is float) or float(share) < 0.0 or float(share) > 1.0:
						return false
			"seeds", "kinds":
				if not valid_value("names", part) or (part as Array).is_empty():
					return false
			"height":
				if not valid_value("span", part):
					return false
			"dead":
				if not valid_value("scale", part) or float(part) > 1.0:
					return false
			"canopy":
				if not part is bool:
					return false
			_:
				return false
	return true

## One prop in a `props` or `add` list: a name of a known kind, or an object carrying that
## name and where a hand put it. Anything else about the object is a typo and is refused,
## the same as an unknown field.
static func valid_prop(entry: Variant) -> bool:
	if entry is String:
		return RoomProps.kinds().has(RoomProps.kind_of(entry))
	if not entry is Dictionary:
		return false
	var placed: Dictionary = entry
	if not placed.get("prop") is String or not RoomProps.kinds().has(RoomProps.kind_of(placed["prop"])):
		return false
	if placed.has("origin") and not placed["origin"] in ORIGINS:
		return false
	if placed.has("evidence") and not placed["evidence"] is String:
		return false
	# How many a reading counted and where it put them (tools/props_bake.py; PropArrangement reads them).
	if placed.has("n") and (not finite_number(placed["n"]) or float(placed["n"]) < 1.0 or float(placed["n"]) > 99.0):
		return false
	if placed.has("where") and not placed["where"] is String:
		return false
	return valid_placement(placed, PLACED_KEYS)

## A room's `hand` list: "" when every line is a valid legacy line (no `anchor`, valid_prop()) or a valid exact line
## (exact_hand_error()), else what is wrong with the first that is not.
static func hand_error(value: Variant) -> String:
	if not value is Array:
		return "a hand list is a list"
	var index: int = -1
	for entry: Variant in value:
		index += 1
		if entry is Dictionary and (entry as Dictionary).has("anchor"):
			var problem: String = exact_hand_error(entry)
			if not problem.is_empty():
				return "hand line %d: %s" % [index, problem]
		elif not valid_prop(entry):
			return "hand line %d is not a valid prop" % index
	return ""

## The exact hand line (ADR 0210; one line per item, every field required, no defaults): the common fields and, per
## anchor, its own. A line holds these and nothing else (no `n`, `where`, `scale`, `origin`).
const EXACT_HAND_COMMON: Array[String] = ["prop", "pieces", "anchor", "facing", "height", "tint", "evidence"]
const EXACT_HAND_ANCHORS: Dictionary = {"wall": ["side", "along", "off", "up"], "floor": ["at"], "ceiling": ["at", "drop"]}
## The walls an exact wall item hangs on.
const EXACT_HAND_SIDES: Array[String] = ["north", "east", "south", "west"]
## The most an exact item's `height`, a wall item's `up` and a ceiling item's `drop` may be, in metres.
const EXACT_HAND_TALLEST: float = 40.0
## The catalogue an exact line's `pieces` name (NatureKit reads the same file at run time).
const IMPORTED_PIECES: JSON = preload("res://data/props/imported_pieces.json")
## The icons a building drawn in place is read as (a room's `house_in_place` `icon`; DoorLook.in_place_model()).
const IN_PLACE_ICONS: Array[String] = ["house", "hut", "tower", "chapel"]

## "" when `line` is a valid exact hand line, else what is wrong with it.
static func exact_hand_error(line: Dictionary) -> String:
	var anchor: Variant = line.get("anchor")
	if not anchor is String or not EXACT_HAND_ANCHORS.has(anchor):
		return "anchor must be one of %s" % [EXACT_HAND_ANCHORS.keys()]
	if line.has("n"):
		return "an exact line is one item: no `n`"
	var wanted: Array[String] = EXACT_HAND_COMMON.duplicate()
	for key: Variant in EXACT_HAND_ANCHORS[anchor]:
		wanted.append(str(key))
	for key: String in wanted:
		if not line.has(key):
			return "missing `%s`" % key
	for key: Variant in line:
		if not str(key) in wanted:
			return "`%s` is not a field of a %s line" % [key, anchor]
	if not line["prop"] is String or not RoomProps.kinds().has(RoomProps.kind_of(line["prop"])):
		return "`prop` names no known kind"
	var pieces: Variant = line["pieces"]
	if not pieces is Array or (pieces as Array).is_empty():
		return "`pieces` is a non-empty list of catalogue keys"
	var catalogue: Dictionary = (IMPORTED_PIECES.data as Dictionary).get("pieces", {}) if IMPORTED_PIECES.data is Dictionary else {}
	for piece: Variant in pieces:
		if not piece is String or not catalogue.has(piece):
			return "piece %s is not in data/props/imported_pieces.json" % [piece]
	if not finite_number(line["facing"]) or absf(float(line["facing"])) > 360.0:
		return "`facing` is degrees, -360..360"
	if not finite_number(line["height"]) or float(line["height"]) <= 0.0 or float(line["height"]) > EXACT_HAND_TALLEST:
		return "`height` is metres over 0"
	var tint: Variant = line["tint"]
	if not tint is String or not (tint == "none" or (str(tint).length() == 7 and str(tint).begins_with("#") and str(tint).substr(1).is_valid_hex_number() and not str(tint)[1] in ["+", "-"])):
		return "`tint` is \"none\" or \"#rrggbb\""
	if not line["evidence"] is String or str(line["evidence"]).strip_edges().is_empty():
		return "`evidence` is a non-empty text"
	match str(anchor):
		"wall":
			if not line["side"] in EXACT_HAND_SIDES:
				return "`side` is one of %s" % [EXACT_HAND_SIDES]
			if not finite_number(line["along"]) or float(line["along"]) < 0.0 or float(line["along"]) > 1.0:
				return "`along` is 0..1"
			if not finite_number(line["off"]) or float(line["off"]) < 0.0 or float(line["off"]) > ROOM_HALF * 2.0:
				return "`off` is metres into the room, 0..%.0f" % (ROOM_HALF * 2.0)
			if not finite_number(line["up"]) or float(line["up"]) < 0.0 or float(line["up"]) > EXACT_HAND_TALLEST:
				return "`up` is metres over the floor"
		_:
			var at: Variant = line["at"]
			if not at is Array or (at as Array).size() != 2:
				return "`at` is [east, north]"
			for axis: Variant in at:
				if not finite_number(axis) or absf(float(axis)) > ROOM_HALF:
					return "`at` lies within %.0f of the room's middle" % ROOM_HALF
			if anchor == "ceiling" and (not finite_number(line["drop"]) or float(line["drop"]) < 0.0 or float(line["drop"]) > EXACT_HAND_TALLEST):
				return "`drop` is metres down from the ceiling"
	return ""

## What the props bake writes beside a prop's name and where it stands: why (`builder`, `source`, `rule`), what it is made of
## and how big (`material`, `make`, `size`, `state`), the word rules' records of the same kind it set aside (`also`) and how
## many the words mean where they give no number (`amount`: few, many, littered; PropAmounts, FEAT.126, FEAT.306 step 2b), and the
## room's prop it stands on (`on`, the host's name: tools/props_bake.py stand_on(), FIX.786).
const BAKED_KEYS: Array[String] = ["prop", "origin", "evidence", "n", "where", "builder", "source", "rule", "material", "make",
	"size", "state", "also", "amount", "on"]
## The amounts a baked prop may carry: piece_kinds.json's amount `words` (PiecePlacer.of_words(); prop_amounts_smoke holds it).
const BAKED_AMOUNTS: Array[String] = ["one", "few", "many", "covers", "littered"]

## A prop of the props layer: a name of a kind the client has, and only the keys of BAKED_KEYS.
static func valid_baked(entry: Variant) -> bool:
	if not entry is Dictionary:
		return false
	var baked: Dictionary = entry
	if not baked.get("prop") is String or not RoomProps.kinds().has(RoomProps.kind_of(baked["prop"])):
		return false
	for key: Variant in baked:
		if not key in BAKED_KEYS:
			return false
	if baked.has("origin") and not baked["origin"] in ORIGINS:
		return false
	if baked.has("amount") and not str(baked["amount"]) in BAKED_AMOUNTS:
		return false
	if baked.has("on") and (not baked["on"] is String or not RoomProps.kinds().has(RoomProps.kind_of(str(baked["on"])))):
		return false
	return not baked.has("n") or (finite_number(baked["n"]) and float(baked["n"]) >= 1.0 and float(baked["n"]) <= 99.0)

## Where something stands: `at` within the room, a finite `facing`, a `scale` a kind can be
## drawn at. Keys outside `allowed` are typos and are refused.
static func valid_placement(placed: Dictionary, allowed: Array[String]) -> bool:
	for key: Variant in placed:
		if not key in allowed:
			return false
	if placed.has("at"):
		var at: Variant = placed["at"]
		if not at is Array or not (at as Array).size() in [2, 3]:
			return false
		for axis: Variant in at:
			if not finite_number(axis) or absf(float(axis)) > ROOM_HALF:
				return false
	if placed.has("facing") and not finite_number(placed["facing"]):
		return false
	if placed.has("scale"):
		if not finite_number(placed["scale"]) or float(placed["scale"]) <= 0.0 or float(placed["scale"]) > 4.0:
			return false
	return true

## The parts of an item's id: the list it is from, the name, and which of that name it is. A
## name may carry an appearance and a side, "archway:worked@south", but never a '#'.
static func item_list(item: String) -> String:
	return item.get_slice(":", 0)

static func item_name(item: String) -> String:
	var rest: String = item.substr(item.find(":") + 1)
	var mark: int = rest.rfind("#")
	return rest.substr(0, mark) if mark >= 0 else rest

static func item_ordinal(item: String) -> int:
	var mark: int = item.rfind("#")
	return int(item.substr(mark + 1)) if mark >= 0 else 0

## Whether an id names a thing a room can hold, in the form ITEM_KINDS describes.
static func valid_item_id(item: String) -> bool:
	var kind: String = item.get_slice(":", 0)
	var rest: String = item.substr(kind.length() + 1)
	if not item.contains(":") or not kind in ITEM_KINDS or rest.is_empty():
		return false
	match kind:
		"exit":
			# A way up or down (RoomLayout), or the model at a portal's other way in standing inside the room against a
			# side (LocalSpaceRoot.configure_portal()).
			return rest in ["up", "down"] or rest in BOUNDARY_SIDES
		"spot", "slot":
			return rest.strip_edges() == rest and not rest.contains(" ")
	# A prop: its name, then which of that name it is.
	var ordinal: String = rest.get_slice("#", 1)
	return rest.contains("#") and ordinal.is_valid_int() and int(ordinal) >= 0 and not rest.get_slice("#", 0).is_empty()

## Whether a space's `earthworks` (valid_space_value()) is usable: a storey, a bank or a fosse or both, each a line of
## two points or more in cells and a height or depth of at most two storeys, and spans that are room keys.
static func valid_earthworks(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var works: Dictionary = value
	for key: Variant in works:
		if not str(key) in ["storey", "bank", "fosse", "spans", "evidence"]:
			return false
	if works.has("storey") and not (finite_number(works["storey"]) and is_equal_approx(float(works["storey"]), roundf(float(works["storey"])))):
		return false
	if not works.has("bank") and not works.has("fosse"):
		return false
	for part: String in ["bank", "fosse"]:
		if not works.has(part):
			continue
		var said: Variant = works[part]
		var measure: String = "top" if part == "bank" else "depth"
		if not said is Dictionary or not (said as Dictionary).get("line") is Array or not finite_number((said as Dictionary).get(measure)) \
				or float(said[measure]) <= 0.0 or float(said[measure]) > 2.0 * Grid.LEVEL_HEIGHT:
			return false
		var line: Array = said["line"]
		if line.size() < 2:
			return false
		for point: Variant in line:
			if not point is Array or (point as Array).size() != 2 or not finite_number(point[0]) or not finite_number(point[1]):
				return false
	if works.has("spans"):
		if not works["spans"] is Array:
			return false
		for key: Variant in works["spans"]:
			if not valid_room_key(key):
				return false
	return true

static func finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

## The found layer (docs/current/map-knowledge.md, "The found layer"; FoundLayer): data/overlays/found.json, what the rules and the
## layout found, written by the found tool only. Its spaces carry the rule-only fields below as well as the overlay's
## own space fields, and their `rule` names a rule of SpaceRules (tower, cave ...), which a hand's entry never may
## (MapLayout.RULES), so they are checked by found_space_error() and not by space_error(). Kept in a block of its own
## so that the rest of the schema reads as it did.
##
##   rule_id    the rule's id in docs/current/map-knowledge.md, "The dynamic rules"
##   rules      every rule that claimed its rooms; flags, S-16's flags ("split place", "maze" ...)
##   kind, dark, name_by, way, open, notes, depth, skies, scores: what SpaceRules said of it, as it says it
##   parent     the stored id of the space it is nested in, "" for none
##   own        every room it took, its nested spaces' included
##   placed     the answer of the fit search with its `was` check, never a `footprint` (a hand's statement)
const FOUND_SPACE_FIELDS: Dictionary = {
	"rule": "text", "rule_id": "text", "rules": "texts", "kind": "text", "dark": "bool", "flags": "texts",
	"parent": "text", "name_by": "text", "way": "text", "open": "bool", "notes": "list", "depth": "number",
	"skies": "object", "scores": "object", "placed": "object", "own": "keys",
	# Its stored number (FEAT.106, SpaceSchema.number_of()): carried by the found tool, minted once for a new find.
	"number": "number",
	# Schema 4 (FEAT.83, SpaceSchema): the main way, "<outside room> <direction>".
	"front": "text",
	# The room its front way leads into, where the map gives another (a way out only; SpaceIds.way_into()).
	"into": "key",
}
## What a room's entry in found.json may say: a rule's move of the room (L-2, L-4) as a `position` with
## `origin: "rule"` and the `rule` that made it, and a fact about the room that no overlay field holds, `found`
## ({"deck": {...}}).
const FOUND_ROOM_FIELDS: Array[String] = ["position", "found"]

## Returns "" when an entry of found.json's `spaces` is usable, or a description of the first problem.
static func found_space_error(patch: Dictionary) -> String:
	for key: String in patch:
		var kind: String = str(FOUND_SPACE_FIELDS.get(key, SPACE_FIELDS.get(key, "")))
		if kind.is_empty():
			return "Unknown field '%s'" % key
		var valid: bool = false
		match kind:
			"texts":
				valid = patch[key] is Array and (patch[key] as Array).all(func(item: Variant) -> bool: return item is String)
			"bool":
				valid = patch[key] is bool
			"list":
				valid = patch[key] is Array
			"object":
				valid = patch[key] is Dictionary
			"number":
				valid = finite_number(patch[key])
			_:
				valid = valid_space_value(kind, patch[key])
		if not valid:
			return "Invalid value for '%s'" % key
	return ""

## Returns "" when an entry of found.json's `rooms` is usable, or a description of the first problem.
static func found_room_error(patch: Dictionary) -> String:
	for key: String in patch:
		if not key in FOUND_ROOM_FIELDS:
			return "Unknown field '%s'" % key
		if not patch[key] is Dictionary:
			return "Invalid value for '%s'" % key
	if patch.has("position"):
		var position: Dictionary = (patch["position"] as Dictionary).duplicate()
		if str(position.get("origin", "rule")) != "rule" or not position.get("rule", "") is String:
			return "Invalid value for 'position'"
		position.erase("origin")
		position.erase("rule")
		if not valid_position(position):
			return "Invalid value for 'position'"
	return ""
