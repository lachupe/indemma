class_name MapProps
extends RefCounted
const LapSpy_map_props = preload("res://tools/lap_spy.gd")

const TowerPassages = preload("res://src/runtime/rooms/tower_passages.gd")
const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const AfloatBob = preload("res://src/runtime/bodies/afloat_bob.gd")

static func build(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Array[Dictionary]:
	LapSpy_map_props.lap("map_props:11")
	var laying := PropLaying.new(room, catalogue, overlay)
	LapSpy_map_props.lap("map_props:12")
	laying.run(FrameBudget.AT_ONCE)
	LapSpy_map_props.lap("map_props:13")
	return laying.records

static func top_slot(host: Node3D, on_top: Dictionary) -> Dictionary:
	LapSpy_map_props.lap("map_props:16")
	if host == null:
		LapSpy_map_props.lap("map_props:17")
		return {}
	LapSpy_map_props.lap("map_props:18")
	var top: AABB = host.transform * extent_of(host)
	LapSpy_map_props.lap("map_props:19")
	if top.size.x < 2.0 * float(on_top.get("footprint", 0.2)) or top.size.z < 2.0 * float(on_top.get("footprint", 0.2)):
		LapSpy_map_props.lap("map_props:20")
		return {}
	LapSpy_map_props.lap("map_props:21")
	var middle: Vector3 = top.get_center()
	LapSpy_map_props.lap("map_props:22")
	return {"position": Vector3(middle.x, top.end.y, middle.z), "yaw": host.rotation.y, "on_top": true, "side": -1}

static func on_top_spec(spec: Dictionary) -> Dictionary:
	LapSpy_map_props.lap("map_props:25")
	var result: Dictionary = spec.duplicate()
	LapSpy_map_props.lap("map_props:26")
	var form: Dictionary = spec["on_top"]
	LapSpy_map_props.lap("map_props:27")
	for key: String in ["arranged", "indoor", "on_top", "appearances"]:
		LapSpy_map_props.lap("map_props:28")
		result.erase(key)
	LapSpy_map_props.lap("map_props:29")
	result.merge(form, true)
	LapSpy_map_props.lap("map_props:30")
	result["place"] = "on"
	LapSpy_map_props.lap("map_props:31")
	return result

static func placement_order(items: Array[Dictionary]) -> Array[int]:
	LapSpy_map_props.lap("map_props:34")
	var order: Array[int] = []
	LapSpy_map_props.lap("map_props:35")
	var spaced: Array[int] = []
	LapSpy_map_props.lap("map_props:36")
	var ordinary: Array[int] = []
	LapSpy_map_props.lap("map_props:37")
	var murals: Array[int] = []
	LapSpy_map_props.lap("map_props:38")
	for index: int in items.size():
		LapSpy_map_props.lap("map_props:39")
		var item := items[index]
		LapSpy_map_props.lap("map_props:40")
		if item.has("art"):
			LapSpy_map_props.lap("map_props:41")
			continue
		LapSpy_map_props.lap("map_props:42")
		if item.has("at"):
			LapSpy_map_props.lap("map_props:43")
			order.append(index)
		elif PropNames.kind_of(str(item["prop"])) == PropWallArt.MURAL:
			LapSpy_map_props.lap("map_props:45")
			murals.append(index)
		elif PropPlan.spaced(item):
			LapSpy_map_props.lap("map_props:47")
			spaced.append(index)
		else:
			LapSpy_map_props.lap("map_props:49")
			ordinary.append(index)
	LapSpy_map_props.lap("map_props:50")
	order.append_array(spaced)
	LapSpy_map_props.lap("map_props:51")
	order.append_array(ordinary)
	LapSpy_map_props.lap("map_props:52")
	order.append_array(murals)
	LapSpy_map_props.lap("map_props:53")
	return order

static func each_hold_first(items: Array[Dictionary], order: Array[int]) -> void:
	LapSpy_map_props.lap("map_props:56")
	var places: Array[int] = []
	LapSpy_map_props.lap("map_props:57")
	var firsts: Array[int] = []
	LapSpy_map_props.lap("map_props:58")
	var repeats: Array[int] = []
	LapSpy_map_props.lap("map_props:59")
	var seen: Dictionary = {}
	LapSpy_map_props.lap("map_props:60")
	for place: int in order.size():
		LapSpy_map_props.lap("map_props:61")
		var name: String = str(items[order[place]]["prop"])
		LapSpy_map_props.lap("map_props:62")
		if not bool(PropNames.kind_row(PropNames.kind_of(name)).get("holds", false)):
			LapSpy_map_props.lap("map_props:63")
			continue
		LapSpy_map_props.lap("map_props:64")
		places.append(place)
		LapSpy_map_props.lap("map_props:65")
		(repeats if seen.has(name) else firsts).append(order[place])
		LapSpy_map_props.lap("map_props:66")
		seen[name] = true
	LapSpy_map_props.lap("map_props:67")
	firsts.append_array(repeats)
	LapSpy_map_props.lap("map_props:68")
	for index: int in places.size():
		LapSpy_map_props.lap("map_props:69")
		order[places[index]] = firsts[index]

static func web_seat(room: MapRoomView, spec: Dictionary, taken: Array[Vector3], webbed: Array[Vector3], share: bool, side: int, toward: String,
		near: Vector3 = Vector3.INF) -> Dictionary:
	LapSpy_map_props.lap("map_props:73")
	var slot: Dictionary = CaveWebSeats.take(room, spec, taken, side, toward, near)
	LapSpy_map_props.lap("map_props:74")
	if slot.is_empty() and share:
		LapSpy_map_props.lap("map_props:75")
		slot = CaveWebSeats.take(room, spec, taken.filter(func(circle: Vector3) -> bool: return not webbed.has(circle)), side, toward, near)
	LapSpy_map_props.lap("map_props:76")
	return slot

static func lay_exact(group: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, item: Dictionary, fates: Dictionary = {},
		taken: Array[Vector3] = [], webbed: Array[Vector3] = [], unplaced: Array[String] = [], moved: Dictionary = {}) -> Node3D:
	LapSpy_map_props.lap("map_props:80")
	var name: String = str(item["prop"])
	LapSpy_map_props.lap("map_props:81")
	var kind: String = PropNames.kind_of(name)
	LapSpy_map_props.lap("map_props:82")
	var kind_spec: Dictionary = PropNames.kind_row(kind)
	LapSpy_map_props.lap("map_props:83")
	var own: Array = kind_spec.get("pieces", [])
	LapSpy_map_props.lap("map_props:84")
	var pieces: Array = []
	LapSpy_map_props.lap("map_props:85")
	for index: int in range((item["pieces"] as Array).size()):
		LapSpy_map_props.lap("map_props:86")
		var piece: Dictionary = {"piece": str(item["pieces"][index])}
		LapSpy_map_props.lap("map_props:87")
		if index < own.size() and own[index] is Dictionary:
			LapSpy_map_props.lap("map_props:88")
			for key: String in EXACT_PIECE_KEYS:
				LapSpy_map_props.lap("map_props:89")
				if (own[index] as Dictionary).has(key):
					LapSpy_map_props.lap("map_props:90")
					piece[key] = own[index][key]
		LapSpy_map_props.lap("map_props:91")
		if str(item["tint"]) != "none":
			LapSpy_map_props.lap("map_props:92")
			piece["tint"] = str(item["tint"])
		LapSpy_map_props.lap("map_props:93")
		if piece.has("mound"):
			LapSpy_map_props.lap("map_props:94")
			piece["mound"] = PropNames.appearance_of(name)
		LapSpy_map_props.lap("map_props:95")
		pieces.append(piece)
	LapSpy_map_props.lap("map_props:96")
	var resolved: Dictionary = PropAnchor.resolve(item, room, catalogue, overlay)
	LapSpy_map_props.lap("map_props:97")
	if resolved.is_empty():
		LapSpy_map_props.lap("map_props:98")
		fates[str(item["id"])] = "exact anchor did not resolve"
		LapSpy_map_props.lap("map_props:99")
		return null
	LapSpy_map_props.lap("map_props:100")
	var slot: Dictionary = {"position": resolved["position"], "yaw": resolved["yaw"], "side": resolved["side"], "exact": true, "hung": resolved["hung"]}
	LapSpy_map_props.lap("map_props:101")
	var spec: Dictionary = {"place": str(item["anchor"]), "pieces": pieces, "footprint": float(kind_spec.get("footprint", 0.5))}
	LapSpy_map_props.lap("map_props:102")
	var strung: bool = str(item["anchor"]) == "floor" and bool(kind_spec.get("holds", false)) and PropNames.appearance_of(name) != "ground" and room != null and room.has_meta(CaveRoomField.SHELL)
	LapSpy_map_props.lap("map_props:103")
	if strung:
		LapSpy_map_props.lap("map_props:104")
		var seat_slot: Dictionary = web_seat(room, kind_spec, taken, webbed, true, -1, PropNames.side_of(name), resolved["position"])
		LapSpy_map_props.lap("map_props:105")
		if seat_slot.is_empty():
			LapSpy_map_props.lap("map_props:106")
			PropAmounts.unplaced(item, name, unplaced, fates, CaveWebSeats.why_none(room, kind_spec, -1, PropNames.side_of(name), resolved["position"]))
			LapSpy_map_props.lap("map_props:107")
			return null
		LapSpy_map_props.lap("map_props:108")
		slot.merge(seat_slot, true)
	LapSpy_map_props.lap("map_props:109")
	var holder: Node3D = place(group, spec, "", PropLooks.tagged_slot(slot, item, room), room)
	LapSpy_map_props.lap("map_props:110")
	var extent: AABB = extent_of(holder)
	LapSpy_map_props.lap("map_props:111")
	if extent.size.y <= 0.0:
		LapSpy_map_props.lap("map_props:112")
		push_error("MapProps: the exact hand item %s of room %s draws nothing (pieces %s)" % [item["id"], room.id if room != null else "", item["pieces"]])
		LapSpy_map_props.lap("map_props:113")
		fates[str(item["id"])] = "exact hand item drew no geometry"
		LapSpy_map_props.lap("map_props:114")
		group.remove_child(holder)
		LapSpy_map_props.lap("map_props:115")
		holder.free()
		LapSpy_map_props.lap("map_props:116")
		return null
	LapSpy_map_props.lap("map_props:117")
	var first: Dictionary = pieces[0]
	LapSpy_map_props.lap("map_props:118")
	var sunk: bool = first.has("mound")
	LapSpy_map_props.lap("map_props:119")
	if not sunk:
		LapSpy_map_props.lap("map_props:120")
		fit_exact(holder, extent)
	LapSpy_map_props.lap("map_props:121")
	var stood: float = MoundModel.rise_of(PropNames.appearance_of(name)) if sunk else extent.size.y
	LapSpy_map_props.lap("map_props:122")
	holder.scale = Vector3.ONE * (float(item["height"]) / stood)
	LapSpy_map_props.lap("map_props:123")
	mark(holder, kind, name, PropNames.appearance_of(name), -1, item, float(spec["footprint"]), "")
	LapSpy_map_props.lap("map_props:124")
	holder.set_meta("pinned", true)
	LapSpy_map_props.lap("map_props:125")
	holder.set_meta("exact", true)
	LapSpy_map_props.lap("map_props:126")
	holder.set_meta(ANCHOR_META, str(item["anchor"]))
	LapSpy_map_props.lap("map_props:127")
	if bool(resolved["hung"]):
		LapSpy_map_props.lap("map_props:128")
		holder.set_meta("hung", true)
	LapSpy_map_props.lap("map_props:129")
	if strung:
		LapSpy_map_props.lap("map_props:130")
		var drawn: float = string_up(holder, slot, float(item["height"]))
		LapSpy_map_props.lap("map_props:131")
		if drawn < float(item["height"]):
			LapSpy_map_props.lap("map_props:132")
			moved[str(item["id"])] = "hung %.2f m high, authored %.2f m: its seat on the rock holds no more" % [drawn, float(item["height"])]
	else:
		LapSpy_map_props.lap("map_props:134")
		PropAnchor.meet_the_rock(holder, str(item["anchor"]), room, group, float(item.get("facing", 0.0)))
	LapSpy_map_props.lap("map_props:135")
	return holder

static func string_up(holder: Node3D, slot: Dictionary, wanted: float) -> float:
	LapSpy_map_props.lap("map_props:138")
	var fitted: AABB = extent_of(holder)
	LapSpy_map_props.lap("map_props:139")
	var top: float = float(slot["hang_top"])
	LapSpy_map_props.lap("map_props:140")
	var tallest: float = top - float(slot.get("hang_clear", 0.0)) if top > 0.0 else RoomObjectView.COBWEB_HEIGHT
	LapSpy_map_props.lap("map_props:141")
	top = top if top > 0.0 else RoomObjectView.COBWEB_TOP
	LapSpy_map_props.lap("map_props:142")
	var drawn: float = minf(wanted, tallest)
	LapSpy_map_props.lap("map_props:143")
	holder.scale = Vector3.ONE * (drawn / fitted.size.y)
	LapSpy_map_props.lap("map_props:144")
	for child: Node in holder.get_children():
		LapSpy_map_props.lap("map_props:145")
		if child is Node3D:
			LapSpy_map_props.lap("map_props:146")
			(child as Node3D).position += Vector3(-fitted.get_center().x, (top - drawn) / holder.scale.y, -fitted.position.z)
	LapSpy_map_props.lap("map_props:147")
	holder.set_meta("extent", extent_of(holder))
	LapSpy_map_props.lap("map_props:148")
	holder.set_meta(STRUNG, true)
	LapSpy_map_props.lap("map_props:149")
	return drawn

static func fit_exact(holder: Node3D, extent: AABB) -> void:
	LapSpy_map_props.lap("map_props:152")
	for child: Node in holder.get_children():
		LapSpy_map_props.lap("map_props:153")
		if child is Node3D:
			LapSpy_map_props.lap("map_props:154")
			(child as Node3D).position -= Vector3(0.0, extent.position.y, 0.0)
	LapSpy_map_props.lap("map_props:155")
	holder.set_meta("extent", extent_of(holder))

const ANCHOR_META: String = "anchor"
const CATALOGUE_META: StringName = &"props_catalogue"
const STRUNG: StringName = &"strung"
const EXACT_PIECE_KEYS: Array[String] = ["dx", "dy", "dz", "yaw", "roll", "height", "width", "stretch", "centred", "mound"]

const ROCK_KINDS: Array[String] = ["boulder"]

static func rock_item(item: Dictionary) -> bool:
	LapSpy_map_props.lap("map_props:165")
	var name: String = str(item["prop"])
	LapSpy_map_props.lap("map_props:166")
	return NatureKit.is_rock(name) if item["origin"] == "seeded" else PropNames.kind_of(name) in ROCK_KINDS

static func carried(items: Array[Dictionary]) -> Dictionary:
	LapSpy_map_props.lap("map_props:169")
	var carriers: Dictionary = {}
	LapSpy_map_props.lap("map_props:170")
	var taken: Dictionary = {}
	LapSpy_map_props.lap("map_props:171")
	for index: int in range(items.size()):
		LapSpy_map_props.lap("map_props:172")
		if items[index]["origin"] == "seeded" or taken.has(index):
			LapSpy_map_props.lap("map_props:173")
			continue
		LapSpy_map_props.lap("map_props:174")
		var spec: Dictionary = PropNames.kind_row(PropNames.kind_of(str(items[index]["prop"])))
		LapSpy_map_props.lap("map_props:175")
		if not spec.get("carries") is Dictionary:
			LapSpy_map_props.lap("map_props:176")
			continue
		LapSpy_map_props.lap("map_props:177")
		for carried_kind: Variant in spec["carries"]:
			LapSpy_map_props.lap("map_props:178")
			if str(carried_kind).begins_with("_"):
				LapSpy_map_props.lap("map_props:179")
				continue
			LapSpy_map_props.lap("map_props:180")
			for other: int in range(items.size()):
				LapSpy_map_props.lap("map_props:181")
				if other == index or taken.has(other) or carriers.has(other) or items[other]["origin"] == "seeded" \
						or PropNames.kind_of(str(items[other]["prop"])) != str(carried_kind):
					LapSpy_map_props.lap("map_props:183")
					continue
				LapSpy_map_props.lap("map_props:184")
				taken[other] = true
				LapSpy_map_props.lap("map_props:185")
				if not carriers.has(index):
					LapSpy_map_props.lap("map_props:186")
					carriers[index] = []
				LapSpy_map_props.lap("map_props:187")
				(carriers[index] as Array).append(str(carried_kind))
				LapSpy_map_props.lap("map_props:188")
				break
	LapSpy_map_props.lap("map_props:189")
	return {"carriers": carriers, "carried": taken}

static func arrange(group: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, items: Array[Dictionary], kind: String,
		spec: Dictionary, name: String, item: Dictionary, index: int, taken: Array[Vector3], firm: Array[Vector3], records: Array[Dictionary]) -> int:
	LapSpy_map_props.lap("map_props:193")
	var text: String = str(RoomWords.room_texts(catalogue, room.id)["description"])
	LapSpy_map_props.lap("map_props:194")
	var told: String = ""
	LapSpy_map_props.lap("map_props:195")
	var told_count: int = 0
	LapSpy_map_props.lap("map_props:196")
	for other: Dictionary in items:
		LapSpy_map_props.lap("map_props:197")
		if other["origin"] != "seeded" and PropNames.kind_of(str(other["prop"])) == kind and str(other["origin"]) != "words":
			LapSpy_map_props.lap("map_props:198")
			text += ". " + RoomWords.normalize(str(other.get("evidence", "")))
			LapSpy_map_props.lap("map_props:199")
			if other.has("where"):
				LapSpy_map_props.lap("map_props:200")
				told += " " + RoomWords.normalize(str(other["where"]))
			LapSpy_map_props.lap("map_props:201")
			told_count = maxi(told_count, int(other.get("n", 0)))
	LapSpy_map_props.lap("map_props:202")
	var counted: int = told_count
	LapSpy_map_props.lap("map_props:203")
	var set_of: Dictionary = spec["arranged"] if spec["arranged"] is Dictionary else {}
	LapSpy_map_props.lap("map_props:204")
	told_count = maxi(told_count, PropAmounts.arranged_count(items, kind, spec, set_of, room, catalogue, item))
	LapSpy_map_props.lap("map_props:205")
	var plan: Dictionary = PropArrangement.read(text) if set_of.is_empty() \
		else PropArrangement.read(text, str(set_of["words"]), str(set_of["plural"]))
	LapSpy_map_props.lap("map_props:207")
	plan["stated"] = maxi(counted, int(plan["count"]))
	LapSpy_map_props.lap("map_props:208")
	if not told.strip_edges().is_empty():
		LapSpy_map_props.lap("map_props:209")
		var placed_by: Dictionary = PropArrangement.place_of(told, true)
		LapSpy_map_props.lap("map_props:210")
		if not str(placed_by["kind"]).is_empty():
			LapSpy_map_props.lap("map_props:211")
			plan["kind"] = placed_by["kind"]
			LapSpy_map_props.lap("map_props:212")
			plan["toward"] = placed_by["toward"]
			LapSpy_map_props.lap("map_props:213")
			plan["named"] = true
	LapSpy_map_props.lap("map_props:214")
	if told_count > 0:
		LapSpy_map_props.lap("map_props:215")
		plan["count"] = told_count
		LapSpy_map_props.lap("map_props:216")
		plan["plural"] = bool(plan["plural"]) or told_count > 1
		LapSpy_map_props.lap("map_props:217")
		plan["named"] = true
	LapSpy_map_props.lap("map_props:218")
	if not set_of.is_empty():
		LapSpy_map_props.lap("map_props:219")
		return arrange_along(group, room, catalogue, overlay, kind, spec, set_of, plan, name, item, index, taken, firm, records)
	LapSpy_map_props.lap("map_props:220")
	var piled: bool = (spec.get("appearances", {}) as Dictionary).has("pier") and room.terrain in Vocab.terrain("water_and_under") \
			and PropArrangement.pier_words(told, "%s %s" % [RoomWords.room_texts(catalogue, room.id)["name"], text])
	LapSpy_map_props.lap("map_props:222")
	if piled:
		LapSpy_map_props.lap("map_props:223")
		if told_count == 0:
			LapSpy_map_props.lap("map_props:224")
			told_count = PiecePlacer.pieces(PropAmounts.of(item), int(spec.get("max", 1)), PropAmounts.cells_of(room, catalogue),
				PropAmounts.seed_of(OverlayKeys.stable_key(catalogue, room.id), item))
		LapSpy_map_props.lap("map_props:226")
		if told_count < 2:
			LapSpy_map_props.lap("map_props:227")
			return -1
		LapSpy_map_props.lap("map_props:228")
		plan["count"] = told_count
		LapSpy_map_props.lap("map_props:229")
		plan["kind"] = "pier"
	elif not bool(plan["named"]) or room.terrain in Vocab.terrain("water_and_under") \
			or (room.sky == BakedRooms.OPEN and not room.terrain in ["CITY", "INDOORS"]):
		LapSpy_map_props.lap("map_props:232")
		return -1
	LapSpy_map_props.lap("map_props:233")
	var walled: Array[bool] = []
	LapSpy_map_props.lap("map_props:234")
	var open: Array[bool] = []
	LapSpy_map_props.lap("map_props:235")
	var wide: Array[bool] = []
	LapSpy_map_props.lap("map_props:236")
	for side: int in range(4):
		LapSpy_map_props.lap("map_props:237")
		var closure: Dictionary = BakedEdges.closure_on(catalogue, room.id, side)
		LapSpy_map_props.lap("map_props:238")
		open.append((side < room.open_sides.size() and room.open_sides[side]) or bool(closure["opening"]))
		LapSpy_map_props.lap("map_props:239")
		walled.append(side < room.open_sides.size() and room.boundary_styles[side] != "none"
			and RoomSides.walled(room, side, open[side], room.doors.has(Grid.SIDES[side]) or bool(closure["door"])))
		LapSpy_map_props.lap("map_props:241")
		wide.append(side < room.wide_sides.size() and room.wide_sides[side])
	LapSpy_map_props.lap("map_props:242")
	var rect: Vector2 = RectIndex.authored_rect(catalogue.layout, room.id).size
	LapSpy_map_props.lap("map_props:243")
	var small: bool = minf(rect.x, rect.y) < PropArrangement.SMALL or room.scale.x < PropArrangement.SMALL
	LapSpy_map_props.lap("map_props:244")
	var spots: Array[Dictionary] = PropArrangement.pier(told_count, open, text, catalogue.layout.dims_of(room.id)) if piled \
		else PropArrangement.spots(plan, room.normals, walled, open, wide, small, catalogue.layout.dims_of(room.id))
	LapSpy_map_props.lap("map_props:246")
	if spots.is_empty():
		LapSpy_map_props.lap("map_props:247")
		return 0
	LapSpy_map_props.lap("map_props:248")
	var appearance: String = "pier" if piled else PropLooks.culture_appearance(spec, PropNames.appearance_of(name), room.things_culture)
	LapSpy_map_props.lap("map_props:249")
	var radius: float = float(spec.get("footprint", 0.5))
	LapSpy_map_props.lap("map_props:250")
	var stretch: Vector2 = catalogue.layout.dims_of(room.id)
	LapSpy_map_props.lap("map_props:251")
	var standing: Array[Dictionary] = standing_at(room, spots, spec, radius, taken, stretch, false)
	LapSpy_map_props.lap("map_props:252")
	var held_as: Dictionary = spec
	LapSpy_map_props.lap("map_props:253")
	var wanted: int = 0 if piled else int(plan["stated"])
	LapSpy_map_props.lap("map_props:254")
	if wanted > 1 and standing.size() < wanted:
		LapSpy_map_props.lap("map_props:255")
		plan["round"] = WordLists.rx("prop_arrangement.ROUND_ROOM").search(text) != null
		LapSpy_map_props.lap("map_props:256")
		var narrow: float = minf(radius, PropArrangement.ARRANGED_WIDEST * 0.5)
		LapSpy_map_props.lap("map_props:257")
		var slender: Dictionary = spec.merged({"footprint": narrow}, true)
		LapSpy_map_props.lap("map_props:258")
		var more: Array[Dictionary] = PropArrangement.fullest(PropArrangement.fuller(plan, room.normals, walled, open, wide, stretch), wanted,
			func(layout: Array) -> Array[Dictionary]: return standing_at(room, layout, slender, narrow, taken, stretch, true))
		LapSpy_map_props.lap("map_props:260")
		if more.size() > standing.size():
			LapSpy_map_props.lap("map_props:261")
			standing = more
			LapSpy_map_props.lap("map_props:262")
			radius = narrow
			LapSpy_map_props.lap("map_props:263")
			held_as = slender
	LapSpy_map_props.lap("map_props:264")
	var stood: int = 0
	LapSpy_map_props.lap("map_props:265")
	for slot: Dictionary in standing:
		LapSpy_map_props.lap("map_props:266")
		var holder: Node3D = place(group, spec, appearance, PropLooks.tagged_slot(slot, item, room), room)
		LapSpy_map_props.lap("map_props:267")
		var column := own_pillar(holder, room, catalogue, text) if not piled else null
		LapSpy_map_props.lap("map_props:268")
		if column != null:
			LapSpy_map_props.lap("map_props:269")
			room.loose_hall_columns.append(holder.position)
		LapSpy_map_props.lap("map_props:270")
		if not piled:
			LapSpy_map_props.lap("map_props:271")
			reach_ceiling(holder, room, catalogue, overlay, column)
		LapSpy_map_props.lap("map_props:272")
		if column == null:
			LapSpy_map_props.lap("map_props:273")
			PropArrangement.slim(holder)
		LapSpy_map_props.lap("map_props:274")
		holder.name = kind
		LapSpy_map_props.lap("map_props:275")
		holder.set_meta("name", name)
		LapSpy_map_props.lap("map_props:276")
		holder.set_meta("kind", kind)
		LapSpy_map_props.lap("map_props:277")
		holder.set_meta("appearance", appearance)
		LapSpy_map_props.lap("map_props:278")
		holder.set_meta("index", index)
		LapSpy_map_props.lap("map_props:279")
		holder.set_meta("item", item["id"])
		LapSpy_map_props.lap("map_props:280")
		holder.set_meta("origin", item["origin"])
		LapSpy_map_props.lap("map_props:281")
		holder.set_meta("evidence", str(item.get("evidence", "")))
		LapSpy_map_props.lap("map_props:282")
		holder.set_meta("authored", bool(item["authored"]))
		LapSpy_map_props.lap("map_props:283")
		holder.set_meta("pinned", false)
		LapSpy_map_props.lap("map_props:284")
		holder.set_meta("footprint", radius)
		LapSpy_map_props.lap("map_props:285")
		holder.set_meta("scenery", false)
		LapSpy_map_props.lap("map_props:286")
		holder.set_meta("movable", false)
		LapSpy_map_props.lap("map_props:287")
		holder.set_meta("arranged", str(plan["kind"]))
		LapSpy_map_props.lap("map_props:288")
		taken.append_array(PropSlots.footprints(held_as, slot))
		LapSpy_map_props.lap("map_props:289")
		firm.append_array(PropSlots.footprints(held_as, slot))
		LapSpy_map_props.lap("map_props:290")
		records.append({"name": name, "kind": kind, "position": slot["position"], "yaw": slot["yaw"], "place": "arranged",
			"index": index, "item": item["id"], "origin": item["origin"], "pinned": false})
		LapSpy_map_props.lap("map_props:292")
		stood += 1
	LapSpy_map_props.lap("map_props:293")
	if stood > 0:
		LapSpy_map_props.lap("map_props:294")
		for label: String in TerrainDressing.PILLAR_BATCHES:
			LapSpy_map_props.lap("map_props:295")
			var ruled: Node = room.get_node_or_null(label)
			LapSpy_map_props.lap("map_props:296")
			if ruled != null:
				LapSpy_map_props.lap("map_props:297")
				room.remove_child(ruled)
				LapSpy_map_props.lap("map_props:298")
				ruled.free()
		LapSpy_map_props.lap("map_props:299")
		group.set_meta("arranged_" + kind, plan)
	LapSpy_map_props.lap("map_props:300")
	return stood

static func standing_at(room: MapRoomView, spots: Array, spec: Dictionary, radius: float, taken: Array[Vector3], stretch: Vector2,
		apart: bool) -> Array[Dictionary]:
	LapSpy_map_props.lap("map_props:304")
	var held: Array[Vector3] = taken.duplicate()
	LapSpy_map_props.lap("map_props:305")
	var area: ActiveArea = RoomArea.dressing_of(room)
	LapSpy_map_props.lap("map_props:306")
	var ramps: Array[Rect2] = []
	LapSpy_map_props.lap("map_props:307")
	if apart:
		LapSpy_map_props.lap("map_props:308")
		for flight: BedStair.Flight in BedStair.flights(room.ground_facts.relief):
			LapSpy_map_props.lap("map_props:309")
			var space: AABB = flight.space()
			LapSpy_map_props.lap("map_props:310")
			ramps.append(Rect2(space.position.x, space.position.z, space.size.x, space.size.z))
	LapSpy_map_props.lap("map_props:311")
	var found: Array[Dictionary] = []
	LapSpy_map_props.lap("map_props:312")
	for spot: Dictionary in spots:
		LapSpy_map_props.lap("map_props:313")
		var slot: Dictionary = spot.duplicate()
		LapSpy_map_props.lap("map_props:314")
		var clear: Vector3 = CaveRoomField.clear_of_rock(room, slot["position"], radius)
		LapSpy_map_props.lap("map_props:315")
		if clear == Vector3.INF or ((apart or clear != slot["position"]) and not PropSlots.unoccupied(clear, radius, held)):
			LapSpy_map_props.lap("map_props:316")
			continue
		LapSpy_map_props.lap("map_props:317")
		slot["position"] = clear
		LapSpy_map_props.lap("map_props:318")
		if PropSlots.in_stairwell(room, clear, radius):
			LapSpy_map_props.lap("map_props:319")
			continue
		LapSpy_map_props.lap("map_props:320")
		if apart and (area.on_way(clear, radius) or KeptClear.in_wells(ramps, clear, radius) or found.any(func(other: Dictionary) -> bool:
				var theirs: Vector3 = other["position"]
				var from: Vector3 = theirs - clear
				return Vector2(from.x * stretch.x, from.z * stretch.y).length() < PropArrangement.APART)):
			LapSpy_map_props.lap("map_props:324")
			continue
		LapSpy_map_props.lap("map_props:325")
		held.append_array(PropSlots.footprints(spec, slot))
		LapSpy_map_props.lap("map_props:326")
		found.append(slot)
	LapSpy_map_props.lap("map_props:327")
	return found

static func arrange_along(group: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, spec: Dictionary,
		set_of: Dictionary, plan: Dictionary, name: String, item: Dictionary, index: int, taken: Array[Vector3], firm: Array[Vector3],
		records: Array[Dictionary]) -> int:
	LapSpy_map_props.lap("map_props:332")
	if not bool(plan["named"]) or not bool(plan["plural"]) or str(plan["kind"]) != "walls" \
			or (room.sky == BakedRooms.OPEN and not room.terrain in ["CITY", "INDOORS"]):
		LapSpy_map_props.lap("map_props:334")
		return -1
	LapSpy_map_props.lap("map_props:335")
	var rect: Vector2 = RectIndex.authored_rect(catalogue.layout, room.id).size
	LapSpy_map_props.lap("map_props:336")
	var small: bool = minf(rect.x, rect.y) < PropArrangement.SMALL or room.scale.x < PropArrangement.SMALL
	LapSpy_map_props.lap("map_props:337")
	var each: int = maxi(int(set_of.get("each", 2)) - int(small), 1)
	LapSpy_map_props.lap("map_props:338")
	var most: int = int(set_of.get("most", 6))
	LapSpy_map_props.lap("map_props:339")
	var dims: Vector2 = catalogue.layout.dims_of(room.id)
	LapSpy_map_props.lap("map_props:340")
	var grow := Vector3(maxf(dims.x, 1.0), 1.0, maxf(dims.y, 1.0))
	LapSpy_map_props.lap("map_props:341")
	if int(plan["count"]) > 1:
		LapSpy_map_props.lap("map_props:342")
		most = mini(int(plan["count"]), PropArrangement.MOST)
		LapSpy_map_props.lap("map_props:343")
		each = maxi(each, ceili(most / 2.0)) if most > each * 2 else each
	elif maxf(grow.x, grow.z) > 1.0:
		LapSpy_map_props.lap("map_props:345")
		most = mini(roundi(most * maxf(grow.x, grow.z)), PropArrangement.MOST)
	LapSpy_map_props.lap("map_props:346")
	var had: Array[int] = [group.get_child_count(), taken.size(), firm.size(), records.size()]
	LapSpy_map_props.lap("map_props:347")
	var lay: Callable = func(per: int) -> int:
		LapSpy_map_props.lap("map_props:348")
		while group.get_child_count() > had[0]:
			LapSpy_map_props.lap("map_props:349")
			var dropped: Node = group.get_child(had[0])
			LapSpy_map_props.lap("map_props:350")
			group.remove_child(dropped)
			LapSpy_map_props.lap("map_props:351")
			dropped.free()
		LapSpy_map_props.lap("map_props:352")
		taken.resize(had[1])
		LapSpy_map_props.lap("map_props:353")
		firm.resize(had[2])
		LapSpy_map_props.lap("map_props:354")
		records.resize(had[3])
		LapSpy_map_props.lap("map_props:355")
		return _along_walls(group, room, catalogue, kind, spec, most, per, name, item, index, taken, firm, records)
	LapSpy_map_props.lap("map_props:356")
	var stood: int = lay.call(each)
	LapSpy_map_props.lap("map_props:357")
	var wanted: int = mini(int(plan["stated"]), most)
	LapSpy_map_props.lap("map_props:358")
	if int(plan["stated"]) > 1 and stood < wanted:
		LapSpy_map_props.lap("map_props:359")
		var best: int = stood
		LapSpy_map_props.lap("map_props:360")
		var best_each: int = each
		LapSpy_map_props.lap("map_props:361")
		for per: int in range(each + 1, each + PropArrangement.DENSEST):
			LapSpy_map_props.lap("map_props:362")
			var now: int = lay.call(per)
			LapSpy_map_props.lap("map_props:363")
			if now > best:
				LapSpy_map_props.lap("map_props:364")
				best = now
				LapSpy_map_props.lap("map_props:365")
				best_each = per
			LapSpy_map_props.lap("map_props:366")
			if now >= wanted:
				LapSpy_map_props.lap("map_props:367")
				break
		LapSpy_map_props.lap("map_props:368")
		stood = lay.call(best_each)
	LapSpy_map_props.lap("map_props:369")
	if stood > 0:
		LapSpy_map_props.lap("map_props:370")
		group.set_meta("arranged_" + kind, plan)
	LapSpy_map_props.lap("map_props:371")
	return stood if stood > 0 else -1

static func _along_walls(group: Node3D, room: MapRoomView, catalogue: MapCatalogue, kind: String, spec: Dictionary, most: int, each: int,
		name: String, item: Dictionary, index: int, taken: Array[Vector3], firm: Array[Vector3], records: Array[Dictionary]) -> int:
	LapSpy_map_props.lap("map_props:375")
	var dims: Vector2 = catalogue.layout.dims_of(room.id)
	LapSpy_map_props.lap("map_props:376")
	var grow := Vector3(maxf(dims.x, 1.0), 1.0, maxf(dims.y, 1.0))
	LapSpy_map_props.lap("map_props:377")
	var radius: float = float(spec.get("footprint", 0.5))
	LapSpy_map_props.lap("map_props:378")
	var backs: Array[float] = PropSlots.room_backs(room, spec)
	LapSpy_map_props.lap("map_props:379")
	var appearance: String = PropLooks.culture_appearance(spec, PropNames.appearance_of(name), room.things_culture)
	LapSpy_map_props.lap("map_props:380")
	var by_side: Array[Array] = []
	LapSpy_map_props.lap("map_props:381")
	var closures: Array[Dictionary] = []
	LapSpy_map_props.lap("map_props:382")
	for side: int in range(4):
		LapSpy_map_props.lap("map_props:383")
		var slots: Array[Dictionary] = []
		LapSpy_map_props.lap("map_props:384")
		var closure: Dictionary = BakedEdges.closure_on(catalogue, room.id, side)
		LapSpy_map_props.lap("map_props:385")
		var open: bool = (side < room.open_sides.size() and room.open_sides[side]) or bool(closure["opening"])
		LapSpy_map_props.lap("map_props:386")
		closures.append(closure.merged({"opening": open}, true))
		LapSpy_map_props.lap("map_props:387")
		if side < room.boundary_styles.size() and (room.boundary_styles[side] != "none" or room.bridge) \
				and RoomSides.walled(room, side, open, room.doors.has(Grid.SIDES[side]) or bool(closure["door"])):
			LapSpy_map_props.lap("map_props:389")
			var normal: Vector3 = room.normals[side]
			LapSpy_map_props.lap("map_props:390")
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			LapSpy_map_props.lap("map_props:391")
			var rough: bool = room.boundary_styles[side] != "stone" or not room.cave_sides[side].is_empty() or room.cave
			LapSpy_map_props.lap("map_props:392")
			var wide: bool = side < room.wide_sides.size() and room.wide_sides[side]
			LapSpy_map_props.lap("map_props:393")
			var longer: float = absf(tangent.dot(grow))
			LapSpy_map_props.lap("map_props:394")
			var inset: float = PropSlots.ROUGH_INSET if rough else PropSlots.WALL_INSET
			LapSpy_map_props.lap("map_props:395")
			var keep: float = CaveRoomField.WALL_KEEP
			LapSpy_map_props.lap("map_props:396")
			if str(spec.get("place", "edge")) != "wall":
				LapSpy_map_props.lap("map_props:397")
				inset = maxf(inset, radius + 0.3)
				LapSpy_map_props.lap("map_props:398")
				keep = maxf(keep, radius + 0.3)
			LapSpy_map_props.lap("map_props:399")
			for offset: float in PropArrangement.along_side(each if longer <= 1.0 else roundi(each * longer), open, wide):
				LapSpy_map_props.lap("map_props:400")
				var clear := PropSlots.beside_pier(room, side, offset, radius)
				LapSpy_map_props.lap("map_props:401")
				var slot: Dictionary = PropSlots.wall_slot(room, normal, clear, maxf(inset / absf(normal.dot(grow)), 0.0 if rough else backs[side]), {"side": side, "lane_ok": true}, keep)
				LapSpy_map_props.lap("map_props:402")
				if not slot.is_empty():
					LapSpy_map_props.lap("map_props:403")
					slots.append(slot)
		LapSpy_map_props.lap("map_props:404")
		by_side.append(slots)
	LapSpy_map_props.lap("map_props:405")
	var queue: Array[Dictionary] = PropSlots.in_turn(by_side, maxf(grow.x, grow.z) > 1.0)
	LapSpy_map_props.lap("map_props:406")
	var stood: int = 0
	LapSpy_map_props.lap("map_props:407")
	while stood < most and not queue.is_empty():
		LapSpy_map_props.lap("map_props:408")
		var slot: Dictionary = queue.pop_front()
		LapSpy_map_props.lap("map_props:409")
		var holder: Node3D = null
		LapSpy_map_props.lap("map_props:410")
		if slot.has("refused"):
			LapSpy_map_props.lap("map_props:411")
			holder = PropSlots.reseat(group, spec, appearance, slot, item, room, taken, records, catalogue)
		elif PropSlots.clear_of_opening(room, [], slot, radius) and not PropSlots.way_through(room, slot["side"]) and not PropSlots.in_stairwell(room, slot["position"], radius) \
				and unoccupied_by(PropSlots.footprints(spec, slot), taken):
			LapSpy_map_props.lap("map_props:414")
			holder = PropSlots.tried(group, spec, appearance, slot, item, room)
			LapSpy_map_props.lap("map_props:415")
			if holder != null and PropSlots.reaches_way(catalogue, room, holder):
				LapSpy_map_props.lap("map_props:416")
				queue.append(slot.merged({"refused": true}))
				LapSpy_map_props.lap("map_props:417")
				holder.free()
				LapSpy_map_props.lap("map_props:418")
				continue
		LapSpy_map_props.lap("map_props:419")
		if holder == null:
			LapSpy_map_props.lap("map_props:420")
			continue
		LapSpy_map_props.lap("map_props:421")
		if not holder.has_meta("hung"):
			LapSpy_map_props.lap("map_props:422")
			seat(holder, room)
		LapSpy_map_props.lap("map_props:423")
		mark(holder, kind, name, appearance, index, item, radius, "walls")
		LapSpy_map_props.lap("map_props:424")
		taken.append_array(PropSlots.footprints(spec, slot))
		LapSpy_map_props.lap("map_props:425")
		firm.append_array(PropSlots.footprints(spec, slot))
		LapSpy_map_props.lap("map_props:426")
		records.append({"name": name, "kind": kind, "position": slot["position"], "yaw": slot["yaw"], "place": "arranged",
			"index": index, "item": item["id"], "origin": item["origin"], "pinned": false})
		LapSpy_map_props.lap("map_props:428")
		HungSeat.keep(holder, records[-1], spec, slot, closures, taken)
		LapSpy_map_props.lap("map_props:429")
		stood += 1
	LapSpy_map_props.lap("map_props:430")
	return stood

static func unoccupied_by(wanted: Array[Vector3], taken: Array[Vector3]) -> bool:
	LapSpy_map_props.lap("map_props:433")
	for circle: Vector3 in wanted:
		LapSpy_map_props.lap("map_props:434")
		if not PropSlots.unoccupied(Vector3(circle.x, 0.0, circle.y), circle.z, taken):
			LapSpy_map_props.lap("map_props:435")
			return false
	LapSpy_map_props.lap("map_props:436")
	return true

static func mark(holder: Node3D, kind: String, name: String, appearance: String, index: int, item: Dictionary, radius: float, arranged: String) -> void:
	LapSpy_map_props.lap("map_props:439")
	holder.name = kind
	LapSpy_map_props.lap("map_props:440")
	holder.set_meta("name", name)
	LapSpy_map_props.lap("map_props:441")
	holder.set_meta("kind", kind)
	LapSpy_map_props.lap("map_props:442")
	holder.set_meta("appearance", appearance)
	LapSpy_map_props.lap("map_props:443")
	holder.set_meta("index", index)
	LapSpy_map_props.lap("map_props:444")
	holder.set_meta("item", item["id"])
	LapSpy_map_props.lap("map_props:445")
	holder.set_meta("origin", item["origin"])
	LapSpy_map_props.lap("map_props:446")
	holder.set_meta("evidence", str(item.get("evidence", "")))
	LapSpy_map_props.lap("map_props:447")
	holder.set_meta("authored", bool(item["authored"]))
	LapSpy_map_props.lap("map_props:448")
	holder.set_meta("pinned", false)
	LapSpy_map_props.lap("map_props:449")
	holder.set_meta("footprint", radius)
	LapSpy_map_props.lap("map_props:450")
	holder.set_meta("scenery", false)
	LapSpy_map_props.lap("map_props:451")
	holder.set_meta("movable", false)
	LapSpy_map_props.lap("map_props:452")
	holder.set_meta("arranged", arranged)

static func fit_standing(holder: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, item: Dictionary) -> bool:
	LapSpy_map_props.lap("map_props:455")
	var column: DwarvenHall.Column
	LapSpy_map_props.lap("map_props:456")
	if kind == "column" and not item.has("pieces") and DwarvenHall.fitted(room, catalogue):
		LapSpy_map_props.lap("map_props:457")
		var words := RoomWords.normalize(str(item.get("evidence", "")))
		LapSpy_map_props.lap("map_props:458")
		if catalogue.room_table.has(room.id):
			LapSpy_map_props.lap("map_props:459")
			words = str(RoomWords.room_texts(catalogue, room.id)["description"]) + ". " + words
		LapSpy_map_props.lap("map_props:460")
		column = own_pillar(holder, room, catalogue, words)
		LapSpy_map_props.lap("map_props:461")
		if not item.has("at"):
			LapSpy_map_props.lap("map_props:462")
			room.loose_hall_columns.append(holder.position)
	LapSpy_map_props.lap("map_props:463")
	reach_ceiling(holder, room, catalogue, overlay, column)
	LapSpy_map_props.lap("map_props:464")
	return column != null

static func own_pillar(holder: Node3D, room: MapRoomView, catalogue: MapCatalogue, text: String) -> DwarvenHall.Column:
	LapSpy_map_props.lap("map_props:467")
	if room == null:
		LapSpy_map_props.lap("map_props:468")
		return null
	LapSpy_map_props.lap("map_props:469")
	if DwarvenHall.fitted(room, catalogue):
		LapSpy_map_props.lap("map_props:470")
		for child: Node in holder.get_children():
			LapSpy_map_props.lap("map_props:471")
			holder.remove_child(child)
			LapSpy_map_props.lap("map_props:472")
			child.free()
		LapSpy_map_props.lap("map_props:473")
		var column := DwarvenHall.Column.new()
		LapSpy_map_props.lap("map_props:474")
		column.name = "HallColumn"
		LapSpy_map_props.lap("map_props:475")
		var finish := DwarvenHall.finish_of(text)
		LapSpy_map_props.lap("map_props:476")
		column.mesh = DwarvenHall.column(RoomCeiling.standard_edge(), finish)
		LapSpy_map_props.lap("map_props:477")
		column.finish = finish
		LapSpy_map_props.lap("map_props:478")
		var stretch := catalogue.layout.dims_of(room.id)
		LapSpy_map_props.lap("map_props:479")
		var width := minf(DwarvenHall.SHAFT_WIDTH, PropArrangement.ARRANGED_WIDEST * maxf(1.0, minf(stretch.x, stretch.y)))
		LapSpy_map_props.lap("map_props:480")
		var factor := width / DwarvenHall.SHAFT_WIDTH
		LapSpy_map_props.lap("map_props:481")
		column.scale = Vector3(factor, 1, factor)
		LapSpy_map_props.lap("map_props:482")
		holder.add_child(column)
		LapSpy_map_props.lap("map_props:483")
		holder.set_meta("extent", extent_of(holder))
		LapSpy_map_props.lap("map_props:484")
		holder.set_meta("bed", "")
		LapSpy_map_props.lap("map_props:485")
		seat(holder, room)
		LapSpy_map_props.lap("map_props:486")
		return column
	LapSpy_map_props.lap("map_props:487")
	var parts: Array[Mesh] = pillar_parts_of(room, catalogue)
	LapSpy_map_props.lap("map_props:488")
	if not parts.is_empty():
		LapSpy_map_props.lap("map_props:489")
		holder.set_meta("pillar_parts", parts)
		LapSpy_map_props.lap("map_props:490")
		stand_parts(holder, room, parts, parts[0].get_aabb().end.y + parts[1].get_aabb().end.y + parts[2].get_aabb().end.y)
		LapSpy_map_props.lap("map_props:491")
		return null
	LapSpy_map_props.lap("map_props:492")
	if room.wall_kit.is_empty() or WallKits.base(room.wall_kit) != room.masonry or not WallKits.has_piece(room.wall_kit, "pillar"):
		LapSpy_map_props.lap("map_props:493")
		return null
	LapSpy_map_props.lap("map_props:494")
	var mesh: Mesh = CaveKit.mesh("pillar", room.masonry, room.wall_kit, OverlayKeys.stable_key(catalogue, room.id))
	LapSpy_map_props.lap("map_props:495")
	if mesh == null:
		LapSpy_map_props.lap("map_props:496")
		return null
	LapSpy_map_props.lap("map_props:497")
	for child: Node in holder.get_children():
		LapSpy_map_props.lap("map_props:498")
		holder.remove_child(child)
		LapSpy_map_props.lap("map_props:499")
		child.free()
	LapSpy_map_props.lap("map_props:500")
	var node := MeshInstance3D.new()
	LapSpy_map_props.lap("map_props:501")
	node.mesh = mesh
	LapSpy_map_props.lap("map_props:502")
	node.material_override = Palette.loose(room.kit_material(mesh))
	LapSpy_map_props.lap("map_props:503")
	node.scale = Vector3(0.85, 1.0, 0.85)
	LapSpy_map_props.lap("map_props:504")
	node.position = Vector3(-mesh.get_aabb().get_center().x * 0.85, -mesh.get_aabb().position.y, -mesh.get_aabb().get_center().z * 0.85)
	LapSpy_map_props.lap("map_props:505")
	holder.add_child(node)
	LapSpy_map_props.lap("map_props:506")
	holder.set_meta("extent", extent_of(holder))
	LapSpy_map_props.lap("map_props:507")
	holder.set_meta("bed", BED_STONE)
	LapSpy_map_props.lap("map_props:508")
	return null

static func pillar_parts_of(room: MapRoomView, catalogue: MapCatalogue) -> Array[Mesh]:
	LapSpy_map_props.lap("map_props:511")
	if not room.wall_kit.is_empty():
		LapSpy_map_props.lap("map_props:512")
		var of_kit: Array[Mesh] = CaveKit.pillar_parts(room.wall_kit, OverlayKeys.stable_key(catalogue, room.id) if catalogue != null else "")
		LapSpy_map_props.lap("map_props:513")
		if not of_kit.is_empty():
			LapSpy_map_props.lap("map_props:514")
			return of_kit
	LapSpy_map_props.lap("map_props:515")
	if room.built_facts.has_overlay and not room.built_facts.wall_look.is_empty():
		LapSpy_map_props.lap("map_props:516")
		return CaveKit.look_pillar_parts(room.built_facts.wall_look)
	LapSpy_map_props.lap("map_props:517")
	return []

static func stand_parts(holder: Node3D, room: MapRoomView, parts: Array[Mesh], height: float) -> void:
	LapSpy_map_props.lap("map_props:520")
	for child: Node in holder.get_children():
		LapSpy_map_props.lap("map_props:521")
		holder.remove_child(child)
		LapSpy_map_props.lap("map_props:522")
		child.free()
	LapSpy_map_props.lap("map_props:523")
	var middle: Vector3 = parts[0].get_aabb().get_center()
	LapSpy_map_props.lap("map_props:524")
	var worn: Dictionary[Mesh, ShaderMaterial] = {}
	LapSpy_map_props.lap("map_props:525")
	for part: Mesh in parts:
		LapSpy_map_props.lap("map_props:526")
		if not worn.has(part):
			LapSpy_map_props.lap("map_props:527")
			worn[part] = Palette.loose(room.kit_material(part))
	LapSpy_map_props.lap("map_props:528")
	for piece: Array in CaveKit.pillar_stack(parts, height):
		LapSpy_map_props.lap("map_props:529")
		var node := MeshInstance3D.new()
		LapSpy_map_props.lap("map_props:530")
		node.mesh = piece[0]
		LapSpy_map_props.lap("map_props:531")
		node.material_override = worn[node.mesh]
		LapSpy_map_props.lap("map_props:532")
		node.scale = Vector3(0.85, float(piece[2]), 0.85)
		LapSpy_map_props.lap("map_props:533")
		node.position = Vector3(-middle.x * 0.85, float(piece[1]), -middle.z * 0.85)
		LapSpy_map_props.lap("map_props:534")
		holder.add_child(node)
	LapSpy_map_props.lap("map_props:535")
	holder.set_meta("extent", extent_of(holder))
	LapSpy_map_props.lap("map_props:536")
	holder.set_meta("bed", BED_STONE)

static func reach_ceiling(holder: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, column: DwarvenHall.Column) -> void:
	LapSpy_map_props.lap("map_props:539")
	if room == null or catalogue == null or overlay == null or room.sky == BakedRooms.OPEN or room.aloft:
		LapSpy_map_props.lap("map_props:540")
		return
	LapSpy_map_props.lap("map_props:541")
	var extent: AABB = holder.get_meta("extent", AABB())
	LapSpy_map_props.lap("map_props:542")
	if extent.size.y <= 0.0:
		LapSpy_map_props.lap("map_props:543")
		return
	LapSpy_map_props.lap("map_props:544")
	var top := RoomCeiling.height_over(room, catalogue, overlay, holder.position, column != null) - holder.position.y
	LapSpy_map_props.lap("map_props:545")
	if column != null:
		LapSpy_map_props.lap("map_props:546")
		top /= RoomCeiling.scale_of_view(room, catalogue)
	LapSpy_map_props.lap("map_props:547")
	if top < 1.5:
		LapSpy_map_props.lap("map_props:548")
		return
	LapSpy_map_props.lap("map_props:549")
	if holder.has_meta("pillar_parts") or column != null:
		LapSpy_map_props.lap("map_props:550")
		var tall: float = (top + CEILING_INTO) / holder.scale.y
		LapSpy_map_props.lap("map_props:551")
		if room.sky == BakedRooms.ROOFED and BakedRooms.flag(catalogue, room.id, "encloses"):
			LapSpy_map_props.lap("map_props:552")
			tall = minf(tall, extent.end.y)
		LapSpy_map_props.lap("map_props:553")
		if column != null:
			LapSpy_map_props.lap("map_props:554")
			column.mesh = DwarvenHall.column(tall, column.finish)
			LapSpy_map_props.lap("map_props:555")
			holder.set_meta("extent", extent_of(holder))
			LapSpy_map_props.lap("map_props:556")
			return
		LapSpy_map_props.lap("map_props:557")
		var parts: Array[Mesh] = []
		LapSpy_map_props.lap("map_props:558")
		parts.assign(holder.get_meta("pillar_parts"))
		LapSpy_map_props.lap("map_props:559")
		stand_parts(holder, room, parts, tall)
		LapSpy_map_props.lap("map_props:560")
		return
	LapSpy_map_props.lap("map_props:561")
	top = lowest_ceiling(holder, extent, room, catalogue, overlay) - holder.position.y
	LapSpy_map_props.lap("map_props:562")
	var ratio: float = (top + CEILING_INTO) / (extent.end.y * holder.scale.y)
	LapSpy_map_props.lap("map_props:563")
	if room.sky != BakedRooms.OPEN and BakedRooms.flag(catalogue, room.id, "encloses"):
		LapSpy_map_props.lap("map_props:564")
		ratio = minf(ratio, 1.0)
	LapSpy_map_props.lap("map_props:565")
	holder.scale = Vector3(holder.scale.x, holder.scale.y * ratio, holder.scale.z)

const CEILING_INTO: float = 0.15
const FOOTPRINT_STEPS := Vector2i(4, 2)
const DRAWN_FROM: float = 1.5
const DRAWN_TO: float = 30.0

static func footprint_points(holder: Node3D, extent: AABB) -> Array[Vector3]:
	LapSpy_map_props.lap("map_props:573")
	var points: Array[Vector3] = []
	LapSpy_map_props.lap("map_props:574")
	for i: int in range(FOOTPRINT_STEPS.x + 1):
		LapSpy_map_props.lap("map_props:575")
		for j: int in range(FOOTPRINT_STEPS.y + 1):
			LapSpy_map_props.lap("map_props:576")
			var local := Vector3(lerpf(extent.position.x, extent.end.x, float(i) / FOOTPRINT_STEPS.x), 0.0,
				lerpf(extent.position.z, extent.end.z, float(j) / FOOTPRINT_STEPS.y))
			LapSpy_map_props.lap("map_props:578")
			var at: Vector3 = holder.transform * local
			LapSpy_map_props.lap("map_props:579")
			points.append(Vector3(at.x, holder.position.y, at.z))
	LapSpy_map_props.lap("map_props:580")
	return points

static func lowest_ceiling(holder: Node3D, extent: AABB, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> float:
	LapSpy_map_props.lap("map_props:583")
	var field: CaveRoomField = CaveRoomField.of(room)
	LapSpy_map_props.lap("map_props:584")
	if field != null and field.rock.is_valid():
		LapSpy_map_props.lap("map_props:585")
		var drawn: float = lowest_drawn(field, footprint_points(holder, extent))
		LapSpy_map_props.lap("map_props:586")
		if drawn < INF:
			LapSpy_map_props.lap("map_props:587")
			return drawn - CEILING_INTO
		LapSpy_map_props.lap("map_props:588")
		return RoomCeiling.height_over(room, catalogue, overlay, holder.position)
	LapSpy_map_props.lap("map_props:589")
	var lowest: float = INF
	LapSpy_map_props.lap("map_props:590")
	var plan: Dictionary = RoomCeiling.plan_for(room, catalogue, overlay)
	LapSpy_map_props.lap("map_props:591")
	for point: Vector3 in footprint_points(holder, extent):
		LapSpy_map_props.lap("map_props:592")
		lowest = minf(lowest, RoomCeiling.height_of_plan(room, plan, point))
	LapSpy_map_props.lap("map_props:593")
	return lowest

static func lowest_drawn(field: CaveRoomField, points: Array[Vector3]) -> float:
	LapSpy_map_props.lap("map_props:596")
	var lowest: float = INF
	LapSpy_map_props.lap("map_props:597")
	var back: Transform3D = field.to_rock.affine_inverse()
	LapSpy_map_props.lap("map_props:598")
	for point: Vector3 in points:
		LapSpy_map_props.lap("map_props:599")
		if field.depth_at(point.x, point.z) < 0.0:
			LapSpy_map_props.lap("map_props:600")
			continue
		LapSpy_map_props.lap("map_props:601")
		var met: Variant = field.rock.call(field.to_rock * (point + Vector3.UP * DRAWN_FROM), field.to_rock * (point + Vector3.UP * DRAWN_TO))
		LapSpy_map_props.lap("map_props:602")
		if met != null:
			LapSpy_map_props.lap("map_props:603")
			lowest = minf(lowest, (back * (met as Vector3)).y)
	LapSpy_map_props.lap("map_props:604")
	return lowest

const MOUNTED_OFF: float = 0.25

static func extent_kept(holder: Node3D) -> AABB:
	LapSpy_map_props.lap("map_props:609")
	return holder.get_meta("extent", AABB())

static func on_ceiling(holder: Node3D) -> bool:
	LapSpy_map_props.lap("map_props:612")
	return str(holder.get_meta(ANCHOR_META, "")) == "ceiling"

static func mounted(holder: Node3D) -> bool:
	LapSpy_map_props.lap("map_props:615")
	var extent: AABB = extent_kept(holder)
	LapSpy_map_props.lap("map_props:616")
	return extent.size.y > 0.0 and (extent.position.y >= MOUNTED_OFF or holder.has_meta("seated"))

static func floor_piece_in_air(room: MapRoomView, holder: Node3D, slot: Dictionary, radius: float) -> bool:
	LapSpy_map_props.lap("map_props:619")
	return room.bridge and room.deck_front.is_empty() and not mounted(holder) \
		and not PropSlots.on_deck(room, PropSlots.span_slot(room), slot, radius)

static func standing(kind_spec: Dictionary, placed: Dictionary) -> Dictionary:
	LapSpy_map_props.lap("map_props:623")
	if kind_spec.get("standing") is Dictionary:
		LapSpy_map_props.lap("map_props:624")
		var result: Dictionary = placed.duplicate()
		LapSpy_map_props.lap("map_props:625")
		result.erase("indoor")
		LapSpy_map_props.lap("map_props:626")
		result.erase("standing")
		LapSpy_map_props.lap("map_props:627")
		result.erase("closed_only")
		LapSpy_map_props.lap("map_props:628")
		result.merge(kind_spec["standing"] as Dictionary, true)
		LapSpy_map_props.lap("map_props:629")
		return result
	LapSpy_map_props.lap("map_props:630")
	if kind_spec.get("indoor") is Dictionary and str(kind_spec.get("place", "edge")) != "wall":
		LapSpy_map_props.lap("map_props:631")
		var own: Dictionary = kind_spec.duplicate()
		LapSpy_map_props.lap("map_props:632")
		own.erase("indoor")
		LapSpy_map_props.lap("map_props:633")
		return own
	LapSpy_map_props.lap("map_props:634")
	return {}

static func walled_slot(room: MapRoomView, slot: Dictionary, by_hand: bool = false) -> bool:
	LapSpy_map_props.lap("map_props:637")
	var side: int = int(slot.get("side", -1)) if by_hand or room == null or int(slot.get("side", -1)) >= 0 or not slot.has("position") 		else PropSlots.side_towards(room, Vector3(signf((slot["position"] as Vector3).x), 0, 0) if absf((slot["position"] as Vector3).x) >= absf((slot["position"] as Vector3).z) else Vector3(0, 0, signf((slot["position"] as Vector3).z)))
	LapSpy_map_props.lap("map_props:638")
	return room == null or side < 0 or side >= room.open_sides.size() or RoomSides.walled(room, side, room.open_sides[side], room.doors.has(Grid.SIDES[side]))

static func ceiling_named(catalogue: MapCatalogue, room: MapRoomView, items: Array[Dictionary], spec: Dictionary, item: Dictionary,
		memo: Dictionary) -> bool:
	LapSpy_map_props.lap("map_props:642")
	var asked: String = "ceiling|" + str(item.get("prop", ""))
	LapSpy_map_props.lap("map_props:643")
	if not memo.has(asked):
		LapSpy_map_props.lap("map_props:644")
		memo[asked] = names_ceiling(catalogue, room, items, spec, item)
	LapSpy_map_props.lap("map_props:645")
	return bool(memo[asked])

static func names_ceiling(catalogue: MapCatalogue, room: MapRoomView, items: Array[Dictionary], spec: Dictionary, item: Dictionary) -> bool:
	LapSpy_map_props.lap("map_props:648")
	if not bool(spec.get("holds", false)) or str(spec.get("hold_words", "")).is_empty():
		LapSpy_map_props.lap("map_props:649")
		return false
	LapSpy_map_props.lap("map_props:650")
	var told: String = str(RoomWords.room_texts(catalogue, room.id)["description"])
	LapSpy_map_props.lap("map_props:651")
	for other: Dictionary in items:
		LapSpy_map_props.lap("map_props:652")
		if str(other.get("prop", "")) == str(item.get("prop", "")):
			LapSpy_map_props.lap("map_props:653")
			told += ". " + str(other.get("evidence", "")) + ". " + str(other.get("where", ""))
	LapSpy_map_props.lap("map_props:654")
	var named: RegEx = WordLists.compiled("\\b(?:" + str(spec["hold_words"]) + ")\\b")
	LapSpy_map_props.lap("map_props:655")
	var roofed: RegEx = WordLists.rx("map_props.CEILING_WORDS")
	LapSpy_map_props.lap("map_props:656")
	for sentence: String in RoomWords.normalize(told).split(".", false):
		LapSpy_map_props.lap("map_props:657")
		if named.search(sentence) != null and roofed.search(sentence) != null:
			LapSpy_map_props.lap("map_props:658")
			return true
	LapSpy_map_props.lap("map_props:659")
	return false

const HELD_ENDS: float = RoomObjectView.COBWEB_HEIGHT * RoomObjectView.COBWEB_ASPECT / 2.0
const HELD_DEEP: float = RoomObjectView.COBWEB_HEIGHT * 0.253

static func lift_over_way(room: MapRoomView, spec: Dictionary, slot: Dictionary, named: int) -> void:
	LapSpy_map_props.lap("map_props:665")
	if room == null or slot.has("hang_clear"):
		LapSpy_map_props.lap("map_props:666")
		return
	LapSpy_map_props.lap("map_props:667")
	var yaw: float = float(slot.get("yaw", 0.0))
	LapSpy_map_props.lap("map_props:668")
	var spans: bool = bool(spec.get("spans", false))
	LapSpy_map_props.lap("map_props:669")
	var top: float = float(slot.get("hang_top", 0.0))
	LapSpy_map_props.lap("map_props:670")
	var half: float = RoomObjectView.cobweb_height(top, 0.0) * RoomObjectView.COBWEB_ASPECT / 2.0 if spans else ObjectVariety.COCOON_HALF
	LapSpy_map_props.lap("map_props:671")
	if not PropSlots.across_way(room, slot["position"], Vector3(sin(yaw), 0.0, cos(yaw)), half,
			Vector2(0.0, HELD_DEEP) if spans else Vector2(-ObjectVariety.COCOON_DEEP, ObjectVariety.COCOON_DEEP), named):
		LapSpy_map_props.lap("map_props:673")
		return
	LapSpy_map_props.lap("map_props:674")
	var clear: float = PropSlots.HEAD_HEIGHT
	LapSpy_map_props.lap("map_props:675")
	var height: float = RoomObjectView.COBWEB_HEIGHT if top <= 0.0 else minf(RoomObjectView.COBWEB_HEIGHT, top - clear)
	LapSpy_map_props.lap("map_props:676")
	if height >= PropSlots.HUNG_LEAST:
		LapSpy_map_props.lap("map_props:677")
		var at: Vector3 = slot["position"]
		LapSpy_map_props.lap("map_props:678")
		if spans and int(slot.get("side", -1)) < 0 and absf(at.x) >= 0.01 and absf(at.z) >= 0.01:
			LapSpy_map_props.lap("map_props:679")
			var out_by: float = (half - height * RoomObjectView.COBWEB_ASPECT / 2.0) / sqrt(2.0)
			LapSpy_map_props.lap("map_props:680")
			slot["position"] = at + Vector3(signf(at.x), 0.0, signf(at.z)) * out_by
		LapSpy_map_props.lap("map_props:681")
		slot["hang_top"] = clear + height
		LapSpy_map_props.lap("map_props:682")
		slot["hang_clear"] = clear

static func held_at(room: MapRoomView, slot: Dictionary) -> bool:
	LapSpy_map_props.lap("map_props:685")
	if room == null or not slot.has("position"):
		LapSpy_map_props.lap("map_props:686")
		return true
	LapSpy_map_props.lap("map_props:687")
	if room.open_sides.is_empty() or room.has_meta(CaveRoomField.SHELL):
		LapSpy_map_props.lap("map_props:688")
		return false
	LapSpy_map_props.lap("map_props:689")
	if int(slot.get("side", -1)) >= 0:
		LapSpy_map_props.lap("map_props:690")
		return walled_slot(room, slot)
	LapSpy_map_props.lap("map_props:691")
	var at: Vector3 = slot["position"]
	LapSpy_map_props.lap("map_props:692")
	return walled_slot(room, {"position": Vector3(signf(at.x), 0.0, 0.0)}) and walled_slot(room, {"position": Vector3(0.0, 0.0, signf(at.z))})

static func under_eaves(room: MapRoomView, holder: Node3D, size: float) -> float:
	LapSpy_map_props.lap("map_props:695")
	if room == null or not room.lidded or not holder.has_meta("extent"):
		LapSpy_map_props.lap("map_props:696")
		return size
	LapSpy_map_props.lap("map_props:697")
	var top: float = (holder.get_meta("extent") as AABB).end.y
	LapSpy_map_props.lap("map_props:698")
	var room_for: float = MapRoof.eave_height() - MapRoof.CLEARANCE - holder.position.y
	LapSpy_map_props.lap("map_props:699")
	if top <= 0.0 or room_for <= 0.0 or top * size <= room_for:
		LapSpy_map_props.lap("map_props:700")
		return size
	LapSpy_map_props.lap("map_props:701")
	return room_for / top

static func waterfront_item(room: MapRoomView, items: Array[Dictionary]) -> Dictionary:
	LapSpy_map_props.lap("map_props:704")
	if room.deck_front.is_empty():
		LapSpy_map_props.lap("map_props:705")
		return {}
	LapSpy_map_props.lap("map_props:706")
	for item: Dictionary in items:
		LapSpy_map_props.lap("map_props:707")
		if item["origin"] != "seeded" and MapOverlay.is_span(PropNames.kind_of(str(item["prop"]))):
			LapSpy_map_props.lap("map_props:708")
			return {}
	LapSpy_map_props.lap("map_props:709")
	var look: String = PropLooks.deck_look(room.deck_front)
	LapSpy_map_props.lap("map_props:710")
	if look == "pier" and room.culture == MapRoof.ELVEN_CULTURE:
		LapSpy_map_props.lap("map_props:711")
		look = "elven_pier"
	LapSpy_map_props.lap("map_props:712")
	return {"prop": "bridge:" + look, "id": "reading:bridge#waterfront", "origin": "reading",
		"evidence": str(room.deck_front.get("evidence", "")), "authored": false}

const SEAT_SINK := Vector2(0.3, 0.9)
const BED_STONE: String = "stone"
const BED_PLANT: String = "plant"
const STONE_SHAPES: Array[String] = ["rubble", "stone_blocks"]
const SEAT_REACH: float = 1.6
const SEAT_EDGE: float = 0.9
const STONE_LEAN: float = 0.45
const STONE_BURY: float = 0.12
const SEAT_POINTS: Array[Vector2] = [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(1, -1),
	Vector2(-1, 1), Vector2(-1, -1)]

static func seat(holder: Node3D, room: MapRoomView) -> void:
	LapSpy_map_props.lap("map_props:727")
	if room == null or not (room.ground_facts.has_relief() or room.has_meta(Placement.LAND)):
		LapSpy_map_props.lap("map_props:728")
		return
	LapSpy_map_props.lap("map_props:729")
	var extent: AABB = holder.get_meta("extent", AABB())
	LapSpy_map_props.lap("map_props:730")
	if extent.size.y <= 0.0 or int((holder.get_meta(Placement.META, {}) as Dictionary).get("footing", -1)) in [Placement.Footing.WALL, Placement.Footing.HANG]:
		LapSpy_map_props.lap("map_props:731")
		return
	LapSpy_map_props.lap("map_props:732")
	var parent: Node3D = holder.get_parent() as Node3D
	LapSpy_map_props.lap("map_props:733")
	var ground: Callable = Placement.under_ground(room, parent if parent != null else room)
	LapSpy_map_props.lap("map_props:734")
	var size: float = holder.scale.x
	LapSpy_map_props.lap("map_props:735")
	var centre: Vector3 = extent.get_center()
	LapSpy_map_props.lap("map_props:736")
	var reach_x: float = clampf(extent.size.x * 0.5 * SEAT_EDGE, 0.05, SEAT_REACH / maxf(size, 0.01))
	LapSpy_map_props.lap("map_props:737")
	var reach_z: float = clampf(extent.size.z * 0.5 * SEAT_EDGE, 0.05, SEAT_REACH / maxf(size, 0.01))
	LapSpy_map_props.lap("map_props:738")
	var here: float = float(ground.call(holder.position))
	LapSpy_map_props.lap("map_props:739")
	var lift: float = holder.position.y - here
	LapSpy_map_props.lap("map_props:740")
	if bool(holder.get_meta("clears", false)):
		LapSpy_map_props.lap("map_props:741")
		var where: Placement.Spot = Placement.spot(ground, Vector2.INF, lift + Placement.LEVEL_SINK - FRONTAGE_SINK)
		LapSpy_map_props.lap("map_props:742")
		where.box = AABB(Vector3(extent.position.x, 0.0, extent.position.z), Vector3(extent.size.x, 0.001, extent.size.z))
		LapSpy_map_props.lap("map_props:743")
		Placement.place(holder, where, Placement.Footing.LEVEL)
		LapSpy_map_props.lap("map_props:744")
		return
	LapSpy_map_props.lap("map_props:745")
	var bed: String = str(holder.get_meta("bed", ""))
	LapSpy_map_props.lap("map_props:746")
	if bed == BED_STONE:
		LapSpy_map_props.lap("map_props:747")
		seat_stone(holder, extent, ground, lift, reach_x, reach_z)
		LapSpy_map_props.lap("map_props:748")
		return
	LapSpy_map_props.lap("map_props:749")
	var lowest: float = here
	LapSpy_map_props.lap("map_props:750")
	for offset: Vector2 in SEAT_POINTS:
		LapSpy_map_props.lap("map_props:751")
		var at: Vector3 = holder.position + holder.basis * Vector3(centre.x + offset.x * reach_x, 0.0, centre.z + offset.y * reach_z)
		LapSpy_map_props.lap("map_props:752")
		lowest = minf(lowest, float(ground.call(Vector3(at.x, 0.0, at.z))))
	LapSpy_map_props.lap("map_props:753")
	var most: float = extent.size.y * size * sink_share(bed)
	LapSpy_map_props.lap("map_props:754")
	Placement.place(holder, Placement.spot(ground, Vector2.INF, lift - clampf(here - lowest, 0.0, most)), Placement.Footing.SLOPE)

static func sink_share(bed: String) -> float:
	LapSpy_map_props.lap("map_props:757")
	return SEAT_SINK.y if bed == BED_PLANT else SEAT_SINK.x

static func seat_stone(holder: Node3D, extent: AABB, ground: Callable, lift: float, reach_x: float, reach_z: float) -> void:
	LapSpy_map_props.lap("map_props:760")
	Placement.place(holder, Placement.spot(ground, Vector2.INF, lift), Placement.Footing.SLOPE)
	LapSpy_map_props.lap("map_props:761")
	var size: float = holder.basis.get_scale().x
	LapSpy_map_props.lap("map_props:762")
	var height: float = extent.size.y * size
	LapSpy_map_props.lap("map_props:763")
	var centre: Vector3 = extent.get_center()
	LapSpy_map_props.lap("map_props:764")
	var middle: Vector3 = holder.position + holder.basis * Vector3(centre.x, 0.0, centre.z)
	LapSpy_map_props.lap("map_props:765")
	var across := Vector3(holder.basis.x.x, 0.0, holder.basis.x.z).normalized()
	LapSpy_map_props.lap("map_props:766")
	var along := Vector3(holder.basis.z.x, 0.0, holder.basis.z.z).normalized()
	LapSpy_map_props.lap("map_props:767")
	var dx: float = maxf(reach_x * size, 0.05)
	LapSpy_map_props.lap("map_props:768")
	var dz: float = maxf(reach_z * size, 0.05)
	LapSpy_map_props.lap("map_props:769")
	var gx: float = (float(ground.call(middle + across * dx)) - float(ground.call(middle - across * dx))) / (2.0 * dx)
	LapSpy_map_props.lap("map_props:770")
	var gz: float = (float(ground.call(middle + along * dz)) - float(ground.call(middle - along * dz))) / (2.0 * dz)
	LapSpy_map_props.lap("map_props:771")
	var normal: Vector3 = (Vector3.UP - across * gx - along * gz).normalized()
	LapSpy_map_props.lap("map_props:772")
	var angle: float = Vector3.UP.angle_to(normal)
	LapSpy_map_props.lap("map_props:773")
	if angle >= 0.01:
		LapSpy_map_props.lap("map_props:774")
		holder.basis = Basis(Vector3.UP.cross(normal).normalized(), minf(angle, STONE_LEAN)) * holder.basis
	LapSpy_map_props.lap("map_props:775")
	var here: float = float(ground.call(holder.position))
	LapSpy_map_props.lap("map_props:776")
	var over: float = -INF
	LapSpy_map_props.lap("map_props:777")
	var lowest: float = here
	LapSpy_map_props.lap("map_props:778")
	for offset: Vector2 in SEAT_POINTS:
		LapSpy_map_props.lap("map_props:779")
		var foot: Vector3 = holder.position + holder.basis * Vector3(centre.x + offset.x * reach_x, extent.position.y, centre.z + offset.y * reach_z)
		LapSpy_map_props.lap("map_props:780")
		var land: float = float(ground.call(Vector3(foot.x, 0.0, foot.z)))
		LapSpy_map_props.lap("map_props:781")
		over = maxf(over, foot.y - land)
		LapSpy_map_props.lap("map_props:782")
		lowest = minf(lowest, land)
	LapSpy_map_props.lap("map_props:783")
	var bury: float = minf(STONE_BURY * height, maxf(here - lowest, 0.0))
	LapSpy_map_props.lap("map_props:784")
	Placement.place(holder, Placement.spot(ground, Vector2.INF, lift - clampf(over + bury, 0.0, SEAT_SINK.y * height)), Placement.Footing.SLOPE)

static func deck_level(catalogue: MapCatalogue, id: String) -> float:
	LapSpy_map_props.lap("map_props:787")
	var water: float = catalogue.layout.deck_water(id) if catalogue != null and catalogue.layout != null and catalogue.layout.ground != null else NAN
	LapSpy_map_props.lap("map_props:788")
	return 0.0 if is_nan(water) else maxf(0.0, water + LandCodecs.DECK_OVER_WATER - catalogue.layout.ground.room_floor(id))

const FRONTAGE_SINK: float = 0.05

static func place(group: Node3D, spec: Dictionary, appearance: String, slot: Dictionary, room: MapRoomView) -> Node3D:
	LapSpy_map_props.lap("map_props:793")
	FrameBudget.begin(&"props.nodes", room.id if room != null else "")
	LapSpy_map_props.lap("map_props:794")
	var holder := Node3D.new()
	LapSpy_map_props.lap("map_props:795")
	holder.name = str(spec.get("place", "prop"))
	LapSpy_map_props.lap("map_props:796")
	holder.position = slot["position"]
	LapSpy_map_props.lap("map_props:797")
	holder.set_meta("clears", bool(spec.get("clears", false)))
	LapSpy_map_props.lap("map_props:798")
	var afloat: bool = str(spec.get("place", "")) == "water"
	LapSpy_map_props.lap("map_props:799")
	var waterfront: bool = room != null and str(spec.get("place", "")) == "span" and not room.deck_front.is_empty()
	LapSpy_map_props.lap("map_props:800")
	if waterfront:
		LapSpy_map_props.lap("map_props:801")
		var deck: Placement.Spot = Placement.spot(Callable())
		LapSpy_map_props.lap("map_props:802")
		deck.level = holder.position.y + float(slot.get("deck_level", 0.0))
		LapSpy_map_props.lap("map_props:803")
		Placement.place(holder, deck, Placement.Footing.HANG)
	elif bool(slot.get("on_top", false)) or bool(slot.get("floating", false)):
		LapSpy_map_props.lap("map_props:805")
		var on_top: Placement.Spot = Placement.spot(Callable())
		LapSpy_map_props.lap("map_props:806")
		on_top.level = holder.position.y
		LapSpy_map_props.lap("map_props:807")
		Placement.place(holder, on_top, Placement.Footing.HANG)
	elif bool(slot.get("exact", false)) and bool(slot.get("hung", false)):
		LapSpy_map_props.lap("map_props:809")
		var hung_at: Placement.Spot = Placement.spot(Callable())
		LapSpy_map_props.lap("map_props:810")
		hung_at.level = holder.position.y
		LapSpy_map_props.lap("map_props:811")
		Placement.place(holder, hung_at, Placement.Footing.HANG)
	elif slot.has("measured"):
		LapSpy_map_props.lap("map_props:813")
		var seated: Placement.Spot = Placement.spot(Callable())
		LapSpy_map_props.lap("map_props:814")
		seated.level = holder.position.y
		LapSpy_map_props.lap("map_props:815")
		Placement.place(holder, seated, Placement.Footing.HANG)
	elif slot.has("fresco"):
		LapSpy_map_props.lap("map_props:817")
		var on_wall: Placement.Spot = Placement.spot(Callable())
		LapSpy_map_props.lap("map_props:818")
		on_wall.level = holder.position.y
		LapSpy_map_props.lap("map_props:819")
		Placement.place(holder, on_wall, Placement.Footing.WALL)
	elif not afloat:
		LapSpy_map_props.lap("map_props:821")
		Placement.place(holder, Placement.spot(Placement.under_ground(room, group) if room != null else Callable(), Vector2.INF, holder.position.y),
			Placement.Footing.SLOPE)
	LapSpy_map_props.lap("map_props:823")
	holder.rotation.y = float(slot["yaw"])
	LapSpy_map_props.lap("map_props:824")
	group.add_child(holder)
	LapSpy_map_props.lap("map_props:825")
	dress(holder, spec, appearance, slot, room, true)
	LapSpy_map_props.lap("map_props:826")
	FrameBudget.end(&"props.nodes")
	LapSpy_map_props.lap("map_props:827")
	return holder

static func swapped_piece(entry: Dictionary, swaps: Dictionary) -> Dictionary:
	LapSpy_map_props.lap("map_props:830")
	var piece: Dictionary = entry.duplicate()
	LapSpy_map_props.lap("map_props:831")
	piece.merge(swaps, true)
	LapSpy_map_props.lap("map_props:832")
	piece.erase("add")
	LapSpy_map_props.lap("map_props:833")
	if swaps.get("of") is Dictionary:
		LapSpy_map_props.lap("map_props:834")
		piece.erase("of")
		LapSpy_map_props.lap("map_props:835")
		piece.merge(TypedRead.dict_of(TypedRead.dict_of(swaps["of"]).get(str(entry.get("piece", "")), {})), true)
	LapSpy_map_props.lap("map_props:836")
	return piece

static func dress(holder: Node3D, spec: Dictionary, appearance: String, slot: Dictionary, room: MapRoomView, watch: bool) -> void:
	LapSpy_map_props.lap("map_props:839")
	var item_state: String = str(slot.get("item_state", ""))
	LapSpy_map_props.lap("map_props:840")
	var paths := PackedStringArray()
	LapSpy_map_props.lap("map_props:841")
	var parent: Node3D = holder
	LapSpy_map_props.lap("map_props:842")
	var afloat: bool = str(spec.get("place", "")) == "water"
	LapSpy_map_props.lap("map_props:843")
	if afloat:
		LapSpy_map_props.lap("map_props:844")
		parent = AfloatBob.new()
		LapSpy_map_props.lap("map_props:845")
		parent.name = "Afloat"
		LapSpy_map_props.lap("map_props:846")
		holder.add_child(parent)
	LapSpy_map_props.lap("map_props:847")
	var swaps: Dictionary = spec.get("appearances", {}).get(appearance, {})
	LapSpy_map_props.lap("map_props:848")
	var pieces: Array = spec.get("pieces", [])
	LapSpy_map_props.lap("map_props:849")
	pieces = [] if bool(spec.get("shell_grows", false)) and not swaps.has("procedural") and room != null and CaveRoomField.of(room) != null else pieces
	LapSpy_map_props.lap("map_props:850")
	if swaps.get("pieces") is Array:
		LapSpy_map_props.lap("map_props:851")
		pieces = swaps["pieces"]
		LapSpy_map_props.lap("map_props:852")
		swaps = {}
	LapSpy_map_props.lap("map_props:853")
	if swaps.get("add") is Array:
		LapSpy_map_props.lap("map_props:854")
		pieces = pieces + (swaps["add"] as Array)
	LapSpy_map_props.lap("map_props:855")
	if spec.get("thicket") is Dictionary and room != null and NatureKit.available():
		LapSpy_map_props.lap("map_props:856")
		BandGrowth.build_prop_thicket(room, parent, float((spec["thicket"] as Dictionary).get("length", 6.0)),
			"%s:thicket:%s" % [room.id, str(slot["position"])])
		LapSpy_map_props.lap("map_props:858")
		pieces = []
	LapSpy_map_props.lap("map_props:859")
	var index: int = -1
	LapSpy_map_props.lap("map_props:860")
	var stone: bool = not pieces.is_empty()
	LapSpy_map_props.lap("map_props:861")
	var plant: bool = not pieces.is_empty()
	LapSpy_map_props.lap("map_props:862")
	var laid: Array[String] = []
	LapSpy_map_props.lap("map_props:863")
	var tint: String = "none"
	LapSpy_map_props.lap("map_props:864")
	for entry: Variant in pieces:
		LapSpy_map_props.lap("map_props:865")
		index += 1
		LapSpy_map_props.lap("map_props:866")
		var piece: Dictionary = swapped_piece(entry as Dictionary, swaps)
		LapSpy_map_props.lap("map_props:867")
		if piece.get("any") is Array and not (piece["any"] as Array).is_empty() and (not swaps.has("piece") or swaps.has("any")):
			LapSpy_map_props.lap("map_props:868")
			piece["piece"] = PropLooks.any_piece(piece["any"], "%s|%s|%d" % [room.id if room != null else "", str(slot.get("position", "")), index],
				room.banned_styles if room != null else [], str(slot.get("item_culture", "")), item_state)
		LapSpy_map_props.lap("map_props:870")
		if swaps.has("piece"):
			LapSpy_map_props.lap("map_props:871")
			piece.erase("procedural")
		elif swaps.has("procedural"):
			LapSpy_map_props.lap("map_props:873")
			piece.erase("piece")
		LapSpy_map_props.lap("map_props:874")
		if bool(piece.get("fire", false)) and piece.has("procedural") and PropLooks.unlit(item_state):
			LapSpy_map_props.lap("map_props:875")
			continue
		LapSpy_map_props.lap("map_props:876")
		if bool(piece.get("runs", false)) and (room == null or not room.water_runs or PropLooks.unlit(item_state)):
			LapSpy_map_props.lap("map_props:877")
			continue
		LapSpy_map_props.lap("map_props:878")
		var offset := Vector3(float(piece.get("dx", 0.0)), float(piece.get("dy", 0.0)), float(piece.get("dz", 0.0)))
		LapSpy_map_props.lap("map_props:879")
		if PropLooks.bare(item_state):
			LapSpy_map_props.lap("map_props:880")
			if piece.has("hang"):
				LapSpy_map_props.lap("map_props:881")
				PropSlots.add_bare_holder(parent, offset + Vector3(0.0, PropSlots.hang_top(float(piece["hang"])), 0.0), float(slot.get("off_wall", 0.0)))
				LapSpy_map_props.lap("map_props:882")
				holder.set_meta("hung", true)
			LapSpy_map_props.lap("map_props:883")
			continue
		LapSpy_map_props.lap("map_props:884")
		var node: Node3D = null
		LapSpy_map_props.lap("map_props:885")
		var board: MeshInstance3D = null
		LapSpy_map_props.lap("map_props:886")
		var turn: float = 0.0
		LapSpy_map_props.lap("map_props:887")
		var smial: Node3D = SmialModel.prop_piece(piece) if piece.has("smial") else null
		LapSpy_map_props.lap("map_props:888")
		if smial != null:
			LapSpy_map_props.lap("map_props:889")
			node = smial
		elif piece.has("mound"):
			LapSpy_map_props.lap("map_props:891")
			node = MoundModel.stand(str(piece["mound"]))
		elif piece.has("town") and TownKit.mesh(str(piece["town"])) != null:
			LapSpy_map_props.lap("map_props:893")
			node = town_piece(piece, room)
			LapSpy_map_props.lap("map_props:894")
			turn = TownKit.facing(str(piece["town"]))
		elif piece.has("procedural") and str(piece["procedural"]) == "bridge" and BridgeModel.stands(appearance, slot):
			LapSpy_map_props.lap("map_props:896")
			node = BridgeModel.stand(appearance, holder, int(slot.get("turn", 0)), slot.get(BridgeModel.FIT_SLOT, {}) as Dictionary)
		elif piece.has("procedural"):
			LapSpy_map_props.lap("map_props:898")
			var view := RoomObjectView.new()
			LapSpy_map_props.lap("map_props:899")
			view.openings.assign(slot.get("openings", []))
			LapSpy_map_props.lap("map_props:900")
			view.turn = int(slot.get("turn", 0))
			LapSpy_map_props.lap("map_props:901")
			view.hang_top = float(slot.get("hang_top", 0.0))
			LapSpy_map_props.lap("map_props:902")
			view.hang_clear = float(slot.get("hang_clear", 0.0))
			LapSpy_map_props.lap("map_props:903")
			hand_model(view, str(piece["procedural"]), str(piece.get("model", "")))
			LapSpy_map_props.lap("map_props:904")
			view.variety = PropPrefabs.variety_of(("%s|%s|%d" % [room.id if room != null else "", str(slot.get("position", "")), index]).hash())
			LapSpy_map_props.lap("map_props:905")
			PropPrefabs.build(view, str(piece["procedural"]), appearance)
			LapSpy_map_props.lap("map_props:906")
			if str(piece["procedural"]) == "trade_sign" and appearance in SignKit.PAINTED:
				LapSpy_map_props.lap("map_props:907")
				board = HouseKitParts.hang_sign(view, appearance)
			LapSpy_map_props.lap("map_props:908")
			view.scale = Vector3.ONE * float(piece.get("scale", 1.0))
			LapSpy_map_props.lap("map_props:909")
			node = view
		else:
			LapSpy_map_props.lap("map_props:911")
			node = kit_piece(piece, room, item_state)
			LapSpy_map_props.lap("map_props:912")
			if node == null and piece.has("built"):
				LapSpy_map_props.lap("map_props:913")
				var stand_in := RoomObjectView.new()
				LapSpy_map_props.lap("map_props:914")
				PropPrefabs.build(stand_in, str(piece["built"]), appearance)
				LapSpy_map_props.lap("map_props:915")
				node = stand_in
			LapSpy_map_props.lap("map_props:916")
			if node == null:
				LapSpy_map_props.lap("map_props:917")
				continue
		LapSpy_map_props.lap("map_props:918")
		var tower := room != null and node is MeshInstance3D and TypedRead.flag(piece, "tower_passages")
		LapSpy_map_props.lap("map_props:919")
		if tower:
			LapSpy_map_props.lap("map_props:920")
			offset.y -= TowerPassages.FOUNDATION
		LapSpy_map_props.lap("map_props:921")
		node.rotation.y = float(piece.get("yaw", 0.0)) + turn
		LapSpy_map_props.lap("map_props:922")
		node.rotation.z = float(piece.get("roll", 0.0))
		LapSpy_map_props.lap("map_props:923")
		node.position = offset + Vector3(0.0, node.position.y + (FloorClear.lift(node, offset.y + node.position.y) if FloorClear.applies(spec) else 0.0), 0.0)
		LapSpy_map_props.lap("map_props:924")
		if node.has_meta("hung"):
			LapSpy_map_props.lap("map_props:925")
			node.position.z += float(node.get_meta("hung")) - float(slot.get("off_wall", 0.0))
			LapSpy_map_props.lap("map_props:926")
			PropSlots.add_mount(parent, str(piece.get("mount", "")), Vector3(node.position.x, float(node.get_meta("hung_top")) + offset.y, node.position.z))
			LapSpy_map_props.lap("map_props:927")
			holder.set_meta("hung", true)
		LapSpy_map_props.lap("map_props:928")
		if bool(piece.get("centred", false)) and node is MeshInstance3D:
			LapSpy_map_props.lap("map_props:929")
			var middle: Vector3 = Basis(Vector3.UP, node.rotation.y) * ((node as MeshInstance3D).mesh.get_aabb().get_center() * node.scale)
			LapSpy_map_props.lap("map_props:930")
			node.position.x = offset.x - middle.x
			LapSpy_map_props.lap("map_props:931")
			node.position.z = offset.z - middle.z
		LapSpy_map_props.lap("map_props:932")
		if tower:
			LapSpy_map_props.lap("map_props:933")
			TowerPassages.fit(room, holder, node as MeshInstance3D)
		LapSpy_map_props.lap("map_props:934")
		laid.append(laid_name(piece, node, smial != null))
		LapSpy_map_props.lap("map_props:935")
		if tint == "none" and piece.get("tint") is String:
			LapSpy_map_props.lap("map_props:936")
			tint = str(piece["tint"])
		LapSpy_map_props.lap("map_props:937")
		stone = stone and (piece.has("procedural") and str(piece["procedural"]) in STONE_SHAPES
			or not piece.has("procedural") and not piece.has("town")
			and (NatureKit.is_rock(str(piece.get("piece", ""))) or NatureKit.is_rock(str((entry as Dictionary).get("piece", "")))))
		LapSpy_map_props.lap("map_props:940")
		plant = plant and not piece.has("procedural") and not piece.has("town") \
			and (NatureKit.is_plant(str(piece.get("piece", ""))) or NatureKit.is_plant(str((entry as Dictionary).get("piece", ""))))
		LapSpy_map_props.lap("map_props:942")
		parent.add_child(node)
		LapSpy_map_props.lap("map_props:943")
		var drawn: MeshInstance3D = board if board != null else node as MeshInstance3D
		LapSpy_map_props.lap("map_props:944")
		if room != null and drawn != null and bool(slot.get("exact", false)) and pieces.size() == 1:
			LapSpy_map_props.lap("map_props:945")
			var side := int(slot.get("side", -1))
			LapSpy_map_props.lap("map_props:946")
			if side >= 0 and TypedRead.flag(NatureKit.entry_of(laid[0]), "wall_fade"):
				LapSpy_map_props.lap("map_props:947")
				room.fade_with_side(side, drawn)
		LapSpy_map_props.lap("map_props:948")
		if watch and room != null and room.queue_prop.is_valid() and drawn != null:
			LapSpy_map_props.lap("map_props:949")
			var missing: PackedStringArray = KitLoad.paths_of(drawn.mesh)
			LapSpy_map_props.lap("map_props:950")
			if not missing.is_empty():
				LapSpy_map_props.lap("map_props:951")
				drawn.set_meta(ModelMeshes.LOCAL_RENEWAL, true)
				LapSpy_map_props.lap("map_props:952")
				paths.append_array(missing)
	LapSpy_map_props.lap("map_props:953")
	var extent: AABB = extent_of(holder, true)
	LapSpy_map_props.lap("map_props:954")
	holder.set_meta("extent", extent)
	LapSpy_map_props.lap("map_props:955")
	if bool(spec.get("seated", false)):
		LapSpy_map_props.lap("map_props:956")
		holder.set_meta("seated", true)
	LapSpy_map_props.lap("map_props:957")
	holder.set_meta("bed", BED_STONE if stone else BED_PLANT if plant else "")
	LapSpy_map_props.lap("map_props:958")
	holder.set_meta("pieces", laid)
	LapSpy_map_props.lap("map_props:959")
	holder.set_meta("tint", tint)
	LapSpy_map_props.lap("map_props:960")
	PropLights.attach(holder, laid, extent, room, item_state)
	LapSpy_map_props.lap("map_props:961")
	HungOnRock.note(holder, slot)
	LapSpy_map_props.lap("map_props:962")
	RockHeld.hold(holder, room)
	LapSpy_map_props.lap("map_props:963")
	if not paths.is_empty():
		LapSpy_map_props.lap("map_props:964")
		var children: Array[int] = []
		LapSpy_map_props.lap("map_props:965")
		for child: Node in holder.get_children():
			LapSpy_map_props.lap("map_props:966")
			children.append(child.get_instance_id())
		LapSpy_map_props.lap("map_props:967")
		var redraw: Callable = redress.bind(holder.get_instance_id(), children, spec, appearance, slot, extent.size.y)
		LapSpy_map_props.lap("map_props:968")
		KitLoad.when_in(paths, room.queue_prop.bind(redraw))

static func hand_model(view: RoomObjectView, kind: String, named: String = "") -> void:
	LapSpy_map_props.lap("map_props:971")
	var piece: String = named if not named.is_empty() else RoomObjectView.KIND_MODELS.get(kind, "")
	LapSpy_map_props.lap("map_props:972")
	if not piece.is_empty():
		LapSpy_map_props.lap("map_props:973")
		view.model = NatureMeshes.installed(piece)

static func redress(room: MapRoomView, id: int, children: Array[int], spec: Dictionary, appearance: String,
		slot: Dictionary, height: float) -> bool:
	LapSpy_map_props.lap("map_props:977")
	var holder := instance_from_id(id) as Node3D
	LapSpy_map_props.lap("map_props:978")
	if holder == null or not room.is_ancestor_of(holder) or holder.is_queued_for_deletion():
		LapSpy_map_props.lap("map_props:979")
		return false
	LapSpy_map_props.lap("map_props:980")
	for key: int in children:
		LapSpy_map_props.lap("map_props:981")
		var child := instance_from_id(key) as Node
		LapSpy_map_props.lap("map_props:982")
		if child == null or child.get_parent() != holder:
			LapSpy_map_props.lap("map_props:983")
			return false
	LapSpy_map_props.lap("map_props:984")
	for key: int in children:
		LapSpy_map_props.lap("map_props:985")
		var child := instance_from_id(key) as Node
		LapSpy_map_props.lap("map_props:986")
		holder.remove_child(child)
		LapSpy_map_props.lap("map_props:987")
		child.queue_free()
	LapSpy_map_props.lap("map_props:988")
	dress(holder, spec, appearance, slot, room, false)
	LapSpy_map_props.lap("map_props:989")
	if slot.has("fresco"):
		LapSpy_map_props.lap("map_props:990")
		PropWallArt.lay_fresco(holder, float(slot["fresco"]))
	elif slot.has("wall_art"):
		LapSpy_map_props.lap("map_props:992")
		PropWallArt.hang(holder, slot["wall_art"])
	LapSpy_map_props.lap("map_props:993")
	if holder.has_meta("exact"):
		LapSpy_map_props.lap("map_props:994")
		var extent: AABB = extent_of(holder)
		LapSpy_map_props.lap("map_props:995")
		if extent.size.y > 0.0:
			LapSpy_map_props.lap("map_props:996")
			fit_exact(holder, extent)
			LapSpy_map_props.lap("map_props:997")
			holder.scale *= height / extent.size.y
			LapSpy_map_props.lap("map_props:998")
			if holder.has_meta(STRUNG):
				LapSpy_map_props.lap("map_props:999")
				string_up(holder, slot, holder.scale.y * extent.size.y)
	LapSpy_map_props.lap("map_props:1000")
	var known: WeakRef = room.get_meta(CATALOGUE_META) if room.has_meta(CATALOGUE_META) else weakref(null)
	LapSpy_map_props.lap("map_props:1001")
	HungOnRock.hang(holder, room, known.get_ref() as MapCatalogue)
	LapSpy_map_props.lap("map_props:1002")
	RockHeld.hold(holder, room)
	LapSpy_map_props.lap("map_props:1003")
	var landmark: Array = room.get_meta(DialRanks.LANDMARK, [])
	LapSpy_map_props.lap("map_props:1004")
	if not landmark.is_empty() and (landmark[0] as WeakRef).get_ref() == holder:
		LapSpy_map_props.lap("map_props:1005")
		landmark[3] = holder.find_children("*", "MeshInstance3D", true, false)
		LapSpy_map_props.lap("map_props:1006")
		PropDetail.keep(holder)
	LapSpy_map_props.lap("map_props:1007")
	if room.sky == BakedRooms.UNDERGROUND:
		LapSpy_map_props.lap("map_props:1008")
		RenderLayers.set_rock(holder, true)
	LapSpy_map_props.lap("map_props:1009")
	if room.has_meta(IceCoat.META):
		LapSpy_map_props.lap("map_props:1010")
		IceCoat.coat_under(holder, IceCoat.material(float(room.get_meta(IceCoat.META))))
	LapSpy_map_props.lap("map_props:1011")
	MaterialLibrary.keep_under(holder)
	LapSpy_map_props.lap("map_props:1012")
	return true

static func laid_name(piece: Dictionary, node: Node3D, smial: bool) -> String:
	LapSpy_map_props.lap("map_props:1015")
	if smial:
		LapSpy_map_props.lap("map_props:1016")
		return "smial"
	LapSpy_map_props.lap("map_props:1017")
	if piece.has("mound"):
		LapSpy_map_props.lap("map_props:1018")
		return "procedural:mound"
	LapSpy_map_props.lap("map_props:1019")
	if node is MeshInstance3D and piece.has("town") and TownKit.mesh(str(piece["town"])) != null:
		LapSpy_map_props.lap("map_props:1020")
		return "town:%s" % piece["town"]
	LapSpy_map_props.lap("map_props:1021")
	if node is MeshInstance3D and not piece.has("procedural") and piece.has("piece"):
		LapSpy_map_props.lap("map_props:1022")
		return str(piece["piece"])
	LapSpy_map_props.lap("map_props:1023")
	return "procedural:%s" % piece.get("procedural", piece.get("built", ""))

static func extent_of(holder: Node3D, apply_detail: bool = false) -> AABB:
	LapSpy_map_props.lap("map_props:1026")
	var extent := AABB()
	LapSpy_map_props.lap("map_props:1027")
	var meshes: Array[Node] = holder.find_children("*", "MeshInstance3D", true, false)
	LapSpy_map_props.lap("map_props:1028")
	var measured: bool = false
	LapSpy_map_props.lap("map_props:1029")
	var sizes := PackedFloat64Array()
	LapSpy_map_props.lap("map_props:1030")
	if apply_detail:
		LapSpy_map_props.lap("map_props:1031")
		sizes.resize(meshes.size())
	LapSpy_map_props.lap("map_props:1032")
	for i: int in meshes.size():
		LapSpy_map_props.lap("map_props:1033")
		var drawn := meshes[i] as MeshInstance3D
		LapSpy_map_props.lap("map_props:1034")
		if PropLights.source_effect(drawn):
			LapSpy_map_props.lap("map_props:1035")
			continue
		LapSpy_map_props.lap("map_props:1036")
		var local: AABB = NatureMeshes.relative_transform(drawn, holder) * drawn.get_aabb()
		LapSpy_map_props.lap("map_props:1037")
		extent = extent.merge(local) if measured else local
		LapSpy_map_props.lap("map_props:1038")
		measured = true
		LapSpy_map_props.lap("map_props:1039")
		if apply_detail:
			LapSpy_map_props.lap("map_props:1040")
			sizes[i] = local.size[local.size.max_axis_index()]
	LapSpy_map_props.lap("map_props:1041")
	if apply_detail:
		LapSpy_map_props.lap("map_props:1042")
		PropDetail.apply_measured(holder, extent, meshes, sizes)
	LapSpy_map_props.lap("map_props:1043")
	return extent

static func kit_piece(piece: Dictionary, room: MapRoomView, item_state: String = "") -> MeshInstance3D:
	LapSpy_map_props.lap("map_props:1046")
	var name: String = str(piece.get("piece", ""))
	LapSpy_map_props.lap("map_props:1047")
	var mesh: Mesh = NatureMeshes.mesh(name)
	LapSpy_map_props.lap("map_props:1048")
	if mesh == null:
		LapSpy_map_props.lap("map_props:1049")
		return null
	LapSpy_map_props.lap("map_props:1050")
	var scale: float = 1.0
	LapSpy_map_props.lap("map_props:1051")
	var drawn: float = NatureKit.drawn_height(name)
	LapSpy_map_props.lap("map_props:1052")
	if drawn > 0.0:
		LapSpy_map_props.lap("map_props:1053")
		scale = NatureKit.scale_for(name, drawn)
	elif piece.has("height"):
		LapSpy_map_props.lap("map_props:1055")
		scale = NatureKit.scale_for(name, float((piece.get("height_of", {}) as Dictionary).get(name, piece["height"])))
	elif piece.has("width"):
		LapSpy_map_props.lap("map_props:1057")
		var reach: float = NatureMeshes.drawn_radius_of(name)
		LapSpy_map_props.lap("map_props:1058")
		scale = (float(piece["width"]) * 0.5) / reach if reach > 0.0 else 1.0
	LapSpy_map_props.lap("map_props:1059")
	var widest: float = float((piece.get("widest_of", {}) as Dictionary).get(name, piece.get("widest", 0.0)))
	LapSpy_map_props.lap("map_props:1060")
	if drawn <= 0.0 and widest > 0.0 and NatureMeshes.drawn_radius_of(name) > 0.0:
		LapSpy_map_props.lap("map_props:1061")
		scale = minf(scale, (widest * 0.5) / NatureMeshes.drawn_radius_of(name))
	LapSpy_map_props.lap("map_props:1062")
	var hung: bool = piece.has("hang") and PropSlots.model_hangs(name)
	LapSpy_map_props.lap("map_props:1063")
	if hung and piece.has("drop"):
		LapSpy_map_props.lap("map_props:1064")
		scale = NatureKit.scale_for(name, float(piece["drop"]))
		LapSpy_map_props.lap("map_props:1065")
		if widest > 0.0 and NatureMeshes.drawn_radius_of(name) > 0.0:
			LapSpy_map_props.lap("map_props:1066")
			scale = minf(scale, (widest * 0.5) / NatureMeshes.drawn_radius_of(name))
	LapSpy_map_props.lap("map_props:1067")
	if piece.has("tallest") and NatureKit.height_of(name) > 0.0 and not hung:
		LapSpy_map_props.lap("map_props:1068")
		scale = minf(scale, float(piece["tallest"]) / NatureKit.height_of(name))
	LapSpy_map_props.lap("map_props:1069")
	var node := MeshInstance3D.new()
	LapSpy_map_props.lap("map_props:1070")
	node.mesh = mesh
	LapSpy_map_props.lap("map_props:1071")
	node.scale = Vector3(scale * float(piece.get("stretch", 1.0)), scale, scale)
	LapSpy_map_props.lap("map_props:1072")
	node.position.y = -NatureKit.base_of(name) * scale
	LapSpy_map_props.lap("map_props:1073")
	if hung:
		LapSpy_map_props.lap("map_props:1074")
		var hung_box: AABB = mesh.get_aabb()
		LapSpy_map_props.lap("map_props:1075")
		var top: float = PropSlots.hang_top(float(piece["hang"]))
		LapSpy_map_props.lap("map_props:1076")
		node.position.y = top - hung_box.end.y * scale
		LapSpy_map_props.lap("map_props:1077")
		node.set_meta("hung", maxf(hung_box.size.x, hung_box.size.z) * scale * 0.5 + PropSlots.HANG_GAP)
		LapSpy_map_props.lap("map_props:1078")
		node.set_meta("hung_top", top)
	LapSpy_map_props.lap("map_props:1079")
	var model := NatureKit.entry_of(name)
	LapSpy_map_props.lap("map_props:1080")
	if room != null:
		LapSpy_map_props.lap("map_props:1081")
		var dyed: bool = piece.get("tint") is String and PlantColours.takes_dye(mesh.surface_get_material(0) as StandardMaterial3D)
		LapSpy_map_props.lap("map_props:1082")
		var dye: Color = Color(str(piece["tint"])) if dyed else Color.WHITE
		LapSpy_map_props.lap("map_props:1083")
		var tint: Color = room.kit_tint * dye
		LapSpy_map_props.lap("map_props:1084")
		var saturation: float = room.kit_saturation
		LapSpy_map_props.lap("map_props:1085")
		if piece.get("ground") is String:
			LapSpy_map_props.lap("map_props:1086")
			var accent: Dictionary = PropLooks.look()
			LapSpy_map_props.lap("map_props:1087")
			var vary: float = float(piece.get("vary", 0.0)) * PropLooks.ACCENT_VARIATION
			LapSpy_map_props.lap("map_props:1088")
			tint = tint.lerp(Color(str(piece["ground"])), clampf(float(accent["ground"]) + vary, 0.0, 1.0))
			LapSpy_map_props.lap("map_props:1089")
			saturation *= clampf(float(accent["saturation"]) - vary, 0.0, 1.0)
		LapSpy_map_props.lap("map_props:1090")
		var of_walls: bool = bool(piece.get("of_walls", false)) and room.in_rock() and WallKits.packs().has(room.masonry) \
			and CaveKit.mesh("wall", room.masonry, room.wall_kit) != null
		LapSpy_map_props.lap("map_props:1092")
		var keep_emission: bool = TypedRead.flag(model, "keep_emission")
		LapSpy_map_props.lap("map_props:1093")
		var land_skin: ShaderMaterial = LandRock.skin_of(LandRock.under(room)) if TypedRead.flag(model, "land_rock") else null
		LapSpy_map_props.lap("map_props:1094")
		for surface: int in range(mesh.get_surface_count()):
			LapSpy_map_props.lap("map_props:1095")
			var source := mesh.surface_get_material(surface) as StandardMaterial3D
			LapSpy_map_props.lap("map_props:1096")
			if keep_emission and source != null and source.emission_enabled:
				LapSpy_map_props.lap("map_props:1097")
				continue
			LapSpy_map_props.lap("map_props:1098")
			if land_skin != null:
				LapSpy_map_props.lap("map_props:1099")
				node.set_surface_override_material(surface, land_skin)
				LapSpy_map_props.lap("map_props:1100")
				continue
			LapSpy_map_props.lap("map_props:1101")
			if of_walls:
				LapSpy_map_props.lap("map_props:1102")
				node.set_surface_override_material(surface, room.wall_rock_material(mesh, surface, room.masonry))
				LapSpy_map_props.lap("map_props:1103")
				continue
			LapSpy_map_props.lap("map_props:1104")
			if piece.has("crown"):
				LapSpy_map_props.lap("map_props:1105")
				node.set_surface_override_material(surface, TreeStand.crown_material(room.kit_surface_material(mesh, surface), str(piece["crown"]), mesh, surface))
				LapSpy_map_props.lap("map_props:1106")
				continue
			LapSpy_map_props.lap("map_props:1107")
			node.set_surface_override_material(surface, room.kit_surface_material(mesh, surface) if tint == room.kit_tint and saturation == room.kit_saturation
				else Palette.shade(source, PlantColours.lean(source, tint, RegionTint.of(room.region)), saturation))
		LapSpy_map_props.lap("map_props:1109")
		if not of_walls and SightCone.Props.free_standing(mesh.get_aabb().size * node.scale):
			LapSpy_map_props.lap("map_props:1110")
			for surface: int in range(mesh.get_surface_count()):
				LapSpy_map_props.lap("map_props:1111")
				var worn := node.get_surface_override_material(surface) as ShaderMaterial
				LapSpy_map_props.lap("map_props:1112")
				if worn != null:
					LapSpy_map_props.lap("map_props:1113")
					node.set_surface_override_material(surface, Palette.loose(worn))
	LapSpy_map_props.lap("map_props:1114")
	var burns: Variant = FIRE_PIECES.get(name, model.get("fire"))
	LapSpy_map_props.lap("map_props:1115")
	if burns is Dictionary and not PropLooks.unlit(item_state):
		LapSpy_map_props.lap("map_props:1116")
		var box: AABB = mesh.get_aabb()
		LapSpy_map_props.lap("map_props:1117")
		var spec: Dictionary = burns
		LapSpy_map_props.lap("map_props:1118")
		var fire: FireView
		LapSpy_map_props.lap("map_props:1119")
		if spec.has("point"):
			LapSpy_map_props.lap("map_props:1120")
			var point: Array = spec["point"]
			LapSpy_map_props.lap("map_props:1121")
			var size: Array = spec["size"]
			LapSpy_map_props.lap("map_props:1122")
			fire = FireView.make(str(spec["kind"]), float(size[0]), float(size[1]))
			LapSpy_map_props.lap("map_props:1123")
			fire.position = Vector3(float(point[0]), float(point[1]), float(point[2]))
			LapSpy_map_props.lap("map_props:1124")
			fire.set_meta(PropLights.SOURCE_POINT, true)
		else:
			LapSpy_map_props.lap("map_props:1126")
			fire = FireView.make(str(spec["kind"]), box.size.x * float(spec["width"]), box.size.x * float(spec["height"]))
			LapSpy_map_props.lap("map_props:1127")
			fire.position = box.position + box.size * Vector3(float(spec.get("x", 0.5)), float(spec["at"]), float(spec.get("z", 0.5)))
		LapSpy_map_props.lap("map_props:1128")
		node.add_child(fire)
	LapSpy_map_props.lap("map_props:1129")
	return node

static func town_piece(piece: Dictionary, room: MapRoomView) -> MeshInstance3D:
	LapSpy_map_props.lap("map_props:1132")
	var name: String = str(piece["town"])
	LapSpy_map_props.lap("map_props:1133")
	var mesh: Mesh = TownKit.mesh(name)
	LapSpy_map_props.lap("map_props:1134")
	if mesh == null:
		LapSpy_map_props.lap("map_props:1135")
		return null
	LapSpy_map_props.lap("map_props:1136")
	var scale: float = float(piece.get("height", 0.6)) / TownKit.height_of(name)
	LapSpy_map_props.lap("map_props:1137")
	var node := MeshInstance3D.new()
	LapSpy_map_props.lap("map_props:1138")
	node.mesh = mesh
	LapSpy_map_props.lap("map_props:1139")
	if not TownKit.own_material(name):
		LapSpy_map_props.lap("map_props:1140")
		node.material_override = RoomTown.town_material(room) if room != null else TownKit.source_material()
	LapSpy_map_props.lap("map_props:1141")
	node.scale = Vector3.ONE * scale
	LapSpy_map_props.lap("map_props:1142")
	node.position.y = -mesh.get_aabb().position.y * scale
	LapSpy_map_props.lap("map_props:1143")
	return node

const FIRE_PIECES: Dictionary = {
	"brazier": {"kind": "brazier", "width": 0.5, "height": 0.8, "at": 0.75},
	"campfire": {"kind": "campfire", "width": 0.42, "height": 0.7, "at": 0.35},
}

const GEM_WALL_KINDS: Array[String] = ["palisade", "town_wall"]

const GEM_WALL_STEP: Dictionary = {"north": Vector2i(0, 1), "south": Vector2i(0, -1), "east": Vector2i(1, 0), "west": Vector2i(-1, 0)}

static func walled_across(catalogue: MapCatalogue, id: String, kind: String, side: String) -> bool:
	LapSpy_map_props.lap("map_props:1155")
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	LapSpy_map_props.lap("map_props:1156")
	if not kind in GEM_WALL_KINDS or not GEM_WALL_STEP.has(side) or layout == null or layout.ground == null or layout.ground.land.surface == null:
		LapSpy_map_props.lap("map_props:1157")
		return false
	LapSpy_map_props.lap("map_props:1158")
	var cell: Vector3i = layout.cell_of(id)
	LapSpy_map_props.lap("map_props:1159")
	var step: Vector2i = GEM_WALL_STEP[side]
	LapSpy_map_props.lap("map_props:1160")
	for row: Dictionary in layout.ground.land.surface.sockets:
		LapSpy_map_props.lap("map_props:1161")
		if row.get("piece") is String and "sides" in (row.get("replaces", []) as Array):
			LapSpy_map_props.lap("map_props:1162")
			for at: Variant in row.get("cells", []):
				LapSpy_map_props.lap("map_props:1163")
				if int((at as Array)[0]) == cell.x + step.x and int((at as Array)[1]) == cell.y + step.y:
					LapSpy_map_props.lap("map_props:1164")
					return true
	LapSpy_map_props.lap("map_props:1165")
	return false

static func edge_shared(catalogue: MapCatalogue, overlay: MapOverlay, id: String, kind: String, spec: Dictionary, toward: String) -> bool:
	LapSpy_map_props.lap("map_props:1168")
	var side: int = BakedRooms.SIDES.find(toward)
	LapSpy_map_props.lap("map_props:1169")
	if not spec.has("edge") or side < 0:
		LapSpy_map_props.lap("map_props:1170")
		return false
	LapSpy_map_props.lap("map_props:1171")
	var facing: String = BakedRooms.SIDES[(side + 2) % 4]
	LapSpy_map_props.lap("map_props:1172")
	for other: Variant in catalogue.layout.beside(id, side):
		LapSpy_map_props.lap("map_props:1173")
		if str(other) != id and int(str(other)) < int(id) and overlay.room_props(catalogue, str(other)).any(
				func(name: Variant) -> bool: return PropNames.kind_of(str(name)) == kind and PropNames.side_of(str(name)) == facing):
			LapSpy_map_props.lap("map_props:1175")
			return true
	LapSpy_map_props.lap("map_props:1176")
	var styles: Array = BakedRooms.items(catalogue, id, "edge_styles")
	LapSpy_map_props.lap("map_props:1177")
	return side < styles.size() and str(spec["edge"]) in (styles[side] as Array)
