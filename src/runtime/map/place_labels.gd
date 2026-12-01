class_name PlaceLabels
extends RefCounted

# FEAT.137 P5: the one chooser of the places' names for the minimap and the far 3D map. Static functions only, no Node, no
# static var: safe on any thread. Both views ask it with the same candidates and differ only in the projection, the zoom
# (visible_tiers) and the discovery tests they hand in, so they never disagree on what a place is called or which of two
# overlapping places wins.
#
#   candidates(registry, catalogue)     the registry's labels (tiers 1-3), the notable rooms (tier 4: shops, inns, guilds, post
#                                       offices) and the proper-named local spaces (tier 5), sorted (tier, rank);
#                                       none for a place the game does not reveal (hidden_place())
#   regions_first(cands)                the minimap's priority: within a tier the regions before the towns
#   style_of(cand)                      &"region", &"town", &"notable" or &"space": how a view writes it
#   entrances(catalogue)                the minimap's entrance arrows: the main way into an instance, a cave or a town
#   visible_tiers(view, scale)          the highest tier a view shows at this zoom
#   choose(...)                         the labels written, greedy by (tier, rank), never by room count
#
# A candidate: {"id", "text", "tier" 1..5, "rank", "kind", "cell" Vector2 (MMapper cells), "stand" Vector2 (where the place is
# drawn in the world, the icon of a displaced space; Vector2.INF without one), "level", "rooms" PackedStringArray, "space",
# "world" (whether the world draws it: a stand, or an anchor in the world frame)}. The far map anchors at "stand" when it has
# one and writes no candidate the world does not draw (FEAT.137 P5 review: an anchor in a frame the world places nowhere fell
# back to MMapper's cell, wherever MMapper parked the frame); the minimap (a grid of MMapper cells) anchors at "cell".

## The longest a label's text is before it is cut with an ellipsis.
const NAME_LONGEST: int = 26

## Index = tier: the least Minimap.cell_size() in pixels a tier shows at (tier 1 always). The notable rooms from the zoomed-out
## 5 px a square on (the user, 2026-10-29: "at this zoom level more places should show up ... bree weapon shop is real cool"),
## the proper-named spaces only close up.
const MINIMAP_LEAST_CELL: Array[float] = [0.0, 0.0, 5.0, 5.0, 5.0, 14.0]
## Index = tier: the largest camera.size / whole-map size a tier shows at on the far map (tiers 4 and 5 never).
const FAR_MOST_SHARE: Array[float] = [0.0, INF, 0.8, 0.45, 0.0, 0.0]

const TIER_NOTABLE: int = 4
const TIER_SPACE: int = 5
const FIRST_NOTABLE_RANK: int = 500000
const FIRST_SPACE_RANK: int = 1000000
## The registry kinds written as a region (larger, brighter, first): the land's wide features, not a settlement or a building.
const REGION_KINDS: PackedStringArray = ["range", "forest", "river", "region"]
## A room is notable when one of its mobs gives a service: a shop, an inn (rent), a guild; or it holds a mailbox (MAIL) and
## its name says so (a postmaster's room; MAIL also loads in plain rooms such as "Quarters").
const NOTABLE_MOBFLAGS: PackedStringArray = ["SHOP", "FOOD_SHOP", "WEAPON_SHOP", "ARMOUR_SHOP", "PET_SHOP", "RENT", "GUILD",
	"MAGE_GUILD", "CLERIC_GUILD", "SCOUT_GUILD", "WARRIOR_GUILD", "RANGER_GUILD"]
const POST_WORDS: PackedStringArray = ["post", "mail", "courier"]

