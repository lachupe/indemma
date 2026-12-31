class_name RoomPlinths
extends RefCounted
const LapSpy_room_plinths = preload("res://tools/lap_spy.gd")
## The slab under an open room that stands on a building, moved out of MapRoomView (the architecture plan's phase 3).
## (The plinth a built room stood on over the land below it went with the second solver, height-field step 2b: the world's
## ground is the grid's band or cliff, GroundHeight.) Each function takes the room it builds in as `view`.

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const TERRACE_TOP: float = -0.02

static func terrace_gap(catalogue: MapCatalogue, id: String, under: Array[String] = []) -> float:
	LapSpy_room_plinths.lap("room_plinths:11")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_plinths.lap("room_plinths:12")
	if layout == null:
		LapSpy_room_plinths.lap("room_plinths:13")
		return 0.0
	LapSpy_room_plinths.lap("room_plinths:14")
	if BakedRooms.flag(catalogue, id, "encloses"):
		LapSpy_room_plinths.lap("room_plinths:15")
		return storey_slot(catalogue, id, under)
	LapSpy_room_plinths.lap("room_plinths:16")
	var frame: StringName = layout.space_of(id)
	LapSpy_room_plinths.lap("room_plinths:17")
	var cell: Vector3i = layout.cell_of(id)
	LapSpy_room_plinths.lap("room_plinths:18")
	var rect: Rect2 = layout.rect_in(id, frame)
	LapSpy_room_plinths.lap("room_plinths:19")
	var height: float = cell.z * Grid.LEVEL_HEIGHT + layout.ground.room_floor(id)
	LapSpy_room_plinths.lap("room_plinths:20")
	var candidates: Array[String] = layout.taken_by(rect, frame, cell.z - 1)
	LapSpy_room_plinths.lap("room_plinths:21")
	candidates.append_array(layout.taken_by(rect, frame, cell.z, [id]))
	LapSpy_room_plinths.lap("room_plinths:22")
	if candidates.is_empty() and BakedRooms.flag(catalogue, id, "wall_top"):
		LapSpy_room_plinths.lap("room_plinths:23")
		var lower := TypedRead.text(WayRecords.of(catalogue).anchor_of(id, "down"), "column")
		LapSpy_room_plinths.lap("room_plinths:24")
		if not lower.is_empty() and layout.frame_of(lower) == frame and layout.storey_of(lower) == cell.z - 2 and BakedRooms.flag(catalogue, lower, "encloses"):
			LapSpy_room_plinths.lap("room_plinths:25")
			var depth := height - SpaceRead.floor_in_frame(layout, lower, frame) - storey_walls(catalogue, lower)
			LapSpy_room_plinths.lap("room_plinths:26")
			if depth + TERRACE_TOP > 0.01:
				LapSpy_room_plinths.lap("room_plinths:27")
				under.append(lower)
				LapSpy_room_plinths.lap("room_plinths:28")
				return depth
	LapSpy_room_plinths.lap("room_plinths:29")
	var earth: bool = BakedRooms.flag(catalogue, id, "earth_wall_top")
	LapSpy_room_plinths.lap("room_plinths:30")
	if earth:
		LapSpy_room_plinths.lap("room_plinths:31")
		candidates = candidates.filter(func(other: String) -> bool: return not reaches_over(layout, id, other, frame))
		LapSpy_room_plinths.lap("room_plinths:32")
		if buries_drawn(catalogue, layout, id):
			LapSpy_room_plinths.lap("room_plinths:33")
			return 0.0
	LapSpy_room_plinths.lap("room_plinths:34")
	var ground: float = -INF
	LapSpy_room_plinths.lap("room_plinths:35")
	for other: String in candidates:
		LapSpy_room_plinths.lap("room_plinths:36")
		var below: float = layout.cell_of(other).z * Grid.LEVEL_HEIGHT + layout.ground.room_floor(other)
		LapSpy_room_plinths.lap("room_plinths:37")
		if below >= height - 0.01:
			LapSpy_room_plinths.lap("room_plinths:38")
			continue
		LapSpy_room_plinths.lap("room_plinths:39")
		if not BakedRooms.flag(catalogue, other, "encloses"):
			LapSpy_room_plinths.lap("room_plinths:40")
			if catalogue.drawn(other):
				LapSpy_room_plinths.lap("room_plinths:41")
				ground = maxf(ground, below)
			LapSpy_room_plinths.lap("room_plinths:42")
			continue
		LapSpy_room_plinths.lap("room_plinths:43")
		var gap: float = height - below - MapRoof.wall_height()
		LapSpy_room_plinths.lap("room_plinths:44")
		if gap + TERRACE_TOP <= 0.01:
			LapSpy_room_plinths.lap("room_plinths:45")
			continue
		LapSpy_room_plinths.lap("room_plinths:46")
		under.append(other)
		LapSpy_room_plinths.lap("room_plinths:47")
		return minf(gap, Grid.LEVEL_HEIGHT)
	LapSpy_room_plinths.lap("room_plinths:48")
	if ground > -INF and height - ground + TERRACE_TOP > 0.01 and BakedRooms.flag(catalogue, id, "wall_top"):
		LapSpy_room_plinths.lap("room_plinths:49")
		under.append(id)
		LapSpy_room_plinths.lap("room_plinths:50")
		return minf(height - ground, Grid.LEVEL_HEIGHT)
	LapSpy_room_plinths.lap("room_plinths:51")
	if ground == -INF and height + TERRACE_TOP > 0.01 and earth:
		LapSpy_room_plinths.lap("room_plinths:52")
		under.append(id)
		LapSpy_room_plinths.lap("room_plinths:53")
		return minf(height, Grid.LEVEL_HEIGHT)
	LapSpy_room_plinths.lap("room_plinths:54")
	return 0.0

static func storey_slot(catalogue: MapCatalogue, id: String, under: Array[String]) -> float:
	LapSpy_room_plinths.lap("room_plinths:57")
	if not walled_storey(catalogue, id):
		LapSpy_room_plinths.lap("room_plinths:58")
		return 0.0
	LapSpy_room_plinths.lap("room_plinths:59")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_plinths.lap("room_plinths:60")
	var frame: StringName = layout.frame_of(id)
	LapSpy_room_plinths.lap("room_plinths:61")
	var height: float = SpaceRead.floor_in_frame(layout, id, frame)
	LapSpy_room_plinths.lap("room_plinths:62")
	var candidates: Array[String] = layout.taken_by(layout.rect_of(id), frame, layout.storey_of(id) - 1)
	LapSpy_room_plinths.lap("room_plinths:63")
	candidates.append_array(layout.taken_by(layout.rect_of(id), frame, layout.storey_of(id), [id]))
	LapSpy_room_plinths.lap("room_plinths:64")
	var slot: float = Grid.LEVEL_HEIGHT
	LapSpy_room_plinths.lap("room_plinths:65")
	var below: String = ""
	LapSpy_room_plinths.lap("room_plinths:66")
	for other: String in candidates:
		LapSpy_room_plinths.lap("room_plinths:67")
		var walled := walled_storey(catalogue, other)
		LapSpy_room_plinths.lap("room_plinths:68")
		if not walled and gallery_at(catalogue, id, other).is_empty():
			LapSpy_room_plinths.lap("room_plinths:69")
			continue
		LapSpy_room_plinths.lap("room_plinths:70")
		var top := SpaceRead.floor_in_frame(layout, other, frame) + (storey_walls(catalogue, other) if walled else MapRoof.wall_height())
		LapSpy_room_plinths.lap("room_plinths:71")
		if height - top + TERRACE_TOP > 0.01 and height - top < slot:
			LapSpy_room_plinths.lap("room_plinths:72")
			slot = height - top
			LapSpy_room_plinths.lap("room_plinths:73")
			below = other
	LapSpy_room_plinths.lap("room_plinths:74")
	if below.is_empty():
		LapSpy_room_plinths.lap("room_plinths:75")
		return 0.0
	LapSpy_room_plinths.lap("room_plinths:76")
	under.append(below)
	LapSpy_room_plinths.lap("room_plinths:77")
	return slot

static func frame_gallery(frame: StringName) -> Dictionary:
	LapSpy_room_plinths.lap("room_plinths:80")
	var places := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MapRoof.ELVEN_LOOKS_PATH)), "places")
	LapSpy_room_plinths.lap("room_plinths:81")
	return TypedRead.dict(TypedRead.dict(places, str(frame)), "gallery")

const BANK_SLAB_DEPTH := 0.42

