class_name RoomSides
extends RefCounted

const CeilingScript = preload("res://src/runtime/rooms/room_ceiling.gd")

static func build_segments(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, index: BuildingIndex, side: int, pieces: Array[Dictionary]) -> void:
	var layout: MapLayout = catalogue.layout
	var rect: Rect2 = layout.rect_of(view.id)
	var scale: float = MapLayout.room_scale(layout, view.id)
	var relief: float = maxf(layout.ground.relief_scale(view.id), 0.01)
	var storey: int = layout.storey_of(view.id)
	var span: Vector2 = RoomSpots.side_span(rect, side)
	var shell := Node3D.new()
	view.add_child(shell)
	view.wall_shells.append(shell)
	var surface := Node3D.new()
	shell.add_child(surface)
	view.wall_groups.append(surface)
	surface.set_meta("plane_center", view.normals[side] * Grid.SIZE / 2)
	view.boundary_styles.append("none")
	view.cave_sides.append("")
	view.side_kits.append("")
	view.open_sides.append(false)
	view.mouth_sides.append(false)
	view.building_sides.append(false)
	view.wide_sides.append(false)
	view.door_entries.append({})
	view.door_faces.append(3)
	view.doors_away.append(false)
	var back := Basis.from_scale(Vector3(1.0 / rect.size.x, 1.0, 1.0 / rect.size.y))
	var centre: Vector2 = rect.get_center()
	var reach: float = (rect.size.x if side % 2 == 0 else rect.size.y) * 0.5 * Grid.SIZE
	var beyond: float = ((rect.position.x - 0.5) if side == 0 else (rect.end.x + 0.5)) if side % 2 == 0 \
		else ((rect.end.y + 0.5) if side == 1 else (rect.position.y - 0.5))
	var middle_of_side: float = (span.x + span.y) * 0.5
	var summary: Dictionary = {}
	var summary_rank: int = -1
	var opened: bool = false
	var with_door: bool = false
	var open_way: bool = false
	for piece: Dictionary in pieces:
		if bool(piece["way"]) or bool(piece["open"]):
			var leaving: Dictionary = KnownExits.run_closure_on(catalogue, view.id, side, piece["rooms"], bool(piece["way"]))
			RoomDoors.close_to_frame(view, catalogue, overlay, side, piece["rooms"], leaving)
			open_way = open_way or (str(leaving["kind"]) == "none" and not bool(leaving["door"]))
	for piece: Dictionary in pieces:
		var neighbours: Array = piece["rooms"]
		var own_way: bool = bool(piece["way"])
		var boundary: Dictionary = KnownExits.run_closure_on(catalogue, view.id, side, neighbours, own_way)
		RoomDoors.close_to_frame(view, catalogue, overlay, side, neighbours, boundary)
		open_to_unclaimed(view, catalogue, overlay, side, piece, boundary)
		if open_way and neighbours.is_empty() and not own_way and not bool(piece["open"]) and not bool(piece["closed"]):
			boundary["kind"] = "none"
			boundary["opening"] = false
			boundary["door"] = false
		if bool(piece["closed"]):
			boundary["opening"] = false
			boundary["door"] = false
			boundary["mouth"] = false
		if view.bridge and not boundary["door"]:
			boundary["kind"] = "none"
		if neighbours.is_empty():
			var mid: float = (float(piece["from"]) + float(piece["to"])) * 0.5
			RoomDoors.open_to_footprint(view, catalogue, overlay, side, RectIndex.cell_at(Vector2(beyond, mid) if side % 2 == 0 else Vector2(mid, beyond), storey), boundary)
		view.open_to_envelope(catalogue, overlay, neighbours, boundary)
		var here: bool = own_way or bool(piece["open"])
		view.boundary_styles[side] = boundary["kind"]
		view.cave_sides[side] = BakedRooms.cave_masonry(catalogue, view.id, side, neighbours)
		view.side_kits[side] = RoomMaterials.side_kit(view, catalogue, overlay, neighbours)
		view.open_sides[side] = bool(boundary["opening"])
		view.mouth_sides[side] = bool(boundary.get("mouth", false))
		view.building_sides[side] = view.neighbouring_building(catalogue, index, side, neighbours)
		view.wide_sides[side] = view.open_wide(catalogue, overlay, boundary, neighbours)
		view.door_entries[side] = KnownExits.entry_on(catalogue, view.id, side) if here else {}
		view.door_faces[side] = int(BakedEdges.door_on(catalogue, view.id, side).get("faces", 3))
		var joined: bool = false
		for other: Variant in neighbours:
			joined = joined or ElevationRead.joined_across(catalogue, view.id, side, str(other))
		view.doors_away[side] = bool(boundary["door"]) and not joined
		var from: float = piece["from"]
		var to: float = piece["to"]
		var middle_along: float = (from + to) * 0.5
		var along: float = (middle_along - (centre.y if side % 2 == 0 else centre.x)) * Grid.SIZE
		var middle: Vector3 = view.normals[side] * (reach - Grid.SIZE * 0.5 * scale) \
			+ (Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0))
		var length: float = to - from
		var drawn := Basis.from_scale(Vector3(scale, scale, length) if side % 2 == 0 else Vector3(length, scale, scale))
		view.segment = Transform3D(back * drawn, back * middle)
		var land: float = scale / relief
		var land_middle: Vector3 = view.normals[side] * (reach - Grid.SIZE * 0.5 * land) \
			+ (Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0))
		view.land_segment = Transform3D(back * Basis.from_scale(Vector3(land, land, length) if side % 2 == 0 else Vector3(length, land, land)),
			back * land_middle)
		var piece_shell := Node3D.new()
		piece_shell.transform = view.segment
		shell.add_child(piece_shell)
		var piece_surface := Node3D.new()
		piece_surface.transform = view.segment
		piece_surface.set_meta("piece", true)
		surface.add_child(piece_surface)
		var across_cell: Vector3i = RectIndex.cell_at(
			Vector2(beyond, middle_along) if side % 2 == 0 else Vector2(middle_along, beyond), storey)
		if is_equal_approx(scale, 1.0) and is_equal_approx(length, 1.0) and absf(middle_along - roundf(middle_along)) < 0.001 \
				and not view.miniature:
			view._piece = {"cell": across_cell - Grid.OFFSETS[side], "rooms": neighbours}
		RoomSides.build_side(view, side, bool(boundary["opening"]), bool(boundary["door"]), piece_shell, piece_surface)
		view._piece = {}
		(view.long_sides[side] as Array).append([piece_shell, piece_surface, across_cell, boundary, Vector2(from, to)])
		opened = opened or bool(boundary["opening"])
		with_door = with_door or bool(boundary["door"])
		var rank: int = 3 if own_way else 2 if bool(piece["open"]) \
			else 1 if from <= middle_of_side + RoomSpots.ALONG_EPSILON and middle_of_side <= to + RoomSpots.ALONG_EPSILON else 0
		if rank > summary_rank:
			summary_rank = rank
			summary = {"kind": view.boundary_styles[side], "cave": view.cave_sides[side], "mouth": view.mouth_sides[side],
				"building": view.building_sides[side], "entry": view.door_entries[side],
				"away": view.doors_away[side], "wide": view.wide_sides[side]}
	view.segment = Transform3D.IDENTITY
	view.land_segment = Transform3D.IDENTITY
	view.boundary_styles[side] = str(summary.get("kind", "none"))
	view.cave_sides[side] = str(summary.get("cave", ""))
	view.open_sides[side] = opened
	view.mouth_sides[side] = bool(summary.get("mouth", false))
	view.building_sides[side] = bool(summary.get("building", false))
	view.door_entries[side] = summary.get("entry", {})
	view.doors_away[side] = bool(summary.get("away", false))
	view.wide_sides[side] = bool(summary.get("wide", false))
	if with_door:
		view.doors.append(Grid.SIDES[side])

