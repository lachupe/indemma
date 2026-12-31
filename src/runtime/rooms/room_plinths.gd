class_name RoomPlinths
extends RefCounted
## The slab under an open room that stands on a building, moved out of MapRoomView (the architecture plan's phase 3).
## (The plinth a built room stood on over the land below it went with the second solver, height-field step 2b: the world's
## ground is the grid's band or cliff, GroundHeight.) Each function takes the room it builds in as `view`.

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const TERRACE_TOP: float = -0.02
const HOLE_CLEAR: float = 0.02

static func terrace_gap(catalogue: MapCatalogue, id: String, under: Array[String] = []) -> float:
	var layout: MapLayout = catalogue.layout
	if layout == null:
		return 0.0
	if BakedRooms.flag(catalogue, id, "encloses"):
		return storey_slot(catalogue, id, under)
	var frame: StringName = layout.space_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var rect: Rect2 = layout.rect_in(id, frame)
	var height: float = cell.z * Grid.LEVEL_HEIGHT + layout.ground.room_floor(id)
	var candidates: Array[String] = layout.taken_by(rect, frame, cell.z - 1)
	candidates.append_array(layout.taken_by(rect, frame, cell.z, [id]))
	if candidates.is_empty() and BakedRooms.flag(catalogue, id, "wall_top"):
		var lower := TypedRead.text(WayRecords.of(catalogue).anchor_of(id, "down"), "column")
		if not lower.is_empty() and layout.frame_of(lower) == frame and layout.storey_of(lower) == cell.z - 2 and BakedRooms.flag(catalogue, lower, "encloses"):
			var depth := height - SpaceRead.floor_in_frame(layout, lower, frame) - storey_walls(catalogue, lower)
			if depth + TERRACE_TOP > 0.01:
				under.append(lower)
				return depth
	var earth: bool = BakedRooms.flag(catalogue, id, "earth_wall_top")
	if earth:
		candidates = candidates.filter(func(other: String) -> bool: return not reaches_over(layout, id, other, frame))
		if buries_drawn(catalogue, layout, id):
			return 0.0
	var ground: float = -INF
	for other: String in candidates:
		var below: float = layout.cell_of(other).z * Grid.LEVEL_HEIGHT + layout.ground.room_floor(other)
		if below >= height - 0.01:
			continue
		if not BakedRooms.flag(catalogue, other, "encloses"):
			if catalogue.drawn(other):
				ground = maxf(ground, below)
			continue
		var gap: float = height - below - MapRoof.wall_height()
		if gap + TERRACE_TOP <= 0.01:
			continue
		under.append(other)
		return minf(gap, Grid.LEVEL_HEIGHT)
	if ground > -INF and height - ground + TERRACE_TOP > 0.01 and BakedRooms.flag(catalogue, id, "wall_top"):
		under.append(id)
		return minf(height - ground, Grid.LEVEL_HEIGHT)
	if ground == -INF and height + TERRACE_TOP > 0.01 and earth:
		under.append(id)
		return minf(height, Grid.LEVEL_HEIGHT)
	return 0.0

static func storey_slot(catalogue: MapCatalogue, id: String, under: Array[String]) -> float:
	if not walled_storey(catalogue, id):
		return 0.0
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var height: float = SpaceRead.floor_in_frame(layout, id, frame)
	var candidates: Array[String] = layout.taken_by(layout.rect_of(id), frame, layout.storey_of(id) - 1)
	candidates.append_array(layout.taken_by(layout.rect_of(id), frame, layout.storey_of(id), [id]))
	var slot: float = Grid.LEVEL_HEIGHT
	var below: String = ""
	for other: String in candidates:
		var walled := walled_storey(catalogue, other)
		if not walled and gallery_at(catalogue, id, other).is_empty():
			continue
		var top := SpaceRead.floor_in_frame(layout, other, frame) + (storey_walls(catalogue, other) if walled else MapRoof.wall_height())
		if height - top + TERRACE_TOP > 0.01 and height - top < slot:
			slot = height - top
			below = other
	if below.is_empty():
		return 0.0
	under.append(below)
	return slot

static func frame_gallery(frame: StringName) -> Dictionary:
	var places := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MapRoof.ELVEN_LOOKS_PATH)), "places")
	return TypedRead.dict(TypedRead.dict(places, str(frame)), "gallery")

const BANK_SLAB_DEPTH := 0.42

