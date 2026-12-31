class_name MapRoof
extends Node3D
const LapSpy_map_roof = preload("res://tools/lap_spy.gd")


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
	LapSpy_map_roof.lap("map_roof:110")
	return room in rooms or room in capped_by or room in drawn_with

func holding() -> PackedStringArray:
	LapSpy_map_roof.lap("map_roof:113")
	var found := PackedStringArray(rooms)
	LapSpy_map_roof.lap("map_roof:114")
	found.append_array(PackedStringArray(capped_by))
	LapSpy_map_roof.lap("map_roof:115")
	found.append_array(drawn_with)
	LapSpy_map_roof.lap("map_roof:116")
	return found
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
	LapSpy_map_roof.lap("map_roof:156")
	rooms.assign(cluster["rooms"])
	LapSpy_map_roof.lap("map_roof:157")
	drawn_with = SidePieces.taken_off_with(map_catalogue, rooms)
	LapSpy_map_roof.lap("map_roof:158")
	for room: String in TypedRead.arr(cluster, "cutaway_rooms"):
		LapSpy_map_roof.lap("map_roof:159")
		if not drawn_with.has(room):
			LapSpy_map_roof.lap("map_roof:160")
			drawn_with.append(room)
	LapSpy_map_roof.lap("map_roof:161")
	roof_facts = cluster.get("roof", {})
	LapSpy_map_roof.lap("map_roof:162")
	cells.assign(cluster["cells"])
	LapSpy_map_roof.lap("map_roof:163")
	name = "Roof_" + str(cluster["anchor"])
	LapSpy_map_roof.lap("map_roof:164")
	base = eave_height()
	LapSpy_map_roof.lap("map_roof:165")
	anchor_id = str(cluster["anchor"])
	LapSpy_map_roof.lap("map_roof:166")
	var catalogue: MapCatalogue = map_catalogue
	LapSpy_map_roof.lap("map_roof:167")
	var overlay: MapOverlay = map_overlay
	LapSpy_map_roof.lap("map_roof:168")
	choose_covering(cluster, catalogue, overlay)
	LapSpy_map_roof.lap("map_roof:169")
	dug_in = bool((cluster.get("roof", {}) as Dictionary).get("smial", false))
	LapSpy_map_roof.lap("map_roof:170")
	if dug_in:
		LapSpy_map_roof.lap("map_roof:171")
		covering = "turf"
	LapSpy_map_roof.lap("map_roof:172")
	house = (cluster.get("roof", {}) as Dictionary).get("house", {})
	LapSpy_map_roof.lap("map_roof:173")
	named_model = named_model_of(cluster)
	LapSpy_map_roof.lap("map_roof:174")
	model_over = TypedRead.flag(roof_facts, "model_over")
	LapSpy_map_roof.lap("map_roof:175")
	if not named_model.is_empty():
		LapSpy_map_roof.lap("map_roof:176")
		covering = "turf"
		LapSpy_map_roof.lap("map_roof:177")
		keeps_inside = TypedRead.flag(roof_facts, "keeps_inside")
	LapSpy_map_roof.lap("map_roof:178")
	var index: int = (cluster["rooms"] as Array).find(str(cluster["anchor"]))
	LapSpy_map_roof.lap("map_roof:179")
	_anchor_cell = cells[maxi(index, 0)]
	LapSpy_map_roof.lap("map_roof:180")
	var capped: Array = cluster.get("capped", [])
	LapSpy_map_roof.lap("map_roof:181")
	var covered: Array[Vector3i] = []
	LapSpy_map_roof.lap("map_roof:182")
	lay_cells(cluster)
	LapSpy_map_roof.lap("map_roof:183")
	for i: int in range(cells.size()):
		LapSpy_map_roof.lap("map_roof:184")
		if i >= capped.size() or not bool(capped[i]):
			LapSpy_map_roof.lap("map_roof:185")
			covered.append(cells[i])
	LapSpy_map_roof.lap("map_roof:186")
	capped_by.clear()
	LapSpy_map_roof.lap("map_roof:187")
	if covered.is_empty() and not named_model.is_empty() and not cells.is_empty():
		LapSpy_map_roof.lap("map_roof:188")
		var top: int = cells[0].z
		LapSpy_map_roof.lap("map_roof:189")
		for cell: Vector3i in cells:
			LapSpy_map_roof.lap("map_roof:190")
			top = maxi(top, cell.z)
		LapSpy_map_roof.lap("map_roof:191")
		for cell: Vector3i in cells:
			LapSpy_map_roof.lap("map_roof:192")
			if cell.z == top:
				LapSpy_map_roof.lap("map_roof:193")
				covered.append(cell)
		LapSpy_map_roof.lap("map_roof:194")
		if catalogue != null:
			LapSpy_map_roof.lap("map_roof:195")
			for room: String in rooms:
				LapSpy_map_roof.lap("map_roof:196")
				for over: String in catalogue.room_table.leads(room, "up") if catalogue.room_table.has(room) else []:
					LapSpy_map_roof.lap("map_roof:197")
					if not over in rooms and not over in capped_by:
						LapSpy_map_roof.lap("map_roof:198")
						capped_by.append(over)
		LapSpy_map_roof.lap("map_roof:199")
		set_meta(CAPPED_BY, capped_by)
	LapSpy_map_roof.lap("map_roof:200")
	covered_cells = covered

func lay_cells(cluster: Dictionary) -> void:
	LapSpy_map_roof.lap("map_roof:203")
	_present.clear()
	LapSpy_map_roof.lap("map_roof:204")
	_eaves.clear()
	LapSpy_map_roof.lap("map_roof:205")
	var all_eaves: Array = cluster.get("eaves", [])
	LapSpy_map_roof.lap("map_roof:206")
	for i: int in range(cells.size()):
		LapSpy_map_roof.lap("map_roof:207")
		_present[cells[i]] = true
		LapSpy_map_roof.lap("map_roof:208")
		_eaves[cells[i]] = all_eaves[i] if i < all_eaves.size() else [true, true, true, true]