static func open_to_unclaimed(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, side: int,
		piece: Dictionary, boundary: Dictionary) -> void:
	if not bool(piece.get("unclaimed", false)) or view.indoor or bool(boundary["opening"]) or bool(boundary["door"]):
		return
	if BakedRooms.on_side(catalogue, view.id, "stated", side) or bool(boundary.get("town_edge", false)):
		return
	if (overlay.resolve(catalogue, view.id).get("side_kinds", {}) as Dictionary).has(Grid.SIDES[side]):
		return
	boundary["kind"] = "none"
	boundary["mouth"] = false

static func build_side(view: MapRoomView, side: int, opening: bool, door: bool, shell: Node3D, surface: Node3D) -> void:
	var plane: Vector3 = view.normals[side] * Grid.SIZE / 2
	var clock: int = BuildClock.now()
	ShaftLiner.build(view, surface, side)
	clock = BuildClock.lap(&"side.shaft", clock)
	var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
	var face: bool = bool(step.get("face", false)) and not bool(step.get("plinth", false))
	var lift: float = float(step.get("rise", 0.0)) * 0.5 if not step.is_empty() and not face else 0.0
	if lift != 0.0:
		shell.position.y = lift
		if surface.get_parent() != shell:
			surface.position.y = lift
		surface.set_meta("plane_center", plane + Vector3.UP * lift)
	var kind: String = view.boundary_styles[side]
	var baked: bool = view.room_build != null and view.room_build.drawn_by_bake(view.id, side)
	if not baked and SeaCliffs.applies(view, side, door):
		SeaCliffs.build(view, surface, side)
	clock = BuildClock.lap(&"side.seacliff", clock)
	if not baked and view.room_build != null and SidePieces.drawer_of(view.room_build.catalogue, view.room_build.overlay, view.id, side) == "way_in": return
	if not baked and view.room_build != null and SidePieces.missing(view.room_build.catalogue, view.room_build.overlay, view.id, side): push_error("Bake miss: room %s side %s is a way the bake has no record for; nothing is drawn there; a bake error, the ratchet smoke holds 0, nothing guessed." % [view.id, Grid.SIDES[side]]); return
	var stood_down: bool = baked
	var framed: Vector2 = Vector2(NAN, 0.0) if door and view.room_build != null and (view.room_build.under_tower(view.id, side) or PalisadeRing.holds_door(view.room_build.catalogue, view.id, Grid.SIDES[side])) else view.room_build.entrance_of(view.id, side) if baked and (opening or door) else Vector2(NAN, NAN)
	var builds: bool = not baked and view.room_build != null \
		and SidePieces.city_draws(view.room_build.catalogue, view.room_build.overlay, view.id, side)
	var family: String = view.cave_sides[side]
	var free_door: bool = builds and lone_door(view, side, opening, door, kind, face)
	var slot: float = framed.x if not is_nan(framed.x) else RoomDoors.door_slot(view, side) if free_door else 0.0
	var home: String = home_door(view, side)
	if free_door and kind == "stone" and str(RoomDoors.door_of(view, side).get("family", "")).is_empty() and NatureKit.available() \
			and home.is_empty():
		var open_kind: String = open_door_kind(view.terrain)
		if not open_kind.is_empty():
			kind = open_kind
	var style: Dictionary = RoomBands.side_style(view, side, kind) if kind in ["stone", "hedge"] else {}
	if str(style.get("kind", "")) == "ruin_wall" and kind == "stone" and not door and not face and RoomBands.open_country(view, side):
		kind = "rock"
	if builds and LowWallRun.applies(str(style.get("kind", ""))) and kind == "stone" and not opening and not door and not face \
			and not view.aloft and LowWallRun.build(view, surface, side, plane, LowWallRun.piece_of(style), lift,
			float(style["height"]) if OverlaySchema.finite_number(style.get("height")) else NAN):
		RoomCliffs.build_corner_lips(view, side)
		return
	var kit: bool = builds and not family.is_empty() and kind != "none" and WallKits.available(family)
	if not kit and builds and (kind == "stone" or kind == "rock" and view.indoor and not face and not opening and not door) \
			and WallKits.available(view.masonry) and not free_door:
		family = view.masonry
		kit = true
	var plain: bool = door and opening and str(RoomDoors.door_of(view, side).get("leaf", "")) in ["slab", "furniture", "cloth"] \
		and not (side < view.mouth_sides.size() and view.mouth_sides[side])
	var through: bool = face and bool(step.get("climb", false))
	var way: Dictionary = WayOpenings.through(view, step) if through else {}
	if bool(way.get("hidden", false)):
		through = false
		step = step.duplicate()
		step["climb"] = false
		step["ledge"] = false
	var placed: bool = through and way.has("along") and not opening and not door and view.segment == Transform3D.IDENTITY \
		and str(step.get("kind", "")) != "tree"
	var planned: Dictionary = {}
	clock = BuildClock.lap(&"side.choose", clock)
	if kit:
		if placed:
			planned = WayOpenings.plan(view, side, family, way)
		view.build_cave_boundary(surface, side, plane, opening or through, door and not plain, family,
			side < view.wide_sides.size() and view.wide_sides[side] and not through and not plain,
			lift, planned.get("gap", Vector2.ZERO))
	clock = BuildClock.lap(&"side.kit_walls", clock)
	var natural: bool = builds and not kit and kind in ["rock", "hedge"] and NatureKit.available()
	if natural:
		surface.add_to_group(RoomBorders.BARRIER)
		FrameBudget.begin(&"room.side.border")
		RoomBorders.build_natural_boundary(view, surface, side, plane, kind, lift,
			[SidePlan.stretch(slot if free_door else 0.0, DOOR_PIECE + 1.0 if free_door else INF, opening, door)])
		FrameBudget.end(&"room.side.border")
	clock = BuildClock.lap(&"side.natural", clock)
	clock = BuildClock.lap(&"side.plain", clock)
	if face:
		var rise: float = float(step["rise"])
		var tree: bool = str(step.get("kind", "")) == "tree"
		if (kit or kind == "stone") and tree:
			for piece: Node in surface.get_children():
				if piece is Node3D:
					(piece as Node3D).position.y += maxf(0.0, rise)
			RoomFaces.build_face(view, surface, side, plane, step)
		elif kit or kind == "stone" or stood_down and not opening and not door:
			var top: float = CeilingScript.tallest_under(surface, view)
			var tiers: bool = top > 0.1 and (absf(rise) + top) / top > FACE_STRETCH_MOST
			var in_wall: Dictionary = step.duplicate()
			if tiers:
				in_wall["walled"] = stand_in_tiers(view, surface, step, rise, top, opening and door)
			else:
				if top > 0.1:
					var stretch: float = (absf(rise) + top) / top
					for piece: Node in surface.get_children():
						if piece is Node3D:
							var node := piece as Node3D
							node.position.y = node.position.y * stretch + minf(0.0, rise)
							node.scale.y *= stretch
				in_wall["walled"] = true
			RoomFaces.build_face(view, surface, side, plane, in_wall)
			WayOpenings.stand(view, surface, side, plane, planned, step)
		elif kind != "none" or not opening or str(step.get("kind", "")) != "tree":
			RoomFaces.build_face(view, surface, side, plane, step)
	clock = BuildClock.lap(&"side.face", clock)
	RoomCliffs.build_corner_lips(view, side)
	clock = BuildClock.lap(&"side.corner_lips", clock)
	if bool(step.get("lip", false)) and not view.aloft and not view.bridge:
		RoomFaces.build_face(view, surface, side, plane, step)
	clock = BuildClock.lap(&"side.face", clock)
	if opening and not door and side < view.climb_sides.size() and view.climb_sides[side] and not view.aloft and not view.bridge:
		RoomExits.build_scramble(view, surface, side, plane, lift)
	RoomArches.stand(view, view.room_build.catalogue if view.room_build != null else null, surface, side, plane, lift, opening, door); PlaceFronts.stand(view, view.room_build.catalogue if view.room_build != null else null, surface, side, plane, lift)
	BuildClock.lap(&"side.doorway", clock)

