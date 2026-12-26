class_name BuildingFront
extends RefCounted
## The model at the front way into a building (a tower, a dark tower, a house, a hut, a chapel, a gate): the bake decides where it stands
## (bake/planes/building_fronts.py, the land stage's file mouth_seats.json `buildings`): its FRONT on the side line of the room it is entered
## from, `along` units off the side's middle, facing that room, WIDTH x DEPTH units beyond the line, at the room's floor, on land the
## bake set to that floor (`inside`, the bake's last resort where no spot beyond the line holds: its back on the line, between it and the
## room's walkable core, on the room's floor; ADR 0163); and for a tower its model, by the culture and state the reading gave its site. The game draws what it is
## given: no footprint of the layout's, no centring in a cell, no move off water, no foot raised just for it (the user, 2026-11-12, at End
## of the Worn Trail 87: "the tower is exactly this room's east exit, so its entrance must stand at the room's east side line").

const SEATS: String = CaveMouth.SEATS
## The icon's meta that says it stands where the bake put it (ModelFooting.seat() reads it).
const META: StringName = &"front_stand"
const CITY: String = "town"
const OPENING_IN_PLACE: float = 0.05

## The bake's front of the way `way` ({"room", "dir"}: the room outside and its side), {} where the bake gave none.
## The keys of a front row (mouth_seats.json `buildings`) the game reads: here, RoomExits.inside_fronts(), KeptClear.front_no_ground(),
## InlayDoor. docs/contracts/facts.json `building.front_row` lists the same (`game_reads`); the bake writes every key but its INTERNAL ones
## (bake/planes/building_fronts.py written()), and tests/test_building_fronts.py fails a read key the bake would drop (the boathouse of 21446 E
## lost `on_water` that way and stood under the river). A new read key goes here and in the row's list.
const ROW_KEYS: Array[String] = ["along", "back", "depth", "gap", "inside", "laid", "model", "no_ground", "on_water", "piece", "rise",
	"tall", "width", "with"]

static func of(catalogue: MapCatalogue, way: Dictionary) -> Dictionary:
	var seats: Variant = KeptClear.mouth_seats(catalogue)
	if not seats is Dictionary:
		return {}
	var found: Variant = ((seats as Dictionary).get("buildings", {}) as Dictionary).get("%s:%s" % [str(way.get("room", "")), str(way.get("dir", ""))])
	return (found as Dictionary) if found is Dictionary and (found as Dictionary).has("width") else {}

## The record PortalIcon builds the front from: the bake's footprint (width across, depth deep) and, where the bake picked one and no hand
## gave the place a model, the bake's model, no taller than its `tall`.
static func shown_of(shown: Dictionary, front: Dictionary) -> Dictionary:
	var out: Dictionary = shown.duplicate()
	out["front_fit"] = SpaceSchema.spot_fit(Vector2.ZERO, Vector2(float(front["width"]), float(front["depth"])), 0.0)
	out[PortalIcon.INSIDE_ROW] = bool(front.get("inside", false))   # PortalIcon: inside its room no rough cabin, no heap of rock behind it (FIX.539)
	var piece: String = str(front.get("model", ""))
	if piece.is_empty() and front.has("tall"):
		out[PortalIcon.ENTRANCE_TALL] = float(front["tall"])    # the way's piece as tall as the bake drew it near (FIX.797 slice 2)
	if not piece.is_empty() and not shown.has("model") and ResourceLoader.exists(NatureKit.path_of(piece)):
		out["model"] = NatureKit.path_of(piece)
		out["model_height"] = float(front.get("tall", EntranceModels.TALLEST))
		out.erase("model_scale")
	return out

## The piece the bake picked for the way `way` ({"room", "dir"}) from its look (the seats file's `entrances`, bake/planes/entrance_fronts.py table(): a
## row or none, a cave's door, a small room's), "" where it picked none or the file is absent.
static func entrance_of(catalogue: MapCatalogue, way: Dictionary) -> String:
	var seats: Variant = KeptClear.mouth_seats(catalogue)
	if not seats is Dictionary:
		return ""
	return str(((seats as Dictionary).get("entrances", {}) as Dictionary).get("%s:%s" % [str(way.get("room", "")), str(way.get("dir", ""))], ""))