func settled_reach(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary[Vector3i, Array]:
	LapSpy_map_roof.lap("map_roof:211")
	rooms.assign(cluster["rooms"])
	LapSpy_map_roof.lap("map_roof:212")
	cells.assign(cluster["cells"])
	LapSpy_map_roof.lap("map_roof:213")
	lay_cells(cluster)
	LapSpy_map_roof.lap("map_roof:214")
	settle_eaves(catalogue, overlay)
	LapSpy_map_roof.lap("map_roof:215")
	return _eaves

func build(cluster: Dictionary, look: Dictionary) -> void:
	LapSpy_map_roof.lap("map_roof:218")
	read(cluster)
	LapSpy_map_roof.lap("map_roof:219")
	var ridge_x: bool = bool(cluster["ridge_x"])
	LapSpy_map_roof.lap("map_roof:220")
	var catalogue: MapCatalogue = map_catalogue
	LapSpy_map_roof.lap("map_roof:221")
	var overlay: MapOverlay = map_overlay
	LapSpy_map_roof.lap("map_roof:222")
	var anchor: Vector3i = _anchor_cell
	LapSpy_map_roof.lap("map_roof:223")
	var covered: Array[Vector3i] = covered_cells
	LapSpy_map_roof.lap("map_roof:224")
	var present: Dictionary[Vector3i, bool] = _present
	LapSpy_map_roof.lap("map_roof:225")
	var eaves: Dictionary[Vector3i, Array] = _eaves
	LapSpy_map_roof.lap("map_roof:226")
	if covered.is_empty():
		LapSpy_map_roof.lap("map_roof:227")
		return
	LapSpy_map_roof.lap("map_roof:228")
	settle_eaves(catalogue, overlay)
	LapSpy_map_roof.lap("map_roof:229")
	if covering == "turf":
		LapSpy_map_roof.lap("map_roof:230")
		build_turf(covered, present, eaves, anchor, look, catalogue)
	elif HouseKitCrown.build(self, anchor_id) and covering != "hide":
		LapSpy_map_roof.lap("map_roof:232")
		if fits_wall_top:
			LapSpy_map_roof.lap("map_roof:233")
			seat_on_plan(RoomBuild.new(catalogue, overlay))
	else:
		LapSpy_map_roof.lap("map_roof:235")
		if not bodied.is_empty():
			LapSpy_map_roof.lap("map_roof:236")
			covered = covered.filter(func(cell: Vector3i) -> bool: return not bodied.has(rooms[cells.find(cell)]))
		LapSpy_map_roof.lap("map_roof:237")
		cover_from_walls()
		LapSpy_map_roof.lap("map_roof:238")
		if covering == CLOTH_COVERING:
			LapSpy_map_roof.lap("map_roof:239")
			build_cloth_roof(covered, present, anchor, ridge_x, look)
		elif lid_kit().is_empty() or not build_kit_roof(covered, present, eaves, anchor, ridge_x, look, lid_kit()):
			LapSpy_map_roof.lap("map_roof:241")
			if covering == "elven":
				LapSpy_map_roof.lap("map_roof:242")
				build_elven_roof(covered, present, eaves, anchor, ridge_x, look)
			elif covering == "stone":
				LapSpy_map_roof.lap("map_roof:244")
				StoneRoof.build(self, covered, present, eaves, anchor, look)
			else:
				LapSpy_map_roof.lap("map_roof:246")
				build_plain_roof(covered, present, eaves, anchor, ridge_x, look)
			LapSpy_map_roof.lap("map_roof:247")
			add_domes(covered, anchor, look)
		LapSpy_map_roof.lap("map_roof:248")
		smoke_smithy()
	LapSpy_map_roof.lap("map_roof:249")
	HouseKitCrown.draw_annex(self, anchor_id)
	LapSpy_map_roof.lap("map_roof:250")
	darken_secret_front(covered, catalogue)
	LapSpy_map_roof.lap("map_roof:251")
	refresh_extent()
	LapSpy_map_roof.lap("map_roof:252")
	draft = null

func darken_secret_front(covered: Array[Vector3i], catalogue: MapCatalogue) -> void:
	LapSpy_map_roof.lap("map_roof:255")
	var front: Array = BuildingIndex.front_of(roof_facts, covered)
	LapSpy_map_roof.lap("map_roof:256")
	if not front.is_empty():
		LapSpy_map_roof.lap("map_roof:257")
		SecretDark.hang(self, catalogue, str(front[2]), Grid.SIDES[(TypedRead.int_val(front[1]) + 2) % 4])

func smoke_smithy() -> void:
	LapSpy_map_roof.lap("map_roof:260")
	if pieces.is_empty() or ChimneySmoke.hearth_of(map_catalogue, rooms) != ChimneySmoke.Hearth.SMITHY \
			or glows.any(func(glow: MeshInstance3D) -> bool: return ChimneySmoke.is_smoke(glow)):
		LapSpy_map_roof.lap("map_roof:262")
		return
	LapSpy_map_roof.lap("map_roof:263")
	var top: AABB = pieces[0].transform * pieces[0].get_aabb()
	LapSpy_map_roof.lap("map_roof:264")
	var over := Vector3(top.get_center().x, top.end.y, top.get_center().z)
	LapSpy_map_roof.lap("map_roof:265")
	var nearest := Vector3.INF
	LapSpy_map_roof.lap("map_roof:266")
	for cell: Vector3i in covered_cells:
		LapSpy_map_roof.lap("map_roof:267")
		var middle := offset(cell - _anchor_cell)
		LapSpy_map_roof.lap("map_roof:268")
		middle.y = over.y
		LapSpy_map_roof.lap("map_roof:269")
		if nearest == Vector3.INF or middle.distance_squared_to(over) < nearest.distance_squared_to(over):
			LapSpy_map_roof.lap("map_roof:270")
			nearest = middle
	LapSpy_map_roof.lap("map_roof:271")
	if maxf(absf(nearest.x - over.x), absf(nearest.z - over.z)) > Grid.SIZE * 0.5 + 0.1:
		LapSpy_map_roof.lap("map_roof:272")
		over = nearest
	LapSpy_map_roof.lap("map_roof:273")
	glows.append(ChimneySmoke.rise(self, over, ChimneySmoke.Hearth.SMITHY, anchor_id))

func lid_kit() -> String:
	LapSpy_map_roof.lap("map_roof:276")
	if covering == "elven":
		LapSpy_map_roof.lap("map_roof:277")
		return elven_look if LID_KITS.has(elven_look) else ""
	LapSpy_map_roof.lap("map_roof:278")
	if covering == "hide":
		LapSpy_map_roof.lap("map_roof:279")
		return covering
	LapSpy_map_roof.lap("map_roof:280")
	return "town" if COVERINGS.has(covering) else ""

func drawn_eaves(catalogue: MapCatalogue, room: String, cell: Vector3i,
		present: Dictionary[Vector3i, bool]) -> Array:
	LapSpy_map_roof.lap("map_roof:284")
	var reach: Array = []
	LapSpy_map_roof.lap("map_roof:285")
	for side: int in range(4):
		LapSpy_map_roof.lap("map_roof:286")
		var free: bool = true
		LapSpy_map_roof.lap("map_roof:287")
		if not present.has(cell + Grid.OFFSETS[side]):
			LapSpy_map_roof.lap("map_roof:288")
			for other: String in catalogue.layout.beside(room, side):
				LapSpy_map_roof.lap("map_roof:289")
				if not other in rooms and BakedRooms.flag(catalogue, other, "stops_eave"):
					LapSpy_map_roof.lap("map_roof:290")
					free = false
		LapSpy_map_roof.lap("map_roof:291")
		reach.append(free)
	LapSpy_map_roof.lap("map_roof:292")
	return reach

const SIDE_ENDS: Array[Vector2i] = [Vector2i(3, 1), Vector2i(0, 2), Vector2i(3, 1), Vector2i(0, 2)]

func settle_eaves(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_map_roof.lap("map_roof:297")
	if catalogue == null or covering == "turf":
		LapSpy_map_roof.lap("map_roof:298")
		return
	LapSpy_map_roof.lap("map_roof:299")
	var settled: Dictionary[Vector3i, Array] = {}
	LapSpy_map_roof.lap("map_roof:300")
	for i: int in range(mini(cells.size(), rooms.size())):
		LapSpy_map_roof.lap("map_roof:301")
		var room: String = rooms[i]
		LapSpy_map_roof.lap("map_roof:302")
		if not catalogue.room_table.has(room):
			LapSpy_map_roof.lap("map_roof:303")
			continue
		LapSpy_map_roof.lap("map_roof:304")
		var cell: Vector3i = cells[i]
		LapSpy_map_roof.lap("map_roof:305")
		var reach: Array = (_eaves[cell] as Array).duplicate()
		LapSpy_map_roof.lap("map_roof:306")
		if framed and overlay != null and catalogue.layout.realised(room):
			LapSpy_map_roof.lap("map_roof:307")
			reach = drawn_eaves(catalogue, room, cell, _present)
		LapSpy_map_roof.lap("map_roof:308")
		reach = shut_over(catalogue, room, cell, reach)
		LapSpy_map_roof.lap("map_roof:309")
		if settled.has(cell):
			LapSpy_map_roof.lap("map_roof:310")
			var held := settled[cell]
			LapSpy_map_roof.lap("map_roof:311")
			for side: int in range(4):
				LapSpy_map_roof.lap("map_roof:312")
				reach[side] = bool(reach[side]) and bool(held[side])
		LapSpy_map_roof.lap("map_roof:313")
		settled[cell] = reach
	LapSpy_map_roof.lap("map_roof:314")
	for cell: Vector3i in settled:
		LapSpy_map_roof.lap("map_roof:315")
		_eaves[cell] = settled[cell]

func shut_over(catalogue: MapCatalogue, room: String, cell: Vector3i, reach: Array) -> Array:
	LapSpy_map_roof.lap("map_roof:318")
	var depth: float = EAVE * catalogue.layout.scale_of(room) / Grid.SIZE
	LapSpy_map_roof.lap("map_roof:319")
	var open: Array[bool] = []
	LapSpy_map_roof.lap("map_roof:320")
	for side: int in range(4):
		LapSpy_map_roof.lap("map_roof:321")
		open.append(bool(reach[side]) and not _present.has(cell + Grid.OFFSETS[side]))
	LapSpy_map_roof.lap("map_roof:322")
	var shut: Array = reach.duplicate()
	LapSpy_map_roof.lap("map_roof:323")
	for corners: bool in [false, true]:
		LapSpy_map_roof.lap("map_roof:324")
		for side: int in range(4):
			LapSpy_map_roof.lap("map_roof:325")
			if not open[side]:
				LapSpy_map_roof.lap("map_roof:326")
				continue
			LapSpy_map_roof.lap("map_roof:327")
			var ends: Vector2i = SIDE_ENDS[side]
			LapSpy_map_roof.lap("map_roof:328")
			var low: float = depth if corners and open[ends.x] else 0.0
			LapSpy_map_roof.lap("map_roof:329")
			var high: float = depth if corners and open[ends.y] else 0.0
			LapSpy_map_roof.lap("map_roof:330")
			if catalogue.layout.stands_over_reach(room, side, depth, rooms, low, high):
				LapSpy_map_roof.lap("map_roof:331")
				shut[side] = false
				LapSpy_map_roof.lap("map_roof:332")
				open[side] = false
	LapSpy_map_roof.lap("map_roof:333")
	return shut

const BANK: float = 3.2
const BANK_TIGHT: float = 0.8

func build_turf(covered: Array[Vector3i], present: Dictionary[Vector3i, bool], eaves: Dictionary[Vector3i, Array],
		anchor: Vector3i, look: Dictionary, catalogue: MapCatalogue) -> void:
	LapSpy_map_roof.lap("map_roof:340")
	var door_side: Array = [] if TypedRead.flag(roof_facts, "wall_entrances") else entrance(catalogue, covered, present)
	LapSpy_map_roof.lap("map_roof:341")
	turf_front = door_side
	LapSpy_map_roof.lap("map_roof:342")
	var level: float = offset(covered[0] - anchor).y
	LapSpy_map_roof.lap("map_roof:343")
	var fronted: bool = not door_side.is_empty()
	LapSpy_map_roof.lap("map_roof:344")
	var opened: Dictionary[String, bool] = {}
	LapSpy_map_roof.lap("map_roof:345")
	turf_open.clear()
	LapSpy_map_roof.lap("map_roof:346")
	for way: Array in BuildingIndex.ways_out(roof_facts, covered):
		LapSpy_map_roof.lap("map_roof:347")
		if fronted and way[0] == door_side[0] and int(way[1]) == int(door_side[1]):
			LapSpy_map_roof.lap("map_roof:348")
			continue
		LapSpy_map_roof.lap("map_roof:349")
		opened["%s:%d" % [way[0], way[1]]] = true
		LapSpy_map_roof.lap("map_roof:350")
		turf_open.append([way[0], way[1], way[2]])
	LapSpy_map_roof.lap("map_roof:351")
	var specs: Array[Dictionary] = []
	LapSpy_map_roof.lap("map_roof:352")
	for cell: Vector3i in covered:
		LapSpy_map_roof.lap("map_roof:353")
		var origin: Vector3 = offset(cell - anchor)
		LapSpy_map_roof.lap("map_roof:354")
		var half: float = Grid.SIZE / 2.0
		LapSpy_map_roof.lap("map_roof:355")
		var sides: Array[String] = []
		LapSpy_map_roof.lap("map_roof:356")
		var banks: Array[float] = []
		LapSpy_map_roof.lap("map_roof:357")
		for side: int in range(4):
			LapSpy_map_roof.lap("map_roof:358")
			if present.has(cell + Grid.OFFSETS[side]):
				LapSpy_map_roof.lap("map_roof:359")
				sides.append("join")
				LapSpy_map_roof.lap("map_roof:360")
				banks.append(0.0)
			elif fronted and door_side[0] == cell and int(door_side[1]) == side:
				LapSpy_map_roof.lap("map_roof:362")
				sides.append("front")
				LapSpy_map_roof.lap("map_roof:363")
				banks.append(0.0)
			elif opened.has("%s:%d" % [cell, side]):
				LapSpy_map_roof.lap("map_roof:365")
				sides.append("open")
				LapSpy_map_roof.lap("map_roof:366")
				banks.append(0.0)
			else:
				LapSpy_map_roof.lap("map_roof:368")
				sides.append("bank")
				LapSpy_map_roof.lap("map_roof:369")
				var bank := BANK if bool((eaves.get(cell, [true, true, true, true]) as Array)[side]) else BANK_TIGHT
				LapSpy_map_roof.lap("map_roof:370")
				if TypedRead.flag(roof_facts, "wall_entrances"):
					LapSpy_map_roof.lap("map_roof:371")
					bank = turf_reach(catalogue, catalogue.layout.beside(anchor_id, side), Smial.WALL_OUT + bank) - Smial.WALL_OUT
				LapSpy_map_roof.lap("map_roof:372")
				banks.append(bank)
		LapSpy_map_roof.lap("map_roof:373")
		var at: int = cells.find(cell)
		LapSpy_map_roof.lap("map_roof:374")
		specs.append({"room": rooms[at] if at >= 0 and at < rooms.size() else "", "rect": SmialModel.named_area(named_model, catalogue, rooms, cells, cell, anchor, Rect2(origin.x - half, origin.z - half, Grid.SIZE, Grid.SIZE)), "sides": sides, "banks": banks})
	LapSpy_map_roof.lap("map_roof:375")
	if TypedRead.flag(roof_facts, "wall_entrances") and turf_open.size() == 1 and specs.size() == 1:
		LapSpy_map_roof.lap("map_roof:376")
		build_hillside(int(turf_open[0][1]), specs[0], catalogue, level)
		LapSpy_map_roof.lap("map_roof:377")
		return
	LapSpy_map_roof.lap("map_roof:378")
	if not fronted:
		LapSpy_map_roof.lap("map_roof:379")
		var edges := Smial.exterior_edges(specs)
		LapSpy_map_roof.lap("map_roof:380")
		add_mesh(Smial.hill_mesh(specs, edges, level), Smial.turf_material(look.get("turf", Smial.TURF)), "Turf")
		LapSpy_map_roof.lap("map_roof:381")
		if TypedRead.flag(roof_facts, "wall_entrances"):
			LapSpy_map_roof.lap("map_roof:382")
			var stack := Smial.hillside_chimney(specs, edges, anchor_id, level)
			LapSpy_map_roof.lap("map_roof:383")
			if stack != null:
				LapSpy_map_roof.lap("map_roof:384")
				add_mesh(stack, HouseScans.material_for("stone"), "SmialChimney")
				LapSpy_map_roof.lap("map_roof:385")
				smoke_at(Smial.chimney_top(specs, anchor_id, level))
		LapSpy_map_roof.lap("map_roof:386")
		if not turf_open.is_empty():
			LapSpy_map_roof.lap("map_roof:387")
			var trim := Smial.eaves_mesh(specs, edges, level)
			LapSpy_map_roof.lap("map_roof:388")
			if trim != null:
				LapSpy_map_roof.lap("map_roof:389")
				add_mesh(trim, HouseScans.material_for("stone"), "Eaves")
		LapSpy_map_roof.lap("map_roof:390")
		turf_extent = AABB()
		LapSpy_map_roof.lap("map_roof:391")
		for spec: Dictionary in specs:
			LapSpy_map_roof.lap("map_roof:392")
			var rect: Rect2 = (spec["rect"] as Rect2).grow(Smial.WALL_OUT)
			LapSpy_map_roof.lap("map_roof:393")
			var box := AABB(Vector3(rect.position.x, level, rect.position.y), Vector3(rect.size.x, Smial.TOP_HEIGHT, rect.size.y))
			LapSpy_map_roof.lap("map_roof:394")
			turf_extent = box if turf_extent.size.is_zero_approx() else turf_extent.merge(box)
		LapSpy_map_roof.lap("map_roof:395")
		return
	LapSpy_map_roof.lap("map_roof:396")
	var normal: Vector3 = front_normal(int(door_side[1]))
	LapSpy_map_roof.lap("map_roof:397")
	var door_at: Vector3 = offset((door_side[0] as Vector3i) - anchor) + normal * (Grid.SIZE / 2.0 + Smial.FACE_OUT)
	LapSpy_map_roof.lap("map_roof:398")
	door_at.y = 0.0
	LapSpy_map_roof.lap("map_roof:399")
	_front_at = door_at
	LapSpy_map_roof.lap("map_roof:400")
	_front_out = normal
	LapSpy_map_roof.lap("map_roof:401")
	var shown: Dictionary = look.duplicate()
	LapSpy_map_roof.lap("map_roof:402")
	var overlay: MapOverlay = map_overlay
	LapSpy_map_roof.lap("map_roof:403")
	var outside: String = door_side[2] if door_side.size() > 2 else ""
	LapSpy_map_roof.lap("map_roof:404")
	var ground: Array = catalogue.layout.ground.blend_ground(outside) if catalogue != null and overlay != null and not outside.is_empty() else []
	LapSpy_map_roof.lap("map_roof:405")
	if not ground.is_empty() and int(ground[0]) in GroundKinds.LAND_TYPES:
		LapSpy_map_roof.lap("map_roof:406")
		shown["turf"] = catalogue.layout.ground.ground_colour(outside)
	LapSpy_map_roof.lap("map_roof:407")
	turf_extent = AABB()
	LapSpy_map_roof.lap("map_roof:408")
	for spec: Dictionary in specs:
		LapSpy_map_roof.lap("map_roof:409")
		var rect: Rect2 = (spec["rect"] as Rect2).grow(Smial.WALL_OUT)
		LapSpy_map_roof.lap("map_roof:410")
		var box := AABB(Vector3(rect.position.x, level, rect.position.y), Vector3(rect.size.x, Smial.TOP_HEIGHT, rect.size.y))
		LapSpy_map_roof.lap("map_roof:411")
		turf_extent = box if turf_extent.size.is_zero_approx() else turf_extent.merge(box)
	LapSpy_map_roof.lap("map_roof:412")
	turf_colour = shown.get("turf", Smial.TURF)
	LapSpy_map_roof.lap("map_roof:413")
	if not named_model.is_empty() and not outside.is_empty() and catalogue != null and overlay != null and catalogue.room_table.has(outside):
		LapSpy_map_roof.lap("map_roof:414")
		turf_colour = catalogue.layout.ground.ground_colour(outside)
	LapSpy_map_roof.lap("map_roof:415")
	if model_over and (turf_open.is_empty() or not named_model.is_empty()) and build_turf_model(specs, normal, level):
		LapSpy_map_roof.lap("map_roof:416")
		adopt_door(catalogue, door_side)
		LapSpy_map_roof.lap("map_roof:417")
		adopt_ways(catalogue, covered, anchor)
		LapSpy_map_roof.lap("map_roof:418")
		return
	LapSpy_map_roof.lap("map_roof:419")
	if not named_model.is_empty():
		LapSpy_map_roof.lap("map_roof:420")
		return
	LapSpy_map_roof.lap("map_roof:421")
	for part: Array in Smial.build(specs, door_at, normal, shown, anchor_id, level):
		LapSpy_map_roof.lap("map_roof:422")
		var material: Material = part[1]
		LapSpy_map_roof.lap("map_roof:423")
		if str(part[2]) in FRONT_PARTS and material is ShaderMaterial:
			LapSpy_map_roof.lap("map_roof:424")
			material = Palette.both(material as ShaderMaterial)
		LapSpy_map_roof.lap("map_roof:425")
		add_mesh(part[0], material, str(part[2]))
	LapSpy_map_roof.lap("map_roof:426")
	smoke_at(Smial.chimney_top(specs, anchor_id, level))
	LapSpy_map_roof.lap("map_roof:427")
	turf_extent = AABB()
	LapSpy_map_roof.lap("map_roof:428")
	for spec: Dictionary in specs:
		LapSpy_map_roof.lap("map_roof:429")
		var rect: Rect2 = (spec["rect"] as Rect2).grow(Smial.WALL_OUT)
		LapSpy_map_roof.lap("map_roof:430")
		var box := AABB(Vector3(rect.position.x, level, rect.position.y), Vector3(rect.size.x, Smial.TOP_HEIGHT, rect.size.y))
		LapSpy_map_roof.lap("map_roof:431")
		turf_extent = box if turf_extent.size.is_zero_approx() else turf_extent.merge(box)

const TURF_MODEL_ASPECT: float = 1.5

static func hillside_bed(catalogue: MapCatalogue, room: String, side: int) -> float:
	LapSpy_map_roof.lap("map_roof:436")
	var bed := 0.0
	LapSpy_map_roof.lap("map_roof:437")
	for other: String in catalogue.layout.beside(room, side):
		LapSpy_map_roof.lap("map_roof:438")
		if BakedRooms.sky(catalogue, other) != BakedRooms.OPEN:
			LapSpy_map_roof.lap("map_roof:439")
			continue
		LapSpy_map_roof.lap("map_roof:440")
		bed = minf(bed, catalogue.layout.ground.floor_gap(other, room))
	LapSpy_map_roof.lap("map_roof:441")
	return bed

static func turf_reach(catalogue: MapCatalogue, beside: Array, most: float) -> float:
	LapSpy_map_roof.lap("map_roof:444")
	for other: String in beside:
		LapSpy_map_roof.lap("map_roof:445")
		if BakedRooms.sky(catalogue, other) != BakedRooms.OPEN:
			LapSpy_map_roof.lap("map_roof:446")
			return 0.0
		LapSpy_map_roof.lap("map_roof:447")
		var street := StreetDressing.is_street(catalogue, other)
		LapSpy_map_roof.lap("map_roof:448")
		if street and not KnownWays.roads(catalogue, other, DiscoveryPolicy.of(catalogue)).is_empty():
			LapSpy_map_roof.lap("map_roof:449")
			most = minf(most, Smial.WALL_FACE)
		elif street or BakedRooms.flag(catalogue, other, "stops_eave"):
			LapSpy_map_roof.lap("map_roof:451")
			most = minf(most, Smial.WALL_OUT + BANK_TIGHT)
	LapSpy_map_roof.lap("map_roof:452")
	return most

static func corner_rooms(layout: MapLayout, room: String, side: int, face: int) -> Array:
	LapSpy_map_roof.lap("map_roof:455")
	var found := []
	LapSpy_map_roof.lap("map_roof:456")
	var turns := [side, face]
	LapSpy_map_roof.lap("map_roof:457")
	if layout.beside(room, side).is_empty():
		LapSpy_map_roof.lap("map_roof:458")
		turns.reverse()
	LapSpy_map_roof.lap("map_roof:459")
	for other: String in layout.beside(room, turns[0]):
		LapSpy_map_roof.lap("map_roof:460")
		found.append_array(layout.beside(other, turns[1]))
	LapSpy_map_roof.lap("map_roof:461")
	return found

static func turf_of(catalogue: MapCatalogue, outside: String) -> Color:
	LapSpy_map_roof.lap("map_roof:464")
	if outside.is_empty():
		LapSpy_map_roof.lap("map_roof:465")
		return Smial.TURF
	LapSpy_map_roof.lap("map_roof:466")
	var ground := catalogue.layout.ground.blend_ground(outside)
	LapSpy_map_roof.lap("map_roof:467")
	return catalogue.layout.ground.ground_colour(outside) if not ground.is_empty() and int(ground[0]) in GroundKinds.LAND_TYPES else Smial.TURF

func build_hillside(front: int, spec: Dictionary, catalogue: MapCatalogue, level: float) -> void:
	LapSpy_map_roof.lap("map_roof:470")
	var joins := TypedRead.dict(roof_facts, "hillside_joins")
	LapSpy_map_roof.lap("map_roof:471")
	var layout := catalogue.layout
	LapSpy_map_roof.lap("map_roof:472")
	var scale_y := layout.scale_of(anchor_id)
	LapSpy_map_roof.lap("map_roof:473")
	var unit := scale_y if scale_y > 0.0 and scale_y < 1.0 else 1.0
	LapSpy_map_roof.lap("map_roof:474")
	var ends: Array[float] = []
	LapSpy_map_roof.lap("map_roof:475")
	var feet: Array[float] = []
	LapSpy_map_roof.lap("map_roof:476")
	var sides: Array[float] = []
	LapSpy_map_roof.lap("map_roof:477")
	var faces := [front, (front + 2) % 4]
	LapSpy_map_roof.lap("map_roof:478")
	var reaches: Array[Vector3] = []
	LapSpy_map_roof.lap("map_roof:479")
	for row: int in range(2):
		LapSpy_map_roof.lap("map_roof:480")
		var most := Smial.EAVES_OUT if row == 0 else Smial.WALL_OUT + BANK
		LapSpy_map_roof.lap("map_roof:481")
		reaches.append(Vector3.ONE * turf_reach(catalogue, layout.beside(anchor_id, faces[row]), most))
	LapSpy_map_roof.lap("map_roof:482")
	var rows: Array[Vector3] = [Vector3.UP * hillside_bed(catalogue, anchor_id, front), Vector3.UP * hillside_bed(catalogue, anchor_id, (front + 2) % 4)]
	LapSpy_map_roof.lap("map_roof:483")
	for index: int in range(2):
		LapSpy_map_roof.lap("map_roof:484")
		var side := (front + 1 + 2 * index) % 4
		LapSpy_map_roof.lap("map_roof:485")
		var other := str(joins.get(side, ""))
		LapSpy_map_roof.lap("map_roof:486")
		var rise := layout.ground.floor_gap(other, anchor_id) if not other.is_empty() else 0.0
		LapSpy_map_roof.lap("map_roof:487")
		ends.append(rise / unit if not other.is_empty() else INF)
		LapSpy_map_roof.lap("map_roof:488")
		feet.append(hillside_bed(catalogue, anchor_id, side) / unit)
		LapSpy_map_roof.lap("map_roof:489")
		sides.append(Smial.WALL_OUT + float(spec["banks"][side]))
		LapSpy_map_roof.lap("map_roof:490")
		for row: int in range(2):
			LapSpy_map_roof.lap("map_roof:491")
			reaches[row][2 * index] = turf_reach(catalogue, corner_rooms(layout, anchor_id, side, faces[row]), reaches[row].y)
			LapSpy_map_roof.lap("map_roof:492")
			var hem := rows[row].y
			LapSpy_map_roof.lap("map_roof:493")
			if not other.is_empty():
				LapSpy_map_roof.lap("map_roof:494")
				hem = minf(hem, hillside_bed(catalogue, other, faces[row]) + rise)
			LapSpy_map_roof.lap("map_roof:495")
			rows[row][2 * index] = hem
	LapSpy_map_roof.lap("map_roof:496")
	var beds := {"front": rows[0] / unit, "back": rows[1] / unit, "ends": feet}
	LapSpy_map_roof.lap("map_roof:497")
	var reach := {"front": reaches[0], "back": reaches[1], "ends": sides}
	LapSpy_map_roof.lap("map_roof:498")
	var hill := Smial.ridge(front, ends, beds, reach, level, anchor_id)
	LapSpy_map_roof.lap("map_roof:499")
	turf_extent = hill[0].get_aabb()
	LapSpy_map_roof.lap("map_roof:500")
	turf_colour = turf_of(catalogue, str(turf_open[0][2]))
	LapSpy_map_roof.lap("map_roof:501")
	add_mesh(hill[0], Smial.turf_material(turf_colour), "Turf")
	LapSpy_map_roof.lap("map_roof:502")
	add_mesh(hill[1], HouseScans.material_for("stone"), "Eaves")
	LapSpy_map_roof.lap("map_roof:503")
	add_mesh(hill[2], HouseScans.material_for("stone"), "SmialChimney")
	LapSpy_map_roof.lap("map_roof:504")
	var stack: AABB = hill[2].get_aabb()
	LapSpy_map_roof.lap("map_roof:505")
	if stack.size.y > 0.0:
		LapSpy_map_roof.lap("map_roof:506")
		smoke_at(Vector3(stack.get_center().x, stack.end.y, stack.get_center().z))

func smoke_at(at: Vector3) -> void:
	LapSpy_map_roof.lap("map_roof:509")
	var hearth := ChimneySmoke.hearth_of(map_catalogue, rooms)
	LapSpy_map_roof.lap("map_roof:510")
	if at != Vector3.INF and hearth != ChimneySmoke.Hearth.COLD:
		LapSpy_map_roof.lap("map_roof:511")
		glows.append(ChimneySmoke.rise(self, at, hearth, anchor_id))

func build_turf_model(specs: Array[Dictionary], normal: Vector3, level: float) -> bool:
	LapSpy_map_roof.lap("map_roof:514")
	var drawn := Rect2()
	LapSpy_map_roof.lap("map_roof:515")
	var stood: Array[Dictionary] = specs.filter(func(spec: Dictionary) -> bool: return stood_on(house, str(spec.get("room", ""))))
	LapSpy_map_roof.lap("map_roof:516")
	for spec: Dictionary in (specs if stood.is_empty() else stood):
		LapSpy_map_roof.lap("map_roof:517")
		var rect: Rect2 = spec["rect"]
		LapSpy_map_roof.lap("map_roof:518")
		drawn = rect if drawn.size == Vector2.ZERO else drawn.merge(rect)
	LapSpy_map_roof.lap("map_roof:519")
	var area: Rect2 = drawn.grow(Smial.WALL_OUT)
	LapSpy_map_roof.lap("map_roof:520")
	var sideways: bool = absf(normal.x) > 0.5
	LapSpy_map_roof.lap("map_roof:521")
	var across: float = area.size.y if sideways else area.size.x
	LapSpy_map_roof.lap("map_roof:522")
	var deep: float = area.size.x if sideways else area.size.y
	LapSpy_map_roof.lap("map_roof:523")
	var drawn_across: float = drawn.size.y if sideways else drawn.size.x
	LapSpy_map_roof.lap("map_roof:524")
	var drawn_deep: float = drawn.size.x if sideways else drawn.size.y
	LapSpy_map_roof.lap("map_roof:525")
	var pool: Array[String] = SmialModel.names()
	LapSpy_map_roof.lap("map_roof:526")
	if not named_model.is_empty():
		LapSpy_map_roof.lap("map_roof:527")
		pool = [named_model]
	LapSpy_map_roof.lap("map_roof:528")
	if pool.is_empty():
		LapSpy_map_roof.lap("map_roof:529")
		return false
	LapSpy_map_roof.lap("map_roof:530")
	var start: int = absi(anchor_id.hash()) % pool.size()
	LapSpy_map_roof.lap("map_roof:531")
	var use: WindowLight.Use = WindowLight.use_of(map_catalogue, HouseKitCrown.house_under(self, anchor_id))
	LapSpy_map_roof.lap("map_roof:532")
	for i: int in range(pool.size()):
		LapSpy_map_roof.lap("map_roof:533")
		var name: String = pool[(start + i) % pool.size()]
		LapSpy_map_roof.lap("map_roof:534")
		var plan: Dictionary = JsonFile.fixed(name) if HouseKitCrown.is_plan(name) else {}
		LapSpy_map_roof.lap("map_roof:535")
		var house: HouseDraft = HouseDraft.ready_for(draft, anchor_id, HouseDraft.used_as(HouseKitCrown.plan_walls(plan), use), false) if not plan.is_empty() else null
		LapSpy_map_roof.lap("map_roof:536")
		var parts: Array[Array] = HouseKitCrown.plan_parts(plan, house.pour) if house != null \
			else SmialModel.parts(name) if named_model.is_empty() else file_parts(name)
		LapSpy_map_roof.lap("map_roof:538")
		var low: Vector3
		LapSpy_map_roof.lap("map_roof:539")
		var high: Vector3
		LapSpy_map_roof.lap("map_roof:540")
		if named_model.is_empty():
			LapSpy_map_roof.lap("map_roof:541")
			var entry: Dictionary = SmialModel.models().get(name, {})
			LapSpy_map_roof.lap("map_roof:542")
			low = SmialModel.as_vector(entry.get("low", []))
			LapSpy_map_roof.lap("map_roof:543")
			high = SmialModel.as_vector(entry.get("high", []))
		elif not plan.is_empty():
			LapSpy_map_roof.lap("map_roof:545")
			low = HouseKitCrown.plan_box(plan).position
			LapSpy_map_roof.lap("map_roof:546")
			high = HouseKitCrown.plan_box(plan).end
		else:
			LapSpy_map_roof.lap("map_roof:548")
			var bounds: AABB = bounds_of(parts)
			LapSpy_map_roof.lap("map_roof:549")
			low = bounds.position
			LapSpy_map_roof.lap("map_roof:550")
			high = bounds.end
		LapSpy_map_roof.lap("map_roof:551")
		var size: Vector3 = high - low
		LapSpy_map_roof.lap("map_roof:552")
		if size.x <= 0.0 or size.z <= 0.0:
			LapSpy_map_roof.lap("map_roof:553")
			continue
		LapSpy_map_roof.lap("map_roof:554")
		var wide: float = across / size.x
		LapSpy_map_roof.lap("map_roof:555")
		var long: float = deep / size.z
		LapSpy_map_roof.lap("map_roof:556")
		if named_model.is_empty() and maxf(wide, long) / minf(wide, long) > TURF_MODEL_ASPECT:
			LapSpy_map_roof.lap("map_roof:557")
			continue
		LapSpy_map_roof.lap("map_roof:558")
		if parts.is_empty():
			LapSpy_map_roof.lap("map_roof:559")
			continue
		LapSpy_map_roof.lap("map_roof:560")
		var scale: float = SmialModel.house_scale(maxf(wide, long), size.y) if named_model.is_empty() else SmialModel.named_fit(drawn_across, drawn_deep, size)
		LapSpy_map_roof.lap("map_roof:561")
		if named_model.is_empty() and scale < maxf(wide, long) * SmialModel.HOUSE_COVER:
			LapSpy_map_roof.lap("map_roof:562")
			continue
		LapSpy_map_roof.lap("map_roof:563")
		var foot: float = level - (SmialModel.floor_sink(named_model, scale) if keeps_inside else 0.0)
		LapSpy_map_roof.lap("map_roof:564")
		var seat: Transform3D = model_seat(normal, Vector3(area.get_center().x, foot, area.get_center().y), low, high, scale)
		LapSpy_map_roof.lap("map_roof:565")
		turf_extent = AABB()
		LapSpy_map_roof.lap("map_roof:566")
		for part: Array in parts:
			LapSpy_map_roof.lap("map_roof:567")
			add_mesh(part[0], both_faces(part[2] as Material), TURF_MODEL)
			LapSpy_map_roof.lap("map_roof:568")
			var view: MeshInstance3D = pieces.back()
			LapSpy_map_roof.lap("map_roof:569")
			view.transform = seat * (part[1] as Transform3D)
			LapSpy_map_roof.lap("map_roof:570")
			view.set_meta(MODEL_FOOT, foot)
			LapSpy_map_roof.lap("map_roof:571")
			if part.size() > 3 and not str(part[3]).is_empty():
				LapSpy_map_roof.lap("map_roof:572")
				view.set_meta(HouseDoor.LEAF, str(part[3]))
			LapSpy_map_roof.lap("map_roof:573")
			if part.size() > 5:
				LapSpy_map_roof.lap("map_roof:574")
				view.set_meta(HouseDoor.AXIS, part[4])
				LapSpy_map_roof.lap("map_roof:575")
				var out: Vector3 = part[5]
				LapSpy_map_roof.lap("map_roof:576")
				view.set_meta(HouseDoor.OUT, (seat.basis * out).normalized())
			LapSpy_map_roof.lap("map_roof:577")
			DrawReach.cast(view)
			LapSpy_map_roof.lap("map_roof:578")
			if not plan.is_empty():
				LapSpy_map_roof.lap("map_roof:579")
				PieceSurfaces.dress(view, {&"house_shade": HouseKitCrown.shade_of(anchor_id)})
				LapSpy_map_roof.lap("map_roof:580")
				if TypedRead.flag(plan, "old"):
					LapSpy_map_roof.lap("map_roof:581")
					PieceSurfaces.dress(view, {&"house_age": HouseKitCrown.OLD})
			LapSpy_map_roof.lap("map_roof:582")
			var box: AABB = view.transform * (part[0] as Mesh).get_aabb()
			LapSpy_map_roof.lap("map_roof:583")
			turf_extent = box if turf_extent.size.is_zero_approx() else turf_extent.merge(box)
		LapSpy_map_roof.lap("map_roof:584")
		var turf: Color = turf_colour if turf_colour != Color.TRANSPARENT else Smial.TURF
		LapSpy_map_roof.lap("map_roof:585")
		var apron: bool = not keeps_inside and dug_in and not on_land()
		LapSpy_map_roof.lap("map_roof:586")
		if apron: add_mesh(Smial.apron_mesh(area, turf_extent, normal, level, anchor_id),
			Smial.turf_material(turf), "TurfApron")
		LapSpy_map_roof.lap("map_roof:588")
		if apron: add_mesh(Smial.worn_mesh(turf_extent, normal, level, anchor_id), Palette.shade(null, Smial.WORN, 1.0, 0.0,
			Palette.DETAIL_NONE), "TurfWorn")
		LapSpy_map_roof.lap("map_roof:590")
		set_meta("turf_model", name)
		LapSpy_map_roof.lap("map_roof:591")
		if house != null and not house.panes.poses.is_empty():
			LapSpy_map_roof.lap("map_roof:592")
			window_panes = house.panes.node()
			LapSpy_map_roof.lap("map_roof:593")
			window_panes.transform = seat
			LapSpy_map_roof.lap("map_roof:594")
			add_child(window_panes)
			LapSpy_map_roof.lap("map_roof:595")
			show_windows()
		LapSpy_map_roof.lap("map_roof:596")
		glows.append_array(ChimneySmoke.of_plan(self, plan, seat, ChimneySmoke.hearth_of(map_catalogue, rooms), anchor_id))
		LapSpy_map_roof.lap("map_roof:597")
		if plan.is_empty():
			LapSpy_map_roof.lap("map_roof:598")
			var file := TypedRead.text(TypedRead.dict(SmialModel.models(), name), "path") if named_model.is_empty() else name
			LapSpy_map_roof.lap("map_roof:599")
			for mouth: Vector3 in ChimneySmoke.model_mouths(file, seat):
				LapSpy_map_roof.lap("map_roof:600")
				smoke_at(mouth)
			LapSpy_map_roof.lap("map_roof:601")
			dress_windows(seat)
		LapSpy_map_roof.lap("map_roof:602")
		return true
	LapSpy_map_roof.lap("map_roof:603")
	return false

func dress_windows(seat: Transform3D) -> void:
	LapSpy_map_roof.lap("map_roof:606")
	var catalogue: MapCatalogue = map_catalogue
	LapSpy_map_roof.lap("map_roof:607")
	if named_model.is_empty() or catalogue == null or not rooms.any(func(id: String) -> bool: return RoomWindows.inhabited(catalogue, id)):
		LapSpy_map_roof.lap("map_roof:608")
		return
	LapSpy_map_roof.lap("map_roof:609")
	window_panes = ModelWindows.dress(self, named_model, seat, anchor_id, WindowLight.use_of(catalogue, rooms))
	LapSpy_map_roof.lap("map_roof:610")
	show_windows()

func show_windows() -> void:
	LapSpy_map_roof.lap("map_roof:613")
	for glow: MeshInstance3D in glows:
		LapSpy_map_roof.lap("map_roof:614")
		glow.visible = not taken_inside and not faded
	LapSpy_map_roof.lap("map_roof:615")
	if window_panes != null:
		LapSpy_map_roof.lap("map_roof:616")
		var panes := PieceSurfaces.own_override(window_panes) as ShaderMaterial
		LapSpy_map_roof.lap("map_roof:617")
		if panes != null and panes.shader == HouseKitCrown.WINDOW_SHADER:
			LapSpy_map_roof.lap("map_roof:618")
			window_panes.visible = not taken_inside
			LapSpy_map_roof.lap("map_roof:619")
			PieceSurfaces.dress(window_panes, {&"house_cutaway": true if faded else null})
		else:
			LapSpy_map_roof.lap("map_roof:621")
			window_panes.visible = not taken_inside and not faded

func on_land() -> bool:
	LapSpy_map_roof.lap("map_roof:624")
	if map_catalogue == null or map_catalogue.layout == null:
		LapSpy_map_roof.lap("map_roof:625")
		return false
	LapSpy_map_roof.lap("map_roof:626")
	var layout: MapLayout = map_catalogue.layout
	LapSpy_map_roof.lap("map_roof:627")
	if FrameLandFile.has(map_catalogue, layout.drawn_frame(layout.frame_of(anchor_id))):
		LapSpy_map_roof.lap("map_roof:628")
		return true
	LapSpy_map_roof.lap("map_roof:629")
	return not named_model.is_empty() and rooms.any(func(id: String) -> bool: return layout.house_floor(id))

func adopt_door(catalogue: MapCatalogue, door_side: Array) -> void:
	LapSpy_map_roof.lap("map_roof:632")
	if catalogue == null or door_side.size() < 3 or str(door_side[2]).is_empty():
		LapSpy_map_roof.lap("map_roof:633")
		return
	LapSpy_map_roof.lap("map_roof:634")
	var into: String = BakedRooms.SIDES[(int(door_side[1]) + 2) % 4]
	LapSpy_map_roof.lap("map_roof:635")
	HouseDoor.adopt(catalogue, self, str(door_side[2]), into, drop_piece)

func adopt_ways(catalogue: MapCatalogue, covered: Array[Vector3i], anchor: Vector3i) -> void:
	LapSpy_map_roof.lap("map_roof:638")
	if catalogue == null:
		LapSpy_map_roof.lap("map_roof:639")
		return
	LapSpy_map_roof.lap("map_roof:640")
	var ways := BuildingIndex.ways_out(roof_facts, covered)
	LapSpy_map_roof.lap("map_roof:641")
	var own: Dictionary[int, Array] = {}
	LapSpy_map_roof.lap("map_roof:642")
	for piece: MeshInstance3D in pieces:
		LapSpy_map_roof.lap("map_roof:643")
		if not piece.has_meta(HouseDoor.OUT):
			LapSpy_map_roof.lap("map_roof:644")
			continue
		LapSpy_map_roof.lap("map_roof:645")
		var out: Vector3 = piece.get_meta(HouseDoor.OUT)
		LapSpy_map_roof.lap("map_roof:646")
		var nearest := -1
		LapSpy_map_roof.lap("map_roof:647")
		var reach := INF
		LapSpy_map_roof.lap("map_roof:648")
		for at: int in ways.size():
			LapSpy_map_roof.lap("map_roof:649")
			var cell: Vector3i = ways[at][0]
			LapSpy_map_roof.lap("map_roof:650")
			var side := TypedRead.int_val(ways[at][1])
			LapSpy_map_roof.lap("map_roof:651")
			var gap := (piece.position - offset(cell - anchor)).length()
			LapSpy_map_roof.lap("map_roof:652")
			if RectIndex.side_normal(side).dot(out) > 0.9 and gap < reach:
				LapSpy_map_roof.lap("map_roof:653")
				nearest = at
				LapSpy_map_roof.lap("map_roof:654")
				reach = gap
		LapSpy_map_roof.lap("map_roof:655")
		if nearest >= 0:
			LapSpy_map_roof.lap("map_roof:656")
			var held: Array = own.get_or_add(nearest, [])
			LapSpy_map_roof.lap("map_roof:657")
			held.append(piece)
	LapSpy_map_roof.lap("map_roof:658")
	for at: int in own:
		LapSpy_map_roof.lap("map_roof:659")
		var leaves: Array[MeshInstance3D] = []
		LapSpy_map_roof.lap("map_roof:660")
		leaves.assign(own[at])
		LapSpy_map_roof.lap("map_roof:661")
		var into: String = BakedRooms.SIDES[(TypedRead.int_val(ways[at][1]) + 2) % 4]
		LapSpy_map_roof.lap("map_roof:662")
		HouseDoor.adopt_leaves(catalogue, self, TypedRead.text_of(ways[at][2]), into, drop_piece, leaves)

func drop_piece(piece: MeshInstance3D) -> void:
	LapSpy_map_roof.lap("map_roof:665")
	var at: int = pieces.find(piece)
	LapSpy_map_roof.lap("map_roof:666")
	if at >= 0:
		LapSpy_map_roof.lap("map_roof:667")
		pieces.remove_at(at)
		LapSpy_map_roof.lap("map_roof:668")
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

static func stood_on(record: Dictionary, room: String) -> bool:
	LapSpy_map_roof.lap("map_roof:682")
	var stands: Array = TypedRead.arr(record, "house_stands")
	LapSpy_map_roof.lap("map_roof:683")
	return stands.is_empty() or room.is_empty() or room in stands

static func named_model_of(cluster: Dictionary) -> String:
	LapSpy_map_roof.lap("map_roof:686")
	var roof: Dictionary = cluster.get("roof", {}) if cluster.get("roof") is Dictionary else {}
	LapSpy_map_roof.lap("map_roof:687")
	var named: Dictionary = roof.get("house", {}) if roof.get("house") is Dictionary else {}
	LapSpy_map_roof.lap("map_roof:688")
	return str(named.get("model", ""))

static func file_parts(path: String) -> Array[Array]:
	LapSpy_map_roof.lap("map_roof:691")
	var found: Array[Array] = []
	LapSpy_map_roof.lap("map_roof:692")
	var scene: PackedScene = KitLoad.scene(path) if ResourceLoader.exists(path) else null
	LapSpy_map_roof.lap("map_roof:693")
	if scene == null:
		LapSpy_map_roof.lap("map_roof:694")
		return found
	LapSpy_map_roof.lap("map_roof:695")
	var root: Node = scene.instantiate()
	LapSpy_map_roof.lap("map_roof:696")
	PortalIcon.model_meshes(root, Transform3D.IDENTITY, found)
	LapSpy_map_roof.lap("map_roof:697")
	root.free()
	LapSpy_map_roof.lap("map_roof:698")
	return SmialModel.muted(found)

func entrance(catalogue: MapCatalogue, covered: Array[Vector3i], present: Dictionary[Vector3i, bool]) -> Array:
	LapSpy_map_roof.lap("map_roof:701")
	var named: bool = not named_model.is_empty()
	LapSpy_map_roof.lap("map_roof:702")
	var best: Array = house.get("front", []) if named else BuildingIndex.front_of(roof_facts, covered)
	LapSpy_map_roof.lap("map_roof:703")
	if not best.is_empty():
		LapSpy_map_roof.lap("map_roof:704")
		return [best[0], best[1], best[2]]
	LapSpy_map_roof.lap("map_roof:705")
	if named:
		LapSpy_map_roof.lap("map_roof:706")
		set_meta(FRONT_GUESSED, true)
	LapSpy_map_roof.lap("map_roof:707")
	if catalogue != null and not named:
		LapSpy_map_roof.lap("map_roof:708")
		for room: String in rooms:
			LapSpy_map_roof.lap("map_roof:709")
			if not catalogue.room_table.has(room):
				LapSpy_map_roof.lap("map_roof:710")
				continue
			LapSpy_map_roof.lap("map_roof:711")
			for way: String in ["up", "down"]:
				LapSpy_map_roof.lap("map_roof:712")
				for target: String in catalogue.room_table.leads(room, way):
					LapSpy_map_roof.lap("map_roof:713")
					if not target in rooms:
						LapSpy_map_roof.lap("map_roof:714")
						return []
	LapSpy_map_roof.lap("map_roof:715")
	return guessed_front(covered, present)

static func guessed_front(covered: Array[Vector3i], present: Dictionary[Vector3i, bool]) -> Array:
	LapSpy_map_roof.lap("map_roof:718")
	for cell: Vector3i in covered:
		LapSpy_map_roof.lap("map_roof:719")
		for side: int in [3, 2, 0, 1]:
			LapSpy_map_roof.lap("map_roof:720")
			if not present.has(cell + Grid.OFFSETS[side]):
				LapSpy_map_roof.lap("map_roof:721")
				return [cell, side]
	LapSpy_map_roof.lap("map_roof:722")
	return [covered[0], 3]

static func front_normal(side: int) -> Vector3:
	LapSpy_map_roof.lap("map_roof:725")
	return [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]

static func bounds_of(parts: Array[Array]) -> AABB:
	LapSpy_map_roof.lap("map_roof:728")
	var bounds := AABB()
	LapSpy_map_roof.lap("map_roof:729")
	for part: Array in parts:
		LapSpy_map_roof.lap("map_roof:730")
		var box: AABB = (part[1] as Transform3D) * (part[0] as Mesh).get_aabb()
		LapSpy_map_roof.lap("map_roof:731")
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	LapSpy_map_roof.lap("map_roof:732")
	return bounds

static func model_seat(normal: Vector3, centre: Vector3, low: Vector3, high: Vector3, scale: float) -> Transform3D:
	LapSpy_map_roof.lap("map_roof:735")
	var turn := Basis(Vector3.UP, atan2(normal.x, normal.z))
	LapSpy_map_roof.lap("map_roof:736")
	var middle := Vector3((low.x + high.x) * 0.5, low.y, (low.z + high.z) * 0.5)
	LapSpy_map_roof.lap("map_roof:737")
	return Transform3D(turn.scaled(Vector3.ONE * scale), centre - turn * (middle * scale))

func refresh_extent() -> void:
	LapSpy_map_roof.lap("map_roof:740")
	if covering == "turf" and not turf_extent.size.is_zero_approx():
		LapSpy_map_roof.lap("map_roof:741")
		extent = turf_extent
		LapSpy_map_roof.lap("map_roof:742")
		return
	LapSpy_map_roof.lap("map_roof:743")
	extent = AABB()
	LapSpy_map_roof.lap("map_roof:744")
	for piece: MeshInstance3D in pieces:
		LapSpy_map_roof.lap("map_roof:745")
		var box: AABB = piece.transform * piece.mesh.get_aabb()
		LapSpy_map_roof.lap("map_roof:746")
		extent = box if extent.size == Vector3.ZERO else extent.merge(box)

var turf_extent := AABB()
var turf_colour := Color.TRANSPARENT
var turf_front: Array = []
var turf_open: Array[Array] = []
var _front_at := Vector3.ZERO
var _front_out := Vector3.BACK
const FRONT_PARTS: Array[String] = ["Front", "Stonework", "Door", "Knob", "Windows", "Garden"]

static func eave_height() -> float:
	LapSpy_map_roof.lap("map_roof:757")
	if _eave_height >= 0.0:
		LapSpy_map_roof.lap("map_roof:758")
		return _eave_height
	LapSpy_map_roof.lap("map_roof:759")
	var tallest: float = 0.0
	LapSpy_map_roof.lap("map_roof:760")
	for family: String in WallKits.packs():
		LapSpy_map_roof.lap("map_roof:761")
		for piece: String in ["wall", "wall_half", "gate"]:
			LapSpy_map_roof.lap("map_roof:762")
			var mesh: Mesh = CaveKit.mesh(piece, family)
			LapSpy_map_roof.lap("map_roof:763")
			if mesh != null:
				LapSpy_map_roof.lap("map_roof:764")
				tallest = maxf(tallest, mesh.get_aabb().end.y)
	LapSpy_map_roof.lap("map_roof:765")
	_eave_height = clampf(tallest + CLEARANCE, BASE, MAX_BASE)
	LapSpy_map_roof.lap("map_roof:766")
	return _eave_height

static func wall_height() -> float:
	LapSpy_map_roof.lap("map_roof:769")
	if _wall_height >= 0.0:
		LapSpy_map_roof.lap("map_roof:770")
		return _wall_height
	LapSpy_map_roof.lap("map_roof:771")
	_wall_height = 0.0
	LapSpy_map_roof.lap("map_roof:772")
	for family: String in WallKits.packs():
		LapSpy_map_roof.lap("map_roof:773")
		for piece: String in ["wall", "wall_half"]:
			LapSpy_map_roof.lap("map_roof:774")
			var mesh: Mesh = CaveKit.mesh(piece, family)
			LapSpy_map_roof.lap("map_roof:775")
			if mesh != null:
				LapSpy_map_roof.lap("map_roof:776")
				_wall_height = maxf(_wall_height, mesh.get_aabb().end.y)
	LapSpy_map_roof.lap("map_roof:777")
	return _wall_height

func seat_on_plan(building: RoomBuild) -> void:
	LapSpy_map_roof.lap("map_roof:780")
	var supported: Array[float] = []
	LapSpy_map_roof.lap("map_roof:781")
	for room: String in rooms:
		LapSpy_map_roof.lap("map_roof:782")
		var facts := building.bake_sides(room)
		LapSpy_map_roof.lap("map_roof:783")
		var relief := building.layout.ground.relief(room)
		LapSpy_map_roof.lap("map_roof:784")
		var heights := PackedFloat32Array()
		LapSpy_map_roof.lap("map_roof:785")
		for side: int in facts.size():
			LapSpy_map_roof.lap("map_roof:786")
			if TypedRead.flag(facts[side], "railing"):
				LapSpy_map_roof.lap("map_roof:787")
				heights.append(0.0)
				LapSpy_map_roof.lap("map_roof:788")
				continue
			LapSpy_map_roof.lap("map_roof:789")
			var top := RoomBuild.raised_top(facts[side], RectIndex.side_normal(side), relief)
			LapSpy_map_roof.lap("map_roof:790")
			var post: float = maxf(TypedRead.num(facts[side], "top") - building.own_top_by_bake(room, side), 0.0) if not facts[side].has("storey_top") else 0.0
			LapSpy_map_roof.lap("map_roof:791")
			heights.append((top - post) / own_tall if RoomFaces.full_wall(facts[side], true) else 0.0)
			LapSpy_map_roof.lap("map_roof:792")
			if top > 0.0:
				LapSpy_map_roof.lap("map_roof:793")
				supported.append(top / own_tall)
		LapSpy_map_roof.lap("map_roof:794")
		bearings[room] = heights
	LapSpy_map_roof.lap("map_roof:795")
	if not supported.is_empty():
		LapSpy_map_roof.lap("map_roof:796")
		seat_on(supported.max(), supported.min())

func fit(views: Dictionary, _catalogue: MapCatalogue) -> void:
	LapSpy_map_roof.lap("map_roof:799")
	if pieces.is_empty() or fits_wall_top:
		LapSpy_map_roof.lap("map_roof:800")
		return
	LapSpy_map_roof.lap("map_roof:801")
	for room: String in rooms:
		LapSpy_map_roof.lap("map_roof:802")
		var view: MapRoomView = views.get(room, null) as MapRoomView
		LapSpy_map_roof.lap("map_roof:803")
		if view == null or view.wall_shells.size() < 4:
			LapSpy_map_roof.lap("map_roof:804")
			continue
		LapSpy_map_roof.lap("map_roof:805")
		var key: String = str(view.get_instance_id())
		LapSpy_map_roof.lap("map_roof:806")
		if measured.has(key):
			LapSpy_map_roof.lap("map_roof:807")
			continue
		LapSpy_map_roof.lap("map_roof:808")
		measured[key] = true
		LapSpy_map_roof.lap("map_roof:809")
		var walled: Array[float] = []
		LapSpy_map_roof.lap("map_roof:810")
		for side: int in range(view.wall_shells.size()):
			LapSpy_map_roof.lap("map_roof:811")
			var top: float = wall_top(view, side)
			LapSpy_map_roof.lap("map_roof:812")
			if top > 0.0:
				LapSpy_map_roof.lap("map_roof:813")
				walled.append(top)
		LapSpy_map_roof.lap("map_roof:814")
		if not walled.is_empty():
			LapSpy_map_roof.lap("map_roof:815")
			tops[room] = walled.max()
			LapSpy_map_roof.lap("map_roof:816")
			lows[room] = walled.min()
	LapSpy_map_roof.lap("map_roof:817")
	if tops.is_empty():
		LapSpy_map_roof.lap("map_roof:818")
		return
	LapSpy_map_roof.lap("map_roof:819")
	seat_on(tops.values().max(), lows.values().min())

func fit_bearings() -> void:
	LapSpy_map_roof.lap("map_roof:822")
	var mesh := HouseKitCrown.bearing_mesh(self)
	LapSpy_map_roof.lap("map_roof:823")
	if mesh == null:
		LapSpy_map_roof.lap("map_roof:824")
		if bearing != null:
			LapSpy_map_roof.lap("map_roof:825")
			var index := pieces.find(bearing)
			LapSpy_map_roof.lap("map_roof:826")
			pieces.remove_at(index)
			LapSpy_map_roof.lap("map_roof:827")
			labels.remove_at(index)
			LapSpy_map_roof.lap("map_roof:828")
			bearing.queue_free()
			LapSpy_map_roof.lap("map_roof:829")
			bearing = null
	elif bearing == null:
		LapSpy_map_roof.lap("map_roof:831")
		var finish := HouseScans.material_for(TypedRead.text(wall_head, "material", "timber"), TypedRead.text(wall_head, "colour"))
		LapSpy_map_roof.lap("map_roof:832")
		add_mesh(mesh, finish, "WallHead")
		LapSpy_map_roof.lap("map_roof:833")
		bearing = pieces.back()
		LapSpy_map_roof.lap("map_roof:834")
		PieceSurfaces.dress(bearing, {&"house_shade": HouseKitCrown.shade_of(anchor_id)})
	else:
		LapSpy_map_roof.lap("map_roof:836")
		bearing.mesh = mesh
	LapSpy_map_roof.lap("map_roof:837")
	if bearing != null:
		LapSpy_map_roof.lap("map_roof:838")
		bearing.scale = own_measure

func wall_top(view: MapRoomView, side: int) -> float:
	LapSpy_map_roof.lap("map_roof:841")
	var top: float = RoomSides.side_top(view, side, true)
	LapSpy_map_roof.lap("map_roof:842")
	if top == -INF:
		LapSpy_map_roof.lap("map_roof:843")
		return 0.0
	LapSpy_map_roof.lap("map_roof:844")
	if not is_inside_tree() or not view.is_inside_tree():
		LapSpy_map_roof.lap("map_roof:845")
		return maxf(top, 0.0) * in_lid_units(view)
	LapSpy_map_roof.lap("map_roof:846")
	return maxf((global_transform.affine_inverse() * view.global_transform * Vector3(0.0, top, 0.0)).y, 0.0)

func in_lid_units(view: Node3D) -> float:
	LapSpy_map_roof.lap("map_roof:849")
	if not is_inside_tree() or not view.is_inside_tree():
		LapSpy_map_roof.lap("map_roof:850")
		return 1.0
	LapSpy_map_roof.lap("map_roof:851")
	return view.global_transform.basis.get_scale().y / maxf(global_transform.basis.get_scale().y, 0.001)

static func tallest_in(node: Node3D, room: Node3D, least: float = 0.0) -> float:
	LapSpy_map_roof.lap("map_roof:854")
	var top: float = least
	LapSpy_map_roof.lap("map_roof:855")
	var into_room: Transform3D = room.global_transform.affine_inverse()
	LapSpy_map_roof.lap("map_roof:856")
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		LapSpy_map_roof.lap("map_roof:857")
		var mesh_view := child as MeshInstance3D
		LapSpy_map_roof.lap("map_roof:858")
		if mesh_view.mesh == null or over_face(mesh_view, node):
			LapSpy_map_roof.lap("map_roof:859")
			continue
		LapSpy_map_roof.lap("map_roof:860")
		var box: AABB = (into_room * mesh_view.global_transform) * mesh_view.mesh.get_aabb()
		LapSpy_map_roof.lap("map_roof:861")
		top = maxf(top, box.end.y)
	LapSpy_map_roof.lap("map_roof:862")
	return top

static func over_face(piece: Node, node: Node) -> bool:
	LapSpy_map_roof.lap("map_roof:865")
	var walk: Node = piece
	LapSpy_map_roof.lap("map_roof:866")
	while walk != null and walk != node:
		LapSpy_map_roof.lap("map_roof:867")
		if walk.has_meta(RoomSides.OVER_FACE):
			LapSpy_map_roof.lap("map_roof:868")
			return true
		LapSpy_map_roof.lap("map_roof:869")
		walk = walk.get_parent()
	LapSpy_map_roof.lap("map_roof:870")
	return false

func seat_on(height: float, lowest: float) -> void:
	LapSpy_map_roof.lap("map_roof:873")
	if covering == "turf" or (not fits_wall_top and bodied.is_empty() and get_node_or_null("HouseKitCrown") != null):
		LapSpy_map_roof.lap("map_roof:874")
		return
	LapSpy_map_roof.lap("map_roof:875")
	var amount: float = height - base
	LapSpy_map_roof.lap("map_roof:876")
	base = height
	LapSpy_map_roof.lap("map_roof:877")
	for i: int in range(finials.size()):
		LapSpy_map_roof.lap("map_roof:878")
		finials[i].y += amount
	LapSpy_map_roof.lap("map_roof:879")
	var moving: Array[Node3D] = []
	LapSpy_map_roof.lap("map_roof:880")
	for piece: MeshInstance3D in pieces:
		LapSpy_map_roof.lap("map_roof:881")
		var kept: bool = not bodied.is_empty() and piece.get_parent().name == &"HouseKitCrown" and (not fits_wall_top or piece.has_meta(HouseKitCrown.BESIDE))
		LapSpy_map_roof.lap("map_roof:882")
		if piece != fascia and piece != bearing and label_of(piece) != HouseKitCrown.ANNEX and not kept:
			LapSpy_map_roof.lap("map_roof:883")
			moving.append(piece)
	LapSpy_map_roof.lap("map_roof:884")
	if fits_wall_top and window_panes != null:
		LapSpy_map_roof.lap("map_roof:885")
		moving.append(window_panes)
	LapSpy_map_roof.lap("map_roof:886")
	var holders: Array[Node] = [self]
	LapSpy_map_roof.lap("map_roof:887")
	if bodied.is_empty() or fits_wall_top:
		LapSpy_map_roof.lap("map_roof:888")
		holders.append(get_node_or_null("HouseKitCrown"))
	LapSpy_map_roof.lap("map_roof:889")
	for glow: Node3D in glows:
		LapSpy_map_roof.lap("map_roof:890")
		if ChimneySmoke.is_smoke(glow as MeshInstance3D) and glow.get_parent() in holders:
			LapSpy_map_roof.lap("map_roof:891")
			moving.append(glow)
	LapSpy_map_roof.lap("map_roof:892")
	for part: Node3D in moving:
		LapSpy_map_roof.lap("map_roof:893")
		part.position.y += amount
	LapSpy_map_roof.lap("map_roof:894")
	if not bearings.is_empty():
		LapSpy_map_roof.lap("map_roof:895")
		fit_bearings()
	LapSpy_map_roof.lap("map_roof:896")
	if fascia != null:
		LapSpy_map_roof.lap("map_roof:897")
		set_fascia(lowest)
	LapSpy_map_roof.lap("map_roof:898")
	refresh_extent()

func set_fascia(lowest: float) -> void:
	LapSpy_map_roof.lap("map_roof:901")
	fascia_bottom = lowest - FASCIA_MIN
	LapSpy_map_roof.lap("map_roof:902")
	fascia.position.y = fascia_bottom
	LapSpy_map_roof.lap("map_roof:903")
	fascia.scale.y = base + fascia_extra - fascia_bottom
	LapSpy_map_roof.lap("map_roof:904")
	fascia.visible = base + fascia_extra - lowest >= FASCIA_MIN

func build_kit_roof(cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, ridge_x: bool, look: Dictionary, kit_name: String) -> bool:
	LapSpy_map_roof.lap("map_roof:908")
	var slots: Dictionary = LID_KITS.get(kit_name, {})
	LapSpy_map_roof.lap("map_roof:909")
	var meshes: Dictionary[String, Mesh] = {}
	LapSpy_map_roof.lap("map_roof:910")
	for slot: String in ["span", "end", "single"]:
		LapSpy_map_roof.lap("map_roof:911")
		var piece: String = str((slots.get(slot, {}) as Dictionary).get("piece", ""))
		LapSpy_map_roof.lap("map_roof:912")
		var found: Mesh = NatureMeshes.mesh(piece) if not piece.is_empty() else null
		LapSpy_map_roof.lap("map_roof:913")
		if found == null:
			LapSpy_map_roof.lap("map_roof:914")
			return false
		LapSpy_map_roof.lap("map_roof:915")
		meshes[piece] = found
	LapSpy_map_roof.lap("map_roof:916")
	var own_colour: bool = bool(slots.get("own_colour", false))
	LapSpy_map_roof.lap("map_roof:917")
	var surfaces: Dictionary[String, SurfaceTool] = {}
	LapSpy_map_roof.lap("map_roof:918")
	var frames: Dictionary[String, Dictionary] = {}
	LapSpy_map_roof.lap("map_roof:919")
	var along_step := Vector3i(1, 0, 0) if ridge_x else Vector3i(0, 1, 0)
	LapSpy_map_roof.lap("map_roof:920")
	var base_yaw: float = 0.0 if ridge_x else PI / 2.0
	LapSpy_map_roof.lap("map_roof:921")
	for cell: Vector3i in cells:
		LapSpy_map_roof.lap("map_roof:922")
		var ahead: bool = present.has(cell + along_step)
		LapSpy_map_roof.lap("map_roof:923")
		var behind: bool = present.has(cell - along_step)
		LapSpy_map_roof.lap("map_roof:924")
		var slot: String = "span" if ahead and behind else "single" if not ahead and not behind else "end"
		LapSpy_map_roof.lap("map_roof:925")
		var entry: Dictionary = slots[slot]
		LapSpy_map_roof.lap("map_roof:926")
		var piece: String = str(entry["piece"])
		LapSpy_map_roof.lap("map_roof:927")
		if not frames.has(slot):
			LapSpy_map_roof.lap("map_roof:928")
			frames[slot] = kit_frame(entry, meshes[piece])
		LapSpy_map_roof.lap("map_roof:929")
		var frame: Dictionary = frames[slot]
		LapSpy_map_roof.lap("map_roof:930")
		var yaw: float = base_yaw
		LapSpy_map_roof.lap("map_roof:931")
		var out: int = int(entry.get("out", 0))
		LapSpy_map_roof.lap("map_roof:932")
		if slot == "end" and out != 0 and out != (1 if not ahead else -1):
			LapSpy_map_roof.lap("map_roof:933")
			yaw += PI
		LapSpy_map_roof.lap("map_roof:934")
		if bool(entry.get("alternate", false)) and posmod(cell.x + cell.y, 2) == 1:
			LapSpy_map_roof.lap("map_roof:935")
			yaw += PI
		LapSpy_map_roof.lap("map_roof:936")
		var footprint: Rect2 = cell_footprint(eaves.get(cell, [true, true, true, true]))
		LapSpy_map_roof.lap("map_roof:937")
		var along_span: float = footprint.size.x if ridge_x else footprint.size.y
		LapSpy_map_roof.lap("map_roof:938")
		var across_span: float = footprint.size.y if ridge_x else footprint.size.x
		LapSpy_map_roof.lap("map_roof:939")
		var size: Vector3 = frame["size"]
		LapSpy_map_roof.lap("map_roof:940")
		var stretch := Vector3(along_span / size.x, rise / (size.y * float(entry.get("ridge_share", 1.0))), across_span / size.z)
		LapSpy_map_roof.lap("map_roof:941")
		var centre: Vector2 = footprint.get_center()
		LapSpy_map_roof.lap("map_roof:942")
		var placement := Transform3D(Basis.from_euler(Vector3(0.0, yaw, 0.0)) * Basis.from_scale(stretch),
			offset(cell - anchor) + Vector3(centre.x, base, centre.y)) * (frame["fix"] as Transform3D)
		LapSpy_map_roof.lap("map_roof:944")
		var drawn_as: String = piece if own_colour else str((slots["span"] as Dictionary)["piece"])
		LapSpy_map_roof.lap("map_roof:945")
		if not surfaces.has(drawn_as):
			LapSpy_map_roof.lap("map_roof:946")
			surfaces[drawn_as] = SurfaceTool.new()
			LapSpy_map_roof.lap("map_roof:947")
			surfaces[drawn_as].begin(Mesh.PRIMITIVE_TRIANGLES)
		LapSpy_map_roof.lap("map_roof:948")
		GpuReadback.append(surfaces[drawn_as], meshes[piece], 0, placement)
	LapSpy_map_roof.lap("map_roof:949")
	for piece: String in surfaces:
		LapSpy_map_roof.lap("map_roof:950")
		var built: ArrayMesh = GpuReadback.made(surfaces[piece])
		LapSpy_map_roof.lap("map_roof:951")
		if built == null or built.get_surface_count() == 0:
			LapSpy_map_roof.lap("map_roof:952")
			continue
		LapSpy_map_roof.lap("map_roof:953")
		if bool(slots.get("coursed", false)):
			LapSpy_map_roof.lap("map_roof:954")
			add_mesh(coursed(built), course_material(kit_name), "Roof")
			LapSpy_map_roof.lap("map_roof:955")
			continue
		LapSpy_map_roof.lap("map_roof:956")
		var scanned := HouseScans.piece_material(meshes[piece])
		LapSpy_map_roof.lap("map_roof:957")
		if scanned != null:
			LapSpy_map_roof.lap("map_roof:958")
			add_mesh(built, scanned, "Roof")
			LapSpy_map_roof.lap("map_roof:959")
			continue
		LapSpy_map_roof.lap("map_roof:960")
		add_mesh(built, slated(meshes[piece], kit_name) if bool(slots.get("slates", false))
			else kit_material(look, meshes[piece].surface_get_material(0) as StandardMaterial3D,
			float(slots.get("saturation", -1.0)) if own_colour else -1.0), "Roof")
	LapSpy_map_roof.lap("map_roof:963")
	if pieces.is_empty():
		LapSpy_map_roof.lap("map_roof:964")
		return false
	LapSpy_map_roof.lap("map_roof:965")
	kit = kit_name
	LapSpy_map_roof.lap("map_roof:966")
	add_chimney(cells, anchor, ridge_x, eaves)
	LapSpy_map_roof.lap("map_roof:967")
	build_fascia(cells, present, eaves, anchor, look)
	LapSpy_map_roof.lap("map_roof:968")
	return true

func kit_material(look: Dictionary, source: StandardMaterial3D, saturation: float) -> ShaderMaterial:
	LapSpy_map_roof.lap("map_roof:971")
	if saturation < 0.0:
		LapSpy_map_roof.lap("map_roof:972")
		return covering_material(look, source)
	LapSpy_map_roof.lap("map_roof:973")
	var tint: Color = Color.WHITE.lerp(look.get("tint", Palette.COUNTRY) as Color, KIT_SHADE) * weathering()
	LapSpy_map_roof.lap("map_roof:974")
	return Palette.both(Palette.shade(source, tint, saturation, 0.0, Palette.DETAIL_NONE))

static func coursed(mesh: ArrayMesh) -> ArrayMesh:
	LapSpy_map_roof.lap("map_roof:977")
	var arrays: Array = GpuReadback.arrays(mesh, 0).duplicate()
	LapSpy_map_roof.lap("map_roof:978")
	var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	LapSpy_map_roof.lap("map_roof:979")
	var plain := PackedVector2Array()
	LapSpy_map_roof.lap("map_roof:980")
	plain.resize(count)
	LapSpy_map_roof.lap("map_roof:981")
	var marks := plain.duplicate()
	LapSpy_map_roof.lap("map_roof:982")
	marks.fill(CLEAR_OF_EDGES)
	LapSpy_map_roof.lap("map_roof:983")
	arrays[Mesh.ARRAY_TEX_UV] = plain
	LapSpy_map_roof.lap("map_roof:984")
	arrays[Mesh.ARRAY_TEX_UV2] = marks
	LapSpy_map_roof.lap("map_roof:985")
	arrays[Mesh.ARRAY_COLOR] = null
	LapSpy_map_roof.lap("map_roof:986")
	var made := ArrayMesh.new()
	LapSpy_map_roof.lap("map_roof:987")
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	LapSpy_map_roof.lap("map_roof:988")
	return made

func course_material(look_name: String) -> Material:
	LapSpy_map_roof.lap("map_roof:991")
	var looks := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ELVEN_LOOKS_PATH)), "looks")
	LapSpy_map_roof.lap("map_roof:992")
	var covering_row := TypedRead.dict(TypedRead.dict(looks, "" if look_name == "slate" else look_name), "covering")
	LapSpy_map_roof.lap("map_roof:993")
	var tones := TypedRead.arr(covering_row, "tones")
	LapSpy_map_roof.lap("map_roof:994")
	var tone := TypedRead.text(covering_row, "colour") if tones.is_empty() else str(tones[absi(("shingle:" + anchor_id).hash()) % tones.size()])
	LapSpy_map_roof.lap("map_roof:995")
	var kind := TypedRead.text(covering_row, "material")
	LapSpy_map_roof.lap("map_roof:996")
	return HouseKitCrown.shared_crown_material(kind, tone)

