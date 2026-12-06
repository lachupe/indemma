class_name WaySides
extends RefCounted

# The ways through a side (FIX.794 step 1): the "sides" section of data/world/ways.json.gz, one row per edge with an exit on either face,
# decided here ONCE, in the edge step (bake/steps/bake_edges.gd: edges.json.gz "sides", where the side plans of both bake stages read the
# windows), and carried unchanged by bake/steps/bake_ways.gd (the one writer of ways.json.gz, beside FIX.795's "ends") for the game: its one
# drawer of a way's leaf, cover and frame (WayObject, the Caves session's) reads the rows through WayRecords.sides(); the bake's side
# stage keeps every window open (FIX.793 S3).
#
# The user (2026-12-02): "The cover of the secret should go away as soon as its discovered." So a secret face's row carries its
# `cover` (what fills the window while the way is unknown) and nothing else decides it: the game keys "found" and "open" alike per face,
# RoomKey "mume:<id>" plus the face's direction (door.state_key), and draws the cover only while that face is secret and not found.
#
# A row (storage spec agreed with Caves 2026-12-02; the fields' meaning):
#   key       the edge's full key ("15000:east|15001:west"), also the map key; cross-frame ways keep it (no one-face re-key)
#   faces     {"a": face, "b": face}: one per room that has the side ("b" absent for a one-room side); a face's `far` the room its exit leads
#             to (FIX.833), "" for none or an unmapped exit
#     face    {room, frame, dir, exit, far, secret, window, cover} here; `wall` and `window.depth` are the side stage's (below)
#       window  {"at": [east, north], "width", "height"}: in the room's own frame from its middle, on its floor (like an end's
#               `at`): `at` the window's middle on the wall's face line (RectIndex.door_local(), where the game's ways leave a room)
#       cover   what fills the window while unknown (cover_of()): the face's wall wear as KitFace.room_kit() decided it (edges.json.gz
#               kit_a / kit_b), or where it has no wall the door's own concealing leaf; null where the face is not secret
#   FIX.907 (Fable, 2026-12-04; fact face.wall): what stands on a face is decided ONCE, by the side stage after it laid the sides
#   (bake/side_pieces.py face_walls()), and stamped into ways.json.gz by its one writer bake/way_records.py set_walls(): each face's `wall`
#   ("kit" | "course:<kind>" | "model:<space>" | "land" | "none"), its `window.depth`, and the leaf's `hinge` (its seat face). This file
#   decides none of the three: the edge step knows only the wear, and its guess hung doors in walls never laid (475 of 1893 leaf ways).
#   kind      "door" | "open" | "gate" | "arch" | "mouth" | "portal" | "ford" | "cleft"
#   leaf      the door's leaf as EdgeWays.door() / DoorLook decided it ({"kind": "none"} where the way has no door): kind (its own words:
#             kit, plank, pair, slab, boulder, thicket, cloth, ...), material, look, family, found_leaf, found_material, cover (rocks,
#             curtain), face (the door's own face word, "a" | "b", absent where it names none: an input of the seat), pivot (the post it
#             hangs on, seen from face a), size [width, height]; `per_face` {"a"|"b": the details bound to the face it hangs on (model,
#             slab, pictured)}: the drawer reads the seat's (leaf.hinge, set_walls())
#   frame     {"kind": "arch" | "kit_gate" | "portal" | "gate_towers" | "none", "file", "piece"}; "gate_towers" a palisade's gate the
#             town names or its ring's (the door's `palisade` 2 or 3, Settlements.palisade_gate()): a timber watchtower each side (WayObject)
#   states    ["open", "closed"] where MUME has a door there, ["open"] where not
#   drawer    "way_object", or "model:<space id>" where an entrance model draws leaf, cover and frame
#   by        each field's source; `disagree` the census of sources that named something else (the drawer ignores both)

const SCHEMA: int = 1

