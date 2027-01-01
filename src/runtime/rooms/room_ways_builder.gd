class_name RoomWaysBuilder
extends RefCounted


const WOOD := WayPalette.WOOD
const WOOD_DARK := WayPalette.WOOD_DARK
const ROPE := WayPalette.ROPE
const BARK := Color(0.33, 0.27, 0.21)
const LEAF := Color(0.22, 0.26, 0.19)
const EARTH := Color(0.38, 0.33, 0.26)
const ROCK := Color(0.38, 0.37, 0.36)
const STONE := WayPalette.STONE
const IRON := Color(0.24, 0.24, 0.25)
const WORN := Color(0.8, 0.75, 0.66)
const HEWN := Color(1.0, 0.98, 0.94)
const LEDGE_ROCKS: Array[String] = ["boulder", "rock", "rock_c", "rock_f", "boulder_round_a", "boulder_round_b"]
const LIT_LEAN: float = 0.8391
const TALUS_LEAN: float = 0.45
const BANK_STEPS: Array[String] = ["rock_flat", "grey_slab", "rock_small_flat"]

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

static var kept_shapes: Dictionary = {}

const ROCK_MATERIALS: Array[String] = ["stone", "rock"]

const CLIMB_UP_CLIP: String = "Climb_Up"
const CLIMB_DOWN_CLIP: String = "Climb_Down"
const CLIMB_CLIP: String = "ClimbUp_1m"

const FLIGHT_STEPS: int = 16
const HANDRAIL_HIGH: float = 0.88
const NEWEL_HIGH: float = 1.1

const THIN_WINDING: Array[String] = ["wood", "iron"]

static func plan(view: MapRoomView, parent: Node3D, direction: String, anchor: Dictionary) -> RoomWayPlan:
	var kind: String = str(anchor.get("way", "stairs"))
	var material: String = str(anchor.get("way_material", ""))
	var lining: String = WayMouth.lining(view)
	anchor = WayMouth.stamped(view, direction, anchor)
	var family: String = "natural" if lining == "rock" or material == "rock" else "worked"
	var kit: bool = lining != "earth" and WallKits.available(family) and CaveKit.mesh("wall", family) != null
	var size: Vector2 = WayShape.size_of(anchor)
	var head: String = way_head(view, direction)
	if not head.is_empty():
		var standing: MeshInstance3D = head_model(view, head, direction, anchor)
		if standing != null:
			parent.add_child(standing)
			view.side_facts.model_way[direction] = true
			return null
	if space_head(view, direction):
		view.side_facts.model_way[direction] = true
		return null
	if str(anchor.get(WayShape.FOOT_BY, "")) == WayShape.FOOT_LAND or (direction == "down" and view.surfaced):
		var ground: Callable = view_ground(view)
		var floor_y: float = WayShape.foot_of(anchor)
		anchor = anchor.duplicate()
		if direction == "down":
			var cut: Rect2 = WayShape.hole(anchor)
			anchor["lining_tops"] = lining_tops(direction, anchor, ground, floor_y, cut)
			anchor["lining_skirt_tops"] = lining_tops(direction, anchor, ground, floor_y, cut.grow(WayShape.opening_margin() + WayMouth.SKIRT_OVER))
		WayMouth.on_ground(anchor, direction, ground, floor_y)
	var arrow_only: bool = WayShape.arrow_only(anchor)
	var reach: float = WayShape.reach(direction) if arrow_only else WayShape.reach_of(anchor, direction)
	var door: bool = bool(anchor.get("way_door", false))
	if not arrow_only and RockTop.draws_way(view.catalogue_of(), view.id, direction):
		view.side_facts.model_way[direction] = true
		return null
	var climbed: String = "" if arrow_only else climbed_model(view, kind, direction, material, lining, anchor)
	var model: String = climbed if arrow_only or not climbed.is_empty() else chosen_model(view, model_kind(kind, material), direction, model_material(kind, material), anchor)
	var ledge := KitStair.ledge_kit(view.catalogue_of(), view.id, direction, view.wall_kit, size) if kind == "stairs" and material == "stone" and not arrow_only else ""
	var stair_kit := view.stair_kit() if ledge.is_empty() else ledge
	var of_kit: bool = not arrow_only and hand_model(view, direction).is_empty() and not (KitStair.words_keep_model(stair_kit) and asked_for(model, room_words(view)) and not KitStair.called_fine(anchor)) \
		and KitStair.draws(stair_kit, kind, material, WayMouth.finish_of(anchor), reach, size, direction == "up")
	var carved_rail := not arrow_only and (kind == "winding" or (kind == "stairs" and material == "wood")) \
		and WayMouth.finish_of(anchor) == WayShape.FINISHED and hand_model(view, direction).is_empty() and str(anchor.get("way_model", "")).is_empty() \
		and KitStair.carved_rail(stair_kit, kind, material, size, direction == "up", room_words(view), reach, door) and not asked_for(model, room_words(view)) \
		and KitStair.files(stair_kit).all(func(path: String) -> bool: return ResourceLoader.exists(path))
	if carved_rail:
		model = ""
	if of_kit:
		anchor = anchor.duplicate()
		anchor[KitStair.KIT] = view.stair_kit()
		anchor[KitStair.BROKEN] = KitStair.broken_at(view.id, direction)
		model = ""
	if not model.is_empty():
		anchor = anchor.duplicate()
		anchor["way_model"] = model
	var returning := of_kit and stair_kit == KitStair.OWN and KitStair.has_return(stair_kit, size, view.id, direction, anchor)
	var walled: bool = kit and view.in_rock() and not of_kit
	var walls: String = view.masonry if WallKits.packs().has(view.masonry) else family
	var key: String = "%s|%s|%s|%s|%s|%s|%s|%.2f,%.2f|%.2f|%s|%s|%s|%s|%s" % [kind, direction, material, lining, family, kit, door, size.x, size.y,
		reach, model, walled, arrow_only, anchor.get(WayMouth.DECK, false), anchor.has("column")] \
		+ ("|%s" % [anchor["lining_tops"]] if anchor.has("lining_tops") else "") \
		+ ("|%s" % [anchor["lining_skirt_tops"]] if anchor.has("lining_skirt_tops") else "") \
		+ "|%s|%d|%s|%s|%s|%s" % [anchor[WayMouth.FINISH], anchor[WayMouth.SEED], WayShape.shell_cut(anchor), anchor.get(WayMouth.TOPS, ""),
			anchor.get(WayMouth.SKIRT_TOPS, ""), anchor.get(WayMouth.OPEN_AIR, false)] + "|%s" % [anchor.get(WayMouth.INTO_TREE, false)] \
		+ "|%s|%s|%s|%s|%s" % [anchor.get(KitStair.KIT, ""), ledge, carved_rail, returning, anchor.get(KitStair.BROKEN, false)] \
		+ ("|%.2f" % view.wall_scale if carved_rail or (kind == "stairs" and material == "wood") else "")
	var planned := RoomWayPlan.new()
	planned.direction = direction
	planned.kind = kind
	planned.material = material
	planned.lining = lining
	planned.family = family
	planned.walls = walls
	planned.anchor = anchor
	planned.size = size
	planned.reach = reach
	planned.rail = view.wall_scale
	planned.door = door
	planned.kit = kit
	planned.walled = walled
	planned.of_kit = of_kit
	planned.carved_rail = carved_rail
	planned.returning = returning
	planned.ledge = ledge
	planned.stair_kit = stair_kit
	planned.wall_kit = view.wall_kit
	planned.laid_as = climb_choice(view, view.catalogue_of(), climbed, direction, anchor) if direction == "up" else Vector2.ZERO
	planned.key = key
	return planned

static func draft_of(plan: RoomWayPlan) -> WayDraft:
	return null if kept_shapes.has(plan.key) else plan.draft()

static func hang(view: MapRoomView, parent: Node3D, plan: RoomWayPlan, drafted: WayDraft) -> void:
	var anchor: Dictionary = plan.anchor
	var meshes: Array = ModelMeshes.keep(kept_shapes, plan.key, plan.meshes.bind(drafted))
	if meshes[2] != null:
		var rock := MeshInstance3D.new()
		rock.name = "Rock"
		SightLand.mark(rock)
		rock.mesh = meshes[2]
		rock.material_override = WayMaterial.over(Palette.shade(null, view.wall_rock(plan.walls), 0.0, 0.0, Palette.DETAIL_ROCK) if plan.walled \
			else view.face_material(), WayMaterial.ROCK)
		DrawReach.none(rock)
		parent.add_child(rock)
	if meshes[0] != null:
		var solid := MeshInstance3D.new()
		solid.name = "Stone"
		solid.mesh = meshes[0]
		var stone: Color = view.wall_rock(plan.walls)
		solid.material_override = WayMaterial.over(Palette.shade(null, Color(minf(stone.r * STONE_LIFT, 1.0), minf(stone.g * STONE_LIFT, 1.0),
			minf(stone.b * STONE_LIFT, 1.0), stone.a), 0.0, 0.0, Palette.DETAIL_ROCK), WayMaterial.STONE) if plan.walled \
			else view.kit_material(CaveKit.mesh("wall", plan.family, view.wall_kit if plan.of_kit else ""))
		parent.add_child(solid)
	for part: Array in [[meshes[1], "Plain", WayMaterial.STONE], [meshes[4], "Timber", WayMaterial.TIMBER]]:
		if part[0] == null:
			continue
		var plain := MeshInstance3D.new()
		plain.name = str(part[1])
		plain.mesh = part[0]
		plain.material_override = WayMaterial.plain(view.kit_tint, str(part[2]))
		parent.add_child(plain)
	if meshes[6] != null:
		var well := MeshInstance3D.new()
		well.name = "Well"
		well.mesh = meshes[6]
		well.material_override = OpeningDark.shaft(view.kit_tint * (meshes[7] as Color), not WayMouth.round_opening(anchor), well.mesh.get_aabb().get_center())
		parent.add_child(well)
	if meshes[5] != null:
		var bottom := MeshInstance3D.new()
		bottom.name = "Dark"
		bottom.mesh = meshes[5]
		bottom.material_override = OpeningDark.flat(view.kit_tint * STONE)
		parent.add_child(bottom)
	if meshes[8] != null:
		var laid := MeshInstance3D.new()
		laid.name = "StairParts"
		laid.mesh = meshes[8]
		laid.material_override = view.kit_material(KitStair.parts_of(plan.stair_kit)[0])
		parent.add_child(laid)
	if not str(meshes[3]).is_empty():
		var piece: String = str(meshes[3])
		var broad: float = plan.laid_as.x if plan.laid_as.x > 0.0 else 1.0
		var stair: MeshInstance3D = way_model(piece, plan.direction == "up", plan.reach, plan.size, broad)
		if plan.laid_as.x > 0.0:
			stair.transform = climb_place(piece, plan.direction, anchor, broad, plan.reach / NatureKit.height_of(piece), int(plan.laid_as.y))
		if climbs_rock(piece):
			dress_climb(view, stair, plan.direction, anchor, piece)
		elif plan.walled and plan.material in ROCK_MATERIALS and cut_from_rock(piece):
			for surface: int in range(stair.mesh.get_surface_count()):
				stair.set_surface_override_material(surface, view.wall_rock_material(stair.mesh, surface, plan.walls))
		parent.add_child(stair)

