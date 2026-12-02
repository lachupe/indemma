class_name DiscoveryPolicy
extends RefCounted

# What the profile's character has discovered of the map, as everything that draws the map sees it
# while Discovery mode is on (Map > Discovery mode; docs/current/hud-and-input.md, "Discovery mode").
#
# The catalogue keeps the whole map, whatever this says: MMapper's positions are matched against all
# of it, and a step through a secret door is still walked as one. This only answers what may be shown:
#
#   mapped(id)        the room has been entered: every map, the search, the menus and the room panel
#   drawn(id)         mapped, or seen right now from the character's eyes (look()): built in detail,
#                     never put on a map and never saved
#   exits(map, id)    the room's exits without the secret ones not found yet, which are walls
#   space_drawn()     a local space's model, its ground and its tile: once its way in is known
#
# With the mode off every answer is the whole map. Nothing is forgotten either way: the knowledge
# keeps growing under the same evidence rules (map_explorer.gd, note_live_visit()), and turning the
# mode on again shows exactly what was discovered, with or without it.

var enabled: bool = false
## The secret exits found changed: one learnt (learn(), `id` and `direction`), or all read again (configure(), both "").
## WayObject follows it, so a secret's cover goes the moment it is found, without the room built again (FIX.794).
signal secrets_changed(id: String, direction: String)

## Whether the room panel and the exits list name a hidden door only once the character has found it
## (exit_said()) while the mode is on; with it off every exit is named. The profile's "Secrets in room info early" off
## (DiscoveryOptions, Settings > Discovery).
var found_doors_only: bool = false
## Grows when what the maps may show changes: a room discovered, a secret found, the mode switched,
## another profile's knowledge read. The distant map, the minimap, the exit lines and the land's mask
## follow it. It stands still while the mode is off, so that nothing is rebuilt for a room entered then.
var map_revision: int = 0
## Grows when the rooms seen from the character's eyes change. Only the rooms built in detail and the
## land's mask follow it.
var sight_revision: int = 0
## The rooms entered, by map id: every live visit the profile holds.
var visited: Dictionary[String, bool] = {}
## The rooms seen from the character's eyes that were not entered, by map id (look()).
var seen: Dictionary[String, bool] = {}
## The secret exits found, by map id and direction.
var secrets: Dictionary = {}
## The ways walked live, by map id and direction (ProfileKnowledge.record_exit_used()): where an exit's road signs
## stand in Discovery mode (FEAT.11, signs_shown()).
var used_exits: Dictionary = {}
## Discovery's options that the map's warnings follow (FEAT.9, DiscoveryOptions; the controller's apply_options()
## sets them): "Show deathtraps anyway", death posts at the deadly exits of rooms entered before the deathtrap is
## known (on); "Exit signs before learning", the road signs of an exit before it was used (off).
var deathtraps_anyway: bool = true
var signs_early: bool = false
## What else the warning signs follow (RoomExits.sign_kinds()), Discovery mode or not: whether the character is a troll,
## whom the sun kills (the sun's warning at the way into its reach; the user, 2026-10-29: "only for trolls"), and the
## option "Signs at rooms no portal reaches" (DiscoveryOptions.PORTAL_SIGNS, off). The controller sets both.
var troll: bool = false
var portal_signs: bool = false
## The discoveries since configure(), in order, for the views that follow them one at a time rather than
## all over again: each [the map_revision it made, "visit" or "learn", map id].
var changes: Array[Array] = []
## The map_revision configure() left. A view last brought up to date before it must start over.
var configured_at: int = 0
var _exits: Dictionary = {}

## Both revisions at once, for what follows either. Both only grow, so their sum changes with each.
var revision: int:
	get:
		return map_revision + sight_revision