static func stated_open(view: MapRoomView, side: int) -> bool:
	if view._catalogue == null or view._overlay == null or side >= view.door_entries.size():
		return false
	if not bool(view.door_entries[side].get("secret", false)):
		return false
	return str((view._overlay.resolve(view._catalogue, view.id).get("boundaries", {}) as Dictionary).get(BakedRooms.SIDES[side], "")) == "none"

static func side_top(view: MapRoomView, side: int, roof: bool) -> float:
	if view.freed_sides.has(side):
		return float(view.freed_sides[side]["roof" if roof else "top"])
	var baked: float = RoomBuild.wall_top(view, side)
	if roof:
		var own: float = MapRoof.tallest_in(view.wall_shells[side], view, true, -INF) if side < view.wall_shells.size() else -INF
		return maxf(own, baked) if baked > 0.0 else own
	return maxf(CeilingScript.tallest_under(view.wall_groups[side], view) if side < view.wall_groups.size() else 0.0, baked)

static func free_side(view: MapRoomView, side: int) -> bool:
	if view.freed_sides.has(side) or view.plan_pending or side >= view.wall_shells.size() or side >= view.wall_groups.size() \
			or not (view.long_sides[side] as Array).is_empty():
		return false
	var group: Node3D = view.wall_groups[side]
	view.freed_sides[side] = {"top": side_top(view, side, false), "roof": side_top(view, side, true), "door": WayObject.middle_of(view, side)}
	var holders: Array[Node3D] = [view.wall_shells[side], group]
	var twin: Node3D = view.ground_twins.get(group.get_instance_id())
	if twin != null and is_instance_valid(twin):
		holders.append(twin)
	for holder: Node3D in holders:
		for child: Node in holder.get_children():
			if child == group:
				continue
			holder.remove_child(child)
			child.queue_free()
	return true