static func candidates(registry: LandmarkRegistry, catalogue: MapCatalogue) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var layout: MapLayout = catalogue.layout
	var named: Dictionary[StringName, bool] = {}
	var room_named: Dictionary[String, bool] = {}
	var rank: int = 0
	if registry != null:
		for label: Dictionary in registry.labels():
			rank += 1
			var rooms := PackedStringArray()
			for room: Variant in label.get("rooms", []):
				rooms.append(str(room))
				room_named[str(room)] = true
			var at: Dictionary = label.get("at", {}) if label.get("at") is Dictionary else {}
			var base: Dictionary = {"id": str(label["id"]), "text": str(label["name"]).strip_edges(), "tier": clampi(TypedRead.int_of(label, "tier"), 1, 3),
				"rank": rank, "kind": str(label.get("kind", "")), "space": &""}
			if str(base["text"]).is_empty():
				continue
			if at.has("room"):
				var room: String = str(at["room"])
				if not catalogue.rooms.has(room):
					continue
				if not rooms.has(room):
					rooms.append(room)
				var coordinate: Vector3i = catalogue.coordinate(room)
				var one: Dictionary = base.duplicate()
				var own_space: StringName = layout.space_of(room) if layout != null else &""
				one.merge({"cell": Vector2(coordinate.x, coordinate.y), "level": coordinate.z, "rooms": rooms, "anchor": room,
					"stand": stand_of(layout, own_space), "stand_name": str(layout.space(own_space).get("name", "")) if own_space != &"" else ""})
				out.append(one)
			elif at.has("cell") and at["cell"] is Array and TypedRead.arr(at, "cell").size() >= 2:
				var point: Array = at["cell"]
				var one: Dictionary = base.duplicate()
				one.merge({"cell": Vector2(TypedRead.num_of(point[0]), TypedRead.num_of(point[1])), "level": 0, "rooms": rooms, "stand": Vector2.INF})
				out.append(one)
			elif at.has("space") and layout != null:
				var space := StringName(str(at["space"]))
				named[space] = true
				var by_level: Dictionary = members_by_level(catalogue, layout.space(space))
				for level: int in by_level:
					var sum: Array = by_level[level]
					var one: Dictionary = base.duplicate()
					one.merge({"cell": sum[0] / TypedRead.num_of(sum[1]), "level": level, "rooms": rooms, "space": space,
						"stand": stand_of(layout, space)})
					out.append(one)
	var notable: Array[Dictionary] = notable_candidates(catalogue, room_named)
	out.append_array(notable)
	if layout != null:
		# A space called what a notable room in it is called (a shop drawn as its own building) is written once, as the room.
		var notable_texts: Dictionary[String, bool] = {}
		for cand: Dictionary in notable:
			notable_texts[str(cand["text"])] = true
		out.append_array(space_candidates(catalogue, named, room_named).filter(func(cand: Dictionary) -> bool:
			return not notable_texts.has(str(cand["text"]))))
	out = out.filter(func(cand: Dictionary) -> bool:
		var cand_rooms: PackedStringArray = cand["rooms"]
		return not hidden_place(catalogue, cand_rooms))
	share_stands(out)
	for cand: Dictionary in out:
		var stand: Vector2 = cand["stand"]
		cand["world"] = stand != Vector2.INF or cand_frame(layout, cand) == MapLayout.WORLD
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["tier"] != b["tier"]:
			return TypedRead.int_of(a, "tier") < TypedRead.int_of(b, "tier")
		var a_rank: int = TypedRead.int_of(a, "rank")
		var b_rank: int = TypedRead.int_of(b, "rank")
		return a_rank < b_rank or (a_rank == b_rank and str(a["id"]) < str(b["id"])))
	return out

## The candidates in the minimap's priority (the user, 2026-10-29: region > town > notable): within a tier the regions first,
## else as candidates() sorts them. The far map keeps candidates()' order: at the whole map a region's long name would
## cover the town beside it (the Bruinen Rivendell, the Old Forest Bree and Hobbiton), and the towns are what it is for.
static func regions_first(cands: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = cands.duplicate()
	var order: Dictionary[String, int] = {}
	for i: int in cands.size():
		order[str(cands[i]["id"]) + "@" + str(cands[i]["level"])] = i
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["tier"] != b["tier"]:
			return TypedRead.int_of(a, "tier") < TypedRead.int_of(b, "tier")
		var a_region: bool = style_of(a) == &"region"
		if a_region != (style_of(b) == &"region"):
			return a_region
		return order[str(a["id"]) + "@" + str(a["level"])] < order[str(b["id"]) + "@" + str(b["level"])])
	return out