## A side way's kind from the edge's way_kind (MapPresentation's word for the exit): the ones not named are "open" (a gap, a climb on a side).
const KINDS: Dictionary = {"door": "door", "hidden": "door", "gate": "gate", "gateway": "arch", "arch": "arch", "portal": "portal",
		"ford": "ford", "cleft": "cleft"}

## The window of each kind but a door: [width, height] in units. ONE table for every drawer and the side stage (FIX.794; the old copies
## are the facts registry's way.side row's known list, deleted with FIX.793 S3 and WayObject). A door's is its folk's (door_window()).
const WINDOWS: Dictionary = {"gate": [3.0, 3.2], "arch": [2.8, 3.4], "portal": [2.4, 3.2], "mouth": [2.6, 3.0],
		"ford": [3.0, 3.0], "cleft": [2.2, 3.0], "open": [2.6, 3.0]}

## Every side way's row, by edge key, of the edge table `edges` (edges.json.gz's "edges", bake/steps/bake_edges.gd) on `layout`.
## `counts` gets the rows by kind and the census's disagreements.
static func rows(layout: MapLayout, edges: Array, counts: Dictionary, catalogue: MapCatalogue = null) -> Dictionary:
	var result: Dictionary = {}
	for raw: Variant in edges:
		var e: Dictionary = raw as Dictionary
		var made: Dictionary = row(layout, e, catalogue)
		if made.is_empty():
			continue
		result[str(e.get("key", ""))] = made
		var kind: String = str(made["kind"])
		counts[kind] = int(counts.get(kind, 0)) + 1
		if made.has("disagree"):
			counts["disagree"] = int(counts.get("disagree", 0)) + 1
		for face: Dictionary in (made["faces"] as Dictionary).values():
			if face.get("cover") != null:
				counts["covered faces"] = int(counts.get("covered faces", 0)) + 1
	return result

## The row of one edge record, {} where it is no way through a side (no exit on either face, or a way up or down).
static func row(layout: MapLayout, e: Dictionary, catalogue: MapCatalogue = null) -> Dictionary:
	if not (bool(e.get("exit_a", false)) or bool(e.get("exit_b", false))):
		return {}
	if str(e.get("dir_a", "")) not in Grid.SIDES:
		return {}
	var door: Dictionary = e.get("door", {}) if e.get("door") is Dictionary else {}
	var portal: Dictionary = e.get("portal", {}) if e.get("portal") is Dictionary else {}
	var by: Dictionary = {}
	var disagree: Array = []
	var kind: String = kind_of(e, by)
	# FIX.922: where a doorway piece stands, the window is the opening it cuts (the edge's doorway.opening, WayOpening, written once by
	# KitFace.doorway()) and the leaf fills it; the folk's door (door_window()) and the kinds' table (WINDOWS) only where no piece cuts one.
	var opening: Dictionary = opening_of(e)
	var size: Array = [opening["width"], opening["height"]] if not opening.is_empty() else door_window(e, door) if kind == "door" else WINDOWS[kind]
	var scale: float = float(door.get("size", 1.0)) if not door.is_empty() and opening.is_empty() else 1.0
	var faces: Dictionary = {}
	for f: String in ["a", "b"]:
		var id: String = str(e.get(f, ""))
		if id.is_empty() or str(e.get("dir_" + f, "")) not in Grid.SIDES:
			continue
		faces[f] = face_of(layout, e, f, id, door, size, scale)
	by["window"] = ("the doorway piece's opening (edge.doorway.opening, WayOpening, FIX.922)" if not opening.is_empty()
			else ("door_window(): data/folk_sizes.json, the least door of %s" % folk_of(e, door) if kind == "door" else "WaySides.WINDOWS[kind]")
			+ " x the door's size") + "; at: RectIndex.door_local(); its depth the side stage's (face.wall)"
	by["cover"] = "KitFace.room_kit() of a secret face (edges.json.gz kit_a / kit_b), MapPresentation.secret_door() (discovery)"
	var made: Dictionary = {
		"key": str(e.get("key", "")),
		"faces": faces,
		"kind": kind,
		"leaf": leaf_details(fitted(leaf_of(door, portal, size, scale, by, disagree), opening, door, e, by), door, e, catalogue, by),
		"frame": frame_of(e, portal, by, disagree),
		"opening": opening.duplicate(),
		"states": ["open", "closed"] if not door.is_empty() else ["open"],
		"drawer": drawer_of(layout, e, portal, by),
		"by": by,
	}
	if not disagree.is_empty():
		made["disagree"] = disagree
	return made