const FACE_STRETCH_MOST: float = 1.5
const OVER_FACE: StringName = &"over_face"
const TIER_SINK: float = 0.35

static func stand_in_tiers(view: MapRoomView, surface: Node3D, step: Dictionary, rise: float, top: float, doored: bool) -> bool:
	var pieces: Array[Node3D] = []
	for piece: Node in surface.get_children():
		if piece is Node3D:
			pieces.append(piece as Node3D)
	var lower_here: bool = rise > 0.0
	if doored:
		return lower_here
	var other: String = str(step.get("room", ""))
	var here_built: bool = view._catalogue == null or BakedRooms.built(view._catalogue, view.id)
	var there_built: bool = view._catalogue != null and not other.is_empty() and view._catalogue.rooms.has(other) \
		and BakedRooms.built(view._catalogue, other)
	var want_lower: bool = here_built if lower_here else there_built
	var want_upper: bool = (there_built if lower_here else here_built) or not want_lower
	var low: float = minf(1.0, absf(rise) / top) if want_lower and want_upper else 1.0
	var foot: float = minf(0.0, rise)
	var head: float = maxf(0.0, rise)
	var copies: Array[Node3D] = []
	if want_lower and want_upper:
		for piece: Node3D in pieces:
			var copy: Node3D = piece.duplicate() as Node3D
			surface.add_child(copy)
			copies.append(copy)
	var own_low: bool = lower_here if (want_lower and want_upper) else want_lower
	for piece: Node3D in (pieces if own_low else copies):
		piece.position.y += foot
		piece.scale.y *= low
	for piece: Node3D in (copies if own_low else pieces):
		piece.position.y += head
		RoomGroundFrame.reach_down(piece, TIER_SINK)
		if lower_here:
			piece.set_meta(OVER_FACE, true)
	return want_lower

