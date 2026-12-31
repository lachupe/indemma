class_name RoomSides
extends RefCounted
const LapSpy_room_sides = preload("res://tools/lap_spy.gd")

const CeilingScript = preload("res://src/runtime/rooms/room_ceiling.gd")

static func build_segments(view: MapRoomView, catalogue: MapCatalogue, side: int, closed: Dictionary) -> void:
	LapSpy_room_sides.lap("room_sides:7")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_sides.lap("room_sides:8")
	var rect: Rect2 = layout.rect_of(view.id)
	LapSpy_room_sides.lap("room_sides:9")
	var scale: float = MapLayout.room_scale(layout, view.id)
	LapSpy_room_sides.lap("room_sides:10")
	var relief: float = maxf(layout.ground.relief_scale(view.id), 0.01)
	LapSpy_room_sides.lap("room_sides:11")
	var storey: int = layout.storey_of(view.id)
	LapSpy_room_sides.lap("room_sides:12")
	var shell := Node3D.new()
	LapSpy_room_sides.lap("room_sides:13")
	view.add_child(shell)
	LapSpy_room_sides.lap("room_sides:14")
	view.wall_shells.append(shell)
	LapSpy_room_sides.lap("room_sides:15")
	var surface := Node3D.new()
	LapSpy_room_sides.lap("room_sides:16")
	shell.add_child(surface)
	LapSpy_room_sides.lap("room_sides:17")
	view.wall_groups.append(surface)
	LapSpy_room_sides.lap("room_sides:18")
	surface.set_meta("plane_center", view.normals[side] * Grid.SIZE / 2)
	LapSpy_room_sides.lap("room_sides:19")
	view.boundary_styles.append("none")
	LapSpy_room_sides.lap("room_sides:20")
	view.cave_sides.append("")
	LapSpy_room_sides.lap("room_sides:21")
	view.side_kits.append("")
	LapSpy_room_sides.lap("room_sides:22")
	view.open_sides.append(false)
	LapSpy_room_sides.lap("room_sides:23")
	view.mouth_sides.append(false)
	LapSpy_room_sides.lap("room_sides:24")
	view.building_sides.append(false)
	LapSpy_room_sides.lap("room_sides:25")
	view.wide_sides.append(false)
	LapSpy_room_sides.lap("room_sides:26")
	view.door_entries.append({})
	LapSpy_room_sides.lap("room_sides:27")
	view.door_faces.append(3)
	LapSpy_room_sides.lap("room_sides:28")
	view.doors_away.append(false)
	LapSpy_room_sides.lap("room_sides:29")
	var back := Basis.from_scale(Vector3(1.0 / rect.size.x, 1.0, 1.0 / rect.size.y))
	LapSpy_room_sides.lap("room_sides:30")
	var centre: Vector2 = rect.get_center()
	LapSpy_room_sides.lap("room_sides:31")
	var reach: float = (rect.size.x if side % 2 == 0 else rect.size.y) * 0.5 * Grid.SIZE
	LapSpy_room_sides.lap("room_sides:32")
	var beyond: float = ((rect.position.x - 0.5) if side == 0 else (rect.end.x + 0.5)) if side % 2 == 0 \
		else ((rect.end.y + 0.5) if side == 1 else (rect.position.y - 0.5))
	LapSpy_room_sides.lap("room_sides:34")
	for piece: Dictionary in closed[ShellFacts.PIECES]:
		LapSpy_room_sides.lap("room_sides:35")
		var boundary: Dictionary = piece[ShellFacts.BOUNDARY]
		LapSpy_room_sides.lap("room_sides:36")
		view.boundary_styles[side] = str(piece[ShellFacts.KIND])
		LapSpy_room_sides.lap("room_sides:37")
		view.cave_sides[side] = str(piece[ShellFacts.CAVE])
		LapSpy_room_sides.lap("room_sides:38")
		view.side_kits[side] = str(piece[ShellFacts.KIT])
		LapSpy_room_sides.lap("room_sides:39")
		view.open_sides[side] = bool(piece[ShellFacts.OPENING])
		LapSpy_room_sides.lap("room_sides:40")
		view.mouth_sides[side] = bool(piece[ShellFacts.MOUTH])
		LapSpy_room_sides.lap("room_sides:41")
		view.building_sides[side] = bool(piece[ShellFacts.BUILDING])
		LapSpy_room_sides.lap("room_sides:42")
		view.wide_sides[side] = bool(piece[ShellFacts.WIDE])
		LapSpy_room_sides.lap("room_sides:43")
		view.door_entries[side] = piece[ShellFacts.ENTRY] as Dictionary
		LapSpy_room_sides.lap("room_sides:44")
		view.door_faces[side] = int(piece[ShellFacts.FACES])
		LapSpy_room_sides.lap("room_sides:45")
		view.doors_away[side] = bool(piece[ShellFacts.AWAY])
		LapSpy_room_sides.lap("room_sides:46")
		var from: float = piece["from"]
		LapSpy_room_sides.lap("room_sides:47")
		var to: float = piece["to"]
		LapSpy_room_sides.lap("room_sides:48")
		var middle_along: float = (from + to) * 0.5
		LapSpy_room_sides.lap("room_sides:49")
		var along: float = (middle_along - (centre.y if side % 2 == 0 else centre.x)) * Grid.SIZE
		LapSpy_room_sides.lap("room_sides:50")
		var middle: Vector3 = view.normals[side] * (reach - Grid.SIZE * 0.5 * scale) \
			+ (Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0))
		LapSpy_room_sides.lap("room_sides:52")
		var length: float = to - from
		LapSpy_room_sides.lap("room_sides:53")
		var drawn := Basis.from_scale(Vector3(scale, scale, length) if side % 2 == 0 else Vector3(length, scale, scale))
		LapSpy_room_sides.lap("room_sides:54")
		view.segment = Transform3D(back * drawn, back * middle)
		LapSpy_room_sides.lap("room_sides:55")
		var land: float = scale / relief
		LapSpy_room_sides.lap("room_sides:56")
		var land_middle: Vector3 = view.normals[side] * (reach - Grid.SIZE * 0.5 * land) \
			+ (Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0))
		LapSpy_room_sides.lap("room_sides:58")
		view.land_segment = Transform3D(back * Basis.from_scale(Vector3(land, land, length) if side % 2 == 0 else Vector3(length, land, land)),
			back * land_middle)
		LapSpy_room_sides.lap("room_sides:60")
		var piece_shell := Node3D.new()
		LapSpy_room_sides.lap("room_sides:61")
		piece_shell.transform = view.segment
		LapSpy_room_sides.lap("room_sides:62")
		shell.add_child(piece_shell)
		LapSpy_room_sides.lap("room_sides:63")
		var piece_surface := Node3D.new()
		LapSpy_room_sides.lap("room_sides:64")
		piece_surface.transform = view.segment
		LapSpy_room_sides.lap("room_sides:65")
		piece_surface.set_meta("piece", true)
		LapSpy_room_sides.lap("room_sides:66")
		surface.add_child(piece_surface)
		LapSpy_room_sides.lap("room_sides:67")
		var across_cell: Vector3i = RectIndex.cell_at(
			Vector2(beyond, middle_along) if side % 2 == 0 else Vector2(middle_along, beyond), storey)
		LapSpy_room_sides.lap("room_sides:69")
		if is_equal_approx(scale, 1.0) and is_equal_approx(length, 1.0) and absf(middle_along - roundf(middle_along)) < 0.001 \
				and not view.miniature:
			LapSpy_room_sides.lap("room_sides:71")
			view._piece = {"cell": across_cell - Grid.OFFSETS[side], "rooms": piece["rooms"]}
		LapSpy_room_sides.lap("room_sides:72")
		view.piece_span = Vector2(-along if side % 2 == 0 else along, length)
		LapSpy_room_sides.lap("room_sides:73")
		RoomSides.build_side(view, side, bool(boundary["opening"]), bool(boundary["door"]), piece_shell, piece_surface,
			piece[ShellFacts.ACROSS] as Dictionary, bool(piece[ShellFacts.NOBODY]))
		LapSpy_room_sides.lap("room_sides:75")
		view._piece = {}
		LapSpy_room_sides.lap("room_sides:76")
		view.piece_span = Vector2.ZERO
		LapSpy_room_sides.lap("room_sides:77")
		(view.long_sides[side] as Array).append([piece_shell, piece_surface, across_cell, boundary, Vector2(from, to)])
	LapSpy_room_sides.lap("room_sides:78")
	var summary: Dictionary = closed[ShellFacts.SUMMARY]
	LapSpy_room_sides.lap("room_sides:79")
	view.segment = Transform3D.IDENTITY
	LapSpy_room_sides.lap("room_sides:80")
	view.land_segment = Transform3D.IDENTITY
	LapSpy_room_sides.lap("room_sides:81")
	view.boundary_styles[side] = str(summary.get(ShellFacts.KIND, "none"))
	LapSpy_room_sides.lap("room_sides:82")
	view.cave_sides[side] = str(summary.get(ShellFacts.CAVE, ""))
	LapSpy_room_sides.lap("room_sides:83")
	view.open_sides[side] = bool(closed[ShellFacts.OPENED])
	LapSpy_room_sides.lap("room_sides:84")
	view.mouth_sides[side] = bool(summary.get(ShellFacts.MOUTH, false))
	LapSpy_room_sides.lap("room_sides:85")
	view.building_sides[side] = bool(summary.get(ShellFacts.BUILDING, false))
	LapSpy_room_sides.lap("room_sides:86")
	view.door_entries[side] = summary.get(ShellFacts.ENTRY, {})
	LapSpy_room_sides.lap("room_sides:87")
	view.doors_away[side] = bool(summary.get(ShellFacts.AWAY, false))
	LapSpy_room_sides.lap("room_sides:88")
	view.wide_sides[side] = bool(summary.get(ShellFacts.WIDE, false))
	LapSpy_room_sides.lap("room_sides:89")
	if bool(closed[ShellFacts.WITH_DOOR]):
		LapSpy_room_sides.lap("room_sides:90")
		view.doors.append(Grid.SIDES[side])