## The opening the edge's doorway piece cuts (KitFace.doorway()'s `opening`, WayOpening.of()), {} where no piece stands (a bare gap) or the
## piece's opening is not known.
static func opening_of(e: Dictionary) -> Dictionary:
	var doorway: Dictionary = e.get("doorway", {}) if e.get("doorway") is Dictionary else {}
	var opening: Dictionary = doorway.get("opening", {}) if doorway.get("opening") is Dictionary else {}
	return opening if float(opening.get("width", 0.0)) > 0.0 and float(opening.get("height", 0.0)) > 0.0 else {}

## The leaf `leaf` fitted to the opening `opening` (FIX.922): its size the opening's (leaf_of() was given it) and its form one the opening
## takes, as WayOpening.fitted_leaf() chooses it (the one chooser: an arch gets an arched leaf, a square or open opening a square one, a model
## leaf within its tolerance of its own shape or a board); `plain` where a kit leaf must not draw its kit's own model (seat_details()). The
## opening kept on it for the drawer (its depth: where the leaf hangs in it). With no piece ({}), the side stage's cut decides the size later
## and is never an arch: the form is chosen for a square cut.
static func fitted(leaf: Dictionary, opening: Dictionary, door: Dictionary, e: Dictionary, by: Dictionary) -> Dictionary:
	if str(leaf.get("kind", "none")) == "none":
		return leaf
	# A kit leaf's own model on EVERY face it may hang on (seat_details(): the door's kit, else the face's). The seat (leaf.hinge) is the
	# side stage's later choice (face_walls(), set_walls()), so the form must fit on either: 794 W (FIX.922 slice 5) had the dwarven
	# model on face b only, the seat fell on a, and the plain arched leaf hung in the earth look's square gate.
	var owns: Array = []
	var named: String = named_of(door)
	for f: String in ["a", "b"]:
		if str(e.get(f, "")).is_empty():
			continue
		var wear: Dictionary = e.get("kit_" + f, {}) if e.get("kit_" + f) is Dictionary else {}
		var kit: String = str(door.get("kit", wear.get("kit", "")))
		owns.append(WallKitRule.leaf_of(kit, named) if not kit.is_empty() else null)
	var chosen: Dictionary = WayOpening.fitted_leaf(str(leaf["kind"]), opening, owns)
	if str(chosen["kind"]) != str(leaf["kind"]) or not str(chosen["why"]).is_empty():
		by["leaf"] = str(by.get("leaf", "")) + "; %s: a %s (WayOpening.fitted_leaf(), FIX.922)" % [chosen["why"], chosen["kind"]]
	leaf["kind"] = str(chosen["kind"])
	if leaf["kind"] == WayOpening.ARCHED_LEAF and not bool(chosen["own"]):
		leaf["plain"] = true
	if not opening.is_empty():
		leaf["opening"] = opening.duplicate()
	return leaf

## The name a door is told by (its `called`, else its `named`): the kit's named leaves are chosen by it (WallKitRule.leaf_of()).
static func named_of(door: Dictionary) -> String:
	return str(door.get("called", "")) if not str(door.get("called", "")).is_empty() else str(door.get("named", ""))