const RISEN: StringName = &"risen_course"
const LINTEL: StringName = &"lintel_course"
static func under_place_dark(catalogue: MapCatalogue, overlay: MapOverlay, id: String, outline: Dictionary) -> bool:
	return bool(outline.get("unseen", false)) and overlay.resolve(catalogue, id).get("envelope") is Dictionary

const RISE_TUCK: float = 0.12

static func raise_walls(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, index: BuildingIndex = null) -> int:
	const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
	if catalogue == null or overlay == null or view.miniature or view.aloft or not catalogue.rooms.has(view.id) \
			or view.wall_groups.size() < 4 or view.boundary_styles.size() < 4:
		return 0
	var layout: MapLayout = catalogue.layout
	var scale: float = MapLayout.room_scale(layout, view.id)
	var own: Dictionary = RoomCeiling.outline_of(catalogue, overlay, view.id)
	var usual: float = RoomCeiling.standard_edge() * scale
	var relief: PackedFloat32Array = view.ground_facts.relief
	var raised: int = 0
	var house: float = 0.0
	var key: String = index.key_of(view.id) if index != null else ""
	if not key.is_empty():
		for room: Variant in index.building(key).get("rooms", []):
			if str(room) == view.id or layout.storey_of(str(room)) != layout.storey_of(view.id) \
					or not is_equal_approx(MapLayout.room_scale(layout, str(room)), scale):
				continue
			var roofed: Dictionary = RoomCeiling.outline_of(catalogue, overlay, str(room))
			if not str(roofed["kind"]).is_empty() and float(roofed.get("lift", 0.0)) > 0.0:
				house = maxf(house, float(roofed["edge"]) * scale)
	for side: int in range(4):
		if view.boundary_styles[side] == "none":
			continue
		var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
		if (bool(step.get("face", false)) and not str(step.get("room", "")).is_empty()) or bool(step.get("plinth", false)) \
				or str(step.get("kind", "")) == "tree":
			continue
		var mine: float = float(own["tops"][side]) * scale if not str(own["kind"]).is_empty() and not under_place_dark(catalogue, overlay, view.id, own) else 0.0
		var theirs: float = 0.0
		var other: String = RoomCeiling.beside_one(catalogue, view.id, side)
		if not other.is_empty() and catalogue.rooms.has(other):
			var across: Dictionary = RoomCeiling.outline_of(catalogue, overlay, other)
			if not str(across["kind"]).is_empty() and not under_place_dark(catalogue, overlay, other, across):
				if is_equal_approx(MapLayout.room_scale(layout, other), scale):
					theirs = float(across["tops"][(side + 2) % 4]) * scale
		mine = maxf(mine, house)
		var target: float = maxf(mine, theirs)
		var sloped: bool = relief.size() >= ReliefMaths.LIFT_AT + 9
		if target < usual + 0.2 and not sloped:
			continue
		var normal: Vector3 = view.normals[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var edge_at: Vector3 = normal * Grid.SIZE * 0.5
		var along_side: Vector3 = tangent.abs()
		var lift_over: Callable = func(a: float, b: float) -> float:
			var most: float = -INF
			for at: float in [a, (a + b) * 0.5, b]:
				var point: Vector3 = edge_at + along_side * clampf(at, -Grid.SIZE * 0.5, Grid.SIZE * 0.5)
				most = maxf(most, GroundHeight.room_lift_at(relief, Vector2(point.x, point.z)))
			return most
		if sloped and target < usual + 0.2:
			var lowest: float = INF
			var highest: float = -INF
			for k: int in range(5):
				var point: Vector3 = edge_at + along_side * (k - 2) * Grid.SIZE * 0.25
				var lifted: float = GroundHeight.room_lift_at(relief, Vector2(point.x, point.z))
				lowest = minf(lowest, lifted)
				highest = maxf(highest, lifted)
			if highest - lowest < 0.1:
				continue
		target += RISE_TUCK
		var group: Node3D = view.wall_groups[side]
		var pieces: Array[MeshInstance3D] = []
		var arches: Array[MeshInstance3D] = []
		var template: MeshInstance3D = null
		for child: Node in group.get_children():
			var piece := child as MeshInstance3D
			if piece == null or piece.mesh == null or piece.has_meta(RISEN) or piece.has_meta(OVER_FACE) \
					or str(piece.name).begins_with("Course"):
				continue
			var kind: String = piece_kind(piece)
			if DoorArch.of(piece) != null:
				arches.append(piece)
			elif kind in ["wall", "wall_half", "wall_detail", "corner"]:
				pieces.append(piece)
				if template == null and kind in ["wall", "wall_detail"]:
					template = piece
		var made: Array[MeshInstance3D] = []
		var stood: Array[Vector2] = []
		var wall_top: float = 0.0
		var per: float = 1.0
		for piece: MeshInstance3D in pieces:
			var box: AABB = piece.mesh.get_aabb()
			var tall: float = box.size.y * absf(piece.transform.basis.y.y)
			var stands: AABB = RoomCeiling.box_in(piece, view)
			if tall <= 0.01 or stands.size.y <= 0.01:
				continue
			if piece_kind(piece) != "corner":
				stood.append(Vector2(stands.position.dot(tangent.abs()), stands.end.dot(tangent.abs())))
				wall_top = maxf(wall_top, stands.end.y)
			per = stands.size.y / tall
			var gap: float = (target + float(lift_over.call(stands.position.dot(along_side), stands.end.dot(along_side))) - stands.end.y) / per
			if gap < 0.15:
				continue
			if drawn_through(piece):
				var basis: Basis = piece.transform.basis
				var foot: float = piece.position.y + box.position.y * basis.y.y
				basis.y *= (tall + gap) / tall
				piece.transform.basis = basis
				piece.position.y = foot - box.position.y * basis.y.y
				made.append(piece)
				continue
			var plain: Mesh = course_of(piece)
			var over: float = (plain if plain != null else piece.mesh).get_aabb().size.y * absf(piece.transform.basis.y.y)
			var kind_here: String = piece_kind(piece)
			for course: MeshInstance3D in RoomGroundFrame.stack_courses(piece, gap, maxi(1, ceili(gap / over - 0.33)), true, plain):
				WallPieceFacts.set_kind(course, "wall" if kind_here == "wall_detail" else kind_here)
				made.append(course)
		if template != null and not stood.is_empty():
			stood.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
			var half: float = Grid.SIZE * 0.5
			var open: Array[Vector2] = []
			var reached: float = -half
			for span: Vector2 in stood:
				if span.x > reached + 0.3:
					open.append(Vector2(reached, span.x))
				reached = maxf(reached, span.y)
			if reached < half - 0.3:
				open.append(Vector2(reached, half))
			var plain: Mesh = course_of(template)
			var shape: AABB = (plain if plain != null else template.mesh).get_aabb()
			var holds: AABB = RoomCeiling.box_in(template, view)
			var along: float = holds.get_center().dot(tangent.abs())
			var into: Basis = Basis.IDENTITY
			var walk: Node = group
			while walk != null and walk != view:
				if walk is Node3D:
					into = (walk as Node3D).transform.basis * into
				walk = walk.get_parent()
			var wide: float = (into * tangent.abs()).length()
			for span: Vector2 in open:
				var level: float = wall_top
				var arched: float = -1.0
				for arch: MeshInstance3D in arches:
					var box: AABB = RoomCeiling.box_in(arch, view)
					if minf(box.end.dot(tangent.abs()), span.y) - maxf(box.position.dot(tangent.abs()), span.x) > 0.1:
						arched = maxf(arched, box.end.y)
				if arched > 0.0:
					level = arched
				var gap: float = (target + float(lift_over.call(span.x, span.y)) - level) / per
				if gap < 0.15:
					continue
				for turn: float in [0.0, PI]:
					var base: MeshInstance3D = template.duplicate() as MeshInstance3D
					group.add_child(base)
					base.position = template.position + into.inverse() * (tangent.abs() * ((span.x + span.y) * 0.5 - along))
					base.rotation = Vector3(0.0, template.rotation.y + turn, 0.0)
					var stands: float = absf(template.transform.basis.y.y)
					base.scale = Vector3((span.y - span.x) / maxf(shape.size.x * wide, 0.01), stands, CaveKit.FACE_DEPTH)
					var over: float = shape.size.y * stands
					for course: MeshInstance3D in RoomGroundFrame.stack_courses(base, gap, maxi(1, ceili(gap / over - 0.33)), true, plain,
							template.position.y + (level - holds.position.y) / per + template.mesh.get_aabb().position.y * stands):
						WallPieceFacts.set_kind(course, "wall")
						course.set_meta(LINTEL, true)
						made.append(course)
					group.remove_child(base)
					base.free()
		for course: MeshInstance3D in made:
			course.set_meta(RISEN, true)
			if mine + 0.2 < maxf(mine, theirs):
				course.set_meta(OVER_FACE, true)
		raised += made.size()
	return raised

const PLAIN_SPAN: Dictionary = {"mannish": Vector2(0.58, 0.88), "dwarven": Vector2(0.12, 0.84)}
const COURSE_PIECE: String = "wall_course"

static func drawn_through(piece: MeshInstance3D) -> bool:
	if not piece_kind(piece) in ["wall", "wall_half", "wall_detail"] or not WallPieceFacts.look_of(piece) in ["", "kit", "tint"]:
		return false
	return CaveKit.family_of(piece.mesh) == "natural" and CaveKit.kit_of(piece.mesh).is_empty()

static func course_of(piece: MeshInstance3D) -> Mesh:
	var plain: Mesh = plain_of(piece)
	var kind: String = piece_kind(piece)
	if not kind in ["wall", "wall_half", "wall_detail"] or not WallPieceFacts.look_of(piece) in ["", "kit", "tint"]:
		return plain
	var source: Mesh = plain if plain != null else piece.mesh
	var kit: String = CaveKit.kit_of(source)
	if kit.is_empty():
		return plain
	if kind != "wall_half" and WallKits.has_piece(kit, COURSE_PIECE):
		var upper: Mesh = CaveKit.mesh(COURSE_PIECE, CaveKit.family_of(source), kit)
		if upper != null and CaveKit.kit_of(upper) == kit:
			return upper
	if not PLAIN_SPAN.has(kit):
		return plain
	var span: Vector2 = PLAIN_SPAN[kit]
	if ModelMeshes.is_stand_in(source):
		return ModelMeshes.derived(source, func() -> Mesh: return plain_slice(source, span))
	return MaterialLibrary.shapes().built("wall_course|%d|%s" % [source.get_instance_id(), span],
		func() -> Mesh: return plain_slice(source, span))

static func plain_slice(mesh: Mesh, span: Vector2) -> Mesh:
	var box: AABB = mesh.get_aabb()
	var low: float = box.position.y + box.size.y * span.x
	var high: float = box.position.y + box.size.y * span.y
	var made := ArrayMesh.new()
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(points.size()))
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var kept: int = 0
		for t: int in range(0, order.size() - 2, 3):
			var polygon: Array = []
			for k: int in range(3):
				var i: int = order[t + k]
				polygon.append([points[i], normals[i] if not normals.is_empty() else Vector3.UP, uvs[i] if not uvs.is_empty() else Vector2.ZERO,
					colours[i] if not colours.is_empty() else Color.WHITE])
			for cut: Array in [[low, 1.0], [high, -1.0]]:
				var next: Array = []
				for k: int in range(polygon.size()):
					var a: Array = polygon[k]
					var b: Array = polygon[(k + 1) % polygon.size()]
					var a_in: bool = ((a[0] as Vector3).y - float(cut[0])) * float(cut[1]) >= 0.0
					var b_in: bool = ((b[0] as Vector3).y - float(cut[0])) * float(cut[1]) >= 0.0
					if a_in:
						next.append(a)
					if a_in != b_in:
						var share: float = (float(cut[0]) - (a[0] as Vector3).y) / ((b[0] as Vector3).y - (a[0] as Vector3).y)
						next.append([(a[0] as Vector3).lerp(b[0], share), ((a[1] as Vector3).lerp(b[1], share)).normalized(),
							(a[2] as Vector2).lerp(b[2], share), (a[3] as Color).lerp(b[3], share)])
				polygon = next
				if polygon.size() < 3:
					break
			for k: int in range(1, polygon.size() - 1):
				for corner: Array in [polygon[0], polygon[k], polygon[k + 1]]:
					tool.set_normal(corner[1])
					if not uvs.is_empty():
						tool.set_uv(corner[2])
					if not colours.is_empty():
						tool.set_color(corner[3])
					tool.add_vertex((corner[0] as Vector3) - Vector3(0.0, low - box.position.y, 0.0))
				kept += 1
		if kept == 0:
			continue
		if not uvs.is_empty():
			tool.generate_tangents()
		tool.commit(made)
		made.surface_set_material(made.get_surface_count() - 1, mesh.surface_get_material(surface))
	return made if made.get_surface_count() > 0 else mesh