static func bank_gallery(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	var frame := catalogue.layout.frame_of(view.id)
	if frame == MapLayout.WORLD or view.terrain != "CITY" or not view.vertical_exits.is_empty():
		return false
	var gallery := frame_gallery(frame)
	if not TypedRead.arr(gallery, "bank_bays").has(OverlayKeys.stable_key(catalogue, view.id)):
		return false
	var slab := terrace_slab(BANK_SLAB_DEPTH, GALLERY_IVORY)
	var box := slab.mesh as BoxMesh
	box.size = Vector3(Grid.SIZE, box.size.y, Grid.SIZE)
	slab.material_override = HouseKitCrown.shared_crown_material("white_stone", "f6f1df")
	RoomGroundFrame.ground_node(view).add_child(slab)
	build_gallery(view, catalogue, "", gallery, BANK_SLAB_DEPTH, box.size)
	return true

static func gallery_at(catalogue: MapCatalogue, upper: String, court: String, stair: bool = false) -> Dictionary:
	var layout := catalogue.layout
	var frame := layout.frame_of(upper)
	if frame == MapLayout.WORLD or layout.storey_of(upper) != layout.storey_of(court) + 1 or BakedRooms.sky(catalogue, court) != BakedRooms.OPEN:
		return {}
	var gallery := frame_gallery(frame)
	if TypedRead.text(gallery, "kit").is_empty():
		return {}
	var key := OverlayKeys.stable_key(catalogue, court)
	if stair:
		return gallery if TypedRead.arr(gallery, "stair_bays").has(key) and layout.rect_of(upper).encloses(layout.rect_of(court)) else {}
	if TypedRead.arr(gallery, "courts").has(key) and layout.rect_of(court).encloses(layout.rect_of(upper)):
		return gallery
	return {}

static func walled_storey(catalogue: MapCatalogue, id: String) -> bool:
	return BakedRooms.flag(catalogue, id, "encloses") and BakedRooms.flag(catalogue, id, "built") and BakedRooms.sky(catalogue, id) == BakedRooms.ROOFED

static func storey_walls(catalogue: MapCatalogue, id: String) -> float:
	var socket: Vector2 = BuildingIndex.resolved(catalogue, "sockets").get(id, Vector2.ZERO)
	return socket.y if socket.y > 0.0 else MapRoof.wall_height() * catalogue.layout.scale_of(id)

static func build_terrace(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if view.surfaced:
		return
	if view.terrain == "CITY" and view.sky == BakedRooms.ROOFED and view.vertical_exits.is_empty():
		var layout := catalogue.layout
		var space := layout.frame_of(view.id)
		if space != MapLayout.WORLD:
			var land := FrameLandFile.of(catalogue)
			var centre := layout.rect_of(view.id).get_center()
			var water := land.body_at(space, centre)
			if not water.is_empty() and int(water["storey"]) + 1 == layout.storey_of(view.id):
				var floor_y := SpaceRead.floor_in_frame(layout, view.id, space)
				if floor_y - float(water["level"]) > 2.8:
					RoomGroundFrame.ground_node(view).add_child(river_piers(floor_y - land.bed_at(space, centre)))
					return
	var under: Array[String] = []
	var gap: float = terrace_gap(catalogue, view.id, under)
	if gap <= 0.0:
		if not bank_gallery(view, catalogue):
			build_shelf(view, catalogue)
		return
	var slab: MeshInstance3D
	if under[0] == view.id and BakedRooms.flag(catalogue, view.id, "earth_wall_top"):
		slab = terrace_slab(gap, EARTH_WALL_TINT, Palette.DETAIL_NONE)
		fit_slab(slab, catalogue.layout, view.id, earth_slab_rect(catalogue.layout, view.id))
	else:
		var colours: Array = Palette.for_room(overlay.resolve(catalogue, under[0]))
		slab = terrace_slab(gap, (colours[0] as Color).lerp(Color.WHITE, 0.35))
	var gallery := gallery_at(catalogue, view.id, under[0])
	if not gallery.is_empty():
		var box := slab.mesh as BoxMesh
		box.size = Vector3(Grid.SIZE, box.size.y, Grid.SIZE)
		build_gallery(view, catalogue, under[0], gallery, gap, box.size)
	if "down" in view.vertical_exits:
		var hole := RoomExits.stair_hole(view)
		open_over(slab, hole)
		var down := TypedRead.dict(view.anchors, "exit:down")
		var lower := TypedRead.text(down, "column")
		if hole.has_area() and not lower.is_empty() and catalogue.layout.frame_of(lower) == catalogue.layout.frame_of(view.id):
			var supports := gallery_at(catalogue, view.id, lower, true)
			if not supports.is_empty():
				slab.material_override = HouseKitCrown.shared_crown_material("white_stone", "f6f1df")
				build_gallery(view, catalogue, lower, supports, gap, slab.mesh.get_aabb().size, WayShape.stairwell_rect("down", down))
	RoomGroundFrame.ground_node(view).add_child(slab)

static func shelf_path(view: MapRoomView, catalogue: MapCatalogue) -> String:
	if view.terrain != "ROAD" or view.sky != BakedRooms.OPEN or view.aloft or view.bridge or "down" not in view.vertical_exits:
		return ""
	var down := TypedRead.dict(view.anchors, "exit:down")
	var kind := TypedRead.text(down, "way")
	if kind not in ["winding", "stairs", "slope", "climb"] or TypedRead.text(down, "way_material") != "stone" or not WayShape.drawn_room_end(down):
		return ""
	var lower := TypedRead.text(down, "column")
	if lower.is_empty() and kind == "climb":
		var targets := catalogue.known_targets(view.id, "down")
		if targets.size() == 1:
			lower = targets[0]
	var layout := catalogue.layout
	var frame := layout.frame_of(view.id)
	if frame == MapLayout.WORLD or not TypedRead.dict(layout.space(frame), "entry").has("hillside"):
		return ""
	if not catalogue.drawn(lower) or layout.frame_of(lower) != frame or layout.storey_of(view.id) != layout.storey_of(lower) + 1:
		return ""
	if BakedRooms.sky(catalogue, lower) != BakedRooms.OPEN or BakedRooms.word(catalogue, lower, "floor_terrain") != "ROAD":
		return ""
	if BakedRooms.flag(catalogue, lower, "bridge") or reaches_over(layout, view.id, lower, frame):
		return ""
	return lower

static func build_shelf(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var lower := shelf_path(view, catalogue)
	if lower.is_empty():
		return
	var layout := catalogue.layout
	var frame := layout.frame_of(view.id)
	var low := SpaceRead.floor_in_frame(layout, lower, frame)
	var rise := SpaceRead.floor_in_frame(layout, view.id, frame) - low
	var hole := RoomExits.stair_hole(view)
	if rise < LedgeShelf.HEAD_ROOM + 1.0 or not hole.has_area():
		return
	var banks: Array[Vector2] = []
	var wing := Rect2()
	if layout.rect_of(lower).encloses(layout.rect_of(view.id)):
		var bank := shelf_bank(catalogue, view.id, lower, low)
		if bank == Vector2.ZERO:
			return
		banks.append(bank)
		if TypedRead.text(TypedRead.dict(view.anchors, "exit:down"), "way") == "slope":
			for side: int in Grid.SIDES.size():
				var step := Grid.OFFSETS[side]
				var out := Vector2(step.x, -step.y)
				if out != bank and catalogue.known_targets(lower, Grid.SIDES[side]).is_empty():
					banks.append(out)
	else:
		wing = shelf_wing(catalogue, view.id, lower, low + rise)
		if not wing.has_area():
			return
	var shelf := MeshInstance3D.new()
	shelf.name = "RockShelf"
	shelf.mesh = shelf_mesh(hole, banks, rise, wing)
	shelf.material_override = WayMaterial.plain(view.kit_tint, WayMaterial.ROCK)
	RoomGroundFrame.ground_node(view).add_child(shelf)

static func shelf_wing(catalogue: MapCatalogue, upper: String, lower: String, top: float) -> Rect2:
	var layout := catalogue.layout
	var frame := layout.frame_of(upper)
	var land := FrameLandFile.of(catalogue)
	var rect := layout.rect_of(upper)
	for wing: Rect2 in RectCut.less(rect, layout.rect_of(lower)):
		if wing.get_area() >= REACH_SHARE * rect.get_area() and land.bed_at(frame, wing.get_center()) >= top - LedgeShelf.THIN:
			var offset := (wing.get_center() - rect.get_center()) / rect.size * Grid.SIZE
			var size := wing.size / rect.size * Grid.SIZE
			return Rect2(Vector2(offset.x, -offset.y) - size * 0.5, size)
	return Rect2()

static func shelf_bank(catalogue: MapCatalogue, upper: String, lower: String, low: float) -> Vector2:
	var frame := catalogue.layout.frame_of(upper)
	var rect := catalogue.layout.rect_of(upper)
	var land := FrameLandFile.of(catalogue)
	var highest := low + LedgeShelf.THIN
	var bank := Vector2.ZERO
	for reach: float in [3.0, 7.0]:
		for side: int in Grid.SIDES.size():
			if not catalogue.known_targets(lower, Grid.SIDES[side]).is_empty():
				continue
			var step := Grid.OFFSETS[side]
			var out := Vector2(step.x, step.y)
			var sample := rect.get_center() + out * (rect.size * 0.5 + Vector2.ONE * (reach / Grid.SIZE))
			var height := land.bed_at(frame, sample)
			if height > highest:
				highest = height
				bank = Vector2(out.x, -out.y)
		if bank != Vector2.ZERO:
			break
	return bank

static func shelf_axis(low: float, high: float, wing_low: float, wing_high: float) -> Array[float]:
	var half := Grid.SIZE * 0.5
	var cuts: Array[float] = [-half, half]
	for edge: float in [low, high, wing_low, wing_high]:
		if edge > -half and edge < half and not cuts.has(edge):
			cuts.append(edge)
	for i: int in range(1, 10):
		var at := Grid.SIZE * i / 10.0 - half
		if absf(at - low) > 0.35 and absf(at - high) > 0.35 and not cuts.has(at):
			cuts.append(at)
	cuts.sort()
	return cuts

static func shelf_depth(spot: Vector2, hole: Rect2, banks: Array[Vector2], rise: float, wing: Rect2, noise: float) -> float:
	var half := Grid.SIZE * 0.5
	var depth := 0.24 + 0.36 * noise + 0.26 * GroundWayBuilder.smooth(spot.x + spot.y, 32.0)
	var root := 0.0
	for bank: Vector2 in banks:
		var reach := half - bank.dot(spot)
		var taper := 2.4 + noise * 0.5
		if banks.size() > 1:
			taper += 1.8
			reach -= 1.2 + noise * 0.6
		root = maxf(root, 1.0 - smoothstep(0.0, taper, reach))
	if wing.has_area():
		var inset := wing.size * 0.5 - (spot - wing.get_center()).abs()
		var contact := minf(inset.x, inset.y)
		var rim := half - (absf(spot.x) if wing.size.x < wing.size.y else absf(spot.y))
		var vault := 1.0 - smoothstep(0.0, 3.0 + noise, minf(rim, -contact))
		depth = lerpf(depth, maxf(depth, rise - LedgeShelf.HEAD_ROOM - 0.8 - noise * 0.3), vault)
		root = smoothstep(0.0, 1.6, contact)
	var from_stair := (spot - hole.get_center()).abs() - hole.size * 0.5
	root *= smoothstep(1.0, 1.3 if banks.size() > 1 else 3.0, maxf(from_stair.x, from_stair.y))
	return lerpf(depth, rise + 0.25, root)

static func shelf_mesh(hole: Rect2, banks: Array[Vector2], rise: float, wing := Rect2()) -> ArrayMesh:
	var half := Grid.SIZE * 0.5
	var xs := shelf_axis(hole.position.x, hole.end.x, wing.position.x, wing.end.x)
	var zs := shelf_axis(hole.position.y, hole.end.y, wing.position.y, wing.end.y)
	var tops := PackedVector3Array()
	var feet := PackedVector3Array()
	for z: float in zs:
		for x: float in xs:
			var spot := Vector2(x, z)
			var noise := GroundWayBuilder.hashed(x, z)
			var depth := shelf_depth(spot, hole, banks, rise, wing, noise)
			var edge := Vector2(x if absf(x) == half else 0.0, z if absf(z) == half else 0.0) / half
			if not hole.grow(0.01).has_point(spot):
				spot += edge * (0.08 + noise * 0.34)
			tops.append(Vector3(spot.x, TERRACE_TOP, spot.y))
			feet.append(Vector3(spot.x, -depth, spot.y))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stride := xs.size()
	for j: int in zs.size() - 1:
		for i: int in stride - 1:
			var centre := Vector2(xs[i] + xs[i + 1], zs[j] + zs[j + 1]) * 0.5
			if hole.has_point(centre):
				continue
			var a := j * stride + i
			var ring: Array[int] = [a, a + 1, a + stride + 1, a + stride]
			var shade := WayPalette.STONE.darkened(0.18 * GroundWayBuilder.hashed(i, j))
			RoomCeiling.quad(tool, tops[a], tops[a + 1], tops[a + stride + 1], tops[a + stride], Vector3.UP, shade, Vector2.ZERO)
			RoomCeiling.quad(tool, feet[a], feet[a + 1], feet[a + stride + 1], feet[a + stride], Vector3.DOWN, shade, Vector2.ZERO)
			for k: int in ring.size():
				var p := ring[k]
				var q := ring[(k + 1) % ring.size()]
				var mid := Vector2(xs[p % stride] + xs[q % stride], zs[p / stride] + zs[q / stride]) * 0.5
				if absf(mid.x) == half or absf(mid.y) == half or hole.grow(0.001).has_point(mid):
					var normal := (tops[q] - tops[p]).cross(Vector3.UP)
					RoomCeiling.quad(tool, tops[p], tops[q], feet[q], feet[p], -normal, shade, Vector2.ZERO)
	return GpuReadback.commit(tool)

static func build_gallery(view: MapRoomView, catalogue: MapCatalogue, court: String, gallery: Dictionary, gap: float, size: Vector3, stair := Rect2()) -> void:
	var layout := catalogue.layout
	var frame := layout.frame_of(view.id)
	var bank := court.is_empty()
	var floor_y := SpaceRead.floor_in_frame(layout, view.id, frame)
	var rise := INF if bank else floor_y - SpaceRead.floor_in_frame(layout, court, frame)
	var above := layout.rect_of(view.id)
	var below := above if bank else layout.rect_of(court)
	var parts := CaveKit.pillar_parts(TypedRead.text(gallery, "kit"), OverlayKeys.stable_key(catalogue, view.id if bank else court))
	if parts.is_empty():
		return
	var holder := RoomGroundFrame.land_frame(view)
	var heads: Array[Vector3] = []
	var inset := below.size * 0.40
	var well := Rect2()
	var opening := Rect2()
	if stair.has_area() or bank:
		inset = below.size * 0.5 - Vector2.ONE * (GALLERY_SETBACK / Grid.SIZE)
	if stair.has_area():
		well = Rect2(stair.position * above.size, stair.size * above.size)
		var hole := RoomExits.stair_hole(view)
		opening = well.merge(Rect2(hole.position * above.size, hole.size * above.size))
	var feet: Array[Vector2] = []
	for east: float in [-inset.x, inset.x]:
		for north: float in [-inset.y, inset.y]:
			var foot := below.get_center() + Vector2(east, north)
			if above.has_point(foot):
				feet.append(foot)
	var corners := feet.size()
	if stair.has_area():
		for foot: Vector2 in stair_feet(catalogue, court, above, below):
			if not feet.has(foot):
				feet.append(foot)
	if bank:
		for sign_value: float in [-1.0, 1.0]:
			if below.size.x > 1.0:
				feet.append(below.get_center() + Vector2(0.0, sign_value * inset.y))
			if below.size.y > 1.0:
				feet.append(below.get_center() + Vector2(sign_value * inset.x, 0.0))
	for i: int in range(feet.size()):
		var drop := rise
		if bank:
			drop = floor_y - FrameLandFile.of(catalogue).bed_at(frame, feet[i])
			if not is_finite(drop) or drop <= gap:
				continue
			rise = minf(rise, drop)
		var offset := (feet[i] - above.get_center()) * Grid.SIZE
		var column := Node3D.new()
		column.name = "GalleryColumn" if i < corners else "GalleryPier"
		column.position = Vector3(offset.x, -drop, -offset.y)
		MapProps.stand_parts(column, view, parts, drop - gap)
		if i >= corners and opening.has_area():
			var base := column.transform * MapProps.extent_of(column)
			if opening.intersects(Rect2(Vector2(base.position.x, base.position.z), Vector2(base.size.x, base.size.z))):
				column.free()
				continue
		holder.add_child(column, true)
		heads.append(Vector3(offset.x, -gap, -offset.y))
	if heads.is_empty():
		return
	if bank:
		var span := above.size * Grid.SIZE
		dress_landing(holder, Rect2(-span * 0.5, span), span, gap, Rect2(), heads, span, rise - gap, -1)
	if stair.has_area():
		MapRoomView.gallery_daylight(holder, (below.get_center() - above.get_center()) * Grid.SIZE, below.size * Grid.SIZE, rise, gap, gallery)
		var centre := (below.get_center() - above.get_center()) * Vector2(1.0, -1.0) * Grid.SIZE
		var extent := below.size * Grid.SIZE
		var daylight := Grid.SIDES.find(TypedRead.text(gallery, "stair_daylight"))
		var bay := Rect2(centre - extent * 0.5, extent)
		dress_landing(holder, bay, above.size * Vector2(size.x, size.z), gap, opening, heads, above.size * Grid.SIZE, rise - gap, daylight)
	brace_gallery(holder, TypedRead.dict(gallery, "brace"), heads, above.size * Vector2(size.x, size.z), rise - gap, well)

const GALLERY_IVORY := Color("fff3d4")
const GALLERY_HONEY := Color("ebca86")
const GALLERY_PATINA := Color("537c77")

const GALLERY_SETBACK := 1.25
const ARCH_CHEEK := 0.39
const CROWN_OUTSET := 0.60

static func stair_feet(catalogue: MapCatalogue, court: String, above: Rect2, below: Rect2) -> Array[Vector2]:
	var layout := catalogue.layout
	var frame := layout.frame_of(court)
	var inset := GALLERY_SETBACK / Grid.SIZE
	var rim := above.grow(-inset)
	var feet: Array[Vector2] = []
	for room: String in layout.taken_by(below, frame, layout.storey_of(court) - 1):
		if gallery_at(catalogue, court, room, true).is_empty():
			continue
		var support := layout.rect_of(room).grow(-inset)
		for x: float in [support.position.x, support.end.x]:
			for y: float in [support.position.y, support.end.y]:
				var foot := Vector2(x, y)
				if not rim.grow(0.001).has_point(foot) or rim.grow(-0.001).has_point(foot):
					continue
				feet.append(foot)
	return feet

static func distant_gallery(catalogue: MapCatalogue, upper: String, lower: String, stair: bool) -> MeshInstance3D:
	var layout := catalogue.layout
	var frame := layout.frame_of(lower)
	var above := layout.rect_of(upper)
	var below := layout.rect_of(lower)
	var rise := SpaceRead.floor_in_frame(layout, upper, frame) - SpaceRead.floor_in_frame(layout, lower, frame)
	var gap := terrace_gap(catalogue, upper, [])
	if gap <= 0.0 or rise <= gap:
		return null
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_color(GALLERY_IVORY)
	surface.set_uv(Vector2.ZERO)
	var shift := (above.get_center() - below.get_center()) * Grid.SIZE
	var deck := Vector3(shift.x, rise - gap * 0.5, -shift.y)
	HouseKitCrown.append_box(surface, Vector3(above.size.x * Grid.SIZE, gap, above.size.y * Grid.SIZE), Transform3D(Basis.IDENTITY, deck))
	var span := below.size * Grid.SIZE
	var inset := span * 0.5 - Vector2.ONE * GALLERY_SETBACK if stair else span * 0.40
	var heads: Array[Vector3] = []
	for x: float in [-inset.x, inset.x]:
		for z: float in [-inset.y, inset.y]:
			heads.append(Vector3(x, rise - gap, z))
	if stair:
		for foot: Vector2 in stair_feet(catalogue, lower, above, below):
			var offset := (foot - below.get_center()) * Grid.SIZE
			var head := Vector3(offset.x, rise - gap, -offset.y)
			if not heads.has(head):
				heads.append(head)
	for head: Vector3 in heads:
		var centre := head - Vector3.UP * head.y * 0.5
		HouseKitCrown.append_box(surface, Vector3(0.64, head.y, 0.64), Transform3D(Basis.IDENTITY, centre))
		HouseKitCrown.append_box(surface, Vector3(1.13, 0.48, 1.13), Transform3D(Basis.IDENTITY, head - Vector3.UP * 0.24))
	if stair:
		var daylight := Grid.SIDES.find(TypedRead.text(frame_gallery(frame), "stair_daylight"))
		landing_arcade(surface, heads, span, rise - gap, Rect2(), daylight, true)
	var node := MeshInstance3D.new()
	node.mesh = GpuReadback.commit(surface)
	node.material_override = MaterialLibrary.standard(Color.WHITE, 0.82, MaterialLibrary.VERTEX_COLOURS)
	return node

static func landing_arcade(surface: SurfaceTool, heads: Array[Vector3], extent: Vector2, height: float, clear: Rect2, daylight: int, distant := false) -> void:
	var spring := minf(1.63, height - 2.5)
	if spring < 0.75:
		return
	for side: int in range(Grid.SIDES.size()):
		var normal := RectIndex.side_normal(side)
		var along := normal.cross(Vector3.UP)
		var edge := extent.dot(Vector2(normal.x, normal.z).abs()) * 0.5 - GALLERY_SETBACK
		var seats: Array[float] = []
		for head: Vector3 in heads:
			if is_equal_approx(head.dot(normal), edge):
				seats.append(head.dot(along))
		seats.sort()
		for i: int in range(1, seats.size()):
			var start := normal * edge + along * seats[i - 1]
			var finish := normal * edge + along * seats[i]
			var area := Rect2(Vector2(start.x, start.z), Vector2.ZERO).expand(Vector2(finish.x, finish.z))
			var outset := CROWN_OUTSET if side == daylight else 0.0
			if area.merge(Rect2(area.position + Vector2(normal.x, normal.z) * outset, area.size)).grow(ARCH_CHEEK).intersects(clear):
				continue
			var crown := 0.18 if side == daylight else 0.44
			if distant:
				var lift := Vector3.UP * height
				landing_arch(surface, start + lift, finish + lift, normal, spring, crown, outset, true)
			else:
				landing_arch(surface, start, finish, normal, spring, crown, outset)

static func landing_arch(surface: SurfaceTool, start: Vector3, finish: Vector3, normal: Vector3, spring: float, crown: float, outset: float, distant := false) -> void:
	var count := 8 if distant else 24
	var axis := (finish - start).normalized()
	var bed := normal * 0.28
	var cheek := normal * 0.34
	for foot: Vector3 in [start, finish]:
		var stem := foot + Vector3.DOWN * spring
		var face := -axis if foot == start else axis
		RoomCeiling.quad(surface, foot - cheek, foot + cheek, stem + bed, stem - bed, face, GALLERY_IVORY, Vector2.ZERO)
	var a := start
	var drop := spring
	for i: int in range(1, count + 1):
		var angle := PI * i / count
		var b := start.lerp(finish, (1.0 - cos(angle)) * 0.5) + normal * (outset * sin(angle) * sin(angle))
		var next := spring - (spring - crown) * sin(angle)
		var low := a + Vector3.DOWN * drop
		var high := b + Vector3.DOWN * next
		RoomCeiling.quad(surface, low - bed, low + bed, high + bed, high - bed, Vector3.DOWN, GALLERY_IVORY, Vector2.ZERO)
		for side: float in [-1.0, 1.0]:
			var face := normal * side
			var left := low + face * 0.28
			var right := high + face * 0.28
			if distant:
				RoomCeiling.quad(surface, left, right, b + face * 0.34, a + face * 0.34, face, GALLERY_IVORY, Vector2.ZERO)
				continue
			for step: Vector2 in [Vector2(0.045, 0.36), Vector2(0.085, ARCH_CHEEK), Vector2(0.11, 0.34), Vector2(0.14, 0.34)]:
				var offset := face * step.y + Vector3.UP * step.x
				var tint := GALLERY_IVORY
				if is_equal_approx(step.x, 0.085):
					tint = GALLERY_HONEY
				elif is_equal_approx(step.x, 0.11):
					tint = GALLERY_PATINA
				RoomCeiling.quad(surface, left, right, high + offset, low + offset, face, tint, Vector2.ZERO)
				left = low + offset
				right = high + offset
			var stone := GALLERY_IVORY if i % 2 == 1 else Color("f5e5c4")
			RoomCeiling.quad(surface, left, right, b + face * 0.34, a + face * 0.34, face, stone, Vector2.ZERO)
		a = b
		drop = next

static func dress_landing(holder: Node3D, bay: Rect2, span: Vector2, gap: float, opening: Rect2, heads: Array[Vector3], extent: Vector2, height: float, daylight: int) -> void:
	var slab := Rect2(-span * 0.5, span)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var clear := opening.grow(0.06) if opening.has_area() else Rect2()
	var ceiling := slab.intersection(bay)
	var made := false
	for part: Rect2 in RectCut.less(ceiling, clear):
		if minf(part.size.x, part.size.y) > 0.9:
			landing_panel(surface, part.grow(-0.09))
			made = true
	if not made:
		return
	for side: int in range(Grid.SIDES.size()):
		var normal := RectIndex.side_normal(side)
		var outward := Vector2(normal.x, normal.z)
		var mask := outward.abs()
		var strip := (Vector2.ONE - mask) * span + mask * 0.01
		var rim := outward * (span - strip) * 0.5
		var face := ceiling.intersection(Rect2(rim - strip * 0.5, strip))
		if not face.has_area():
			continue
		for edge: Rect2 in RectCut.less(face, clear):
			var along := normal.cross(Vector3.UP)
			var width := edge.size.dot(Vector2(along.x, along.z).abs())
			if width > 0.4:
				var centre := edge.get_center()
				landing_frieze(surface, Vector3(centre.x, 0.0, centre.y) + normal * 0.005, normal, along, width, gap + TERRACE_TOP)
	landing_arcade(surface, heads, extent, height, clear, daylight)
	var ribs := tracery(surface)
	ribs.position = Vector3.DOWN * gap
	holder.add_child(ribs)

static func tracery(surface: SurfaceTool) -> MeshInstance3D:
	var ribs := MeshInstance3D.new()
	ribs.name = "GalleryTracery"
	ribs.mesh = GpuReadback.commit(surface)
	ribs.material_override = MaterialLibrary.standard(Color.WHITE, 0.82, MaterialLibrary.VERTEX_COLOURS)
	return ribs

static func warm_drawn() -> Array[Dictionary]:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	landing_panel(surface, Rect2(-2.0, -2.0, 4.0, 4.0))
	return [{"piece": tracery(surface)}]

static func landing_panel(surface: SurfaceTool, panel: Rect2) -> void:
	var centre := panel.get_center()
	var origin := Vector3(centre.x, 0.0, centre.y)
	var axis := Vector3.RIGHT if panel.size.x > panel.size.y else Vector3.BACK
	var across := axis.cross(Vector3.UP)
	var length := maxf(panel.size.x, panel.size.y)
	var breadth := minf(panel.size.x, panel.size.y)
	var rows := ceili(breadth / 5.5)
	var width := breadth / rows
	for i: int in range(rows):
		var mid := origin + across * (width * (i + 0.5) - breadth * 0.5)
		landing_bay(surface, mid, axis, across, length, width)

static func landing_bay(surface: SurfaceTool, origin: Vector3, axis: Vector3, across: Vector3, length: float, width: float) -> void:
	var count := ceili(length / 5.5)
	var step := length / count
	for sign_: float in [-1.0, 1.0]:
		var edge := origin + across * (width * 0.5 - 0.09) * sign_
		landing_rib(surface, edge - axis * length * 0.5, edge + axis * length * 0.5, across * 0.08, across * 0.08)
	for i: int in range(count):
		var mid := origin + axis * (step * (i + 0.5) - length * 0.5)
		for sign_: float in [-1.0, 1.0]:
			var bow := across * (width * 0.5 - 0.22) * sign_
			var a := mid - axis * step * 0.48 + across * 0.005 * sign_
			var start := across * 0.005
			for j: int in range(1, 9):
				var t := j * 0.125
				var b := mid + axis * (step * 0.96 * (t - 0.5)) + bow * (4.0 * t * (1.0 - t)) + across * 0.005 * sign_
				var normal := (across * (step * 0.96) - axis * (width - 0.44) * sign_ * (2.0 - 4.0 * t)).normalized()
				var end := across * 0.005 if j == 8 else normal * 0.05
				landing_rib(surface, a, b, start, end)
				start = end
				a = b

static func landing_rib(surface: SurfaceTool, a: Vector3, b: Vector3, start: Vector3, end: Vector3) -> void:
	var depth := Vector3.DOWN * 0.062
	for side: float in [-1.0, 1.0]:
		var left := start * side
		var right := end * side
		RoomCeiling.quad(surface, a + left, b + right, b + right * 0.42 + depth, a + left * 0.42 + depth, Vector3.DOWN, GALLERY_IVORY, Vector2.ZERO)
	RoomCeiling.quad(surface, a + depth - start * 0.42, b + depth - end * 0.42, b + depth + end * 0.42, a + depth + start * 0.42, Vector3.DOWN, GALLERY_PATINA, Vector2.ZERO)

static func landing_frieze(surface: SurfaceTool, centre: Vector3, normal: Vector3, along: Vector3, length: float, height: float) -> void:
	var foot := centre - along * length * 0.5
	var run := along * length
	var up := Vector3.UP * height
	var a := foot
	for profile: Vector2 in [Vector2(0.12, 0.045), Vector2(0.22, 0.045), Vector2(0.29, 0.014), Vector2(0.71, 0.014), Vector2(0.78, 0.045), Vector2(0.88, 0.045), Vector2(1.0, 0.0)]:
		var b := foot + up * profile.x + normal * profile.y
		var tint := GALLERY_PATINA if is_equal_approx(profile.x, 0.71) else GALLERY_IVORY
		RoomCeiling.quad(surface, a, a + run, b + run, b, normal, tint, Vector2.ZERO)
		a = b
	var count := ceili(length / 0.95)
	for i: int in range(count):
		var root := foot + run * ((i + 0.5) / count) + up * 0.33 + normal * 0.015
		for side: float in [-1.0, 1.0]:
			var stem := run * (0.44 * side / count) + up * 0.34
			var tip := root + stem
			var middle := root + stem * 0.5
			var ridge := middle + normal * 0.022
			for turn: float in [-1.0, 1.0]:
				var shoulder := middle + up * (0.14 * turn)
				var tint := GALLERY_IVORY if turn > 0 else GALLERY_HONEY
				RoomCeiling.triangle(surface, root, ridge, shoulder, normal, tint, Vector2.ZERO)
				RoomCeiling.triangle(surface, tip, ridge, shoulder, normal, tint, Vector2.ZERO)

static func brace_gallery(holder: Node3D, brace: Dictionary, heads: Array[Vector3], span: Vector2, height: float, well: Rect2) -> void:
	if brace.is_empty() or heads.is_empty():
		return
	var spec := TypedRead.dict(TypedRead.dict(HouseKitParts.table(), "pieces"), TypedRead.text(brace, "slot"))
	var mesh := HouseKitParts.piece_mesh(spec)
	if mesh == null or ModelMeshes.is_stand_in(mesh):
		return
	var bounds := mesh.get_aabb()
	var made := HouseKitParts.triple(TypedRead.arr(spec, "made"))
	var drop := minf(made.y, height - 2.5)
	if not bounds.has_volume() or drop <= 0.0:
		return
	var root := Vector3(0.0, bounds.end.y, bounds.position.z)
	var stem_offset := 0.18
	var poses: Array[Transform3D] = []
	for head: Vector3 in heads:
		for side: int in range(Grid.SIDES.size()):
			var normal := RectIndex.side_normal(side)
			var edge := span.dot(Vector2(absf(normal.x), absf(normal.z))) * 0.5 - head.dot(normal)
			var reach := minf(made.z, edge - stem_offset - 0.04)
			if not HouseKitParts.within(Vector3(made.x, drop, reach), TypedRead.arr(spec, "size")):
				continue
			var scale := Vector3(1.0, drop / bounds.size.y, reach / bounds.size.z)
			var axes := Basis(Vector3.UP, CaveKit.facing(normal)) * Basis.from_scale(scale)
			var pose := Transform3D(axes, head + normal * stem_offset - axes * root)
			if well.has_area():
				var box := pose * bounds
				if well.intersects(Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))):
					continue
			poses.append(pose)
	if poses.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = poses.size()
	for i: int in range(poses.size()):
		batch.set_instance_transform(i, poses[i])
	var node := DrawReach.batch(batch, FarLevels.bias_of(poses))
	node.name = "GalleryBraces"
	node.material_override = HouseKitCrown.shared_crown_material(TypedRead.text(brace, "material"), TypedRead.text(brace, "colour"))
	BatchPoses.keep(node, poses)
	holder.add_child(node)

## The slab (terrace_slab(), fit_slab()) drawn round `hole`, the opening a way down cuts in the room's floor (RoomExits.stair_hole(), the
## one opening the floor, a tree's deck and this slab leave): one mesh of the boxes round it, the slab's node and place kept. Left whole where
## the hole misses it. FIX.879: 106703 Creaking Boughs, up a tree over a room inside its trunk, stood on this slab under its deck, and the
## slab's pale top filled the deck's opening, a flat untextured square where the slope goes down.
static func open_over(slab: MeshInstance3D, hole: Rect2) -> void:
	var box: BoxMesh = slab.mesh as BoxMesh
	if box == null or not hole.has_area():
		return
	var whole := Rect2(slab.position.x - box.size.x * 0.5, slab.position.z - box.size.z * 0.5, box.size.x, box.size.z)
	if not whole.intersects(hole):
		return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Rect2 in RectCut.less(whole, hole.grow(HOLE_CLEAR)):
		if part.size.x < 0.01 or part.size.y < 0.01:
			continue
		var piece: BoxMesh = ShapeLibrary.make_box(Vector3(part.size.x, box.size.y, part.size.y))
		var centre: Vector2 = part.get_center()
		GpuReadback.append(surface, piece, 0, Transform3D(Basis.IDENTITY, Vector3(centre.x - slab.position.x, 0.0, centre.y - slab.position.z)))
	slab.mesh = GpuReadback.made(surface)

## How much of a room's rectangle another of the storey under it, or of its own, may cover and still stand beside it
## rather than under it (reaches_over()): a sliver across their shared side.
const REACH_SHARE: float = 0.25

## Whether room `other` only reaches over a sliver of room `id`'s rectangle in `frame` (less than REACH_SHARE of it),
## across a side: the street room a wall room of Caras Galadhon's ring meets over and under by its way down (FIX.212).
static func reaches_over(layout: MapLayout, id: String, other: String, frame: StringName) -> bool:
	var rect: Rect2 = layout.rect_in(id, frame)
	var shared: Rect2 = rect.intersection(layout.rect_in(other, frame))
	return shared.get_area() < REACH_SHARE * rect.get_area()

## Whether a slab of earth under room `id`, a room of a miniature drawn in another frame, would stand in a drawn room of
## that frame (terrace_gap()): one on the storey it is drawn on, of no space of its own, covering more than a sliver of it.
static func buries_drawn(catalogue: MapCatalogue, layout: MapLayout, id: String) -> bool:
	var drawn_in: StringName = layout.frame_of(id)
	var own: StringName = layout.space_of(id)
	if drawn_in == own:
		return false
	for other: String in layout.taken_by(layout.rect_of(id), drawn_in, layout.storey_of(id), [id]):
		if layout.space_of(other) != own and catalogue.drawn(other) and not reaches_over(layout, id, other, drawn_in):
			return true
	return false

## The part of an earth wall room's rectangle its slab of earth stands under (build_terrace()), in cells of its frame:
## the rectangle, cut back off any room of the storey under it that reaches over a sliver of it (reaches_over()), so the
## earth stops at that room's side rather than standing inside it.
static func earth_slab_rect(layout: MapLayout, id: String) -> Rect2:
	var frame: StringName = layout.space_of(id)
	var rect: Rect2 = layout.rect_in(id, frame)
	var cut: Rect2 = rect
	for other: String in layout.taken_by(rect, frame, layout.cell_of(id).z - 1):
		var shared: Rect2 = rect.intersection(layout.rect_in(other, frame))
		if not reaches_over(layout, id, other, frame):
			continue
		# Off the side the sliver lies along: the one it spans the whole of.
		if shared.size.x >= shared.size.y:
			if is_equal_approx(shared.position.y, cut.position.y):
				cut = Rect2(cut.position.x, shared.end.y, cut.size.x, cut.end.y - shared.end.y)
			else:
				cut.size.y = shared.position.y - cut.position.y
		else:
			if is_equal_approx(shared.position.x, cut.position.x):
				cut = Rect2(shared.end.x, cut.position.y, cut.end.x - shared.end.x, cut.size.y)
			else:
				cut.size.x = shared.position.x - cut.position.x
	return cut

## Moves and shapes a slab (terrace_slab(), a cell across in the view's Ground, which is drawn stretched as the room
## is) over `part`, a part of room `id`'s rectangle in cells of its frame (x east, y north; the view's z is south).
static func fit_slab(slab: MeshInstance3D, layout: MapLayout, id: String, part: Rect2) -> void:
	var rect: Rect2 = layout.rect_in(id, layout.space_of(id))
	if part.is_equal_approx(rect) or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var box: BoxMesh = slab.mesh as BoxMesh
	box.size = Vector3(box.size.x * part.size.x / rect.size.x, box.size.y, box.size.z * part.size.y / rect.size.y)
	var offset: Vector2 = part.get_center() - rect.get_center()
	slab.position = Vector3(offset.x / rect.size.x * Grid.SIZE, slab.position.y, -offset.y / rect.size.y * Grid.SIZE)

## The colour of a green earth wall's mass (terrace_gap()): turf, near the crest's own green (LowWallRun's earth_wall).
const EARTH_WALL_TINT: Color = Color(0.56, 0.68, 0.42)

## The slab itself (build_terrace()): a box a room wide and deep, its top TERRACE_TOP under the floor, `detail` its
## grain (Palette.DETAIL_ROCK: masonry; DETAIL_NONE: an earth wall's turf).
static func terrace_slab(gap: float, tint: Color, detail: int = Palette.DETAIL_ROCK) -> MeshInstance3D:
	var slab := MeshInstance3D.new()
	slab.name = "Terrace"
	var box := ShapeLibrary.make_box(Vector3(Grid.SIZE - 0.1, gap + TERRACE_TOP, Grid.SIZE - 0.1))
	slab.mesh = box
	slab.position = Vector3(0.0, (TERRACE_TOP - gap) * 0.5, 0.0)
	slab.material_override = Palette.shade(null, tint * Color(0.82, 0.78, 0.72), 1.0, 0.0, detail)
	return slab


static func river_piers(drop: float) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size := Grid.SIZE
	var height := drop + BridgeAbutment.FOOT
	HouseKitCrown.append_box(tool, Vector3(size, 0.42, size), Transform3D(Basis.IDENTITY, Vector3.DOWN * 0.22))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var centre := Vector3(x, 0, z) * (size * 0.5 - 1.15)
			HouseKitCrown.append_box(tool, Vector3(1.7, height, 1.7), Transform3D(Basis.IDENTITY, centre + Vector3.DOWN * (height * 0.5 + 0.02)))
			HouseKitCrown.append_box(tool, Vector3(2.2, 0.56, 2.2), Transform3D(Basis.IDENTITY, centre + Vector3.DOWN * 0.65))
	var piers := MeshInstance3D.new()
	piers.name = "RiverPiers"
	piers.mesh = GpuReadback.made(tool)
	piers.material_override = Palette.shade(null, Color("7c7668"), Palette.SATURATION, 0.0, Palette.DETAIL_MASONRY)
	return piers