## The frame a candidate's anchor is drawn in: its space's or its anchor room's frame, WORLD for a hand cell.
static func cand_frame(layout: MapLayout, cand: Dictionary) -> StringName:
	if layout == null:
		return MapLayout.WORLD
	if cand.has("anchor"):
		return layout.frame_of(str(cand["anchor"]))
	var cand_space := StringName(str(cand["space"]))
	if cand_space != &"":
		var members: Array = layout.space(cand_space).get("members", [])
		return layout.frame_of(str(members[0])) if not members.is_empty() else MapLayout.WORLD
	return MapLayout.WORLD

## Of the registry's places hung at one icon (`stand`: the world draws a displaced place as one icon, and another place
## whose rooms are inside it, such as the Barrow-downs inside the Old Forest's, would hang at the same spot), the icon keeps
## the one whose name its space's name holds (the Old Forest); the others lose it, and with it their place in the world.
static func share_stands(cands: Array[Dictionary]) -> void:
	var by_stand: Dictionary[Vector2, Array] = {}
	for cand: Dictionary in cands:
		var stand: Vector2 = cand["stand"]
		if TypedRead.int_of(cand, "tier") <= 3 and stand != Vector2.INF:
			if not by_stand.has(stand):
				by_stand[stand] = []
			by_stand[stand].append(cand)
	for stand: Vector2 in by_stand:
		var sharing: Array = by_stand[stand]
		if sharing.size() < 2:
			continue
		var keeper: Dictionary = sharing[0]
		for cand: Dictionary in sharing:
			var own: String = str(cand.get("stand_name", "")).to_lower()
			var text: String = str(cand["text"]).to_lower()
			if not own.is_empty() and (own.contains(text) or text.contains(own)):
				keeper = cand
				break
		for cand: Dictionary in sharing:
			if cand != keeper:
				cand["stand"] = Vector2.INF

## How a view writes a candidate: &"region" (a registry entry of a REGION_KINDS kind), &"town" (any other registry entry),
## &"notable" (tier 4) or &"space" (tier 5).
static func style_of(cand: Dictionary) -> StringName:
	match TypedRead.int_of(cand, "tier"):
		TIER_NOTABLE:
			return &"notable"
		TIER_SPACE:
			return &"space"
	return &"region" if str(cand.get("kind", "")) in REGION_KINDS else &"town"

## Whether a place is one the game does not reveal: every room of it that the map has stands in a part of the map no exit
## joins to the main world (SpaceRules' "special" rule: Carn Dum, Valinor's halls), which the world does not draw and the game's
## own map does not show. Its rooms are drawn, each once entered, where MMapper put them; its name is never written: it would stand
## on whatever land MMapper's free cells happen to be in (Carn Dum's east of the Misty Mountains). A place with no room on the map
## (a hand cell alone) is not hidden by this.
static func hidden_place(catalogue: MapCatalogue, rooms: PackedStringArray) -> bool:
	var layout: MapLayout = catalogue.layout
	if layout == null:
		return false
	var any: bool = false
	for room: String in rooms:
		if not catalogue.rooms.has(room):
			continue
		any = true
		if not special_frame(layout, layout.space_of(room)):
			return false
	return any

## Whether a space (a frame or a space within one) is, or is nested in, a part of the map no exit joins to the main world (its space record's rule or family
## "special", as SpaceRules made it and found.json keeps it).
static func special_frame(layout: MapLayout, frame: StringName) -> bool:
	var at: StringName = frame
	for _step: int in 16:
		if at == MapLayout.WORLD:
			return false
		var record: Dictionary = layout.space(at)
		for said: Variant in [record.get("found"), record]:
			if said is Dictionary:
				var each: Dictionary = said
				if str(each.get("rule", "")) == "special" or str(each.get("family", "")) == "special":
					return true
		at = StringName(str(record.get("parent", "")))
	return false