## `shown` with the way's piece (`entrance`, PortalIcon.build_entrance() draws it) where a hand gave the place no model and it is no stair's head.
static func with_entrance(catalogue: MapCatalogue, shown: Dictionary, way: Dictionary) -> Dictionary:
	if shown.has("model") or shown.has("stairwell") or shown.has(PortalIcon.ENTRANCE_PIECE):
		return shown
	var piece: String = entrance_of(catalogue, way)
	if piece.is_empty() or not ResourceLoader.exists(NatureKit.path_of(piece)):
		return shown
	var out: Dictionary = shown.duplicate()
	out[PortalIcon.ENTRANCE_PIECE] = piece
	return out

const OWN_WAY_LEAST: float = 1.0
const WAY_MEETS: float = 0.3
const WAY_CLEAR_LEAST: float = 0.1
const DECK_DOOR_NAME: String = "DeckDoorway"
const DECK_DOOR_DARK_NAME: String = "DeckDoorwayDark"
const DECK_DOOR_WIDTH: float = 1.2
const DECK_DOOR_HEIGHT: float = 2.2
const DECK_DOOR_POST: float = 0.18
const DECK_DOOR_HEADROOM: float = 0.3
const DECK_DOOR_CELL: float = 0.08
const DECK_DOOR_DARK_LIFT: float = 0.1
const DECK_DOOR_POST_LIFT: float = 0.15
const DECK_DOOR_RECEDE: float = 0.5

static func way_lift(icon: Node3D) -> float:
	var front: Variant = icon.get_meta(META, {})
	if not front is Dictionary:
		return 0.0
	var rise: float = rise_of(front as Dictionary)
	if rise >= 0.0:
		return 0.0
	return (-rise) / maxf(icon.transform.basis.y.length(), 0.001)

static func own_way(file: String, tall: float) -> float:
	var models: Dictionary = OverlaySchema.plain_designs()
	var known: Dictionary = TypedRead.dict(models, file.trim_prefix("res://assets/").trim_suffix(".glb"))
	var size: Array = TypedRead.arr(known, "size")
	if size.size() < 2 or float(size[1]) <= 0.0:
		return 0.0
	var front: Dictionary = TypedRead.dict(TypedRead.dict(known, "faces"), "front")
	var sill: float = float(TypedRead.dict(front, "opening").get("sill", 0.0))
	return sill * tall / float(size[1]) if sill >= OWN_WAY_LEAST else 0.0

static func needs_deck_doorway(file: String, tall: float, rise: float) -> bool:
	if file.is_empty() or rise >= 0.0:
		return false
	var way_height: float = -rise
	if way_height >= tall - WAY_CLEAR_LEAST:
		return false
	return way_height > own_way(file, tall) + WAY_MEETS

static func front_hit_z(shapes: Array[Array], from: Vector3) -> float:
	var best: float = INF
	for entry: Array in shapes:
		var shape: TriangleMesh = entry[0]
		var xform: Transform3D = entry[1]
		var into: Transform3D = entry[2]
		var hit: Dictionary = shape.intersect_ray(into * from, (into.basis * Vector3.BACK).normalized())
		if not hit.is_empty():
			best = minf(best, (xform * (hit["position"] as Vector3)).z)
	return best

static func bark_shapes(icon: PortalIcon) -> Array[Array]:
	var shapes: Array[Array] = []
	for piece: MeshInstance3D in icon.pieces:
		if Placement.is_foot(piece) or piece.mesh == null:
			continue
		var shape: TriangleMesh = GpuReadback.triangles(piece.mesh)
		if shape != null:
			shapes.append([shape, piece.transform, piece.transform.affine_inverse()])
	return shapes