static func build_side(view: MapRoomView, side: int, opening: bool, door: bool, shell: Node3D, surface: Node3D, across: Dictionary,
		nobody: bool) -> void:
	LapSpy_room_sides.lap("room_sides:94")
	var plane: Vector3 = view.normals[side] * Grid.SIZE / 2
	LapSpy_room_sides.lap("room_sides:95")
	FrameBudget.begin(&"side.shaft", view.id)
	LapSpy_room_sides.lap("room_sides:96")
	ShaftLiner.build(view, surface, side)
	LapSpy_room_sides.lap("room_sides:97")
	FrameBudget.end(&"side.shaft")
	LapSpy_room_sides.lap("room_sides:98")
	var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
	LapSpy_room_sides.lap("room_sides:99")
	var face: bool = bool(step.get("face", false)) and not bool(step.get("plinth", false))
	LapSpy_room_sides.lap("room_sides:100")
	var lift: float = float(step.get("rise", 0.0)) * 0.5 if not step.is_empty() and not face else 0.0
	LapSpy_room_sides.lap("room_sides:101")
	if lift != 0.0:
		LapSpy_room_sides.lap("room_sides:102")
		shell.position.y = lift
		LapSpy_room_sides.lap("room_sides:103")
		if surface.get_parent() != shell:
			LapSpy_room_sides.lap("room_sides:104")
			surface.position.y = lift
		LapSpy_room_sides.lap("room_sides:105")
		surface.set_meta("plane_center", plane + Vector3.UP * lift)
	LapSpy_room_sides.lap("room_sides:106")
	var kind: String = view.boundary_styles[side]
	LapSpy_room_sides.lap("room_sides:107")
	var baked: bool = view.room_build != null and view.room_build.drawn_by_bake(view.id, side)
	LapSpy_room_sides.lap("room_sides:108")
	if not baked and SeaCliffs.applies(view, side, door):
		LapSpy_room_sides.lap("room_sides:109")
		FrameBudget.begin(&"side.seacliff", view.id)
		LapSpy_room_sides.lap("room_sides:110")
		SeaCliffs.build(view, surface, side)
		LapSpy_room_sides.lap("room_sides:111")
		FrameBudget.end(&"side.seacliff")
	LapSpy_room_sides.lap("room_sides:112")
	if not baked and view.room_build != null and SidePieces.drawer_of(view.room_build.catalogue, view.id, side) == "way_in": return
	LapSpy_room_sides.lap("room_sides:113")
	if not baked and view.room_build != null and SidePieces.missing(view.room_build.catalogue, view.room_build.overlay, view.id, side): push_error("Bake miss: room %s side %s is a way the bake has no record for; nothing is drawn there; a bake error, the ratchet smoke holds 0, nothing guessed." % [view.id, Grid.SIDES[side]]); return
	LapSpy_room_sides.lap("room_sides:114")
	var stood_down: bool = baked
	LapSpy_room_sides.lap("room_sides:115")
	var style: Dictionary = RoomBands.side_style(view, side, kind) if kind in ["stone", "hedge"] else {}
	LapSpy_room_sides.lap("room_sides:116")
	if str(style.get("kind", "")) == "ruin_wall" and kind == "stone" and not door and not face and RoomBands.open_country(view, side):
		LapSpy_room_sides.lap("room_sides:117")
		kind = "rock"
	LapSpy_room_sides.lap("room_sides:118")
	if face and bool(step.get("climb", false)) and bool(WayOpenings.through(view, step).get("hidden", false)):
		LapSpy_room_sides.lap("room_sides:119")
		step = unseen(step)
	LapSpy_room_sides.lap("room_sides:120")
	FrameBudget.begin(&"side.face", view.id)
	LapSpy_room_sides.lap("room_sides:121")
	if face:
		LapSpy_room_sides.lap("room_sides:122")
		var rise: float = float(step["rise"])
		LapSpy_room_sides.lap("room_sides:123")
		var tree: bool = str(step.get("kind", "")) == "tree"
		LapSpy_room_sides.lap("room_sides:124")
		var walled_off: bool = not tree and not bool(step.get("climb", false)) and not bool(step.get("ledge", false)) \
			and RoomFaces.wall_holds_drop(RoomBuild.side(view, side), rise)
		LapSpy_room_sides.lap("room_sides:126")
		if kind == "stone" and tree:
			LapSpy_room_sides.lap("room_sides:127")
			for piece: Node in surface.get_children():
				LapSpy_room_sides.lap("room_sides:128")
				if piece is Node3D:
					LapSpy_room_sides.lap("room_sides:129")
					(piece as Node3D).position.y += maxf(0.0, rise)
			LapSpy_room_sides.lap("room_sides:130")
			RoomFaces.build_face(view, surface, side, plane, step)
		elif kind == "stone" or stood_down and not opening and not door:
			LapSpy_room_sides.lap("room_sides:132")
			var top: float = CeilingScript.tallest_under(surface, view)
			LapSpy_room_sides.lap("room_sides:133")
			var tiers: bool = top > 0.1 and (absf(rise) + top) / top > FACE_STRETCH_MOST
			LapSpy_room_sides.lap("room_sides:134")
			var in_wall: Dictionary = step
			LapSpy_room_sides.lap("room_sides:135")
			if tiers:
				LapSpy_room_sides.lap("room_sides:136")
				if stand_in_tiers(view, surface, step, rise, top, opening and door):
					LapSpy_room_sides.lap("room_sides:137")
					in_wall = held_by_wall(step)
			else:
				LapSpy_room_sides.lap("room_sides:139")
				if top > 0.1:
					LapSpy_room_sides.lap("room_sides:140")
					var stretch: float = (absf(rise) + top) / top
					LapSpy_room_sides.lap("room_sides:141")
					for piece: Node in surface.get_children():
						LapSpy_room_sides.lap("room_sides:142")
						if piece is Node3D:
							LapSpy_room_sides.lap("room_sides:143")
							var node := piece as Node3D
							LapSpy_room_sides.lap("room_sides:144")
							node.position.y = node.position.y * stretch + minf(0.0, rise)
							LapSpy_room_sides.lap("room_sides:145")
							node.scale.y *= stretch
				LapSpy_room_sides.lap("room_sides:146")
				in_wall = held_by_wall(step)
			LapSpy_room_sides.lap("room_sides:147")
			if not walled_off:
				LapSpy_room_sides.lap("room_sides:148")
				RoomFaces.build_face(view, surface, side, plane, in_wall)
		elif not walled_off and (kind != "none" or not opening or str(step.get("kind", "")) != "tree"):
			LapSpy_room_sides.lap("room_sides:150")
			RoomFaces.build_face(view, surface, side, plane, step)
	LapSpy_room_sides.lap("room_sides:151")
	if not face and view.catalogue_of() != null:
		LapSpy_room_sides.lap("room_sides:152")
		RoomFaces.stand_blind(view, surface, side, plane, RoomFaces.in_piece(MapRoomView.level_step(view.catalogue_of(), view.id, side), view.piece_span))
	LapSpy_room_sides.lap("room_sides:153")
	FrameBudget.end(&"side.face")
	LapSpy_room_sides.lap("room_sides:154")
	FrameBudget.begin(&"side.lips", view.id)
	LapSpy_room_sides.lap("room_sides:155")
	RoomCliffs.build_corner_lips(view, side)
	LapSpy_room_sides.lap("room_sides:156")
	FrameBudget.end(&"side.lips")
	LapSpy_room_sides.lap("room_sides:157")
	FrameBudget.begin(&"side.face", view.id)
	LapSpy_room_sides.lap("room_sides:158")
	if bool(step.get("lip", false)) and not view.aloft and not view.bridge:
		LapSpy_room_sides.lap("room_sides:159")
		RoomFaces.build_face(view, surface, side, plane, step)
	LapSpy_room_sides.lap("room_sides:160")
	FrameBudget.end(&"side.face")
	LapSpy_room_sides.lap("room_sides:161")
	if opening and not door and side < view.climb_sides.size() and view.climb_sides[side] and not view.aloft and not view.bridge:
		LapSpy_room_sides.lap("room_sides:162")
		FrameBudget.begin(&"side.scramble", view.id)
		LapSpy_room_sides.lap("room_sides:163")
		RoomExits.build_scramble(view, surface, side, plane, lift)
		LapSpy_room_sides.lap("room_sides:164")
		FrameBudget.end(&"side.scramble")
	LapSpy_room_sides.lap("room_sides:165")
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else null
	LapSpy_room_sides.lap("room_sides:166")
	FrameBudget.begin(&"side.arches", view.id)
	LapSpy_room_sides.lap("room_sides:167")
	RoomMaterials.dress_made(view, side, RoomArches.stand(view, catalogue, surface, side, plane, lift, opening, door), across, nobody)
	LapSpy_room_sides.lap("room_sides:168")
	FrameBudget.end(&"side.arches")
	LapSpy_room_sides.lap("room_sides:169")
	FrameBudget.begin(&"side.fronts", view.id)
	LapSpy_room_sides.lap("room_sides:170")
	RoomMaterials.dress_made(view, side, PlaceFronts.stand(view, catalogue, surface, side, plane, lift), across, nobody)
	LapSpy_room_sides.lap("room_sides:171")
	FrameBudget.end(&"side.fronts")