func slated(mesh: Mesh, look_name: String) -> ShaderMaterial:
	LapSpy_map_roof.lap("map_roof:999")
	return Palette.both(Palette.as_colour(mesh, 0, slate_tone(look_name) * weathering(), Palette.DETAIL_NONE))

static func slate_tone(look_name: String) -> Color:
	LapSpy_map_roof.lap("map_roof:1002")
	var looks := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ELVEN_LOOKS_PATH)), "looks")
	LapSpy_map_roof.lap("map_roof:1003")
	var covering := TypedRead.dict(TypedRead.dict(looks, look_name), "covering")
	LapSpy_map_roof.lap("map_roof:1004")
	var kind := TypedRead.text(covering, "material")
	LapSpy_map_roof.lap("map_roof:1005")
	var colour := TypedRead.text(covering, "colour")
	LapSpy_map_roof.lap("map_roof:1006")
	var drawn := HouseScans.material_for(kind, colour) as ShaderMaterial
	LapSpy_map_roof.lap("map_roof:1007")
	var lift: float = (drawn.get_shader_parameter("tint") as Color).g / Color(colour).g if drawn != null else 1.0
	LapSpy_map_roof.lap("map_roof:1008")
	return HouseScans.mean_tone(kind, colour) * Color(lift, lift, lift)