static func spans(marks: PackedFloat32Array, cell: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([marks[0]])
	for i: int in range(1, marks.size()):
		var steps: int = maxi(1, ceili((marks[i] - marks[i - 1]) / cell))
		for step: int in range(1, steps + 1):
			out.append(lerpf(marks[i - 1], marks[i], step / float(steps)))
	return out

static func bark_depths(shapes: Array[Array], xs: PackedFloat32Array, ys: PackedFloat32Array, start_z: float,
		recede: float) -> Array[PackedFloat32Array]:
	var columns: Array[PackedFloat32Array] = []
	for x: float in xs:
		var column := PackedFloat32Array()
		column.resize(ys.size())
		var above: float = INF
		for i: int in range(ys.size() - 1, -1, -1):
			var z: float = front_hit_z(shapes, Vector3(x, ys[i], start_z))
			if is_finite(above):
				z = minf(z, above + recede * (ys[i + 1] - ys[i]))
			if not is_finite(z):
				return []
			column[i] = z
			above = z
		columns.append(column)
	return columns

static func stand_deck_doorway(icon: PortalIcon, front: Dictionary, look: Dictionary) -> bool:
	if icon == null or icon.has_meta(HouseKitCrown.DOOR_FOOT_META):
		return false
	var rise: float = rise_of(front)
	var scale_y: float = maxf(icon.transform.basis.y.length(), 0.001)
	var box: AABB = ModelFooting.bounds(icon)
	var tall: float = box.size.y * scale_y
	if box.size == Vector3.ZERO or not needs_deck_doorway(str(icon.get_meta("model", "")), tall, rise):
		return false
	var unit: float = 1.0 / scale_y
	var half: float = DECK_DOOR_WIDTH * 0.5 * unit
	var post: float = DECK_DOOR_POST * unit
	var deck_y: float = box.position.y - rise * unit
	var lintel_y: float = deck_y + minf(DECK_DOOR_HEIGHT, tall + rise - DECK_DOOR_HEADROOM - DECK_DOOR_POST) * unit
	if lintel_y <= deck_y:
		return false
	var cx: float = box.get_center().x
	var xs: PackedFloat32Array = spans(PackedFloat32Array([cx - half - post, cx - half, cx + half, cx + half + post]), DECK_DOOR_CELL * unit)
	var ys: PackedFloat32Array = spans(PackedFloat32Array([deck_y, lintel_y, lintel_y + post]), DECK_DOOR_CELL * unit)
	var depths: Array[PackedFloat32Array] = bark_depths(bark_shapes(icon), xs, ys, box.position.z - 1.0, DECK_DOOR_RECEDE)
	if depths.is_empty():
		return false
	var timber := SurfaceTool.new()
	var dark := SurfaceTool.new()
	timber.begin(Mesh.PRIMITIVE_TRIANGLES)
	dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(xs.size() - 1):
		for j: int in range(ys.size() - 1):
			var middle := Vector2((xs[i] + xs[i + 1]) * 0.5, (ys[j] + ys[j + 1]) * 0.5)
			var open: bool = absf(middle.x - cx) < half and middle.y < lintel_y
			var tool: SurfaceTool = dark if open else timber
			var lift: float = (DECK_DOOR_DARK_LIFT if open else DECK_DOOR_POST_LIFT) * unit
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]:
				var at := Vector3(xs[i + corner.x], ys[j + corner.y], depths[i + corner.x][j + corner.y] - lift)
				tool.set_uv(Vector2((cx + half - at.x) / (half * 2.0), (lintel_y - at.y) / (lintel_y - deck_y)))
				tool.add_vertex(at)
	timber.generate_normals()
	dark.generate_normals()
	var bark: Color = (look.get("tint", Palette.COUNTRY) as Color) * PortalIcon.BARK
	icon.add_piece(GpuReadback.made(timber), Transform3D.IDENTITY, PortalIcon.plain_material(WayPalette.WOOD), DECK_DOOR_NAME)
	icon.add_piece(GpuReadback.made(dark), Transform3D.IDENTITY, OpeningDark.flat(bark), DECK_DOOR_DARK_NAME)
	icon.refresh_extent()
	return true

static func door_of(icon: Node3D, box: AABB) -> Array[Vector3]:
	var lift: float = way_lift(icon)
	if icon.has_meta(HouseKitCrown.DOOR_FOOT_META) and icon.has_meta(HouseKitCrown.DOOR_SIDE_META):
		var foot: Vector3 = icon.get_meta(HouseKitCrown.DOOR_FOOT_META)
		return [foot + Vector3.UP * lift, RectIndex.side_normal(Grid.SIDES.find(str(icon.get_meta(HouseKitCrown.DOOR_SIDE_META))))]
	return [Vector3(box.get_center().x, box.position.y + lift, box.position.z), Vector3.FORWARD]

