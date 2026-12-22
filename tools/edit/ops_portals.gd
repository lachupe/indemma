class_name OpsPortals
extends RefCounted


static func front_room(ops: GeometryOps, id: StringName) -> String:
	return str(ops.layout.front_way(id).get("room", ""))

static func front_key(entry: Dictionary) -> String:
	return str(entry["front"]) if entry.get("front") is String and not str(entry["front"]).is_empty() else SpaceSchema.MAIN_WAY

static func way_key(ops: GeometryOps, entry: Dictionary, room: String, direction: String) -> String:
	var said: Array = [str(entry["front"])] if entry.get("front") is String else []
	if entry.get("portals") is Dictionary:
		said.append_array((entry["portals"] as Dictionary).keys())
	for key: Variant in said:
		var way: PackedStringArray = SpaceIds.way_of(str(key))
		if way[1] == direction and MapLayout.resolve_key(ops.layout, way[0]) == room:
			return str(key)
	return SpaceIds.way_key(SpaceRead.key_of(ops.layout, room), direction)

static func origin_now(ops: GeometryOps, id: StringName) -> Vector2:
	var room: String = front_room(ops, id)
	if room.is_empty() or not ops.catalogue.room_table.has(room):
		return Vector2.ZERO
	if not ops._pending_rooms.has(room):
		return ops.layout.centre_of(room)
	var centre: Vector3 = ops.centre_now(room)
	return Vector2(centre.x, centre.y)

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

static func set_footprint_key(ops: GeometryOps, key: String, value: Variant, label: String, sel: EditSelection) -> GeometryOps.OpResult:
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

static func move_footprint(ops: GeometryOps, verb: String, value: float, other: float, sel: EditSelection) -> GeometryOps.OpResult:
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

static func far_door_warning(ops: GeometryOps, id: StringName, at: Vector2, size: Vector2) -> String:
	var off: float = maxf(absf(at.x) - size.x * 0.5, absf(at.y) - size.y * 0.5)
	if off <= Grid.SIZE * 1.5:
		return ""
	var door: String = front_room(ops, id)
	return "%s stands %d cells from its way in, %s: walking in jumps, and with that room out of view the miniature is drawn as a flat tile. Move that room next to it (mset), or the Portal (sset)." % [
		ops.space_name(id), roundi(off / Grid.SIZE), ops.label_of([door]) if ops.catalogue.room_table.has(door) else door]

static func size_footprint(ops: GeometryOps, size: Vector2, sel: EditSelection) -> GeometryOps.OpResult:
	if size.x <= 0.0 or size.y <= 0.0:
		return GeometryOps.refused(&"invalid_value", "a footprint's size must be more than nothing.", [], sel)
	if size.x > OverlaySchema.FOOTPRINT_REACH or size.y > OverlaySchema.FOOTPRINT_REACH:
		return GeometryOps.refused(&"footprint_reach", "a footprint is at most %d cells across." % int(OverlaySchema.FOOTPRINT_REACH / Grid.SIZE), [], sel)
	return set_footprint_key(ops, "size", [snappedf(size.x, 0.01), snappedf(size.y, 0.01)], "Size %s's footprint" % ops.space_name(ops.target_space(sel)), sel)


const PORTAL_FIELDS: Dictionary = {"look": "look", "icon": "icon", "model": "model", "size": "sized", "sink": "sink"}

static func portal_of(ops: GeometryOps, id: StringName, room: String, direction: String) -> Dictionary:
	return ops.layout.portal(id, "%s %s" % [room, direction])

static func portal_line(ops: GeometryOps, portal: Dictionary) -> String:
	var at: Vector2 = portal.get("at", Vector2.ZERO)
	var room: String = str(portal["room"])
	return "%s%s %s · %s · %s · at %s, %s" % ["front: " if bool(portal["front"]) else "", ops.label_of([room]) if ops.catalogue.room_table.has(room) else room,
		portal["dir"], portal["look"], portal.get("by", ""), snappedf(at.x, 0.01), snappedf(at.y, 0.01)]

static func list_portals(ops: GeometryOps, sel: EditSelection) -> GeometryOps.OpResult:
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