static func kit_frame(entry: Dictionary, mesh: Mesh) -> Dictionary:
	LapSpy_map_roof.lap("map_roof:1011")
	var piece: String = str(entry["piece"])
	LapSpy_map_roof.lap("map_roof:1012")
	var shape := Basis.IDENTITY
	LapSpy_map_roof.lap("map_roof:1013")
	var size := Vector3(NatureKit.width_of(piece), NatureKit.height_of(piece), NatureKit.depth_of(piece))
	LapSpy_map_roof.lap("map_roof:1014")
	var foot := Vector3.ZERO
	LapSpy_map_roof.lap("map_roof:1015")
	var lean: float = float(entry.get("lean", 0.0))
	LapSpy_map_roof.lap("map_roof:1016")
	if str(entry.get("ridge", "x")) != "x" or lean != 0.0:
		LapSpy_map_roof.lap("map_roof:1017")
		var turn := Basis(Vector3.UP, PI / 2.0) if str(entry.get("ridge", "x")) == "z" else Basis.IDENTITY
		LapSpy_map_roof.lap("map_roof:1018")
		shape = Basis(Vector3(1.0, -lean, 0.0), Vector3.UP, Vector3.BACK) * turn
		LapSpy_map_roof.lap("map_roof:1019")
		var low := Vector3(INF, INF, INF)
		LapSpy_map_roof.lap("map_roof:1020")
		var high := -low
		LapSpy_map_roof.lap("map_roof:1021")
		for surface: int in range(mesh.get_surface_count()):
			LapSpy_map_roof.lap("map_roof:1022")
			for vertex: Vector3 in (GpuReadback.arrays(mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				LapSpy_map_roof.lap("map_roof:1023")
				var at: Vector3 = shape * vertex
				LapSpy_map_roof.lap("map_roof:1024")
				low = low.min(at)
				LapSpy_map_roof.lap("map_roof:1025")
				high = high.max(at)
		LapSpy_map_roof.lap("map_roof:1026")
		size = high - low
		LapSpy_map_roof.lap("map_roof:1027")
		foot = Vector3((low.x + high.x) * 0.5, low.y, (low.z + high.z) * 0.5)
	LapSpy_map_roof.lap("map_roof:1028")
	var bearing_plane := foot + Vector3.UP * TypedRead.num(entry, "eave_y")
	LapSpy_map_roof.lap("map_roof:1029")
	return {"fix": Transform3D(shape, -bearing_plane), "size": size}

func choose_covering(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay = null) -> void:
	LapSpy_map_roof.lap("map_roof:1032")
	var rng := RandomNumberGenerator.new()
	LapSpy_map_roof.lap("map_roof:1033")
	rng.seed = ("roof:" + anchor_id).hash()
	LapSpy_map_roof.lap("map_roof:1034")
	if cluster_is_elven(cluster, catalogue, overlay):
		LapSpy_map_roof.lap("map_roof:1035")
		covering = "elven"
		LapSpy_map_roof.lap("map_roof:1036")
		elven_look = elven_lid_look(cluster, catalogue, overlay)
		LapSpy_map_roof.lap("map_roof:1037")
		var steep: Vector2 = covering_kind()["rise"]
		LapSpy_map_roof.lap("map_roof:1038")
		rise = snappedf(rng.randf_range(steep.x, steep.y), 0.05)
		LapSpy_map_roof.lap("map_roof:1039")
		return
	LapSpy_map_roof.lap("map_roof:1040")
	if cluster_is_hide(cluster, catalogue, overlay):
		LapSpy_map_roof.lap("map_roof:1041")
		covering = "hide"
		LapSpy_map_roof.lap("map_roof:1042")
		var pitch: Vector2 = HIDE_COVERING["rise"]
		LapSpy_map_roof.lap("map_roof:1043")
		rise = snappedf(rng.randf_range(pitch.x, pitch.y), 0.05)
		LapSpy_map_roof.lap("map_roof:1044")
		return
	LapSpy_map_roof.lap("map_roof:1045")
	if cluster_is_stone(cluster, catalogue, overlay):
		LapSpy_map_roof.lap("map_roof:1046")
		covering = "stone"
		LapSpy_map_roof.lap("map_roof:1047")
		rise = STONE_PARAPET_HEIGHT
		LapSpy_map_roof.lap("map_roof:1048")
		return
	LapSpy_map_roof.lap("map_roof:1049")
	var place: String = place_of(cluster, catalogue)
	LapSpy_map_roof.lap("map_roof:1050")
	var area: String = catalogue.field(place, "area", "") if not place.is_empty() else ""
	LapSpy_map_roof.lap("map_roof:1051")
	var weights: Array = (COVERING_WEIGHTS.get(area, DEFAULT_WEIGHTS) as Array).duplicate()
	LapSpy_map_roof.lap("map_roof:1052")
	if (cluster["rooms"] as Array).size() >= 3:
		LapSpy_map_roof.lap("map_roof:1053")
		weights = [float(weights[0]) * 0.4, float(weights[1]) * 1.2, float(weights[2]) * 1.6]
	LapSpy_map_roof.lap("map_roof:1054")
	var total: float = 0.0
	LapSpy_map_roof.lap("map_roof:1055")
	for weight: Variant in weights:
		LapSpy_map_roof.lap("map_roof:1056")
		total += float(weight)
	LapSpy_map_roof.lap("map_roof:1057")
	var pick: float = rng.randf() * total
	LapSpy_map_roof.lap("map_roof:1058")
	var names: Array = ["thatch", "shingles", "slate"]
	LapSpy_map_roof.lap("map_roof:1059")
	covering = names[names.size() - 1]
	LapSpy_map_roof.lap("map_roof:1060")
	for i: int in range(names.size()):
		LapSpy_map_roof.lap("map_roof:1061")
		pick -= float(weights[i])
		LapSpy_map_roof.lap("map_roof:1062")
		if pick < 0.0:
			LapSpy_map_roof.lap("map_roof:1063")
			covering = names[i]
			LapSpy_map_roof.lap("map_roof:1064")
			break
	LapSpy_map_roof.lap("map_roof:1065")
	var span: Vector2 = COVERINGS[covering]["rise"]
	LapSpy_map_roof.lap("map_roof:1066")
	rise = snappedf(rng.randf_range(span.x, span.y), 0.05)

func cover_from_walls() -> void:
	LapSpy_map_roof.lap("map_roof:1069")
	if map_catalogue == null or covering == "stone" or rooms.is_empty():
		LapSpy_map_roof.lap("map_roof:1070")
		return
	LapSpy_map_roof.lap("map_roof:1071")
	var looks: Array[String] = []
	LapSpy_map_roof.lap("map_roof:1072")
	for room: String in rooms:
		LapSpy_map_roof.lap("map_roof:1073")
		looks.append(BakedRooms.word(map_catalogue, room, "wall_look") if map_catalogue.room_table.has(room) else "")
	LapSpy_map_roof.lap("map_roof:1074")
	if looks.all(func(word: String) -> bool: return word in CLOTH_LOOKS):
		LapSpy_map_roof.lap("map_roof:1075")
		covering = CLOTH_COVERING
		LapSpy_map_roof.lap("map_roof:1076")
		cloth_look = looks[maxi(rooms.find(anchor_id), 0)]
		LapSpy_map_roof.lap("map_roof:1077")
		rise = CLOTH_RISE
	elif covering == "elven" and str(roof_facts.get("elven_roof", "")).is_empty() \
			and looks.all(func(word: String) -> bool: return word == BakedRooms.LOGS):
		LapSpy_map_roof.lap("map_roof:1080")
		covering = "thatch"
		LapSpy_map_roof.lap("map_roof:1081")
		var rng := RandomNumberGenerator.new()
		LapSpy_map_roof.lap("map_roof:1082")
		rng.seed = ("roof:" + anchor_id).hash()
		LapSpy_map_roof.lap("map_roof:1083")
		var span: Vector2 = COVERINGS[covering]["rise"]
		LapSpy_map_roof.lap("map_roof:1084")
		rise = snappedf(rng.randf_range(span.x, span.y), 0.05)
	else:
		LapSpy_map_roof.lap("map_roof:1086")
		return
	LapSpy_map_roof.lap("map_roof:1087")
	elven_look = ""

func covering_material(look: Dictionary, source: StandardMaterial3D) -> ShaderMaterial:
	LapSpy_map_roof.lap("map_roof:1090")
	var kind: Dictionary = covering_kind()
	LapSpy_map_roof.lap("map_roof:1091")
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.45) * (kind["tint"] as Color) * weathering()
	LapSpy_map_roof.lap("map_roof:1092")
	if source == null:
		LapSpy_map_roof.lap("map_roof:1093")
		var plain: Color = tint * PLAIN_SHADE
		LapSpy_map_roof.lap("map_roof:1094")
		plain.a = tint.a
		LapSpy_map_roof.lap("map_roof:1095")
		return Palette.shade(null, plain, 1.0, 0.02, int(kind["detail"]))
	LapSpy_map_roof.lap("map_roof:1096")
	return Palette.shade(source, tint, ROOF_SATURATION, 0.02, int(kind["detail"]))

func covering_kind() -> Dictionary:
	LapSpy_map_roof.lap("map_roof:1099")
	if covering == "elven":
		LapSpy_map_roof.lap("map_roof:1100")
		return ELVEN_LOOKS.get(elven_look, ELVEN)
	LapSpy_map_roof.lap("map_roof:1101")
	if covering == "stone":
		LapSpy_map_roof.lap("map_roof:1102")
		return STONE_COVERING
	LapSpy_map_roof.lap("map_roof:1103")
	if covering == "hide":
		LapSpy_map_roof.lap("map_roof:1104")
		return HIDE_COVERING
	LapSpy_map_roof.lap("map_roof:1105")
	return COVERINGS.get(covering, COVERINGS["thatch"])

static func cluster_is_hide(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	LapSpy_map_roof.lap("map_roof:1108")
	if catalogue == null or overlay == null or (not overlay.looks.is_valid() and not overlay.look_rule.is_valid()):
		LapSpy_map_roof.lap("map_roof:1109")
		return false
	LapSpy_map_roof.lap("map_roof:1110")
	var hides: int = 0
	LapSpy_map_roof.lap("map_roof:1111")
	var rooms_read: Array = cluster.get("rooms", [])
	LapSpy_map_roof.lap("map_roof:1112")
	for room: Variant in rooms_read:
		LapSpy_map_roof.lap("map_roof:1113")
		if catalogue.room_table.has(str(room)):
			LapSpy_map_roof.lap("map_roof:1114")
			hides += int(TypedRead.text(TypedRead.dict(overlay.resolve(catalogue, str(room)), "materials"), "roof") == "hide")
	LapSpy_map_roof.lap("map_roof:1115")
	return hides > 0 and hides * 2 >= rooms_read.size()

static func cluster_is_stone(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	LapSpy_map_roof.lap("map_roof:1118")
	if not TypedRead.arr_of((cluster.get("roof", {}) as Dictionary).get("domes", [])).is_empty():
		LapSpy_map_roof.lap("map_roof:1119")
		return true
	LapSpy_map_roof.lap("map_roof:1120")
	if catalogue == null or overlay == null or (not overlay.looks.is_valid() and not overlay.look_rule.is_valid()):
		LapSpy_map_roof.lap("map_roof:1121")
		return false
	LapSpy_map_roof.lap("map_roof:1122")
	var stone: int = 0
	LapSpy_map_roof.lap("map_roof:1123")
	var timber: int = 0
	LapSpy_map_roof.lap("map_roof:1124")
	var check_rooms: Array = cluster.get("rooms", [])
	LapSpy_map_roof.lap("map_roof:1125")
	if check_rooms.is_empty():
		LapSpy_map_roof.lap("map_roof:1126")
		var place: String = place_of(cluster, catalogue)
		LapSpy_map_roof.lap("map_roof:1127")
		if not place.is_empty():
			LapSpy_map_roof.lap("map_roof:1128")
			check_rooms = [place]
	LapSpy_map_roof.lap("map_roof:1129")
	for room: Variant in check_rooms:
		LapSpy_map_roof.lap("map_roof:1130")
		var id: String = str(room)
		LapSpy_map_roof.lap("map_roof:1131")
		if not catalogue.room_table.has(id):
			LapSpy_map_roof.lap("map_roof:1132")
			continue
		LapSpy_map_roof.lap("map_roof:1133")
		var materials: Variant = overlay.resolve(catalogue, id).get("materials")
		LapSpy_map_roof.lap("map_roof:1134")
		if not materials is Dictionary:
			LapSpy_map_roof.lap("map_roof:1135")
			continue
		LapSpy_map_roof.lap("map_roof:1136")
		var roof_mat: String = str((materials as Dictionary).get("roof", ""))
		LapSpy_map_roof.lap("map_roof:1137")
		if roof_mat == "stone":
			LapSpy_map_roof.lap("map_roof:1138")
			stone += 1
		elif roof_mat == "timber":
			LapSpy_map_roof.lap("map_roof:1140")
			timber += 1
	LapSpy_map_roof.lap("map_roof:1141")
	return stone > 0 and stone >= timber

static func elven_lid_look(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay) -> String:
	LapSpy_map_roof.lap("map_roof:1144")
	if catalogue == null or overlay == null:
		LapSpy_map_roof.lap("map_roof:1145")
		return ""
	LapSpy_map_roof.lap("map_roof:1146")
	var stated: String = str((cluster.get("roof", {}) as Dictionary).get("elven_roof", ""))
	LapSpy_map_roof.lap("map_roof:1147")
	if not ELVEN_LOOKS.has(stated):
		LapSpy_map_roof.lap("map_roof:1148")
		return ""
	LapSpy_map_roof.lap("map_roof:1149")
	stated = look_of_place(place_of(cluster, catalogue), stated, catalogue)
	LapSpy_map_roof.lap("map_roof:1150")
	if stated.is_empty():
		LapSpy_map_roof.lap("map_roof:1151")
		return "slate"
	LapSpy_map_roof.lap("map_roof:1152")
	var pavilion: RegEx = WordLists.rx("map_roof.PAVILION_NAMES")
	LapSpy_map_roof.lap("map_roof:1153")
	for id: Variant in cluster.get("rooms", []):
		LapSpy_map_roof.lap("map_roof:1154")
		if catalogue.room_table.has(str(id)) and pavilion.search(catalogue.room_table.name_of(str(id))) != null:
			LapSpy_map_roof.lap("map_roof:1155")
			return PAVILION_LOOK
	LapSpy_map_roof.lap("map_roof:1156")
	return stated

static func look_of_place(room: String, stated: String, catalogue: MapCatalogue) -> String:
	LapSpy_map_roof.lap("map_roof:1159")
	if room.is_empty() or catalogue.layout == null:
		LapSpy_map_roof.lap("map_roof:1160")
		return stated
	LapSpy_map_roof.lap("map_roof:1161")
	var places := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ELVEN_LOOKS_PATH)), "places")
	LapSpy_map_roof.lap("map_roof:1162")
	var frame: StringName = catalogue.layout.space_of(room)
	LapSpy_map_roof.lap("map_roof:1163")
	while frame != MapLayout.WORLD and not places.has(str(frame)):
		LapSpy_map_roof.lap("map_roof:1164")
		frame = catalogue.layout.parent_of(frame)
	LapSpy_map_roof.lap("map_roof:1165")
	var place := TypedRead.dict(places, str(frame))
	LapSpy_map_roof.lap("map_roof:1166")
	var own := TypedRead.dict(place, "own")
	LapSpy_map_roof.lap("map_roof:1167")
	var key := RoomKey.of(catalogue, room, RoomKey.Purpose.PORTABLE)
	LapSpy_map_roof.lap("map_roof:1168")
	return str(own[key]) if own.has(key) else str(TypedRead.dict(place, "wears").get(stated, stated))