## Reads everything the profile knows again, and switches the mode on or off. For a map loaded, a
## profile chosen or the mode switched; a room discovered on the way is visit(), which costs nothing.
func configure(map: MapCatalogue, knowledge: Dictionary, on: bool) -> void:
	enabled = on
	visited.clear()
	seen.clear()
	secrets.clear()
	used_exits.clear()
	_exits.clear()
	var records: Dictionary = knowledge.get("rooms", {})
	for key: String in records:
		var record: Dictionary = records[key]
		var id: String = resolve_key(map, key, record)
		if id.is_empty():
			continue
		# Only MUME's own word counts: an offline step (src "offline") is the explorer's guess.
		if str(record.get("src", "")) == "live":
			if not key.begins_with("local:") or str(record.get("fp", "")) == DiscoveryPolicy.fingerprint(map, id):
				visited[id] = true
	var exits_known: Dictionary = knowledge.get("exits", {})
	for key: String in exits_known:
		var exits: Dictionary = exits_known[key]
		var id: String = resolve_key(map, key, TypedRead.dict(records, key))
		if id.is_empty():
			continue
		var found: Dictionary = {}
		var walked: Dictionary = {}
		for direction: String in exits:
			var record: Dictionary = exits[direction]
			if key.begins_with("local:") and str(record.get("fp", "")) != DiscoveryPolicy.fingerprint(map, id):
				continue
			if record.has("found"):
				found[direction] = true
			if record.has("used"):
				walked[direction] = true
		if not found.is_empty():
			secrets[id] = found
		if not walked.is_empty():
			used_exits[id] = walked
	changes.clear()
	map_revision += 1
	configured_at = map_revision
	secrets_changed.emit("", "")

## The map id a knowledge key names in this map, or "" where it names none: "mume:<id>" by MUME's id,
## "local:<id>" by the MUME id a live visit gave it, else by the map's own id.
static func resolve_key(map: MapCatalogue, key: String, record: Dictionary) -> String:
	if RoomKey.kind_of(key) == RoomKey.Kind.SERVER:
		return RoomKey.resolve(map, key)
	var alias: String = str(record.get("mume", ""))
	if not alias.is_empty() and map.server_ids.has(alias):
		return map.server_ids[alias]
	var local: String = RoomKey.profile_id(key)
	return local if map.rooms.has(local) else ""

## A room entered, told as it happens. Whether the maps changed: only while the mode is on, and only
## for a room not entered before.
func visit(id: String) -> bool:
	if visited.has(id):
		return false
	visited[id] = true
	if enabled:
		map_revision += 1
		changes.append([map_revision, "visit", id])
	return enabled

## A secret exit found, told as it happens. Whether the maps changed.
func learn(id: String, direction: String) -> bool:
	var found: Dictionary = secrets.get(id, {})
	if found.has(direction):
		return false
	found[direction] = true
	secrets[id] = found
	_exits.erase(id)
	secrets_changed.emit(id, direction)
	if enabled:
		map_revision += 1
		changes.append([map_revision, "learn", id])
	return enabled

## A way walked live, told as it happens. Whether the room's road signs may change: only while the mode is on, the
## signs wait for the way to be used, and it was not before. The maps' revisions stand: nothing but the signs follows it.
func use(id: String, direction: String) -> bool:
	var walked: Dictionary = used_exits.get(id, {})
	if walked.has(direction):
		return false
	walked[direction] = true
	used_exits[id] = walked
	return enabled and not signs_early

## Whether a deadly exit of room `id` is warned of before its deathtrap is known (FEAT.11, decision 1): with the mode
## off always; with it on, in a room entered while "Show deathtraps anyway" is on.
func deathtrap_warned(id: String) -> bool:
	return not enabled or (deathtraps_anyway and visited.has(id))

## Whether the road signs of room `id`'s exit `direction` may stand (FEAT.11, decision 1): with the mode off always;
## with it on, once that way was used, or at once while "Exit signs before learning" is on.
func signs_shown(id: String, direction: String) -> bool:
	return not enabled or signs_early or TypedRead.dict(used_exits, id).has(direction)

## The discoveries made after `revision`, oldest first; a view brought up to date at `revision` needs
## only these, unless `revision` is older than configured_at, when it must start over.
func changes_since(revision: int) -> Array[Array]:
	var first: int = changes.size()
	while first > 0 and TypedRead.int_val(changes[first - 1][0]) > revision:
		first -= 1
	return changes.slice(first)

