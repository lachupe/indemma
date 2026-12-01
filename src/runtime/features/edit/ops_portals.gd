class_name OpsPortals
extends RefCounted

# A space's Portals as the editor changes them (FEAT.83 step 6, docs/tasks/archive/space-model/DESIGN.md 2.9): the footprint verbs
# -- sincx, sincy, sdecx, sdecy, ssetx, ssety, sset, ssize, sface and the footprint's drag -- act on the front Portal, the
# space's main way in. Its centre is written absolute, in cells of the frame the space stands in: the footprint's
# `cell_at` in memory, the front Portal's `at` in the file (SpaceSchema). So it stays where it is put whatever becomes of
# the room its way leaves from: no room decides where it stands. FEAT.84 adds sfront (which way is the front) and sportal
# (select, list and restyle any Portal); with another way's Portal selected, the steps, sset and sface move and turn its
# model (place_side(): that way's Portal's `at` and `facing`), now that every way in is drawn (FEAT.83 step 8).
# Everything is written as the layers say it (overlay schema 4, SpaceSchema): the space's `front` and `into`, and its
# `portals` by the way each serves; the front Portal of a space whose main way the hand does not state under
# SpaceSchema.MAIN_WAY.
#
# GeometryOps holds the state; everything here is a static function given the ops, keeping nothing between calls.

## The room the front Portal's way leaves from, "" for a space entered from nowhere (MapLayout.front_way()).
static func front_room(ops: GeometryOps, id: StringName) -> String:
	return str(ops.layout.front_way(id).get("room", ""))

## The key of `portals` a hand's entry `entry` of space `id` keeps its front Portal under: its `front` where it states
## one, else SpaceSchema.MAIN_WAY (the main way's, whichever the records make it).
static func front_key(entry: Dictionary) -> String:
	return str(entry["front"]) if entry.get("front") is String and not str(entry["front"]).is_empty() else SpaceSchema.MAIN_WAY

## The key of `portals` for the way `room` `direction` in a hand's entry: the key it already keeps that way under (its
## `front`, or a Portal's: a key names a room by a layer's key or by its map id), else the room's key and the direction.
static func way_key(ops: GeometryOps, entry: Dictionary, room: String, direction: String) -> String:
	var said: Array = [str(entry["front"])] if entry.get("front") is String else []
	if entry.get("portals") is Dictionary:
		said.append_array((entry["portals"] as Dictionary).keys())
	for key: Variant in said:
		var way: PackedStringArray = SpaceIds.way_of(str(key))
		if way[1] == direction and SpaceNesting.resolve_key(ops.layout, way[0]) == room:
			return str(key)
	return SpaceIds.way_key(SpaceNesting.key_of(ops.layout, room), direction)

## What the layout measures a footprint's `at` from in memory (LayoutPlacement.stated_fit()): the middle of the front
## way's outside room, where the steps not laid out yet put it; zero where the space is entered from nowhere.
static func origin_now(ops: GeometryOps, id: StringName) -> Vector2:
	var room: String = front_room(ops, id)
	if room.is_empty() or not ops.catalogue.rooms.has(room):
		return Vector2.ZERO
	if not ops._pending_rooms.has(room):
		return ops.layout.centre_of(room)
	var centre: Vector3 = ops.centre_now(room)
	return Vector2(centre.x, centre.y)

## A space's footprint once the steps not laid out yet are: {"at", "size"} in room units round the room its front way
## leaves from, as the layout reads it, and "facing"; what a step wrote in the overlay over the layout's.
static func footprint_now(ops: GeometryOps, id: StringName) -> Dictionary:
	var shown: Dictionary = LayoutPlacement.fit_in_units(ops.layout.space(id))
	var at: Vector2 = shown["at"]
	var size: Vector2 = shown["size"]
	var facing: float = float(shown["facing"])
	if ops._pending_spaces.has(id):
		var entry: Dictionary = ops.overlay.space_entry(str(id))
		var stated: Dictionary = SpaceSchema.portal_said(entry, front_key(entry))
		if stated.get(SpaceSchema.OFFSET) is Array and (stated[SpaceSchema.OFFSET] as Array).size() == 2:
			at = Vector2(float(stated[SpaceSchema.OFFSET][0]), float(stated[SpaceSchema.OFFSET][1]))
		elif stated.get("at") is Array and (stated["at"] as Array).size() == 2:
			at = (Vector2(float(stated["at"][0]), float(stated["at"][1])) - origin_now(ops, id)) * Grid.SIZE
		if stated.get("size") is Array and (stated["size"] as Array).size() == 2:
			size = Vector2(float(stated["size"][0]), float(stated["size"][1])) * SpaceSchema.UNITS
		if stated.has("facing"):
			facing = float(stated["facing"])
	return {"at": at, "size": size, "facing": facing}