static func dress_climb(view: MapRoomView, stair: MeshInstance3D, direction: String, anchor: Dictionary, piece: String) -> void:
	if direction == "up":
		climb_over(view, direction, anchor, piece, stair.transform)
	if view.built_facts.shell_face != null:
		ShellSkin.wear(view, stair, direction, WayShape.point(anchor))
	else:
		stair.material_override = LandRock.skin_of(LandRock.under(view))

static func cut_from_rock(piece: String) -> bool:
	return TypedRead.text(TypedRead.dict(NatureKit.entry_of(piece), "way"), "made_of", "rock") in ROCK_MATERIALS

const STONE_LIFT: float = 1.3

## The start of a climbed piece's `way` kind; the ground's name follows.
const CLIMBED_PIECE: String = "climb_"
## The material of a climbed piece's row.
const PIECE_MATERIAL: String = "rock"
## The widest and narrowest a climbed piece is scaled across.
const CLIMB_BROADEST: float = 1.15
const CLIMB_NARROWEST: float = 0.5
## The kind's ground of the piece lining a way down.
const SHAFT_GROUND: String = "shaft"
## The shares of the climb's width a piece's footprint is tried at, widest first; its height stays the climb's.
const CLIMB_SHARES: Array[float] = [1.0, 0.95, 0.9, 0.85, 0.8, 0.75, 0.7]
## The quarter turns from the way's facing a climbed piece is tried at, in order.
const CLIMB_QUARTERS: Array[int] = [0, 1, -1]
## How near the rock a piece's `back` points must be, in units.
const CLIMB_BACK_GAP: float = 0.6
## How far a piece keeps from an open side, in units.
const CLIMB_SIDE_ROOM: float = 1.0

## Whether the piece is one that is climbed.
static func climbs_rock(piece: String) -> bool:
	return TypedRead.text(TypedRead.dict(NatureKit.entry_of(piece), "way"), "kind").begins_with(CLIMBED_PIECE)

## Whether this way would be drawn as a bare rope, so a climbed piece may take its place.
static func roped(kind: String, direction: String, material: String, lining: String, anchor: Dictionary) -> bool:
	var up: bool = direction == "up"
	if kind not in WayGround.CLIMBED or material == "vine" or WayMouth.tree_faced(kind, direction, anchor) \
			or WayMouth.rock_faced(kind, direction, anchor):
		return false
	if up and hewn(kind, material, lining):
		return false
	if not up and kind == "hole" and hewn(kind, material, lining):
		return false
	return not (up and kind == "climb" and WayMouth.finish_of(anchor) == WayMouth.FINISHED)

## The climbed piece that takes the rope's place, "" where the words or the room allow none.
static func climbed_model(view: MapRoomView, kind: String, direction: String, material: String, lining: String, anchor: Dictionary) -> String:
	if not roped(kind, direction, material, lining, anchor):
		return ""
	var ground: String = WayGround.of(view.catalogue_of(), view.id, direction)
	if ground.is_empty():
		return ""
	var piece: String = chosen_model(view, CLIMBED_PIECE + (SHAFT_GROUND if direction == "down" else ground), direction, PIECE_MATERIAL, anchor)
	return piece if direction == "down" or climb_choice(view, view.catalogue_of(), piece, direction, anchor).x > 0.0 else ""

## How the piece climbed up to this way is laid: x its width, y the quarter turns from the way's own facing; x 0 where it lies
## nowhere. The width follows the climb and is narrowed only as far as it must be: each share of it is tried at the way's own facing
## first, then at a quarter turn either side.
static func climb_choice(view: MapRoomView, catalogue: MapCatalogue, piece: String, direction: String, anchor: Dictionary) -> Vector2:
	if piece.is_empty() or NatureMeshes.mesh(piece) == null:
		return Vector2.ZERO
	var high: float = WayShape.reach_of(anchor, direction) / NatureKit.height_of(piece)
	var broad: float = clampf(high, CLIMB_NARROWEST, CLIMB_BROADEST)
	for share: float in CLIMB_SHARES:
		var tried: float = broad * share
		if tried < CLIMB_NARROWEST:
			break
		for quarter: int in CLIMB_QUARTERS:
			var seat: Transform3D = climb_place(piece, direction, anchor, tried, high, quarter)
			if climb_under_opening(piece, anchor, seat, tried, high, quarter) and climb_lies_free(view, catalogue, piece, direction, anchor, seat):
				return Vector2(tried, quarter)
	return Vector2.ZERO

## Whether a piece placed at `seat` has been moved from where climb_turned() puts it by at most half the way's opening, across and
## along it.
static func climb_under_opening(piece: String, anchor: Dictionary, seat: Transform3D, broad: float, high: float, quarter: int) -> bool:
	var size: Vector2 = WayShape.size_of(anchor)
	var moved: Vector3 = seat.origin - climb_turned(piece, size, broad, high, quarter).origin
	return absf(moved.x) <= size.x * 0.5 and absf(moved.z) <= size.y * 0.5

## climb_seat() turned `quarter` quarter turns about the way frame's origin.
static func climb_turned(piece: String, size: Vector2, broad: float, high: float, quarter: int) -> Transform3D:
	var way: Dictionary = TypedRead.dict(NatureKit.entry_of(piece), "way")
	return Transform3D(Basis(Vector3.UP, -PI * 0.5 * quarter), Vector3.ZERO) * climb_seat(way, size, broad, high)

## Whether the piece seated so has the room's rock behind it and lies over no standing place, other way or open side.
static func climb_lies_free(view: MapRoomView, catalogue: MapCatalogue, piece: String, direction: String, anchor: Dictionary,
		local: Transform3D) -> bool:
	if CaveRoomField.of(view) == null:
		return false
	var way: Dictionary = TypedRead.dict(NatureKit.entry_of(piece), "way")
	var seat: Transform3D = WayShape.frame(direction, anchor) * local
	for spot: Array in TypedRead.arr(way, "back"):
		if not CaveRoomField.in_rock(view, seat * Vector3(float(spot[0]), 0.0, float(spot[1])), CLIMB_BACK_GAP):
			return false
	var ground: Rect2 = WayShape.rect(TypedRead.arr(way, "ground"))
	var into: Transform3D = seat.affine_inverse()
	for key: String in view.anchors:
		if key == "exit:" + direction or not (key.begins_with("exit:") or key == "spot:player"):
			continue
		var place: Dictionary = view.anchors[key]
		var at: Vector3 = WayShape.in_room(key.trim_prefix("exit:"), place, WayShape.mouth(place)) if place.has("way") else WayShape.point(place)
		if over_ground(ground, into * at):
			return false
	for side: int in Grid.SIDES.size():
		if KnownExits.drawn(catalogue, view.id, Grid.SIDES[side]) \
				and over_ground(ground.grow(CLIMB_SIDE_ROOM), into * (FaceInput.NORMALS[side] * Grid.SIZE * 0.5)):
			return false
	return true

## The piece's transform in its way's frame: climb_turned(), then moved as far as it takes for the whole model to be inside the
## room's own box.
static func climb_place(piece: String, direction: String, anchor: Dictionary, broad: float, high: float, quarter: int) -> Transform3D:
	var seat: Transform3D = climb_turned(piece, WayShape.size_of(anchor), broad, high, quarter)
	var into: Transform3D = WayShape.frame(direction, anchor)
	var box: AABB = (into * seat) * NatureMeshes.mesh(piece).get_aabb()
	var half: float = Grid.SIZE * 0.5
	var shift := Vector3(maxf(-half - box.position.x, 0.0) + minf(half - box.end.x, 0.0), 0.0,
		maxf(-half - box.position.z, 0.0) + minf(half - box.end.z, 0.0))
	return Transform3D(Basis.IDENTITY, into.basis.inverse() * shift) * seat

## Whether `at` is inside the ellipse of the ground rect.
static func over_ground(ground: Rect2, at: Vector3) -> bool:
	return ((Vector2(at.x, at.z) - ground.get_center()) / (ground.size * 0.5)).length() < 1.0

## A climbed piece in its way's frame: its front to the room, its back at the way's far edge.
static func climb_seat(way: Dictionary, size: Vector2, broad: float, high: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(broad, high, broad)) * Basis(Vector3.UP, PI),
		Vector3(0.0, 0.0, (size.y - TypedRead.num(way, "run", size.y) * broad) * 0.5))

## Lays the way up along the piece's course, its foot where people arrive, and keeps the floor under the piece where it lies clear.
static func climb_over(view: MapRoomView, direction: String, anchor: Dictionary, piece: String, seat: Transform3D) -> void:
	var key: String = "exit:" + direction
	if not view.anchors.has(key):
		return
	var route := PackedVector3Array()
	var into: Transform3D = WayShape.frame(direction, anchor)
	var foot := Vector3.ZERO
	for spot: Array in TypedRead.arr(TypedRead.dict(NatureKit.entry_of(piece), "way"), "course"):
		foot = seat * Vector3(float(spot[0]), float(spot[1]), float(spot[2]))
		route.append(into * foot)
	if route.size() < 2:
		return
	var at: Vector3 = WayShape.point(anchor)
	view.anchors[key] = TypedRead.dict(view.anchors, key).merged({"at": [at.x, -at.z, WayShape.foot_of(anchor)], "ground_route": route,
		WayShape.FLOOR_RISE: 0.0, WayShape.MOUTH_AT: [foot.x, foot.z], WayShape.ARRIVE_AT: [foot.x, foot.z]}, true)
	RoomSpots.keep_off(view.anchors, key, climb_floor(piece, into * seat), view._overlay.room_places(view.catalogue_of(), view.id) if view._overlay != null else {})
	RoomExits.keep_clear_of_spaces(view, view.catalogue_of())

## The floor (room x, z) under the piece's `ground` rect when the piece lies at `seat` in the room.
static func climb_floor(piece: String, seat: Transform3D) -> Rect2:
	var ground: Rect2 = WayShape.rect(TypedRead.arr(TypedRead.dict(NatureKit.entry_of(piece), "way"), "ground"))
	var box := Rect2()
	for k: int in range(4):
		var corner: Vector2 = ground.position + ground.size * Vector2(k % 2, floorf(k * 0.5))
		var at: Vector3 = seat * Vector3(corner.x, 0.0, corner.y)
		box = Rect2(Vector2(at.x, at.z), Vector2.ZERO) if k == 0 else box.expand(Vector2(at.x, at.z))
	return box