static func select_portal(ops: GeometryOps, room: String, direction: String, sel: EditSelection) -> GeometryOps.OpResult:
	var id: StringName = ops.target_space(sel)
	var portal: Dictionary = portal_of(ops, id, room, direction)
	if portal.is_empty():
		return no_portal(ops, id, room, direction, sel)
	var chosen: EditSelection = sel.copy()
	chosen.space = id
	chosen.portal = str(portal["key"])
	return GeometryOps.done("selected the Portal %s" % portal_line(ops, portal), chosen)

static func side_portal(ops: GeometryOps, id: StringName, sel: EditSelection) -> Dictionary:
	if sel.portal.is_empty():
		return {}
	var portal: Dictionary = ops.layout.portal(id, sel.portal)
	return {} if portal.is_empty() or bool(portal["front"]) else portal

static func side_at_now(ops: GeometryOps, id: StringName, portal: Dictionary) -> Vector2:
	var said: Dictionary = side_entrance(ops, id, portal)
	if said.get("at") is Array:
		return Vector2(float(said["at"][0]), float(said["at"][1]))
	var stands: Dictionary = LocalSpaceRoot.side_door_stand(ops.catalogue, ops.overlay, portal)
	return ops.layout.centre_of(str(portal["room"])) + (stands["at"] as Vector2) / Grid.SIZE

static func side_entrance(ops: GeometryOps, id: StringName, portal: Dictionary) -> Dictionary:
	var entry: Dictionary = ops.overlay.space_entry(str(id))
	return SpaceSchema.portal_said(entry, way_key(ops, entry, str(portal["room"]), str(portal["dir"])))

static func move_side(ops: GeometryOps, id: StringName, portal: Dictionary, verb: String, value: float, other: float, sel: EditSelection) -> GeometryOps.OpResult:
	var at: Vector2 = side_at_now(ops, id, portal)
	match verb:
		"sincx": at.x += value
		"sincy": at.y += value
		"ssetx": at.x = value
		"ssety": at.y = value
		"sset": at = Vector2(value, other)
	return place_side(ops, id, portal, at, null, "Move %s's Portal at %s" % [ops.space_name(id), portal["key"]], sel)

static func place_side(ops: GeometryOps, id: StringName, portal: Dictionary, at: Variant, facing: Variant, label: String, sel: EditSelection) -> GeometryOps.OpResult:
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

static func no_portal(ops: GeometryOps, id: StringName, room: String, direction: String, sel: EditSelection) -> GeometryOps.OpResult:
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ": sselect ID, or click one in Spaces.", [], sel)
	var keys: PackedStringArray = []
	for portal: Dictionary in ops.layout.portals_of(id):
		keys.append(str(portal["key"]))
	return GeometryOps.refused(&"invalid_value", "%s has no way in from %s %s; its Portals: %s." % [ops.space_name(id),
		ops.label_of([room]) if ops.catalogue.room_table.has(room) else room, direction, ", ".join(keys) if not keys.is_empty() else "none"], [room], sel)

static func set_front(ops: GeometryOps, room: String, direction: String, sel: EditSelection) -> GeometryOps.OpResult:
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
	var placed: Dictionary = SpaceSchema.portal_said(after, front_key(after))
	if placed.get(SpaceSchema.OFFSET) is Array:
		var at: Vector2 = footprint_now(ops, id)["at"]
		var origin: Vector2 = origin_now(ops, id)
		placed.erase(SpaceSchema.OFFSET)
		placed["at"] = [snappedf(origin.x + at.x / Grid.SIZE, 0.0001), snappedf(origin.y + at.y / Grid.SIZE, 0.0001)]
		SpaceSchema.put_portal(after, front_key(after), placed)
	SpaceSchema.move_front(after, key, str(front["into"]))
	var result: GeometryOps.OpResult = ops.written("Enter %s first from %s %s" % [ops.space_name(id), ops.label_of([room]), direction], {}, {id: [before, after]}, sel)
	if result.ok:
		result.selection.space = id
		result.selection.portal = "%s %s" % [room, direction]
	return result

static func style_portal(ops: GeometryOps, room: String, direction: String, field: String, value: String, sel: EditSelection) -> GeometryOps.OpResult:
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