## A door's window, [width, height]: the least door of the folk who built the face it hangs on (data/folk_sizes.json door_wide, door_tall,
## folk.sizes: a man's 1.2 x 2.2, a hobbit's 1.0 x 1.6, a troll's 2.5 x 3.9). Sweep S1: no door size of its own here.
static func door_window(e: Dictionary, door: Dictionary) -> Array:
	var folk: String = folk_of(e, door)
	return [FolkSize.door_narrowest(folk), FolkSize.door_least(folk)]

## The folk whose door it is: the culture of the room on the face the door hangs on (its `face`, else a; KitFace.room_kit()'s `culture`:
## "hobbit", "trollish" ...), else its kit word ("numenorean" is dunedain, "elven_house" elven), as FolkSize reads them; "" (the file's
## default row) where neither names a folk.
static func folk_of(e: Dictionary, door: Dictionary) -> String:
	var f: String = str(door.get("face", "a")) if door.get("face") in ["a", "b"] else "a"
	var wear: Dictionary = e.get("kit_" + f, {}) if e.get("kit_" + f) is Dictionary else {}
	var by_culture: String = FolkSize.folk_of(str(wear.get("culture", "")))
	if not by_culture.is_empty():
		return by_culture
	var word: String = str(wear.get("kit", ""))
	var folk: String = FolkSize.folk_of(word)
	return folk if not folk.is_empty() else FolkSize.folk_of(word.get_slice("_", 0))

static func kind_of(e: Dictionary, by: Dictionary) -> String:
	var way: String = str(e.get("way_kind", "")) if e.get("way_kind") != null else ""
	for f: String in ["a", "b"]:
		var closure: Variant = e.get("closure_" + f)
		if closure is Dictionary and bool((closure as Dictionary).get("mouth", false)) and not KINDS.has(way):
			by["kind"] = "closure_%s mouth (a cave's mouth)" % f
			return "mouth"
	by["kind"] = "way_kind %s (MapPresentation)" % (way if not way.is_empty() else "none")
	return str(KINDS.get(way, "open"))

static func face_of(layout: MapLayout, e: Dictionary, f: String, id: String, door: Dictionary, size: Array, scale: float) -> Dictionary:
	var direction: String = str(e["dir_" + f])
	var at: Vector3 = RectIndex.door_local(layout, id, Grid.SIDES.find(direction)) if layout.rooms.has(id) \
			else RectIndex.side_normal(Grid.SIDES.find(direction)) * Grid.SIZE * 0.5
	var wear: Dictionary = e.get("kit_" + f, {}) if e.get("kit_" + f) is Dictionary else {}
	var frame: StringName = layout.frame_of(id) if layout.rooms.has(id) else MapLayout.WORLD
	return {
		"room": id,
		"frame": "world" if frame == MapLayout.WORLD else str(frame),
		"dir": direction,
		"exit": bool(e.get("exit_" + f, false)),
		"far": far_of(e, f),
		"secret": secret_on(e, f, door),
		"window": {"at": [snappedf(at.x, 0.001), snappedf(-at.z, 0.001)], "width": float(size[0]) * scale, "height": float(size[1])},
		"cover": cover_of(wear, door) if secret_on(e, f, door) else null,
	}

## The room face `f`'s exit leads to (FIX.833, fact exit.record: every exit's record names it), "" for a face with no exit or an exit that leads
## to no room of the map (the record's `unmapped`): the other face of a pair, a one-face record's `far`.
static func far_of(e: Dictionary, f: String) -> String:
	if not bool(e.get("exit_" + f, false)):
		return ""
	var other: String = str(e.get("b" if f == "a" else "a", ""))
	return other if not other.is_empty() else str(e.get("far", ""))

## Whether the way is hidden from face `f`: MUME's HIDDEN as that face's exit has it (the edge's discovery, MapPresentation.secret_door()),
## unless the words describe the door openly (ADR 0145, DoorLook.described_openly(): the door record's `described`).
static func secret_on(e: Dictionary, f: String, door: Dictionary) -> bool:
	if bool(door.get("described", false)):
		return false
	var found: Variant = e.get("discovery")
	return found is Dictionary and bool((found as Dictionary).get("secret_" + f, false))