static func place_of(cluster: Dictionary, catalogue: MapCatalogue) -> String:
	LapSpy_map_roof.lap("map_roof:1171")
	var place: String = str(cluster.get("place", ""))
	LapSpy_map_roof.lap("map_roof:1172")
	if place.is_empty():
		LapSpy_map_roof.lap("map_roof:1173")
		place = str(cluster.get("anchor", ""))
	LapSpy_map_roof.lap("map_roof:1174")
	return place if catalogue != null and catalogue.room_table.has(place) else ""

static func cluster_is_elven(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	LapSpy_map_roof.lap("map_roof:1177")
	if str(cluster.get("culture", "")) in ELVEN_CULTURES:
		LapSpy_map_roof.lap("map_roof:1178")
		return true
	LapSpy_map_roof.lap("map_roof:1179")
	if catalogue == null or overlay == null:
		LapSpy_map_roof.lap("map_roof:1180")
		return false
	LapSpy_map_roof.lap("map_roof:1181")
	var place: String = place_of(cluster, catalogue)
	LapSpy_map_roof.lap("map_roof:1182")
	if is_elven(catalogue, overlay, place):
		LapSpy_map_roof.lap("map_roof:1183")
		return true
	LapSpy_map_roof.lap("map_roof:1184")
	for room: Variant in cluster.get("rooms", []):
		LapSpy_map_roof.lap("map_roof:1185")
		if is_elven(catalogue, overlay, str(room)):
			LapSpy_map_roof.lap("map_roof:1186")
			return true
	LapSpy_map_roof.lap("map_roof:1187")
	var around: Array = cluster.get("rooms", [])
	LapSpy_map_roof.lap("map_roof:1188")
	if around.is_empty() and not place.is_empty():
		LapSpy_map_roof.lap("map_roof:1189")
		around = [place]
	LapSpy_map_roof.lap("map_roof:1190")
	return not around.is_empty() and str((cluster.get("roof", {}) as Dictionary).get("culture_around", "")) in ELVEN_CULTURES

static func flank_place(catalogue: MapCatalogue, overlay: MapOverlay, flank: Array) -> String:
	LapSpy_map_roof.lap("map_roof:1193")
	var first: String = ""
	LapSpy_map_roof.lap("map_roof:1194")
	for room: Variant in flank:
		LapSpy_map_roof.lap("map_roof:1195")
		if catalogue == null or not catalogue.room_table.has(str(room)):
			LapSpy_map_roof.lap("map_roof:1196")
			continue
		LapSpy_map_roof.lap("map_roof:1197")
		if is_elven(catalogue, overlay, str(room)):
			LapSpy_map_roof.lap("map_roof:1198")
			return str(room)
		LapSpy_map_roof.lap("map_roof:1199")
		if first.is_empty():
			LapSpy_map_roof.lap("map_roof:1200")
			first = str(room)
	LapSpy_map_roof.lap("map_roof:1201")
	return first

static func is_elven(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy_map_roof.lap("map_roof:1204")
	if catalogue == null or overlay == null or not catalogue.room_table.has(id):
		LapSpy_map_roof.lap("map_roof:1205")
		return false
	LapSpy_map_roof.lap("map_roof:1206")
	return BakedRooms.word(catalogue, id, "culture") in ELVEN_CULTURES

const PLAIN_SHADE: float = 0.56

func weathering() -> Color:
	LapSpy_map_roof.lap("map_roof:1211")
	var steps: Array[Color] = [Color(0.9, 0.9, 0.9), Color(0.95, 0.94, 0.92), Color.WHITE,
		Color(1.05, 1.04, 1.02), Color(1.0, 1.02, 1.06)]
	LapSpy_map_roof.lap("map_roof:1213")
	return steps[absi(("weather:" + anchor_id).hash()) % steps.size()]

func add_chimney(covered: Array, anchor: Vector3i, ridge_x: bool, eaves: Dictionary[Vector3i, Array]) -> void:
	LapSpy_map_roof.lap("map_roof:1216")
	if covering in ["slate", "elven", "hide"] or rooms.size() > 3 or pieces.is_empty() or covered.is_empty():
		LapSpy_map_roof.lap("map_roof:1217")
		return
	LapSpy_map_roof.lap("map_roof:1218")
	var rng := RandomNumberGenerator.new()
	LapSpy_map_roof.lap("map_roof:1219")
	rng.seed = ("chimney:" + anchor_id).hash()
	LapSpy_map_roof.lap("map_roof:1220")
	var hearth := ChimneySmoke.hearth_of(map_catalogue, rooms)
	LapSpy_map_roof.lap("map_roof:1221")
	if rng.randf() > CHIMNEY_CHANCE and hearth != ChimneySmoke.Hearth.SMITHY:
		LapSpy_map_roof.lap("map_roof:1222")
		return
	LapSpy_map_roof.lap("map_roof:1223")
	var cell: Vector3i = covered[rng.randi() % covered.size()]
	LapSpy_map_roof.lap("map_roof:1224")
	var footprint: Rect2 = cell_footprint(eaves.get(cell, [true, true, true, true]))
	LapSpy_map_roof.lap("map_roof:1225")
	var half_across: float = (footprint.size.y if ridge_x else footprint.size.x) * 0.5
	LapSpy_map_roof.lap("map_roof:1226")
	var half_along: float = (footprint.size.x if ridge_x else footprint.size.y) * 0.5
	LapSpy_map_roof.lap("map_roof:1227")
	var along: float = rng.randf_range(-0.45, 0.45) * half_along
	LapSpy_map_roof.lap("map_roof:1228")
	var across: float = rng.randf_range(0.25, 0.4) * half_across * (1.0 if rng.randf() < 0.5 else -1.0)
	LapSpy_map_roof.lap("map_roof:1229")
	const WIDTH: float = 0.9
	LapSpy_map_roof.lap("map_roof:1230")
	var low: float = base + rise * (1.0 - maxf((absf(across) + WIDTH * 0.5) / half_across,
		(absf(along) + WIDTH * 0.5) / half_along))
	LapSpy_map_roof.lap("map_roof:1232")
	var high: float = base + rise * (1.0 - maxf(absf(across) - WIDTH * 0.5, 0.0) / half_across)
	LapSpy_map_roof.lap("map_roof:1233")
	var bottom: float = maxf(base + 0.3, low - 0.6)
	LapSpy_map_roof.lap("map_roof:1234")
	var top: float = high + rng.randf_range(0.9, 1.3)
	LapSpy_map_roof.lap("map_roof:1235")
	var stack := ShapeLibrary.make_box(Vector3(WIDTH, top - bottom, WIDTH))
	LapSpy_map_roof.lap("map_roof:1236")
	var cap := ShapeLibrary.make_box(Vector3(WIDTH + 0.2, 0.14, WIDTH + 0.2))
	LapSpy_map_roof.lap("map_roof:1237")
	var surface := SurfaceTool.new()
	LapSpy_map_roof.lap("map_roof:1238")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_map_roof.lap("map_roof:1239")
	GpuReadback.append(surface, stack, 0, Transform3D(Basis(), Vector3(0.0, (top - bottom) * 0.5, 0.0)))
	LapSpy_map_roof.lap("map_roof:1240")
	GpuReadback.append(surface, cap, 0, Transform3D(Basis(), Vector3(0.0, top - bottom, 0.0)))
	LapSpy_map_roof.lap("map_roof:1241")
	var mesh: ArrayMesh = GpuReadback.made(surface)
	LapSpy_map_roof.lap("map_roof:1242")
	var centre: Vector2 = footprint.get_center()
	LapSpy_map_roof.lap("map_roof:1243")
	var place := Vector3(centre.x, 0.0, centre.y) + (Vector3(along, 0.0, across) if ridge_x else Vector3(across, 0.0, along))
	LapSpy_map_roof.lap("map_roof:1244")
	var view := MeshInstance3D.new()
	LapSpy_map_roof.lap("map_roof:1245")
	view.name = "Chimney"
	LapSpy_map_roof.lap("map_roof:1246")
	view.mesh = mesh
	LapSpy_map_roof.lap("map_roof:1247")
	var material: ShaderMaterial = Palette.shade(null, Color(0.42, 0.40, 0.37) * weathering(), 1.0, 0.0, Palette.DETAIL_ROCK)
	LapSpy_map_roof.lap("map_roof:1248")
	view.material_override = material
	LapSpy_map_roof.lap("map_roof:1249")
	view.set_meta("opaque_material", material)
	LapSpy_map_roof.lap("map_roof:1250")
	DrawReach.none(view)
	LapSpy_map_roof.lap("map_roof:1251")
	var roof: MeshInstance3D = pieces[0]
	LapSpy_map_roof.lap("map_roof:1252")
	view.position = offset(cell - anchor) + place + Vector3(0.0, bottom, 0.0) - roof.position
	LapSpy_map_roof.lap("map_roof:1253")
	roof.add_child(view)
	LapSpy_map_roof.lap("map_roof:1254")
	if hearth != ChimneySmoke.Hearth.COLD:
		LapSpy_map_roof.lap("map_roof:1255")
		glows.append(ChimneySmoke.rise(view, Vector3(0.0, top - bottom + 0.1, 0.0), hearth, anchor_id))

func build_fascia(cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, look: Dictionary, out: float = FASCIA_OUT) -> void:
	LapSpy_map_roof.lap("map_roof:1259")
	var walls: float = wall_height()
	LapSpy_map_roof.lap("map_roof:1260")
	if walls <= 0.0 or base - walls < FASCIA_MIN:
		LapSpy_map_roof.lap("map_roof:1261")
		return
	LapSpy_map_roof.lap("map_roof:1262")
	var sides: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	LapSpy_map_roof.lap("map_roof:1263")
	var half: float = Grid.SIZE / 2.0
	LapSpy_map_roof.lap("map_roof:1264")
	var surface := SurfaceTool.new()
	LapSpy_map_roof.lap("map_roof:1265")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_map_roof.lap("map_roof:1266")
	var any: bool = false
	LapSpy_map_roof.lap("map_roof:1267")
	for cell: Vector3i in cells:
		LapSpy_map_roof.lap("map_roof:1268")
		var reach: Array = eaves.get(cell, [true, true, true, true])
		LapSpy_map_roof.lap("map_roof:1269")
		var open: Array[bool] = []
		LapSpy_map_roof.lap("map_roof:1270")
		for side: int in range(4):
			LapSpy_map_roof.lap("map_roof:1271")
			open.append(bool(reach[side]) and not present.has(cell + Grid.OFFSETS[side]))
		LapSpy_map_roof.lap("map_roof:1272")
		var origin: Vector3 = offset(cell - anchor)
		LapSpy_map_roof.lap("map_roof:1273")
		for side: int in range(4):
			LapSpy_map_roof.lap("map_roof:1274")
			if not open[side]:
				LapSpy_map_roof.lap("map_roof:1275")
				continue
			LapSpy_map_roof.lap("map_roof:1276")
			var normal: Vector3 = sides[side]
			LapSpy_map_roof.lap("map_roof:1277")
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			LapSpy_map_roof.lap("map_roof:1278")
			var before: float = out if open[sides.find(-tangent)] else 0.0
			LapSpy_map_roof.lap("map_roof:1279")
			var after: float = out if open[sides.find(tangent)] else 0.0
			LapSpy_map_roof.lap("map_roof:1280")
			var plane: Vector3 = origin + normal * (half + out)
			LapSpy_map_roof.lap("map_roof:1281")
			var a: Vector3 = plane - tangent * (half + before)
			LapSpy_map_roof.lap("map_roof:1282")
			var b: Vector3 = plane + tangent * (half + after)
			LapSpy_map_roof.lap("map_roof:1283")
			if covering == "stone":
				LapSpy_map_roof.lap("map_roof:1284")
				StoneRoof.face(surface, a, b, b + Vector3.UP, a + Vector3.UP, normal)
			else:
				LapSpy_map_roof.lap("map_roof:1286")
				quad(surface, a, b, b + Vector3.UP, a + Vector3.UP)
			LapSpy_map_roof.lap("map_roof:1287")
			any = true
	LapSpy_map_roof.lap("map_roof:1288")
	if not any:
		LapSpy_map_roof.lap("map_roof:1289")
		return
	LapSpy_map_roof.lap("map_roof:1290")
	var board: ArrayMesh = GpuReadback.made(surface)
	LapSpy_map_roof.lap("map_roof:1291")
	add_mesh(board, StoneRoof.material(self, look, 0.0) if covering == "stone" else fascia_material(look), "Fascia")
	LapSpy_map_roof.lap("map_roof:1292")
	fascia = pieces.back()
	LapSpy_map_roof.lap("map_roof:1293")
	fascia_extra = ELVEN_KICK * 0.9 if covering == "elven" and kit.is_empty() else 0.0
	LapSpy_map_roof.lap("map_roof:1294")
	set_fascia(walls)

static func cell_footprint(reach: Array) -> Rect2:
	LapSpy_map_roof.lap("map_roof:1297")
	var half: float = Grid.SIZE / 2.0
	LapSpy_map_roof.lap("map_roof:1298")
	var west: float = half + (EAVE if bool(reach[0]) else 0.0)
	LapSpy_map_roof.lap("map_roof:1299")
	var north: float = half + (EAVE if bool(reach[1]) else 0.0)
	LapSpy_map_roof.lap("map_roof:1300")
	var east: float = half + (EAVE if bool(reach[2]) else 0.0)
	LapSpy_map_roof.lap("map_roof:1301")
	var south: float = half + (EAVE if bool(reach[3]) else 0.0)
	LapSpy_map_roof.lap("map_roof:1302")
	return Rect2(-west, -north, west + east, north + south)

func build_elven_roof(cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, ridge_x: bool, look: Dictionary) -> void:
	LapSpy_map_roof.lap("map_roof:1306")
	var half: float = Grid.SIZE / 2.0
	LapSpy_map_roof.lap("map_roof:1307")
	var along: Vector3 = Vector3.RIGHT if ridge_x else Vector3.FORWARD
	LapSpy_map_roof.lap("map_roof:1308")
	var across: Vector3 = Vector3.FORWARD if ridge_x else Vector3.RIGHT
	LapSpy_map_roof.lap("map_roof:1309")
	var along_step: Vector3i = Vector3i(1, 0, 0) if ridge_x else Vector3i(0, 1, 0)
	LapSpy_map_roof.lap("map_roof:1310")
	var across_step: Vector3i = Vector3i(0, 1, 0) if ridge_x else Vector3i(1, 0, 0)
	LapSpy_map_roof.lap("map_roof:1311")
	var slopes := SurfaceTool.new()
	LapSpy_map_roof.lap("map_roof:1312")
	slopes.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_map_roof.lap("map_roof:1313")
	var gables := SurfaceTool.new()
	LapSpy_map_roof.lap("map_roof:1314")
	gables.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_map_roof.lap("map_roof:1315")
	var trim := SurfaceTool.new()
	LapSpy_map_roof.lap("map_roof:1316")
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_map_roof.lap("map_roof:1317")
	var any_gable: bool = false
	LapSpy_map_roof.lap("map_roof:1318")
	finials.clear()
	LapSpy_map_roof.lap("map_roof:1319")
	for cell: Vector3i in cells:
		LapSpy_map_roof.lap("map_roof:1320")
		var origin: Vector3 = offset(cell - anchor)
		LapSpy_map_roof.lap("map_roof:1321")
		var reach: Array = eaves.get(cell, [true, true, true, true])
		LapSpy_map_roof.lap("map_roof:1322")
		var span: Dictionary[int, float] = {}
		LapSpy_map_roof.lap("map_roof:1323")
		var kicked: Dictionary[int, bool] = {}
		LapSpy_map_roof.lap("map_roof:1324")
		for way: int in [-1, 1]:
			LapSpy_map_roof.lap("map_roof:1325")
			var step: Vector3i = across_step * way
			LapSpy_map_roof.lap("map_roof:1326")
			var out: bool = not present.has(cell + step) and bool(reach[Grid.OFFSETS.find(step)])
			LapSpy_map_roof.lap("map_roof:1327")
			kicked[way] = out
			LapSpy_map_roof.lap("map_roof:1328")
			span[way] = half + (EAVE if out else 0.0)
		LapSpy_map_roof.lap("map_roof:1329")
		var gabled: Dictionary[int, bool] = {}
		LapSpy_map_roof.lap("map_roof:1330")
		var past: Dictionary[int, float] = {}
		LapSpy_map_roof.lap("map_roof:1331")
		for end: int in [-1, 1]:
			LapSpy_map_roof.lap("map_roof:1332")
			var step: Vector3i = along_step * end
			LapSpy_map_roof.lap("map_roof:1333")
			gabled[end] = not present.has(cell + step)
			LapSpy_map_roof.lap("map_roof:1334")
			past[end] = EAVE if gabled[end] and bool(reach[Grid.OFFSETS.find(step)]) else 0.0
		LapSpy_map_roof.lap("map_roof:1335")
		var low: float = -(half + past[-1])
		LapSpy_map_roof.lap("map_roof:1336")
		var high: float = half + past[1]
		LapSpy_map_roof.lap("map_roof:1337")
		for way: int in [-1, 1]:
			LapSpy_map_roof.lap("map_roof:1338")
			var facing: Vector3 = Vector3.UP + across * float(way)
			LapSpy_map_roof.lap("map_roof:1339")
			for i: int in range(ELVEN_STEPS):
				LapSpy_map_roof.lap("map_roof:1340")
				var p0: Vector3 = slope_point(origin, across, way, span[way], kicked[way], float(i) / ELVEN_STEPS)
				LapSpy_map_roof.lap("map_roof:1341")
				var p1: Vector3 = slope_point(origin, across, way, span[way], kicked[way], float(i + 1) / ELVEN_STEPS)
				LapSpy_map_roof.lap("map_roof:1342")
				facing_quad(slopes, p0 + along * low, p0 + along * high, p1 + along * high, p1 + along * low, facing)
		LapSpy_map_roof.lap("map_roof:1343")
		for end: int in [-1, 1]:
			LapSpy_map_roof.lap("map_roof:1344")
			if not gabled[end]:
				LapSpy_map_roof.lap("map_roof:1345")
				continue
			LapSpy_map_roof.lap("map_roof:1346")
			any_gable = true
			LapSpy_map_roof.lap("map_roof:1347")
			var out_dir: Vector3 = along * float(end)
			LapSpy_map_roof.lap("map_roof:1348")
			var plane: Vector3 = origin + out_dir * (half + (FASCIA_OUT - 0.03 if past[end] > 0.0 else 0.0))
			LapSpy_map_roof.lap("map_roof:1349")
			add_gable(gables, plane, across, span, kicked, out_dir)
			LapSpy_map_roof.lap("map_roof:1350")
			var edge: Vector3 = origin + out_dir * ((high if end > 0 else -low) + 0.02)
			LapSpy_map_roof.lap("map_roof:1351")
			for way: int in [-1, 1]:
				LapSpy_map_roof.lap("map_roof:1352")
				for i: int in range(ELVEN_STEPS):
					LapSpy_map_roof.lap("map_roof:1353")
					var p0: Vector3 = slope_point(edge, across, way, span[way], kicked[way], float(i) / ELVEN_STEPS)
					LapSpy_map_roof.lap("map_roof:1354")
					var p1: Vector3 = slope_point(edge, across, way, span[way], kicked[way], float(i + 1) / ELVEN_STEPS)
					LapSpy_map_roof.lap("map_roof:1355")
					var lift0: Vector3 = Vector3.UP * BARGE_LIFT
					LapSpy_map_roof.lap("map_roof:1356")
					var drop0: Vector3 = Vector3(p0.x, maxf(p0.y - BARGE_DEPTH, base), p0.z)
					LapSpy_map_roof.lap("map_roof:1357")
					var drop1: Vector3 = Vector3(p1.x, maxf(p1.y - BARGE_DEPTH, base), p1.z)
					LapSpy_map_roof.lap("map_roof:1358")
					facing_quad(trim, p0 + lift0, p1 + lift0, drop1, drop0, out_dir)
					LapSpy_map_roof.lap("map_roof:1359")
					var inward: Vector3 = -out_dir * BARGE_WIDTH
					LapSpy_map_roof.lap("map_roof:1360")
					facing_quad(trim, p0 + lift0, p1 + lift0, p1 + lift0 + inward, p0 + lift0 + inward, Vector3.UP + across * float(way))
			LapSpy_map_roof.lap("map_roof:1361")
			var peak: Vector3 = edge - out_dir * (BARGE_WIDTH * 0.5) + Vector3.UP * (base + rise + BARGE_LIFT - 0.1)
			LapSpy_map_roof.lap("map_roof:1362")
			add_finial(trim, peak)
			LapSpy_map_roof.lap("map_roof:1363")
			finials.append(peak)
	LapSpy_map_roof.lap("map_roof:1364")
	add_surface(slopes, Palette.both(covering_material(look, null)), "Slopes")
	LapSpy_map_roof.lap("map_roof:1365")
	if any_gable:
		LapSpy_map_roof.lap("map_roof:1366")
		add_surface(gables, Palette.both(Palette.shade(null, ELVEN_GABLE, 1.0, 0.0, Palette.DETAIL_NONE)), "Gables")
		LapSpy_map_roof.lap("map_roof:1367")
		add_surface(trim, Palette.both(Palette.shade(null, ELVEN_TRIM * weathering(), 1.0, 0.0, Palette.DETAIL_NONE)), "Trim")
	LapSpy_map_roof.lap("map_roof:1368")
	build_fascia(cells, present, eaves, anchor, look)

func elven_height(s: float, kicked: bool) -> float:
	LapSpy_map_roof.lap("map_roof:1371")
	var height: float = rise * ((1.0 - ELVEN_SAG) * s + ELVEN_SAG * s * s)
	LapSpy_map_roof.lap("map_roof:1372")
	if kicked:
		LapSpy_map_roof.lap("map_roof:1373")
		height += ELVEN_KICK * pow(1.0 - s, 4.0)
	LapSpy_map_roof.lap("map_roof:1374")
	return height

func slope_point(origin: Vector3, across: Vector3, way: int, span: float, kicked: bool, s: float) -> Vector3:
	LapSpy_map_roof.lap("map_roof:1377")
	return origin + across * float(way) * span * (1.0 - s) + Vector3.UP * (base + elven_height(s, kicked))

func add_gable(surface: SurfaceTool, plane: Vector3, across: Vector3, span: Dictionary[int, float],
		kicked: Dictionary[int, bool], out_dir: Vector3) -> void:
	LapSpy_map_roof.lap("map_roof:1381")
	var half: float = Grid.SIZE / 2.0
	LapSpy_map_roof.lap("map_roof:1382")
	var outline: Array[Vector3] = []
	LapSpy_map_roof.lap("map_roof:1383")
	for way: int in [-1, 1]:
		LapSpy_map_roof.lap("map_roof:1384")
		var reach: float = minf(half + (FASCIA_OUT - 0.03 if kicked[way] else 0.0), span[way])
		LapSpy_map_roof.lap("map_roof:1385")
		var from: float = 1.0 - reach / span[way]
		LapSpy_map_roof.lap("map_roof:1386")
		var points: Array[Vector3] = [plane + across * float(way) * reach + Vector3.UP * base]
		LapSpy_map_roof.lap("map_roof:1387")
		points.append(slope_point(plane, across, way, span[way], kicked[way], from))
		LapSpy_map_roof.lap("map_roof:1388")
		for i: int in range(1, ELVEN_STEPS + 1):
			LapSpy_map_roof.lap("map_roof:1389")
			var s: float = float(i) / ELVEN_STEPS
			LapSpy_map_roof.lap("map_roof:1390")
			if s > from + 0.001:
				LapSpy_map_roof.lap("map_roof:1391")
				points.append(slope_point(plane, across, way, span[way], kicked[way], s))
		LapSpy_map_roof.lap("map_roof:1392")
		if way > 0:
			LapSpy_map_roof.lap("map_roof:1393")
			points.reverse()
			LapSpy_map_roof.lap("map_roof:1394")
			points.remove_at(0)
		LapSpy_map_roof.lap("map_roof:1395")
		outline.append_array(points)
	LapSpy_map_roof.lap("map_roof:1396")
	var foot: Vector3 = plane + Vector3.UP * base
	LapSpy_map_roof.lap("map_roof:1397")
	for j: int in range(outline.size() - 1):
		LapSpy_map_roof.lap("map_roof:1398")
		facing_triangle(surface, foot, outline[j], outline[j + 1], out_dir)

static func add_finial(surface: SurfaceTool, foot: Vector3) -> void:
	LapSpy_map_roof.lap("map_roof:1401")
	const SIDES: int = 6
	LapSpy_map_roof.lap("map_roof:1402")
	var collar: Vector3 = foot + Vector3.UP * FINIAL_COLLAR
	LapSpy_map_roof.lap("map_roof:1403")
	var apex: Vector3 = foot + Vector3.UP * FINIAL_HEIGHT
	LapSpy_map_roof.lap("map_roof:1404")
	for i: int in range(SIDES):
		LapSpy_map_roof.lap("map_roof:1405")
		var d0 := Vector3(cos(TAU * i / SIDES), 0.0, sin(TAU * i / SIDES))
		LapSpy_map_roof.lap("map_roof:1406")
		var d1 := Vector3(cos(TAU * (i + 1) / SIDES), 0.0, sin(TAU * (i + 1) / SIDES))
		LapSpy_map_roof.lap("map_roof:1407")
		var out: Vector3 = d0 + d1
		LapSpy_map_roof.lap("map_roof:1408")
		facing_quad(surface, foot + d0 * FINIAL_COLLAR_RADIUS, foot + d1 * FINIAL_COLLAR_RADIUS,
			collar + d1 * FINIAL_COLLAR_RADIUS, collar + d0 * FINIAL_COLLAR_RADIUS, out)
		LapSpy_map_roof.lap("map_roof:1410")
		facing_quad(surface, collar + d0 * FINIAL_COLLAR_RADIUS, collar + d1 * FINIAL_COLLAR_RADIUS,
			collar + d1 * FINIAL_RADIUS, collar + d0 * FINIAL_RADIUS, Vector3.UP)
		LapSpy_map_roof.lap("map_roof:1412")
		facing_triangle(surface, collar + d0 * FINIAL_RADIUS, collar + d1 * FINIAL_RADIUS, apex, out)

static func facing_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3) -> void:
	LapSpy_map_roof.lap("map_roof:1415")
	var normal: Vector3 = (b - a).cross(c - a)
	LapSpy_map_roof.lap("map_roof:1416")
	if normal.length_squared() < 1e-10:
		LapSpy_map_roof.lap("map_roof:1417")
		return
	LapSpy_map_roof.lap("map_roof:1418")
	if normal.dot(toward) < 0.0:
		LapSpy_map_roof.lap("map_roof:1419")
		triangle(surface, a, c, b)
	else:
		LapSpy_map_roof.lap("map_roof:1421")
		triangle(surface, a, b, c)

static func facing_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3) -> void:
	LapSpy_map_roof.lap("map_roof:1424")
	facing_triangle(surface, a, b, c, toward)
	LapSpy_map_roof.lap("map_roof:1425")
	facing_triangle(surface, a, c, d, toward)