static func rise_of(front: Dictionary) -> float:
	return float(front.get("rise", 0.0))

## The side's middle (at the room's floor) and its outward normal, in the window's frame, `along` units along it (east along a north or
## south side, north along an east or west one).
static func side_line(layout: MapLayout, room: String, dir: String, along: float, origin: Vector3i) -> Array:
	var placed: Transform3D = RectIndex.room_transform(layout, room, MapLayout.WORLD, origin)
	var half := Vector2(placed.basis.x.length(), placed.basis.z.length()) * Grid.SIZE * 0.5
	var normal := Vector3.ZERO
	var tangent := Vector3.ZERO
	var reach: float = 0.0
	match dir:
		"east":
			normal = Vector3.RIGHT
			tangent = Vector3.FORWARD
			reach = half.x
		"west":
			normal = Vector3.LEFT
			tangent = Vector3.FORWARD
			reach = half.x
		"north":
			normal = Vector3.FORWARD
			tangent = Vector3.RIGHT
			reach = half.y
		_:
			normal = Vector3.BACK
			tangent = Vector3.RIGHT
			reach = half.y
	return [placed.origin + normal * reach + tangent * along, normal]

## Stands the icon of `root` (already built from shown_of()) with its model's front on the side line, facing the room, its foot at the
## The meta of a front's model the bake stood over the water (its row's `on_water`, bake/planes/building_fronts.py mark_on_water(): a house whose
## words name a boathouse, a mill or a pier house; FIX.785): it rests on the water's surface, which is its doorstep room's floor.
const ON_WATER: String = "on_water"

static func stand(root: LocalSpaceRoot, front: Dictionary, origin: Vector3i) -> bool:
	var layout: MapLayout = root.catalogue.layout
	var room: String = root.outside_room()
	if root.icon == null or room.is_empty() or not root.catalogue.room_table.has(room) or layout.frame_of(room) != MapLayout.WORLD:
		return false
	var direction := TypedRead.text(root.entry, "dir")
	var placed: Transform3D
	if root.icon.has_meta(HouseKitCrown.DOOR_FOOT_META):
		var face := HouseDoor.entry_face(root.catalogue, room, direction)
		if face.is_empty():
			return false
		var outside := RectIndex.room_transform(layout, room, MapLayout.WORLD, origin)
		var foot: Vector3 = root.icon.get_meta(HouseKitCrown.DOOR_FOOT_META)
		var side: String = root.icon.get_meta(HouseKitCrown.DOOR_SIDE_META)
		placed = HouseDoor.on_threshold(outside, face, foot, side).translated(Vector3.UP * rise_of(front))
	elif front.is_empty():
		return false
	else:
		var line := side_line(layout, room, direction, float(front.get("along", 0.0)), origin)
		placed = placed_of(ModelFooting.bounds(root.icon), (line[0] as Vector3) + Vector3.UP * rise_of(front), line[1], front)
	root.icon.transform = root.transform.affine_inverse() * placed
	root.icon.set_meta(META, front)
	keep_opening(root, room, direction, RectIndex.room_transform(layout, room, MapLayout.WORLD, origin).affine_inverse() * placed)
	if bool(front.get("on_water", false)):
		root.icon.set_meta(ON_WATER, true)     # FIX.785: a boathouse, a mill, a pier house stands over the water at its doorway (the bake's row)
	return true

static func keep_opening(root: LocalSpaceRoot, room: String, direction: String, in_room: Transform3D) -> void:
	var side: int = MapLayout.HORIZONTAL.find(direction)
	var icon: PortalIcon = root.icon
	var door: Vector3 = door_of(icon, ModelFooting.bounds(icon))[0]
	if icon.has_meta("mouth_front"):
		door = Vector3(float(icon.get_meta(CaveMouth.MIDDLE, 0.0)), 0.0, float(icon.get_meta("mouth_front")))
	door = in_room * door
	var normal: Vector3 = RectIndex.side_normal(side)
	var face: float = door.dot(normal)
	var along: Vector3 = door - normal * face
	along.y = 0.0
	if along.length() <= OPENING_IN_PLACE and face >= RoomOccupants.ENTRY_RADIUS:
		return
	root.set_meta(ModelFooting.DRAWN_OPENING, {"room": room, "side": side, "at": along + normal * minf(face, RoomOccupants.ENTRY_RADIUS)})