static func unseen(step: Dictionary) -> Dictionary:
	LapSpy_room_sides.lap("room_sides:174")
	var hidden: Dictionary = step.duplicate()
	LapSpy_room_sides.lap("room_sides:175")
	hidden["climb"] = false
	LapSpy_room_sides.lap("room_sides:176")
	hidden["ledge"] = false
	LapSpy_room_sides.lap("room_sides:177")
	return hidden

static func held_by_wall(step: Dictionary) -> Dictionary:
	LapSpy_room_sides.lap("room_sides:180")
	var held: Dictionary = step.duplicate()
	LapSpy_room_sides.lap("room_sides:181")
	held["walled"] = true
	LapSpy_room_sides.lap("room_sides:182")
	return held

static func stated_open(view: MapRoomView, side: int) -> bool:
	LapSpy_room_sides.lap("room_sides:185")
	if view._catalogue == null or view._overlay == null or side >= view.door_entries.size():
		LapSpy_room_sides.lap("room_sides:186")
		return false
	LapSpy_room_sides.lap("room_sides:187")
	if not bool(view.door_entries[side].get("secret", false)):
		LapSpy_room_sides.lap("room_sides:188")
		return false
	LapSpy_room_sides.lap("room_sides:189")
	return str((view._overlay.resolve(view._catalogue, view.id).get("boundaries", {}) as Dictionary).get(BakedRooms.SIDES[side], "")) == "none"