static func chosen_model(view: MapRoomView, kind: String, direction: String, material: String, anchor: Dictionary) -> String:
	var pieces: Array[String] = model_pieces(view, kind, material, hand_model(view, direction))
	var words: String = room_words(view)
	if pieces.is_empty() or words.is_empty():
		return ""
	if view._overlay != null:
		var hand: String = str((view._overlay.resolve(view._catalogue, view.id).get("way_models", {}) as Dictionary).get(direction, ""))
		if hand == "built":
			return ""
		if hand in pieces:
			return hand
	if kind == "winding" and WayShape.grand_winding(WayShape.size_of(anchor)):
		return ""
	return pick_model(pieces, kind, WayShape.reach_of(anchor, direction), WayShape.size_of(anchor), words, "%s|%s" % [view.id, direction])

static func room_words(view: MapRoomView) -> String:
	if view._catalogue == null or not view._catalogue.room_table.has(view.id):
		return ""
	return RoomWords.joined(view._catalogue, view.id)

static func asked_for(piece: String, words: String) -> bool:
	if piece.is_empty():
		return false
	var tags: Array = TypedRead.arr(TypedRead.dict(NatureKit.entry_of(piece), "way"), "tags")
	return tags.any(func(tag: Variant) -> bool: return WordLists.compiled("\\b" + str(tag)).search(words) != null)

static func model_pieces(view: MapRoomView, kind: String, material: String, said: String) -> Array[String]:
	var pieces: Array[String] = []
	for piece: String in NatureKit.way_pieces(kind, material):
		if way_allowed(NatureKit.entry_of(piece).get("way", {}) as Dictionary, view.terrain, piece == said):
			pieces.append(piece)
	return pieces

static func way_allowed(way: Dictionary, terrain: String, by_hand: bool) -> bool:
	if bool(way.get("hand_only", false)) and not by_hand:
		return false
	var terrains: Array = way.get("terrains", [])
	return terrains.is_empty() or terrain in terrains

static func climb_fits(way: Dictionary, kind: String, h: float, size: Vector2) -> bool:
	if kind != "stairs":
		return true
	var steep: float = float(way.get("slope", 0.0))
	var wanted: float = h / maxf(size.y, 0.1)
	return steep > 0.0 and steep <= wanted * 2.0 and wanted <= steep * 2.0

static func hand_model(view: MapRoomView, direction: String) -> String:
	return str(view.built_facts.way_models.get(direction, "")) if view != null else ""

static func way_head(view: MapRoomView, direction: String) -> String:
	var piece: String = hand_model(view, direction)
	return piece if ImportedPieces.way_head(piece) else ""

const WAY_HEAD: String = "WayHead"
const HEAD_TALLEST: float = Grid.LEVEL_HEIGHT * 0.85
const HEAD_SINK: float = 0.15
const HEAD_INSET: float = 0.3
const HEAD_SPOT: float = 0.45

static func lining_tops(direction: String, anchor: Dictionary, ground: Callable, floor_y: float, cut: Rect2 = Rect2()) -> PackedFloat32Array:
	var box: Rect2 = cut if cut.has_area() else WayShape.hole(anchor)
	var tops := PackedFloat32Array()
	for corner: Vector2 in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]:
		var at: Vector3 = WayShape.in_room(direction, anchor, Vector3(corner.x, 0.0, corner.y))
		var y: float = float(ground.call(Vector2(at.x, at.z)))
		tops.append(SurfaceRank.offset(SurfaceRank.Layer.WELL) if is_nan(y) else maxf(snappedf(y - floor_y, 0.05), SurfaceRank.offset(SurfaceRank.Layer.WELL)))
	return tops

static func view_ground(view: MapRoomView) -> Callable:
	return func(at: Vector2) -> float:
		return DrawnGround.in_room(view, RoomGroundFrame.from_ground(view, Vector3(at.x, 0.0, at.y)))

static func head_model(view: MapRoomView, piece: String, direction: String, anchor: Dictionary) -> MeshInstance3D:
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null:
		return null
	var box: AABB = mesh.get_aabb()
	var size: Vector2 = WayShape.size_of(anchor)
	var front: float = -size.y * 0.5
	var least: float = minf(minf(size.x / maxf(box.size.x, 0.001), size.y / maxf(box.size.z, 0.001)),
		HEAD_TALLEST / maxf(box.size.y, 0.001))
	var fit: float = least
	var shift := Vector2(0.0, front)
	var tall: float = HEAD_TALLEST; var found: bool = false
	var way_frame: Transform3D = WayShape.frame(direction, anchor)
	var ground_of: Callable = func(at: Vector3) -> float: return WayShape.ground_in_frame(way_frame, DrawnGround.in_room(view, way_frame * at), at)
	while tall > box.size.y * least and not found:
		var trial: float = tall / maxf(box.size.y, 0.001)
		var wide: float = box.size.x * trial
		var deep: float = box.size.z * trial
		for along: float in [front, size.y * 0.5 - deep, -deep * 0.5]:
			for aside: float in [0.0, -1.5, 1.5, -3.0, 3.0]:
				if head_room_for(view, direction, anchor, Rect2(aside - wide * 0.5, along, wide, deep)) and WayModel.even_under(ground_of, Rect2(aside - wide * 0.5, along, wide, deep)):
					fit = trial
					shift = Vector2(aside, along)
					found = true
					break
			if found:
				break
		tall -= 0.25
	var node := MeshInstance3D.new()
	node.name = WAY_HEAD
	node.mesh = mesh
	node.basis = Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * fit)
	var middle := Vector3(shift.x, 0.0, shift.y + box.size.z * fit * 0.5)
	var ground: float = float(ground_of.call(middle))
	node.position = Vector3(shift.x + box.get_center().x * fit, ground - box.position.y * fit - HEAD_SINK, shift.y + box.end.z * fit)
	WayModel.seat_head(node, box, piece, ground_of, HEAD_SINK)
	node.set_meta("head_scale", fit)
	node.set_meta(WayModel.PIECE, piece)
	return node

static func space_head(view: MapRoomView, direction: String) -> bool:
	return view != null and bool(view.built_facts.space_heads.get(direction, false))

static func space_head_of(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	if catalogue == null or catalogue.layout == null:
		return false
	var layout: MapLayout = catalogue.layout
	for target: Variant in catalogue.known_outgoing(id, direction):
		var space: StringName = layout.space_of(str(target))
		var front: Dictionary = layout.front_way(space)
		if not str(layout.space(space).get("stairwell_model", "")).is_empty() and str(front.get("room", "")) == id \
				and str(front.get("dir", "")) == direction:
			return true
	return false

static func head_room_for(view: MapRoomView, direction: String, anchor: Dictionary, rect: Rect2) -> bool:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner: Vector2 in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y)]:
		var at: Vector3 = WayShape.in_room(direction, anchor, Vector3(corner.x, 0.0, corner.y))
		low = Vector2(minf(low.x, at.x), minf(low.y, at.z))
		high = Vector2(maxf(high.x, at.x), maxf(high.y, at.z))
	var flat := Rect2(low, high - low)
	var half: float = Grid.SIZE * 0.5 - HEAD_INSET
	if not Rect2(-half, -half, half * 2.0, half * 2.0).encloses(flat):
		return false
	var spots: Array[Vector2] = [Vector2.ZERO, Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]
	for spot: String in RoomSpots.SPOTS:
		if view.anchors.has("spot:" + spot):
			var at: Vector3 = WayShape.point(view.anchors["spot:" + spot])
			spots.append(Vector2(at.x, at.z))
	for spot: Vector2 in spots:
		if flat.intersects(Rect2(spot - Vector2.ONE * HEAD_SPOT, Vector2.ONE * HEAD_SPOT * 2.0)):
			return false
	for other: String in ["up", "down"]:
		if other != direction and view.anchors.has("exit:" + other) and flat.intersects(WayShape.stairwell_rect(other, view.anchors["exit:" + other])):
			return false
	return true

static func pick_model(pieces: Array[String], kind: String, h: float, size: Vector2, words: String, seed: String) -> String:
	var tagged: Array[String] = []
	var plain: Array[String] = []
	for piece: String in pieces:
		var way: Dictionary = NatureKit.entry_of(piece).get("way", {})
		if not climb_fits(way, kind, h, size):
			continue
		var tags: Array = way.get("tags", [])
		var named: bool = false
		for tag: Variant in tags:
			named = named or words.contains(str(tag))
		if named:
			tagged.append(piece)
		elif tags.is_empty() or bool(way.get("anywhere", false)):
			plain.append(piece)
	var pool: Array[String] = tagged if not tagged.is_empty() else plain
	if pool.is_empty() and kind == "slope":
		pool = pieces
	if pool.is_empty():
		return ""
	return pool[absi(seed.hash()) % pool.size()]

## The node of a way's model, sized to the climb `h` and the way's `size`.
static func way_model(piece: String, up: bool, h: float, size: Vector2, broad: float = 1.0) -> MeshInstance3D:
	var way: Dictionary = NatureKit.entry_of(piece).get("way", {})
	var node := MeshInstance3D.new()
	node.name = "StairModel"
	node.add_to_group(PieceSurfaces.STAIR_MODELS)
	node.position = Vector3(0.0, 0.0 if up else -h, 0.0)
	if climbs_rock(piece):
		var high: float = h / NatureKit.height_of(piece)
		node.mesh = NatureMeshes.mesh(piece)
		node.set_meta(WayModel.PIECE, piece)
		node.transform = climb_seat(way, size, broad, high) if up else Transform3D(Basis.from_scale(Vector3(
			(size.x - 0.2) / TypedRead.num(way, "across", size.x), high, size.y / TypedRead.num(way, "run", size.y))) * Basis(Vector3.UP, PI), Vector3.DOWN * h)
		return node
	var tall: float = h / NatureKit.height_of(piece)
	if str(way.get("kind", "")) in ["stairs", "slope"]:
		var along_x: bool = str(way.get("run_axis", "z")) == "x"
		var toward: float = float(way.get("rise_toward", 1.0))
		var turn: float = (-90.0 if toward > 0.0 else 90.0) if along_x else (0.0 if toward > 0.0 else 180.0)
		var run: float = float(way.get("run", 1.0))
		var across: float = float(way.get("across", 1.0))
		var key: String = "model|%s|flight|%s" % [piece, NatureMeshes.made_for()]
		node.mesh = NatureMeshes.mesh(piece) if up else ModelMeshes.keep(kept_shapes, key, func() -> Mesh: return ModelMeshes.mirrored(NatureMeshes.mesh(piece)))
		node.basis = Basis.from_scale(Vector3((size.x - 0.2) / across, tall, size.y / run)) * Basis(Vector3.UP, deg_to_rad(turn if up else -(turn + 180.0)))
		return node
	var bottom: float = float(way.get("bottom_angle", -90.0))
	var turn_by: float = float(way.get("turn", 360.0))
	var mirror: bool = turn_by < 0.0
	if mirror:
		bottom = -bottom
		turn_by = -turn_by
	var start: float = bottom if up else bottom + turn_by
	var spread: float = 1.5 / (NatureKit.width_of(piece) * 0.5)
	var key: String = "model|%s|%s|%s" % [piece, up, NatureMeshes.made_for()]
	node.mesh = ModelMeshes.keep(kept_shapes, key, func() -> Mesh: return spiral_mesh(NatureMeshes.mesh(piece), deg_to_rad(start + 90.0), mirror))
	node.scale = Vector3(spread, tall, spread)
	return node

