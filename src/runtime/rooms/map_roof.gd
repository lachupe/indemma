class_name MapRoof
extends Node3D


const BASE: float = WallPieces.HEIGHT
const CLEARANCE: float = 0.15
const MAX_BASE: float = 6.5
const RISE: float = 4.2
const EAVE: float = 1.3
const FASCIA_OUT: float = 1.12
const FASCIA_MIN: float = 0.05

const ROOF_TINT := Color(0.80, 0.62, 0.47)
const ROOF_SATURATION: float = 0.16

const COVERINGS: Dictionary = {
	"thatch": {"tint": Color(0.80, 0.62, 0.47), "detail": 2, "rise": Vector2(4.2, 4.8)},
	"shingles": {"tint": Color(0.64, 0.49, 0.41), "detail": 3, "rise": Vector2(3.9, 4.5)},
	"slate": {"tint": Color(0.55, 0.5, 0.54), "detail": 4, "rise": Vector2(3.6, 4.2)},
}
const COVERING_WEIGHTS: Dictionary = {
	"the Shire": [7, 2, 1], "Bree": [6, 3, 1], "the Old Forest": [7, 2, 1], "the Barrow-downs": [6, 3, 1],
	"Rivendell": [0, 3, 7], "Ost-in-Edhil": [0, 2, 8], "the Grey Havens": [0, 3, 7], "Lorien": [0, 6, 4],
	"Fornost": [1, 3, 6], "Tharbad": [3, 4, 3], "Isengard": [0, 2, 8], "Rohan": [6, 4, 0],
	"Dunland": [7, 3, 0], "Moria": [0, 0, 10], "the Blue Mountains": [0, 0, 10],
}
const DEFAULT_WEIGHTS: Array = [4, 4, 2]
const CHIMNEY_CHANCE: float = 0.45

const ELVEN_CULTURE: String = "elven"
const ELVEN_CULTURES: Array[String] = ["elven", "silvan"]
const STONE_COVERING: Dictionary = {"tint": Color(0.62, 0.60, 0.57), "detail": Palette.DETAIL_ROCK, "rise": Vector2(0.85, 0.85)}
const STONE_DECK_HEIGHT: float = 0.28
const STONE_PARAPET_HEIGHT: float = 0.85
const STONE_PARAPET_THICK: float = 0.45
const STONE_CORNICE: float = 0.22
const HIDE_COVERING: Dictionary = {"tint": Color(0.5, 0.42, 0.34), "detail": 2, "rise": Vector2(3.4, 4.2)}
const ELVEN: Dictionary = {"tint": Color(0.95, 1.0, 1.12), "detail": 4, "rise": Vector2(4.6, 5.2)}
const ELVEN_LOOKS: Dictionary = {
	"slate": ELVEN,
	"white_tile": {"tint": Color(1.6, 1.6, 1.6), "detail": 4, "rise": Vector2(4.6, 5.2)},
	"weathered_shingle": {"tint": Color(0.88, 0.94, 0.8), "detail": 4, "rise": Vector2(4.6, 5.2)},
	"dark_wood": {"tint": Color(0.6, 0.47, 0.37), "detail": 3, "rise": Vector2(4.6, 5.2)},
}
const PAVILION_LOOK: String = "dark_wood"

const CLOTH_COVERING: String = "cloth"
const CLOTH_LOOKS: Array[String] = [BakedRooms.CANVAS, BakedRooms.LEATHER]
const CLOTH_RISE: float = 2.7

const ELVEN_LOOKS_PATH: String = "res://data/house_kit/elven_looks.json"

const COURSED_KIT: Dictionary = {
	"own_colour": true, "coursed": true,
	"span": {"piece": "rv1129_roof_span"},
	"end": {"piece": "rv1129_roof_gable_end", "ridge": "z", "out": 1, "ridge_share": 0.66},
	"single": {"piece": "rv1129_roof_square", "ridge_share": 0.71},
}
const LID_KITS: Dictionary = {
	"town": {
		"span": {"piece": "roof_gable"},
		"end": {"piece": "roof_hip", "out": -1},
		"single": {"piece": "roof_pyramid"},
	},
	"white_tile": {
		"own_colour": true, "slates": true,
		"span": {"piece": "rv1129_roof_span"},
		"end": {"piece": "rv1129_roof_gable_end", "ridge": "z", "out": 1, "ridge_share": 0.66},
		"single": {"piece": "rv1129_roof_square", "ridge_share": 0.71},
	},
	"slate": COURSED_KIT,
	"weathered_shingle": COURSED_KIT,
	"dark_wood": {
		"own_colour": true, "saturation": 0.7,
		"span": {"piece": "rv1129_pavilion_roof_span", "lean": 0.165, "alternate": true},
		"end": {"piece": "rv1129_pavilion_roof_span", "lean": 0.165, "alternate": true},
		"single": {"piece": "rv1129_pavilion_roof_square", "ridge_share": 0.73, "eave_y": 0.093},
	},
	"hide": {
		"own_colour": true, "saturation": 1.0,
		"span": {"piece": "orc_lid_span", "ridge_share": 0.89},
		"end": {"piece": "orc_lid_end", "ridge_share": 0.89, "out": 1},
		"single": {"piece": "orc_lid_single", "ridge_share": 0.74},
	},
}
const KIT_SHADE: float = 0.2
const CLEAR_OF_EDGES := Vector2(4.0, 4.0)
const ELVEN_SAG: float = 0.6
const ELVEN_KICK: float = 0.4
const ELVEN_STEPS: int = 8
const ELVEN_TRIM := Color(0.72, 0.67, 0.58)
const ELVEN_GABLE := Color(0.76, 0.74, 0.69)
const BARGE_DEPTH: float = 0.34
const BARGE_WIDTH: float = 0.42
const BARGE_LIFT: float = 0.05
const FINIAL_HEIGHT: float = 1.7
const FINIAL_RADIUS: float = 0.12
const FINIAL_COLLAR: float = 0.3
const FINIAL_COLLAR_RADIUS: float = 0.24

var rooms: Array[String] = []
var cells: Array[Vector3i] = []
var covered_cells: Array[Vector3i] = []
var capped_by: Array[String] = []
var drawn_with := PackedStringArray()
const CAPPED_BY: StringName = &"model_capped_by"
const FRONT_GUESSED: StringName = &"model_front_guessed"

func holds(room: String) -> bool:
	return room in rooms or room in capped_by or room in drawn_with
var covering: String = "thatch"
var elven_look: String = ""
var cloth_look: String = ""
var kit: String = ""
var rise: float = RISE
var anchor_id: String = ""
var base: float = BASE
var bearings: Dictionary[String, PackedFloat32Array] = {}
var bearing: MeshInstance3D
var wall_head: Dictionary = {}
var own_measure: Vector3 = Vector3.ONE
var own_tall: float = 1.0
var fits_wall_top: bool = false
var framed: bool = false
var map_catalogue: MapCatalogue
var map_overlay: MapOverlay
var measured: Dictionary[String, bool] = {}
var tops: Dictionary[String, float] = {}
var lows: Dictionary[String, float] = {}
static var _eave_height: float = -1.0
static var _wall_height: float = -1.0
var fascia: MeshInstance3D
var fascia_bottom: float = 0.0
var fascia_extra: float = 0.0
var finials: Array[Vector3] = []
var extent := AABB()
var pieces: Array[MeshInstance3D] = []
var labels: Array[String] = []
var faded: bool = false
var taken_inside: bool = false
var window_panes: MultiMeshInstance3D = null
var glows: Array[MeshInstance3D] = []
var roof_facts: Dictionary = {}
var draft: HouseDraft = null
var _present: Dictionary[Vector3i, bool] = {}
var _eaves: Dictionary[Vector3i, Array] = {}
var _anchor_cell := Vector3i.ZERO

func read(cluster: Dictionary) -> void:
	rooms.assign(cluster["rooms"])
	drawn_with = SidePieces.taken_off_with(map_catalogue, rooms)
	for room: String in TypedRead.arr(cluster, "cutaway_rooms"):
		if not drawn_with.has(room):
			drawn_with.append(room)
	roof_facts = cluster.get("roof", {})
	cells.assign(cluster["cells"])
	name = "Roof_" + str(cluster["anchor"])
	base = eave_height()
	anchor_id = str(cluster["anchor"])
	var catalogue: MapCatalogue = map_catalogue
	var overlay: MapOverlay = map_overlay
	choose_covering(cluster, catalogue, overlay)
	dug_in = bool((cluster.get("roof", {}) as Dictionary).get("smial", false))
	if dug_in:
		covering = "turf"
	house = (cluster.get("roof", {}) as Dictionary).get("house", {})
	named_model = named_model_of(cluster)
	model_over = TypedRead.flag(roof_facts, "model_over")
	if not named_model.is_empty():
		covering = "turf"
		keeps_inside = TypedRead.flag(roof_facts, "keeps_inside")
	var index: int = (cluster["rooms"] as Array).find(str(cluster["anchor"]))
	_anchor_cell = cells[maxi(index, 0)]
	var capped: Array = cluster.get("capped", [])
	var covered: Array[Vector3i] = []
	lay_cells(cluster)
	for i: int in range(cells.size()):
		if i >= capped.size() or not bool(capped[i]):
			covered.append(cells[i])
	capped_by.clear()
	if covered.is_empty() and not named_model.is_empty() and not cells.is_empty():
		var top: int = cells[0].z
		for cell: Vector3i in cells:
			top = maxi(top, cell.z)
		for cell: Vector3i in cells:
			if cell.z == top:
				covered.append(cell)
		if catalogue != null:
			for room: String in rooms:
				for over: String in catalogue.room_table.leads(room, "up") if catalogue.room_table.has(room) else []:
					if not over in rooms and not over in capped_by:
						capped_by.append(over)
		set_meta(CAPPED_BY, capped_by)
	covered_cells = covered

func lay_cells(cluster: Dictionary) -> void:
	_present.clear()
	_eaves.clear()
	var all_eaves: Array = cluster.get("eaves", [])
	for i: int in range(cells.size()):
		_present[cells[i]] = true
		_eaves[cells[i]] = all_eaves[i] if i < all_eaves.size() else [true, true, true, true]