static func side_top(view: MapRoomView, side: int, roof: bool) -> float:
	LapSpy_room_sides.lap("room_sides:192")
	if TypedRead.flag(RoomBuild.side(view, side), "railing"):
		LapSpy_room_sides.lap("room_sides:193")
		return -INF if roof else 0.0
	LapSpy_room_sides.lap("room_sides:194")
	if view.freed_sides.has(side):
		LapSpy_room_sides.lap("room_sides:195")
		return float(view.freed_sides[side]["roof" if roof else "top"])
	LapSpy_room_sides.lap("room_sides:196")
	var baked: float = RoomBuild.wall_top(view, side)
	LapSpy_room_sides.lap("room_sides:197")
	if roof:
		LapSpy_room_sides.lap("room_sides:198")
		var own: float = MapRoof.tallest_in(view.wall_shells[side], view, -INF) if side < view.wall_shells.size() else -INF
		LapSpy_room_sides.lap("room_sides:199")
		return maxf(own, baked) if baked > 0.0 else own
	LapSpy_room_sides.lap("room_sides:200")
	return maxf(CeilingScript.tallest_under(view.wall_groups[side], view) if side < view.wall_groups.size() else 0.0, RoomBuild.own_top(view, side))

static func free_side(view: MapRoomView, side: int) -> bool:
	LapSpy_room_sides.lap("room_sides:203")
	if view.freed_sides.has(side) or view.plan_pending or side >= view.wall_shells.size() or side >= view.wall_groups.size() \
			or not (view.long_sides[side] as Array).is_empty():
		LapSpy_room_sides.lap("room_sides:205")
		return false
	LapSpy_room_sides.lap("room_sides:206")
	var group: Node3D = view.wall_groups[side]
	LapSpy_room_sides.lap("room_sides:207")
	view.freed_sides[side] = {"top": side_top(view, side, false), "roof": side_top(view, side, true), "door": WayObject.middle_of(view, side)}
	LapSpy_room_sides.lap("room_sides:208")
	var holders: Array[Node3D] = [view.wall_shells[side], group]
	LapSpy_room_sides.lap("room_sides:209")
	var twin: Node3D = view.ground_twins.get(group.get_instance_id())
	LapSpy_room_sides.lap("room_sides:210")
	if twin != null and is_instance_valid(twin):
		LapSpy_room_sides.lap("room_sides:211")
		holders.append(twin)
	LapSpy_room_sides.lap("room_sides:212")
	for holder: Node3D in holders:
		LapSpy_room_sides.lap("room_sides:213")
		for child: Node in holder.get_children():
			LapSpy_room_sides.lap("room_sides:214")
			if child == group:
				LapSpy_room_sides.lap("room_sides:215")
				continue
			LapSpy_room_sides.lap("room_sides:216")
			holder.remove_child(child)
			LapSpy_room_sides.lap("room_sides:217")
			child.queue_free()
	LapSpy_room_sides.lap("room_sides:218")
	return true