func build_plain_roof(cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, ridge_x: bool, look: Dictionary) -> void:
	LapSpy_map_roof.lap("map_roof:1429")
	var slopes := SurfaceTool.new()
	LapSpy_map_roof.lap("map_roof:1430")
	slopes.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_map_roof.lap("map_roof:1431")
	var gables := SurfaceTool.new()
	LapSpy_map_roof.lap("map_roof:1432")
	gables.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_map_roof.lap("map_roof:1433")
	var any_gable: bool = false
	LapSpy_map_roof.lap("map_roof:1434")
	for cell: Vector3i in cells:
		LapSpy_map_roof.lap("map_roof:1435")
		var origin: Vector3 = offset(cell - anchor)
		LapSpy_map_roof.lap("map_roof:1436")
		any_gable = add_cell(slopes, gables, origin, cell, present, ridge_x,
			eaves.get(cell, [true, true, true, true])) or any_gable
	LapSpy_map_roof.lap("map_roof:1438")
	add_surface(slopes, Palette.both(covering_material(look, null)), "Slopes")
	LapSpy_map_roof.lap("map_roof:1439")
	if any_gable:
		LapSpy_map_roof.lap("map_roof:1440")
		add_surface(gables, Palette.both(Palette.shade(null, look.get("gable", Color(0.58, 0.53, 0.45)) as Color, 1.0, 0.0,
			Palette.DETAIL_NONE)), "Gables")
	LapSpy_map_roof.lap("map_roof:1442")
	add_chimney(cells, anchor, ridge_x, eaves)