## Tier 4: the rooms where a mob gives a service, or a post office, each written by its own name (never a plain room's: a
## room is notable only by its flags). One a registry entry names is left to the entry.
static func notable_candidates(catalogue: MapCatalogue, room_named: Dictionary[String, bool]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)) if str(a).is_valid_int() and str(b).is_valid_int() else str(a) < str(b))
	for raw: Variant in ids:
		var room: String = str(raw)
		if room_named.has(room):
			continue
		var kind: String = notable_kind(catalogue.rooms[room])
		if kind.is_empty():
			continue
		var text: String = str((catalogue.rooms[room] as Dictionary).get("name", "")).strip_edges()
		if text.is_empty():
			continue
		var cell: Vector3i = catalogue.coordinate(room)
		out.append({"id": "room:" + room, "text": text, "tier": TIER_NOTABLE, "rank": FIRST_NOTABLE_RANK + out.size(), "kind": kind,
			"cell": Vector2(cell.x, cell.y), "stand": Vector2.INF, "level": cell.z, "rooms": PackedStringArray([room]), "space": &""})
	return out

## What service a room gives: "shop", "inn", "guild", "post", or "" for none (notable_candidates()).
static func notable_kind(record: Dictionary) -> String:
	var fields: Dictionary = record.get("fields", {})
	var flags: Array = fields.get("mobflag", [])
	for flag: Variant in flags:
		var said: String = str(flag)
		if not said in NOTABLE_MOBFLAGS:
			continue
		if said == "RENT":
			return "inn"
		return "guild" if said.ends_with("GUILD") else "shop"
	if "MAIL" in TypedRead.arr_of(fields.get("loadflag", [])).map(func(flag: Variant) -> String: return str(flag)):
		var lower: String = str(record.get("name", "")).to_lower()
		for word: String in POST_WORDS:
			if lower.contains(word):
				return "post"
	return ""

## Tier 5: a local space with a proper name and no registry entry. Its name is proper when the rules took it from its area
## (the found record's name_by "its area" or "its areas") or a hand wrote it (the hand entry's `name`) and no room of the space has that name. One name gives one space (more rooms).
static func space_candidates(catalogue: MapCatalogue, named: Dictionary[StringName, bool], room_named: Dictionary[String, bool]) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var best: Dictionary[String, StringName] = {}
	var sizes: Dictionary[StringName, int] = {}
	for id: StringName in SpaceNesting.space_ids(layout):
		if named.has(id):
			continue
		var record: Dictionary = layout.space(id)
		var text: String = str(record.get("name", "")).strip_edges()
		if text.is_empty():
			continue
		var members: Array = record.get("members", [])
		var found: Variant = record.get("found")
		var found_record: Dictionary = TypedRead.dict_of(found)
		var by: String = str(found_record.get("name_by", "")) if found is Dictionary else str(record.get("name_by", ""))
		var proper: bool = by == "its area" or by == "its areas"
		var hand: Variant = record.get("hand")
		var hand_record: Dictionary = TypedRead.dict_of(hand)
		if not proper and hand is Dictionary and not str(hand_record.get("name", "")).strip_edges().is_empty():
			proper = true
			for room: Variant in members:
				if catalogue.rooms.has(str(room)) and str((catalogue.rooms[str(room)] as Dictionary).get("name", "")).strip_edges() == text:
					proper = false
					break
		if not proper:
			continue
		var skip: bool = false
		for room: Variant in members:
			if room_named.has(str(room)):
				skip = true
				break
		if skip:
			continue
		sizes[id] = members.size()
		if not best.has(text) or sizes[best[text]] < members.size():
			best[text] = id
	var out: Array[Dictionary] = []
	for text: String in best:
		var id: StringName = best[text]
		var record: Dictionary = layout.space(id)
		var by_level: Dictionary = members_by_level(catalogue, record)
		for level: int in by_level:
			var sum: Array = by_level[level]
			var rooms := PackedStringArray()
			for room: Variant in record.get("members", []):
				rooms.append(str(room))
			out.append({"id": String(id), "text": text, "tier": TIER_SPACE, "rank": FIRST_SPACE_RANK - int(sizes[id]), "kind": "space",
				"cell": sum[0] / TypedRead.num_of(sum[1]), "stand": stand_of(layout, id), "level": level, "rooms": rooms, "space": id})
	return out