const FACE_STRETCH_MOST: float = 1.5
const OVER_FACE: StringName = &"over_face"
const TIER_SINK: float = 0.35

static func stand_in_tiers(view: MapRoomView, surface: Node3D, step: Dictionary, rise: float, top: float, doored: bool) -> bool:
	LapSpy_room_sides.lap("room_sides:225")
	var pieces: Array[Node3D] = []
	LapSpy_room_sides.lap("room_sides:226")
	for piece: Node in surface.get_children():
		LapSpy_room_sides.lap("room_sides:227")
		if piece is Node3D:
			LapSpy_room_sides.lap("room_sides:228")
			pieces.append(piece as Node3D)
	LapSpy_room_sides.lap("room_sides:229")
	var lower_here: bool = rise > 0.0
	LapSpy_room_sides.lap("room_sides:230")
	if doored:
		LapSpy_room_sides.lap("room_sides:231")
		return lower_here
	LapSpy_room_sides.lap("room_sides:232")
	var other: String = str(step.get("room", ""))
	LapSpy_room_sides.lap("room_sides:233")
	var here_built: bool = view._catalogue == null or BakedRooms.built(view._catalogue, view.id)
	LapSpy_room_sides.lap("room_sides:234")
	var there_built: bool = view._catalogue != null and not other.is_empty() and view._catalogue.room_table.has(other) \
		and BakedRooms.built(view._catalogue, other)
	LapSpy_room_sides.lap("room_sides:236")
	var want_lower: bool = here_built if lower_here else there_built
	LapSpy_room_sides.lap("room_sides:237")
	var want_upper: bool = (there_built if lower_here else here_built) or not want_lower
	LapSpy_room_sides.lap("room_sides:238")
	var low: float = minf(1.0, absf(rise) / top) if want_lower and want_upper else 1.0
	LapSpy_room_sides.lap("room_sides:239")
	var foot: float = minf(0.0, rise)
	LapSpy_room_sides.lap("room_sides:240")
	var head: float = maxf(0.0, rise)
	LapSpy_room_sides.lap("room_sides:241")
	var copies: Array[Node3D] = []
	LapSpy_room_sides.lap("room_sides:242")
	if want_lower and want_upper:
		LapSpy_room_sides.lap("room_sides:243")
		for piece: Node3D in pieces:
			LapSpy_room_sides.lap("room_sides:244")
			var copy: Node3D = piece.duplicate() as Node3D
			LapSpy_room_sides.lap("room_sides:245")
			surface.add_child(copy)
			LapSpy_room_sides.lap("room_sides:246")
			copies.append(copy)
	LapSpy_room_sides.lap("room_sides:247")
	var own_low: bool = lower_here if (want_lower and want_upper) else want_lower
	LapSpy_room_sides.lap("room_sides:248")
	for piece: Node3D in (pieces if own_low else copies):
		LapSpy_room_sides.lap("room_sides:249")
		piece.position.y += foot
		LapSpy_room_sides.lap("room_sides:250")
		piece.scale.y *= low
	LapSpy_room_sides.lap("room_sides:251")
	for piece: Node3D in (copies if own_low else pieces):
		LapSpy_room_sides.lap("room_sides:252")
		piece.position.y += head
		LapSpy_room_sides.lap("room_sides:253")
		RoomGroundFrame.reach_down(piece, TIER_SINK)
		LapSpy_room_sides.lap("room_sides:254")
		if lower_here:
			LapSpy_room_sides.lap("room_sides:255")
			piece.set_meta(OVER_FACE, true)
	LapSpy_room_sides.lap("room_sides:256")
	return want_lower