func build_cloth_roof(cells: Array, present: Dictionary[Vector3i, bool], anchor: Vector3i, ridge_x: bool,
		look: Dictionary) -> void:
	LapSpy_map_roof.lap("map_roof:1446")
	var slopes := SurfaceTool.new()
	LapSpy_map_roof.lap("map_roof:1447")
	var gables := SurfaceTool.new()
	LapSpy_map_roof.lap("map_roof:1448")
	for surface: SurfaceTool in [slopes, gables]:
		LapSpy_map_roof.lap("map_roof:1449")
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_map_roof.lap("map_roof:1450")
	var along_step := Vector3i(1, 0, 0) if ridge_x else Vector3i(0, 1, 0)
	LapSpy_map_roof.lap("map_roof:1451")
	var any_gable: bool = false
	LapSpy_map_roof.lap("map_roof:1452")
	for cell: Vector3i in cells:
		LapSpy_map_roof.lap("map_roof:1453")
		var ends: Array[float] = []
		LapSpy_map_roof.lap("map_roof:1454")
		for end: float in [-1.0, 1.0]:
			LapSpy_map_roof.lap("map_roof:1455")
			if not present.has(cell + along_step * int(end)):
				LapSpy_map_roof.lap("map_roof:1456")
				ends.append(end)
		LapSpy_map_roof.lap("map_roof:1457")
		any_gable = any_gable or not ends.is_empty()
		LapSpy_map_roof.lap("map_roof:1458")
		WallPieces.build_cloth_lid(slopes, gables, cloth_look, offset(cell - anchor) + Vector3.UP * base, cell, ridge_x,
			rise, ends)
	LapSpy_map_roof.lap("map_roof:1460")
	var cloth: ShaderMaterial = Palette.both(WallPieces.material(cloth_look,
		look.get("tint", Palette.COUNTRY) as Color, float(look.get("saturation", 1.0))))
	LapSpy_map_roof.lap("map_roof:1462")
	add_surface(slopes, cloth, "Slopes")
	LapSpy_map_roof.lap("map_roof:1463")
	if any_gable:
		LapSpy_map_roof.lap("map_roof:1464")
		add_surface(gables, cloth, "Gables")

const DOME_SHARE: float = 0.8
const DOME_RISE: float = 0.55
const DRUM_OVER: float = 0.6
const DOME_SIDES: int = 32
const DOME_RINGS: int = 8

func add_domes(covered: Array, anchor: Vector3i, look: Dictionary) -> void:
	LapSpy_map_roof.lap("map_roof:1473")
	var domes: Array = TypedRead.arr_of(roof_facts.get("domes", []))
	LapSpy_map_roof.lap("map_roof:1474")
	if domes.is_empty():
		LapSpy_map_roof.lap("map_roof:1475")
		return
	LapSpy_map_roof.lap("map_roof:1476")
	var drum := SurfaceTool.new()
	LapSpy_map_roof.lap("map_roof:1477")
	drum.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_map_roof.lap("map_roof:1478")
	var cap := SurfaceTool.new()
	LapSpy_map_roof.lap("map_roof:1479")
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_map_roof.lap("map_roof:1480")
	var any: bool = false
	LapSpy_map_roof.lap("map_roof:1481")
	for i: int in range(mini(rooms.size(), cells.size())):
		LapSpy_map_roof.lap("map_roof:1482")
		if not rooms[i] in domes or not cells[i] in covered:
			LapSpy_map_roof.lap("map_roof:1483")
			continue
		LapSpy_map_roof.lap("map_roof:1484")
		var rect: Rect2 = room_rect(rooms[i], cells[i])
		LapSpy_map_roof.lap("map_roof:1485")
		var middle: Vector3 = offset(cells[i] - anchor) + Vector3((rect.get_center().x - cells[i].x) * Grid.SIZE, 0.0,
			-(rect.get_center().y - cells[i].y) * Grid.SIZE)
		LapSpy_map_roof.lap("map_roof:1487")
		add_dome(drum, cap, middle, minf(rect.size.x, rect.size.y) * Grid.SIZE * 0.5 * DOME_SHARE, base, base + rise + DRUM_OVER)
		LapSpy_map_roof.lap("map_roof:1488")
		any = true
	LapSpy_map_roof.lap("map_roof:1489")
	if not any:
		LapSpy_map_roof.lap("map_roof:1490")
		return
	LapSpy_map_roof.lap("map_roof:1491")
	var stone: Color = look.get("gable", Color(0.58, 0.53, 0.45))
	LapSpy_map_roof.lap("map_roof:1492")
	add_surface(drum, Palette.both(Palette.shade(null, stone, 1.0, 0.0, Palette.DETAIL_NONE)), "DomeDrum")
	LapSpy_map_roof.lap("map_roof:1493")
	add_surface(cap, Palette.both(Palette.shade(null, stone.darkened(0.12), 1.0, 0.0, Palette.DETAIL_NONE)), "Dome")

func room_rect(room: String, cell: Vector3i) -> Rect2:
	LapSpy_map_roof.lap("map_roof:1496")
	if map_catalogue == null or map_catalogue.layout == null or not map_catalogue.room_table.has(room):
		LapSpy_map_roof.lap("map_roof:1497")
		return RectIndex.cell_rect(cell)
	LapSpy_map_roof.lap("map_roof:1498")
	var rect: Rect2 = RectIndex.authored_rect(map_catalogue.layout, room) if framed else map_catalogue.layout.rect_of(room)
	LapSpy_map_roof.lap("map_roof:1499")
	return rect if rect.has_area() else RectIndex.cell_rect(cell)