## Changes one key of the front Portal of the space a step acts on, which is laid out: "at" given in room units round
## the room its way leaves from (as footprint_now() reads it, and the drag works it out) and written absolute, in cells
## of the frame it stands in; "size" given in room units and written in cells; "facing" in degrees.
static func set_footprint_key(ops: GeometryOps, key: String, value: Variant, label: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var id: StringName = ops.target_space(sel)
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ": sselect ID, or click one in Spaces.", [], sel)
	var not_laid: GeometryOps.OpResult = ops.unlaid(id, sel)
	if not_laid != null:
		return not_laid
	var way: Dictionary = side_portal(ops, id, sel)
	if not way.is_empty():
		if key == "facing":
			return place_side(ops, id, way, null, value, "Turn %s's Portal at %s to %s" % [ops.space_name(id), way["key"], str(value)], sel)
		return GeometryOps.refused(&"invalid_value", "the Portal selected, %s, is not %s's front one: its model's size is sportal %s size M; the steps, sset and sface move and turn it." % [
			way["key"], ops.space_name(id), way["key"]], [str(way["key"])], sel)
	var before: Dictionary = ops.overlay.space_entry(str(id))
	var after: Dictionary = before.duplicate(true)
	var portal: Dictionary = SpaceSchema.portal_said(after, front_key(after))
	match key:
		"at":
			var origin: Vector2 = origin_now(ops, id)
			portal["at"] = [snappedf(origin.x + float(value[0]) / Grid.SIZE, 0.0001), snappedf(origin.y + float(value[1]) / Grid.SIZE, 0.0001)]
			portal.erase(SpaceSchema.OFFSET)
		"size":
			portal["size"] = [snappedf(float(value[0]) / SpaceSchema.UNITS, 0.0001), snappedf(float(value[1]) / SpaceSchema.UNITS, 0.0001)]
		_:
			portal[key] = value
	SpaceSchema.put_portal(after, front_key(after), portal)
	return ops.written(label, {}, {id: [before, after]}, sel)

## Moves the front Portal of the space a step acts on: sincx and sincy by a number of cells, ssetx and ssety to where
## its middle stands on the frame's own cells. From where the steps not laid out yet put it (footprint_now()).
static func move_footprint(ops: GeometryOps, verb: String, value: float, other: float, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var id: StringName = ops.target_space(sel)
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ": sselect ID, or click one in Spaces.", [], sel)
	var not_laid: GeometryOps.OpResult = ops.unlaid(id, sel)
	if not_laid != null:
		return not_laid
	var way: Dictionary = side_portal(ops, id, sel)
	if not way.is_empty():
		return move_side(ops, id, way, verb, value, other, sel)
	if front_room(ops, id).is_empty():
		return GeometryOps.refused(&"invalid_value", "%s has no way in, and a hidden space has no Portal to move." % ops.space_name(id), [id], sel)
	var footprint: Dictionary = footprint_now(ops, id)
	var at: Vector2 = footprint["at"]
	var units: float = value * Grid.SIZE
	# ssetx, ssety and sset say where its middle stands in the frame it stands in, as msetx and mset say a room's: the
	# cell numbers the room panel shows after its arrow.
	var origin: Vector3i = ops.authored_now(front_room(ops, id))
	match verb:
		"sincx": at.x += units
		"sincy": at.y += units
		"ssetx": at.x = (value - origin.x) * Grid.SIZE
		"ssety": at.y = (value - origin.y) * Grid.SIZE
		"sset": at = (Vector2(value, other) - Vector2(origin.x, origin.y)) * Grid.SIZE
	var result: GeometryOps.OpResult = set_footprint_key(ops, "at", [at.x, at.y], "Move %s's footprint" % ops.space_name(id), sel)
	ops.warning = far_door_warning(ops, id, at, footprint["size"])
	return result