func mapped(id: String) -> bool:
	return not enabled or visited.has(id)

func drawn(id: String) -> bool:
	return mapped(id) or seen.has(id)

## Whether the character has found a room's secret exit, with the mode on or off.
func secret_found(id: String, direction: String) -> bool:
	return TypedRead.dict(secrets, id).has(direction)

## Whether the room panel and the exits list may name a room's exit. With the mode off the whole map is
## shown and so is every exit the map knows, hidden doors too, whatever `found_doors_only` says (the user,
## 2026-10-01: "even the full map mode does not show secrets in the room info. And exits."). With the mode
## on, a hidden door the character has not found is left out while `found_doors_only` is on ("keep, but
## only when the player discovered it"), and named with the switch off.
func exit_said(map: MapCatalogue, id: String, direction: String) -> bool:
	if not enabled or not found_doors_only or not map.rooms.has(id):
		return true
	var entry: Dictionary = TypedRead.dict(TypedRead.dict(map.rooms[id], "exits"), direction)
	return not MapPresentation.secret_door(entry) or secret_found(id, direction)

## Whether a room's exit is a secret door the character has not found: a wall, and nothing beyond it.
func secret_unknown(map: MapCatalogue, id: String, direction: String) -> bool:
	if not enabled or not map.rooms.has(id):
		return false
	var entry: Dictionary = TypedRead.dict(TypedRead.dict(map.rooms[id], "exits"), direction)
	return MapPresentation.secret_door(entry) and not TypedRead.dict(secrets, id).has(direction)

## A room's exits as the character knows them: the map's, less the secret doors not found.
func exits(map: MapCatalogue, id: String) -> Dictionary:
	if not enabled:
		return map.rooms[id]["exits"]
	if _exits.has(id):
		return _exits[id]
	var filtered: Dictionary = {}
	for direction: String in map.rooms[id]["exits"]:
		if not secret_unknown(map, id, direction):
			filtered[direction] = map.rooms[id]["exits"][direction]
	_exits[id] = filtered
	return filtered

## The rooms an exit leads to where the character knows the exit: none through a secret not found.
## Whether they were entered is mapped()'s to say.
func known_targets(map: MapCatalogue, id: String, direction: String) -> Array[String]:
	if secret_unknown(map, id, direction):
		return []
	return map.targets(id, direction)

## A conservative portal traversal: straight, adjacent sight lines only, never round corners, across
## local-space transforms, through unknown secrets or through doors not seen open. The camera frustum
## and the walls clip these candidates; nothing here records knowledge. Whether the rooms seen changed.
func look(map: MapCatalogue, body: String, fps: bool, open_door: Callable) -> bool:
	var next: Dictionary[String, bool] = {}
	if enabled and fps and visited.has(body):
		for side: int in range(4):
			var direction: String = MapPresentation.SIDES[side]
			var at: String = body
			for depth: int in range(3):
				var entry: Dictionary = exits(map, at).get(direction, {})
				if not MapPresentation.visible_exit(entry):
					break
				if "DOOR" in entry.get("flags", []) and not TypedRead.flag_of(open_door.call(at, direction)):
					break
				var targets: Array[String] = map.targets(at, direction)
				if targets.size() != 1:
					break
				var target: String = targets[0]
				if not RectIndex.adjacent(map.layout, at, target, side) or map.layout.frame_of(at) != map.layout.frame_of(target):
					break
				if not visited.has(target):
					next[target] = true
				at = target
	if next == seen:
		return false
	seen = next
	sight_revision += 1
	return true