static func piece_kind(piece: MeshInstance3D) -> String:
	var kind: String = WallPieceFacts.kind_of(piece)
	return kind if not kind.is_empty() else CaveKit.piece_of(piece.mesh)

static func plain_of(piece: MeshInstance3D) -> Mesh:
	var kind: String = piece_kind(piece)
	if not kind in ["wall", "wall_half", "wall_detail"]:
		return null
	var want: String = "wall_half" if kind == "wall_half" else WallKits.PLAIN
	var look: String = WallPieceFacts.look_of(piece)
	if not look in ["", "kit", "tint"]:
		var upper: Mesh = WallPieces.course(want, look)
		if upper != null:
			return upper
		var dressed: Mesh = WallPieces.mesh(want, look)
		return dressed if dressed != null and dressed != piece.mesh else null
	var family: String = CaveKit.family_of(piece.mesh)
	var kit: String = CaveKit.kit_of(piece.mesh)
	if family == "natural" and kit.is_empty():
		return null
	var upper: Mesh = CaveKit.course(kit, want)
	if upper != null:
		return upper
	var plain: Mesh = CaveKit.mesh(want, family, kit)
	if plain == null or plain == piece.mesh or CaveKit.kit_of(plain) != kit:
		return null
	return plain

static func lone_door(view: MapRoomView, side: int, opening: bool, door: bool, kind: String, face: bool) -> bool:
	if view.terrain in ["CITY", "INDOORS"]:
		return false
	return door and opening and view.sky == BakedRooms.OPEN and not view.indoor and kind in ["stone", "hedge", "rock"] \
		and (side >= view.cave_sides.size() or view.cave_sides[side].is_empty()) and not face \
		and not (side < view.building_sides.size() and view.building_sides[side]) \
		and side < view.doors_away.size() and view.doors_away[side]