static func spiral_mesh(whole: Mesh, angle: float, mirror: bool) -> Mesh:
	if not mirror:
		return turned(whole, angle)
	return turned(ModelMeshes.mirrored(whole), angle + PI)

static func turned(whole: Mesh, angle: float) -> ArrayMesh:
	var turn := Transform3D(Basis(Vector3.UP, angle), Vector3.ZERO)
	var result := ArrayMesh.new()
	for surface: int in range(whole.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(whole, surface)
		arrays[Mesh.ARRAY_VERTEX] = turn * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		if arrays[Mesh.ARRAY_NORMAL] != null:
			arrays[Mesh.ARRAY_NORMAL] = turn * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		if arrays[Mesh.ARRAY_TANGENT] != null:
			var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
			for i: int in range(0, tangents.size(), 4):
				var t: Vector3 = turn.basis * Vector3(tangents[i], tangents[i + 1], tangents[i + 2])
				tangents[i] = t.x
				tangents[i + 1] = t.y
				tangents[i + 2] = t.z
			arrays[Mesh.ARRAY_TANGENT] = tangents
		var lods: Dictionary = FarLevels.own_levels(whole, surface)
		if lods.is_empty():
			GpuReadback.add_held(result, whole.surface_get_primitive_type(surface), arrays)
		else:
			GpuReadback.add_surface(result, whole.surface_get_primitive_type(surface), arrays, [], lods)
		result.surface_set_material(surface, whole.surface_get_material(surface))
	if whole.has_meta(FarLevels.MADE):
		result.set_meta(FarLevels.MADE, whole.get_meta(FarLevels.MADE))
	return result

static func lit_normal(normal: Vector3, lean: float = LIT_LEAN) -> Vector3:
	var flat := Vector2(normal.x, normal.z)
	if normal.y > 0.0 and flat.length() <= normal.y * lean:
		return normal
	flat = flat.normalized() * lean if flat.length() > 0.0001 else Vector2.ZERO
	return Vector3(flat.x, 1.0, flat.y).normalized()

static func shape(m: Mesher, kind: String, direction: String, size: Vector2, material: String, lining: String,
		door: bool, anchor: Dictionary) -> void:
	var up: bool = direction == "up"
	var sx: float = 1.0 if up else -1.0
	var back: float = size.y / 2.0
	var h: float = WayShape.reach(direction) if WayShape.arrow_only(anchor) else WayShape.reach_of(anchor, direction)
	m.height = h
	if kind == "water":
		return
	if not up:
		WayMouth.opening(m, kind, material, lining, anchor, str(anchor.get("way_model", "")).is_empty())
	if WayShape.arrow_only(anchor):
		return
	if kind == "climb" and material == "vine":
		m.vine(0.0 if up else -h, h if up else 0.85, back - 0.23)
		return
	if WayMouth.tree_faced(kind, direction, anchor):
		m.trunk(Vector3(0.3 * sx, 0.0, 0.3), h, 0.42, sx, 0.7)
		return
	if WayMouth.rock_faced(kind, direction, anchor):
		m.rock_face(Vector3(0.0, 0.0, back), size.x - 0.2, h, WayMouth.face_material(material))
		return
	match kind:
		"ladder":
			if up:
				m.ladder(Vector3(0.0, 0.0, back - 0.08 - WayShape.ladder_lean()), Vector3(0.0, h, back - 0.08), 0.54)
			else:
				m.ladder(Vector3(0.0, -h, back - 0.1), Vector3(0.0, -0.05 if door else 0.9, back - 0.1), 0.54)
		"trapdoor":
			var top: float = h - 0.2 if up else (-0.05 if door else 0.7)
			var foot: float = 0.0 if up else -h
			m.ladder(Vector3(0.0, foot, back - 0.12), Vector3(0.0, top, back - 0.12), 0.54)
			if up:
				var lid: Dictionary = WayShape.hatch(anchor, "up")
				var over: Vector2 = lid["size"]
				m.frame(Rect2((lid["center"] as Vector3).x - over.x / 2.0, (lid["center"] as Vector3).z - over.y / 2.0, over.x, over.y), h - 0.15, "wood")
			if not up and not door:
				m.slab(Vector3(0.0, 0.45, back - 0.2), Vector3(1.1, 0.9, 0.07), "wood", -0.2)
		"rope_ladder":
			if up:
				m.box(Vector3(0.0, h - 0.06, back - 0.12), Vector3(1.0, 0.12, 0.12), "wood")
				if lining == "earth":
					m.posts(Vector3(0.0, 0.0, back - 0.12), 0.44, h - 0.12)
				m.rope_ladder(Vector3(0.0, h - 0.1, back - 0.12), Vector3(0.0, 0.15, back - 0.12))
			else:
				for side: float in [-0.35, 0.35]:
					m.box(Vector3(side, 0.2, back - 0.05), Vector3(0.1, 0.4, 0.1), "wood")
				m.rope_ladder(Vector3(0.0, 0.3, back - 0.12), Vector3(0.0, -h + 0.3, back - 0.12))
		"rope":
			if up:
				var at := Vector3(0.15 * sx, 0.0, back - 0.35)
				m.box(Vector3(0.0, h - 0.07, at.z), Vector3(1.2, 0.14, 0.14), "wood")
				if lining == "earth":
					m.posts(Vector3(0.0, 0.0, at.z), 0.5, h - 0.14)
				m.rope(at + Vector3.UP * (h - 0.1), at + Vector3.UP * 0.25)
				for i: int in range(3):
					m.slab(at + Vector3(0.08 * (i - 1), 0.04 + i * 0.05, -0.12 + 0.06 * i), Vector3(0.34, 0.05, 0.3), "rope", 0.6 * i)
			else:
				m.box(Vector3(0.0, 0.45, back - 0.08), Vector3(0.16, 0.9, 0.16), "wood")
				m.rope(Vector3(0.0, 0.8, back - 0.14), Vector3(0.0, 0.05, back - 0.6))
				m.rope(Vector3(0.0, 0.05, back - 0.6), Vector3(0.0, -h + 0.4, back - 0.6))
		"climb", "hole":
			if not str(anchor.get("way_model", "")).is_empty():
				m.model = str(anchor["way_model"])
				m.ramps += 1
			elif up and hewn(kind, material, lining):
				m.flight(true, size, material)
			elif not up and kind == "hole" and hewn(kind, material, lining):
				m.winding(false, material, 0.64, 0.1, false)
			elif WayMouth.finish_of(anchor) == WayMouth.FINISHED and kind == "climb" and up:
				m.rock_face(Vector3(0.0, 0.0, back), size.x - 0.2, h, WayMouth.face_material(material))
			else:
				WayMouth.climbing_rope(m, anchor, up, h)
		"tree":
			if up:
				m.trunk(Vector3(0.3 * sx, 0.0, 0.3), h, 0.42, sx, 0.7)
			else:
				m.trunk(Vector3(0.0, -h, 0.1), h + 0.35, 0.34, sx, 0.42)
		"winding":
			var model: String = str(anchor.get("way_model", ""))
			if model.is_empty() and WayShape.grand_winding(size):
				m.grand_winding(up, back)
			elif model.is_empty():
				m.winding(up, material)
			else:
				m.model = model
				m.steps += WayShape.winding_steps()
		"stairs":
			var model: String = str(anchor.get("way_model", ""))
			if anchor.has(KitStair.KIT):
				KitStair.solid_under(m, up, size)
			elif model.is_empty():
				m.flight(up, size, material)
			else:
				m.model = model
				m.steps += FLIGHT_STEPS
		"slope":
			var slope_model: String = str(anchor.get("way_model", ""))
			if not WayMouth.lays_piece(kind, anchor, hewn(kind, material, lining)):
				return
			if hewn(kind, material, lining):
				if slope_model.is_empty():
					m.flight(up, size, material)
				else:
					m.model = slope_model
					m.steps += FLIGHT_STEPS
			elif not slope_model.is_empty():
				m.model = slope_model
				m.ramps += 1
			else:
				m.slope(up, size, material)
				m.bare += 1

static func model_kind(kind: String, material: String) -> String:
	return "stairs" if hewn(kind, material) and kind == "slope" else kind

static func model_material(kind: String, material: String) -> String:
	return "rock" if kind == "slope" and material in ["rock", "earth"] else material

static func hewn(kind: String, material: String, _lining: String = "") -> bool:
	return kind in ["slope", "hole"] and material == "stone"

const CLIMB_CLIP_RISE: float = 1.0
const CLIMB_PACE_RANGE := Vector2(0.6, 3.0)
static func climb(figure: EntityView, climb_seconds: float, facing: Vector3, walk_speed: float, rise: float = 1.0) -> void:
	if figure.saddle.mount != null or climb_seconds <= 0.0 or not figure.is_inside_tree():
		return
	var down: bool = rise < 0.0
	if not figure.clips.has("climb") and not figure.clips.has("climb_down"):
		BodyModel.override_clips(figure, {"climb": CLIMB_UP_CLIP, "climb_down": CLIMB_DOWN_CLIP})
		if not figure.clips.has("climb"):
			BodyModel.override_clips(figure, {"climb": CLIMB_CLIP})
	var pose: String = "climb_down" if down and figure.clips.has("climb_down") else "climb"
	var reverse: bool = down and pose != "climb_down"
	var clip: String = str(figure.clips.get(pose, ""))
	if figure.animator != null and not clip.is_empty() and figure.animator.has_animation(clip):
		var anim: Animation = figure.animator.get_animation(clip)
		if anim.loop_mode == Animation.LOOP_NONE:
			anim.loop_mode = Animation.LOOP_LINEAR
	figure.face_towards(facing, 0.0)
	figure.actions.play(pose, minf(0.1, climb_seconds * 0.5))
	var length: float = figure.clip_length(pose)
	if length > 0.0:
		var pace: float = clampf(absf(rise) / CLIMB_CLIP_RISE * length / climb_seconds, CLIMB_PACE_RANGE.x, CLIMB_PACE_RANGE.y)
		figure.actions.set_speed(-pace if reverse else pace)
		if reverse and figure.animator != null:
			figure.animator.seek(maxf(length - 0.001, 0.0), true)
	var target: Vector3 = figure.target_position
	Later.after(figure, climb_seconds, func() -> void:
		if not figure.moving() or figure.target_position != target:
			return
		var ahead: Vector3 = target - figure.position
		ahead.y = 0.0
		if ahead.length() > 0.01:
			figure.face_towards(ahead)
		figure.actions.play(figure.gait_for(walk_speed)))

class Mesher:
	var kit: bool
	var uv: Vector2
	var solid := SurfaceTool.new()
	var plain := SurfaceTool.new()
	var rough := SurfaceTool.new()
	var timber := SurfaceTool.new()
	var dark := SurfaceTool.new()
	var shaft := SurfaceTool.new()
	var shaft_stuff: String = ""
	var steps: int = 0
	var model: String = ""
	var edges: int = 0
	var ramps: int = 0
	var bare: int = 0
	var solid_used: bool = false
	var plain_used: bool = false
	var rough_used: bool = false
	var timber_used: bool = false
	var dark_used: bool = false
	var shaft_used: bool = false
	var lit_up: bool = false
	var own_normals: bool = false
	var height: float = Grid.LEVEL_HEIGHT
	var rail: float = 1.0

	func lit(normal: Vector3, lean: float = RoomWaysBuilder.LIT_LEAN) -> Vector3:
		return normal if own_normals else RoomWaysBuilder.lit_normal(normal, lean)

	func _init(with_kit: bool, swatch: Vector2) -> void:
		kit = with_kit
		uv = swatch
		solid.begin(Mesh.PRIMITIVE_TRIANGLES)
		plain.begin(Mesh.PRIMITIVE_TRIANGLES)
		rough.begin(Mesh.PRIMITIVE_TRIANGLES)
		timber.begin(Mesh.PRIMITIVE_TRIANGLES)
		dark.begin(Mesh.PRIMITIVE_TRIANGLES)
		shaft.begin(Mesh.PRIMITIVE_TRIANGLES)

	func solid_mesh() -> ArrayMesh:
		return GpuReadback.made(solid) if solid_used else null

	func plain_mesh() -> ArrayMesh:
		return GpuReadback.made(plain) if plain_used else null

	func rough_mesh() -> ArrayMesh:
		return GpuReadback.made(rough) if rough_used else null

	func timber_mesh() -> ArrayMesh:
		return GpuReadback.made(timber) if timber_used else null

	func dark_mesh() -> ArrayMesh:
		return GpuReadback.made(dark) if dark_used else null

	func shaft_mesh() -> ArrayMesh:
		return GpuReadback.made(shaft) if shaft_used else null

	func shaft_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3, top: float = 0.0, foot: float = 1.0) -> void:
		shaft_used = true
		var corners: Array[Vector3] = [a, b, c, d]
		var uvs: Array[Vector2] = [Vector2(0.0, top), Vector2(1.0, top), Vector2(1.0, foot), Vector2(0.0, foot)]
		var normal: Vector3 = (b - a).cross(c - a)
		var turn: bool = normal.dot(toward) > 0.0
		for i: int in ([0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]):
			shaft.set_normal(toward.normalized())
			shaft.set_uv(uvs[i])
			shaft.add_vertex(corners[i])

	func dark_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		dark_used = true
		var corners: Array[Vector3] = [a, b, c, d]
		var uvs: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]
		var turn: bool = (b - a).cross(c - a).dot(Vector3.UP) > 0.0
		for i: int in ([0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]):
			dark.set_normal(Vector3.UP)
			dark.set_uv(uvs[i])
			dark.add_vertex(corners[i])

	func dark_tri(a: Vector3, b: Vector3, c: Vector3) -> void:
		dark_used = true
		var corners: Array[Vector3] = [a, b, c]
		var uvs: Array[Vector2] = [Vector2(0.5, 0.5), Vector2(1.0, 0.5), Vector2(0.5, 1.0)]
		var turn: bool = (b - a).cross(c - a).dot(Vector3.UP) > 0.0
		for i: int in ([0, 2, 1] if turn else [0, 1, 2]):
			dark.set_normal(Vector3.UP)
			dark.set_uv(uvs[i])
			dark.add_vertex(corners[i])

	func timber_stuff(stuff: String) -> bool:
		return stuff in ["wood", "wood_dark", "rope", "bark", "leaf", "vine", "ivy"]

	func colour_of(stuff: String) -> Color:
		match stuff:
			"wood": return WOOD
			"wood_dark": return WOOD_DARK
			"rope": return ROPE
			"bark": return BARK
			"leaf": return LEAF
			"vine": return Color(0.24, 0.35, 0.09)
			"ivy": return Color(0.28, 0.59, 0.12)
			"earth": return EARTH
			"rock": return ROCK
			"stone": return STONE
			"iron": return IRON
			"marble": return Color("ded7c6")
			"onyx": return Color("242330")
			"brass": return Color("b68a44")
			"cliff": return Color.WHITE
			"cliff_worn": return WORN
			"cliff_hewn": return HEWN
		return STONE

	func from_kit(stuff: String) -> bool:
		return kit and stuff in ["rock", "stone"]

	func triangle(a: Vector3, b: Vector3, c: Vector3, toward: Vector3, stuff: String, shade: float = 1.0) -> void:
		var cliff: bool = stuff.begins_with("cliff")
		var surface: SurfaceTool = rough if cliff else solid if from_kit(stuff) else timber if timber_stuff(stuff) else plain
		if cliff:
			rough_used = true
		elif from_kit(stuff):
			solid_used = true
		elif timber_stuff(stuff):
			timber_used = true
		else:
			plain_used = true
		var normal: Vector3 = (b - a).cross(c - a)
		if normal.length() < 0.000001:
			return
		if normal.dot(toward) > 0.0:
			var swap: Vector3 = b
			b = c
			c = swap
			normal = -normal
		surface.set_normal((Vector3.UP if lit_up and not own_normals else lit(-normal.normalized())) if cliff else -normal.normalized())
		surface.set_color(Color.WHITE if from_kit(stuff) else colour_of(stuff) * shade)
		surface.set_uv(uv)
		for point: Vector3 in [a, b, c]:
			surface.add_vertex(point)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3, stuff: String, shade: float = 1.0) -> void:
		triangle(a, b, c, toward, stuff, shade)
		triangle(a, c, d, toward, stuff, shade)

	func hexa(p: Array[Vector3], stuff: String, shade: float = 1.0) -> void:
		var middle := Vector3.ZERO
		for point: Vector3 in p:
			middle += point / 8.0
		var faces: Array[Array] = [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
		for face: Array in faces:
			var a: Vector3 = p[face[0]]
			var b: Vector3 = p[face[1]]
			var c: Vector3 = p[face[2]]
			var d: Vector3 = p[face[3]]
			quad(a, b, c, d, (a + b + c + d) / 4.0 - middle, stuff, shade)

	func box(center: Vector3, size: Vector3, stuff: String, turn: float = 0.0, shade: float = 1.0) -> void:
		var basis := Basis(Vector3.UP, turn)
		var half: Vector3 = size / 2.0
		var p: Array[Vector3] = []
		for y: float in [-half.y, half.y]:
			for corner: Vector2 in [Vector2(-half.x, -half.z), Vector2(half.x, -half.z), Vector2(half.x, half.z), Vector2(-half.x, half.z)]:
				p.append(center + basis * Vector3(corner.x, y, corner.y))
		hexa(p, stuff, shade)

	func slab(center: Vector3, size: Vector3, stuff: String, lean: float) -> void:
		var basis := Basis(Vector3.RIGHT, lean)
		var half: Vector3 = size / 2.0
		var p: Array[Vector3] = []
		for y: float in [-half.y, half.y]:
			for corner: Vector2 in [Vector2(-half.x, -half.z), Vector2(half.x, -half.z), Vector2(half.x, half.z), Vector2(-half.x, half.z)]:
				p.append(center + basis * Vector3(corner.x, y, corner.y))
		hexa(p, stuff)

	func beam(a: Vector3, b: Vector3, width: float, depth: float, stuff: String) -> void:
		var along: Vector3 = (b - a).normalized()
		var side: Vector3 = Vector3.RIGHT if absf(along.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var across: Vector3 = along.cross(side).normalized()
		side = across.cross(along).normalized()
		var p: Array[Vector3] = []
		for end: Vector3 in [a, b]:
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				p.append(end + side * corner.x * width / 2.0 + across * corner.y * depth / 2.0)
		hexa(p, stuff)

	func tube(a: Vector3, b: Vector3, radius_a: float, radius_b: float, stuff: String, sides: int = 6) -> void:
		var along: Vector3 = (b - a).normalized()
		var side: Vector3 = Vector3.RIGHT if absf(along.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var u: Vector3 = along.cross(side).normalized()
		var v: Vector3 = u.cross(along).normalized()
		var ring_a: Array[Vector3] = []
		var ring_b: Array[Vector3] = []
		for k: int in range(sides):
			var angle: float = TAU * k / sides
			var out: Vector3 = u * cos(angle) + v * sin(angle)
			ring_a.append(a + out * radius_a)
			ring_b.append(b + out * radius_b)
		for k: int in range(sides):
			var n: int = (k + 1) % sides
			var outward: Vector3 = (ring_a[k] + ring_a[n]) / 2.0 - a
			quad(ring_a[k], ring_a[n], ring_b[n], ring_b[k], outward, stuff)
		for k: int in range(1, sides - 1):
			triangle(ring_a[0], ring_a[k], ring_a[k + 1], -along, stuff)
			triangle(ring_b[0], ring_b[k], ring_b[k + 1], along, stuff)

	func lining(cut: Rect2, stuff: String, rim: bool, tops: PackedFloat32Array = PackedFloat32Array(), floored: bool = true,
			skirt_tops: PackedFloat32Array = PackedFloat32Array(), open_through: bool = false) -> void:
		var h: float = height
		var x0: float = cut.position.x
		var x1: float = cut.end.x
		var z0: float = cut.position.y
		var z1: float = cut.end.y
		var well: float = SurfaceRank.offset(SurfaceRank.Layer.WELL)
		var t: PackedFloat32Array = tops if tops.size() == 4 else PackedFloat32Array([well, well, well, well])
		var bottom: float = -WayMouth.COLUMN_COLLAR if open_through else (-h if floored else -h - well)
		shaft_stuff = stuff
		shaft_quad(Vector3(x0, t[0], z0), Vector3(x0, t[3], z1), Vector3(x0, bottom, z1), Vector3(x0, bottom, z0), Vector3.RIGHT)
		shaft_quad(Vector3(x1, t[1], z0), Vector3(x1, t[2], z1), Vector3(x1, bottom, z1), Vector3(x1, bottom, z0), Vector3.LEFT)
		shaft_quad(Vector3(x0, t[0], z0), Vector3(x1, t[1], z0), Vector3(x1, bottom, z0), Vector3(x0, bottom, z0), Vector3.BACK)
		shaft_quad(Vector3(x0, t[3], z1), Vector3(x1, t[2], z1), Vector3(x1, bottom, z1), Vector3(x0, bottom, z1), Vector3.FORWARD)
		if tops.size() == 4 and skirt_tops.size() == 4:
			var outer: Rect2 = cut.grow(WayShape.opening_margin() + WayMouth.SKIRT_OVER)
			var ox0: float = outer.position.x
			var ox1: float = outer.end.x
			var oz0: float = outer.position.y
			var oz1: float = outer.end.y
			var st: PackedFloat32Array = PackedFloat32Array([
				skirt_tops[0] - WayMouth.SKIRT_DROP,
				skirt_tops[1] - WayMouth.SKIRT_DROP,
				skirt_tops[2] - WayMouth.SKIRT_DROP,
				skirt_tops[3] - WayMouth.SKIRT_DROP,
			])
			shaft_quad(Vector3(ox0, st[0], oz0), Vector3(ox1, st[1], oz0), Vector3(x1, t[1], z0), Vector3(x0, t[0], z0), Vector3.UP, 0.0, 0.0)
			shaft_quad(Vector3(ox1, st[1], oz0), Vector3(ox1, st[2], oz1), Vector3(x1, t[2], z1), Vector3(x1, t[1], z0), Vector3.UP, 0.0, 0.0)
			shaft_quad(Vector3(ox1, st[2], oz1), Vector3(ox0, st[3], oz1), Vector3(x0, t[3], z1), Vector3(x1, t[2], z1), Vector3.UP, 0.0, 0.0)
			shaft_quad(Vector3(ox0, st[3], oz1), Vector3(ox0, st[0], oz0), Vector3(x0, t[0], z0), Vector3(x0, t[3], z1), Vector3.UP, 0.0, 0.0)
		if not open_through:
			var dark: float = bottom + well * float(floored)
			dark_quad(Vector3(x0, dark, z0), Vector3(x1, dark, z0), Vector3(x1, dark, z1), Vector3(x0, dark, z1))
		if rim:
			edges += 1
			var lip: float = 0.28
			for edge: Array in [[Vector3((x0 + x1) / 2.0, 0.0, z0 - lip / 2.0), Vector3(cut.size.x + 2.0 * lip, 0.0, lip)],
					[Vector3((x0 + x1) / 2.0, 0.0, z1 + lip / 2.0), Vector3(cut.size.x + 2.0 * lip, 0.0, lip)],
					[Vector3(x0 - lip / 2.0, 0.0, (z0 + z1) / 2.0), Vector3(lip, 0.0, cut.size.y)],
					[Vector3(x1 + lip / 2.0, 0.0, (z0 + z1) / 2.0), Vector3(lip, 0.0, cut.size.y)]]:
				var size: Vector3 = edge[1]
				size.y = 0.26
				box((edge[0] as Vector3) + Vector3.UP * 0.13, size, stuff)

	func round_lining(cut: Rect2, outline: PackedVector2Array, stuff: String, tops: PackedFloat32Array = PackedFloat32Array(),
			floored: bool = true, skirt: PackedVector2Array = PackedVector2Array(), skirt_tops: PackedFloat32Array = PackedFloat32Array(),
			open_through: bool = false) -> void:
		var n: int = outline.size()
		if n < 3:
			return
		var c: Vector2 = cut.get_center()
		var well: float = SurfaceRank.offset(SurfaceRank.Layer.WELL)
		var bottom: float = -WayMouth.COLUMN_COLLAR if open_through else (-height if floored else -height - well)
		shaft_stuff = stuff
		var has_tops: bool = tops.size() == n
		var has_skirt: bool = has_tops and skirt.size() == n and skirt_tops.size() == n
		var dark_y: float = bottom + well * float(floored)
		var mid_dark := Vector3(c.x, dark_y, c.y)
		for k: int in range(n):
			var j: int = (k + 1) % n
			var tk: float = maxf(tops[k], well) if has_tops else well
			var tj: float = maxf(tops[j], well) if has_tops else well
			var a := Vector3(outline[k].x, tk, outline[k].y)
			var b := Vector3(outline[j].x, tj, outline[j].y)
			var toward := Vector3(c.x, 0.0, c.y) - (a + b) * 0.5
			toward.y = 0.0
			shaft_quad(a, b, Vector3(b.x, bottom, b.z), Vector3(a.x, bottom, a.z), toward)
			if has_skirt:
				var sa := Vector3(skirt[k].x, skirt_tops[k] - WayMouth.SKIRT_DROP, skirt[k].y)
				var sb := Vector3(skirt[j].x, skirt_tops[j] - WayMouth.SKIRT_DROP, skirt[j].y)
				shaft_quad(sa, sb, b, a, Vector3.UP, 0.0, 0.0)
			if not open_through:
				dark_tri(mid_dark, Vector3(outline[k].x, dark_y, outline[k].y), Vector3(outline[j].x, dark_y, outline[j].y))

	func round_kerb(cut: Rect2, outline: PackedVector2Array, stuff: String, tops: PackedFloat32Array, step_off: Vector2) -> void:
		var n: int = outline.size()
		if n < 3:
			return
		var c: Vector2 = cut.get_center()
		var width: float = minf(0.14, minf(cut.size.x, cut.size.y) * 0.125)
		var tall: float = 0.16
		var kerb_stuff: String = "wood_dark" if stuff == "wood" else stuff
		var gap: float = -PI * 0.5 + (step_off.x + step_off.y) * 0.5
		var gap_half: float = (step_off.y - step_off.x) * 0.5
		var has_tops: bool = tops.size() == n
		for k: int in range(n):
			var j: int = (k + 1) % n
			var mid_p: Vector2 = (outline[k] + outline[j]) * 0.5 - c
			if absf(angle_difference(mid_p.angle(), gap)) < gap_half:
				continue
			var dir_k: Vector2 = (outline[k] - c).normalized()
			var dir_j: Vector2 = (outline[j] - c).normalized()
			var out_k: Vector2 = outline[k] + dir_k * width
			var out_j: Vector2 = outline[j] + dir_j * width
			var y_k: float = tops[k] if has_tops else 0.0
			var y_j: float = tops[j] if has_tops else 0.0
			var p: Array[Vector3] = [
				Vector3(outline[k].x, y_k, outline[k].y),
				Vector3(out_k.x, y_k, out_k.y),
				Vector3(out_j.x, y_j, out_j.y),
				Vector3(outline[j].x, y_j, outline[j].y),
				Vector3(outline[k].x, y_k + tall, outline[k].y),
				Vector3(out_k.x, y_k + tall, out_k.y),
				Vector3(out_j.x, y_j + tall, out_j.y),
				Vector3(outline[j].x, y_j + tall, outline[j].y),
			]
			hexa(p, kerb_stuff)
		edges += 1

	func rim(kind: String, back: float, stuff: String, width: float = 1.8, mode: String = "") -> void:
		match kind:
			"ladder", "trapdoor", "rope_ladder":
				for side: float in [-0.27, 0.27]:
					beam(Vector3(side, -0.35, back + 0.08), Vector3(side, 0.85, back + 0.08), 0.07, 0.09, "wood_dark")
				box(Vector3(0.0, 0.62, back + 0.08), Vector3(0.54, 0.045, 0.05), "wood")
			"rope":
				box(Vector3(0.0, 0.35, back - 0.35), Vector3(0.14, 0.7, 0.14), "wood")
				rope(Vector3(0.0, 0.5, back - 0.35), Vector3(0.0, 0.03, back + 0.04))
			"climb", "hole":
				for i: int in range(3):
					box(Vector3(-0.55 + i * 0.55, 0.08 + 0.03 * (i % 2), back - 0.22 - 0.06 * i), Vector3(0.46, 0.18, 0.38),
						stuff, 0.4 * (i - 1))
			"stairs", "slope":
				stair_head(kind == "stairs", back, width, stuff, mode)

	func stair_head(flight: bool, back: float, width: float, stuff: String, mode: String = "") -> void:
		var beneath: bool = mode == "beneath"
		var beside: bool = mode == "beside"
		var inward: float = -1.0 if beneath or beside else 1.0
		var half: float = width / 2.0
		box(Vector3(0.0, 0.03, back - 0.35), Vector3(width, 0.06, 0.7), stuff)
		if beneath:
			var near: float = back - 0.7
			var length: float = 1.9
			dark_quad(Vector3(-half + 0.08, 0.035, near), Vector3(half - 0.08, 0.035, near), Vector3(half - 0.08, 0.035, near - length),
				Vector3(-half + 0.08, 0.035, near - length))
			for side: float in [-1.0, 1.0]:
				box(Vector3(side * (half - 0.04), 0.06, near - length / 2.0), Vector3(0.12, 0.12, length), stuff)
			box(Vector3(0.0, 0.06, near - length - 0.06), Vector3(width, 0.12, 0.12), stuff)
			for i: int in range(3):
				box(Vector3(0.0, 0.045, near - 0.22 - i * 0.58), Vector3(width - 0.3, 0.02, 0.34), stuff, 0.0, 0.85 - 0.22 * i)
		if not flight:
			return
		var post: String = "wood_dark" if stuff == "wood" else stuff
		var grade: float = clampf(height / 5.0, 0.3, 1.0)
		for side: float in [-1.0, 1.0]:
			var x: float = side * (half - 0.08 if beside else half + 0.08)
			box(Vector3(x, 0.5, back - 0.12), Vector3(0.16, 1.0, 0.16), post)
			box(Vector3(x, 1.03, back - 0.12), Vector3(0.2, 0.06, 0.2), post)
			if beside:
				var foot: float = -back + 0.3
				beam(Vector3(x, 0.92, back - 0.12), Vector3(x, 0.92 - height, foot), 0.06, 0.06, post)
				box(Vector3(x, 0.5 - height, foot), Vector3(0.16, 1.0, 0.16), post)
				continue
			var run: float = 1.6
			beam(Vector3(x, 0.92, back - 0.12), Vector3(x, 0.92 - run * grade, back - 0.12 + inward * run), 0.06, 0.06, post)

	func stair_edge(cut: Rect2, stuff: String, broken: bool = false) -> void:
		var kerb: float = 0.14
		var tall: float = 0.16
		var mid: Vector2 = cut.get_center()
		var kerb_stuff: String = "wood_dark" if stuff == "wood" else stuff
		var whole: Array = [[0.0, 1.0, 1.0]]
		var runs: Array = KitStair.broken_kerb() if broken else [whole, whole, whole]
		var sides: Array[float] = [cut.position.x + kerb / 2.0, cut.end.x - kerb / 2.0]
		for side: int in 2:
			for piece: Array in runs[side]:
				var from: float = piece[0]
				var to: float = piece[1]
				var high: float = tall * float(piece[2])
				box(Vector3(sides[side], high / 2.0, cut.position.y + cut.size.y * (from + to) / 2.0), Vector3(kerb, high, cut.size.y * (to - from)), kerb_stuff)
		var across: float = cut.size.x - 2.0 * kerb
		for piece: Array in runs[2]:
			var from: float = piece[0]
			var to: float = piece[1]
			var high: float = tall * float(piece[2])
			box(Vector3(cut.position.x + kerb + across * (from + to) / 2.0, high / 2.0, cut.end.y - kerb / 2.0), Vector3(across * (to - from), high, kerb), kerb_stuff)
		edges += 1
		if stuff != "wood":
			return
		for x: float in [cut.position.x + kerb / 2.0, cut.end.x - kerb / 2.0]:
			for z: float in [cut.position.y + 0.06, cut.end.y - 0.06]:
				box(Vector3(x, rail / 2.0, z), Vector3(0.09, rail, 0.09), "wood_dark")
			box(Vector3(x, rail - 0.04, mid.y), Vector3(0.07, 0.06, cut.size.y - 0.1), "wood")

	func posts(foot: Vector3, apart: float, height: float) -> void:
		for side: float in [-apart, apart]:
			box(foot + Vector3(side, height / 2.0, 0.0), Vector3(0.12, height, 0.12), "wood_dark")

	func frame(cut: Rect2, height: float, stuff: String) -> void:
		var board: float = 0.1
		var mid: Vector2 = cut.get_center()
		box(Vector3(mid.x, height, cut.position.y - board / 2.0), Vector3(cut.size.x + 2.0 * board, 0.06, board), stuff)
		box(Vector3(mid.x, height, cut.end.y + board / 2.0), Vector3(cut.size.x + 2.0 * board, 0.06, board), stuff)
		box(Vector3(cut.position.x - board / 2.0, height, mid.y), Vector3(board, 0.06, cut.size.y), stuff)
		box(Vector3(cut.end.x + board / 2.0, height, mid.y), Vector3(board, 0.06, cut.size.y), stuff)

	func ladder(foot: Vector3, top: Vector3, width: float, over: float = 0.0, across: Vector3 = Vector3.RIGHT) -> void:
		var reach: Vector3 = (top - foot).normalized() * over
		for side: float in [-width / 2.0, width / 2.0]:
			beam(foot + across * side, top + reach + across * side, 0.07, 0.09, "wood_dark")
		var turn: float = atan2(-across.z, across.x)
		var rungs: int = int((top.y - foot.y - 0.2) / 0.3)
		for i: int in range(rungs):
			var t: float = (0.3 + i * 0.3) / (top.y - foot.y)
			var at: Vector3 = foot.lerp(top, t)
			box(at, Vector3(width, 0.045, 0.05), "wood", turn)

	func rope_ladder(top: Vector3, foot: Vector3, across: Vector3 = Vector3.RIGHT) -> void:
		var span: Vector3 = across.normalized() if across.length() > 0.001 else Vector3.RIGHT
		var turn: float = atan2(-span.z, span.x)
		for side: float in [-0.25, 0.25]:
			tube(top + span * side, foot + span * side, 0.022, 0.022, "rope", 4)
		var rungs: int = int((top.y - foot.y) / 0.33)
		for i: int in range(rungs):
			box(Vector3(top.x, top.y - 0.2 - i * 0.33, top.z), Vector3(0.56, 0.04, 0.07), "wood", turn)

	func vine(foot: float, top: float, back: float) -> void:
		var count: int = ceili((top - foot) / 0.32)
		var base := Vector3(0.0, foot, back)
		var strand := base + Vector3(0.16, 0.0, 0.0)
		for i: int in range(1, count + 1):
			var phase: float = i * 0.83
			var joint := Vector3(0.09 * sin(phase), lerpf(foot, top, float(i) / count), back)
			var curl := joint + Vector3(0.16 * cos(phase), 0.0, 0.16 * sin(phase))
			tube(base, joint, 0.15, 0.15, "vine", 9)
			tube(strand, curl, 0.064, 0.064, "bark")
			var side: float = 1.0 if i % 2 == 0 else -1.0
			var fork := joint + Vector3(side * 0.33, -0.07, -0.12)
			tube(joint, fork, 0.053, 0.026, "vine", 5)
			for branch: float in [-1.0, 1.0]:
				var tip := fork + Vector3(side * (0.32 + branch * 0.09), -0.19 + branch * 0.14, -0.17)
				var rib := fork.lerp(tip, 0.48)
				var edge := Vector3(0.04 * side, 0.12, -0.08 * branch)
				for face: float in [-1.0, 1.0]:
					quad(fork, rib + edge, tip, rib - edge, Vector3(0.0, 0.0, face), "ivy", 0.86 + branch * 0.14)
			base = joint
			strand = curl

	func rope(top: Vector3, foot: Vector3) -> void:
		tube(top, foot, 0.035, 0.035, "rope", 5)
		var length: float = top.distance_to(foot)
		var knots: int = int(length / 0.45)
		for i: int in range(1, knots):
			box(top.lerp(foot, float(i) / knots), Vector3(0.09, 0.08, 0.09), "rope", 0.7)

	func rock_face(back_centre: Vector3, width: float, height: float, stuff: String) -> void:
		var courses: int = 3
		for i: int in range(courses):
			var y0: float = back_centre.y + height * i / courses - (0.05 if i > 0 else 0.0)
			var y1: float = back_centre.y + height * (i + 1) / courses
			var depth: float = ROCK_DEPTHS[i]
			var above: float = ROCK_DEPTHS[i + 1] if i + 1 < courses else ROCK_DEPTHS[i] * 0.8
			var w: float = width * [1.0, 0.86, 0.7][i] / 2.0
			var w1: float = width * [0.9, 0.76, 0.56][i] / 2.0
			var shift: float = [0.0, 0.08, -0.06][i]
			var front: float = back_centre.z - depth
			var front1: float = back_centre.z - above
			var p: Array[Vector3] = [
				Vector3(-w + shift, y0, front), Vector3(w + shift, y0, front + 0.08), Vector3(w + shift, y0, back_centre.z), Vector3(-w + shift, y0, back_centre.z),
				Vector3(-w1 + shift, y1, front1 + 0.04), Vector3(w1 + shift, y1, front1), Vector3(w1 + shift, y1, back_centre.z), Vector3(-w1 + shift, y1, back_centre.z)]
			hexa(p, stuff)
			var rows: int = int((y1 - y0) / 0.34)
			for k: int in range(rows):
				var t: float = (k + 0.5) / rows
				var y: float = lerpf(y0, y1, t)
				var z: float = lerpf(front, front1, t) - 0.05
				var x: float = shift + (-0.4 if (k + i) % 2 == 0 else 0.36) * lerpf(w, w1, t)
				box(Vector3(x, y, z), Vector3(0.24, 0.11, 0.16), stuff, 0.3 * ((k % 3) - 1))

	const ROCK_DEPTHS: Array[float] = [0.85, 0.62, 0.42]
	const MASS_SUNK: float = 0.25
	const MASS_CHAMFER: float = 0.3
	const MASS_SHARES: Array[float] = [0.3, 0.6]
	const MASS_SHOULDERS: Array[float] = [0.75, 0.3]
	const MASS_SIDES: Array[float] = [0.95, 0.78, 0.62, 0.56, 0.34, 0.0]
	const MASS_FACES: Array[float] = [0.32, 0.24, 0.15, 0.08, 0.03, 0.0]
	const MASS_CHAMFERS: Array[float] = [0.95, 0.85, 0.75, 0.7, 0.55, 0.3]
	const MASS_SHADES: Array[float] = [0.86, 0.92, 0.97, 1.0, 1.04]
	const MASS_JITTER: Array[float] = [0.06, -0.08, 0.12, 0.02, -0.05, 0.1, -0.1, 0.04, 0.09, -0.03, 0.0, 0.11, -0.07, 0.05, -0.12, 0.08]
	const MASS_BULGE: float = 2.4
	const MASS_JITTER_Y: float = 1.1
	const MASS_GRAIN: float = 1.3
	const HOLD_STEP: float = 0.6
	const HOLD_SIZE := Vector3(0.8, 0.18, 0.34)
	const HOLD_SUNK: float = 0.08
	const HOLD_SWAY: float = 0.5
	const HOLD_WORN: float = 1.22

	static func mass_levels(top_y: float) -> Array[float]:
		var levels: Array[float] = [-MASS_SUNK]
		for share: float in MASS_SHARES:
			levels.append(top_y * share)
		for drop: float in MASS_SHOULDERS:
			levels.append(top_y - drop)
		levels.append(top_y)
		return levels

	static func mass_face(top_y: float, y: float) -> float:
		var levels: Array[float] = mass_levels(top_y)
		for i: int in range(levels.size() - 1):
			if y <= levels[i + 1]:
				return lerpf(MASS_FACES[i], MASS_FACES[i + 1], clampf((y - levels[i]) / (levels[i + 1] - levels[i]), 0.0, 1.0))
		return 0.0

	func rock_mass(top: Rect2, top_y: float, stuff: String) -> void:
		var levels: Array[float] = mass_levels(top_y)
		var rings: Array[PackedVector3Array] = []
		for i: int in range(levels.size()):
			var side: float = MASS_SIDES[i]
			var face: float = MASS_FACES[i]
			var r := Rect2(top.position.x - side, top.position.y - face, top.size.x + side * 2.0, top.size.y + face + side)
			var ring: PackedVector3Array = halved(mass_ring(r, MASS_CHAMFERS[i], levels[i]))
			if i < levels.size() - 1:
				var centre := Vector3(r.get_center().x, levels[i], r.get_center().y)
				for k: int in range(3, ring.size()):
					var jitter: float = MASS_JITTER[(i * 5 + k * 3) % MASS_JITTER.size()]
					var out: Vector3 = (ring[k] - centre) * Vector3(1.0, 0.0, 1.0)
					ring[k] += out.normalized() * jitter * MASS_BULGE
					if i > 0:
						ring[k].y += MASS_JITTER[(i * 7 + k) % MASS_JITTER.size()] * MASS_JITTER_Y
			rings.append(ring)
		for i: int in range(rings.size() - 1):
			var lower: PackedVector3Array = rings[i]
			var upper: PackedVector3Array = rings[i + 1]
			var middle := Vector3(top.get_center().x, (levels[i] + levels[i + 1]) * 0.5, top.get_center().y)
			for k: int in range(lower.size()):
				var next: int = (k + 1) % lower.size()
				var toward: Vector3 = (lower[k] + lower[next] + upper[k] + upper[next]) / 4.0 - middle
				var shade: float = MASS_SHADES[mini(i, MASS_SHADES.size() - 1)] * (1.0 + MASS_JITTER[(i * 11 + k) % MASS_JITTER.size()] * MASS_GRAIN)
				quad(lower[k], lower[next], upper[next], upper[k], toward * Vector3(1.0, 0.0, 1.0), stuff, shade)
		var crown: PackedVector3Array = rings[rings.size() - 1]
		var centre_top := Vector3(top.get_center().x, top_y, top.get_center().y)
		for k: int in range(crown.size()):
			triangle(centre_top, crown[k], crown[(k + 1) % crown.size()], Vector3.UP, stuff)

	func mass_holds(top: Rect2, top_y: float, stuff: String) -> void:
		var rows: int = int(top_y / HOLD_STEP)
		for k: int in range(rows):
			var y: float = (k + 0.5) * top_y / rows
			var z: float = top.position.y - mass_face(top_y, y) - HOLD_SIZE.z * 0.5 + HOLD_SUNK
			var x: float = top.get_center().x + (-HOLD_SWAY if k % 2 == 0 else HOLD_SWAY)
			box(Vector3(x, y, z), HOLD_SIZE, stuff, 0.12 * ((k % 3) - 1), HOLD_WORN)

	static func halved(ring: PackedVector3Array) -> PackedVector3Array:
		var out := PackedVector3Array()
		for k: int in range(ring.size()):
			out.append(ring[k])
			out.append((ring[k] + ring[(k + 1) % ring.size()]) * 0.5)
		return out

	static func mass_ring(r: Rect2, chamfer: float, y: float) -> PackedVector3Array:
		var c: float = minf(chamfer, minf(r.size.x, r.size.y) * 0.3)
		var ring := PackedVector3Array()
		for corner: Vector2 in [Vector2(r.position.x + c, r.position.y), Vector2(r.end.x - c, r.position.y),
				Vector2(r.end.x, r.position.y + c), Vector2(r.end.x, r.end.y - c),
				Vector2(r.end.x - c, r.end.y), Vector2(r.position.x + c, r.end.y),
				Vector2(r.position.x, r.end.y - c), Vector2(r.position.x, r.position.y + c)]:
			ring.append(Vector3(corner.x, y, corner.y))
		return ring

	func trunk(foot: Vector3, height: float, radius: float, sx: float, reach: float) -> void:
		tube(foot, foot + Vector3.UP * 0.5, radius * 1.45, radius, "bark", 7)
		tube(foot + Vector3.UP * 0.45, foot + Vector3.UP * height, radius, radius * 0.7, "bark", 7)
		var bearings: Array[float] = [-2.4, -1.4, -3.0, -1.9, -2.7, -1.6, -2.2]
		var count: int = int(height / 0.62)
		for i: int in range(count):
			var angle: float = bearings[i % bearings.size()]
			var y: float = 0.8 + i * 0.62
			if y > height - 0.2:
				break
			var out := Vector3(sx * cos(angle), 0.0, sin(angle))
			var root: Vector3 = foot + Vector3.UP * y + out * radius * 0.8
			tube(root, root + out * reach + Vector3.UP * 0.25, 0.09, 0.04, "bark", 5)

	func stair_block(a: Vector3, b: Vector3, inner: float, outer: float, base: float, top: float, stuff: String, shade: float = 1.0) -> void:
		var corners: Array[Vector3] = []
		for y: float in [base, top]:
			for offset: Vector3 in [a * inner, a * outer, b * outer, b * inner]:
				corners.append(offset + Vector3.UP * y)
		hexa(corners, stuff, shade)

	func grand_winding(up: bool, radius: float) -> void:
		var count: int = WayShape.grand_steps(height)
		var rise: float = height / count
		var inner: float = radius * 0.21
		var outer: float = radius - 0.08
		var low: float = 0.0 if up else -height
		tube(Vector3.UP * low, Vector3.UP * (low + height + (0.0 if up else NEWEL_HIGH)), inner, inner, "onyx", 16)
		if not up:
			var rail_end: Vector3 = Vector3.UP * (HANDRAIL_HIGH + rise * 0.5)
			tube(WayShape.grand_spoke(0, up) * (inner + 0.1) + rail_end, WayShape.grand_spoke(0, up) * (inner - 0.1) + rail_end, 0.07, 0.07, "brass", 8)
		for i: int in range(count):
			var a := WayShape.grand_spoke(i, up)
			var b := WayShape.grand_spoke(i + 1, up)
			var top: float = WayShape.grand_height(i, up, rise)
			var bottom: float = maxf(low, top - 0.48)
			if top - bottom < 0.01:
				continue
			var edge: float = inner + 0.23
			stair_block(a, b, inner - 0.05, outer, bottom, top - 0.08, "onyx")
			stair_block(a, b, edge, outer, top - 0.08, top, "marble", 0.94 if i % 2 else 1.0)
			stair_block(a, b, inner - 0.05, edge, top - 0.08, top + 0.12, "brass")
			var post: Vector3 = (a + b) * (inner + 0.1) * 0.5 + Vector3.UP * top
			box(post + Vector3.UP * 0.49, Vector3(0.16, 0.8, 0.16), "onyx")
			var rail: Vector3 = Vector3.UP * (top + HANDRAIL_HIGH)
			var slope: Vector3 = Vector3.UP * rise * (0.5 if up else -0.5)
			tube(a * (inner + 0.1) + rail - slope, b * (inner + 0.1) + rail + slope, 0.07, 0.07, "brass", 8)
			steps += 1
		if not up:
			well_rail(WayShape.grand_well_posts(Vector2.ONE * radius * 2.0, height))

	func well_rail(posts: PackedVector3Array) -> void:
		for i: int in range(posts.size()):
			box(posts[i] + Vector3.UP * 0.45, Vector3(WayShape.grand_post(), 0.9, WayShape.grand_post()), "onyx")
			if i > 0:
				tube(posts[i - 1] + Vector3.UP * 0.9, posts[i] + Vector3.UP * 0.9, 0.07, 0.07, "brass", 8)

	func winding(up: bool, stuff: String, outer: float = 1.5, inner: float = 0.16, post: bool = true) -> void:
		var h: float = height
		var count: int = WayShape.winding_steps()
		var rise: float = h / count
		var sx: float = 1.0 if up else -1.0
		var cast: String = stuff if stuff in THIN_WINDING else "stone"
		var thick: float = 0.07 if stuff in THIN_WINDING else 0.3
		if post:
			tube(Vector3(0.0, 0.0 if up else -h, 0.0), Vector3(0.0, h if up else 0.0, 0.0), 0.17, 0.17, cast, 8)
		for i: int in range(count):
			var a0: float = i * TAU / count - 0.01
			var a1: float = (i + 1) * TAU / count + 0.01
			var top: float = (i + 1) * rise if up else -(i + 1) * rise
			var bottom: float = top - thick if up else maxf(top - thick, -h)
			if top - bottom < 0.02:
				continue
			var p: Array[Vector3] = []
			for y: float in [bottom, top]:
				p.append(Vector3(sx * sin(a0) * inner, y, -cos(a0) * inner))
				p.append(Vector3(sx * sin(a0) * outer, y, -cos(a0) * outer))
				p.append(Vector3(sx * sin(a1) * outer, y, -cos(a1) * outer))
				p.append(Vector3(sx * sin(a1) * inner, y, -cos(a1) * inner))
			hexa(p, cast)
			steps += 1

	func flight(up: bool, size: Vector2, stuff: String) -> void:
		var h: float = height
		var back: float = size.y / 2.0
		var start: float = -back if up else -back + 0.3
		var run: float = (back - start) / FLIGHT_STEPS
		var rise: float = h / FLIGHT_STEPS
		var width: float = size.x - 0.2
		for i: int in range(FLIGHT_STEPS):
			var z0: float = start + i * run
			var top: float = (i + 1) * rise if up else -(i + 1) * rise
			if stuff == "wood":
				box(Vector3(0.0, top - 0.03, z0 + run / 2.0), Vector3(width, 0.06, run + 0.02), "wood")
			else:
				var floor_y: float = 0.0 if up else -h
				box(Vector3(0.0, (top + floor_y) / 2.0, z0 + run / 2.0), Vector3(width, absf(top - floor_y), run + 0.01), "stone")
			steps += 1
		if stuff == "wood":
			for side: float in [-width / 2.0 - 0.04, width / 2.0 + 0.04]:
				var low := Vector3(side, -0.15, start) if up else Vector3(side, -0.2, start)
				var high := Vector3(side, h - 0.15, back) if up else Vector3(side, -h + 0.2, back)
				beam(low, high, 0.08, 0.3, "wood_dark")

	func slope(up: bool, size: Vector2, stuff: String) -> void:
		ramps += 1
		var h: float = height
		var back: float = size.y / 2.0
		var start: float = -back if up else -back + 0.3
		var half: float = size.x / 2.0 - 0.05
		var rows: int = 8
		var floor_y: float = 0.0 if up else -h
		for i: int in range(rows):
			var t0: float = float(i) / rows
			var t1: float = float(i + 1) / rows
			var z0: float = lerpf(start, back, t0)
			var z1: float = lerpf(start, back, t1)
			var y0: float = t0 * h if up else -t0 * h
			var y1: float = t1 * h if up else -t1 * h
			var bump0: float = [0.0, 0.08, -0.05, 0.06, -0.07, 0.05, -0.04, 0.07, 0.0][i]
			var bump1: float = [0.0, 0.08, -0.05, 0.06, -0.07, 0.05, -0.04, 0.07, 0.0][i + 1]
			var p: Array[Vector3] = [
				Vector3(-half, floor_y, z0), Vector3(half, floor_y, z0), Vector3(half, floor_y, z1), Vector3(-half, floor_y, z1),
				Vector3(-half + 0.08, maxf(y0 + bump0, floor_y + 0.02) if up else y0 + bump0, z0),
				Vector3(half, y0 - bump0 * 0.5, z0), Vector3(half, y1 - bump1 * 0.5, z1),
				Vector3(-half + 0.08, y1 + bump1, z1)]
			if up and i == 0:
				p[4].y = 0.02
				p[5].y = 0.02
			hexa(p, stuff)
		if up:
			for k: int in range(3):
				var at := Vector3(-half + 0.3, 0.18, start + 0.6 + k * 1.1)
				box(at, Vector3(0.45 - 0.08 * k, 0.36 - 0.06 * k, 0.5), stuff, 0.5 * k)