const PLAIN_SPAN: Dictionary = {"mannish": Vector2(0.58, 0.88), "dwarven": Vector2(0.12, 0.84)}
const COURSE_PIECE: String = "wall_course"

static func course_of(piece: MeshInstance3D) -> Mesh:
	LapSpy_room_sides.lap("room_sides:262")
	var plain: Mesh = plain_of(piece)
	LapSpy_room_sides.lap("room_sides:263")
	var kind: String = piece_kind(piece)
	LapSpy_room_sides.lap("room_sides:264")
	if not kind in ["wall", "wall_half", "wall_detail"] or not WallPieceFacts.look_of(piece) in ["", "kit", "tint"]:
		LapSpy_room_sides.lap("room_sides:265")
		return plain
	LapSpy_room_sides.lap("room_sides:266")
	var source: Mesh = plain if plain != null else piece.mesh
	LapSpy_room_sides.lap("room_sides:267")
	var kit: String = CaveKit.kit_of(source)
	LapSpy_room_sides.lap("room_sides:268")
	if kit.is_empty():
		LapSpy_room_sides.lap("room_sides:269")
		return plain
	LapSpy_room_sides.lap("room_sides:270")
	if kind != "wall_half" and WallKits.has_piece(kit, COURSE_PIECE):
		LapSpy_room_sides.lap("room_sides:271")
		var upper: Mesh = CaveKit.mesh(COURSE_PIECE, CaveKit.family_of(source), kit)
		LapSpy_room_sides.lap("room_sides:272")
		if upper != null and CaveKit.kit_of(upper) == kit:
			LapSpy_room_sides.lap("room_sides:273")
			return upper
	LapSpy_room_sides.lap("room_sides:274")
	if not PLAIN_SPAN.has(kit):
		LapSpy_room_sides.lap("room_sides:275")
		return plain
	LapSpy_room_sides.lap("room_sides:276")
	var span: Vector2 = PLAIN_SPAN[kit]
	LapSpy_room_sides.lap("room_sides:277")
	if ModelMeshes.is_stand_in(source):
		LapSpy_room_sides.lap("room_sides:278")
		return ModelMeshes.derived(source, func() -> Mesh: return plain_slice(source, span))
	LapSpy_room_sides.lap("room_sides:279")
	return MaterialLibrary.shapes().built("wall_course|%d|%s" % [source.get_instance_id(), span],
		func() -> Mesh: return plain_slice(source, span))