## Per level, [the sum of the cells of a space's members there, how many] (the middle of their cells is the first over the second).
static func members_by_level(catalogue: MapCatalogue, record: Dictionary) -> Dictionary:
	var by_level: Dictionary = {}
	for room: Variant in record.get("members", []):
		if not catalogue.rooms.has(str(room)):
			continue
		var cell: Vector3i = catalogue.coordinate(str(room))
		var sum: Array = by_level.get(cell.z, [Vector2.ZERO, 0])
		by_level[cell.z] = [sum[0] + Vector2(cell.x, cell.y), sum[1] + 1]
	return by_level

## Where the world draws a space's icon: the middle of the footprint the space or the nearest space round it claimed in the world
## (FIX.307: a displaced place stands away from its rooms' MMapper cells), Vector2.INF where none did.
static func stand_of(layout: MapLayout, space: StringName) -> Vector2:
	if layout == null:
		return Vector2.INF
	var at: StringName = space
	for _step: int in 16:
		if at == MapLayout.WORLD:
			break
		for claim: Variant in SpaceNesting.claim_rects(layout, MapLayout.WORLD):
			var each: Dictionary = claim
			if each["space"] == at:
				var rect: Rect2 = each["rect"]
				return rect.get_center()
		at = StringName(str(layout.space(at).get("parent", "")))
	return Vector2.INF

## The least Minimap.cell_size() in pixels the entrance arrows show from (the user, 2026-10-29: "from certain very close distance").
const ENTRANCE_LEAST_CELL: float = 16.0
## The front icons (MapLayout.ICONS) whose way in gets an arrow: an instance's door, a cave mouth, a town's gate; never a house,
## a hut, a tower or a stair, which the map has by the dozen.
const ENTRANCE_ICONS: PackedStringArray = ["door", "cave", "gate", "town", "village"]
const ENTRANCE_WAYS: PackedStringArray = ["north", "east", "south", "west"]

## The minimap's entrance arrows: for each local space whose front icon is one of ENTRANCE_ICONS, its main way in
## (MapLayout.front_way()) across a side: {"room" (outside), "dir", "to" (inside), "space", "icon", "cell" Vector2 (the outside
## room's MMapper cell), "level"}, one per room and way, sorted by room. None into a place the game does not reveal.
static func entrances(catalogue: MapCatalogue) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var layout: MapLayout = catalogue.layout
	if layout == null:
		return out
	var seen: Dictionary[String, bool] = {}
	for id: StringName in SpaceNesting.space_ids(layout):
		var icon: String = str(layout.space(id).get("icon", ""))
		if not icon in ENTRANCE_ICONS:
			continue
		var front: Dictionary = layout.front_way(id)
		var room: String = str(front.get("room", ""))
		var way: String = str(front.get("dir", ""))
		var to: String = str(front.get("to", ""))
		if not way in ENTRANCE_WAYS or not catalogue.rooms.has(room) or not catalogue.rooms.has(to):
			continue
		if hidden_place(catalogue, PackedStringArray([to])) or seen.has(room + " " + way):
			continue
		seen[room + " " + way] = true
		var cell: Vector3i = catalogue.coordinate(room)
		out.append({"room": room, "dir": way, "to": to, "space": id, "icon": icon, "cell": Vector2(cell.x, cell.y), "level": cell.z})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["room"]) + str(a["dir"]) < str(b["room"]) + str(b["dir"]))
	return out

