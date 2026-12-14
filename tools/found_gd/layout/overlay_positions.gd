class_name OverlayPositions
extends RefCounted

static func room_positions(overlay: MapOverlay) -> Dictionary:
	var result: Dictionary = {}
	var rooms: Dictionary = overlay.data.get("rooms", {})
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if not entry is Dictionary:
			continue
		if (entry as Dictionary).get("position") is Dictionary:
			result[str(id)] = (entry["position"] as Dictionary).duplicate(true)
		if (entry as Dictionary).get("local") is Dictionary:
			if not result.has(str(id)):
				result[str(id)] = {}
			result[str(id)]["local"] = (entry["local"] as Dictionary).duplicate(true)
		if (entry as Dictionary).get("size") is Dictionary:
			if not result.has(str(id)):
				result[str(id)] = {}
			result[str(id)]["size"] = (entry["size"] as Dictionary).duplicate(true)
		if OverlaySchema.finite_number((entry as Dictionary).get("scale")):
			if not result.has(str(id)):
				result[str(id)] = {}
			result[str(id)]["scale"] = float(entry["scale"])
		var built: Variant = (entry as Dictionary).get("built_floor")
		if built is Dictionary or (built is bool and bool(built)):
			if not result.has(str(id)):
				result[str(id)] = {}
			result[str(id)]["built_floor"] = true
		var places: Variant = (entry as Dictionary).get("place")
		if places is Dictionary:
			for side: String in MapPresentation.SIDES:
				var placed: Variant = (places as Dictionary).get("exit:" + side)
				if placed is Dictionary and (placed as Dictionary).get("at") is Array and ((placed as Dictionary)["at"] as Array).size() == 2:
					if not result.has(str(id)):
						result[str(id)] = {}
					if not (result[str(id)] as Dictionary).has("exits_at"):
						result[str(id)]["exits_at"] = {}
					result[str(id)]["exits_at"][side] = Vector2(float(placed["at"][0]), float(placed["at"][1]))
	return result

static func dead_positions(overlay: MapOverlay, layout: MapLayout) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var turned_down: Dictionary[String, bool] = {}
	var section: Dictionary = overlay.spaces()
	for id: Variant in section:
		if SpaceIds.is_rejected(section[id]):
			turned_down[str(id)] = true
	for stale: Dictionary in layout.places.stale:
		var line: Dictionary = stale.duplicate()
		line["field"] = str(stale.get("field", "position"))
		if str(line.get("reason", "")) == "frame_undefined" and turned_down.has(str(line.get("frame", ""))):
			line["reason"] = "frame_rejected"
			line["text"] = RoomPositions.stale_text(line)
		result.append(line)
	var rooms: Dictionary = overlay.data.get("rooms", {})
	for key: Variant in rooms:
		var id: String = str(key)
		var size: Variant = (rooms[key] as Dictionary).get("size") if rooms[key] is Dictionary else null
		if not size is Dictionary or MapLayout.resolve_key(layout, id) != id:
			continue
		var frame: String = SpaceSchema.size_frame(rooms[key])
		if layout.superseded.has(StringName(frame)):
			frame = str(layout.superseded[StringName(frame)])
		var now_in: String = str(layout.space_of(id))
		if frame == now_in: continue
		var reason: String = "room_not_in_frame"
		if not frame.is_empty() and (turned_down.has(frame) or StringName(frame) in layout.rejected):
			reason = "frame_rejected"
		elif not frame.is_empty() and layout.space(StringName(frame)).is_empty():
			reason = "frame_undefined"
		if RoomPositions.seed_answered(rooms[key], "size", reason): continue
		var line: Dictionary = {"room": id, "field": "size", "frame": frame, "reason": reason, "was": null,
			"now": RectIndex.authored_cell(layout, id), "in": now_in, "entry": (size as Dictionary).duplicate(true)}
		line["text"] = RoomPositions.stale_text(line)
		result.append(line)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["field"]) < str(b["field"]) or (a["field"] == b["field"] and str(a["room"]).naturalnocasecmp_to(str(b["room"])) < 0))
	return result