static func plain_slice(mesh: Mesh, span: Vector2) -> Mesh:
	LapSpy_room_sides.lap("room_sides:283")
	var box: AABB = mesh.get_aabb()
	LapSpy_room_sides.lap("room_sides:284")
	var low: float = box.position.y + box.size.y * span.x
	LapSpy_room_sides.lap("room_sides:285")
	var high: float = box.position.y + box.size.y * span.y
	LapSpy_room_sides.lap("room_sides:286")
	var made := ArrayMesh.new()
	LapSpy_room_sides.lap("room_sides:287")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_room_sides.lap("room_sides:288")
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		LapSpy_room_sides.lap("room_sides:289")
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_room_sides.lap("room_sides:290")
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
		LapSpy_room_sides.lap("room_sides:291")
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
		LapSpy_room_sides.lap("room_sides:292")
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
		LapSpy_room_sides.lap("room_sides:293")
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(points.size()))
		LapSpy_room_sides.lap("room_sides:294")
		var tool := SurfaceTool.new()
		LapSpy_room_sides.lap("room_sides:295")
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		LapSpy_room_sides.lap("room_sides:296")
		var kept: int = 0
		LapSpy_room_sides.lap("room_sides:297")
		for t: int in range(0, order.size() - 2, 3):
			LapSpy_room_sides.lap("room_sides:298")
			var polygon: Array = []
			LapSpy_room_sides.lap("room_sides:299")
			for k: int in range(3):
				LapSpy_room_sides.lap("room_sides:300")
				var i: int = order[t + k]
				LapSpy_room_sides.lap("room_sides:301")
				polygon.append([points[i], normals[i] if not normals.is_empty() else Vector3.UP, uvs[i] if not uvs.is_empty() else Vector2.ZERO,
					colours[i] if not colours.is_empty() else Color.WHITE])
			LapSpy_room_sides.lap("room_sides:303")
			for cut: Array in [[low, 1.0], [high, -1.0]]:
				LapSpy_room_sides.lap("room_sides:304")
				var next: Array = []
				LapSpy_room_sides.lap("room_sides:305")
				for k: int in range(polygon.size()):
					LapSpy_room_sides.lap("room_sides:306")
					var a: Array = polygon[k]
					LapSpy_room_sides.lap("room_sides:307")
					var b: Array = polygon[(k + 1) % polygon.size()]
					LapSpy_room_sides.lap("room_sides:308")
					var a_in: bool = ((a[0] as Vector3).y - float(cut[0])) * float(cut[1]) >= 0.0
					LapSpy_room_sides.lap("room_sides:309")
					var b_in: bool = ((b[0] as Vector3).y - float(cut[0])) * float(cut[1]) >= 0.0
					LapSpy_room_sides.lap("room_sides:310")
					if a_in:
						LapSpy_room_sides.lap("room_sides:311")
						next.append(a)
					LapSpy_room_sides.lap("room_sides:312")
					if a_in != b_in:
						LapSpy_room_sides.lap("room_sides:313")
						var share: float = (float(cut[0]) - (a[0] as Vector3).y) / ((b[0] as Vector3).y - (a[0] as Vector3).y)
						LapSpy_room_sides.lap("room_sides:314")
						next.append([(a[0] as Vector3).lerp(b[0], share), ((a[1] as Vector3).lerp(b[1], share)).normalized(),
							(a[2] as Vector2).lerp(b[2], share), (a[3] as Color).lerp(b[3], share)])
				LapSpy_room_sides.lap("room_sides:316")
				polygon = next
				LapSpy_room_sides.lap("room_sides:317")
				if polygon.size() < 3:
					LapSpy_room_sides.lap("room_sides:318")
					break
			LapSpy_room_sides.lap("room_sides:319")
			for k: int in range(1, polygon.size() - 1):
				LapSpy_room_sides.lap("room_sides:320")
				for corner: Array in [polygon[0], polygon[k], polygon[k + 1]]:
					LapSpy_room_sides.lap("room_sides:321")
					tool.set_normal(corner[1])
					LapSpy_room_sides.lap("room_sides:322")
					if not uvs.is_empty():
						LapSpy_room_sides.lap("room_sides:323")
						tool.set_uv(corner[2])
					LapSpy_room_sides.lap("room_sides:324")
					if not colours.is_empty():
						LapSpy_room_sides.lap("room_sides:325")
						tool.set_color(corner[3])
					LapSpy_room_sides.lap("room_sides:326")
					tool.add_vertex((corner[0] as Vector3) - Vector3(0.0, low - box.position.y, 0.0))
				LapSpy_room_sides.lap("room_sides:327")
				kept += 1
		LapSpy_room_sides.lap("room_sides:328")
		if kept == 0:
			LapSpy_room_sides.lap("room_sides:329")
			continue
		LapSpy_room_sides.lap("room_sides:330")
		if not uvs.is_empty():
			LapSpy_room_sides.lap("room_sides:331")
			tool.generate_tangents()
		LapSpy_room_sides.lap("room_sides:332")
		GpuReadback.made(tool, made)
		LapSpy_room_sides.lap("room_sides:333")
		made.surface_set_material(made.get_surface_count() - 1, mesh.surface_get_material(surface))
	LapSpy_room_sides.lap("room_sides:334")
	return made if made.get_surface_count() > 0 else mesh

static func piece_kind(piece: MeshInstance3D) -> String:
	LapSpy_room_sides.lap("room_sides:337")
	var kind: String = WallPieceFacts.kind_of(piece)
	LapSpy_room_sides.lap("room_sides:338")
	return kind if not kind.is_empty() else CaveKit.piece_of(piece.mesh)

