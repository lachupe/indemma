class_name SpaceRules
extends SpaceRulesFinds

# The rules that find the local spaces of a whole map (docs/current/map-layout.md, "Where spaces come from"; formerly "Finding
# candidates"). They run on the loader thread once the catalogue is built, and what they find is a
# derived layer under the overlay's `spaces` section, as RoomProps' props are under a room's own
# list: MapLayout lays the hand's entries over it field by field, a hand's `state: rejected` takes
# one out, and nothing found here is written anywhere. Improving a rule therefore changes every
# space it found at the next load.
#
# The rules, in the order they claim rooms:
#
#   special    a part of the map no exit joins to the main world: hidden, drawn only from inside
#   displaced  a part left after cutting every exit of CUT cells or more, measured |dx|+|dy|+|dz|;
#              its parent is the part the walk out from the main world found it from, larger
#              parts first, so patches nest to any depth. Two patches of one parent and one area
#              joined to each other at least half as much as to it are one place drawn in two
#              pieces, and are merged.
#   tower      a vertical group of three storeys or more, at most two rooms a storey, a room
#              under a roof or rock, and a hint: the TOWER load flag or a tower word in a name
#   keep       a roofed group of KEEP_LEAST to KEEP_MOST rooms with a way up or down inside it:
#              the halls and storeys of a castle, which are too many for a house
#   house      a building as MapBuildings groups one (roofed rooms joined by exits, at most
#              settings.house_max_rooms, a way out to open sky) with more than one room or a way up
#              or down inside it, with a roof over it or a cellar under it that only it reaches
#   cave       rooms under rock joined to each other, with one to CAVE_OPENINGS openings to the
#              open sky
#   perch      a room of open ground on another storey of the world -- the top of a hill, a flet, a
#              tree-top, a pit -- reached only by a way up or down from one room of open ground on the
#              ground of its own storey, drawn by MMapper's mappers over another room because the cell
#              beside the foot was taken: the foot and the perch together, squeezed into the foot's
#              cell as a miniature, the perch beside the foot and raised over it or sunk under it, and
#              walked in place (an open space: the world stays drawn round it).
#   compact    what is left in the world of rooms built or dug -- streets, halls, tunnels, caverns,
#              the deep of the water -- joined to each other, COMPACT_LEAST or more of them counting
#              the spaces found among them: a town, a city's halls cut into the rock, a dungeon, a
#              warren or orc-hold with many ways out. A room of those stands for a few paces where a
#              room of open country stands for a league, so the place is taken off the main map into
#              a space of its own, level, and the land's heights (WorldSurface) never reach its rooms.
#              Found last, from the rooms the world still holds, so that the houses, keeps, towers and
#              caves among them are spaces nested in it.
#   one place  (S-18) the spaces above that stand side by side under one parent, of one area, joined by
#              short ways or round a small part of the frame only they reach (a courtyard), are the
#              pieces of one place and become one space (merge_one_places()).
#
# A tower, keep, house or cave is found inside the frame the first two rules put it in. One that
# covers nearly all of its frame becomes that frame's kind rather than a space nested in it, and
# one that would take every room joining its frame to its parent leaves those rooms to the frame,
# so that nesting never leaves a place without its way in.
#
# Each space gets its front room (the room of its parent it is entered from, scored as the survey of
# 2026-09-25 scored it), a name (its area, a gate's name, its entrance), the kind of model a
# portal of it is drawn as, and the evidence behind every choice. Where the front room's side is up or
# down the space is entered by a stair or a shaft and says so; MapLayout stands it at the front room's
# stairwell.
#
# Nothing here touches the scene or MapLighting's caches: the sky is the one sky rule (SkyRule) the
# light and the raised rooms read too, over the rules' own arrays on MMapper's grid (GridSky), in an
# instance of its own, so this is safe on a thread.
#
# The map as arrays, what the rules make of it and the questions every rule asks of a room are in
# SpaceRulesMap; the special and displaced rules and the mazes in SpaceRulesFrames; the towers, keeps,
# houses, caves, perches, compact places and places behind doors in SpaceRulesFinds. This extends all three
# (docs/current/architecture.md, "Split files") and keeps the run and its cache, the settling of the claims, the
# front rooms, the names and kinds, and what is handed on.

## The model each kind is drawn as (MapLayout.ICONS).
const KIND_ICON: Dictionary = {"tower": "tower", "dark tower": "dark_tower", "gate": "gate", "keep": "gate",
	"temple": "door", "barrow": "door", "mine": "cave", "cave": "cave", "inn": "house", "hut": "hut",
	"house": "house", "stair": "stair", "shaft": "shaft", "door": "door", "path": "path"}
## The words and shares a place is told a town, a village or a camp by are RuleSettings' (settlement).
## What a place the rules call a gate, named `name`, of `size` rooms, is drawn as: "gate" for a camp or a
## fort; "town" or "village" where its name says so; otherwise, where it is a large open place of streets
## and houses (`settled`), a town from `city_rooms` rooms up and a village below; else still "gate".
static func settlement_icon(name: String, size: int, settled: bool, settings: RuleSettings) -> String:
	var said: String = name.to_lower()
	if settings.regex("camp_names").search(said) != null:
		return "gate"
	if settings.regex("village_names").search(said) != null:
		return "village"
	if settings.regex("town_names").search(said) != null:
		return "town"
	if not settled:
		return "gate"
	return "town" if size >= settings.city_rooms else "village"

## The prefix of a space's id, by the rule that found it.
const PREFIX: Dictionary = {"special": "special", "displaced": "patch", "tower": "tower", "keep": "keep",
	"house": "house", "cave": "cave", "compact": "compact", "perch": "perch", "enclosed": "enclosed"}

## Where a load's result came from, found.json's or the rules' (for_load()): {"state", "why", "warn"}; empty for a
## result derive() made on its own.
var found_state: Dictionary = {}
## How derive() gave each space found.json's id (adopt_found_ids()): {today's id: exact|overlap|split|merge|new}; empty
## where nothing was adopted.
var adopted: Dictionary = {}
## The overlay's space entries that ask for a rules' space found.json does not hold (unheld_entries()), as a load
## found them (for_load()); reported, not computed (TODO 2.22).
var unheld: Array[String] = []
## The overlay's space ids S-18 keeps apart (apart_ids()).
var _apart_ids: Dictionary[String, bool] = {}
## Of those, the ones found.json holds, with their stored rooms (stored_apart_rooms()).
var _apart_stored: Dictionary[String, Dictionary] = {}
## The others whose line lists the rooms it turns down, with those rooms (listed_apart_rooms()).
var _apart_listed: Dictionary[String, Dictionary] = {}
## The ids of the overlay's own spaces (hand_own_ids()), which emit() mints no id of the rules' over.
var _own_ids: Dictionary = {}
## The spaces of the last run() S-18 kept apart for a hand's entry under a stored id only, by today's id (stored_apart()).
var apart_by_stored_id: Array[String] = []