static func bank_gallery(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	LapSpy_room_plinths.lap("room_plinths:86")
	var frame := catalogue.layout.frame_of(view.id)
	LapSpy_room_plinths.lap("room_plinths:87")
	if frame == MapLayout.WORLD or view.terrain != "CITY" or not view.vertical_exits.is_empty():
		LapSpy_room_plinths.lap("room_plinths:88")
		return false
	LapSpy_room_plinths.lap("room_plinths:89")
	var gallery := frame_gallery(frame)
	LapSpy_room_plinths.lap("room_plinths:90")
	if not TypedRead.arr(gallery, "bank_bays").has(OverlayKeys.stable_key(catalogue, view.id)):
		LapSpy_room_plinths.lap("room_plinths:91")
		return false
	LapSpy_room_plinths.lap("room_plinths:92")
	var slab := terrace_slab(BANK_SLAB_DEPTH, GALLERY_IVORY)
	LapSpy_room_plinths.lap("room_plinths:93")
	var box := slab.mesh as BoxMesh
	LapSpy_room_plinths.lap("room_plinths:94")
	box.size = Vector3(Grid.SIZE, box.size.y, Grid.SIZE)
	LapSpy_room_plinths.lap("room_plinths:95")
	slab.material_override = HouseKitCrown.shared_crown_material("white_stone", "f6f1df")
	LapSpy_room_plinths.lap("room_plinths:96")
	RoomGroundFrame.ground_node(view).add_child(slab)
	LapSpy_room_plinths.lap("room_plinths:97")
	build_gallery(view, catalogue, "", gallery, BANK_SLAB_DEPTH, box.size)
	LapSpy_room_plinths.lap("room_plinths:98")
	return true

static func gallery_at(catalogue: MapCatalogue, upper: String, court: String, stair: bool = false) -> Dictionary:
	LapSpy_room_plinths.lap("room_plinths:101")
	var layout := catalogue.layout
	LapSpy_room_plinths.lap("room_plinths:102")
	var frame := layout.frame_of(upper)
	LapSpy_room_plinths.lap("room_plinths:103")
	if frame == MapLayout.WORLD or layout.storey_of(upper) != layout.storey_of(court) + 1 or BakedRooms.sky(catalogue, court) != BakedRooms.OPEN:
		LapSpy_room_plinths.lap("room_plinths:104")
		return {}
	LapSpy_room_plinths.lap("room_plinths:105")
	var gallery := frame_gallery(frame)
	LapSpy_room_plinths.lap("room_plinths:106")
	if TypedRead.text(gallery, "kit").is_empty():
		LapSpy_room_plinths.lap("room_plinths:107")
		return {}
	LapSpy_room_plinths.lap("room_plinths:108")
	var key := OverlayKeys.stable_key(catalogue, court)
	LapSpy_room_plinths.lap("room_plinths:109")
	if stair:
		LapSpy_room_plinths.lap("room_plinths:110")
		return gallery if TypedRead.arr(gallery, "stair_bays").has(key) and layout.rect_of(upper).encloses(layout.rect_of(court)) else {}
	LapSpy_room_plinths.lap("room_plinths:111")
	if TypedRead.arr(gallery, "courts").has(key) and layout.rect_of(court).encloses(layout.rect_of(upper)):
		LapSpy_room_plinths.lap("room_plinths:112")
		return gallery
	LapSpy_room_plinths.lap("room_plinths:113")
	return {}

static func walled_storey(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_room_plinths.lap("room_plinths:116")
	return BakedRooms.flag(catalogue, id, "encloses") and BakedRooms.flag(catalogue, id, "built") and BakedRooms.sky(catalogue, id) == BakedRooms.ROOFED

static func storey_walls(catalogue: MapCatalogue, id: String) -> float:
	LapSpy_room_plinths.lap("room_plinths:119")
	var socket: Vector2 = BuildingIndex.resolved(catalogue, "sockets").get(id, Vector2.ZERO)
	LapSpy_room_plinths.lap("room_plinths:120")
	return socket.y if socket.y > 0.0 else MapRoof.wall_height() * catalogue.layout.scale_of(id)

static func build_terrace(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_room_plinths.lap("room_plinths:123")
	if view.surfaced:
		LapSpy_room_plinths.lap("room_plinths:124")
		return
	LapSpy_room_plinths.lap("room_plinths:125")
	if view.terrain == "CITY" and view.sky == BakedRooms.ROOFED and view.vertical_exits.is_empty():
		LapSpy_room_plinths.lap("room_plinths:126")
		var layout := catalogue.layout
		LapSpy_room_plinths.lap("room_plinths:127")
		var space := layout.frame_of(view.id)
		LapSpy_room_plinths.lap("room_plinths:128")
		if space != MapLayout.WORLD:
			LapSpy_room_plinths.lap("room_plinths:129")
			var land := FrameLandFile.of(catalogue)
			LapSpy_room_plinths.lap("room_plinths:130")
			var centre := layout.rect_of(view.id).get_center()
			LapSpy_room_plinths.lap("room_plinths:131")
			var water := land.body_at(space, centre)
			LapSpy_room_plinths.lap("room_plinths:132")
			if not water.is_empty() and int(water["storey"]) + 1 == layout.storey_of(view.id):
				LapSpy_room_plinths.lap("room_plinths:133")
				var floor_y := SpaceRead.floor_in_frame(layout, view.id, space)
				LapSpy_room_plinths.lap("room_plinths:134")
				if floor_y - float(water["level"]) > 2.8:
					LapSpy_room_plinths.lap("room_plinths:135")
					RoomGroundFrame.ground_node(view).add_child(river_piers(floor_y - land.bed_at(space, centre)))
					LapSpy_room_plinths.lap("room_plinths:136")
					return
	LapSpy_room_plinths.lap("room_plinths:137")
	var under: Array[String] = []
	LapSpy_room_plinths.lap("room_plinths:138")
	var gap: float = terrace_gap(catalogue, view.id, under)
	LapSpy_room_plinths.lap("room_plinths:139")
	if gap <= 0.0:
		LapSpy_room_plinths.lap("room_plinths:140")
		if not bank_gallery(view, catalogue):
			LapSpy_room_plinths.lap("room_plinths:141")
			build_shelf(view, catalogue)
		LapSpy_room_plinths.lap("room_plinths:142")
		return
	LapSpy_room_plinths.lap("room_plinths:143")
	var slab: MeshInstance3D
	LapSpy_room_plinths.lap("room_plinths:144")
	if under[0] == view.id and BakedRooms.flag(catalogue, view.id, "earth_wall_top"):
		LapSpy_room_plinths.lap("room_plinths:145")
		slab = terrace_slab(gap, EARTH_WALL_TINT, Palette.DETAIL_NONE)
		LapSpy_room_plinths.lap("room_plinths:146")
		fit_slab(slab, catalogue.layout, view.id, earth_slab_rect(catalogue.layout, view.id))
	else:
		LapSpy_room_plinths.lap("room_plinths:148")
		var colours: Array = Palette.for_room(overlay.resolve(catalogue, under[0]))
		LapSpy_room_plinths.lap("room_plinths:149")
		slab = terrace_slab(gap, (colours[0] as Color).lerp(Color.WHITE, 0.35))
	LapSpy_room_plinths.lap("room_plinths:150")
	var gallery := gallery_at(catalogue, view.id, under[0])
	LapSpy_room_plinths.lap("room_plinths:151")
	if not gallery.is_empty():
		LapSpy_room_plinths.lap("room_plinths:152")
		var box := slab.mesh as BoxMesh
		LapSpy_room_plinths.lap("room_plinths:153")
		box.size = Vector3(Grid.SIZE, box.size.y, Grid.SIZE)
		LapSpy_room_plinths.lap("room_plinths:154")
		build_gallery(view, catalogue, under[0], gallery, gap, box.size)
	LapSpy_room_plinths.lap("room_plinths:155")
	if "down" in view.vertical_exits:
		LapSpy_room_plinths.lap("room_plinths:156")
		var hole := RoomExits.stair_hole(view)
		LapSpy_room_plinths.lap("room_plinths:157")
		open_over(slab, hole)
		LapSpy_room_plinths.lap("room_plinths:158")
		var down := TypedRead.dict(view.anchors, "exit:down")
		LapSpy_room_plinths.lap("room_plinths:159")
		var lower := TypedRead.text(down, "column")
		LapSpy_room_plinths.lap("room_plinths:160")
		if hole.has_area() and not lower.is_empty() and catalogue.layout.frame_of(lower) == catalogue.layout.frame_of(view.id):
			LapSpy_room_plinths.lap("room_plinths:161")
			var supports := gallery_at(catalogue, view.id, lower, true)
			LapSpy_room_plinths.lap("room_plinths:162")
			if not supports.is_empty():
				LapSpy_room_plinths.lap("room_plinths:163")
				slab.material_override = HouseKitCrown.shared_crown_material("white_stone", "f6f1df")
				LapSpy_room_plinths.lap("room_plinths:164")
				build_gallery(view, catalogue, lower, supports, gap, slab.mesh.get_aabb().size, WayShape.stairwell_rect("down", down))
	LapSpy_room_plinths.lap("room_plinths:165")
	RoomGroundFrame.ground_node(view).add_child(slab)

static func shelf_path(view: MapRoomView, catalogue: MapCatalogue) -> String:
	LapSpy_room_plinths.lap("room_plinths:168")
	if view.terrain != "ROAD" or view.sky != BakedRooms.OPEN or view.aloft or view.bridge or "down" not in view.vertical_exits:
		LapSpy_room_plinths.lap("room_plinths:169")
		return ""
	LapSpy_room_plinths.lap("room_plinths:170")
	var down := TypedRead.dict(view.anchors, "exit:down")
	LapSpy_room_plinths.lap("room_plinths:171")
	var kind := TypedRead.text(down, "way")
	LapSpy_room_plinths.lap("room_plinths:172")
	if kind not in ["winding", "stairs", "slope", "climb"] or TypedRead.text(down, "way_material") != "stone" or not WayShape.drawn_room_end(down):
		LapSpy_room_plinths.lap("room_plinths:173")
		return ""
	LapSpy_room_plinths.lap("room_plinths:174")
	var lower := TypedRead.text(down, "column")
	LapSpy_room_plinths.lap("room_plinths:175")
	if lower.is_empty() and kind == "climb":
		LapSpy_room_plinths.lap("room_plinths:176")
		var targets := catalogue.known_targets(view.id, "down")
		LapSpy_room_plinths.lap("room_plinths:177")
		if targets.size() == 1:
			LapSpy_room_plinths.lap("room_plinths:178")
			lower = targets[0]
	LapSpy_room_plinths.lap("room_plinths:179")
	var layout := catalogue.layout
	LapSpy_room_plinths.lap("room_plinths:180")
	var frame := layout.frame_of(view.id)
	LapSpy_room_plinths.lap("room_plinths:181")
	if frame == MapLayout.WORLD or not TypedRead.dict(layout.space(frame), "entry").has("hillside"):
		LapSpy_room_plinths.lap("room_plinths:182")
		return ""
	LapSpy_room_plinths.lap("room_plinths:183")
	if not catalogue.drawn(lower) or layout.frame_of(lower) != frame or layout.storey_of(view.id) != layout.storey_of(lower) + 1:
		LapSpy_room_plinths.lap("room_plinths:184")
		return ""
	LapSpy_room_plinths.lap("room_plinths:185")
	if BakedRooms.sky(catalogue, lower) != BakedRooms.OPEN or BakedRooms.word(catalogue, lower, "floor_terrain") != "ROAD":
		LapSpy_room_plinths.lap("room_plinths:186")
		return ""
	LapSpy_room_plinths.lap("room_plinths:187")
	if BakedRooms.flag(catalogue, lower, "bridge") or reaches_over(layout, view.id, lower, frame):
		LapSpy_room_plinths.lap("room_plinths:188")
		return ""
	LapSpy_room_plinths.lap("room_plinths:189")
	return lower

static func build_shelf(view: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_room_plinths.lap("room_plinths:192")
	var lower := shelf_path(view, catalogue)
	LapSpy_room_plinths.lap("room_plinths:193")
	if lower.is_empty():
		LapSpy_room_plinths.lap("room_plinths:194")
		return
	LapSpy_room_plinths.lap("room_plinths:195")
	var layout := catalogue.layout
	LapSpy_room_plinths.lap("room_plinths:196")
	var frame := layout.frame_of(view.id)
	LapSpy_room_plinths.lap("room_plinths:197")
	var low := SpaceRead.floor_in_frame(layout, lower, frame)
	LapSpy_room_plinths.lap("room_plinths:198")
	var rise := SpaceRead.floor_in_frame(layout, view.id, frame) - low
	LapSpy_room_plinths.lap("room_plinths:199")
	var hole := RoomExits.stair_hole(view)
	LapSpy_room_plinths.lap("room_plinths:200")
	if rise < LedgeShelf.HEAD_ROOM + 1.0 or not hole.has_area():
		LapSpy_room_plinths.lap("room_plinths:201")
		return
	LapSpy_room_plinths.lap("room_plinths:202")
	var banks: Array[Vector2] = []
	LapSpy_room_plinths.lap("room_plinths:203")
	var wing := Rect2()
	LapSpy_room_plinths.lap("room_plinths:204")
	if layout.rect_of(lower).encloses(layout.rect_of(view.id)):
		LapSpy_room_plinths.lap("room_plinths:205")
		var bank := shelf_bank(catalogue, view.id, lower, low)
		LapSpy_room_plinths.lap("room_plinths:206")
		if bank == Vector2.ZERO:
			LapSpy_room_plinths.lap("room_plinths:207")
			return
		LapSpy_room_plinths.lap("room_plinths:208")
		banks.append(bank)
		LapSpy_room_plinths.lap("room_plinths:209")
		if TypedRead.text(TypedRead.dict(view.anchors, "exit:down"), "way") == "slope":
			LapSpy_room_plinths.lap("room_plinths:210")
			for side: int in Grid.SIDES.size():
				LapSpy_room_plinths.lap("room_plinths:211")
				var step := Grid.OFFSETS[side]
				LapSpy_room_plinths.lap("room_plinths:212")
				var out := Vector2(step.x, -step.y)
				LapSpy_room_plinths.lap("room_plinths:213")
				if out != bank and catalogue.known_targets(lower, Grid.SIDES[side]).is_empty():
					LapSpy_room_plinths.lap("room_plinths:214")
					banks.append(out)
	else:
		LapSpy_room_plinths.lap("room_plinths:216")
		wing = shelf_wing(catalogue, view.id, lower, low + rise)
		LapSpy_room_plinths.lap("room_plinths:217")
		if not wing.has_area():
			LapSpy_room_plinths.lap("room_plinths:218")
			return
	LapSpy_room_plinths.lap("room_plinths:219")
	var shelf := MeshInstance3D.new()
	LapSpy_room_plinths.lap("room_plinths:220")
	shelf.name = "RockShelf"
	LapSpy_room_plinths.lap("room_plinths:221")
	shelf.mesh = shelf_mesh(hole, banks, rise, wing)
	LapSpy_room_plinths.lap("room_plinths:222")
	shelf.material_override = WayMaterial.plain(view.kit_tint, WayMaterial.ROCK)
	LapSpy_room_plinths.lap("room_plinths:223")
	RoomGroundFrame.ground_node(view).add_child(shelf)

static func shelf_wing(catalogue: MapCatalogue, upper: String, lower: String, top: float) -> Rect2:
	LapSpy_room_plinths.lap("room_plinths:226")
	var layout := catalogue.layout
	LapSpy_room_plinths.lap("room_plinths:227")
	var frame := layout.frame_of(upper)
	LapSpy_room_plinths.lap("room_plinths:228")
	var land := FrameLandFile.of(catalogue)
	LapSpy_room_plinths.lap("room_plinths:229")
	var rect := layout.rect_of(upper)
	LapSpy_room_plinths.lap("room_plinths:230")
	for wing: Rect2 in RectCut.less(rect, layout.rect_of(lower)):
		LapSpy_room_plinths.lap("room_plinths:231")
		if wing.get_area() >= REACH_SHARE * rect.get_area() and land.bed_at(frame, wing.get_center()) >= top - LedgeShelf.THIN:
			LapSpy_room_plinths.lap("room_plinths:232")
			var offset := (wing.get_center() - rect.get_center()) / rect.size * Grid.SIZE
			LapSpy_room_plinths.lap("room_plinths:233")
			var size := wing.size / rect.size * Grid.SIZE
			LapSpy_room_plinths.lap("room_plinths:234")
			return Rect2(Vector2(offset.x, -offset.y) - size * 0.5, size)
	LapSpy_room_plinths.lap("room_plinths:235")
	return Rect2()

static func shelf_bank(catalogue: MapCatalogue, upper: String, lower: String, low: float) -> Vector2:
	LapSpy_room_plinths.lap("room_plinths:238")
	var frame := catalogue.layout.frame_of(upper)
	LapSpy_room_plinths.lap("room_plinths:239")
	var rect := catalogue.layout.rect_of(upper)
	LapSpy_room_plinths.lap("room_plinths:240")
	var land := FrameLandFile.of(catalogue)
	LapSpy_room_plinths.lap("room_plinths:241")
	var highest := low + LedgeShelf.THIN
	LapSpy_room_plinths.lap("room_plinths:242")
	var bank := Vector2.ZERO
	LapSpy_room_plinths.lap("room_plinths:243")
	for reach: float in [3.0, 7.0]:
		LapSpy_room_plinths.lap("room_plinths:244")
		for side: int in Grid.SIDES.size():
			LapSpy_room_plinths.lap("room_plinths:245")
			if not catalogue.known_targets(lower, Grid.SIDES[side]).is_empty():
				LapSpy_room_plinths.lap("room_plinths:246")
				continue
			LapSpy_room_plinths.lap("room_plinths:247")
			var step := Grid.OFFSETS[side]
			LapSpy_room_plinths.lap("room_plinths:248")
			var out := Vector2(step.x, step.y)
			LapSpy_room_plinths.lap("room_plinths:249")
			var sample := rect.get_center() + out * (rect.size * 0.5 + Vector2.ONE * (reach / Grid.SIZE))
			LapSpy_room_plinths.lap("room_plinths:250")
			var height := land.bed_at(frame, sample)
			LapSpy_room_plinths.lap("room_plinths:251")
			if height > highest:
				LapSpy_room_plinths.lap("room_plinths:252")
				highest = height
				LapSpy_room_plinths.lap("room_plinths:253")
				bank = Vector2(out.x, -out.y)
		LapSpy_room_plinths.lap("room_plinths:254")
		if bank != Vector2.ZERO:
			LapSpy_room_plinths.lap("room_plinths:255")
			break
	LapSpy_room_plinths.lap("room_plinths:256")
	return bank

static func shelf_axis(low: float, high: float, wing_low: float, wing_high: float) -> Array[float]:
	LapSpy_room_plinths.lap("room_plinths:259")
	var half := Grid.SIZE * 0.5
	LapSpy_room_plinths.lap("room_plinths:260")
	var cuts: Array[float] = [-half, half]
	LapSpy_room_plinths.lap("room_plinths:261")
	for edge: float in [low, high, wing_low, wing_high]:
		LapSpy_room_plinths.lap("room_plinths:262")
		if edge > -half and edge < half and not cuts.has(edge):
			LapSpy_room_plinths.lap("room_plinths:263")
			cuts.append(edge)
	LapSpy_room_plinths.lap("room_plinths:264")
	for i: int in range(1, 10):
		LapSpy_room_plinths.lap("room_plinths:265")
		var at := Grid.SIZE * i / 10.0 - half
		LapSpy_room_plinths.lap("room_plinths:266")
		if absf(at - low) > 0.35 and absf(at - high) > 0.35 and not cuts.has(at):
			LapSpy_room_plinths.lap("room_plinths:267")
			cuts.append(at)
	LapSpy_room_plinths.lap("room_plinths:268")
	cuts.sort()
	LapSpy_room_plinths.lap("room_plinths:269")
	return cuts

static func shelf_depth(spot: Vector2, hole: Rect2, banks: Array[Vector2], rise: float, wing: Rect2, noise: float) -> float:
	LapSpy_room_plinths.lap("room_plinths:272")
	var half := Grid.SIZE * 0.5
	LapSpy_room_plinths.lap("room_plinths:273")
	var depth := 0.24 + 0.36 * noise + 0.26 * GroundWayBuilder.smooth(spot.x + spot.y, 32.0)
	LapSpy_room_plinths.lap("room_plinths:274")
	var root := 0.0
	LapSpy_room_plinths.lap("room_plinths:275")
	for bank: Vector2 in banks:
		LapSpy_room_plinths.lap("room_plinths:276")
		var reach := half - bank.dot(spot)
		LapSpy_room_plinths.lap("room_plinths:277")
		var taper := 2.4 + noise * 0.5
		LapSpy_room_plinths.lap("room_plinths:278")
		if banks.size() > 1:
			LapSpy_room_plinths.lap("room_plinths:279")
			taper += 1.8
			LapSpy_room_plinths.lap("room_plinths:280")
			reach -= 1.2 + noise * 0.6
		LapSpy_room_plinths.lap("room_plinths:281")
		root = maxf(root, 1.0 - smoothstep(0.0, taper, reach))
	LapSpy_room_plinths.lap("room_plinths:282")
	if wing.has_area():
		LapSpy_room_plinths.lap("room_plinths:283")
		var inset := wing.size * 0.5 - (spot - wing.get_center()).abs()
		LapSpy_room_plinths.lap("room_plinths:284")
		var contact := minf(inset.x, inset.y)
		LapSpy_room_plinths.lap("room_plinths:285")
		var rim := half - (absf(spot.x) if wing.size.x < wing.size.y else absf(spot.y))
		LapSpy_room_plinths.lap("room_plinths:286")
		var vault := 1.0 - smoothstep(0.0, 3.0 + noise, minf(rim, -contact))
		LapSpy_room_plinths.lap("room_plinths:287")
		depth = lerpf(depth, maxf(depth, rise - LedgeShelf.HEAD_ROOM - 0.8 - noise * 0.3), vault)
		LapSpy_room_plinths.lap("room_plinths:288")
		root = smoothstep(0.0, 1.6, contact)
	LapSpy_room_plinths.lap("room_plinths:289")
	var from_stair := (spot - hole.get_center()).abs() - hole.size * 0.5
	LapSpy_room_plinths.lap("room_plinths:290")
	root *= smoothstep(1.0, 1.3 if banks.size() > 1 else 3.0, maxf(from_stair.x, from_stair.y))
	LapSpy_room_plinths.lap("room_plinths:291")
	return lerpf(depth, rise + 0.25, root)

static func shelf_mesh(hole: Rect2, banks: Array[Vector2], rise: float, wing := Rect2()) -> ArrayMesh:
	LapSpy_room_plinths.lap("room_plinths:294")
	var half := Grid.SIZE * 0.5
	LapSpy_room_plinths.lap("room_plinths:295")
	var xs := shelf_axis(hole.position.x, hole.end.x, wing.position.x, wing.end.x)
	LapSpy_room_plinths.lap("room_plinths:296")
	var zs := shelf_axis(hole.position.y, hole.end.y, wing.position.y, wing.end.y)
	LapSpy_room_plinths.lap("room_plinths:297")
	var tops := PackedVector3Array()
	LapSpy_room_plinths.lap("room_plinths:298")
	var feet := PackedVector3Array()
	LapSpy_room_plinths.lap("room_plinths:299")
	for z: float in zs:
		LapSpy_room_plinths.lap("room_plinths:300")
		for x: float in xs:
			LapSpy_room_plinths.lap("room_plinths:301")
			var spot := Vector2(x, z)
			LapSpy_room_plinths.lap("room_plinths:302")
			var noise := GroundWayBuilder.hashed(x, z)
			LapSpy_room_plinths.lap("room_plinths:303")
			var depth := shelf_depth(spot, hole, banks, rise, wing, noise)
			LapSpy_room_plinths.lap("room_plinths:304")
			var edge := Vector2(x if absf(x) == half else 0.0, z if absf(z) == half else 0.0) / half
			LapSpy_room_plinths.lap("room_plinths:305")
			if not hole.grow(0.01).has_point(spot):
				LapSpy_room_plinths.lap("room_plinths:306")
				spot += edge * (0.08 + noise * 0.34)
			LapSpy_room_plinths.lap("room_plinths:307")
			tops.append(Vector3(spot.x, TERRACE_TOP, spot.y))
			LapSpy_room_plinths.lap("room_plinths:308")
			feet.append(Vector3(spot.x, -depth, spot.y))
	LapSpy_room_plinths.lap("room_plinths:309")
	var tool := SurfaceTool.new()
	LapSpy_room_plinths.lap("room_plinths:310")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_plinths.lap("room_plinths:311")
	var stride := xs.size()
	LapSpy_room_plinths.lap("room_plinths:312")
	for j: int in zs.size() - 1:
		LapSpy_room_plinths.lap("room_plinths:313")
		for i: int in stride - 1:
			LapSpy_room_plinths.lap("room_plinths:314")
			var centre := Vector2(xs[i] + xs[i + 1], zs[j] + zs[j + 1]) * 0.5
			LapSpy_room_plinths.lap("room_plinths:315")
			if hole.has_point(centre):
				LapSpy_room_plinths.lap("room_plinths:316")
				continue
			LapSpy_room_plinths.lap("room_plinths:317")
			var a := j * stride + i
			LapSpy_room_plinths.lap("room_plinths:318")
			var ring: Array[int] = [a, a + 1, a + stride + 1, a + stride]
			LapSpy_room_plinths.lap("room_plinths:319")
			var shade := WayPalette.STONE.darkened(0.18 * GroundWayBuilder.hashed(i, j))
			LapSpy_room_plinths.lap("room_plinths:320")
			RoomCeiling.quad(tool, tops[a], tops[a + 1], tops[a + stride + 1], tops[a + stride], Vector3.UP, shade, Vector2.ZERO)
			LapSpy_room_plinths.lap("room_plinths:321")
			RoomCeiling.quad(tool, feet[a], feet[a + 1], feet[a + stride + 1], feet[a + stride], Vector3.DOWN, shade, Vector2.ZERO)
			LapSpy_room_plinths.lap("room_plinths:322")
			for k: int in ring.size():
				LapSpy_room_plinths.lap("room_plinths:323")
				var p := ring[k]
				LapSpy_room_plinths.lap("room_plinths:324")
				var q := ring[(k + 1) % ring.size()]
				LapSpy_room_plinths.lap("room_plinths:325")
				var mid := Vector2(xs[p % stride] + xs[q % stride], zs[p / stride] + zs[q / stride]) * 0.5
				LapSpy_room_plinths.lap("room_plinths:326")
				if absf(mid.x) == half or absf(mid.y) == half or hole.grow(0.001).has_point(mid):
					LapSpy_room_plinths.lap("room_plinths:327")
					var normal := (tops[q] - tops[p]).cross(Vector3.UP)
					LapSpy_room_plinths.lap("room_plinths:328")
					RoomCeiling.quad(tool, tops[p], tops[q], feet[q], feet[p], -normal, shade, Vector2.ZERO)
	LapSpy_room_plinths.lap("room_plinths:329")
	return GpuReadback.commit(tool)

static func build_gallery(view: MapRoomView, catalogue: MapCatalogue, court: String, gallery: Dictionary, gap: float, size: Vector3, stair := Rect2()) -> void:
	LapSpy_room_plinths.lap("room_plinths:332")
	var layout := catalogue.layout
	LapSpy_room_plinths.lap("room_plinths:333")
	var frame := layout.frame_of(view.id)
	LapSpy_room_plinths.lap("room_plinths:334")
	var bank := court.is_empty()
	LapSpy_room_plinths.lap("room_plinths:335")
	var floor_y := SpaceRead.floor_in_frame(layout, view.id, frame)
	LapSpy_room_plinths.lap("room_plinths:336")
	var rise := INF if bank else floor_y - SpaceRead.floor_in_frame(layout, court, frame)
	LapSpy_room_plinths.lap("room_plinths:337")
	var above := layout.rect_of(view.id)
	LapSpy_room_plinths.lap("room_plinths:338")
	var below := above if bank else layout.rect_of(court)
	LapSpy_room_plinths.lap("room_plinths:339")
	var parts := CaveKit.pillar_parts(TypedRead.text(gallery, "kit"), OverlayKeys.stable_key(catalogue, view.id if bank else court))
	LapSpy_room_plinths.lap("room_plinths:340")
	if parts.is_empty():
		LapSpy_room_plinths.lap("room_plinths:341")
		return
	LapSpy_room_plinths.lap("room_plinths:342")
	var holder := RoomGroundFrame.land_frame(view)
	LapSpy_room_plinths.lap("room_plinths:343")
	var heads: Array[Vector3] = []
	LapSpy_room_plinths.lap("room_plinths:344")
	var inset := below.size * 0.40
	LapSpy_room_plinths.lap("room_plinths:345")
	var well := Rect2()
	LapSpy_room_plinths.lap("room_plinths:346")
	var opening := Rect2()
	LapSpy_room_plinths.lap("room_plinths:347")
	if stair.has_area() or bank:
		LapSpy_room_plinths.lap("room_plinths:348")
		inset = below.size * 0.5 - Vector2.ONE * (GALLERY_SETBACK / Grid.SIZE)
	LapSpy_room_plinths.lap("room_plinths:349")
	if stair.has_area():
		LapSpy_room_plinths.lap("room_plinths:350")
		well = Rect2(stair.position * above.size, stair.size * above.size)
		LapSpy_room_plinths.lap("room_plinths:351")
		var hole := RoomExits.stair_hole(view)
		LapSpy_room_plinths.lap("room_plinths:352")
		opening = well.merge(Rect2(hole.position * above.size, hole.size * above.size))
	LapSpy_room_plinths.lap("room_plinths:353")
	var feet: Array[Vector2] = []
	LapSpy_room_plinths.lap("room_plinths:354")
	for east: float in [-inset.x, inset.x]:
		LapSpy_room_plinths.lap("room_plinths:355")
		for north: float in [-inset.y, inset.y]:
			LapSpy_room_plinths.lap("room_plinths:356")
			var foot := below.get_center() + Vector2(east, north)
			LapSpy_room_plinths.lap("room_plinths:357")
			if above.has_point(foot):
				LapSpy_room_plinths.lap("room_plinths:358")
				feet.append(foot)
	LapSpy_room_plinths.lap("room_plinths:359")
	var corners := feet.size()
	LapSpy_room_plinths.lap("room_plinths:360")
	if stair.has_area():
		LapSpy_room_plinths.lap("room_plinths:361")
		for foot: Vector2 in stair_feet(catalogue, court, above, below):
			LapSpy_room_plinths.lap("room_plinths:362")
			if not feet.has(foot):
				LapSpy_room_plinths.lap("room_plinths:363")
				feet.append(foot)
	LapSpy_room_plinths.lap("room_plinths:364")
	if bank:
		LapSpy_room_plinths.lap("room_plinths:365")
		for sign_value: float in [-1.0, 1.0]:
			LapSpy_room_plinths.lap("room_plinths:366")
			if below.size.x > 1.0:
				LapSpy_room_plinths.lap("room_plinths:367")
				feet.append(below.get_center() + Vector2(0.0, sign_value * inset.y))
			LapSpy_room_plinths.lap("room_plinths:368")
			if below.size.y > 1.0:
				LapSpy_room_plinths.lap("room_plinths:369")
				feet.append(below.get_center() + Vector2(sign_value * inset.x, 0.0))
	LapSpy_room_plinths.lap("room_plinths:370")
	for i: int in range(feet.size()):
		LapSpy_room_plinths.lap("room_plinths:371")
		var drop := rise
		LapSpy_room_plinths.lap("room_plinths:372")
		if bank:
			LapSpy_room_plinths.lap("room_plinths:373")
			drop = floor_y - FrameLandFile.of(catalogue).bed_at(frame, feet[i])
			LapSpy_room_plinths.lap("room_plinths:374")
			if not is_finite(drop) or drop <= gap:
				LapSpy_room_plinths.lap("room_plinths:375")
				continue
			LapSpy_room_plinths.lap("room_plinths:376")
			rise = minf(rise, drop)
		LapSpy_room_plinths.lap("room_plinths:377")
		var offset := (feet[i] - above.get_center()) * Grid.SIZE
		LapSpy_room_plinths.lap("room_plinths:378")
		var column := Node3D.new()
		LapSpy_room_plinths.lap("room_plinths:379")
		column.name = "GalleryColumn" if i < corners else "GalleryPier"
		LapSpy_room_plinths.lap("room_plinths:380")
		column.position = Vector3(offset.x, -drop, -offset.y)
		LapSpy_room_plinths.lap("room_plinths:381")
		MapProps.stand_parts(column, view, parts, drop - gap)
		LapSpy_room_plinths.lap("room_plinths:382")
		if i >= corners and opening.has_area():
			LapSpy_room_plinths.lap("room_plinths:383")
			var base := column.transform * MapProps.extent_of(column)
			LapSpy_room_plinths.lap("room_plinths:384")
			if opening.intersects(Rect2(Vector2(base.position.x, base.position.z), Vector2(base.size.x, base.size.z))):
				LapSpy_room_plinths.lap("room_plinths:385")
				column.free()
				LapSpy_room_plinths.lap("room_plinths:386")
				continue
		LapSpy_room_plinths.lap("room_plinths:387")
		holder.add_child(column, true)
		LapSpy_room_plinths.lap("room_plinths:388")
		heads.append(Vector3(offset.x, -gap, -offset.y))
	LapSpy_room_plinths.lap("room_plinths:389")
	if heads.is_empty():
		LapSpy_room_plinths.lap("room_plinths:390")
		return
	LapSpy_room_plinths.lap("room_plinths:391")
	if bank:
		LapSpy_room_plinths.lap("room_plinths:392")
		var span := above.size * Grid.SIZE
		LapSpy_room_plinths.lap("room_plinths:393")
		dress_landing(holder, Rect2(-span * 0.5, span), span, gap, Rect2(), heads, span, rise - gap, -1)
	LapSpy_room_plinths.lap("room_plinths:394")
	if stair.has_area():
		LapSpy_room_plinths.lap("room_plinths:395")
		MapRoomView.gallery_daylight(holder, (below.get_center() - above.get_center()) * Grid.SIZE, below.size * Grid.SIZE, rise, gap, gallery)
		LapSpy_room_plinths.lap("room_plinths:396")
		var centre := (below.get_center() - above.get_center()) * Vector2(1.0, -1.0) * Grid.SIZE
		LapSpy_room_plinths.lap("room_plinths:397")
		var extent := below.size * Grid.SIZE
		LapSpy_room_plinths.lap("room_plinths:398")
		var daylight := Grid.SIDES.find(TypedRead.text(gallery, "stair_daylight"))
		LapSpy_room_plinths.lap("room_plinths:399")
		var bay := Rect2(centre - extent * 0.5, extent)
		LapSpy_room_plinths.lap("room_plinths:400")
		dress_landing(holder, bay, above.size * Vector2(size.x, size.z), gap, opening, heads, above.size * Grid.SIZE, rise - gap, daylight)
	LapSpy_room_plinths.lap("room_plinths:401")
	brace_gallery(holder, TypedRead.dict(gallery, "brace"), heads, above.size * Vector2(size.x, size.z), rise - gap, well)

const GALLERY_IVORY := Color("fff3d4")
const GALLERY_HONEY := Color("ebca86")
const GALLERY_PATINA := Color("537c77")

const GALLERY_SETBACK := 1.25
const ARCH_CHEEK := 0.39
const CROWN_OUTSET := 0.60

static func stair_feet(catalogue: MapCatalogue, court: String, above: Rect2, below: Rect2) -> Array[Vector2]:
	LapSpy_room_plinths.lap("room_plinths:412")
	var layout := catalogue.layout
	LapSpy_room_plinths.lap("room_plinths:413")
	var frame := layout.frame_of(court)
	LapSpy_room_plinths.lap("room_plinths:414")
	var inset := GALLERY_SETBACK / Grid.SIZE
	LapSpy_room_plinths.lap("room_plinths:415")
	var rim := above.grow(-inset)
	LapSpy_room_plinths.lap("room_plinths:416")
	var feet: Array[Vector2] = []
	LapSpy_room_plinths.lap("room_plinths:417")
	for room: String in layout.taken_by(below, frame, layout.storey_of(court) - 1):
		LapSpy_room_plinths.lap("room_plinths:418")
		if gallery_at(catalogue, court, room, true).is_empty():
			LapSpy_room_plinths.lap("room_plinths:419")
			continue
		LapSpy_room_plinths.lap("room_plinths:420")
		var support := layout.rect_of(room).grow(-inset)
		LapSpy_room_plinths.lap("room_plinths:421")
		for x: float in [support.position.x, support.end.x]:
			LapSpy_room_plinths.lap("room_plinths:422")
			for y: float in [support.position.y, support.end.y]:
				LapSpy_room_plinths.lap("room_plinths:423")
				var foot := Vector2(x, y)
				LapSpy_room_plinths.lap("room_plinths:424")
				if not rim.grow(0.001).has_point(foot) or rim.grow(-0.001).has_point(foot):
					LapSpy_room_plinths.lap("room_plinths:425")
					continue
				LapSpy_room_plinths.lap("room_plinths:426")
				feet.append(foot)
	LapSpy_room_plinths.lap("room_plinths:427")
	return feet

static func distant_gallery(catalogue: MapCatalogue, upper: String, lower: String, stair: bool) -> MeshInstance3D:
	LapSpy_room_plinths.lap("room_plinths:430")
	var layout := catalogue.layout
	LapSpy_room_plinths.lap("room_plinths:431")
	var frame := layout.frame_of(lower)
	LapSpy_room_plinths.lap("room_plinths:432")
	var above := layout.rect_of(upper)
	LapSpy_room_plinths.lap("room_plinths:433")
	var below := layout.rect_of(lower)
	LapSpy_room_plinths.lap("room_plinths:434")
	var rise := SpaceRead.floor_in_frame(layout, upper, frame) - SpaceRead.floor_in_frame(layout, lower, frame)
	LapSpy_room_plinths.lap("room_plinths:435")
	var gap := terrace_gap(catalogue, upper, [])
	LapSpy_room_plinths.lap("room_plinths:436")
	if gap <= 0.0 or rise <= gap:
		LapSpy_room_plinths.lap("room_plinths:437")
		return null
	LapSpy_room_plinths.lap("room_plinths:438")
	var surface := SurfaceTool.new()
	LapSpy_room_plinths.lap("room_plinths:439")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_plinths.lap("room_plinths:440")
	surface.set_color(GALLERY_IVORY)
	LapSpy_room_plinths.lap("room_plinths:441")
	surface.set_uv(Vector2.ZERO)
	LapSpy_room_plinths.lap("room_plinths:442")
	var shift := (above.get_center() - below.get_center()) * Grid.SIZE
	LapSpy_room_plinths.lap("room_plinths:443")
	var deck := Vector3(shift.x, rise - gap * 0.5, -shift.y)
	LapSpy_room_plinths.lap("room_plinths:444")
	HouseKitCrown.append_box(surface, Vector3(above.size.x * Grid.SIZE, gap, above.size.y * Grid.SIZE), Transform3D(Basis.IDENTITY, deck))
	LapSpy_room_plinths.lap("room_plinths:445")
	var span := below.size * Grid.SIZE
	LapSpy_room_plinths.lap("room_plinths:446")
	var inset := span * 0.5 - Vector2.ONE * GALLERY_SETBACK if stair else span * 0.40
	LapSpy_room_plinths.lap("room_plinths:447")
	var heads: Array[Vector3] = []
	LapSpy_room_plinths.lap("room_plinths:448")
	for x: float in [-inset.x, inset.x]:
		LapSpy_room_plinths.lap("room_plinths:449")
		for z: float in [-inset.y, inset.y]:
			LapSpy_room_plinths.lap("room_plinths:450")
			heads.append(Vector3(x, rise - gap, z))
	LapSpy_room_plinths.lap("room_plinths:451")
	if stair:
		LapSpy_room_plinths.lap("room_plinths:452")
		for foot: Vector2 in stair_feet(catalogue, lower, above, below):
			LapSpy_room_plinths.lap("room_plinths:453")
			var offset := (foot - below.get_center()) * Grid.SIZE
			LapSpy_room_plinths.lap("room_plinths:454")
			var head := Vector3(offset.x, rise - gap, -offset.y)
			LapSpy_room_plinths.lap("room_plinths:455")
			if not heads.has(head):
				LapSpy_room_plinths.lap("room_plinths:456")
				heads.append(head)
	LapSpy_room_plinths.lap("room_plinths:457")
	for head: Vector3 in heads:
		LapSpy_room_plinths.lap("room_plinths:458")
		var centre := head - Vector3.UP * head.y * 0.5
		LapSpy_room_plinths.lap("room_plinths:459")
		HouseKitCrown.append_box(surface, Vector3(0.64, head.y, 0.64), Transform3D(Basis.IDENTITY, centre))
		LapSpy_room_plinths.lap("room_plinths:460")
		HouseKitCrown.append_box(surface, Vector3(1.13, 0.48, 1.13), Transform3D(Basis.IDENTITY, head - Vector3.UP * 0.24))
	LapSpy_room_plinths.lap("room_plinths:461")
	if stair:
		LapSpy_room_plinths.lap("room_plinths:462")
		var daylight := Grid.SIDES.find(TypedRead.text(frame_gallery(frame), "stair_daylight"))
		LapSpy_room_plinths.lap("room_plinths:463")
		landing_arcade(surface, heads, span, rise - gap, Rect2(), daylight, true)
	LapSpy_room_plinths.lap("room_plinths:464")
	var node := MeshInstance3D.new()
	LapSpy_room_plinths.lap("room_plinths:465")
	node.mesh = GpuReadback.commit(surface)
	LapSpy_room_plinths.lap("room_plinths:466")
	node.material_override = MaterialLibrary.standard(Color.WHITE, 0.82, MaterialLibrary.VERTEX_COLOURS)
	LapSpy_room_plinths.lap("room_plinths:467")
	return node

static func landing_arcade(surface: SurfaceTool, heads: Array[Vector3], extent: Vector2, height: float, clear: Rect2, daylight: int, distant := false) -> void:
	LapSpy_room_plinths.lap("room_plinths:470")
	var spring := minf(1.63, height - 2.5)
	LapSpy_room_plinths.lap("room_plinths:471")
	if spring < 0.75:
		LapSpy_room_plinths.lap("room_plinths:472")
		return
	LapSpy_room_plinths.lap("room_plinths:473")
	for side: int in range(Grid.SIDES.size()):
		LapSpy_room_plinths.lap("room_plinths:474")
		var normal := RectIndex.side_normal(side)
		LapSpy_room_plinths.lap("room_plinths:475")
		var along := normal.cross(Vector3.UP)
		LapSpy_room_plinths.lap("room_plinths:476")
		var edge := extent.dot(Vector2(normal.x, normal.z).abs()) * 0.5 - GALLERY_SETBACK
		LapSpy_room_plinths.lap("room_plinths:477")
		var seats: Array[float] = []
		LapSpy_room_plinths.lap("room_plinths:478")
		for head: Vector3 in heads:
			LapSpy_room_plinths.lap("room_plinths:479")
			if is_equal_approx(head.dot(normal), edge):
				LapSpy_room_plinths.lap("room_plinths:480")
				seats.append(head.dot(along))
		LapSpy_room_plinths.lap("room_plinths:481")
		seats.sort()
		LapSpy_room_plinths.lap("room_plinths:482")
		for i: int in range(1, seats.size()):
			LapSpy_room_plinths.lap("room_plinths:483")
			var start := normal * edge + along * seats[i - 1]
			LapSpy_room_plinths.lap("room_plinths:484")
			var finish := normal * edge + along * seats[i]
			LapSpy_room_plinths.lap("room_plinths:485")
			var area := Rect2(Vector2(start.x, start.z), Vector2.ZERO).expand(Vector2(finish.x, finish.z))
			LapSpy_room_plinths.lap("room_plinths:486")
			var outset := CROWN_OUTSET if side == daylight else 0.0
			LapSpy_room_plinths.lap("room_plinths:487")
			if area.merge(Rect2(area.position + Vector2(normal.x, normal.z) * outset, area.size)).grow(ARCH_CHEEK).intersects(clear):
				LapSpy_room_plinths.lap("room_plinths:488")
				continue
			LapSpy_room_plinths.lap("room_plinths:489")
			var crown := 0.18 if side == daylight else 0.44
			LapSpy_room_plinths.lap("room_plinths:490")
			if distant:
				LapSpy_room_plinths.lap("room_plinths:491")
				var lift := Vector3.UP * height
				LapSpy_room_plinths.lap("room_plinths:492")
				landing_arch(surface, start + lift, finish + lift, normal, spring, crown, outset, true)
			else:
				LapSpy_room_plinths.lap("room_plinths:494")
				landing_arch(surface, start, finish, normal, spring, crown, outset)

static func landing_arch(surface: SurfaceTool, start: Vector3, finish: Vector3, normal: Vector3, spring: float, crown: float, outset: float, distant := false) -> void:
	LapSpy_room_plinths.lap("room_plinths:497")
	var count := 8 if distant else 24
	LapSpy_room_plinths.lap("room_plinths:498")
	var axis := (finish - start).normalized()
	LapSpy_room_plinths.lap("room_plinths:499")
	var bed := normal * 0.28
	LapSpy_room_plinths.lap("room_plinths:500")
	var cheek := normal * 0.34
	LapSpy_room_plinths.lap("room_plinths:501")
	for foot: Vector3 in [start, finish]:
		LapSpy_room_plinths.lap("room_plinths:502")
		var stem := foot + Vector3.DOWN * spring
		LapSpy_room_plinths.lap("room_plinths:503")
		var face := -axis if foot == start else axis
		LapSpy_room_plinths.lap("room_plinths:504")
		RoomCeiling.quad(surface, foot - cheek, foot + cheek, stem + bed, stem - bed, face, GALLERY_IVORY, Vector2.ZERO)
	LapSpy_room_plinths.lap("room_plinths:505")
	var a := start
	LapSpy_room_plinths.lap("room_plinths:506")
	var drop := spring
	LapSpy_room_plinths.lap("room_plinths:507")
	for i: int in range(1, count + 1):
		LapSpy_room_plinths.lap("room_plinths:508")
		var angle := PI * i / count
		LapSpy_room_plinths.lap("room_plinths:509")
		var b := start.lerp(finish, (1.0 - cos(angle)) * 0.5) + normal * (outset * sin(angle) * sin(angle))
		LapSpy_room_plinths.lap("room_plinths:510")
		var next := spring - (spring - crown) * sin(angle)
		LapSpy_room_plinths.lap("room_plinths:511")
		var low := a + Vector3.DOWN * drop
		LapSpy_room_plinths.lap("room_plinths:512")
		var high := b + Vector3.DOWN * next
		LapSpy_room_plinths.lap("room_plinths:513")
		RoomCeiling.quad(surface, low - bed, low + bed, high + bed, high - bed, Vector3.DOWN, GALLERY_IVORY, Vector2.ZERO)
		LapSpy_room_plinths.lap("room_plinths:514")
		for side: float in [-1.0, 1.0]:
			LapSpy_room_plinths.lap("room_plinths:515")
			var face := normal * side
			LapSpy_room_plinths.lap("room_plinths:516")
			var left := low + face * 0.28
			LapSpy_room_plinths.lap("room_plinths:517")
			var right := high + face * 0.28
			LapSpy_room_plinths.lap("room_plinths:518")
			if distant:
				LapSpy_room_plinths.lap("room_plinths:519")
				RoomCeiling.quad(surface, left, right, b + face * 0.34, a + face * 0.34, face, GALLERY_IVORY, Vector2.ZERO)
				LapSpy_room_plinths.lap("room_plinths:520")
				continue
			LapSpy_room_plinths.lap("room_plinths:521")
			for step: Vector2 in [Vector2(0.045, 0.36), Vector2(0.085, ARCH_CHEEK), Vector2(0.11, 0.34), Vector2(0.14, 0.34)]:
				LapSpy_room_plinths.lap("room_plinths:522")
				var offset := face * step.y + Vector3.UP * step.x
				LapSpy_room_plinths.lap("room_plinths:523")
				var tint := GALLERY_IVORY
				LapSpy_room_plinths.lap("room_plinths:524")
				if is_equal_approx(step.x, 0.085):
					LapSpy_room_plinths.lap("room_plinths:525")
					tint = GALLERY_HONEY
				elif is_equal_approx(step.x, 0.11):
					LapSpy_room_plinths.lap("room_plinths:527")
					tint = GALLERY_PATINA
				LapSpy_room_plinths.lap("room_plinths:528")
				RoomCeiling.quad(surface, left, right, high + offset, low + offset, face, tint, Vector2.ZERO)
				LapSpy_room_plinths.lap("room_plinths:529")
				left = low + offset
				LapSpy_room_plinths.lap("room_plinths:530")
				right = high + offset
			LapSpy_room_plinths.lap("room_plinths:531")
			var stone := GALLERY_IVORY if i % 2 == 1 else Color("f5e5c4")
			LapSpy_room_plinths.lap("room_plinths:532")
			RoomCeiling.quad(surface, left, right, b + face * 0.34, a + face * 0.34, face, stone, Vector2.ZERO)
		LapSpy_room_plinths.lap("room_plinths:533")
		a = b
		LapSpy_room_plinths.lap("room_plinths:534")
		drop = next

static func dress_landing(holder: Node3D, bay: Rect2, span: Vector2, gap: float, opening: Rect2, heads: Array[Vector3], extent: Vector2, height: float, daylight: int) -> void:
	LapSpy_room_plinths.lap("room_plinths:537")
	var slab := Rect2(-span * 0.5, span)
	LapSpy_room_plinths.lap("room_plinths:538")
	var surface := SurfaceTool.new()
	LapSpy_room_plinths.lap("room_plinths:539")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_plinths.lap("room_plinths:540")
	var clear := opening.grow(0.06) if opening.has_area() else Rect2()
	LapSpy_room_plinths.lap("room_plinths:541")
	var ceiling := slab.intersection(bay)
	LapSpy_room_plinths.lap("room_plinths:542")
	var made := false
	LapSpy_room_plinths.lap("room_plinths:543")
	for part: Rect2 in RectCut.less(ceiling, clear):
		LapSpy_room_plinths.lap("room_plinths:544")
		if minf(part.size.x, part.size.y) > 0.9:
			LapSpy_room_plinths.lap("room_plinths:545")
			landing_panel(surface, part.grow(-0.09))
			LapSpy_room_plinths.lap("room_plinths:546")
			made = true
	LapSpy_room_plinths.lap("room_plinths:547")
	if not made:
		LapSpy_room_plinths.lap("room_plinths:548")
		return
	LapSpy_room_plinths.lap("room_plinths:549")
	for side: int in range(Grid.SIDES.size()):
		LapSpy_room_plinths.lap("room_plinths:550")
		var normal := RectIndex.side_normal(side)
		LapSpy_room_plinths.lap("room_plinths:551")
		var outward := Vector2(normal.x, normal.z)
		LapSpy_room_plinths.lap("room_plinths:552")
		var mask := outward.abs()
		LapSpy_room_plinths.lap("room_plinths:553")
		var strip := (Vector2.ONE - mask) * span + mask * 0.01
		LapSpy_room_plinths.lap("room_plinths:554")
		var rim := outward * (span - strip) * 0.5
		LapSpy_room_plinths.lap("room_plinths:555")
		var face := ceiling.intersection(Rect2(rim - strip * 0.5, strip))
		LapSpy_room_plinths.lap("room_plinths:556")
		if not face.has_area():
			LapSpy_room_plinths.lap("room_plinths:557")
			continue
		LapSpy_room_plinths.lap("room_plinths:558")
		for edge: Rect2 in RectCut.less(face, clear):
			LapSpy_room_plinths.lap("room_plinths:559")
			var along := normal.cross(Vector3.UP)
			LapSpy_room_plinths.lap("room_plinths:560")
			var width := edge.size.dot(Vector2(along.x, along.z).abs())
			LapSpy_room_plinths.lap("room_plinths:561")
			if width > 0.4:
				LapSpy_room_plinths.lap("room_plinths:562")
				var centre := edge.get_center()
				LapSpy_room_plinths.lap("room_plinths:563")
				landing_frieze(surface, Vector3(centre.x, 0.0, centre.y) + normal * 0.005, normal, along, width, gap + TERRACE_TOP)
	LapSpy_room_plinths.lap("room_plinths:564")
	landing_arcade(surface, heads, extent, height, clear, daylight)
	LapSpy_room_plinths.lap("room_plinths:565")
	var ribs := tracery(surface)
	LapSpy_room_plinths.lap("room_plinths:566")
	ribs.position = Vector3.DOWN * gap
	LapSpy_room_plinths.lap("room_plinths:567")
	holder.add_child(ribs)

static func tracery(surface: SurfaceTool) -> MeshInstance3D:
	LapSpy_room_plinths.lap("room_plinths:570")
	var ribs := MeshInstance3D.new()
	LapSpy_room_plinths.lap("room_plinths:571")
	ribs.name = "GalleryTracery"
	LapSpy_room_plinths.lap("room_plinths:572")
	ribs.mesh = GpuReadback.commit(surface)
	LapSpy_room_plinths.lap("room_plinths:573")
	ribs.material_override = MaterialLibrary.standard(Color.WHITE, 0.82, MaterialLibrary.VERTEX_COLOURS)
	LapSpy_room_plinths.lap("room_plinths:574")
	return ribs

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_room_plinths.lap("room_plinths:577")
	var surface := SurfaceTool.new()
	LapSpy_room_plinths.lap("room_plinths:578")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_plinths.lap("room_plinths:579")
	landing_panel(surface, Rect2(-2.0, -2.0, 4.0, 4.0))
	LapSpy_room_plinths.lap("room_plinths:580")
	return [{"piece": tracery(surface)}]

static func landing_panel(surface: SurfaceTool, panel: Rect2) -> void:
	LapSpy_room_plinths.lap("room_plinths:583")
	var centre := panel.get_center()
	LapSpy_room_plinths.lap("room_plinths:584")
	var origin := Vector3(centre.x, 0.0, centre.y)
	LapSpy_room_plinths.lap("room_plinths:585")
	var axis := Vector3.RIGHT if panel.size.x > panel.size.y else Vector3.BACK
	LapSpy_room_plinths.lap("room_plinths:586")
	var across := axis.cross(Vector3.UP)
	LapSpy_room_plinths.lap("room_plinths:587")
	var length := maxf(panel.size.x, panel.size.y)
	LapSpy_room_plinths.lap("room_plinths:588")
	var breadth := minf(panel.size.x, panel.size.y)
	LapSpy_room_plinths.lap("room_plinths:589")
	var rows := ceili(breadth / 5.5)
	LapSpy_room_plinths.lap("room_plinths:590")
	var width := breadth / rows
	LapSpy_room_plinths.lap("room_plinths:591")
	for i: int in range(rows):
		LapSpy_room_plinths.lap("room_plinths:592")
		var mid := origin + across * (width * (i + 0.5) - breadth * 0.5)
		LapSpy_room_plinths.lap("room_plinths:593")
		landing_bay(surface, mid, axis, across, length, width)

static func landing_bay(surface: SurfaceTool, origin: Vector3, axis: Vector3, across: Vector3, length: float, width: float) -> void:
	LapSpy_room_plinths.lap("room_plinths:596")
	var count := ceili(length / 5.5)
	LapSpy_room_plinths.lap("room_plinths:597")
	var step := length / count
	LapSpy_room_plinths.lap("room_plinths:598")
	for sign_: float in [-1.0, 1.0]:
		LapSpy_room_plinths.lap("room_plinths:599")
		var edge := origin + across * (width * 0.5 - 0.09) * sign_
		LapSpy_room_plinths.lap("room_plinths:600")
		landing_rib(surface, edge - axis * length * 0.5, edge + axis * length * 0.5, across * 0.08, across * 0.08)
	LapSpy_room_plinths.lap("room_plinths:601")
	for i: int in range(count):
		LapSpy_room_plinths.lap("room_plinths:602")
		var mid := origin + axis * (step * (i + 0.5) - length * 0.5)
		LapSpy_room_plinths.lap("room_plinths:603")
		for sign_: float in [-1.0, 1.0]:
			LapSpy_room_plinths.lap("room_plinths:604")
			var bow := across * (width * 0.5 - 0.22) * sign_
			LapSpy_room_plinths.lap("room_plinths:605")
			var a := mid - axis * step * 0.48 + across * 0.005 * sign_
			LapSpy_room_plinths.lap("room_plinths:606")
			var start := across * 0.005
			LapSpy_room_plinths.lap("room_plinths:607")
			for j: int in range(1, 9):
				LapSpy_room_plinths.lap("room_plinths:608")
				var t := j * 0.125
				LapSpy_room_plinths.lap("room_plinths:609")
				var b := mid + axis * (step * 0.96 * (t - 0.5)) + bow * (4.0 * t * (1.0 - t)) + across * 0.005 * sign_
				LapSpy_room_plinths.lap("room_plinths:610")
				var normal := (across * (step * 0.96) - axis * (width - 0.44) * sign_ * (2.0 - 4.0 * t)).normalized()
				LapSpy_room_plinths.lap("room_plinths:611")
				var end := across * 0.005 if j == 8 else normal * 0.05
				LapSpy_room_plinths.lap("room_plinths:612")
				landing_rib(surface, a, b, start, end)
				LapSpy_room_plinths.lap("room_plinths:613")
				start = end
				LapSpy_room_plinths.lap("room_plinths:614")
				a = b

static func landing_rib(surface: SurfaceTool, a: Vector3, b: Vector3, start: Vector3, end: Vector3) -> void:
	LapSpy_room_plinths.lap("room_plinths:617")
	var depth := Vector3.DOWN * 0.062
	LapSpy_room_plinths.lap("room_plinths:618")
	for side: float in [-1.0, 1.0]:
		LapSpy_room_plinths.lap("room_plinths:619")
		var left := start * side
		LapSpy_room_plinths.lap("room_plinths:620")
		var right := end * side
		LapSpy_room_plinths.lap("room_plinths:621")
		RoomCeiling.quad(surface, a + left, b + right, b + right * 0.42 + depth, a + left * 0.42 + depth, Vector3.DOWN, GALLERY_IVORY, Vector2.ZERO)
	LapSpy_room_plinths.lap("room_plinths:622")
	RoomCeiling.quad(surface, a + depth - start * 0.42, b + depth - end * 0.42, b + depth + end * 0.42, a + depth + start * 0.42, Vector3.DOWN, GALLERY_PATINA, Vector2.ZERO)

static func landing_frieze(surface: SurfaceTool, centre: Vector3, normal: Vector3, along: Vector3, length: float, height: float) -> void:
	LapSpy_room_plinths.lap("room_plinths:625")
	var foot := centre - along * length * 0.5
	LapSpy_room_plinths.lap("room_plinths:626")
	var run := along * length
	LapSpy_room_plinths.lap("room_plinths:627")
	var up := Vector3.UP * height
	LapSpy_room_plinths.lap("room_plinths:628")
	var a := foot
	LapSpy_room_plinths.lap("room_plinths:629")
	for profile: Vector2 in [Vector2(0.12, 0.045), Vector2(0.22, 0.045), Vector2(0.29, 0.014), Vector2(0.71, 0.014), Vector2(0.78, 0.045), Vector2(0.88, 0.045), Vector2(1.0, 0.0)]:
		LapSpy_room_plinths.lap("room_plinths:630")
		var b := foot + up * profile.x + normal * profile.y
		LapSpy_room_plinths.lap("room_plinths:631")
		var tint := GALLERY_PATINA if is_equal_approx(profile.x, 0.71) else GALLERY_IVORY
		LapSpy_room_plinths.lap("room_plinths:632")
		RoomCeiling.quad(surface, a, a + run, b + run, b, normal, tint, Vector2.ZERO)
		LapSpy_room_plinths.lap("room_plinths:633")
		a = b
	LapSpy_room_plinths.lap("room_plinths:634")
	var count := ceili(length / 0.95)
	LapSpy_room_plinths.lap("room_plinths:635")
	for i: int in range(count):
		LapSpy_room_plinths.lap("room_plinths:636")
		var root := foot + run * ((i + 0.5) / count) + up * 0.33 + normal * 0.015
		LapSpy_room_plinths.lap("room_plinths:637")
		for side: float in [-1.0, 1.0]:
			LapSpy_room_plinths.lap("room_plinths:638")
			var stem := run * (0.44 * side / count) + up * 0.34
			LapSpy_room_plinths.lap("room_plinths:639")
			var tip := root + stem
			LapSpy_room_plinths.lap("room_plinths:640")
			var middle := root + stem * 0.5
			LapSpy_room_plinths.lap("room_plinths:641")
			var ridge := middle + normal * 0.022
			LapSpy_room_plinths.lap("room_plinths:642")
			for turn: float in [-1.0, 1.0]:
				LapSpy_room_plinths.lap("room_plinths:643")
				var shoulder := middle + up * (0.14 * turn)
				LapSpy_room_plinths.lap("room_plinths:644")
				var tint := GALLERY_IVORY if turn > 0 else GALLERY_HONEY
				LapSpy_room_plinths.lap("room_plinths:645")
				RoomCeiling.triangle(surface, root, ridge, shoulder, normal, tint, Vector2.ZERO)
				LapSpy_room_plinths.lap("room_plinths:646")
				RoomCeiling.triangle(surface, tip, ridge, shoulder, normal, tint, Vector2.ZERO)

static func brace_gallery(holder: Node3D, brace: Dictionary, heads: Array[Vector3], span: Vector2, height: float, well: Rect2) -> void:
	LapSpy_room_plinths.lap("room_plinths:649")
	if brace.is_empty() or heads.is_empty():
		LapSpy_room_plinths.lap("room_plinths:650")
		return
	LapSpy_room_plinths.lap("room_plinths:651")
	var spec := TypedRead.dict(TypedRead.dict(HouseKitParts.table(), "pieces"), TypedRead.text(brace, "slot"))
	LapSpy_room_plinths.lap("room_plinths:652")
	var mesh := HouseKitParts.piece_mesh(spec)
	LapSpy_room_plinths.lap("room_plinths:653")
	if mesh == null or ModelMeshes.is_stand_in(mesh):
		LapSpy_room_plinths.lap("room_plinths:654")
		return
	LapSpy_room_plinths.lap("room_plinths:655")
	var bounds := mesh.get_aabb()
	LapSpy_room_plinths.lap("room_plinths:656")
	var made := HouseKitParts.triple(TypedRead.arr(spec, "made"))
	LapSpy_room_plinths.lap("room_plinths:657")
	var drop := minf(made.y, height - 2.5)
	LapSpy_room_plinths.lap("room_plinths:658")
	if not bounds.has_volume() or drop <= 0.0:
		LapSpy_room_plinths.lap("room_plinths:659")
		return
	LapSpy_room_plinths.lap("room_plinths:660")
	var root := Vector3(0.0, bounds.end.y, bounds.position.z)
	LapSpy_room_plinths.lap("room_plinths:661")
	var stem_offset := 0.18
	LapSpy_room_plinths.lap("room_plinths:662")
	var poses: Array[Transform3D] = []
	LapSpy_room_plinths.lap("room_plinths:663")
	for head: Vector3 in heads:
		LapSpy_room_plinths.lap("room_plinths:664")
		for side: int in range(Grid.SIDES.size()):
			LapSpy_room_plinths.lap("room_plinths:665")
			var normal := RectIndex.side_normal(side)
			LapSpy_room_plinths.lap("room_plinths:666")
			var edge := span.dot(Vector2(absf(normal.x), absf(normal.z))) * 0.5 - head.dot(normal)
			LapSpy_room_plinths.lap("room_plinths:667")
			var reach := minf(made.z, edge - stem_offset - 0.04)
			LapSpy_room_plinths.lap("room_plinths:668")
			if not HouseKitParts.within(Vector3(made.x, drop, reach), TypedRead.arr(spec, "size")):
				LapSpy_room_plinths.lap("room_plinths:669")
				continue
			LapSpy_room_plinths.lap("room_plinths:670")
			var scale := Vector3(1.0, drop / bounds.size.y, reach / bounds.size.z)
			LapSpy_room_plinths.lap("room_plinths:671")
			var axes := Basis(Vector3.UP, CaveKit.facing(normal)) * Basis.from_scale(scale)
			LapSpy_room_plinths.lap("room_plinths:672")
			var pose := Transform3D(axes, head + normal * stem_offset - axes * root)
			LapSpy_room_plinths.lap("room_plinths:673")
			if well.has_area():
				LapSpy_room_plinths.lap("room_plinths:674")
				var box := pose * bounds
				LapSpy_room_plinths.lap("room_plinths:675")
				if well.intersects(Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))):
					LapSpy_room_plinths.lap("room_plinths:676")
					continue
			LapSpy_room_plinths.lap("room_plinths:677")
			poses.append(pose)
	LapSpy_room_plinths.lap("room_plinths:678")
	if poses.is_empty():
		LapSpy_room_plinths.lap("room_plinths:679")
		return
	LapSpy_room_plinths.lap("room_plinths:680")
	var batch := MultiMesh.new()
	LapSpy_room_plinths.lap("room_plinths:681")
	batch.transform_format = MultiMesh.TRANSFORM_3D
	LapSpy_room_plinths.lap("room_plinths:682")
	batch.mesh = mesh
	LapSpy_room_plinths.lap("room_plinths:683")
	batch.instance_count = poses.size()
	LapSpy_room_plinths.lap("room_plinths:684")
	for i: int in range(poses.size()):
		LapSpy_room_plinths.lap("room_plinths:685")
		batch.set_instance_transform(i, poses[i])
	LapSpy_room_plinths.lap("room_plinths:686")
	var node := DrawReach.batch(batch, FarLevels.bias_of(poses))
	LapSpy_room_plinths.lap("room_plinths:687")
	node.name = "GalleryBraces"
	LapSpy_room_plinths.lap("room_plinths:688")
	node.material_override = HouseKitCrown.shared_crown_material(TypedRead.text(brace, "material"), TypedRead.text(brace, "colour"))
	LapSpy_room_plinths.lap("room_plinths:689")
	BatchPoses.keep(node, poses)
	LapSpy_room_plinths.lap("room_plinths:690")
	holder.add_child(node)

## The slab (terrace_slab(), fit_slab()) drawn round `hole`, the opening a way down cuts in the room's floor (RoomExits.stair_hole(), the
## one opening the floor, a tree's deck and this slab leave): one mesh of the boxes round it, the slab's node and place kept. Left whole where
## the hole misses it. FIX.879: 106703 Creaking Boughs, up a tree over a room inside its trunk, stood on this slab under its deck, and the
## slab's pale top filled the deck's opening, a flat untextured square where the slope goes down.
static func open_over(slab: MeshInstance3D, hole: Rect2) -> void:
	LapSpy_room_plinths.lap("room_plinths:697")
	var box: BoxMesh = slab.mesh as BoxMesh
	LapSpy_room_plinths.lap("room_plinths:698")
	if box == null or not hole.has_area():
		LapSpy_room_plinths.lap("room_plinths:699")
		return
	LapSpy_room_plinths.lap("room_plinths:700")
	var whole := Rect2(slab.position.x - box.size.x * 0.5, slab.position.z - box.size.z * 0.5, box.size.x, box.size.z)
	LapSpy_room_plinths.lap("room_plinths:701")
	if not whole.intersects(hole):
		LapSpy_room_plinths.lap("room_plinths:702")
		return
	LapSpy_room_plinths.lap("room_plinths:703")
	var surface := SurfaceTool.new()
	LapSpy_room_plinths.lap("room_plinths:704")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_plinths.lap("room_plinths:705")
	for part: Rect2 in RectCut.less(whole, hole):
		LapSpy_room_plinths.lap("room_plinths:706")
		if part.size.x < 0.01 or part.size.y < 0.01:
			LapSpy_room_plinths.lap("room_plinths:707")
			continue
		LapSpy_room_plinths.lap("room_plinths:708")
		var piece: BoxMesh = ShapeLibrary.make_box(Vector3(part.size.x, box.size.y, part.size.y))
		LapSpy_room_plinths.lap("room_plinths:709")
		var centre: Vector2 = part.get_center()
		LapSpy_room_plinths.lap("room_plinths:710")
		GpuReadback.append(surface, piece, 0, Transform3D(Basis.IDENTITY, Vector3(centre.x - slab.position.x, 0.0, centre.y - slab.position.z)))
	LapSpy_room_plinths.lap("room_plinths:711")
	slab.mesh = GpuReadback.made(surface)

## How much of a room's rectangle another of the storey under it, or of its own, may cover and still stand beside it
## rather than under it (reaches_over()): a sliver across their shared side.
const REACH_SHARE: float = 0.25

## Whether room `other` only reaches over a sliver of room `id`'s rectangle in `frame` (less than REACH_SHARE of it),
## across a side: the street room a wall room of Caras Galadhon's ring meets over and under by its way down (FIX.212).
static func reaches_over(layout: MapLayout, id: String, other: String, frame: StringName) -> bool:
	LapSpy_room_plinths.lap("room_plinths:720")
	var rect: Rect2 = layout.rect_in(id, frame)
	LapSpy_room_plinths.lap("room_plinths:721")
	var shared: Rect2 = rect.intersection(layout.rect_in(other, frame))
	LapSpy_room_plinths.lap("room_plinths:722")
	return shared.get_area() < REACH_SHARE * rect.get_area()

## Whether a slab of earth under room `id`, a room of a miniature drawn in another frame, would stand in a drawn room of
## that frame (terrace_gap()): one on the storey it is drawn on, of no space of its own, covering more than a sliver of it.
static func buries_drawn(catalogue: MapCatalogue, layout: MapLayout, id: String) -> bool:
	LapSpy_room_plinths.lap("room_plinths:727")
	var drawn_in: StringName = layout.frame_of(id)
	LapSpy_room_plinths.lap("room_plinths:728")
	var own: StringName = layout.space_of(id)
	LapSpy_room_plinths.lap("room_plinths:729")
	if drawn_in == own:
		LapSpy_room_plinths.lap("room_plinths:730")
		return false
	LapSpy_room_plinths.lap("room_plinths:731")
	for other: String in layout.taken_by(layout.rect_of(id), drawn_in, layout.storey_of(id), [id]):
		LapSpy_room_plinths.lap("room_plinths:732")
		if layout.space_of(other) != own and catalogue.drawn(other) and not reaches_over(layout, id, other, drawn_in):
			LapSpy_room_plinths.lap("room_plinths:733")
			return true
	LapSpy_room_plinths.lap("room_plinths:734")
	return false

## The part of an earth wall room's rectangle its slab of earth stands under (build_terrace()), in cells of its frame:
## the rectangle, cut back off any room of the storey under it that reaches over a sliver of it (reaches_over()), so the
## earth stops at that room's side rather than standing inside it.
static func earth_slab_rect(layout: MapLayout, id: String) -> Rect2:
	LapSpy_room_plinths.lap("room_plinths:740")
	var frame: StringName = layout.space_of(id)
	LapSpy_room_plinths.lap("room_plinths:741")
	var rect: Rect2 = layout.rect_in(id, frame)
	LapSpy_room_plinths.lap("room_plinths:742")
	var cut: Rect2 = rect
	LapSpy_room_plinths.lap("room_plinths:743")
	for other: String in layout.taken_by(rect, frame, layout.cell_of(id).z - 1):
		LapSpy_room_plinths.lap("room_plinths:744")
		var shared: Rect2 = rect.intersection(layout.rect_in(other, frame))
		LapSpy_room_plinths.lap("room_plinths:745")
		if not reaches_over(layout, id, other, frame):
			LapSpy_room_plinths.lap("room_plinths:746")
			continue
		# Off the side the sliver lies along: the one it spans the whole of.
		LapSpy_room_plinths.lap("room_plinths:748")
		if shared.size.x >= shared.size.y:
			LapSpy_room_plinths.lap("room_plinths:749")
			if is_equal_approx(shared.position.y, cut.position.y):
				LapSpy_room_plinths.lap("room_plinths:750")
				cut = Rect2(cut.position.x, shared.end.y, cut.size.x, cut.end.y - shared.end.y)
			else:
				LapSpy_room_plinths.lap("room_plinths:752")
				cut.size.y = shared.position.y - cut.position.y
		else:
			LapSpy_room_plinths.lap("room_plinths:754")
			if is_equal_approx(shared.position.x, cut.position.x):
				LapSpy_room_plinths.lap("room_plinths:755")
				cut = Rect2(shared.end.x, cut.position.y, cut.end.x - shared.end.x, cut.size.y)
			else:
				LapSpy_room_plinths.lap("room_plinths:757")
				cut.size.x = shared.position.x - cut.position.x
	LapSpy_room_plinths.lap("room_plinths:758")
	return cut

## Moves and shapes a slab (terrace_slab(), a cell across in the view's Ground, which is drawn stretched as the room
## is) over `part`, a part of room `id`'s rectangle in cells of its frame (x east, y north; the view's z is south).
static func fit_slab(slab: MeshInstance3D, layout: MapLayout, id: String, part: Rect2) -> void:
	LapSpy_room_plinths.lap("room_plinths:763")
	var rect: Rect2 = layout.rect_in(id, layout.space_of(id))
	LapSpy_room_plinths.lap("room_plinths:764")
	if part.is_equal_approx(rect) or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		LapSpy_room_plinths.lap("room_plinths:765")
		return
	LapSpy_room_plinths.lap("room_plinths:766")
	var box: BoxMesh = slab.mesh as BoxMesh
	LapSpy_room_plinths.lap("room_plinths:767")
	box.size = Vector3(box.size.x * part.size.x / rect.size.x, box.size.y, box.size.z * part.size.y / rect.size.y)
	LapSpy_room_plinths.lap("room_plinths:768")
	var offset: Vector2 = part.get_center() - rect.get_center()
	LapSpy_room_plinths.lap("room_plinths:769")
	slab.position = Vector3(offset.x / rect.size.x * Grid.SIZE, slab.position.y, -offset.y / rect.size.y * Grid.SIZE)

## The colour of a green earth wall's mass (terrace_gap()): turf, near the crest's own green (LowWallRun's earth_wall).
const EARTH_WALL_TINT: Color = Color(0.56, 0.68, 0.42)

## The slab itself (build_terrace()): a box a room wide and deep, its top TERRACE_TOP under the floor, `detail` its
## grain (Palette.DETAIL_ROCK: masonry; DETAIL_NONE: an earth wall's turf).
static func terrace_slab(gap: float, tint: Color, detail: int = Palette.DETAIL_ROCK) -> MeshInstance3D:
	LapSpy_room_plinths.lap("room_plinths:777")
	var slab := MeshInstance3D.new()
	LapSpy_room_plinths.lap("room_plinths:778")
	slab.name = "Terrace"
	LapSpy_room_plinths.lap("room_plinths:779")
	var box := ShapeLibrary.make_box(Vector3(Grid.SIZE - 0.1, gap + TERRACE_TOP, Grid.SIZE - 0.1))
	LapSpy_room_plinths.lap("room_plinths:780")
	slab.mesh = box
	LapSpy_room_plinths.lap("room_plinths:781")
	slab.position = Vector3(0.0, (TERRACE_TOP - gap) * 0.5, 0.0)
	LapSpy_room_plinths.lap("room_plinths:782")
	slab.material_override = Palette.shade(null, tint * Color(0.82, 0.78, 0.72), 1.0, 0.0, detail)
	LapSpy_room_plinths.lap("room_plinths:783")
	return slab


static func river_piers(drop: float) -> MeshInstance3D:
	LapSpy_room_plinths.lap("room_plinths:787")
	var tool := SurfaceTool.new()
	LapSpy_room_plinths.lap("room_plinths:788")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_plinths.lap("room_plinths:789")
	var size := Grid.SIZE
	LapSpy_room_plinths.lap("room_plinths:790")
	var height := drop + BridgeAbutment.FOOT
	LapSpy_room_plinths.lap("room_plinths:791")
	HouseKitCrown.append_box(tool, Vector3(size, 0.42, size), Transform3D(Basis.IDENTITY, Vector3.DOWN * 0.22))
	LapSpy_room_plinths.lap("room_plinths:792")
	for x: float in [-1.0, 1.0]:
		LapSpy_room_plinths.lap("room_plinths:793")
		for z: float in [-1.0, 1.0]:
			LapSpy_room_plinths.lap("room_plinths:794")
			var centre := Vector3(x, 0, z) * (size * 0.5 - 1.15)
			LapSpy_room_plinths.lap("room_plinths:795")
			HouseKitCrown.append_box(tool, Vector3(1.7, height, 1.7), Transform3D(Basis.IDENTITY, centre + Vector3.DOWN * (height * 0.5 + 0.02)))
			LapSpy_room_plinths.lap("room_plinths:796")
			HouseKitCrown.append_box(tool, Vector3(2.2, 0.56, 2.2), Transform3D(Basis.IDENTITY, centre + Vector3.DOWN * 0.65))
	LapSpy_room_plinths.lap("room_plinths:797")
	var piers := MeshInstance3D.new()
	LapSpy_room_plinths.lap("room_plinths:798")
	piers.name = "RiverPiers"
	LapSpy_room_plinths.lap("room_plinths:799")
	piers.mesh = GpuReadback.made(tool)
	LapSpy_room_plinths.lap("room_plinths:800")
	piers.material_override = Palette.shade(null, Color("7c7668"), Palette.SATURATION, 0.0, Palette.DETAIL_MASONRY)
	LapSpy_room_plinths.lap("room_plinths:801")
	return piers