## What fills a secret face's window while the way is unknown: {"of": "wall", kit, look, family, walls}, the face's own wall, its wear as
## KitFace.room_kit() decided it; where the face has no wall (a way hidden in growth or rock out of doors), {"of": "leaf", leaf, look,
## family, cover}: the door's own concealing leaf (DoorLook: a thicket, a boulder), whose `found_leaf` shows once found.
static func cover_of(wear: Dictionary, door: Dictionary) -> Dictionary:
	var wall: Dictionary = {"of": "wall", "kit": str(wear.get("kit", "")), "look": str(wear.get("look", "")), "family": str(wear.get("family", "")),
			"walls": str(wear.get("walls", ""))}
	if not (wall["kit"] + wall["look"] + wall["walls"] + wall["family"]).is_empty():
		return wall
	return {"of": "leaf", "leaf": str(door.get("leaf", "")), "look": str(door.get("look", "")), "family": str(door.get("family", "")),
			"cover": str(door.get("cover", ""))}

static func leaf_of(door: Dictionary, portal: Dictionary, size: Array, scale: float, by: Dictionary, disagree: Array) -> Dictionary:
	if door.is_empty():
		by["leaf"] = "no door in MUME's exit"
		return {"kind": "none"}
	var leaf: Dictionary = {"kind": str(door.get("leaf", "")), "material": str(door.get("material", "")), "look": str(door.get("look", "")),
			"family": str(door.get("family", "")), "found_leaf": str(door.get("found_leaf", "")),
			"found_material": str(door.get("found_material", "")), "cover": str(door.get("cover", "")),
			"pivot": "left", "size": [float(size[0]) * scale, float(size[1])]}
	if door.get("face") in ["a", "b"]:
		leaf["face"] = str(door["face"])
	by["leaf"] = "EdgeWays.door() (DoorLook): " + str((door.get("by", {}) as Dictionary).get("leaf", "")) if door.get("by") is Dictionary \
			else "EdgeWays.door() (DoorLook)"
	var said: String = str(portal.get("leaf", ""))
	if not said.is_empty() and said != leaf["material"] and said != leaf["kind"]:
		disagree.append({"field": "leaf", "lost": said, "by": "the portal's leaf (edge.portal)"})
	return leaf

## What the drawer needs of a leaf beyond its kind and size, each from its one owner (Caves, 2026-12-03: WayObject reads only the row):
## `model` a kit leaf's own model (WallKitRule.leaf_of(): file, size, pair); `furniture` the piece a door named for furniture is
## (DoorLook.furniture_of()); `slab` the wall a slab of the wall is cut from (its face's kit and family, as RoomDoors.slab_mesh() builds it);
## `cloth` a hanging's make (DoorLook.cloth_of()); `growth` the growth's look (the door record's, MapPresentation.growth_look()); `pictured`
## an inlaid door's picture (DoorLook.pictured()); `carved` the model a slab or a piece of furniture is carved as (data/door_models.json by
## the door's name, EdgeWays' `model` on the door record: the statuary door); `scale` the door's own size (MapPresentation's, 1 a plain
## door): the window is its folk's door times it, so a look sized by the door (an inlay) reads `scale`, never the width over a constant.
## FIX.907: `model`, `slab` and `pictured` depend on the face the leaf hangs on, which the side stage decides after this step (leaf.hinge,
## fact face.wall): they are written per face, `per_face` {"a"|"b": {...}}, and the drawer reads its seat's (WayObject.seated_leaf()).
static func leaf_details(leaf: Dictionary, door: Dictionary, e: Dictionary, catalogue: MapCatalogue, by: Dictionary) -> Dictionary:
	var kind: String = str(leaf.get("kind", "none"))
	var named: String = named_of(door)
	match kind:
		"furniture":
			var piece: Dictionary = DoorLook.furniture_of(named)
			leaf["furniture"] = {"piece": piece["piece"], "width": piece["width"], "height": piece["height"], "depth": piece["depth"], "lie": piece["lie"]}
		"cloth":
			leaf["cloth"] = DoorLook.cloth_of(named)
		"thicket", "branches", "growth":
			var growth: Variant = door.get("growth")
			if growth is Dictionary:
				leaf["growth"] = {"style": str((growth as Dictionary).get("style", "")), "tall": (growth as Dictionary).get("tall", 0.0),
						"thorny": bool((growth as Dictionary).get("thorny", false))}
	if kind in ["kit", "slab", "inlay", "rockdoor"]:
		var per_face: Dictionary = {}
		for f: String in ["a", "b"]:
			if not str(e.get(f, "")).is_empty():
				per_face[f] = seat_details(kind, named, door, e, f, catalogue, by) if not bool(leaf.get("plain", false)) else {}
		leaf["per_face"] = per_face
	if kind in ["slab", "furniture"] and not str(door.get("model", "")).is_empty():
		leaf["carved"] = {"file": str(door["model"]), "named": named}       # the Caves session's field (WayLooks.dress_model()), 2026-12-03
		by["leaf_carved"] = "data/door_models.json by the door's name (EdgeWays' door record `model`)"
	if kind != "none":
		leaf["scale"] = float(door.get("size", 1.0)) if door.get("size") != null else 1.0
	return leaf