## The ids of the overlay's space entries that S-18 never merges: those turned down (`state: rejected`) and those whose
## rooms a hand chose (`rooms`, `add`, `remove`). Not in fingerprint(): a hand's new rejection would otherwise send every
## load of an edited overlay down the live-area path; the found tool reads the shipped layers' at its next run, and
## until then a load reads found.json, where the space is as the last run left it.
static func apart_ids(data: Dictionary) -> Dictionary[String, bool]:
	var ids: Dictionary[String, bool] = {}
	var section: Variant = data.get("spaces", {})
	if not section is Dictionary:
		return ids
	for id: Variant in section:
		var entry: Variant = section[id]
		if SpaceIds.is_rejected(entry) or SpaceIds.names_members(entry):
			ids[str(id)] = true
	return ids

## The rooms of the spaces a hand keeps apart (apart_ids()) under an id found.json holds, by that id (stored_apart()), each
## as `catalogue` binds its key (SpaceIds.bound_key(); an unbound `fp:` key never matched, FIX.592). Empty with no found layer.
func stored_apart_rooms(found: Dictionary, catalogue: MapCatalogue = null) -> Dictionary[String, Dictionary]:
	var result: Dictionary[String, Dictionary] = {}
	var stored: Variant = found.get("spaces", {})
	if not stored is Dictionary:
		return result
	for id: String in _apart_ids:
		var space: Variant = (stored as Dictionary).get(id)
		if not space is Dictionary:
			continue
		var rooms: Dictionary = {}
		for room: Variant in (space as Dictionary).get("rooms", (space as Dictionary).get("members", [])):
			rooms[SpaceIds.bound_key(str(room), catalogue)] = true
		if not rooms.is_empty():
			result[id] = rooms
	return result

## The rooms a hand's line keeps apart that found.json does not hold (FEAT.83 step 5a): a rejection of a space only the
## rules find lists the rooms it turns down (`members`), since the rules mint that space's id only after S-18 has run.
## By the line's id, each room as `catalogue` binds its key (SpaceIds.bound_key()); `data` is an overlay's merged
## sections.
func listed_apart_rooms(data: Dictionary, catalogue: MapCatalogue) -> Dictionary[String, Dictionary]:
	var result: Dictionary[String, Dictionary] = {}
	var section: Variant = data.get("spaces", {})
	if not section is Dictionary:
		return result
	for id: String in _apart_ids:
		var entry: Variant = (section as Dictionary).get(id)
		if entry is Dictionary and (entry as Dictionary).get("members") is Array and not _apart_stored.has(id):
			var rooms: Dictionary = {}
			for room: Variant in entry["members"]:
				rooms[SpaceIds.bound_key(str(room), catalogue)] = true
			if not rooms.is_empty():
				result[id] = rooms
	return result

## The ids of the overlay's own spaces: the entries that list their rooms (`rooms`), are not turned down and name no space
## found.json holds (a legend home, a hand's miniature, a Pandora area). A rules' space minted from the same name takes
## the next free id (`-2`), so that a hand's line laid over it by id can only be one about that space (FEAT.83 step 5a:
## the rules' Stairwell, turned down, and the hand's legend home Stairwell in Rivendell). {id: true}.
static func hand_own_ids(data: Dictionary, found: Dictionary) -> Dictionary:
	var ids: Dictionary = {}
	var section: Variant = data.get("spaces", {})
	var stored: Variant = found.get("spaces", {})
	if not section is Dictionary:
		return ids
	for id: Variant in section:
		var entry: Variant = section[id]
		if SpaceIds.hand_owned(entry, str(id), stored):
			ids[str(id)] = true
	return ids

## Whether a space the rules just found is one a hand keeps apart under a stored id (S-18). A hand names a space by the
## id found.json holds for it, which the matcher keeps while the rules name the space otherwise today (its way in moved:
## `keep:mume:8041985`, the Hall of the Assassins, is `keep:mume:10297605` to the rules), and run() knows only today's
## names: eight such entries did not keep their spaces apart from the one-place merge. Asked as the matcher asks
## (SpaceIds.KEEP_SHARE): the space is the stored one where the rooms they share are at least half of all the rooms
## of both. So a piece of a place a hand turned down as one whole (the Last Bridge Fortress's Ruined Tower,
## `house:mume:2602442#2`, 14 rooms found in 3 pieces) is not held apart: its pieces merge, and the merged place is the
## one turned down.
## `by_id`: the rooms asked of, by id: found.json's (_apart_stored) or those a hand's line lists (_apart_listed).
func stored_apart(record: Dictionary, by_id: Dictionary[String, Dictionary]) -> bool:
	if by_id.is_empty():
		return false
	var own: PackedInt32Array = record["own"]
	if own.is_empty():
		return false
	for id: String in by_id:
		var rooms: Dictionary = by_id[id]
		var shared: int = 0
		for room: int in own:
			if rooms.has(_ids[room]) or rooms.has(key_of(room)):
				shared += 1
		if shared > 0 and float(shared) / float(own.size() + rooms.size() - shared) >= SpaceIds.KEEP_SHARE:
			return true
	return false