static func plain_of(piece: MeshInstance3D) -> Mesh:
	LapSpy_room_sides.lap("room_sides:341")
	var kind: String = piece_kind(piece)
	LapSpy_room_sides.lap("room_sides:342")
	if not kind in ["wall", "wall_half", "wall_detail"]:
		LapSpy_room_sides.lap("room_sides:343")
		return null
	LapSpy_room_sides.lap("room_sides:344")
	var want: String = "wall_half" if kind == "wall_half" else WallKits.PLAIN
	LapSpy_room_sides.lap("room_sides:345")
	var look: String = WallPieceFacts.look_of(piece)
	LapSpy_room_sides.lap("room_sides:346")
	if not look in ["", "kit", "tint"]:
		LapSpy_room_sides.lap("room_sides:347")
		var upper: Mesh = WallPieces.course(want, look)
		LapSpy_room_sides.lap("room_sides:348")
		if upper != null:
			LapSpy_room_sides.lap("room_sides:349")
			return upper
		LapSpy_room_sides.lap("room_sides:350")
		var dressed: Mesh = WallPieces.mesh(want, look)
		LapSpy_room_sides.lap("room_sides:351")
		return dressed if dressed != null and dressed != piece.mesh else null
	LapSpy_room_sides.lap("room_sides:352")
	var family: String = CaveKit.family_of(piece.mesh)
	LapSpy_room_sides.lap("room_sides:353")
	var kit: String = CaveKit.kit_of(piece.mesh)
	LapSpy_room_sides.lap("room_sides:354")
	if family == "natural" and kit.is_empty():
		LapSpy_room_sides.lap("room_sides:355")
		return null
	LapSpy_room_sides.lap("room_sides:356")
	var upper: Mesh = CaveKit.course(kit, want)
	LapSpy_room_sides.lap("room_sides:357")
	if upper != null:
		LapSpy_room_sides.lap("room_sides:358")
		return upper
	LapSpy_room_sides.lap("room_sides:359")
	var plain: Mesh = CaveKit.mesh(want, family, kit)
	LapSpy_room_sides.lap("room_sides:360")
	if plain == null or plain == piece.mesh or CaveKit.kit_of(plain) != kit:
		LapSpy_room_sides.lap("room_sides:361")
		return null
	LapSpy_room_sides.lap("room_sides:362")
	return plain

static func lone_door(view: MapRoomView, side: int, opening: bool, door: bool, kind: String, face: bool) -> bool:
	LapSpy_room_sides.lap("room_sides:365")
	if view.terrain in ["CITY", "INDOORS"]:
		LapSpy_room_sides.lap("room_sides:366")
		return false
	LapSpy_room_sides.lap("room_sides:367")
	return door and opening and view.sky == BakedRooms.OPEN and not view.indoor and kind in ["stone", "hedge", "rock"] \
		and (side >= view.cave_sides.size() or view.cave_sides[side].is_empty()) and not face \
		and not (side < view.building_sides.size() and view.building_sides[side]) \
		and side < view.doors_away.size() and view.doors_away[side]

static func walled(view: MapRoomView, side: int, opening: bool, door: bool) -> bool:
	LapSpy_room_sides.lap("room_sides:373")
	if side < 0 or side >= view.boundary_styles.size() or view.aloft:
		LapSpy_room_sides.lap("room_sides:374")
		return true
	LapSpy_room_sides.lap("room_sides:375")
	if bool(RoomBuild.side(view, side).get("drawn", false)):
		LapSpy_room_sides.lap("room_sides:376")
		return bool(RoomBuild.side(view, side)["walled"])
	LapSpy_room_sides.lap("room_sides:377")
	var kind: String = view.boundary_styles[side]
	LapSpy_room_sides.lap("room_sides:378")
	if kind == "none":
		LapSpy_room_sides.lap("room_sides:379")
		return false
	LapSpy_room_sides.lap("room_sides:380")
	var family: String = view.cave_sides[side] if side < view.cave_sides.size() else ""
	LapSpy_room_sides.lap("room_sides:381")
	if not family.is_empty() and WallKits.available(family):
		LapSpy_room_sides.lap("room_sides:382")
		return true
	LapSpy_room_sides.lap("room_sides:383")
	if kind != "stone":
		LapSpy_room_sides.lap("room_sides:384")
		return false
	LapSpy_room_sides.lap("room_sides:385")
	var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
	LapSpy_room_sides.lap("room_sides:386")
	var face: bool = bool(step.get("face", false)) and not bool(step.get("plinth", false))
	LapSpy_room_sides.lap("room_sides:387")
	if lone_door(view, side, opening, door, kind, face):
		LapSpy_room_sides.lap("room_sides:388")
		return false
	LapSpy_room_sides.lap("room_sides:389")
	var style: String = str(RoomBands.side_style(view, side, kind).get("kind", ""))
	LapSpy_room_sides.lap("room_sides:390")
	if LowWallRun.applies(style) and not opening and not door and not face:
		LapSpy_room_sides.lap("room_sides:391")
		return false
	LapSpy_room_sides.lap("room_sides:392")
	return not (style == "ruin_wall" and not door and not face and RoomBands.open_country(view, side))