## Whether an entrance arrow may be drawn: both rooms of the way discovered (`room_shown`) and the space's way in known
## (`space_shown`), so that discovery leaves no trace of a room not entered.
static func entrance_shown(entrance: Dictionary, room_shown: Callable, space_shown: Callable) -> bool:
	return TypedRead.flag_of(room_shown.call(entrance["room"])) and TypedRead.flag_of(room_shown.call(entrance["to"])) and TypedRead.flag_of(space_shown.call(entrance["space"]))

## The highest tier a view shows at this scale: `&"minimap"` with Minimap.cell_size() (pixels), `&"far"` with the camera's share of
## the whole-map size. Tiers come in order: a tier is shown only if every tier above it is.
static func visible_tiers(view: StringName, scale: float) -> int:
	var top: int = 1
	for tier: int in range(2, TIER_SPACE + 1):
		var shows: bool = scale >= MINIMAP_LEAST_CELL[tier] if view == &"minimap" else scale <= FAR_MOST_SHARE[tier]
		if not shows:
			break
		top = tier
	return top

## The labels written, each {"id", "text", "tier", "style", "box", "at", "cand"} in the view's own pixels. In order: skip another
## level or a tier past `top_tier`; an undiscovered one (`room_shown(room)` for one of a registry entry's or a notable room's
## rooms, `space_shown(space)` for a tier-5 space); a cell `project(candidate)` puts off the frame (Vector2.INF or outside);
## cut the text, measure it (`measure.call(text, style) -> Vector2` its width and line height in the style the view writes
## it in, style_of()), and skip a box meeting one in `taken` (grown by 2 px) or one chosen before: the candidates come in
## priority order (candidates(), or regions_first() on the minimap), so of two overlapping labels the one placed first, the
## higher tier (the registry's places before a notable room before a space), is kept.
static func choose(cands: Array[Dictionary], level: int, top_tier: int, room_shown: Callable, space_shown: Callable,
		project: Callable, frame: Rect2, measure: Callable, taken: Array[Rect2]) -> Array[Dictionary]:
	var chosen: Array[Dictionary] = []
	var boxes: Array[Rect2] = taken.duplicate()
	for cand: Dictionary in cands:
		var cand_tier: int = TypedRead.int_of(cand, "tier")
		if TypedRead.int_of(cand, "level") != level or cand_tier > top_tier:
			continue
		if cand_tier == TIER_SPACE:
			if not TypedRead.flag_of(space_shown.call(cand["space"])):
				continue
		else:
			var seen: bool = false
			for room: String in cand["rooms"]:
				if TypedRead.flag_of(room_shown.call(room)):
					seen = true
					break
			if not seen:
				continue
		var at: Vector2 = project.call(cand)
		if at == Vector2.INF or not frame.has_point(at):
			continue
		var text: String = str(cand["text"])
		if text.length() > NAME_LONGEST:
			text = text.left(NAME_LONGEST - 1).strip_edges() + "…"
		var style: StringName = style_of(cand)
		var extent: Vector2 = measure.call(text, style)
		var box := Rect2(at - extent * 0.5, extent)
		if not box_free(boxes, box):
			continue
		boxes.append(box)
		chosen.append({"id": cand["id"], "text": text, "tier": cand["tier"], "style": style, "box": box, "at": at, "cand": cand})
	return chosen

## Whether `box` (pixels) is clear of every one of `boxes`, each grown by 2 px: the rule of choose(), and of the words over the
## world in third person (LabelKinds.kept(), FEAT.299), so the two never differ on what overlaps.
static func box_free(boxes: Array[Rect2], box: Rect2) -> bool:
	return not boxes.any(func(other: Rect2) -> bool: return other.intersects(box.grow(2.0)))