## Whether the character knows the way into a local space from outside, by its main way (MapLayout.front_way(); the
## user's decision B, FEAT.83: a space shows by its front Portal's way alone, as before): the room it is entered from
## has been entered and the way from it is not a secret still to find. A space only a way out of leads to that room
## is known once the character has come out of it, by standing in the room the way comes to.
func way_in_known(map: MapCatalogue, space: StringName) -> bool:
	var front: Dictionary = map.layout.front_way(space)
	var from: String = str(front.get("room", ""))
	if from.is_empty() or not map.rooms.has(from):
		# Entered from nowhere on the map: known once one of its rooms is.
		return TypedRead.arr(map.layout.space(space), "members").any(func(id: String) -> bool: return visited.has(id))
	if not visited.has(from):
		return false
	# A house drawn as a model stands in plain sight of its doorstep; only its door is hidden (FEAT.271, the user's decision 2).
	if SpaceNesting.house_model(map.layout, space):
		return true
	var direction: String = str(front["dir"])
	if direction.is_empty():
		return false
	var to: String = str(front["to"])
	if to in map.targets(from, direction):
		return not secret_unknown(map, from, direction)
	return visited.has(to)

## Whether a local space's model, its ground, its tile on the distant map and its name stand: always
## with the mode off, and once its way in is known with it on (way_in_known()). Its rooms are drawn
## each as it is discovered, whatever this says.
func space_drawn(map: MapCatalogue, space: StringName) -> bool:
	return not enabled or way_in_known(map, space)

## Whether a local space needs a root in the window at all: for its model, ground or tile
## (space_drawn()), or, for a miniature, for any of its rooms discovered or seen.
func space_streamed(map: MapCatalogue, space: StringName) -> bool:
	if space_drawn(map, space):
		return true
	var record: Dictionary = map.layout.space(space)
	if str(record.get("display", "")) != "miniature" or not SpaceEntries.front_stair(record).is_empty():
		return false
	for id: String in record.get("members", []):
		if drawn(id):
			return true
	return false

## Whether the building of the spaces standing in a cell of a frame (SpaceNesting.building_beside()) is drawn: always
## with the mode off; with it on, a space's footprint there only once the space is drawn (space_drawn()) and a hole's
## closed mass only as hole_drawn() says. A room beside an undrawn one walls its side itself (FIX.38: Guild Street in
## Fornost stood open onto the land where a house not found yet has its footprint).
func building_drawn(map: MapCatalogue, frame: StringName, cell: Vector3i) -> bool:
	if not enabled:
		return true
	var layout: MapLayout = map.layout
	if layout.covered(frame, cell):
		for space: StringName in SpaceNesting.spaces_over(layout, frame, cell):
			if space_drawn(map, space):
				return true
	if SpaceNesting.holes(layout, frame).has(cell):
		return hole_drawn(map, frame, cell)
	return false

## Whether a hole of a frame -- a cell a room was taken out of (MapLayout.holes()) -- has its closed
## building mass drawn: with the mode on, only between the rooms or footprints drawn beside it, two
## sides at least, as the layout asks of its town round it. A mass among unknown rooms says a town is
## there.
func hole_drawn(map: MapCatalogue, frame: StringName, cell: Vector3i) -> bool:
	if not enabled:
		return true
	var layout: MapLayout = map.layout
	var flanks: int = 0
	for side: int in range(4):
		var beyond: Vector3i = cell + MapPresentation.OFFSETS[side]
		var claimed: Variant = SpaceNesting.footprints(layout, frame).get(beyond)
		if claimed != null and space_drawn(map, StringName(str(claimed))):
			flanks += 1
			continue
		for room: String in layout.rooms_at(frame, beyond):
			if drawn(room):
				flanks += 1
				break
	return flanks >= 2

## A short fingerprint of what the room says it is: the map's own (MapCatalogue.room_fingerprint()), and
## for a room without a MUME id whose fingerprint another such room shares, the one with their neighbours'
## descriptions counted that tells them apart -- the fingerprint the overlay keys the room by
## (MapCatalogue.fingerprint_key()).
static func fingerprint(catalogue: MapCatalogue, id: String) -> String:
	if not catalogue.rooms.has(id):
		return ""
	var key: String = catalogue.fingerprint_key(id)
	if key.begins_with(MapCatalogue.FINGERPRINT_PREFIX):
		return key.trim_prefix(MapCatalogue.FINGERPRINT_PREFIX)
	return catalogue.room_fingerprint(id)