static func add_dome(drum: SurfaceTool, cap: SurfaceTool, middle: Vector3, radius: float, foot: float, spring: float) -> void:
	LapSpy_map_roof.lap("map_roof:1502")
	var height: float = radius * DOME_RISE
	LapSpy_map_roof.lap("map_roof:1503")
	for k: int in range(DOME_SIDES):
		LapSpy_map_roof.lap("map_roof:1504")
		var a: float = TAU * k / DOME_SIDES
		LapSpy_map_roof.lap("map_roof:1505")
		var b: float = TAU * (k + 1) / DOME_SIDES
		LapSpy_map_roof.lap("map_roof:1506")
		var out_a := Vector3(cos(a), 0.0, sin(a))
		LapSpy_map_roof.lap("map_roof:1507")
		var out_b := Vector3(cos(b), 0.0, sin(b))
		LapSpy_map_roof.lap("map_roof:1508")
		var low_a: Vector3 = middle + out_a * radius + Vector3.UP * foot
		LapSpy_map_roof.lap("map_roof:1509")
		var low_b: Vector3 = middle + out_b * radius + Vector3.UP * foot
		LapSpy_map_roof.lap("map_roof:1510")
		var high_a: Vector3 = middle + out_a * radius + Vector3.UP * spring
		LapSpy_map_roof.lap("map_roof:1511")
		var high_b: Vector3 = middle + out_b * radius + Vector3.UP * spring
		LapSpy_map_roof.lap("map_roof:1512")
		facing_quad(drum, low_a, low_b, high_b, high_a, (out_a + out_b) * 0.5)
		LapSpy_map_roof.lap("map_roof:1513")
		for ring: int in range(DOME_RINGS):
			LapSpy_map_roof.lap("map_roof:1514")
			var t0: float = PI * 0.5 * ring / DOME_RINGS
			LapSpy_map_roof.lap("map_roof:1515")
			var t1: float = PI * 0.5 * (ring + 1) / DOME_RINGS
			LapSpy_map_roof.lap("map_roof:1516")
			var p00: Vector3 = middle + out_a * radius * cos(t0) + Vector3.UP * (spring + height * sin(t0))
			LapSpy_map_roof.lap("map_roof:1517")
			var p01: Vector3 = middle + out_b * radius * cos(t0) + Vector3.UP * (spring + height * sin(t0))
			LapSpy_map_roof.lap("map_roof:1518")
			var p11: Vector3 = middle + out_b * radius * cos(t1) + Vector3.UP * (spring + height * sin(t1))
			LapSpy_map_roof.lap("map_roof:1519")
			var p10: Vector3 = middle + out_a * radius * cos(t1) + Vector3.UP * (spring + height * sin(t1))
			LapSpy_map_roof.lap("map_roof:1520")
			var centre: Vector3 = middle + Vector3.UP * spring
			LapSpy_map_roof.lap("map_roof:1521")
			var corners: Array[Vector3] = [p00, p11, p01]
			LapSpy_map_roof.lap("map_roof:1522")
			if ring < DOME_RINGS - 1:
				LapSpy_map_roof.lap("map_roof:1523")
				corners.append_array([p00, p10, p11])
			LapSpy_map_roof.lap("map_roof:1524")
			if (p11 - p00).cross(p01 - p00).dot(p00 - centre) < 0.0:
				LapSpy_map_roof.lap("map_roof:1525")
				corners.reverse()
			LapSpy_map_roof.lap("map_roof:1526")
			for corner: Vector3 in corners:
				LapSpy_map_roof.lap("map_roof:1527")
				var from: Vector3 = corner - centre
				LapSpy_map_roof.lap("map_roof:1528")
				cap.set_normal(Vector3(from.x / (radius * radius), from.y / (height * height), from.z / (radius * radius)).normalized())
				LapSpy_map_roof.lap("map_roof:1529")
				cap.add_vertex(corner)

static func offset(step: Vector3i) -> Vector3:
	LapSpy_map_roof.lap("map_roof:1532")
	return Vector3(step.x * Grid.SIZE, step.z * Grid.LEVEL_HEIGHT, -step.y * Grid.SIZE)

func add_cell(slopes: SurfaceTool, gables: SurfaceTool, origin: Vector3, cell: Vector3i,
		present: Dictionary[Vector3i, bool], ridge_x: bool, reach: Array = [true, true, true, true]) -> bool:
	LapSpy_map_roof.lap("map_roof:1536")
	var half: float = Grid.SIZE / 2.0
	LapSpy_map_roof.lap("map_roof:1537")
	var along := Vector3.RIGHT if ridge_x else Vector3.FORWARD
	LapSpy_map_roof.lap("map_roof:1538")
	var across := Vector3.FORWARD if ridge_x else Vector3.RIGHT
	LapSpy_map_roof.lap("map_roof:1539")
	var along_step := Vector3i(1, 0, 0) if ridge_x else Vector3i(0, 1, 0)
	LapSpy_map_roof.lap("map_roof:1540")
	var across_step := Vector3i(0, 1, 0) if ridge_x else Vector3i(1, 0, 0)
	LapSpy_map_roof.lap("map_roof:1541")
	var ridge: Vector3 = origin + Vector3.UP * (base + rise)
	LapSpy_map_roof.lap("map_roof:1542")
	var gabled: bool = false
	LapSpy_map_roof.lap("map_roof:1543")
	for side: float in [-1.0, 1.0]:
		LapSpy_map_roof.lap("map_roof:1544")
		var joined: bool = present.has(cell + across_step * int(side))
		LapSpy_map_roof.lap("map_roof:1545")
		var index: int = (3 if side < 0.0 else 1) if ridge_x else (0 if side < 0.0 else 2)
		LapSpy_map_roof.lap("map_roof:1546")
		var overhang: bool = not joined and bool(reach[index])
		LapSpy_map_roof.lap("map_roof:1547")
		var eave: Vector3 = origin + across * side * (half + (EAVE if overhang else 0.0)) + Vector3.UP * base
		LapSpy_map_roof.lap("map_roof:1548")
		var a: Vector3 = eave - along * half
		LapSpy_map_roof.lap("map_roof:1549")
		var b: Vector3 = eave + along * half
		LapSpy_map_roof.lap("map_roof:1550")
		var c: Vector3 = ridge + along * half
		LapSpy_map_roof.lap("map_roof:1551")
		var d: Vector3 = ridge - along * half
		LapSpy_map_roof.lap("map_roof:1552")
		if (b - a).cross(c - a).dot(Vector3.UP + across * side) > 0.0:
			LapSpy_map_roof.lap("map_roof:1553")
			quad(slopes, a, b, c, d)
		else:
			LapSpy_map_roof.lap("map_roof:1555")
			quad(slopes, b, a, d, c)
	LapSpy_map_roof.lap("map_roof:1556")
	for end: float in [-1.0, 1.0]:
		LapSpy_map_roof.lap("map_roof:1557")
		if present.has(cell + along_step * int(end)):
			LapSpy_map_roof.lap("map_roof:1558")
			continue
		LapSpy_map_roof.lap("map_roof:1559")
		gabled = true
		LapSpy_map_roof.lap("map_roof:1560")
		var face: Vector3 = origin + along * end * half
		LapSpy_map_roof.lap("map_roof:1561")
		var left: Vector3 = face - across * half + Vector3.UP * base
		LapSpy_map_roof.lap("map_roof:1562")
		var right: Vector3 = face + across * half + Vector3.UP * base
		LapSpy_map_roof.lap("map_roof:1563")
		var peak: Vector3 = face + Vector3.UP * (base + rise)
		LapSpy_map_roof.lap("map_roof:1564")
		if (right - left).cross(peak - left).dot(along * end) > 0.0:
			LapSpy_map_roof.lap("map_roof:1565")
			triangle(gables, left, right, peak)
		else:
			LapSpy_map_roof.lap("map_roof:1567")
			triangle(gables, right, left, peak)
	LapSpy_map_roof.lap("map_roof:1568")
	return gabled

static func fascia_material(look: Dictionary) -> StandardMaterial3D:
	LapSpy_map_roof.lap("map_roof:1571")
	return MaterialLibrary.standard((look.get("gable", Color(0.5, 0.45, 0.38)) as Color) * 0.5, 0.95, MaterialLibrary.CULL_OFF)

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_map_roof.lap("map_roof:1574")
	var surface := SurfaceTool.new()
	LapSpy_map_roof.lap("map_roof:1575")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_map_roof.lap("map_roof:1576")
	quad(surface, Vector3.ZERO, Vector3.RIGHT, Vector3(1.0, 1.0, 0.0), Vector3.UP)
	LapSpy_map_roof.lap("map_roof:1577")
	var board: ArrayMesh = GpuReadback.made(surface)
	LapSpy_map_roof.lap("map_roof:1578")
	var drawn: Array[Dictionary] = []
	LapSpy_map_roof.lap("map_roof:1579")
	var solid: Material = fascia_material({})
	LapSpy_map_roof.lap("map_roof:1580")
	for look: Material in [solid, PieceSurfaces.translucent_copy(solid)]:
		LapSpy_map_roof.lap("map_roof:1581")
		var view := MeshInstance3D.new()
		LapSpy_map_roof.lap("map_roof:1582")
		view.mesh = board
		LapSpy_map_roof.lap("map_roof:1583")
		view.material_override = look
		LapSpy_map_roof.lap("map_roof:1584")
		drawn.append({"piece": view})
	LapSpy_map_roof.lap("map_roof:1585")
	return drawn

static func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	LapSpy_map_roof.lap("map_roof:1588")
	triangle(surface, a, b, c)
	LapSpy_map_roof.lap("map_roof:1589")
	triangle(surface, a, c, d)

static func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	LapSpy_map_roof.lap("map_roof:1592")
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	LapSpy_map_roof.lap("map_roof:1593")
	for point: Vector3 in [a, b, c]:
		LapSpy_map_roof.lap("map_roof:1594")
		surface.set_normal(normal)
		LapSpy_map_roof.lap("map_roof:1595")
		surface.add_vertex(point)

func add_surface(surface: SurfaceTool, material: Material, label: String) -> void:
	LapSpy_map_roof.lap("map_roof:1598")
	var mesh: ArrayMesh = GpuReadback.made(surface)
	LapSpy_map_roof.lap("map_roof:1599")
	if mesh == null or mesh.get_surface_count() == 0:
		LapSpy_map_roof.lap("map_roof:1600")
		return
	LapSpy_map_roof.lap("map_roof:1601")
	add_mesh(mesh, material, label)

func label_of(piece: Node) -> String:
	LapSpy_map_roof.lap("map_roof:1604")
	var at: int = pieces.find(piece)
	LapSpy_map_roof.lap("map_roof:1605")
	return labels[at] if at >= 0 and at < labels.size() else str(piece.name)

func add_mesh(mesh: Mesh, material: Material, label: String) -> void:
	LapSpy_map_roof.lap("map_roof:1608")
	var view := MeshInstance3D.new()
	LapSpy_map_roof.lap("map_roof:1609")
	view.name = label
	LapSpy_map_roof.lap("map_roof:1610")
	view.mesh = mesh
	LapSpy_map_roof.lap("map_roof:1611")
	view.material_override = material
	LapSpy_map_roof.lap("map_roof:1612")
	view.set_meta("opaque_material", material)
	LapSpy_map_roof.lap("map_roof:1613")
	DrawReach.none(view)
	LapSpy_map_roof.lap("map_roof:1614")
	add_child(view)
	LapSpy_map_roof.lap("map_roof:1615")
	pieces.append(view)
	LapSpy_map_roof.lap("map_roof:1616")
	labels.append(label)
	LapSpy_map_roof.lap("map_roof:1617")
	if faded:
		LapSpy_map_roof.lap("map_roof:1618")
		fade_piece(view, true)

var stands_walls: bool = false
var walls_room: bool = false
var walled_rooms: Array[String] = []
var bodied: Array[String] = []
var annex_stands: bool = false

func walls_stand() -> bool:
	LapSpy_map_roof.lap("map_roof:1627")
	return stands_walls or annex_stands

func draws_walls() -> bool:
	LapSpy_map_roof.lap("map_roof:1630")
	return walls_room if stands_walls else visible and not taken_inside

func draws_walls_of(id: String) -> bool:
	LapSpy_map_roof.lap("map_roof:1633")
	if bodied.is_empty():
		LapSpy_map_roof.lap("map_roof:1634")
		return draws_walls()
	LapSpy_map_roof.lap("map_roof:1635")
	if bodied.has(id):
		LapSpy_map_roof.lap("map_roof:1636")
		return walled_rooms.has(id)
	LapSpy_map_roof.lap("map_roof:1637")
	return walls_room or (visible and not taken_inside)

func take_off(inside: bool) -> void:
	LapSpy_map_roof.lap("map_roof:1640")
	if walls_stand():
		LapSpy_map_roof.lap("map_roof:1641")
		visible = true
		LapSpy_map_roof.lap("map_roof:1642")
		taken_inside = inside
		LapSpy_map_roof.lap("map_roof:1643")
		show_windows()
		LapSpy_map_roof.lap("map_roof:1644")
		for piece: MeshInstance3D in pieces:
			LapSpy_map_roof.lap("map_roof:1645")
			piece.visible = not inside or piece.has_meta(STANDS_WALL)
		LapSpy_map_roof.lap("map_roof:1646")
		return
	LapSpy_map_roof.lap("map_roof:1647")
	if keeps_inside or turf_front.is_empty():
		LapSpy_map_roof.lap("map_roof:1648")
		visible = keeps_inside or not inside
		LapSpy_map_roof.lap("map_roof:1649")
		taken_inside = false
		LapSpy_map_roof.lap("map_roof:1650")
		return
	LapSpy_map_roof.lap("map_roof:1651")
	visible = true
	LapSpy_map_roof.lap("map_roof:1652")
	taken_inside = inside
	LapSpy_map_roof.lap("map_roof:1653")
	show_windows()
	LapSpy_map_roof.lap("map_roof:1654")
	for piece: MeshInstance3D in pieces:
		LapSpy_map_roof.lap("map_roof:1655")
		piece.visible = not inside or label_of(piece) in FRONT_PARTS

func front_blocks(eye: Vector3, focus: Vector3) -> bool:
	LapSpy_map_roof.lap("map_roof:1658")
	if keeps_inside or turf_front.is_empty():
		LapSpy_map_roof.lap("map_roof:1659")
		return keeps_inside and SightCone.Model.covers_figure(pieces, eye, focus)
	LapSpy_map_roof.lap("map_roof:1660")
	var at: Vector3 = global_transform * _front_at
	LapSpy_map_roof.lap("map_roof:1661")
	var out: Vector3 = (global_transform.basis * _front_out).normalized()
	LapSpy_map_roof.lap("map_roof:1662")
	return (eye - at).dot(out) > 0.0 and (focus - at).dot(out) < 0.0

func both_faces(material: Material) -> Material:
	LapSpy_map_roof.lap("map_roof:1665")
	var shaded := material as ShaderMaterial
	LapSpy_map_roof.lap("map_roof:1666")
	return Palette.both(shaded) if keeps_inside and Palette.opens(shaded) else material

func seen_through(material: Material, plate_top: float) -> Material:
	LapSpy_map_roof.lap("map_roof:1669")
	var plain := material as BaseMaterial3D
	LapSpy_map_roof.lap("map_roof:1670")
	if plain != null and plain.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and plain.albedo_color.a <= PieceSurfaces.PLAIN_FADE_OPACITY:
		LapSpy_map_roof.lap("map_roof:1671")
		return material
	LapSpy_map_roof.lap("map_roof:1672")
	var shaded := material as ShaderMaterial
	LapSpy_map_roof.lap("map_roof:1673")
	return Palette.opened(shaded, plate_top) if keeps_inside and Palette.opens(shaded) else PieceSurfaces.translucent_copy(material)

var _worn_top: float = SightCone.NO_PLATE

func plate_top() -> float:
	LapSpy_map_roof.lap("map_roof:1678")
	if is_inside_tree():
		LapSpy_map_roof.lap("map_roof:1679")
		for piece: MeshInstance3D in pieces:
			LapSpy_map_roof.lap("map_roof:1680")
			if piece.has_meta(MODEL_FOOT):
				LapSpy_map_roof.lap("map_roof:1681")
				var foot: float = piece.get_meta(MODEL_FOOT)
				LapSpy_map_roof.lap("map_roof:1682")
				return SightCone.plate_step((global_transform * Vector3(0.0, foot + SightCone.PLATE, 0.0)).y)
	LapSpy_map_roof.lap("map_roof:1683")
	return SightCone.NO_PLATE

func set_faded(value: bool) -> void:
	LapSpy_map_roof.lap("map_roof:1686")
	var top: float = plate_top() if value else SightCone.NO_PLATE
	LapSpy_map_roof.lap("map_roof:1687")
	if value == faded and top == _worn_top:
		LapSpy_map_roof.lap("map_roof:1688")
		return
	LapSpy_map_roof.lap("map_roof:1689")
	faded = value
	LapSpy_map_roof.lap("map_roof:1690")
	_worn_top = top
	LapSpy_map_roof.lap("map_roof:1691")
	show_windows()
	LapSpy_map_roof.lap("map_roof:1692")
	for piece: MeshInstance3D in pieces:
		LapSpy_map_roof.lap("map_roof:1693")
		fade_piece(piece, value)
		LapSpy_map_roof.lap("map_roof:1694")
		for part: Node in piece.get_children():
			LapSpy_map_roof.lap("map_roof:1695")
			var stack := part as MeshInstance3D
			LapSpy_map_roof.lap("map_roof:1696")
			if stack != null and stack.has_meta("opaque_material"):
				LapSpy_map_roof.lap("map_roof:1697")
				fade_piece(stack, value)

func fade_piece(piece: MeshInstance3D, on: bool) -> void:
	LapSpy_map_roof.lap("map_roof:1700")
	PieceSurfaces.fade(piece, PieceSurfaces.IN_WAY, on, look_in_way, top_of(piece))

func top_of(piece: GeometryInstance3D) -> float:
	LapSpy_map_roof.lap("map_roof:1703")
	return _worn_top if piece.has_meta(MODEL_FOOT) else SightCone.NO_PLATE

func look_in_way(material: Material, piece: GeometryInstance3D) -> Material:
	LapSpy_map_roof.lap("map_roof:1706")
	var shaded := material as ShaderMaterial
	LapSpy_map_roof.lap("map_roof:1707")
	if shaded != null and shaded.shader == HouseScans.RELIEF_SHADER:
		LapSpy_map_roof.lap("map_roof:1708")
		return Palette.with_values(shaded, {&"house_cutaway": true})
	LapSpy_map_roof.lap("map_roof:1709")
	return seen_through(material, top_of(piece))

func blocks(from: Vector3, to: Vector3) -> bool:
	LapSpy_map_roof.lap("map_roof:1712")
	if pieces.is_empty():
		LapSpy_map_roof.lap("map_roof:1713")
		return false
	LapSpy_map_roof.lap("map_roof:1714")
	var scale: float = clampf(global_transform.basis.x.length(), 0.001, 1.0)
	LapSpy_map_roof.lap("map_roof:1715")
	return SightCone.covers_box(from, to, SightCone.radius(scale, false), global_transform * extent)