## Where a model whose bounds are `box` (its own frame, its door toward -Z) stands for the bake's row `front` on the side line through `point`
## (the room's floor) with the outward normal `normal`, in the frame of both. Pure.
static func placed_of(box: AABB, point: Vector3, normal: Vector3, front: Dictionary) -> Transform3D:
	# `inside`: the bake found no seat beyond the line (the land falls away, or it is another's): the model on the room's floor, its BACK
	# `back` short of the line, its door to the room, never on a spike of rock (FIX.539 squeeze-in: the row is a third of the room deep at
	# most; the cabin of 117032 stood its front at the row's depth and its back 1.5 short of the line, a gap of grass behind it)
	# `gap`: the bake stood the front that far past the line, where the line itself is water (a door off a bridge: 118836 E)
	var inside: bool = bool(front.get("inside", false))
	# The model is drawn no larger than the bake's row (width across, depth deep): a hut or a chapel built larger than its fit is scaled down to
	# it, so the land the bake laid or levelled under the row is the land under the model (the cabin 8228 E hung 1.1 past its line). Inside
	# its room it fills the row (a hut built at its least size stood a third short of the strip the bake cleared for it).
	var fit: float = minf(float(front["width"]) / maxf(box.size.x, 0.001), float(front["depth"]) / maxf(box.size.z, 0.001))
	var shrink: float = fit if inside else minf(1.0, fit)
	# The model's door faces its frame's -Z (PortalIcon.place_model()): -Z to the room, +Z beyond the line.
	var turn := Basis(Vector3.UP, atan2(normal.x, normal.z)).scaled(Vector3.ONE * shrink)
	var at: Vector3 = point - normal * float(front.get("back", 0.0)) if inside else point + normal * float(front.get("gap", 0.0))
	var anchor := Vector3(box.get_center().x, box.position.y, box.end.z if inside else box.position.z)
	return Transform3D(turn, at - turn * anchor)

## hobbit-hole set into its hill keeps its own seat and size (SmialModel; ModelFooting: SINK); a cosy home on its square takes the bake's
## row like any house (FIX.539: 101718 S stood at the layout's footprint, larger, a tree of the room through it).
## A room drawn smaller than its cell (a member of a miniature, MapLayout.scale_of() under 1) takes no row: the bake measures a row in the
## world's units against a whole cell, and on a room drawn at 0.2 its 4-unit row filled the room (Cosy Smial at 117736 S stood into the
## hamlet's north house and on the player's spot, FIX.614); the space stands on its own footprint at its frame's scale instead.
## A row with no ground (KeptClear.front_no_ground()) stands nothing: true, no icon; nor a door of one house whose model stands at another
## front (`with`, ADR 0163).
static func stand_front(root: LocalSpaceRoot, shown: Dictionary, origin: Vector3i, ground_too: bool) -> bool:
	var scaled: bool = root.catalogue.layout.scale_of(root.outside_room()) < 0.999 if not root.outside_room().is_empty() else false
	var front: Dictionary = {} if shown.has("stairwell") or scaled else of(root.catalogue, root.entry)
	if front.is_empty():
		return not shown.has("stairwell") and HouseKitCrown.has_space(str(root.space)) and stand_built(root, shown, front, origin)
	if not KeptClear.front_no_ground(front).is_empty():
		return true
	# a second door of one house (ADR 0163: "One house, both doors"): the bake stood the house's one model at its other front (`with`)
	if front.has("with"):
		return true
	if str(front.get("piece", "")) == CITY:
		root.add_icon(shown)
		if ground_too:
			root.build_ground()
		ModelFooting.seat(root, origin, root.look())
		return true
	return stand_built(root, shown_of(shown, front), front, origin)