## What to say where a space's front Portal stands more than a cell and a half off the room its way leaves from, or "".
## Walking in by that way is a jump, and the window draws a miniature in detail only while it holds that room, the rooms
## eight cells round the body: further off, the miniature is its flat tile on the distant map. Hobbiton's square put
## fifteen rows south of Small Street, its way in, was a grey square.
static func far_door_warning(ops: GeometryOps, id: StringName, at: Vector2, size: Vector2) -> String:
	var off: float = maxf(absf(at.x) - size.x * 0.5, absf(at.y) - size.y * 0.5)
	if off <= Grid.SIZE * 1.5:
		return ""
	var door: String = front_room(ops, id)
	return "%s stands %d cells from its way in, %s: walking in jumps, and with that room out of view the miniature is drawn as a flat tile. Move that room next to it (mset), or the Portal (sset)." % [
		ops.space_name(id), roundi(off / Grid.SIZE), ops.label_of([door]) if ops.catalogue.rooms.has(door) else door]

## ssize: the front Portal's size in room units (the overlay's footprint `size`).
static func size_footprint(ops: GeometryOps, size: Vector2, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if size.x <= 0.0 or size.y <= 0.0:
		return GeometryOps.refused(&"invalid_value", "a footprint's size must be more than nothing.", [], sel)
	if size.x > OverlaySchema.FOOTPRINT_REACH or size.y > OverlaySchema.FOOTPRINT_REACH:
		return GeometryOps.refused(&"footprint_reach", "a footprint is at most %d cells across." % int(OverlaySchema.FOOTPRINT_REACH / Grid.SIZE), [], sel)
	return set_footprint_key(ops, "size", [snappedf(size.x, 0.01), snappedf(size.y, 0.01)], "Size %s's footprint" % ops.space_name(ops.target_space(sel)), sel)

# --- Any Portal: sfront, sportal (FEAT.84, DESIGN 2.9) ------------------------------------------------------------------

## What sportal sets on a Portal other than the front one, by the word typed: the field of the space's Portal at that
## way it writes. A model of the place or nothing (`look`), the icon it is drawn as, a model file, the model's width in
## metres and how far it is sunk (OverlaySchema.valid_portals()).
const PORTAL_FIELDS: Dictionary = {"look": "look", "icon": "icon", "model": "model", "size": "sized", "sink": "sink"}

## The Portal of space `id` that serves the way `room` `direction`, or {} (MapLayout.portal()).
static func portal_of(ops: GeometryOps, id: StringName, room: String, direction: String) -> Dictionary:
	return ops.layout.portal(id, "%s %s" % [room, direction])

## How a Portal reads in a list (sportal, the Spaces panel): its way, how it is drawn, what made it and where it stands.
static func portal_line(ops: GeometryOps, portal: Dictionary) -> String:
	var at: Vector2 = portal.get("at", Vector2.ZERO)
	var room: String = str(portal["room"])
	return "%s%s %s · %s · %s · at %s, %s" % ["front: " if bool(portal["front"]) else "", ops.label_of([room]) if ops.catalogue.rooms.has(room) else room,
		portal["dir"], portal["look"], portal.get("by", ""), snappedf(at.x, 0.01), snappedf(at.y, 0.01)]

## sportal with no way: every Portal of the space a step acts on, the front first, one a line.
static func list_portals(ops: GeometryOps, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var id: StringName = ops.target_space(sel)
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ": sselect ID, or click one in Spaces.", [], sel)
	var not_laid: GeometryOps.OpResult = ops.unlaid(id, sel)
	if not_laid != null:
		return not_laid
	var lines: PackedStringArray = []
	for portal: Dictionary in ops.layout.portals_of(id):
		lines.append(portal_line(ops, portal))
	if lines.is_empty():
		return GeometryOps.said("%s has no way in: it is drawn only from inside." % ops.space_name(id), sel)
	return GeometryOps.said("%s's Portals:\n%s" % [ops.space_name(id), "\n".join(lines)], sel)

## sportal ROOM DIR: selects that Portal of the space a step acts on, which the editor marks and the footprint verbs act
## on where it is the front one.
static func select_portal(ops: GeometryOps, room: String, direction: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var id: StringName = ops.target_space(sel)
	var portal: Dictionary = portal_of(ops, id, room, direction)
	if portal.is_empty():
		return no_portal(ops, id, room, direction, sel)
	var chosen: GeometryOps.Selection = sel.copy()
	chosen.space = id
	chosen.portal = str(portal["key"])
	return GeometryOps.done("selected the Portal %s" % portal_line(ops, portal), chosen)

## The Portal selected where it is not the front one -- another way's, which the footprint verbs move and turn by its
## hand entrance (move_side(), place_side()) -- else {}.
static func side_portal(ops: GeometryOps, id: StringName, sel: GeometryOps.Selection) -> Dictionary:
	if sel.portal.is_empty():
		return {}
	var portal: Dictionary = ops.layout.portal(id, sel.portal)
	return {} if portal.is_empty() or bool(portal["front"]) else portal

## Where another way's model stands now, its middle in cells of the frame it stands in: the hand's `at` a step not laid
## out yet wrote, else where the drawing stands it (LocalSpaceRoot.side_door_stand(), round its room's middle).
static func side_at_now(ops: GeometryOps, id: StringName, portal: Dictionary) -> Vector2:
	var said: Dictionary = side_entrance(ops, id, portal)
	if said.get("at") is Array:
		return Vector2(float(said["at"][0]), float(said["at"][1]))
	var stands: Dictionary = LocalSpaceRoot.side_door_stand(ops.catalogue, ops.overlay, portal)
	return ops.layout.centre_of(str(portal["room"])) + (stands["at"] as Vector2) / Grid.SIZE

## What the space's entry says of a Portal's way (its `portals` there, a copy), or {}.
static func side_entrance(ops: GeometryOps, id: StringName, portal: Dictionary) -> Dictionary:
	var entry: Dictionary = ops.overlay.space_entry(str(id))
	return SpaceSchema.portal_said(entry, way_key(ops, entry, str(portal["room"]), str(portal["dir"])))

## The steps and sset on another way's Portal: its model's middle moved by cells, or put on a cell of the frame it stands
## in, as the front Portal's.
static func move_side(ops: GeometryOps, id: StringName, portal: Dictionary, verb: String, value: float, other: float, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var at: Vector2 = side_at_now(ops, id, portal)
	match verb:
		"sincx": at.x += value
		"sincy": at.y += value
		"ssetx": at.x = value
		"ssety": at.y = value
		"sset": at = Vector2(value, other)
	return place_side(ops, id, portal, at, null, "Move %s's Portal at %s" % [ops.space_name(id), portal["key"]], sel)

## Writes where another way's model stands (`at`, cells; null keeps it) and the bearing it faces (`facing`; null keeps
## it) into the space's Portal at that way, its look kept: alone they keep the rules' model there, placed
## (SpaceSchema.said_ways()). Refused for a way drawn by its room (a door, a stair) or not at all: only a model stands
## somewhere of its own.
static func place_side(ops: GeometryOps, id: StringName, portal: Dictionary, at: Variant, facing: Variant, label: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if str(portal["look"]) != "model":
		return GeometryOps.refused(&"invalid_value", "the Portal at %s is drawn as %s, by its room, not a model of its own: there is nothing to move or turn." % [
			portal["key"], portal["look"]], [str(portal["key"])], sel)
	var before: Dictionary = ops.overlay.space_entry(str(id))
	var after: Dictionary = before.duplicate(true)
	var key: String = way_key(ops, after, str(portal["room"]), str(portal["dir"]))
	var said: Dictionary = SpaceSchema.portal_said(after, key)
	if at is Vector2:
		said["at"] = [snappedf((at as Vector2).x, 0.01), snappedf((at as Vector2).y, 0.01)]
	if facing != null:
		said["facing"] = snappedf(fposmod(float(facing), 360.0), 0.1)
	if not said.has("evidence"):
		said["evidence"] = "placed in the editor"
	SpaceSchema.put_portal(after, key, said)
	var result: GeometryOps.OpResult = ops.written(label, {}, {id: [before, OpsMembership.with_frame(ops, id, after)]}, sel)
	if result.ok:
		result.selection.space = id
		result.selection.portal = str(portal["key"])
	return result

## The refusal where a space has no Portal at a way: its Portals named.
static func no_portal(ops: GeometryOps, id: StringName, room: String, direction: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ": sselect ID, or click one in Spaces.", [], sel)
	var keys: PackedStringArray = []
	for portal: Dictionary in ops.layout.portals_of(id):
		keys.append(str(portal["key"]))
	return GeometryOps.refused(&"invalid_value", "%s has no way in from %s %s; its Portals: %s." % [ops.space_name(id),
		ops.label_of([room]) if ops.catalogue.rooms.has(room) else room, direction, ", ".join(keys) if not keys.is_empty() else "none"], [room], sel)

## sfront ROOM DIR: the way the space is entered by first -- discovery, its name, a miniature's window -- is that one of its
## Portals. A front Portal a hand placed stays where it stands (its `at`, absolute); one the layout fits follows the new
## way. What a hand said of the Portal at that way goes: the front Portal is the main way's, its other fields its own.
static func set_front(ops: GeometryOps, room: String, direction: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var id: StringName = ops.target_space(sel)
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ": sselect ID, or click one in Spaces.", [], sel)
	var not_laid: GeometryOps.OpResult = ops.unlaid(id, sel)
	if not_laid != null:
		return not_laid
	var portal: Dictionary = portal_of(ops, id, room, direction)
	if portal.is_empty():
		return no_portal(ops, id, room, direction, sel)
	if bool(portal["front"]):
		return GeometryOps.said("Nothing to change: %s is entered by that way first already." % ops.space_name(id), sel)
	var record: Dictionary = ops.layout.space(id)
	var before: Dictionary = ops.overlay.space_entry(str(id))
	var after: Dictionary = OpsMembership.with_frame(ops, id, before)
	var held: Dictionary = {}
	for member: Variant in record.get("members", []):
		held[str(member)] = true
	var stored: Variant = SpaceIds.base_of(after.get("frame"))
	var front: Dictionary = OpsMembership.front_of(ops, [room, direction, str(portal["to"])], held, stored)
	var key: String = way_key(ops, after, room, direction)
	# Placed by a hand round the old way's room (a layer of schema 3's, SpaceSchema.OFFSET): kept where it stands, absolute.
	var placed: Dictionary = SpaceSchema.portal_said(after, front_key(after))
	if placed.get(SpaceSchema.OFFSET) is Array:
		var at: Vector2 = footprint_now(ops, id)["at"]
		var origin: Vector2 = origin_now(ops, id)
		placed.erase(SpaceSchema.OFFSET)
		placed["at"] = [snappedf(origin.x + at.x / Grid.SIZE, 0.0001), snappedf(origin.y + at.y / Grid.SIZE, 0.0001)]
		SpaceSchema.put_portal(after, front_key(after), placed)
	# The hand's front Portal under the old main way, or under SpaceSchema.MAIN_WAY, moves to the new one.
	SpaceSchema.move_front(after, key, str(front["into"]))
	var result: GeometryOps.OpResult = ops.written("Enter %s first from %s %s" % [ops.space_name(id), ops.label_of([room]), direction], {}, {id: [before, after]}, sel)
	if result.ok:
		result.selection.space = id
		result.selection.portal = "%s %s" % [room, direction]
	return result

## sportal ROOM DIR FIELD VALUE|auto, or reset: restyles a Portal. Another way's Portal is what the space's `portals` say
## at that way: `look` model or none (OverlaySchema.PORTAL_LOOKS), `icon`, `model`, `size` (its model's width in metres,
## `sized`) and `sink`; auto drops what the hand said, reset all of it. The front Portal takes `look` none or auto
## (nothing drawn at the main way; a legend's home's door stays) and `icon` (smodel's); its place, size and facing are
## the footprint verbs'.
static func style_portal(ops: GeometryOps, room: String, direction: String, field: String, value: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var id: StringName = ops.target_space(sel)
	var not_laid: GeometryOps.OpResult = ops.unlaid(id, sel) if not id.is_empty() else null
	if not_laid != null:
		return not_laid
	var portal: Dictionary = portal_of(ops, id, room, direction)
	if portal.is_empty():
		return no_portal(ops, id, room, direction, sel)
	var auto: bool = value.to_lower() == "auto"
	var before: Dictionary = ops.overlay.space_entry(str(id))
	var after: Dictionary = before.duplicate(true)
	var label: String = "Draw %s's Portal at %s %s %s" % [ops.space_name(id), ops.label_of([room]), direction,
		"as the rules say" if field == "reset" or auto else "with %s %s" % [field, value]]
	if bool(portal["front"]):
		var front: Dictionary = SpaceSchema.portal_said(after, front_key(after))
		match field:
			"look":
				if auto or value.to_lower() in ["model", "door", "window"]:
					if str(front.get("look", "")) == SpaceSchema.LOOK_NONE:
						front.erase("look")
				elif value.to_lower() == "none":
					front["look"] = SpaceSchema.LOOK_NONE
				else:
					return GeometryOps.refused(&"bad_args", "the front Portal's look is none or auto; sdraw says whether it is a window, a door or a model.", [], sel)
			"icon":
				if auto:
					after.erase("icon")
				elif value in MapLayout.ICONS:
					after["icon"] = value
				else:
					return GeometryOps.refused(&"bad_args", "icon takes one of %s, or auto." % ", ".join(MapLayout.ICONS), [], sel)
			"reset":
				if str(front.get("look", "")) == SpaceSchema.LOOK_NONE:
					front.erase("look")
				after.erase("icon")
			_:
				return GeometryOps.refused(&"invalid_value", "the front Portal is placed, sized and turned by sset, ssize and sface, and its model is smodel's.", [], sel)
		SpaceSchema.put_portal(after, front_key(after), front)
		return ops.written(label, {}, {id: [before, OpsMembership.with_frame(ops, id, after)]}, sel)
	var key: String = way_key(ops, after, room, direction)
	var said: Dictionary = SpaceSchema.portal_said(after, key)
	if field == "reset":
		if said.is_empty():
			return GeometryOps.said("Nothing to change: no hand said how that Portal is drawn.", sel)
		said.clear()
	else:
		if not PORTAL_FIELDS.has(field):
			return GeometryOps.refused(&"bad_args", "sportal takes the way, then look, icon, model, size or sink and a value (or auto), or reset.", [], sel)
		var written: String = PORTAL_FIELDS[field]
		if auto:
			said.erase(written)
			if written == "sized":
				said.erase("sink")
				said.erase("sized_front")
		else:
			match field:
				"look":
					var look: String = value.to_lower()
					if not look in [SpaceSchema.LOOK_MODEL, SpaceSchema.LOOK_NONE]:
						return GeometryOps.refused(&"bad_args", "a Portal's look is model or none, or auto.", [], sel)
					said[written] = look
				"icon":
					if not value in MapLayout.ICONS:
						return GeometryOps.refused(&"bad_args", "icon takes one of %s, or auto." % ", ".join(MapLayout.ICONS), [], sel)
					said[written] = value
				"size", "sink":
					if not value.is_valid_float():
						return GeometryOps.refused(&"bad_args", "%s takes metres, as sportal %s %s %s 8, or auto." % [field, room, direction, field], [], sel)
					said[written] = snappedf(float(value), 0.01)
				_:
					said[written] = value
		if not said.has("evidence"):
			said["evidence"] = "styled in the editor"
		if said.keys().all(func(name: Variant) -> bool: return str(name) == "evidence"):
			said.clear()
	SpaceSchema.put_portal(after, key, said)
	return ops.written(label, {}, {id: [before, OpsMembership.with_frame(ops, id, after)]}, sel)