func settled_reach(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary[Vector3i, Array]:
	rooms.assign(cluster["rooms"])
	cells.assign(cluster["cells"])
	lay_cells(cluster)
	settle_eaves(catalogue, overlay)
	return _eaves

func build(cluster: Dictionary, look: Dictionary) -> void:
	read(cluster)
	var ridge_x: bool = bool(cluster["ridge_x"])
	var catalogue: MapCatalogue = map_catalogue
	var overlay: MapOverlay = map_overlay
	var anchor: Vector3i = _anchor_cell
	var covered: Array[Vector3i] = covered_cells
	var present: Dictionary[Vector3i, bool] = _present
	var eaves: Dictionary[Vector3i, Array] = _eaves
	if covered.is_empty():
		return
	settle_eaves(catalogue, overlay)
	if covering == "turf":
		build_turf(covered, present, eaves, anchor, look, catalogue)
	elif HouseKitCrown.build(self, anchor_id) and covering != "hide":
		if fits_wall_top:
			seat_on_plan(RoomBuild.new(catalogue, overlay))
	else:
		if not bodied.is_empty():
			covered = covered.filter(func(cell: Vector3i) -> bool: return not bodied.has(rooms[cells.find(cell)]))
		cover_from_walls()
		if covering == CLOTH_COVERING:
			build_cloth_roof(covered, present, anchor, ridge_x, look)
		elif lid_kit().is_empty() or not build_kit_roof(covered, present, eaves, anchor, ridge_x, look, lid_kit()):
			if covering == "elven":
				build_elven_roof(covered, present, eaves, anchor, ridge_x, look)
			elif covering == "stone":
				build_stone_roof(covered, present, eaves, anchor, look)
			else:
				build_plain_roof(covered, present, eaves, anchor, ridge_x, look)
			add_domes(covered, anchor, look)
		smoke_smithy()
	HouseKitCrown.draw_annex(self, anchor_id)
	darken_secret_front(covered, catalogue)
	refresh_extent()
	draft = null

func darken_secret_front(covered: Array[Vector3i], catalogue: MapCatalogue) -> void:
	var front: Array = BuildingIndex.front_of(roof_facts, covered)
	if not front.is_empty():
		SecretDark.hang(self, catalogue, str(front[2]), Grid.SIDES[(TypedRead.int_val(front[1]) + 2) % 4])

func smoke_smithy() -> void:
	if pieces.is_empty() or ChimneySmoke.hearth_of(map_catalogue, rooms) != ChimneySmoke.Hearth.SMITHY \
			or glows.any(func(glow: MeshInstance3D) -> bool: return ChimneySmoke.is_smoke(glow)):
		return
	var top: AABB = pieces[0].transform * pieces[0].get_aabb()
	var over := Vector3(top.get_center().x, top.end.y, top.get_center().z)
	var nearest := Vector3.INF
	for cell: Vector3i in covered_cells:
		var middle := offset(cell - _anchor_cell)
		middle.y = over.y
		if nearest == Vector3.INF or middle.distance_squared_to(over) < nearest.distance_squared_to(over):
			nearest = middle
	if maxf(absf(nearest.x - over.x), absf(nearest.z - over.z)) > Grid.SIZE * 0.5 + 0.1:
		over = nearest
	glows.append(ChimneySmoke.rise(self, over, ChimneySmoke.Hearth.SMITHY, anchor_id))

func lid_kit() -> String:
	if covering == "elven":
		return elven_look if LID_KITS.has(elven_look) else ""
	if covering == "hide":
		return covering
	return "town" if COVERINGS.has(covering) else ""

func drawn_eaves(catalogue: MapCatalogue, room: String, cell: Vector3i,
		present: Dictionary[Vector3i, bool]) -> Array:
	var reach: Array = []
	for side: int in range(4):
		var free: bool = true
		if not present.has(cell + Grid.OFFSETS[side]):
			for other: String in catalogue.layout.beside(room, side):
				if not other in rooms and BakedRooms.flag(catalogue, other, "stops_eave"):
					free = false
		reach.append(free)
	return reach

const SIDE_ENDS: Array[Vector2i] = [Vector2i(3, 1), Vector2i(0, 2), Vector2i(3, 1), Vector2i(0, 2)]

func settle_eaves(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if catalogue == null or covering == "turf":
		return
	var settled: Dictionary[Vector3i, Array] = {}
	for i: int in range(mini(cells.size(), rooms.size())):
		var room: String = rooms[i]
		if not catalogue.room_table.has(room):
			continue
		var cell: Vector3i = cells[i]
		var reach: Array = (_eaves[cell] as Array).duplicate()
		if framed and overlay != null and catalogue.layout.realised(room):
			reach = drawn_eaves(catalogue, room, cell, _present)
		reach = shut_over(catalogue, room, cell, reach)
		if settled.has(cell):
			var held := settled[cell]
			for side: int in range(4):
				reach[side] = bool(reach[side]) and bool(held[side])
		settled[cell] = reach
	for cell: Vector3i in settled:
		_eaves[cell] = settled[cell]

func shut_over(catalogue: MapCatalogue, room: String, cell: Vector3i, reach: Array) -> Array:
	var depth: float = EAVE * catalogue.layout.scale_of(room) / Grid.SIZE
	var open: Array[bool] = []
	for side: int in range(4):
		open.append(bool(reach[side]) and not _present.has(cell + Grid.OFFSETS[side]))
	var shut: Array = reach.duplicate()
	for corners: bool in [false, true]:
		for side: int in range(4):
			if not open[side]:
				continue
			var ends: Vector2i = SIDE_ENDS[side]
			var low: float = depth if corners and open[ends.x] else 0.0
			var high: float = depth if corners and open[ends.y] else 0.0
			if catalogue.layout.stands_over_reach(room, side, depth, rooms, low, high):
				shut[side] = false
				open[side] = false
	return shut

const BANK: float = 3.2
const BANK_TIGHT: float = 0.8

func build_turf(covered: Array[Vector3i], present: Dictionary[Vector3i, bool], eaves: Dictionary[Vector3i, Array],
		anchor: Vector3i, look: Dictionary, catalogue: MapCatalogue) -> void:
	var door_side: Array = [] if TypedRead.flag(roof_facts, "wall_entrances") else entrance(catalogue, covered, present)
	turf_front = door_side
	var level: float = offset(covered[0] - anchor).y
	var fronted: bool = not door_side.is_empty()
	var opened: Dictionary[String, bool] = {}
	turf_open.clear()
	for way: Array in BuildingIndex.ways_out(roof_facts, covered):
		if fronted and way[0] == door_side[0] and int(way[1]) == int(door_side[1]):
			continue
		opened["%s:%d" % [way[0], way[1]]] = true
		turf_open.append([way[0], way[1], way[2]])
	var specs: Array[Dictionary] = []
	for cell: Vector3i in covered:
		var origin: Vector3 = offset(cell - anchor)
		var half: float = Grid.SIZE / 2.0
		var sides: Array[String] = []
		var banks: Array[float] = []
		for side: int in range(4):
			if present.has(cell + Grid.OFFSETS[side]):
				sides.append("join")
				banks.append(0.0)
			elif fronted and door_side[0] == cell and int(door_side[1]) == side:
				sides.append("front")
				banks.append(0.0)
			elif opened.has("%s:%d" % [cell, side]):
				sides.append("open")
				banks.append(0.0)
			else:
				sides.append("bank")
				var bank := BANK if bool((eaves.get(cell, [true, true, true, true]) as Array)[side]) else BANK_TIGHT
				if TypedRead.flag(roof_facts, "wall_entrances"):
					bank = turf_reach(catalogue, catalogue.layout.beside(anchor_id, side), Smial.WALL_OUT + bank) - Smial.WALL_OUT
				banks.append(bank)
		specs.append({"rect": SmialModel.named_area(named_model, catalogue, rooms, cells, cell, anchor, Rect2(origin.x - half, origin.z - half, Grid.SIZE, Grid.SIZE)), "sides": sides, "banks": banks})
	if TypedRead.flag(roof_facts, "wall_entrances") and turf_open.size() == 1 and specs.size() == 1:
		build_hillside(int(turf_open[0][1]), specs[0], catalogue, level)
		return
	if not fronted:
		var edges := Smial.exterior_edges(specs)
		add_mesh(Smial.hill_mesh(specs, edges, level), Smial.turf_material(look.get("turf", Smial.TURF)), "Turf")
		if TypedRead.flag(roof_facts, "wall_entrances"):
			var stack := Smial.hillside_chimney(specs, edges, anchor_id, level)
			if stack != null:
				add_mesh(stack, HouseScans.material_for("stone"), "SmialChimney")
				smoke_at(Smial.chimney_top(specs, anchor_id, level))
		if not turf_open.is_empty():
			var trim := Smial.eaves_mesh(specs, edges, level)
			if trim != null:
				add_mesh(trim, HouseScans.material_for("stone"), "Eaves")
		turf_extent = AABB()
		for spec: Dictionary in specs:
			var rect: Rect2 = (spec["rect"] as Rect2).grow(Smial.WALL_OUT)
			var box := AABB(Vector3(rect.position.x, level, rect.position.y), Vector3(rect.size.x, Smial.TOP_HEIGHT, rect.size.y))
			turf_extent = box if turf_extent.size.is_zero_approx() else turf_extent.merge(box)
		return
	var normal: Vector3 = front_normal(int(door_side[1]))
	var door_at: Vector3 = offset((door_side[0] as Vector3i) - anchor) + normal * (Grid.SIZE / 2.0 + Smial.FACE_OUT)
	door_at.y = 0.0
	_front_at = door_at
	_front_out = normal
	var shown: Dictionary = look.duplicate()
	var overlay: MapOverlay = map_overlay
	var outside: String = door_side[2] if door_side.size() > 2 else ""
	var ground: Array = catalogue.layout.ground.blend_ground(outside) if catalogue != null and overlay != null and not outside.is_empty() else []
	if not ground.is_empty() and int(ground[0]) in GroundKinds.LAND_TYPES:
		shown["turf"] = catalogue.layout.ground.ground_colour(outside)
	turf_extent = AABB()
	for spec: Dictionary in specs:
		var rect: Rect2 = (spec["rect"] as Rect2).grow(Smial.WALL_OUT)
		var box := AABB(Vector3(rect.position.x, level, rect.position.y), Vector3(rect.size.x, Smial.TOP_HEIGHT, rect.size.y))
		turf_extent = box if turf_extent.size.is_zero_approx() else turf_extent.merge(box)
	turf_colour = shown.get("turf", Smial.TURF)
	if not named_model.is_empty() and not outside.is_empty() and catalogue != null and overlay != null and catalogue.room_table.has(outside):
		turf_colour = catalogue.layout.ground.ground_colour(outside)
	if model_over and (turf_open.is_empty() or not named_model.is_empty()) and build_turf_model(specs, normal, level):
		adopt_door(catalogue, door_side)
		adopt_ways(catalogue, covered, anchor)
		return
	if not named_model.is_empty():
		return
	for part: Array in Smial.build(specs, door_at, normal, shown, anchor_id, level):
		var material: Material = part[1]
		if str(part[2]) in FRONT_PARTS and material is ShaderMaterial:
			material = Palette.both(material as ShaderMaterial)
		add_mesh(part[0], material, str(part[2]))
	smoke_at(Smial.chimney_top(specs, anchor_id, level))
	turf_extent = AABB()
	for spec: Dictionary in specs:
		var rect: Rect2 = (spec["rect"] as Rect2).grow(Smial.WALL_OUT)
		var box := AABB(Vector3(rect.position.x, level, rect.position.y), Vector3(rect.size.x, Smial.TOP_HEIGHT, rect.size.y))
		turf_extent = box if turf_extent.size.is_zero_approx() else turf_extent.merge(box)

const TURF_MODEL_ASPECT: float = 1.5

static func hillside_bed(catalogue: MapCatalogue, room: String, side: int) -> float:
	var bed := 0.0
	for other: String in catalogue.layout.beside(room, side):
		if BakedRooms.sky(catalogue, other) != BakedRooms.OPEN:
			continue
		bed = minf(bed, catalogue.layout.ground.floor_gap(other, room))
	return bed

static func turf_reach(catalogue: MapCatalogue, beside: Array, most: float) -> float:
	for other: String in beside:
		if BakedRooms.sky(catalogue, other) != BakedRooms.OPEN:
			return 0.0
		var street := StreetDressing.is_street(catalogue, other)
		if street and not KnownWays.roads(catalogue, other, DiscoveryPolicy.of(catalogue)).is_empty():
			most = minf(most, Smial.WALL_FACE)
		elif street or BakedRooms.flag(catalogue, other, "stops_eave"):
			most = minf(most, Smial.WALL_OUT + BANK_TIGHT)
	return most

static func corner_rooms(layout: MapLayout, room: String, side: int, face: int) -> Array:
	var found := []
	var turns := [side, face]
	if layout.beside(room, side).is_empty():
		turns.reverse()
	for other: String in layout.beside(room, turns[0]):
		found.append_array(layout.beside(other, turns[1]))
	return found

static func turf_of(catalogue: MapCatalogue, outside: String) -> Color:
	if outside.is_empty():
		return Smial.TURF
	var ground := catalogue.layout.ground.blend_ground(outside)
	return catalogue.layout.ground.ground_colour(outside) if not ground.is_empty() and int(ground[0]) in GroundKinds.LAND_TYPES else Smial.TURF

func build_hillside(front: int, spec: Dictionary, catalogue: MapCatalogue, level: float) -> void:
	var joins := TypedRead.dict(roof_facts, "hillside_joins")
	var layout := catalogue.layout
	var scale_y := layout.scale_of(anchor_id)
	var unit := scale_y if scale_y > 0.0 and scale_y < 1.0 else 1.0
	var ends: Array[float] = []
	var feet: Array[float] = []
	var sides: Array[float] = []
	var faces := [front, (front + 2) % 4]
	var reaches: Array[Vector3] = []
	for row: int in range(2):
		var most := Smial.EAVES_OUT if row == 0 else Smial.WALL_OUT + BANK
		reaches.append(Vector3.ONE * turf_reach(catalogue, layout.beside(anchor_id, faces[row]), most))
	var rows: Array[Vector3] = [Vector3.UP * hillside_bed(catalogue, anchor_id, front), Vector3.UP * hillside_bed(catalogue, anchor_id, (front + 2) % 4)]
	for index: int in range(2):
		var side := (front + 1 + 2 * index) % 4
		var other := str(joins.get(side, ""))
		var rise := layout.ground.floor_gap(other, anchor_id) if not other.is_empty() else 0.0
		ends.append(rise / unit if not other.is_empty() else INF)
		feet.append(hillside_bed(catalogue, anchor_id, side) / unit)
		sides.append(Smial.WALL_OUT + float(spec["banks"][side]))
		for row: int in range(2):
			reaches[row][2 * index] = turf_reach(catalogue, corner_rooms(layout, anchor_id, side, faces[row]), reaches[row].y)
			var hem := rows[row].y
			if not other.is_empty():
				hem = minf(hem, hillside_bed(catalogue, other, faces[row]) + rise)
			rows[row][2 * index] = hem
	var beds := {"front": rows[0] / unit, "back": rows[1] / unit, "ends": feet}
	var reach := {"front": reaches[0], "back": reaches[1], "ends": sides}
	var hill := Smial.ridge(front, ends, beds, reach, level, anchor_id)
	turf_extent = hill[0].get_aabb()
	turf_colour = turf_of(catalogue, str(turf_open[0][2]))
	add_mesh(hill[0], Smial.turf_material(turf_colour), "Turf")
	add_mesh(hill[1], HouseScans.material_for("stone"), "Eaves")
	add_mesh(hill[2], HouseScans.material_for("stone"), "SmialChimney")
	var stack: AABB = hill[2].get_aabb()
	if stack.size.y > 0.0:
		smoke_at(Vector3(stack.get_center().x, stack.end.y, stack.get_center().z))

func smoke_at(at: Vector3) -> void:
	var hearth := ChimneySmoke.hearth_of(map_catalogue, rooms)
	if at != Vector3.INF and hearth != ChimneySmoke.Hearth.COLD:
		glows.append(ChimneySmoke.rise(self, at, hearth, anchor_id))

func build_turf_model(specs: Array[Dictionary], normal: Vector3, level: float) -> bool:
	var drawn := Rect2()
	for spec: Dictionary in specs:
		var rect: Rect2 = spec["rect"]
		drawn = rect if drawn.size == Vector2.ZERO else drawn.merge(rect)
	var area: Rect2 = drawn.grow(Smial.WALL_OUT)
	var sideways: bool = absf(normal.x) > 0.5
	var across: float = area.size.y if sideways else area.size.x
	var deep: float = area.size.x if sideways else area.size.y
	var drawn_across: float = drawn.size.y if sideways else drawn.size.x
	var drawn_deep: float = drawn.size.x if sideways else drawn.size.y
	var pool: Array[String] = SmialModel.names()
	if not named_model.is_empty():
		pool = [named_model]
	if pool.is_empty():
		return false
	var start: int = absi(anchor_id.hash()) % pool.size()
	var use: WindowLight.Use = WindowLight.use_of(map_catalogue, HouseKitCrown.house_under(self, anchor_id))
	for i: int in range(pool.size()):
		var name: String = pool[(start + i) % pool.size()]
		var plan: Dictionary = JsonFile.fixed(name) if HouseKitCrown.is_plan(name) else {}
		var house: HouseDraft = HouseDraft.ready_for(draft, anchor_id, HouseDraft.used_as(HouseKitCrown.plan_walls(plan), use), false) if not plan.is_empty() else null
		var parts: Array[Array] = HouseKitCrown.plan_parts(plan, house.pour) if house != null \
			else SmialModel.parts(name) if named_model.is_empty() else file_parts(name)
		var low: Vector3
		var high: Vector3
		if named_model.is_empty():
			var entry: Dictionary = SmialModel.models().get(name, {})
			low = SmialModel.as_vector(entry.get("low", []))
			high = SmialModel.as_vector(entry.get("high", []))
		elif not plan.is_empty():
			low = HouseKitCrown.plan_box(plan).position
			high = HouseKitCrown.plan_box(plan).end
		else:
			var bounds: AABB = bounds_of(parts)
			low = bounds.position
			high = bounds.end
		var size: Vector3 = high - low
		if size.x <= 0.0 or size.z <= 0.0:
			continue
		var wide: float = across / size.x
		var long: float = deep / size.z
		if named_model.is_empty() and maxf(wide, long) / minf(wide, long) > TURF_MODEL_ASPECT:
			continue
		if parts.is_empty():
			continue
		var scale: float = SmialModel.house_scale(maxf(wide, long), size.y) if named_model.is_empty() else SmialModel.named_fit(drawn_across, drawn_deep, size)
		if named_model.is_empty() and scale < maxf(wide, long) * SmialModel.HOUSE_COVER:
			continue
		var foot: float = level - (SmialModel.floor_sink(named_model, scale) if keeps_inside else 0.0)
		var seat: Transform3D = model_seat(normal, Vector3(area.get_center().x, foot, area.get_center().y), low, high, scale)
		turf_extent = AABB()
		for part: Array in parts:
			add_mesh(part[0], both_faces(part[2] as Material), TURF_MODEL)
			var view: MeshInstance3D = pieces.back()
			view.transform = seat * (part[1] as Transform3D)
			view.set_meta(MODEL_FOOT, foot)
			if part.size() > 3 and not str(part[3]).is_empty():
				view.set_meta(HouseDoor.LEAF, str(part[3]))
			if part.size() > 5:
				view.set_meta(HouseDoor.AXIS, part[4])
				var out: Vector3 = part[5]
				view.set_meta(HouseDoor.OUT, (seat.basis * out).normalized())
			if not plan.is_empty():
				DrawReach.cast(view)
				PieceSurfaces.dress(view, {&"house_shade": HouseKitCrown.shade_of(anchor_id)})
				if TypedRead.flag(plan, "old"):
					PieceSurfaces.dress(view, {&"house_age": HouseKitCrown.OLD})
			var box: AABB = view.transform * (part[0] as Mesh).get_aabb()
			turf_extent = box if turf_extent.size.is_zero_approx() else turf_extent.merge(box)
		var turf: Color = turf_colour if turf_colour != Color.TRANSPARENT else Smial.TURF
		var apron: bool = not keeps_inside and dug_in and not on_land()
		if apron: add_mesh(Smial.apron_mesh(area, turf_extent, normal, level, anchor_id),
			Smial.turf_material(turf), "TurfApron")
		if apron: add_mesh(Smial.worn_mesh(turf_extent, normal, level, anchor_id), Palette.shade(null, Smial.WORN, 1.0, 0.0,
			Palette.DETAIL_NONE), "TurfWorn")
		set_meta("turf_model", name)
		if house != null and not house.panes.poses.is_empty():
			window_panes = house.panes.node()
			window_panes.transform = seat
			add_child(window_panes)
			show_windows()
		glows.append_array(ChimneySmoke.of_plan(self, plan, seat, ChimneySmoke.hearth_of(map_catalogue, rooms), anchor_id))
		if plan.is_empty():
			var file := TypedRead.text(TypedRead.dict(SmialModel.models(), name), "path") if named_model.is_empty() else name
			for mouth: Vector3 in ChimneySmoke.model_mouths(file, seat):
				smoke_at(mouth)
			dress_windows(seat)
		return true
	return false

func dress_windows(seat: Transform3D) -> void:
	var catalogue: MapCatalogue = map_catalogue
	if named_model.is_empty() or catalogue == null or not rooms.any(func(id: String) -> bool: return RoomWindows.inhabited(catalogue, id)):
		return
	window_panes = ModelWindows.dress(self, named_model, seat, anchor_id, WindowLight.use_of(catalogue, rooms))
	show_windows()

func show_windows() -> void:
	for glow: MeshInstance3D in glows:
		glow.visible = not taken_inside and not faded
	if window_panes != null:
		var panes := PieceSurfaces.own_override(window_panes) as ShaderMaterial
		if panes != null and panes.shader == HouseKitCrown.WINDOW_SHADER:
			window_panes.visible = not taken_inside
			fade_piece(window_panes, faded)
		else:
			window_panes.visible = not taken_inside and not faded

func on_land() -> bool:
	if map_catalogue == null or map_catalogue.layout == null:
		return false
	var layout: MapLayout = map_catalogue.layout
	if FrameLandFile.has(map_catalogue, layout.drawn_frame(layout.frame_of(anchor_id))):
		return true
	return not named_model.is_empty() and rooms.any(func(id: String) -> bool: return layout.house_floor(id))

func adopt_door(catalogue: MapCatalogue, door_side: Array) -> void:
	if catalogue == null or door_side.size() < 3 or str(door_side[2]).is_empty():
		return
	var into: String = BakedRooms.SIDES[(int(door_side[1]) + 2) % 4]
	HouseDoor.adopt(catalogue, self, str(door_side[2]), into, drop_piece)

func adopt_ways(catalogue: MapCatalogue, covered: Array[Vector3i], anchor: Vector3i) -> void:
	if catalogue == null:
		return
	var ways := BuildingIndex.ways_out(roof_facts, covered)
	var own: Dictionary[int, Array] = {}
	for piece: MeshInstance3D in pieces:
		if not piece.has_meta(HouseDoor.OUT):
			continue
		var out: Vector3 = piece.get_meta(HouseDoor.OUT)
		var nearest := -1
		var reach := INF
		for at: int in ways.size():
			var cell: Vector3i = ways[at][0]
			var side := TypedRead.int_val(ways[at][1])
			var gap := (piece.position - offset(cell - anchor)).length()
			if RectIndex.side_normal(side).dot(out) > 0.9 and gap < reach:
				nearest = at
				reach = gap
		if nearest >= 0:
			var held: Array = own.get_or_add(nearest, [])
			held.append(piece)
	for at: int in own:
		var leaves: Array[MeshInstance3D] = []
		leaves.assign(own[at])
		var into: String = BakedRooms.SIDES[(TypedRead.int_val(ways[at][1]) + 2) % 4]
		HouseDoor.adopt_leaves(catalogue, self, TypedRead.text_of(ways[at][2]), into, drop_piece, leaves)

func drop_piece(piece: MeshInstance3D) -> void:
	var at: int = pieces.find(piece)
	if at >= 0:
		pieces.remove_at(at)
		labels.remove_at(at)

const TURF_MODEL: String = "TurfModel"
const MODEL_FOOT: String = "model_foot"
const STANDS_WALL: StringName = &"stands_wall"
const STANDING_HOUSE: StringName = &"standing_house"

var named_model: String = ""
var house: Dictionary = {}
var keeps_inside: bool = false
var dug_in: bool = false
var model_over: bool = false

static func named_model_of(cluster: Dictionary) -> String:
	var roof: Dictionary = cluster.get("roof", {}) if cluster.get("roof") is Dictionary else {}
	var named: Dictionary = roof.get("house", {}) if roof.get("house") is Dictionary else {}
	return str(named.get("model", ""))

static func file_parts(path: String) -> Array[Array]:
	var found: Array[Array] = []
	var scene: PackedScene = KitLoad.scene(path) if ResourceLoader.exists(path) else null
	if scene == null:
		return found
	var root: Node = scene.instantiate()
	PortalIcon.model_meshes(root, Transform3D.IDENTITY, found)
	root.free()
	return SmialModel.muted(found)

func entrance(catalogue: MapCatalogue, covered: Array[Vector3i], present: Dictionary[Vector3i, bool]) -> Array:
	var named: bool = not named_model.is_empty()
	var best: Array = house.get("front", []) if named else BuildingIndex.front_of(roof_facts, covered)
	if not best.is_empty():
		return [best[0], best[1], best[2]]
	if named:
		set_meta(FRONT_GUESSED, true)
	if catalogue != null and not named:
		for room: String in rooms:
			if not catalogue.room_table.has(room):
				continue
			for way: String in ["up", "down"]:
				for target: String in catalogue.room_table.leads(room, way):
					if not target in rooms:
						return []
	return guessed_front(covered, present)

static func guessed_front(covered: Array[Vector3i], present: Dictionary[Vector3i, bool]) -> Array:
	for cell: Vector3i in covered:
		for side: int in [3, 2, 0, 1]:
			if not present.has(cell + Grid.OFFSETS[side]):
				return [cell, side]
	return [covered[0], 3]

static func front_normal(side: int) -> Vector3:
	return [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]

static func bounds_of(parts: Array[Array]) -> AABB:
	var bounds := AABB()
	for part: Array in parts:
		var box: AABB = (part[1] as Transform3D) * (part[0] as Mesh).get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	return bounds

static func model_seat(normal: Vector3, centre: Vector3, low: Vector3, high: Vector3, scale: float) -> Transform3D:
	var turn := Basis(Vector3.UP, atan2(normal.x, normal.z))
	var middle := Vector3((low.x + high.x) * 0.5, low.y, (low.z + high.z) * 0.5)
	return Transform3D(turn.scaled(Vector3.ONE * scale), centre - turn * (middle * scale))

func refresh_extent() -> void:
	if covering == "turf" and not turf_extent.size.is_zero_approx():
		extent = turf_extent
		return
	extent = AABB()
	for piece: MeshInstance3D in pieces:
		var box: AABB = piece.transform * piece.mesh.get_aabb()
		extent = box if extent.size == Vector3.ZERO else extent.merge(box)

var turf_extent := AABB()
var turf_colour := Color.TRANSPARENT
var turf_front: Array = []
var turf_open: Array[Array] = []
var _front_at := Vector3.ZERO
var _front_out := Vector3.BACK
const FRONT_PARTS: Array[String] = ["Front", "Stonework", "Door", "Knob", "Windows", "Garden"]

static func eave_height() -> float:
	if _eave_height >= 0.0:
		return _eave_height
	var tallest: float = 0.0
	for family: String in WallKits.packs():
		for piece: String in ["wall", "wall_half", "gate"]:
			var mesh: Mesh = CaveKit.mesh(piece, family)
			if mesh != null:
				tallest = maxf(tallest, mesh.get_aabb().end.y)
	_eave_height = clampf(tallest + CLEARANCE, BASE, MAX_BASE)
	return _eave_height

static func wall_height() -> float:
	if _wall_height >= 0.0:
		return _wall_height
	_wall_height = 0.0
	for family: String in WallKits.packs():
		for piece: String in ["wall", "wall_half"]:
			var mesh: Mesh = CaveKit.mesh(piece, family)
			if mesh != null:
				_wall_height = maxf(_wall_height, mesh.get_aabb().end.y)
	return _wall_height

func seat_on_plan(building: RoomBuild) -> void:
	var supported: Array[float] = []
	for room: String in rooms:
		var facts := building.bake_sides(room)
		var relief := building.layout.ground.relief(room)
		var heights := PackedFloat32Array()
		for side: int in facts.size():
			if TypedRead.flag(facts[side], "railing"):
				heights.append(0.0)
				continue
			var top := RoomBuild.raised_top(facts[side], RectIndex.side_normal(side), relief)
			var post: float = maxf(TypedRead.num(facts[side], "top") - building.own_top_by_bake(room, side), 0.0) if not facts[side].has("storey_top") else 0.0
			heights.append((top - post) / own_tall if RoomFaces.full_wall(facts[side], true) else 0.0)
			if top > 0.0:
				supported.append(top / own_tall)
		bearings[room] = heights
	if not supported.is_empty():
		seat_on(supported.max(), supported.min())

func fit(views: Dictionary, _catalogue: MapCatalogue) -> void:
	if pieces.is_empty() or fits_wall_top:
		return
	for room: String in rooms:
		var view: MapRoomView = views.get(room, null) as MapRoomView
		if view == null or view.wall_shells.size() < 4:
			continue
		var key: String = str(view.get_instance_id())
		if measured.has(key):
			continue
		measured[key] = true
		var walled: Array[float] = []
		for side: int in range(view.wall_shells.size()):
			var top: float = wall_top(view, side)
			if top > 0.0:
				walled.append(top)
		if not walled.is_empty():
			tops[room] = walled.max()
			lows[room] = walled.min()
	if tops.is_empty():
		return
	seat_on(tops.values().max(), lows.values().min())

func fit_bearings() -> void:
	var mesh := HouseKitCrown.bearing_mesh(self)
	if mesh == null:
		if bearing != null:
			var index := pieces.find(bearing)
			pieces.remove_at(index)
			labels.remove_at(index)
			bearing.queue_free()
			bearing = null
	elif bearing == null:
		var finish := HouseScans.material_for(TypedRead.text(wall_head, "material", "timber"), TypedRead.text(wall_head, "colour"))
		add_mesh(mesh, finish, "WallHead")
		bearing = pieces.back()
		PieceSurfaces.dress(bearing, {&"house_shade": HouseKitCrown.shade_of(anchor_id)})
	else:
		bearing.mesh = mesh
	if bearing != null:
		bearing.scale = own_measure

func wall_top(view: MapRoomView, side: int) -> float:
	var top: float = RoomSides.side_top(view, side, true)
	if top == -INF:
		return 0.0
	if not is_inside_tree() or not view.is_inside_tree():
		return maxf(top, 0.0) * in_lid_units(view)
	return maxf((global_transform.affine_inverse() * view.global_transform * Vector3(0.0, top, 0.0)).y, 0.0)

func in_lid_units(view: Node3D) -> float:
	if not is_inside_tree() or not view.is_inside_tree():
		return 1.0
	return view.global_transform.basis.get_scale().y / maxf(global_transform.basis.get_scale().y, 0.001)

static func tallest_in(node: Node3D, room: Node3D, least: float = 0.0) -> float:
	var top: float = least
	var into_room: Transform3D = room.global_transform.affine_inverse()
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_view := child as MeshInstance3D
		if mesh_view.mesh == null or over_face(mesh_view, node):
			continue
		var box: AABB = (into_room * mesh_view.global_transform) * mesh_view.mesh.get_aabb()
		top = maxf(top, box.end.y)
	return top

static func over_face(piece: Node, node: Node) -> bool:
	var walk: Node = piece
	while walk != null and walk != node:
		if walk.has_meta(RoomSides.OVER_FACE):
			return true
		walk = walk.get_parent()
	return false

func seat_on(height: float, lowest: float) -> void:
	if covering == "turf" or (not fits_wall_top and bodied.is_empty() and get_node_or_null("HouseKitCrown") != null):
		return
	var amount: float = height - base
	base = height
	for i: int in range(finials.size()):
		finials[i].y += amount
	var moving: Array[Node3D] = []
	for piece: MeshInstance3D in pieces:
		var kept: bool = not bodied.is_empty() and piece.get_parent().name == &"HouseKitCrown" and (not fits_wall_top or piece.has_meta(HouseKitCrown.BESIDE))
		if piece != fascia and piece != bearing and label_of(piece) != HouseKitCrown.ANNEX and not kept:
			moving.append(piece)
	if fits_wall_top and window_panes != null:
		moving.append(window_panes)
	var holders: Array[Node] = [self]
	if bodied.is_empty() or fits_wall_top:
		holders.append(get_node_or_null("HouseKitCrown"))
	for glow: Node3D in glows:
		if ChimneySmoke.is_smoke(glow as MeshInstance3D) and glow.get_parent() in holders:
			moving.append(glow)
	for part: Node3D in moving:
		part.position.y += amount
	if not bearings.is_empty():
		fit_bearings()
	if fascia != null:
		set_fascia(lowest)
	refresh_extent()

func set_fascia(lowest: float) -> void:
	fascia_bottom = lowest - FASCIA_MIN
	fascia.position.y = fascia_bottom
	fascia.scale.y = base + fascia_extra - fascia_bottom
	fascia.visible = base + fascia_extra - lowest >= FASCIA_MIN

func build_kit_roof(cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, ridge_x: bool, look: Dictionary, kit_name: String) -> bool:
	var slots: Dictionary = LID_KITS.get(kit_name, {})
	var meshes: Dictionary[String, Mesh] = {}
	for slot: String in ["span", "end", "single"]:
		var piece: String = str((slots.get(slot, {}) as Dictionary).get("piece", ""))
		var found: Mesh = NatureMeshes.mesh(piece) if not piece.is_empty() else null
		if found == null:
			return false
		meshes[piece] = found
	var own_colour: bool = bool(slots.get("own_colour", false))
	var surfaces: Dictionary[String, SurfaceTool] = {}
	var frames: Dictionary[String, Dictionary] = {}
	var along_step := Vector3i(1, 0, 0) if ridge_x else Vector3i(0, 1, 0)
	var base_yaw: float = 0.0 if ridge_x else PI / 2.0
	for cell: Vector3i in cells:
		var ahead: bool = present.has(cell + along_step)
		var behind: bool = present.has(cell - along_step)
		var slot: String = "span" if ahead and behind else "single" if not ahead and not behind else "end"
		var entry: Dictionary = slots[slot]
		var piece: String = str(entry["piece"])
		if not frames.has(slot):
			frames[slot] = kit_frame(entry, meshes[piece])
		var frame: Dictionary = frames[slot]
		var yaw: float = base_yaw
		var out: int = int(entry.get("out", 0))
		if slot == "end" and out != 0 and out != (1 if not ahead else -1):
			yaw += PI
		if bool(entry.get("alternate", false)) and posmod(cell.x + cell.y, 2) == 1:
			yaw += PI
		var footprint: Rect2 = cell_footprint(eaves.get(cell, [true, true, true, true]))
		var along_span: float = footprint.size.x if ridge_x else footprint.size.y
		var across_span: float = footprint.size.y if ridge_x else footprint.size.x
		var size: Vector3 = frame["size"]
		var stretch := Vector3(along_span / size.x, rise / (size.y * float(entry.get("ridge_share", 1.0))), across_span / size.z)
		var centre: Vector2 = footprint.get_center()
		var placement := Transform3D(Basis.from_euler(Vector3(0.0, yaw, 0.0)) * Basis.from_scale(stretch),
			offset(cell - anchor) + Vector3(centre.x, base, centre.y)) * (frame["fix"] as Transform3D)
		var drawn_as: String = piece if own_colour else str((slots["span"] as Dictionary)["piece"])
		if not surfaces.has(drawn_as):
			surfaces[drawn_as] = SurfaceTool.new()
			surfaces[drawn_as].begin(Mesh.PRIMITIVE_TRIANGLES)
		GpuReadback.append(surfaces[drawn_as], meshes[piece], 0, placement)
	for piece: String in surfaces:
		var built: ArrayMesh = GpuReadback.made(surfaces[piece])
		if built == null or built.get_surface_count() == 0:
			continue
		if bool(slots.get("coursed", false)):
			add_mesh(coursed(built), course_material(kit_name), "Roof")
			continue
		var scanned := HouseScans.piece_material(meshes[piece])
		if scanned != null:
			add_mesh(built, scanned, "Roof")
			continue
		add_mesh(built, slated(meshes[piece], kit_name) if bool(slots.get("slates", false))
			else kit_material(look, meshes[piece].surface_get_material(0) as StandardMaterial3D,
			float(slots.get("saturation", -1.0)) if own_colour else -1.0), "Roof")
	if pieces.is_empty():
		return false
	kit = kit_name
	add_chimney(cells, anchor, ridge_x, eaves)
	build_fascia(cells, present, eaves, anchor, look)
	return true

func kit_material(look: Dictionary, source: StandardMaterial3D, saturation: float) -> ShaderMaterial:
	if saturation < 0.0:
		return covering_material(look, source)
	var tint: Color = Color.WHITE.lerp(look.get("tint", Palette.COUNTRY) as Color, KIT_SHADE) * weathering()
	return Palette.both(Palette.shade(source, tint, saturation, 0.0, Palette.DETAIL_NONE))

static func coursed(mesh: ArrayMesh) -> ArrayMesh:
	var arrays: Array = GpuReadback.arrays(mesh, 0).duplicate()
	var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var plain := PackedVector2Array()
	plain.resize(count)
	var marks := plain.duplicate()
	marks.fill(CLEAR_OF_EDGES)
	arrays[Mesh.ARRAY_TEX_UV] = plain
	arrays[Mesh.ARRAY_TEX_UV2] = marks
	arrays[Mesh.ARRAY_COLOR] = null
	var made := ArrayMesh.new()
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

func course_material(look_name: String) -> Material:
	var looks := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ELVEN_LOOKS_PATH)), "looks")
	var covering_row := TypedRead.dict(TypedRead.dict(looks, "" if look_name == "slate" else look_name), "covering")
	var tones := TypedRead.arr(covering_row, "tones")
	var tone := TypedRead.text(covering_row, "colour") if tones.is_empty() else str(tones[absi(("shingle:" + anchor_id).hash()) % tones.size()])
	var kind := TypedRead.text(covering_row, "material")
	return HouseKitCrown.shared_crown_material(kind, tone)