static func stand_built(root: LocalSpaceRoot, shown: Dictionary, front: Dictionary, origin: Vector3i) -> bool:
	root.add_icon(shown)
	if not root.icon.earthen and stand(root, front, origin):
		ModelFooting.seat(root, origin, root.look())
		if not WayRecords.side_concealed(root.catalogue, root.outside_room(), TypedRead.text(root.entry, "dir")):
			stand_deck_doorway(root.icon, front, root.look())
		hang_leaves(root, root.icon)
		return true
	root.remove_child(root.icon)
	root.icon.free()
	root.icon = null
	return false

static func hang_leaves(root: LocalSpaceRoot, model: PortalIcon) -> int:
	return HouseDoor.adopt(root.catalogue, model, TypedRead.text(root.entry, "room"), TypedRead.text(root.entry, "dir"), model.drop_piece)

## Whether the way in `root` draws is a gate of the land's own course (the bake's piece BakedEdges.PIECE_COURSE, FIX.569: a place drawn as a
## gate only by the field gate it is entered through): no gate model stands there, the side's fence or hedge hangs the gate (SidePieces), the
## place's hut behind it (course_shown()).
static func in_course(root: LocalSpaceRoot) -> bool:
	if root.catalogue == null:
		return false
	var way: Dictionary = EntranceModels.way_of(root.catalogue, root.record, root.entry)
	var portal: Dictionary = BakedEdges.portal_on(root.catalogue, str(way.get("room", "")), str(way.get("dir", "")), str(root.record.get("id", "")))
	return str(portal.get("piece", "")) == BakedEdges.PIECE_COURSE

## Whether the way in `root` draws is drawn by its side (BakedEdges.PIECE_SIDE: its model would be an arch standing alone, ADR 0427):
## no model stands at it, the side's course, or the open path or ford, shows the way.
static func side_drawn(root: LocalSpaceRoot) -> bool:
	if root.catalogue == null:
		return false
	var way: Dictionary = EntranceModels.way_of(root.catalogue, root.record, root.entry)
	var portal: Dictionary = BakedEdges.portal_on(root.catalogue, str(way.get("room", "")), str(way.get("dir", "")), str(root.record.get("id", "")))
	return str(portal.get("piece", "")) == BakedEdges.PIECE_SIDE

## The record a course gate's place is drawn from (in_course(), FIX.569; the user, 2026-11-27, at Birch Gate 10332: "no gate at all, no model for
## the village"): its own small building, the hut of the bake's row (bake/planes/building_fronts.py COURSE_GAP past the line, behind the course and its
## gate), never the gate model its record's icon names. Where the bake laid no row nothing stands (stand_front() false, no icon).
## A model the place's line names (PortalIcon.named_model(): a hand's or the census's) stands as that building: a rule never drops it
## (the user, 2026-12-02: "We should never drop hand crafted models, unless hand-dropped"; FIX.851: Dunland_Round_House at 18170 E).
static func course_shown(shown: Dictionary) -> Dictionary:
	var out: Dictionary = shown.duplicate()
	out["icon"] = "hut"
	if PortalIcon.named_model(shown).is_empty():
		out.erase("model")
	return out

## The kinds of front way (the bake's row `piece`, bake/planes/building_fronts.py PIECES) that are a building on the distance dial's STRUCTURE
## class (FEAT.297): a house, a hut, a chapel. A tower, a dark tower and a gate keep their size, as do a town's miniature and a door in rock.
const STRUCTURES: Array[String] = ["house", "hut", "chapel"]
## The icon's meta of a building on the dial: [its transform as stood, its door's foot in its own frame (the point it is sized about),
## the factor last drawn, its box in its own frame]; laid by mark_structure(), drawn by size_structure().
const STRUCTURE_META: StringName = &"dial_structure"

## The dial class (DistanceDial) of the model at a way in: STRUCTURE for a building seen from outside -- the bake's row of one of
## STRUCTURES (`piece`), or a house model on its pad (`house_model`, FEAT.271) -- unless it is cut into the land (`earthen`: a hobbit
## hole keeps its seat and size) or stands in a room drawn smaller than its cell (`scaled`: a miniature's member keeps its frame's
## scale); OFF for everything else. The one rule; mark_structure() and the tests read it. Pure.
static func dial_class(piece: String, house_model: bool, earthen: bool, scaled: bool) -> int:
	if earthen or scaled:
		return DistanceDial.OFF
	return DistanceDial.STRUCTURE if house_model or piece in STRUCTURES else DistanceDial.OFF