## The details of a leaf of `kind` bound to the face `f` it would hang on (leaf_details()): a kit leaf's `model` (the door's kit, else the
## face's), a slab's `slab` (the face's wear), an inlay's `pictured` (the face's room and direction).
static func seat_details(kind: String, named: String, door: Dictionary, e: Dictionary, f: String, catalogue: MapCatalogue, by: Dictionary) -> Dictionary:
	var wear: Dictionary = e.get("kit_" + f, {}) if e.get("kit_" + f) is Dictionary else {}
	var got: Dictionary = {}
	match kind:
		"kit":
			var kit: String = str(door.get("kit", wear.get("kit", "")))
			var own: WallKitRule.Leaf = WallKitRule.leaf_of(kit, named)
			if own != null:
				got["model"] = {"kit": kit, "file": own.path, "size": [own.size.x, own.size.y, own.size.z], "pair": own.pair}
				by["leaf_model"] = "WallKitRule.leaf_of() of the kit and the door's name, per face"
		"slab":
			got["slab"] = {"kit": str(wear.get("kit", "")), "family": str(wear.get("family", ""))}
		"inlay", "rockdoor":
			got["pictured"] = DoorLook.pictured(catalogue, str(e.get(f, "")), str(e.get("dir_" + f, "")))
	return got

## A palisade's gate from this one on (Settlements.palisade_gate(): 2 a gate the town names, 3 its ring's) stands between two towers.
const GATE_TOWERS_FROM: int = 2
## The towers' piece: the outpost kit's plain timber watchtower (general look), as tall as WayObject.GATE_TOWER.
const GATE_TOWER_PIECE: String = "outpost_watchtower_low"