func _init(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	settings = catalogue.rule_settings if catalogue != null else RuleSettings.new()
	if catalogue == null:
		return
	_rooms = catalogue.rooms
	_cells = catalogue.cells
	var data: Dictionary = overlay.data if overlay != null else {}
	_stated = data
	_apart_ids = apart_ids(data)
	_apart_stored = stored_apart_rooms(overlay.found if overlay != null else {}, catalogue)
	_apart_listed = listed_apart_rooms(data, catalogue)
	_own_ids = hand_own_ids(data, overlay.found if overlay != null else {})
	for key: String in ["spaces", "tower", "tree", "cliff", "maze", "front", "proper", "roadish"]:
		var pattern: String = {"spaces": "\\s+", "tower": settings.tower_hint, "tree": settings.tree_words,
			"cliff": settings.cliff_words, "maze": settings.maze_name, "front": settings.front_words,
			"proper": settings.proper_of, "roadish": settings.roadish}[key]
		_re[key] = RegEx.create_from_string(pattern)
	var alternatives: PackedStringArray = []
	for kind: Array in settings.kinds:
		alternatives.append("(%s)" % str(kind[1]))
	_kinds = RegEx.create_from_string("|".join(alternatives))

## Runs every rule over the map: `entries`, `census` and `dropped` hold what they found.
func run() -> void:
	var started: int = Time.get_ticks_usec()
	index_map()
	var index_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	find_frames()
	find_mazes()
	var frames_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	settle_frames()
	var claims: Array[Dictionary] = []
	claims.append_array(find_towers())
	claims.append_array(find_keeps_and_houses())
	var in_house: PackedByteArray = []
	in_house.resize(_ids.size())
	for claim: Dictionary in claims:
		if claim["rule"] == "house":
			for room: int in claim["rooms"]:
				in_house[room] = 1
	claims.append_array(find_caves(in_house))
	var found_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	for claim: Dictionary in claims:
		settle_claim(claim)
	# The perches over their feet, and then the compact places, from what the world still holds.
	for claim: Dictionary in find_perches():
		settle_claim(claim)
	for claim: Dictionary in find_compact():
		settle_claim(claim)
	# Last, the places the world reaches only through doors, from what it still holds.
	for claim: Dictionary in find_enclosed():
		settle_claim(claim)
	# S-18: a first choice of front rooms says which spaces stand side by side and which a hand keeps apart; the pieces
	# of one place are merged, and the front rooms are chosen again.
	if not settings.place_rules.is_empty():
		var noted: Array[int] = []
		for record: Dictionary in _spaces:
			noted.append((record["notes"] as Array).size())
		choose_fronts()
		var apart: Dictionary[int, bool] = {}
		for index: int in range(_spaces.size()):
			var record: Dictionary = _spaces[index]
			(record["notes"] as Array).resize(noted[index])
			if bool(record.get("dead", false)):
				continue
			var anchor_key: String = key_of(int(record["front_room"])) if record.has("front_room") else (key_of((record["own"] as PackedInt32Array)[0]) if not (record["own"] as PackedInt32Array).is_empty() else "")
			var named: String = "%s:%s" % [str(PREFIX[record["rule"]]), anchor_key]
			if stored_apart(record, _apart_listed):
				apart[index] = true
			elif stored_apart(record, _apart_stored):
				apart[index] = true
				apart_by_stored_id.append(named)
		merge_one_places(apart)
		for record: Dictionary in _spaces:
			if record.has("one_place") and record.has("front_room"):
				record["kept_front"] = Vector2i(int(record["front_room"]), int(record["front_to"]))
	choose_fronts()
	var fronts_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	describe_all()
	var described_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	emit()
	release()
	elapsed_ms = (Time.get_ticks_usec() - started) / 1000.0
	census["ms"] = {"index": snappedf(index_ms, 0.1), "frames": snappedf(frames_ms - index_ms, 0.1),
		"candidates": snappedf(found_ms - frames_ms, 0.1), "fronts": snappedf(fronts_ms - found_ms, 0.1),
		"described": snappedf(described_ms - fronts_ms, 0.1), "emitted": snappedf(elapsed_ms - described_ms, 0.1),
		"total": snappedf(elapsed_ms, 0.1)}

## Lets go of the map as arrays and the words read, once the entries are made, and of the sky rule over
## them.
func release() -> void:
	_text.clear()
	_index.clear()
	_sky.clear()
	_sky_rule = null
	_spaces.clear()

# --- Settling the candidates into spaces ---------------------------------------------------------

## A tower, keep, house or cave inside its frame: the frame's own kind where it covers nearly all
## of the frame, and otherwise a space of its own nested in the frame, of the rooms the frame still
## holds. Where it would take every room joining the frame to its parent, those rooms stay with the
## frame and the rest nest inside it, so that the frame keeps its way in.
func settle_claim(claim: Dictionary) -> void:
	var frame: int = claim["frame"]
	var holder: int = -1 if frame == _world else _space_of_frame.get(frame, -1)
	var rooms: PackedInt32Array = []
	for room: int in claim["rooms"]:
		if _owner[room] == holder:
			rooms.append(room)
	# A house or a cave of one room -- a hut drawn a storey down beside its path, a cave at the end of a
	# trail -- is a place of its own; one room left of anything else is not.
	if rooms.is_empty() or (rooms.size() < 2 and not (claim["rule"] in ["house", "cave"] and (claim["rooms"] as PackedInt32Array).size() == 1)):
		return
	if holder >= 0:
		var record: Dictionary = _spaces[holder]
		var own: int = 0
		for room: int in record["claimed"]:
			if _owner[room] == holder:
				own += 1
		if rooms.size() >= settings.space_covers * own:
			(record["rules"] as Array).append(claim["rule"])
			record["merged_%s" % claim["rule"]] = claim
			(record["notes"] as Array).append("a %s rule covers %d of its %s, so it is drawn as one" % [claim["rule"],
				rooms.size(), counted(own, "room")])
			return
		var gates: PackedInt32Array = gates_of(holder)
		var takes_all: bool = not gates.is_empty()
		var inside: Dictionary[int, bool] = {}
		for room: int in rooms:
			inside[room] = true
		for gate: int in gates:
			if not inside.has(gate):
				takes_all = false
				break
		if takes_all:
			var left: PackedInt32Array = []
			for room: int in rooms:
				if not gates.has(room):
					left.append(room)
			(record["notes"] as Array).append("a %s of %s held every room joining it to its parent, which the frame keeps (%s)" % [
				claim["rule"], counted(rooms.size(), "room"), counted(gates.size(), "room")])
			census["kept_entrances"] = int(census.get("kept_entrances", 0)) + 1
			if left.size() < 2:
				dropped.append({"rule": claim["rule"], "rooms": rooms.size(), "name": most_common_name(rooms),
					"reason": "it held every room joining %s to its parent, and without them too little is left" % frame_label(holder)})
				return
			rooms = left
			claim["kept_out"] = gates.size()
	var index: int = _spaces.size()
	var record := {"rule": claim["rule"], "rules": [claim["rule"]], "frame": frame, "claimed": rooms, "home": holder,
		"notes": [], "flags": [], "claim": claim}
	_spaces.append(record)
	for room: int in rooms:
		_owner[room] = index

## The rooms a space holds that join it to its parent: an exit to or from a room its parent holds.
func gates_of(holder: int) -> PackedInt32Array:
	var home: int = _spaces[holder]["home"]
	var gates: PackedInt32Array = []
	for room: int in _spaces[holder]["claimed"]:
		if _owner[room] != holder:
			continue
		var joins: bool = false
		for e: int in range(_out_start[room], _out_start[room + 1]):
			if parent_holds(home, _out_to[e]):
				joins = true
				break
		if not joins:
			for k: int in range(_in_start[room], _in_start[room + 1]):
				if parent_holds(home, _out_from[_in_exit[k]]):
					joins = true
					break
		if joins:
			gates.append(room)
	return gates

## Whether a room is held by a space's parent: the world, or the space `home`, or a space found in
## it.
func parent_holds(home: int, room: int) -> bool:
	var owner: int = _owner[room]
	if owner == home:
		return true
	return owner >= 0 and int(_spaces[owner]["home"]) == home and not _spaces[owner]["rule"] in ["displaced", "special"]

func frame_label(holder: int) -> String:
	return "its frame" if holder < 0 else "patch %s" % most_common_name(_spaces[holder]["claimed"])

# --- Anchors -------------------------------------------------------------------------------------

## Each space's front room: the room of its parent it is entered from, the side of that room it lies
## on, and the room of its own it leads to, scored as the survey scored them. A special part has
## none: it is hidden.
func choose_fronts() -> void:
	var own: Dictionary[int, PackedInt32Array] = {}
	for i: int in range(_ids.size()):
		if _owner[i] >= 0:
			if not own.has(_owner[i]):
				own[_owner[i]] = PackedInt32Array()
			own[_owner[i]].append(i)
	for index: int in range(_spaces.size()):
		var record: Dictionary = _spaces[index]
		record["own"] = own.get(index, PackedInt32Array())
		if (record["own"] as PackedInt32Array).is_empty():
			record["dead"] = true
	for index: int in range(_spaces.size()):
		var record: Dictionary = _spaces[index]
		if bool(record.get("dead", false)) or record["rule"] == "special":
			continue
		front_space(index, false)
	# No space may be entered from inside itself: one whose parents lead round in a circle is
	# anchored in its own home frame only.
	for index: int in range(_spaces.size()):
		var seen: Dictionary[int, bool] = {index: true}
		var up: int = int(_spaces[index].get("parent", -1))
		var steps: int = 0
		while up >= 0 and steps < 64:
			if seen.has(up):
				(_spaces[index]["notes"] as Array).append("its front room led round in a circle; it is entered from its home frame")
				front_space(index, true)
				break
			seen[up] = true
			up = int(_spaces[up].get("parent", -1))
			steps += 1

## Scores every pair of an outside room and an own room joined by an exit, and keeps the best.
## With `home_only` only a room the home frame holds itself may be the front room.
func front_space(index: int, home_only: bool) -> void:
	var record: Dictionary = _spaces[index]
	var home: int = record["home"]
	var rule: String = record["rule"]
	var mine: Dictionary[int, bool] = {}
	for room: int in record["own"]:
		mine[room] = true
	# Every crossing, as [front room, member] -> {"in": exits from the front room, "out": exits back}.
	var pairs: Dictionary[Vector2i, Array] = {}
	var crossings: int = 0
	var others: Dictionary[int, int] = {}
	for room: int in record["own"]:
		for e: int in range(_out_start[room], _out_start[room + 1]):
			var t: int = _out_to[e]
			if mine.has(t):
				continue
			crossings += 1
			note_other(others, home, _owner[t], index)
			if allowed_front(home, t, index, home_only):
				add_pair(pairs, Vector2i(t, room), false, e)
		for k: int in range(_in_start[room], _in_start[room + 1]):
			var e: int = _in_exit[k]
			var s: int = _out_from[e]
			if mine.has(s):
				continue
			crossings += 1
			note_other(others, home, _owner[s], index)
			if allowed_front(home, s, index, home_only):
				add_pair(pairs, Vector2i(s, room), true, e)
	record["crossings"] = crossings
	record["other_links"] = others
	var ends: Dictionary[int, int] = {}
	for pair: Vector2i in pairs:
		ends[pair.x] = ends.get(pair.x, 0) + 1
	var best_score: float = -INF
	var best: Vector2i = Vector2i(-1, -1)
	for pair: Vector2i in pairs:
		var ways: Array = pairs[pair]
		var ins: Array = ways[0]
		var outs: Array = ways[1]
		var horizontal: bool = false
		var any_way: bool = false
		var bits: int = 0
		for e: int in ins + outs:
			if _out_dir[e] <= SOUTH:
				horizontal = true
			if _out_dir[e] <= DOWN:
				any_way = true
			bits |= _out_flags[e]
		if not any_way:
			continue
		var front_index: int = pair.x
		var member: int = pair.y
		var score: float = 0.0
		if _owner[front_index] == home:
			score += settings.front_home
		if not ins.is_empty() and not outs.is_empty():
			score += settings.front_both_ways
		if horizontal:
			score += settings.front_horizontal
		if bits & F_ODD:
			score += settings.front_odd
		if bits & F_DOOR:
			score += settings.front_door
		if bits & F_ROAD:
			score += settings.front_road
		if bits & F_MULTI:
			score += settings.front_multi
		var built: bool = rule in ["house", "tower", "cave", "keep", "compact"]
		if built and sky(front_index) == SKY_OPEN:
			score += settings.front_open_built
		if _re["front"].search(name_words(front_index)) != null or _re["front"].search(name_words(member)) != null:
			score += settings.front_word
		score += settings.front_ends * ends[front_index]
		if built:
			score += settings.front_far * maxi(0, manhattan(front_index, member) - 1)
		# A place drawn in pieces and merged keeps the way in of its largest piece; the ways into the
		# others are side entrances.
		if int(record.get("merged_parts", 0)) > 1 and not _piece.is_empty() and _piece[member] == int(record["frame"]):
			score += settings.front_merged
		# S-18: one place found in pieces keeps the way in its largest piece had, and so its id.
		if record.has("kept_front") and pair == record["kept_front"]:
			score += settings.front_merged
		# Ties to the lower rooms, as the survey broke them.
		if score > best_score + 0.0001 or (absf(score - best_score) <= 0.0001
				and (front_index < best.x or (front_index == best.x and member < best.y))):
			best_score = score
			best = pair
	if best.x < 0:
		record.erase("front_room")
		record["parent"] = home
		(record["notes"] as Array).append("no way joins it to its parent")
		return
	var ways: Array = pairs[best]
	var side: int = -1
	var crossing_exit: int = -1
	for e: int in ways[0]:
		if _out_dir[e] <= SOUTH:
			side = _out_dir[e]
			crossing_exit = e
			break
	if side < 0:
		for e: int in ways[1]:
			if _out_dir[e] <= SOUTH:
				side = OPPOSITE[_out_dir[e]]
				crossing_exit = e
				break
	if side < 0:
		for e: int in ways[0]:
			if _out_dir[e] <= DOWN:
				side = _out_dir[e]
				crossing_exit = e
				break
	if side < 0:
		for e: int in ways[1]:
			if _out_dir[e] <= DOWN:
				side = OPPOSITE[_out_dir[e]]
				crossing_exit = e
				break
	record["front_room"] = best.x
	record["front_to"] = best.y
	record["front_side"] = side
	record["crossing_exit"] = crossing_exit
	record["two_way"] = not (ways[0] as Array).is_empty() and not (ways[1] as Array).is_empty()
	record["parent"] = _owner[best.x]
	if _owner[best.x] != home:
		(record["notes"] as Array).append("entered from a %s found in its parent" % _spaces[_owner[best.x]]["rule"])
	if ends.size() > 1:
		var low := Vector2i(1 << 30, 1 << 30)
		var high := -low
		for room: int in ends:
			low = low.min(Vector2i(_x[room], _y[room]))
			high = high.max(Vector2i(_x[room], _y[room]))
		var spread: Vector2i = high - low + Vector2i.ONE
		if maxi(spread.x, spread.y) > 3:
			(record["notes"] as Array).append("its ends in the parent are scattered over %dx%d cells (%s): a hand may choose the front room" % [
				spread.x, spread.y, counted(ends.size(), "room")])

func allowed_front(home: int, room: int, index: int, home_only: bool) -> bool:
	var owner: int = _owner[room]
	if owner == index:
		return false
	if owner == home:
		return true
	if home_only or owner < 0:
		return false
	var other: Dictionary = _spaces[owner]
	return int(other["home"]) == home and not other["rule"] in ["displaced", "special"] and not bool(other.get("dead", false))

## Files an exit under the pair of rooms it joins: `inward` from the front room into the space, first,
## or out of it back to the front room, second.
func add_pair(pairs: Dictionary[Vector2i, Array], pair: Vector2i, inward: bool, e: int) -> void:
	if not pairs.has(pair):
		pairs[pair] = [[], []]
	var ways: Array = pairs[pair]
	(ways[0 if inward else 1] as Array).append(e)

func note_other(others: Dictionary[int, int], home: int, owner: int, index: int) -> void:
	if owner == home or owner == index:
		return
	if owner >= 0 and int(_spaces[owner]["home"]) == home and not _spaces[owner]["rule"] in ["displaced", "special"]:
		return
	others[owner] = others.get(owner, 0) + 1

# --- Names, kinds and flags ----------------------------------------------------------------------

func describe_all() -> void:
	for index: int in range(_spaces.size()):
		var record: Dictionary = _spaces[index]
		if not bool(record.get("dead", false)):
			name_space(record)
			kind_of(record)
	# Flags name other spaces, so every space has its name first.
	for index: int in range(_spaces.size()):
		if not bool(_spaces[index].get("dead", false)):
			flag(index)

## What a space is called: its area where most of its rooms carry one tag and it is not simply the
## country it stands in, then a gate's name ("Gates of Tharbad"), then its entrance room's name for a
## house or where its names are all different, and otherwise its most common room name.
func name_space(record: Dictionary) -> void:
	var rooms: PackedInt32Array = record["own"]
	var areas: Dictionary[String, int] = {}
	var tagged: int = 0
	for room: int in rooms:
		if not _area[room].is_empty():
			areas[_area[room]] = areas.get(_area[room], 0) + 1
			tagged += 1
	var front_index: int = int(record.get("front_room", -1))
	var entrance: int = int(record.get("front_to", -1))
	var parent_area: String = _area[front_index] if front_index >= 0 else ""
	var name: String = ""
	var by: String = ""
	if not areas.is_empty() and tagged >= settings.name_tagged * rooms.size() and (tagged >= 10 or tagged >= 0.5 * rooms.size()):
		var ranked: Array = ranked_keys(areas)
		var top: String = ranked[0]
		var most: int = areas[top]
		if most >= settings.name_top * tagged and (top != parent_area or rooms.size() >= settings.name_own_area_rooms):
			name = area_title(top)
			by = "its area"
		elif ranked.size() >= 2 and most + areas[ranked[1]] >= settings.name_pair * tagged and areas[ranked[1]] >= settings.name_second * tagged:
			name = "%s and %s" % [area_title(top), ranked[1]]
			by = "its areas"
	if name.is_empty() and record["rule"] in ["displaced", "special", "compact"] and front_index >= 0:
		for room: int in [entrance, front_index]:
			var found: RegExMatch = _re["proper"].search(_name[room])
			if found != null:
				name = found.get_string(1)
				by = "a gate's name"
				break
	if name.is_empty():
		var names: Dictionary[String, int] = {}
		for room: int in rooms:
			if not _name[room].is_empty():
				names[_name[room]] = names.get(_name[room], 0) + 1
		var top_count: int = 0
		for key: String in names:
			top_count = maxi(top_count, names[key])
		if (top_count <= 1 or record["rule"] == "house") and entrance >= 0 and not _name[entrance].is_empty():
			name = _name[entrance]
			by = "its entrance"
		else:
			name = most_common_name(rooms)
			by = "its most common room name"
	record["name"] = name
	record["name_by"] = by

static func area_title(area: String) -> String:
	return area.substr(0, 1).to_upper() + area.substr(1) if area.begins_with("the ") else area

## The kind of place a space is (KINDS), from the words of its entrance, its front room, the door
## between them and its rooms, with the rules' own say: a tower rule's space is likelier a tower, a
## cave's a cave, a town's a gate. Entered by a way up or down, it is a stair or a shaft, whatever
## the place below or above; a gate in rock is a cave mouth; a tower of evil rooms or with dark
## words is a dark tower.
func kind_of(record: Dictionary) -> void:
	var rooms: PackedInt32Array = record["own"]
	var count: int = maxi(1, rooms.size())
	var front_index: int = int(record.get("front_room", -1))
	var entrance: int = int(record.get("front_to", -1))
	var crossing_exit: int = int(record.get("crossing_exit", -1))
	var entrance_kinds: int = kinds_in(name_words(entrance)) if entrance >= 0 else 0
	# The space's own name, an area's often ("the Barrow-downs"), says what it is as an entrance does.
	var own_kinds: int = kinds_in(normalize(str(record.get("name", ""))))
	var front_kinds: int = kinds_in(name_words(front_index)) if front_index >= 0 else 0
	var front_said_kinds: int = kinds_in(text_of(front_index)) if front_index >= 0 else 0
	var door_kinds: int = kinds_in(normalize(_out_door[crossing_exit])) if crossing_exit >= 0 else 0
	var skies: Array[int] = [0, 0, 0, 0]
	var cellars: int = 0
	var evil: int = 0
	var streets: int = 0
	var named: PackedInt32Array = []
	var said: PackedInt32Array = []
	named.resize(settings.kinds.size())
	said.resize(settings.kinds.size())
	# The words of a large place are read from a sample of its rooms: they only weigh as a share.
	var stride: int = maxi(1, rooms.size() / settings.space_text_sample)
	var read: int = 0
	for n: int in range(rooms.size()):
		var room: int = rooms[n]
		skies[sky(room)] += 1
		# A cellar: a room a layer states under the ground AND a room of its building (a place reading's line for a cellar
		# the text names). It is under rock for the light and the walls, and a room of the house for what the place is: a
		# house whose rooms are mostly cellar is still a house from outside (the user's cellars, 2026-10-08; three such
		# houses and a keep were drawn as caves).
		if sky(room) == SKY_ROCK and stated(room, "building") == "true":
			cellars += 1
		if _terrain[room] == "CITY" or _terrain[room] == "ROAD":
			streets += 1
		var fields: Dictionary = _rooms[_ids[room]]["fields"]
		if fields.has("align") and str(fields["align"][0]) == "EVIL":
			evil += 1
		var in_name: int = kinds_in(name_words(room))
		var in_text: int = kinds_in(text_of(room)) if n % stride == 0 else 0
		if n % stride == 0:
			read += 1
		for k: int in range(settings.kinds.size()):
			if in_name & (1 << k):
				named[k] += 1
			if in_text & (1 << k):
				said[k] += 1
	var scores: Dictionary[String, float] = {}
	for k: int in range(settings.kinds.size()):
		var bit: int = 1 << k
		var score: float = 0.0
		if entrance_kinds & bit:
			score += settings.kind_entrance
		if own_kinds & bit:
			score += settings.kind_own
		if front_kinds & bit:
			score += settings.kind_front
		if door_kinds & bit:
			score += settings.kind_door
		score += settings.kind_name_share * named[k] / count + settings.kind_text_share * said[k] / maxi(1, read)
		if front_said_kinds & bit:
			score += settings.kind_said
		if score > 0.0:
			scores[str(settings.kinds[k][0])] = snappedf(score, 0.01)
	var rules: Array = record["rules"]
	if "tower" in rules:
		scores["tower"] = scores.get("tower", 0.0) + settings.kind_rule_tower
	var under: bool = (skies[SKY_ROCK] - cellars) * 2 > rooms.size()
	if "cave" in rules or under:
		scores["cave"] = scores.get("cave", 0.0) + settings.kind_rule_cave
	if "house" in rules:
		scores["house"] = scores.get("house", 0.0) + settings.kind_rule_house
	if "keep" in rules:
		scores["keep"] = scores.get("keep", 0.0) + settings.kind_rule_keep
	var levels: Dictionary[int, int] = stacked_levels(record)
	var widest: int = 0
	for level: int in levels:
		widest = maxi(widest, levels[level])
	if levels.size() >= 3 and widest <= 2:
		scores["tower"] = scores.get("tower", 0.0) + 1.5
	# A large open place drawn elsewhere: a town, with its streets and houses, or else open country.
	var town: bool = streets + skies[SKY_ROOFED] >= settings.town_share * rooms.size()
	var open_place: bool = record["rule"] in ["displaced", "special", "compact"] and rooms.size() >= 12 and skies[SKY_OPEN] * 2 > rooms.size()
	if open_place:
		scores["gate" if town else "path"] = scores.get("gate" if town else "path", 0.0) + 1.5
	var vertical: bool = crossing_exit >= 0 and (_out_dir[crossing_exit] == UP or _out_dir[crossing_exit] == DOWN)
	if vertical:
		if scores.get("stair", 0.0) >= scores.get("shaft", 0.0):
			scores["stair"] = scores.get("stair", 0.0) + 2.0
		else:
			scores["shaft"] = scores.get("shaft", 0.0) + 2.0
	if crossing_exit >= 0 and (_out_flags[crossing_exit] & F_DOOR) and skies[SKY_ROOFED] >= 0.6 * rooms.size() \
			and rooms.size() > settings.house_max_rooms:
		scores["door"] = scores.get("door", 0.0) + 2.5
	var kind: String = ""
	var best: float = -INF
	var order: Array[String] = []
	for entry: Array in settings.kinds:
		order.append(str(entry[0]))
	order.append("door")
	order.append("path")
	# A stair or a shaft is the head of a way up or down: only a space entered by one is drawn as it, whatever the words of a place entered
	# across say (a hobbit hole, a roasting pit, a descending corridor), which is then what else its words and rooms say it is.
	for candidate: String in order:
		if candidate in ["stair", "shaft"] and not vertical:
			continue
		if scores.has(candidate) and scores[candidate] > best + 0.0001:
			best = scores[candidate]
			kind = candidate
	if kind.is_empty():
		kind = "cave" if skies[SKY_ROCK] > cellars else ("house" if skies[SKY_ROOFED] + cellars > 0 else ("gate" if town else "path"))
	if kind in ["gate", "keep"] and under:
		kind = "cave"
	if kind in ["house", "hut", "inn"] and under and rooms.size() > settings.house_max_rooms:
		kind = "cave"
	if kind == "tower" and (evil * 3 >= rooms.size() or scores.get("dark tower", 0.0) > 0.0):
		kind = "dark tower"
	if kind == "dark tower" and scores.get("tower", 0.0) + scores.get("dark tower", 0.0) < 2.0:
		kind = "tower"
	record["kind"] = kind
	record["scores"] = scores
	var way: String = ""
	if vertical:
		way = "up" if int(record["front_side"]) == UP else "down"
	record["front_stair"] = way
	# Entered by a way up or down, the model is the head of that way: a stair where the words say stairs, else a shaft (a cave up out of water aside).
	var icon: String = str(KIND_ICON.get(kind, "house"))
	if vertical:
		icon = "stair" if kind == "stair" or scores.get("stair", 0.0) >= scores.get("shaft", 0.0) else "shaft"
		if way == "up" and (kind == "cave" or under) and record.has("front_room") and _terrain[int(record["front_room"])] in Vocab.terrain("water") and scores.get("stair", 0.0) <= 2.0:
			icon = "cave"   # FIX.636 (ADR 0043, as FIX.635): a cave up out of a river is a mouth in the bank's rock; a stair or shaft head stood in the water (12721). Words naming a stair (score over the way's own 2) keep it
	# A town or a village is drawn as one (TownModel), not as its gate: a large open place of streets and
	# houses (`open_place` and `town` above), or one whose name says village or town, unless its name
	# makes it a camp, a fort or a hold. The gate stays for gates, keeps and the small places behind them.
	if kind == "gate" and not vertical:
		icon = settlement_icon(str(record["name"]), rooms.size(), open_place and town, settings)
	# FIX.64b: a space drawn as its door (a temple's, a barrow's, the door its rooms are entered by) whose rooms are a
	# building is drawn as one: most of its rooms roofed, and a temple by its words or a name (the space's, its
	# entrance's, a room's) saying a house, a hall, a temple, a condo (RuleSettings.building_look_names).
	if icon == "door":
		var named_building: bool = kind == "temple"
		var look_words: RegEx = settings.regex("building_look_names")
		named_building = named_building or look_words.search(normalize(str(record.get("name", "")))) != null
		for room: int in [entrance] + Array(rooms):
			if named_building:
				break
			named_building = room >= 0 and look_words.search(name_words(room)) != null
		icon = building_icon(kind, skies[SKY_ROOFED], rooms.size(), levels.size(), named_building)
		if icon != "door":
			record["look"] = "building"
	record["icon"] = icon
	record["dark"] = evil * 3 >= rooms.size() or "dark" in str(record["name"]).to_lower() or "black" in str(record["name"]).to_lower()
	record["skies"] = {"open": skies[SKY_OPEN], "roofed": skies[SKY_ROOFED], "underground": skies[SKY_ROCK]}

## FIX.64b: what a space the kinds draw as its door is drawn as: a building's look where its rooms are one (more than
## half of its `rooms` roofed and `named` a building), a tower with three `storeys` or more and a house below that; the
## door where they are not, and always for a barrow (a crypt, a tomb, a burial mound): a doorway into the ground.
static func building_icon(kind: String, roofed: int, rooms: int, storeys: int, named: bool) -> String:
	if kind == "barrow" or not named or roofed * 2 <= rooms:
		return "door"
	return "tower" if storeys >= 3 else "house"

## How many rooms stand on each level of a space once its storeys are stacked, worked out from its
## entrance along its ways, as MapLayout.lay_out stacks them (without its fallbacks).
func stacked_levels(record: Dictionary) -> Dictionary[int, int]:
	var rooms: PackedInt32Array = record["own"]
	var mine: Dictionary[int, bool] = {}
	for room: int in rooms:
		mine[room] = true
	var level: Dictionary[int, int] = {}
	var counts: Dictionary[int, int] = {}
	for start: int in [int(record.get("front_to", rooms[0] if not rooms.is_empty() else -1))] + Array(rooms):
		if start < 0 or level.has(start) or not mine.has(start):
			continue
		level[start] = _z[start]
		var queue: PackedInt32Array = [start]
		var head: int = 0
		while head < queue.size():
			var u: int = queue[head]
			head += 1
			for e: int in range(_out_start[u], _out_start[u + 1]):
				var t: int = _out_to[e]
				if not mine.has(t) or level.has(t) or _out_dir[e] > DOWN:
					continue
				level[t] = level[u] + (1 if _out_dir[e] == UP else (-1 if _out_dir[e] == DOWN else 0))
				queue.append(t)
	for room: int in level:
		counts[level[room]] = counts.get(level[room], 0) + 1
	return counts

## What a hand may want to look at: a place drawn in two pieces the rules left as two, a small
## patch, a lone room, a road drawn elsewhere, a cave that is part of a city or the cellar of a
## house.
func flag(index: int) -> void:
	var record: Dictionary = _spaces[index]
	var rooms: PackedInt32Array = record["own"]
	var flags: Array = record["flags"]
	if record["rule"] == "displaced":
		var others: Dictionary = record.get("other_links", {})
		var home_links: int = int(record.get("crossings", 0))
		for other: int in others:
			home_links -= int(others[other])
		var ranked: Array = ranked_keys(others)
		for other: Variant in ranked.slice(0, 2):
			var n: int = int(others[other])
			if int(other) >= 0 and _spaces[int(other)]["rule"] == "displaced" and n >= 2 and n * 2 >= home_links:
				flags.append({"kind": "split place", "reason": "joined to %s by %s against %d to its own parent; left as two spaces: %s" % [
					str(_spaces[int(other)].get("name", "another patch")), counted(n, "way"), home_links,
					"one is nested in the other" if int(_spaces[int(other)].get("parent", -9)) == index or int(record.get("parent", -9)) == int(other)
					else "they are different places or not siblings"]})
		if rooms.size() == 1:
			flags.append({"kind": "single room", "reason": "one room drawn away from where it stands: drawn beside its front room where there is room"})
		elif rooms.size() <= 4 and flags.is_empty():
			flags.append({"kind": "small patch", "reason": "%s: a road link or a little place of its own" % counted(rooms.size(), "room")})
	if record["rule"] == "cave":
		var claim: Dictionary = record.get("claim", {})
		if int(claim.get("city_links", 0)) > 0:
			flags.append({"kind": "opens into a building", "reason": "opens onto %s of a town or a building (CITY or INDOORS): a cellar or the back of a house rather than a cave of its own" % [
				counted(int(claim.get("city_links", 0)), "room")]})
	if record["rule"] == "tower" and int((record.get("claim", {}) as Dictionary).get("conflicts", 0)) > 0:
		flags.append({"kind": "storeys disagree", "reason": "its ways up or down disagree about which storey is which (%s)" % counted(int(record["claim"]["conflicts"]), "way")})

# --- What is handed on ---------------------------------------------------------------------------

## Every space found, as an entry in the shape of a found space of schema 4 (FEAT.83 step 4, DESIGN 2.1 and 2.4; the
## layout reads it back through SpaceSchema.read_front() until step 5): its name (one made up where the rules find none,
## "a cave in the Misty Mountains #12"), `family`, `members`, `front`, the way the front room choice settled on ("<outside
## room> <direction>"; none for a space entered from nowhere), `frame`, its numbers seeded from the room that way leads
## into (or the room it is shown from), and `into` only where the map would give another room inside. No Portal set: the
## layout derives the Portals from the members. Keyed by an id minted from the name (SpaceIds.mint()), the spaces
## taken in the order of their sorted member keys so that suffixes and made-up numbers come out the same on every run;
## the matcher (FoundLayer.match_ids()) gives a space found.json holds its stored id by its members. No id is minted over
## one of the overlay's own spaces (hand_own_ids()).
func emit() -> void:
	var order: Array[int] = []
	for index: int in range(_spaces.size()):
		if not bool(_spaces[index].get("dead", false)):
			order.append(index)
	# Outermost first: the order the entries are handed on in (from_found() keeps it too).
	order.sort_custom(func(a: int, b: int) -> bool:
		var depth_a: int = depth_of(a)
		var depth_b: int = depth_of(b)
		return depth_a < depth_b or (depth_a == depth_b and (_spaces[a]["own"] as PackedInt32Array)[0] < (_spaces[b]["own"] as PackedInt32Array)[0]))
	var members_of: Dictionary[int, Array] = {}
	var sorted_keys: Dictionary[int, Array] = {}
	for index: int in order:
		var record: Dictionary = _spaces[index]
		var members: Array[String] = []
		var claimed: PackedInt32Array = record["claimed"] if record["rule"] in ["displaced", "special"] else record["own"]
		for room: int in claimed:
			if record["rule"] in ["displaced", "special"] or _owner[room] == index:
				members.append(_ids[room])
		members_of[index] = members
		var said: Array = []
		for room: String in members:
			said.append(key_of(_index[room]))
		said.sort()
		sorted_keys[index] = said
	var minting: Array[int] = order.duplicate()
	minting.sort_custom(func(a: int, b: int) -> bool:
		var left: Array = sorted_keys[a]
		var right: Array = sorted_keys[b]
		for n: int in range(mini(left.size(), right.size())):
			if left[n] != right[n]:
				return str(left[n]) < str(right[n])
		return left.size() < right.size() if left.size() != right.size() else a < b)
	var keys: Dictionary[int, StringName] = {}
	var names: Dictionary[int, String] = {}
	var taken: Dictionary = _own_ids.duplicate()
	var numbers: Dictionary = {}
	for index: int in minting:
		var record: Dictionary = _spaces[index]
		var name: String = str(record["name"]).strip_edges()
		if name.is_empty():
			var family: String = str(PREFIX[record["rule"]])
			var zone: String = zone_of(members_of[index])
			numbers["%s|%s" % [family, zone]] = int(numbers.get("%s|%s" % [family, zone], 0)) + 1
			name = SpaceIds.made_up_name(family, zone, int(numbers["%s|%s" % [family, zone]]))
		names[index] = name
		var id: String = SpaceIds.mint(name, taken)
		taken[id] = true
		keys[index] = StringName(id)
	var counts: Dictionary[String, int] = {}
	var targets: Callable = func(room: String, direction: String) -> Array:
		var result: Array = []
		var exit: Dictionary = (_rooms[room]["exits"] as Dictionary).get(direction, {}) if _rooms.has(room) else {}
		if not (exit.get("flags", []) as Array).has("EXIT"):
			return result
		for target: Variant in exit["outgoing"]:
			if _rooms.has(str(target)):
				result.append(str(target))
		return result
	var cell_of: Callable = func(room: String) -> Variant:
		return Vector3i(_x[_index[room]], _y[_index[room]], _z[_index[room]]) if _index.has(room) else null
	for index: int in order:
		var record: Dictionary = _spaces[index]
		var prefix: String = str(PREFIX[record["rule"]])
		var own: Array[String] = []
		var own_names: Array[String] = []
		for room: int in record["own"]:
			own.append(_ids[room])
			own_names.append(_name[room])
		# What kind of space it is, stored with it (FEAT.83): read from here on by `family`, never from the id. A house's own words may
		# make it a den, a grave's cave, a perch or a patch (FoundFamily, FIX.664): `family_read` is what they said, which the matcher
		# reads too (FoundLayer.same_family()), so the place keeps its id.
		var said: Dictionary = FoundFamily.read(names[index], own_names)
		var entry := {"name": names[index], "family": FoundFamily.refine(prefix, str(said.get("family", ""))),
			"family_read": str(said.get("family", "")), "family_by": str(said.get("by", "")), "rule": record["rule"], "rules": record["rules"], "members": members_of[index],
			"open": record["rule"] == "perch",
			"own": own, "origin": "rule", "kind": record["kind"], "icon": record["icon"],
			"dark": record["dark"], "flags": record["flags"], "notes": record["notes"], "name_by": record["name_by"],
			"scores": record["scores"], "skies": record["skies"], "depth": depth_of(index)}
		if record.has("front_room"):
			var side: int = int(record["front_side"])
			SpaceIds.put_front(entry, _ids[int(record["front_room"])], DIRECTIONS[side] if side >= 0 and side <= DOWN else "",
				_ids[int(record["front_to"])], targets, cell_of)
		elif not own.is_empty():
			# With no way in, the room it is shown from when a body turns up in it is its own lowest,
			# never one a space nested in it holds.
			SpaceIds.put_front(entry, "", "", own[0], targets, cell_of)
		entry["evidence"] = evidence(index)
		entries[keys[index]] = entry
		var label: String = "%s %s" % [record["rule"], "hidden" if not record.has("front_room") else record["icon"]]
		counts[label] = counts.get(label, 0) + 1
	for index: int in order:
		var up: int = int(_spaces[index].get("parent", -1))
		entries[keys[index]]["parent_id"] = keys.get(up, &"")
	census["found"] = counts
	census["spaces"] = entries.size()

## The area most of `rooms` (map ids) are in, as a title ("the Misty Mountains"; ties to the first by name), "" for none:
## the zone a made-up name says.
func zone_of(rooms: Array) -> String:
	var tally: Dictionary = {}
	for room: Variant in rooms:
		var area: String = _area[_index[str(room)]] if _index.has(str(room)) else ""
		if not area.is_empty():
			tally[area] = int(tally.get(area, 0)) + 1
	var best: String = ""
	var areas: Array = tally.keys()
	areas.sort()
	for area: Variant in areas:
		if best.is_empty() or int(tally[area]) > int(tally[best]):
			best = str(area)
	return area_title(best) if not best.is_empty() else ""

func depth_of(index: int) -> int:
	var depth: int = 0
	var up: int = index
	while up >= 0 and depth < 64:
		up = int(_spaces[up].get("parent", -1))
		depth += 1
	return depth

## The overlay's key for a room: its MUME id where it has one, else its map id.
func key_of(i: int) -> String:
	return RoomKey.memory(str(_rooms[_ids[i]].get("server_id", "")), _ids[i])

## Why a space exists, in words: the numbers that met its rule, and what else had a say.
func evidence(index: int) -> String:
	var record: Dictionary = _spaces[index]
	var rooms: PackedInt32Array = record["own"]
	var claim: Dictionary = record.get("claim", {})
	var said: String = ""
	match str(record["rule"]):
		"special":
			said = "%s no exit joins to the main world" % counted(rooms.size(), "room")
		"displaced":
			var length: int = 0
			if int(record.get("crossing_exit", -1)) >= 0:
				var e: int = record["crossing_exit"]
				length = manhattan(_out_from[e], _out_to[e])
			said = "%s joined to %s only by exits of %d cells or more (|dx|+|dy|+|dz|); the main crossing is %d cells long" % [
				counted(rooms.size(), "room"), "the world" if int(record.get("parent", -1)) < 0 else str(_spaces[int(record["parent"])].get("name", "its parent")),
				settings.space_cut, length]
			if int(record.get("merged_parts", 0)) > 1:
				said += "; one place drawn in %d pieces, merged" % int(record["merged_parts"])
		"tower":
			var hint: Dictionary = claim.get("hint", {})
			var hints: PackedStringArray = []
			for key: String in hint:
				if not (hint[key] as PackedStringArray).is_empty():
					hints.append("%s %s" % [key, ", ".join(hint[key])])
			said = "%d storeys, at most %s a storey, %d rooms; hint: %s" % [int(claim.get("storeys", 0)), counted(int(claim.get("widest", 0)), "room"),
				rooms.size(), "; ".join(hints)]
			if not str(claim.get("note", "")).is_empty():
				said += "; " + str(claim["note"])
		"keep":
			said = "a roofed group of %d rooms with %s up or down inside it: more storeys than a house" % [rooms.size(), counted(int(claim.get("inner", 0)), "way")]
		"house":
			said = "a building of %s on a street (MapBuildings), %s up or down inside it" % [counted(int(claim.get("core", rooms.size())), "roofed room"),
				counted(int(claim.get("inner", 0)), "way")]
			if int(claim.get("roofs", 0)) > 0:
				said += ", %s" % counted(int(claim["roofs"]), "roof room")
			if int(claim.get("cellars", 0)) > 0:
				said += ", %s" % counted(int(claim["cellars"]), "rock cellar room")
		"cave":
			said = "%s under rock with %s to open sky" % [counted(rooms.size(), "room"), counted(int(claim.get("openings", 0)), "opening")]
		"perch":
			said = "%s of open ground on another storey reached only by a way up or down from %s, drawn over another room: squeezed into its foot's cell with it and walked in place" % [
				counted(int(claim.get("perch", 1)), "room"), _name[int(claim.get("foot", rooms[0]))]]
		"compact":
			var terrain: Dictionary = claim.get("terrain", {})
			var parts: PackedStringArray = []
			for key: Variant in ranked_keys(terrain).slice(0, 3):
				parts.append("%s %d" % [key, int(terrain[key])])
			said = "%s built or dug (%s) joined to each other in the world, %d of them left by the other rules: a compact place, drawn apart and level rather than on the land's heights" % [
				counted((claim.get("rooms", PackedInt32Array()) as PackedInt32Array).size(), "room"), ", ".join(parts), int(claim.get("free", rooms.size()))]
		"enclosed":
			said = "%s the world reaches only through %s%s: %s; a locked-down place, drawn apart as an instance" % [
				counted((claim.get("rooms", PackedInt32Array()) as PackedInt32Array).size(), "room"), counted(int(claim.get("doors", 0)), "door"),
				", one of them hidden" if bool(claim.get("hidden", false)) else "", str(claim.get("reason", ""))]
	if int(claim.get("kept_out", 0)) > 0:
		said += "; %s joining its frame to its parent left with the frame" % counted(int(claim["kept_out"]), "room")
	for rule: Variant in (record["rules"] as Array).slice(1):
		said += "; also a %s by its own rule" % rule
	var way: String = str(record.get("front_stair", ""))
	said += "; drawn as a %s (%s)%s" % [str(record["kind"]), record["name_by"], "; entered by a way %s" % way if not way.is_empty() else ""]
	if str(record.get("look", "")) == "building":
		said += "; its roofed rooms a building, the model of a %s rather than its door" % str(record["icon"])
	return said