## dial_class() of `root`'s model as built (the bake's row of its way, its space, its icon).
static func dial_class_of(root: LocalSpaceRoot) -> int:
	if root.icon == null or root.catalogue == null:
		return DistanceDial.OFF
	var outside: String = root.outside_room()
	var scaled: bool = not outside.is_empty() and root.catalogue.layout.scale_of(outside) < 0.999
	var front: Dictionary = of(root.catalogue, root.entry)
	return dial_class(str(front.get("piece", "")), SpaceRead.house_model(root.catalogue.layout, root.space), root.icon.earthen, scaled)

static func mark_structure(root: LocalSpaceRoot) -> void:
	if root.icon == null:
		return
	root.icon.remove_meta(STRUCTURE_META)
	LabelKinds.held_changed()
	if dial_class_of(root) != DistanceDial.STRUCTURE:
		return
	var box: AABB = ModelFooting.bounds(root.icon)
	if box.size == Vector3.ZERO:
		return
	root.icon.set_meta(STRUCTURE_META, [root.icon.transform, door_of(root.icon, box)[0], 1.0, box])

## The t a building is drawn at (FEAT.297, ADR 0215), its near box `near` (the world's frame), the figure at `focus`, t_zoom `zoom`:
## the dial's t at the box's nearest point on the ground to the figure, as a tree's. No hold: the figure in a room touching the plot
## is within the dial's near reach, so the house is near in the play view, and zoomed out it shrinks with the trees around it. Pure.
static func structure_t(dial: Dictionary, near: AABB, focus: Vector3, zoom: float) -> float:
	var nearest := Vector3(clampf(focus.x, near.position.x, near.end.x), focus.y, clampf(focus.z, near.position.z, near.end.z))
	return DistanceDial.t_at(dial, nearest, focus, zoom)

## The near box of a building marked `mark` (mark_structure()) in the world's frame, its icon's parent at `parent`. Pure.
static func near_box(mark: Array, parent: Transform3D) -> AABB:
	return (parent * (mark[0] as Transform3D)) * (mark[3] as AABB)

## Where the model marked `mark` (mark_structure()) stands at `factor` of its near size: its transform as stood, sized about its door's
## foot, so the door stays where it was and the building gets no taller nor wider than near (factor at most 1, DistanceDial.structure_at()).
## Pure.
static func sized(mark: Array, factor: float) -> Transform3D:
	var stood: Transform3D = mark[0]
	var door: Vector3 = mark[1]
	return stood * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * factor), door - door * factor)

## Draws `icon` (marked by mark_structure()) at `factor` of its near size. Where something stood the icon again since the last draw
## (its transform is no longer the one drawn), that is its new near transform.
static func size_structure(icon: Node3D, factor: float) -> void:
	var mark: Array = icon.get_meta(STRUCTURE_META)
	if not icon.transform.is_equal_approx(sized(mark, float(mark[2]))):
		mark[0] = icon.transform
		mark[2] = 1.0
	if is_equal_approx(factor, float(mark[2])):
		return
	mark[2] = factor
	icon.transform = sized(mark, factor)

## Draws every building of `roots` (LocalSpaceRoots) on the dial at its size now (DistanceDial.structure_at() at structure_t()), the figure
## at `focus`, t_zoom `zoom`. DialFollow, each frame.
static func hold_structures(roots: Array, dial: Dictionary, focus: Vector3, zoom: float) -> void:
	for held: Variant in roots:
		if not is_instance_valid(held):
			continue
		var root := held as LocalSpaceRoot
		if root == null or root.icon == null or not root.icon.has_meta(STRUCTURE_META) or not root.icon.is_inside_tree():
			continue
		var near: AABB = near_box(root.icon.get_meta(STRUCTURE_META), root.icon.get_parent_node_3d().global_transform)
		size_structure(root.icon, DistanceDial.structure_at(dial, structure_t(dial, near, focus, zoom)))