func slated(mesh: Mesh, look_name: String) -> ShaderMaterial:
	return Palette.both(Palette.as_colour(mesh, 0, slate_tone(look_name) * weathering(), Palette.DETAIL_NONE))

static func slate_tone(look_name: String) -> Color:
	var looks := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ELVEN_LOOKS_PATH)), "looks")
	var covering := TypedRead.dict(TypedRead.dict(looks, look_name), "covering")
	var kind := TypedRead.text(covering, "material")
	var colour := TypedRead.text(covering, "colour")
	var drawn := HouseScans.material_for(kind, colour) as ShaderMaterial
	var lift: float = (drawn.get_shader_parameter("tint") as Color).g / Color(colour).g if drawn != null else 1.0
	return HouseScans.mean_tone(kind, colour) * Color(lift, lift, lift)

static func kit_frame(entry: Dictionary, mesh: Mesh) -> Dictionary:
	var piece: String = str(entry["piece"])
	var shape := Basis.IDENTITY
	var size := Vector3(NatureKit.width_of(piece), NatureKit.height_of(piece), NatureKit.depth_of(piece))
	var foot := Vector3.ZERO
	var lean: float = float(entry.get("lean", 0.0))
	if str(entry.get("ridge", "x")) != "x" or lean != 0.0:
		var turn := Basis(Vector3.UP, PI / 2.0) if str(entry.get("ridge", "x")) == "z" else Basis.IDENTITY
		shape = Basis(Vector3(1.0, -lean, 0.0), Vector3.UP, Vector3.BACK) * turn
		var low := Vector3(INF, INF, INF)
		var high := -low
		for surface: int in range(mesh.get_surface_count()):
			for vertex: Vector3 in (GpuReadback.arrays(mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var at: Vector3 = shape * vertex
				low = low.min(at)
				high = high.max(at)
		size = high - low
		foot = Vector3((low.x + high.x) * 0.5, low.y, (low.z + high.z) * 0.5)
	var bearing_plane := foot + Vector3.UP * TypedRead.num(entry, "eave_y")
	return {"fix": Transform3D(shape, -bearing_plane), "size": size}

func choose_covering(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("roof:" + anchor_id).hash()
	if cluster_is_elven(cluster, catalogue, overlay):
		covering = "elven"
		elven_look = elven_lid_look(cluster, catalogue, overlay)
		var steep: Vector2 = covering_kind()["rise"]
		rise = snappedf(rng.randf_range(steep.x, steep.y), 0.05)
		return
	if cluster_is_hide(cluster, catalogue, overlay):
		covering = "hide"
		var pitch: Vector2 = HIDE_COVERING["rise"]
		rise = snappedf(rng.randf_range(pitch.x, pitch.y), 0.05)
		return
	if cluster_is_stone(cluster, catalogue, overlay):
		covering = "stone"
		rise = STONE_PARAPET_HEIGHT
		return
	var place: String = place_of(cluster, catalogue)
	var area: String = catalogue.field(place, "area", "") if not place.is_empty() else ""
	var weights: Array = (COVERING_WEIGHTS.get(area, DEFAULT_WEIGHTS) as Array).duplicate()
	if (cluster["rooms"] as Array).size() >= 3:
		weights = [float(weights[0]) * 0.4, float(weights[1]) * 1.2, float(weights[2]) * 1.6]
	var total: float = 0.0
	for weight: Variant in weights:
		total += float(weight)
	var pick: float = rng.randf() * total
	var names: Array = ["thatch", "shingles", "slate"]
	covering = names[names.size() - 1]
	for i: int in range(names.size()):
		pick -= float(weights[i])
		if pick < 0.0:
			covering = names[i]
			break
	var span: Vector2 = COVERINGS[covering]["rise"]
	rise = snappedf(rng.randf_range(span.x, span.y), 0.05)

func cover_from_walls() -> void:
	if map_catalogue == null or covering == "stone" or rooms.is_empty():
		return
	var looks: Array[String] = []
	for room: String in rooms:
		looks.append(BakedRooms.word(map_catalogue, room, "wall_look") if map_catalogue.room_table.has(room) else "")
	if looks.all(func(word: String) -> bool: return word in CLOTH_LOOKS):
		covering = CLOTH_COVERING
		cloth_look = looks[maxi(rooms.find(anchor_id), 0)]
		rise = CLOTH_RISE
	elif covering == "elven" and str(roof_facts.get("elven_roof", "")).is_empty() \
			and looks.all(func(word: String) -> bool: return word == BakedRooms.LOGS):
		covering = "thatch"
		var rng := RandomNumberGenerator.new()
		rng.seed = ("roof:" + anchor_id).hash()
		var span: Vector2 = COVERINGS[covering]["rise"]
		rise = snappedf(rng.randf_range(span.x, span.y), 0.05)
	else:
		return
	elven_look = ""

func covering_material(look: Dictionary, source: StandardMaterial3D) -> ShaderMaterial:
	var kind: Dictionary = covering_kind()
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.45) * (kind["tint"] as Color) * weathering()
	if source == null:
		var plain: Color = tint * PLAIN_SHADE
		plain.a = tint.a
		return Palette.shade(null, plain, 1.0, 0.02, int(kind["detail"]))
	return Palette.shade(source, tint, ROOF_SATURATION, 0.02, int(kind["detail"]))

func covering_kind() -> Dictionary:
	if covering == "elven":
		return ELVEN_LOOKS.get(elven_look, ELVEN)
	if covering == "stone":
		return STONE_COVERING
	if covering == "hide":
		return HIDE_COVERING
	return COVERINGS.get(covering, COVERINGS["thatch"])

static func cluster_is_hide(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	if catalogue == null or overlay == null or (not overlay.looks.is_valid() and not overlay.look_rule.is_valid()):
		return false
	var hides: int = 0
	var rooms_read: Array = cluster.get("rooms", [])
	for room: Variant in rooms_read:
		if catalogue.room_table.has(str(room)):
			hides += int(TypedRead.text(TypedRead.dict(overlay.resolve(catalogue, str(room)), "materials"), "roof") == "hide")
	return hides > 0 and hides * 2 >= rooms_read.size()

static func cluster_is_stone(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	if not TypedRead.arr_of((cluster.get("roof", {}) as Dictionary).get("domes", [])).is_empty():
		return true
	if catalogue == null or overlay == null or (not overlay.looks.is_valid() and not overlay.look_rule.is_valid()):
		return false
	var stone: int = 0
	var timber: int = 0
	var check_rooms: Array = cluster.get("rooms", [])
	if check_rooms.is_empty():
		var place: String = place_of(cluster, catalogue)
		if not place.is_empty():
			check_rooms = [place]
	for room: Variant in check_rooms:
		var id: String = str(room)
		if not catalogue.room_table.has(id):
			continue
		var materials: Variant = overlay.resolve(catalogue, id).get("materials")
		if not materials is Dictionary:
			continue
		var roof_mat: String = str((materials as Dictionary).get("roof", ""))
		if roof_mat == "stone":
			stone += 1
		elif roof_mat == "timber":
			timber += 1
	return stone > 0 and stone >= timber

static func elven_lid_look(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay) -> String:
	if catalogue == null or overlay == null:
		return ""
	var stated: String = str((cluster.get("roof", {}) as Dictionary).get("elven_roof", ""))
	if not ELVEN_LOOKS.has(stated):
		return ""
	stated = look_of_place(place_of(cluster, catalogue), stated, catalogue)
	if stated.is_empty():
		return "slate"
	var pavilion: RegEx = WordLists.rx("map_roof.PAVILION_NAMES")
	for id: Variant in cluster.get("rooms", []):
		if catalogue.room_table.has(str(id)) and pavilion.search(catalogue.room_table.name_of(str(id))) != null:
			return PAVILION_LOOK
	return stated

static func look_of_place(room: String, stated: String, catalogue: MapCatalogue) -> String:
	if room.is_empty() or catalogue.layout == null:
		return stated
	var places := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ELVEN_LOOKS_PATH)), "places")
	var frame: StringName = catalogue.layout.space_of(room)
	while frame != MapLayout.WORLD and not places.has(str(frame)):
		frame = catalogue.layout.parent_of(frame)
	var place := TypedRead.dict(places, str(frame))
	var own := TypedRead.dict(place, "own")
	var key := RoomKey.of(catalogue, room, RoomKey.Purpose.PORTABLE)
	return str(own[key]) if own.has(key) else str(TypedRead.dict(place, "wears").get(stated, stated))

static func place_of(cluster: Dictionary, catalogue: MapCatalogue) -> String:
	var place: String = str(cluster.get("place", ""))
	if place.is_empty():
		place = str(cluster.get("anchor", ""))
	return place if catalogue != null and catalogue.room_table.has(place) else ""

static func cluster_is_elven(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	if str(cluster.get("culture", "")) in ELVEN_CULTURES:
		return true
	if catalogue == null or overlay == null:
		return false
	var place: String = place_of(cluster, catalogue)
	if is_elven(catalogue, overlay, place):
		return true
	for room: Variant in cluster.get("rooms", []):
		if is_elven(catalogue, overlay, str(room)):
			return true
	var around: Array = cluster.get("rooms", [])
	if around.is_empty() and not place.is_empty():
		around = [place]
	return not around.is_empty() and str((cluster.get("roof", {}) as Dictionary).get("culture_around", "")) in ELVEN_CULTURES

static func flank_place(catalogue: MapCatalogue, overlay: MapOverlay, flank: Array) -> String:
	var first: String = ""
	for room: Variant in flank:
		if catalogue == null or not catalogue.room_table.has(str(room)):
			continue
		if is_elven(catalogue, overlay, str(room)):
			return str(room)
		if first.is_empty():
			first = str(room)
	return first

static func is_elven(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if catalogue == null or overlay == null or not catalogue.room_table.has(id):
		return false
	return BakedRooms.word(catalogue, id, "culture") in ELVEN_CULTURES

const PLAIN_SHADE: float = 0.56

func weathering() -> Color:
	var steps: Array[Color] = [Color(0.9, 0.9, 0.9), Color(0.95, 0.94, 0.92), Color.WHITE,
		Color(1.05, 1.04, 1.02), Color(1.0, 1.02, 1.06)]
	return steps[absi(("weather:" + anchor_id).hash()) % steps.size()]

func add_chimney(covered: Array, anchor: Vector3i, ridge_x: bool, eaves: Dictionary[Vector3i, Array]) -> void:
	if covering in ["slate", "elven", "hide"] or rooms.size() > 3 or pieces.is_empty() or covered.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = ("chimney:" + anchor_id).hash()
	var hearth := ChimneySmoke.hearth_of(map_catalogue, rooms)
	if rng.randf() > CHIMNEY_CHANCE and hearth != ChimneySmoke.Hearth.SMITHY:
		return
	var cell: Vector3i = covered[rng.randi() % covered.size()]
	var footprint: Rect2 = cell_footprint(eaves.get(cell, [true, true, true, true]))
	var half_across: float = (footprint.size.y if ridge_x else footprint.size.x) * 0.5
	var half_along: float = (footprint.size.x if ridge_x else footprint.size.y) * 0.5
	var along: float = rng.randf_range(-0.45, 0.45) * half_along
	var across: float = rng.randf_range(0.25, 0.4) * half_across * (1.0 if rng.randf() < 0.5 else -1.0)
	const WIDTH: float = 0.9
	var low: float = base + rise * (1.0 - maxf((absf(across) + WIDTH * 0.5) / half_across,
		(absf(along) + WIDTH * 0.5) / half_along))
	var high: float = base + rise * (1.0 - maxf(absf(across) - WIDTH * 0.5, 0.0) / half_across)
	var bottom: float = maxf(base + 0.3, low - 0.6)
	var top: float = high + rng.randf_range(0.9, 1.3)
	var stack := ShapeLibrary.make_box(Vector3(WIDTH, top - bottom, WIDTH))
	var cap := ShapeLibrary.make_box(Vector3(WIDTH + 0.2, 0.14, WIDTH + 0.2))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	GpuReadback.append(surface, stack, 0, Transform3D(Basis(), Vector3(0.0, (top - bottom) * 0.5, 0.0)))
	GpuReadback.append(surface, cap, 0, Transform3D(Basis(), Vector3(0.0, top - bottom, 0.0)))
	var mesh: ArrayMesh = GpuReadback.made(surface)
	var centre: Vector2 = footprint.get_center()
	var place := Vector3(centre.x, 0.0, centre.y) + (Vector3(along, 0.0, across) if ridge_x else Vector3(across, 0.0, along))
	var view := MeshInstance3D.new()
	view.name = "Chimney"
	view.mesh = mesh
	var material: ShaderMaterial = Palette.shade(null, Color(0.42, 0.40, 0.37) * weathering(), 1.0, 0.0, Palette.DETAIL_ROCK)
	view.material_override = material
	view.set_meta("opaque_material", material)
	DrawReach.none(view)
	var roof: MeshInstance3D = pieces[0]
	view.position = offset(cell - anchor) + place + Vector3(0.0, bottom, 0.0) - roof.position
	roof.add_child(view)
	if hearth != ChimneySmoke.Hearth.COLD:
		glows.append(ChimneySmoke.rise(view, Vector3(0.0, top - bottom + 0.1, 0.0), hearth, anchor_id))

func build_fascia(cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, look: Dictionary, out: float = FASCIA_OUT) -> void:
	var walls: float = wall_height()
	if walls <= 0.0 or base - walls < FASCIA_MIN:
		return
	var sides: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	var half: float = Grid.SIZE / 2.0
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any: bool = false
	for cell: Vector3i in cells:
		var reach: Array = eaves.get(cell, [true, true, true, true])
		var open: Array[bool] = []
		for side: int in range(4):
			open.append(bool(reach[side]) and not present.has(cell + Grid.OFFSETS[side]))
		var origin: Vector3 = offset(cell - anchor)
		for side: int in range(4):
			if not open[side]:
				continue
			var normal: Vector3 = sides[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			var before: float = out if open[sides.find(-tangent)] else 0.0
			var after: float = out if open[sides.find(tangent)] else 0.0
			var plane: Vector3 = origin + normal * (half + out)
			var a: Vector3 = plane - tangent * (half + before)
			var b: Vector3 = plane + tangent * (half + after)
			quad(surface, a, b, b + Vector3.UP, a + Vector3.UP)
			any = true
	if not any:
		return
	var board: ArrayMesh = GpuReadback.made(surface)
	add_mesh(board, fascia_material(look), "Fascia")
	fascia = pieces.back()
	fascia_extra = ELVEN_KICK * 0.9 if covering == "elven" and kit.is_empty() else 0.0
	set_fascia(walls)

static func cell_footprint(reach: Array) -> Rect2:
	var half: float = Grid.SIZE / 2.0
	var west: float = half + (EAVE if bool(reach[0]) else 0.0)
	var north: float = half + (EAVE if bool(reach[1]) else 0.0)
	var east: float = half + (EAVE if bool(reach[2]) else 0.0)
	var south: float = half + (EAVE if bool(reach[3]) else 0.0)
	return Rect2(-west, -north, west + east, north + south)

func build_elven_roof(cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, ridge_x: bool, look: Dictionary) -> void:
	var half: float = Grid.SIZE / 2.0
	var along: Vector3 = Vector3.RIGHT if ridge_x else Vector3.FORWARD
	var across: Vector3 = Vector3.FORWARD if ridge_x else Vector3.RIGHT
	var along_step: Vector3i = Vector3i(1, 0, 0) if ridge_x else Vector3i(0, 1, 0)
	var across_step: Vector3i = Vector3i(0, 1, 0) if ridge_x else Vector3i(1, 0, 0)
	var slopes := SurfaceTool.new()
	slopes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gables := SurfaceTool.new()
	gables.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any_gable: bool = false
	finials.clear()
	for cell: Vector3i in cells:
		var origin: Vector3 = offset(cell - anchor)
		var reach: Array = eaves.get(cell, [true, true, true, true])
		var span: Dictionary[int, float] = {}
		var kicked: Dictionary[int, bool] = {}
		for way: int in [-1, 1]:
			var step: Vector3i = across_step * way
			var out: bool = not present.has(cell + step) and bool(reach[Grid.OFFSETS.find(step)])
			kicked[way] = out
			span[way] = half + (EAVE if out else 0.0)
		var gabled: Dictionary[int, bool] = {}
		var past: Dictionary[int, float] = {}
		for end: int in [-1, 1]:
			var step: Vector3i = along_step * end
			gabled[end] = not present.has(cell + step)
			past[end] = EAVE if gabled[end] and bool(reach[Grid.OFFSETS.find(step)]) else 0.0
		var low: float = -(half + past[-1])
		var high: float = half + past[1]
		for way: int in [-1, 1]:
			var facing: Vector3 = Vector3.UP + across * float(way)
			for i: int in range(ELVEN_STEPS):
				var p0: Vector3 = slope_point(origin, across, way, span[way], kicked[way], float(i) / ELVEN_STEPS)
				var p1: Vector3 = slope_point(origin, across, way, span[way], kicked[way], float(i + 1) / ELVEN_STEPS)
				facing_quad(slopes, p0 + along * low, p0 + along * high, p1 + along * high, p1 + along * low, facing)
		for end: int in [-1, 1]:
			if not gabled[end]:
				continue
			any_gable = true
			var out_dir: Vector3 = along * float(end)
			var plane: Vector3 = origin + out_dir * (half + (FASCIA_OUT - 0.03 if past[end] > 0.0 else 0.0))
			add_gable(gables, plane, across, span, kicked, out_dir)
			var edge: Vector3 = origin + out_dir * ((high if end > 0 else -low) + 0.02)
			for way: int in [-1, 1]:
				for i: int in range(ELVEN_STEPS):
					var p0: Vector3 = slope_point(edge, across, way, span[way], kicked[way], float(i) / ELVEN_STEPS)
					var p1: Vector3 = slope_point(edge, across, way, span[way], kicked[way], float(i + 1) / ELVEN_STEPS)
					var lift0: Vector3 = Vector3.UP * BARGE_LIFT
					var drop0: Vector3 = Vector3(p0.x, maxf(p0.y - BARGE_DEPTH, base), p0.z)
					var drop1: Vector3 = Vector3(p1.x, maxf(p1.y - BARGE_DEPTH, base), p1.z)
					facing_quad(trim, p0 + lift0, p1 + lift0, drop1, drop0, out_dir)
					var inward: Vector3 = -out_dir * BARGE_WIDTH
					facing_quad(trim, p0 + lift0, p1 + lift0, p1 + lift0 + inward, p0 + lift0 + inward, Vector3.UP + across * float(way))
			var peak: Vector3 = edge - out_dir * (BARGE_WIDTH * 0.5) + Vector3.UP * (base + rise + BARGE_LIFT - 0.1)
			add_finial(trim, peak)
			finials.append(peak)
	add_surface(slopes, Palette.both(covering_material(look, null)), "Slopes")
	if any_gable:
		add_surface(gables, Palette.both(Palette.shade(null, ELVEN_GABLE, 1.0, 0.0, Palette.DETAIL_NONE)), "Gables")
		add_surface(trim, Palette.both(Palette.shade(null, ELVEN_TRIM * weathering(), 1.0, 0.0, Palette.DETAIL_NONE)), "Trim")
	build_fascia(cells, present, eaves, anchor, look)

func elven_height(s: float, kicked: bool) -> float:
	var height: float = rise * ((1.0 - ELVEN_SAG) * s + ELVEN_SAG * s * s)
	if kicked:
		height += ELVEN_KICK * pow(1.0 - s, 4.0)
	return height

func slope_point(origin: Vector3, across: Vector3, way: int, span: float, kicked: bool, s: float) -> Vector3:
	return origin + across * float(way) * span * (1.0 - s) + Vector3.UP * (base + elven_height(s, kicked))

func add_gable(surface: SurfaceTool, plane: Vector3, across: Vector3, span: Dictionary[int, float],
		kicked: Dictionary[int, bool], out_dir: Vector3) -> void:
	var half: float = Grid.SIZE / 2.0
	var outline: Array[Vector3] = []
	for way: int in [-1, 1]:
		var reach: float = minf(half + (FASCIA_OUT - 0.03 if kicked[way] else 0.0), span[way])
		var from: float = 1.0 - reach / span[way]
		var points: Array[Vector3] = [plane + across * float(way) * reach + Vector3.UP * base]
		points.append(slope_point(plane, across, way, span[way], kicked[way], from))
		for i: int in range(1, ELVEN_STEPS + 1):
			var s: float = float(i) / ELVEN_STEPS
			if s > from + 0.001:
				points.append(slope_point(plane, across, way, span[way], kicked[way], s))
		if way > 0:
			points.reverse()
			points.remove_at(0)
		outline.append_array(points)
	var foot: Vector3 = plane + Vector3.UP * base
	for j: int in range(outline.size() - 1):
		facing_triangle(surface, foot, outline[j], outline[j + 1], out_dir)

static func add_finial(surface: SurfaceTool, foot: Vector3) -> void:
	const SIDES: int = 6
	var collar: Vector3 = foot + Vector3.UP * FINIAL_COLLAR
	var apex: Vector3 = foot + Vector3.UP * FINIAL_HEIGHT
	for i: int in range(SIDES):
		var d0 := Vector3(cos(TAU * i / SIDES), 0.0, sin(TAU * i / SIDES))
		var d1 := Vector3(cos(TAU * (i + 1) / SIDES), 0.0, sin(TAU * (i + 1) / SIDES))
		var out: Vector3 = d0 + d1
		facing_quad(surface, foot + d0 * FINIAL_COLLAR_RADIUS, foot + d1 * FINIAL_COLLAR_RADIUS,
			collar + d1 * FINIAL_COLLAR_RADIUS, collar + d0 * FINIAL_COLLAR_RADIUS, out)
		facing_quad(surface, collar + d0 * FINIAL_COLLAR_RADIUS, collar + d1 * FINIAL_COLLAR_RADIUS,
			collar + d1 * FINIAL_RADIUS, collar + d0 * FINIAL_RADIUS, Vector3.UP)
		facing_triangle(surface, collar + d0 * FINIAL_RADIUS, collar + d1 * FINIAL_RADIUS, apex, out)

static func facing_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3) -> void:
	var normal: Vector3 = (b - a).cross(c - a)
	if normal.length_squared() < 1e-10:
		return
	if normal.dot(toward) < 0.0:
		triangle(surface, a, c, b)
	else:
		triangle(surface, a, b, c)

static func facing_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3) -> void:
	facing_triangle(surface, a, b, c, toward)
	facing_triangle(surface, a, c, d, toward)

func build_stone_roof(cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, look: Dictionary) -> void:
	var sides: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	var half: float = Grid.SIZE / 2.0
	var y_deck: float = base + STONE_DECK_HEIGHT
	var y_top: float = base + rise
	var parapet := SurfaceTool.new()
	parapet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var deck := SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector3i in cells:
		var origin: Vector3 = offset(cell - anchor)
		var reach: Array = eaves.get(cell, [true, true, true, true])
		var exposed: Array[bool] = []
		var out_reach: Array[float] = []
		for side: int in range(4):
			var is_out: bool = not present.has(cell + Grid.OFFSETS[side])
			exposed.append(is_out)
			out_reach.append(STONE_CORNICE if is_out and bool(reach[side]) else 0.0)
		var x0: float = origin.x - (half + out_reach[0])
		var x1: float = origin.x + (half + out_reach[2])
		var z0: float = origin.z - (half + out_reach[1])
		var z1: float = origin.z + (half + out_reach[3])
		facing_quad(deck, Vector3(x0, origin.y + y_deck, z0), Vector3(x1, origin.y + y_deck, z0),
			Vector3(x1, origin.y + y_deck, z1), Vector3(x0, origin.y + y_deck, z1), Vector3.UP)
		facing_quad(deck, Vector3(x0, origin.y + base, z0), Vector3(x1, origin.y + base, z0),
			Vector3(x1, origin.y + base, z1), Vector3(x0, origin.y + base, z1), Vector3.DOWN)
		for side: int in range(4):
			if not exposed[side]:
				continue
			var normal: Vector3 = sides[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			var before_side: int = sides.find(-tangent)
			var after_side: int = sides.find(tangent)
			var outer_dist: float = half + out_reach[side]
			var inner_dist: float = outer_dist - STONE_PARAPET_THICK
			var out_before: float = half + out_reach[before_side]
			var out_after: float = half + out_reach[after_side]
			var in_before: float = out_before - (STONE_PARAPET_THICK if exposed[before_side] else 0.0)
			var in_after: float = out_after - (STONE_PARAPET_THICK if exposed[after_side] else 0.0)
			var a_out: Vector3 = origin + normal * outer_dist - tangent * out_before
			var b_out: Vector3 = origin + normal * outer_dist + tangent * out_after
			var a_in: Vector3 = origin + normal * inner_dist - tangent * in_before
			var b_in: Vector3 = origin + normal * inner_dist + tangent * in_after
			facing_quad(parapet, a_out + Vector3.UP * base, b_out + Vector3.UP * base,
				b_out + Vector3.UP * y_top, a_out + Vector3.UP * y_top, normal)
			facing_quad(parapet, a_in + Vector3.UP * y_deck, b_in + Vector3.UP * y_deck,
				b_in + Vector3.UP * y_top, a_in + Vector3.UP * y_top, -normal)
			facing_quad(parapet, a_out + Vector3.UP * y_top, b_out + Vector3.UP * y_top,
				b_in + Vector3.UP * y_top, a_in + Vector3.UP * y_top, Vector3.UP)
			if not exposed[before_side]:
				facing_quad(parapet, a_out + Vector3.UP * base, a_in + Vector3.UP * base,
					a_in + Vector3.UP * y_top, a_out + Vector3.UP * y_top, -tangent)
			if not exposed[after_side]:
				facing_quad(parapet, b_out + Vector3.UP * base, b_in + Vector3.UP * base,
					b_in + Vector3.UP * y_top, b_out + Vector3.UP * y_top, tangent)
	var stone_tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.45) * (STONE_COVERING["tint"] as Color) * weathering()
	add_surface(parapet, Palette.both(Palette.shade(null, stone_tint, 1.0, 0.02, Palette.DETAIL_ROCK)), "StoneRoof")
	add_surface(deck, Palette.both(Palette.shade(null, stone_tint.darkened(0.14), 1.0, 0.02, Palette.DETAIL_ROCK)), "StoneDeck")
	build_fascia(cells, present, eaves, anchor, look, STONE_CORNICE)

func build_plain_roof(cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, ridge_x: bool, look: Dictionary) -> void:
	var slopes := SurfaceTool.new()
	slopes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gables := SurfaceTool.new()
	gables.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any_gable: bool = false
	for cell: Vector3i in cells:
		var origin: Vector3 = offset(cell - anchor)
		any_gable = add_cell(slopes, gables, origin, cell, present, ridge_x,
			eaves.get(cell, [true, true, true, true])) or any_gable
	add_surface(slopes, Palette.both(covering_material(look, null)), "Slopes")
	if any_gable:
		add_surface(gables, Palette.both(Palette.shade(null, look.get("gable", Color(0.58, 0.53, 0.45)) as Color, 1.0, 0.0,
			Palette.DETAIL_NONE)), "Gables")
	add_chimney(cells, anchor, ridge_x, eaves)

func build_cloth_roof(cells: Array, present: Dictionary[Vector3i, bool], anchor: Vector3i, ridge_x: bool,
		look: Dictionary) -> void:
	var slopes := SurfaceTool.new()
	var gables := SurfaceTool.new()
	for surface: SurfaceTool in [slopes, gables]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along_step := Vector3i(1, 0, 0) if ridge_x else Vector3i(0, 1, 0)
	var any_gable: bool = false
	for cell: Vector3i in cells:
		var ends: Array[float] = []
		for end: float in [-1.0, 1.0]:
			if not present.has(cell + along_step * int(end)):
				ends.append(end)
		any_gable = any_gable or not ends.is_empty()
		WallPieces.build_cloth_lid(slopes, gables, cloth_look, offset(cell - anchor) + Vector3.UP * base, cell, ridge_x,
			rise, ends)
	var cloth: ShaderMaterial = Palette.both(WallPieces.material(cloth_look,
		look.get("tint", Palette.COUNTRY) as Color, float(look.get("saturation", 1.0))))
	add_surface(slopes, cloth, "Slopes")
	if any_gable:
		add_surface(gables, cloth, "Gables")

const DOME_SHARE: float = 0.8
const DOME_RISE: float = 0.55
const DRUM_OVER: float = 0.6
const DOME_SIDES: int = 32
const DOME_RINGS: int = 8

func add_domes(covered: Array, anchor: Vector3i, look: Dictionary) -> void:
	var domes: Array = TypedRead.arr_of(roof_facts.get("domes", []))
	if domes.is_empty():
		return
	var drum := SurfaceTool.new()
	drum.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any: bool = false
	for i: int in range(mini(rooms.size(), cells.size())):
		if not rooms[i] in domes or not cells[i] in covered:
			continue
		var rect: Rect2 = room_rect(rooms[i], cells[i])
		var middle: Vector3 = offset(cells[i] - anchor) + Vector3((rect.get_center().x - cells[i].x) * Grid.SIZE, 0.0,
			-(rect.get_center().y - cells[i].y) * Grid.SIZE)
		add_dome(drum, cap, middle, minf(rect.size.x, rect.size.y) * Grid.SIZE * 0.5 * DOME_SHARE, base, base + rise + DRUM_OVER)
		any = true
	if not any:
		return
	var stone: Color = look.get("gable", Color(0.58, 0.53, 0.45))
	add_surface(drum, Palette.both(Palette.shade(null, stone, 1.0, 0.0, Palette.DETAIL_NONE)), "DomeDrum")
	add_surface(cap, Palette.both(Palette.shade(null, stone.darkened(0.12), 1.0, 0.0, Palette.DETAIL_NONE)), "Dome")

func room_rect(room: String, cell: Vector3i) -> Rect2:
	if map_catalogue == null or map_catalogue.layout == null or not map_catalogue.room_table.has(room):
		return RectIndex.cell_rect(cell)
	var rect: Rect2 = RectIndex.authored_rect(map_catalogue.layout, room) if framed else map_catalogue.layout.rect_of(room)
	return rect if rect.has_area() else RectIndex.cell_rect(cell)

static func add_dome(drum: SurfaceTool, cap: SurfaceTool, middle: Vector3, radius: float, foot: float, spring: float) -> void:
	var height: float = radius * DOME_RISE
	for k: int in range(DOME_SIDES):
		var a: float = TAU * k / DOME_SIDES
		var b: float = TAU * (k + 1) / DOME_SIDES
		var out_a := Vector3(cos(a), 0.0, sin(a))
		var out_b := Vector3(cos(b), 0.0, sin(b))
		var low_a: Vector3 = middle + out_a * radius + Vector3.UP * foot
		var low_b: Vector3 = middle + out_b * radius + Vector3.UP * foot
		var high_a: Vector3 = middle + out_a * radius + Vector3.UP * spring
		var high_b: Vector3 = middle + out_b * radius + Vector3.UP * spring
		facing_quad(drum, low_a, low_b, high_b, high_a, (out_a + out_b) * 0.5)
		for ring: int in range(DOME_RINGS):
			var t0: float = PI * 0.5 * ring / DOME_RINGS
			var t1: float = PI * 0.5 * (ring + 1) / DOME_RINGS
			var p00: Vector3 = middle + out_a * radius * cos(t0) + Vector3.UP * (spring + height * sin(t0))
			var p01: Vector3 = middle + out_b * radius * cos(t0) + Vector3.UP * (spring + height * sin(t0))
			var p11: Vector3 = middle + out_b * radius * cos(t1) + Vector3.UP * (spring + height * sin(t1))
			var p10: Vector3 = middle + out_a * radius * cos(t1) + Vector3.UP * (spring + height * sin(t1))
			var centre: Vector3 = middle + Vector3.UP * spring
			var corners: Array[Vector3] = [p00, p11, p01]
			if ring < DOME_RINGS - 1:
				corners.append_array([p00, p10, p11])
			if (p11 - p00).cross(p01 - p00).dot(p00 - centre) < 0.0:
				corners.reverse()
			for corner: Vector3 in corners:
				var from: Vector3 = corner - centre
				cap.set_normal(Vector3(from.x / (radius * radius), from.y / (height * height), from.z / (radius * radius)).normalized())
				cap.add_vertex(corner)

static func offset(step: Vector3i) -> Vector3:
	return Vector3(step.x * Grid.SIZE, step.z * Grid.LEVEL_HEIGHT, -step.y * Grid.SIZE)

func add_cell(slopes: SurfaceTool, gables: SurfaceTool, origin: Vector3, cell: Vector3i,
		present: Dictionary[Vector3i, bool], ridge_x: bool, reach: Array = [true, true, true, true]) -> bool:
	var half: float = Grid.SIZE / 2.0
	var along := Vector3.RIGHT if ridge_x else Vector3.FORWARD
	var across := Vector3.FORWARD if ridge_x else Vector3.RIGHT
	var along_step := Vector3i(1, 0, 0) if ridge_x else Vector3i(0, 1, 0)
	var across_step := Vector3i(0, 1, 0) if ridge_x else Vector3i(1, 0, 0)
	var ridge: Vector3 = origin + Vector3.UP * (base + rise)
	var gabled: bool = false
	for side: float in [-1.0, 1.0]:
		var joined: bool = present.has(cell + across_step * int(side))
		var index: int = (3 if side < 0.0 else 1) if ridge_x else (0 if side < 0.0 else 2)
		var overhang: bool = not joined and bool(reach[index])
		var eave: Vector3 = origin + across * side * (half + (EAVE if overhang else 0.0)) + Vector3.UP * base
		var a: Vector3 = eave - along * half
		var b: Vector3 = eave + along * half
		var c: Vector3 = ridge + along * half
		var d: Vector3 = ridge - along * half
		if (b - a).cross(c - a).dot(Vector3.UP + across * side) > 0.0:
			quad(slopes, a, b, c, d)
		else:
			quad(slopes, b, a, d, c)
	for end: float in [-1.0, 1.0]:
		if present.has(cell + along_step * int(end)):
			continue
		gabled = true
		var face: Vector3 = origin + along * end * half
		var left: Vector3 = face - across * half + Vector3.UP * base
		var right: Vector3 = face + across * half + Vector3.UP * base
		var peak: Vector3 = face + Vector3.UP * (base + rise)
		if (right - left).cross(peak - left).dot(along * end) > 0.0:
			triangle(gables, left, right, peak)
		else:
			triangle(gables, right, left, peak)
	return gabled

static func fascia_material(look: Dictionary) -> StandardMaterial3D:
	return MaterialLibrary.standard((look.get("gable", Color(0.5, 0.45, 0.38)) as Color) * 0.5, 0.95, MaterialLibrary.CULL_OFF)

static func warm_drawn() -> Array[Dictionary]:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	quad(surface, Vector3.ZERO, Vector3.RIGHT, Vector3(1.0, 1.0, 0.0), Vector3.UP)
	var board: ArrayMesh = GpuReadback.made(surface)
	var drawn: Array[Dictionary] = []
	var solid: Material = fascia_material({})
	for look: Material in [solid, Palette.lensed(solid)]:
		var view := MeshInstance3D.new()
		view.mesh = board
		view.material_override = look
		drawn.append({"piece": view})
	return drawn

static func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	triangle(surface, a, b, c)
	triangle(surface, a, c, d)

static func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	for point: Vector3 in [a, b, c]:
		surface.set_normal(normal)
		surface.add_vertex(point)

func add_surface(surface: SurfaceTool, material: Material, label: String) -> void:
	var mesh: ArrayMesh = GpuReadback.made(surface)
	if mesh == null or mesh.get_surface_count() == 0:
		return
	add_mesh(mesh, material, label)

func label_of(piece: Node) -> String:
	var at: int = pieces.find(piece)
	return labels[at] if at >= 0 and at < labels.size() else str(piece.name)

var wall_sources: Array[Dictionary] = []
var side_walls: Array[Dictionary] = []

func floor_y() -> float:
	var foot: float = 0.0
	for piece: MeshInstance3D in pieces:
		if piece.has_meta(MODEL_FOOT):
			foot = piece.get_meta(MODEL_FOOT)
			break
	var placed: Transform3D = global_transform if is_inside_tree() else transform
	return (placed * Vector3(0.0, foot, 0.0)).y

func drawn_scale() -> float:
	return clampf((global_transform if is_inside_tree() else transform).basis.x.length(), 0.001, 1.0)

func low_edge() -> float:
	return SightCone.low_wall(floor_y(), drawn_scale())

func open_walls(camera: Camera3D, focus: Vector3, on: bool) -> void:
	if on and side_walls.is_empty():
		lay_sides()
	if side_walls.is_empty():
		return
	if on:
		for piece: MeshInstance3D in pieces:
			if piece.has_meta(STANDS_WALL):
				piece.visible = false
		if window_panes != null:
			window_panes.visible = false
	var low: float = low_edge()
	for side: Dictionary in side_walls:
		var at: Node3D = side["like"]
		var from: Vector3 = at.global_transform * (side["from"] as Vector3)
		var to: Vector3 = at.global_transform * (side["to"] as Vector3)
		from.y = floor_y()
		to.y = from.y
		var normal: Vector3 = (at.global_transform.basis * (side["normal"] as Vector3)).normalized()
		var cut: bool = on and SightCone.Wall.fades(camera, from, to, normal, focus, true, drawn_scale())
		for piece: GeometryInstance3D in side["pieces"]:
			piece.transform = at.transform
			piece.visible = on
			PieceSurfaces.claim(piece, PieceSurfaces.LOW_WALL, low if cut else null)

func lay_sides() -> void:
	for source: Dictionary in wall_sources:
		if not is_instance_valid(source["like"]):
			continue
		var like: MeshInstance3D = source["like"]
		var src: Dictionary = source["crown"]
		var shift: Vector3 = source["shift"]
		var dress: Dictionary[StringName, Variant] = source["dress"]
		for line: Dictionary in HouseKitCrown.wall_sides(TypedRead.arr(src, "placements")):
			var pour := HouseKitCrown.Pour.new(true)
			var panes := HouseKitCrown.Panes.new("", false)
			panes.lodge(src, anchor_id, WindowLight.use_of(map_catalogue, HouseKitCrown.house_under(self, anchor_id)))
			HouseKitCrown.append_plan(src.merged({"placements": line["rows"]}, true), shift, pour, pour, panes)
			var made: Array[GeometryInstance3D] = []
			for node: MeshInstance3D in pour.nodes():
				PieceSurfaces.dress(node, dress)
				made.append(node)
			if not panes.poses.is_empty():
				made.append(panes.node())
			for node: GeometryInstance3D in made:
				node.transform = like.transform
				like.get_parent().add_child(node)
			var axis: int = line["axis"]
			var from := Vector3.ZERO
			from[axis] = line["at"]
			from[2 - axis] = line["low"]
			var to: Vector3 = from
			to[2 - axis] = line["high"]
			var normal := Vector3.ZERO
			normal[axis] = 1.0
			side_walls.append({"like": like, "from": from + shift, "to": to + shift, "normal": normal, "pieces": made})

func add_mesh(mesh: Mesh, material: Material, label: String) -> void:
	var view := MeshInstance3D.new()
	view.name = label
	view.mesh = mesh
	view.material_override = material
	view.set_meta("opaque_material", material)
	DrawReach.none(view)
	add_child(view)
	pieces.append(view)
	labels.append(label)
	if faded:
		fade_piece(view, true)

var stands_walls: bool = false
var walls_room: bool = false
var walled_rooms: Array[String] = []
var bodied: Array[String] = []
var annex_stands: bool = false

func walls_stand() -> bool:
	return stands_walls or annex_stands

func draws_walls() -> bool:
	return walls_room if stands_walls else visible and not taken_inside

func draws_walls_of(id: String) -> bool:
	if bodied.is_empty():
		return draws_walls()
	if bodied.has(id):
		return walled_rooms.has(id)
	return walls_room or (visible and not taken_inside)

func take_off(inside: bool) -> void:
	if walls_stand():
		visible = true
		taken_inside = inside
		show_windows()
		for piece: MeshInstance3D in pieces:
			piece.visible = not inside or piece.has_meta(STANDS_WALL)
		return
	if keeps_inside or turf_front.is_empty():
		visible = keeps_inside or not inside
		taken_inside = false
		return
	visible = true
	taken_inside = inside
	show_windows()
	for piece: MeshInstance3D in pieces:
		piece.visible = not inside or label_of(piece) in FRONT_PARTS

func front_blocks(eye: Vector3, focus: Vector3) -> bool:
	if keeps_inside or turf_front.is_empty():
		return keeps_inside and SightCone.Model.covers_figure(pieces, eye, focus)
	var at: Vector3 = global_transform * _front_at
	var out: Vector3 = (global_transform.basis * _front_out).normalized()
	return (eye - at).dot(out) > 0.0 and (focus - at).dot(out) < 0.0

func both_faces(material: Material) -> Material:
	var shaded := material as ShaderMaterial
	return Palette.both(shaded) if keeps_inside and Palette.opens(shaded) else material

func seen_through(material: Material, plate_top: float) -> Material:
	var shaded := material as ShaderMaterial
	return Palette.opened(shaded, plate_top) if keeps_inside and Palette.opens(shaded) else Palette.lensed(material)

var _worn_top: float = SightCone.NO_PLATE
var _low_wall: float = Palette.STOREY_UNCUT

func plate_top() -> float:
	if is_inside_tree():
		for piece: MeshInstance3D in pieces:
			if piece.has_meta(MODEL_FOOT):
				var foot: float = piece.get_meta(MODEL_FOOT)
				return SightCone.plate_step((global_transform * Vector3(0.0, foot + SightCone.PLATE, 0.0)).y)
	return SightCone.NO_PLATE

func set_faded(value: bool, low: float = Palette.STOREY_UNCUT) -> void:
	var top: float = plate_top() if value else SightCone.NO_PLATE
	var cut: float = low if value else Palette.STOREY_UNCUT
	if value == faded and top == _worn_top and cut == _low_wall:
		return
	faded = value
	_worn_top = top
	_low_wall = cut
	show_windows()
	for piece: MeshInstance3D in pieces:
		fade_piece(piece, value)
		for part: Node in piece.get_children():
			var stack := part as MeshInstance3D
			if stack != null and stack.has_meta("opaque_material"):
				fade_piece(stack, value)

func fade_piece(piece: GeometryInstance3D, on: bool) -> void:
	PieceSurfaces.claim(piece, PieceSurfaces.LOW_WALL, _low_wall if on and _low_wall < Palette.STOREY_UNCUT else null)
	PieceSurfaces.fade(piece, PieceSurfaces.IN_WAY, on, look_in_way, top_of(piece))

func top_of(piece: GeometryInstance3D) -> float:
	return _worn_top if piece.has_meta(MODEL_FOOT) else SightCone.NO_PLATE

func look_in_way(material: Material, piece: GeometryInstance3D) -> Material:
	return seen_through(material, top_of(piece))

func blocks(from: Vector3, to: Vector3) -> bool:
	if pieces.is_empty():
		return false
	var scale: float = clampf(global_transform.basis.x.length(), 0.001, 1.0)
	return SightCone.covers_box(from, to, SightCone.radius(scale, false), global_transform * extent)