static func frame_of(e: Dictionary, portal: Dictionary, by: Dictionary, disagree: Array) -> Dictionary:
	var doorway: Dictionary = e.get("doorway", {}) if e.get("doorway") is Dictionary else {}
	var arch: Dictionary = e.get("arch", {}) if e.get("arch") is Dictionary else {}
	var prop: Dictionary = e.get("doorway_prop", {}) if e.get("doorway_prop") is Dictionary else {}
	var named: Array[Dictionary] = []
	if str(doorway.get("piece", "")).begins_with("gate"):
		named.append({"frame": {"kind": "kit_gate", "file": str(doorway.get("file", "")), "piece": str(doorway["piece"])}, "by": "the kit's doorway (edge.doorway)"})
	if not arch.is_empty() or bool(prop.get("loose_arch", false)):
		named.append({"frame": {"kind": "arch", "file": "", "piece": str(arch.get("kind", prop.get("kind", "")))},
				"by": "edge.arch" if not arch.is_empty() else "edge.doorway_prop loose_arch"})
	# A palisade's gate the town names or its ring's own (Settlements.palisade_gate() 2 or 3): its towers, a timber watchtower each side of
	# the gate, are the gate's frame (FIX.861: cut with the old leaf drawers in FIX.794 slice 2c; Bree's West Gate stood without them).
	var door: Dictionary = e.get("door", {}) if e.get("door") is Dictionary else {}
	if int(door.get("palisade", 0)) >= GATE_TOWERS_FROM:
		named.append({"frame": {"kind": "gate_towers", "file": "", "piece": GATE_TOWER_PIECE}, "by": "the palisade's gate (door.palisade)"})
	if not portal.is_empty():
		named.append({"frame": {"kind": "portal", "file": str(portal.get("entrance_model", "")), "piece": str(portal.get("piece", ""))},
				"by": "the portal (edge.portal)"})
	if named.is_empty():
		by["frame"] = "nothing names a frame"
		return {"kind": "none", "file": "", "piece": ""}
	by["frame"] = str(named[0]["by"])
	for lost: Dictionary in named.slice(1):
		disagree.append({"field": "frame", "lost": str((lost["frame"] as Dictionary)["kind"]), "by": str(lost["by"])})
	return named[0]["frame"]

## Who draws the way's leaf, cover and frame: "model:<id>" where a model carries its own doors (WayObject draws nothing there), else
## "way_object". The model drawers (Caves, 2026-12-03): a portal's entrance model ("model:<space>"); a free-standing house drawn as a model
## (SpaceNesting.house_model(): HouseDoor hangs the model's own leaves, "model:<space>"); a kit doorway that carries its own doors
## (WallKitRule.hangs_leaf() false: DoorArch swaps the doorway's shut and open meshes, "model:kit:<kit>").
static func drawer_of(layout: MapLayout, e: Dictionary, portal: Dictionary, by: Dictionary) -> String:
	var model: String = str(portal.get("entrance_model", "")) if not portal.is_empty() else ""
	# A hand's model at a way whose piece is an opening set into the land (DoorLook.PIECE_CUT, PIECE_INSET) is drawn as the cave's mouth
	# (CaveMouth: its knob or the inset, CaveMouth.front_shown()), which draws no leaf: WayObject draws it (MAPEDIT.1314, 106051 W:
	# a hand-chosen mouth model's secret cover, never dropped).
	if model.is_empty() and not portal.is_empty() and not str(portal.get("piece", "")) in [DoorLook.PIECE_CUT, DoorLook.PIECE_INSET]:
		model = str(portal.get("model", ""))
	if not model.is_empty():
		by["drawer"] = "the portal's entrance model draws leaf, cover and frame"
		return "model:" + str(portal.get("space", ""))
	for f: String in ["a", "b"]:
		var id: String = str(e.get(f, ""))
		if id.is_empty() or not layout.rooms.has(id):
			continue
		var space: StringName = layout.space_of(id)
		if space != &"" and SpaceNesting.house_model(layout, space):
			by["drawer"] = "SpaceNesting.house_model(): the house model's own leaves (HouseDoor)"
			return "model:" + str(space)
	var doorway: Dictionary = e.get("doorway", {}) if e.get("doorway") is Dictionary else {}
	var kit: String = str(doorway.get("kit", ""))
	if str(doorway.get("piece", "")).begins_with("gate") and not kit.is_empty() and not WallKitRule.hangs_leaf(kit):
		by["drawer"] = "WallKitRule.hangs_leaf() false: the kit's doorway carries its own doors (DoorArch)"
		return "model:kit:" + kit
	by["drawer"] = "WayObject"
	return "way_object"