static func home_door(view: MapRoomView, side: int) -> String:
	var catalogue: MapCatalogue = view._catalogue
	if catalogue == null or catalogue.layout == null:
		return ""
	var home: StringName = catalogue.layout.door_only(view.id, side)
	return "" if home.is_empty() else str(catalogue.layout.space(home).get("door_look", "house"))

static func walled(view: MapRoomView, side: int, opening: bool, door: bool) -> bool:
	if side < 0 or side >= view.boundary_styles.size() or view.aloft:
		return true
	if bool(RoomBuild.side(view, side).get("drawn", false)):
		return bool(RoomBuild.side(view, side)["walled"])
	var kind: String = view.boundary_styles[side]
	if kind == "none":
		return false
	var family: String = view.cave_sides[side] if side < view.cave_sides.size() else ""
	if not family.is_empty() and WallKits.available(family):
		return true
	if kind != "stone":
		return false
	var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
	var face: bool = bool(step.get("face", false)) and not bool(step.get("plinth", false))
	if lone_door(view, side, opening, door, kind, face):
		return false
	var style: String = str(RoomBands.side_style(view, side, kind).get("kind", ""))
	if LowWallRun.applies(style) and not opening and not door and not face:
		return false
	return not (style == "ruin_wall" and not door and not face and RoomBands.open_country(view, side))

static func open_door_kind(land: String) -> String:
	if land in Vocab.terrain("closed_to_open_door"):
		return ""
	return "rock" if land in ["HILLS", "MOUNTAINS", "TUNNEL", "CAVERN"] else "hedge"

const DOOR_PIECE: float = 3.4
