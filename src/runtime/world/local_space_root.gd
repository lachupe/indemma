class_name LocalSpaceRoot
extends Node3D


var space: StringName = &""
var record: Dictionary = {}
var entry: Dictionary = {}
var catalogue: MapCatalogue
var window: WindowSurface
var overlay: MapOverlay
var buildings: BuildingIndex
var display: String = ""
var wanted: Array[String] = []
var outsides: Array[String] = []
var levels := Vector2i.ZERO
var body_room: String = ""
var roofs: Dictionary[String, MapRoof] = {}
var masses: Array[Node3D] = []
var natural: bool = false
var icon: PortalIcon
var ground: Node3D
var cap: MeshInstance3D
var cap_faded: bool = false
var _cap_clear_at: int = 0
const CAP_HOLD_MS: int = 600
const CAP_MARGIN: float = 1.5
const STAIR_WAYS: Array[String] = ["stairs", "winding", "slope"]
const STAIRWELL_ICONS: Array[String] = ["stair", "shaft"]
const STAIRWELL_ROOM: float = 1.3
const STAIRWELL_LEAST: float = 3.0


static func stairwell_model(record: Dictionary, way_kind: String) -> String:
	var icon: String = str(record.get("icon", ""))
	if icon in STAIRWELL_ICONS and (way_kind.is_empty() or str(record.get("icon_by", "")) == "hand"):
		return icon
	return "stair" if way_kind in STAIR_WAYS else "shaft"

static func vertical_of(way: Dictionary) -> String:
	var direction: String = str(way.get("dir", ""))
	return direction if direction in MapLayout.VERTICAL else ""

static func stairwell_model_of(map: MapCatalogue, record: Dictionary) -> String:
	var front: Dictionary = map.layout.front_way(StringName(str(record.get("id", ""))))
	var way: String = vertical_of(front)
	var room: String = str(front.get("room", ""))
	if way.is_empty() or not map.room_table.has(room):
		return str(record.get("icon", ""))
	return "cave" if not BankMouth.way_of(map, StringName(str(record.get("id", ""))), record, front).is_empty() else stairwell_model(record, str(BakedRooms.exit_record(map, room, way, "way").get("kind", "")))

static func way_leads_in(map: MapCatalogue, record: Dictionary) -> bool:
	var id: StringName = StringName(str(record.get("id", "")))
	var front: Dictionary = map.layout.front_way(id)
	var way: String = vertical_of(front)
	var room: String = str(front.get("room", ""))
	if way.is_empty() or not map.room_table.has(room):
		return true
	for target: String in map.room_table.leads(room, way):
		var holder: StringName = map.layout.space_of(target)
		while holder != MapLayout.WORLD and not str(holder).is_empty():
			if holder == id:
				return true
			holder = StringName(str(map.layout.space(holder).get("parent", MapLayout.WORLD)))
	return false

static func shell_plan(map: MapCatalogue, id: StringName) -> String:
	var record: Dictionary = map.layout.space(id)
	var path := TypedRead.text(record, "model")
	return path if shelled(record, TypedRead.text(record, "display")) and HouseKitCrown.is_shell(path) else ""

static func model_files(map: MapCatalogue, id: StringName) -> PackedStringArray:
	var files := PackedStringArray()
	var record: Dictionary = map.layout.space(id)
	if record.is_empty():
		return files
	var shown: String = str(record.get("display", "portal"))
	if shown == "miniature":
		if shelled(record, shown):
			var shell_path: String = str(record["model"])
			if not HouseKitCrown.is_shell(shell_path) and shell_path.begins_with("res://") and ResourceLoader.exists(shell_path):
				files.append(shell_path)
		return files
	var way: Dictionary = map.layout.front_way(id)
	var front: Dictionary = BuildingFront.of(map, way)
	var wanted: Array[String] = [PortalIcon.named_model(record), str(record.get("stairwell_model", "")),
		NatureKit.path_of(str(front.get("model", ""))),
		NatureKit.path_of(BuildingFront.entrance_of(map, EntranceModels.way_of(map, record, way)))]
	for path: String in wanted:
		if path.begins_with("res://") and not path in files and ResourceLoader.exists(path):
			files.append(path)
	return files

func outside_room() -> String:
	return str(entry.get("room", ""))

func configure(map: MapCatalogue, visuals: MapOverlay, id: StringName, index: BuildingIndex, origin: Vector3i,
		outer: StringName = MapLayout.WORLD) -> void:
	catalogue = map
	overlay = visuals
	space = id
	buildings = index
	record = map.layout.space(id)
	entry = map.layout.front_way(id)
	display = str(record.get("display", "portal"))
	name = "Space_" + str(id).replace(":", "_")
	set_meta("space", str(id))
	set_meta("origin", str(record.get("origin", "")))
	var parent: StringName = record.get("parent", MapLayout.WORLD)
	var to_window := Transform3D(Basis.IDENTITY, -RectIndex.units(origin))
	var to_parent: Transform3D = to_window * RectIndex.frame_in(map.layout, parent, outer)
	var way: String = vertical_of(entry)
	if not way.is_empty():
		display = "portal"
		var place: Dictionary = RoomAnchors.resolve(map, visuals, outside_room(), [way]).get("exit:" + way, {})
		var room: Transform3D = RectIndex.room_transform(map.layout, outside_room(), outer, origin)
		var unsized: Basis = RectIndex.size_basis(map.layout, outside_room()).inverse()
		transform = Transform3D(room.basis * unsized * Basis(Vector3.UP, WayShape.exit_turn(way, place)),
			room * WayShape.point(place)) if not place.is_empty() else to_parent * RectIndex.footprint_transform(map.layout, id)
		var shown: Dictionary = record.duplicate()
		shown["stairwell"] = {"way": way, "size": WayShape.size_of(place), "hole": WayShape.hole(place),
			"kind": str(place.get("way", "")), "material": str(place.get("way_material", "")),
			WayMouth.OPEN_AIR: WayMouth.open_air(map, outside_room(), way, place)}
		(shown["stairwell"] as Dictionary).merge(WayMouth.tree_of(map, outside_room(), way), true)
		shown["icon"] = SpaceSchema.LEGEND_DOOR if SpaceSchema.door_only(record) else stairwell_model(record, str(place.get("way", "")))
		shown.erase("model")
		var head: String = "" if SpaceSchema.door_only(record) else str(record.get("stairwell_model", ""))
		if not head.is_empty():
			var well: Vector2 = shown["stairwell"]["size"]
			shown["model"] = head
			shown["front_fit"] = SpaceSchema.spot_fit(Vector2.ZERO, Vector2(maxf(well.x, STAIRWELL_LEAST), maxf(well.y, STAIRWELL_LEAST)) * STAIRWELL_ROOM, 0.0)
		if not way_leads_in(map, record):
			return
		if RoomExits.in_piece(map, outside_room(), way):
			return
		if map.layout.water_down(outside_room(), way):
			return
		var bank: Dictionary = BankMouth.way_of(map, id, record, entry)
		if bank.is_empty(): stand_model(shown, origin)
		else: configure_portal(map, visuals, bank, index, origin, outer)
		return
	if display == "miniature":
		transform = to_parent * map.layout.frame_transform(id)
		levels = Vector2i.ONE * int(record.get("front_level", 0))
		wanted = SpaceRead.members_at(map.layout, id, levels.x)
		want_drawn()
		natural = NaturalSpace.of(map, record, record.get("members", wanted))
		var delving: bool = RectIndex.delving(record)
		if not natural and not delving:
			build_masses()
		if not covered_by_plan(outer):
			build_shell()
		PalisadeRing.stand(self, map, id)
		if (natural or delving or under_rock()) and shell == null and not cap_refused():
			build_cap()
	else:
		transform = to_parent * RectIndex.footprint_transform(map.layout, id)
		if SpaceSchema.legend_house(record):
			var home := LegendHouse.build(self, map, visuals, record)
			if home is MapRoof:
				roofs[(home as MapRoof).anchor_id] = home as MapRoof
			return
		if str(record.get("outside", "")) == "none" or GemStand.fronts(map.layout, id) or BuildingFront.side_drawn(self):
			return
		if str(record.get("icon", "")) == "ship":
			add_icon(record)
			icon.position.y = ship_seat(map, id)
			return
		stand_model(CaveMouth.front_shown(map, record), origin, true)
		PalisadeRing.stand(self, map, id)
		return
	build_ground()
	ModelFooting.seat(self, origin, look())

func stand_model(shown: Dictionary, origin: Vector3i, ground_too: bool = false) -> void:
	if BuildingFront.in_course(self):
		if BuildingFront.stand_front(self, BuildingFront.course_shown(shown), origin, ground_too):
			BuildingFront.mark_structure(self)
		return
	if not BuildingFront.stand_front(self, shown, origin, ground_too):
		add_icon(shown)
		ModelFooting.at_side(self, origin, not shown.has("stairwell"))
		if ground_too:
			build_ground()
		ModelFooting.seat(self, origin, look()); ModelFooting.knob_on_land(self, origin)
		if icon != null and not icon.earthen:
			var way: Dictionary = EntranceModels.way_of(catalogue, record, entry)
			HouseDoor.adopt(catalogue, icon, str(way.get("room", entry.get("room", ""))), str(way.get("dir", entry.get("dir", ""))), icon.drop_piece)
	ModelFooting.submerge(self, origin)
	BuildingFront.mark_structure(self)

func add_icon(shown: Dictionary) -> void:
	icon = PortalIcon.new()
	add_child(icon)
	icon.build(BuildingFront.with_entrance(catalogue, shown, EntranceModels.way_of(catalogue, record, entry)), look())

func free_door_as_hut(origin: Vector3i) -> void:
	if icon == null or icon.kind != "door" or str(record.get("kind", "")) == "barrow" or str(record.get("model", "")) != "" \
			or not ModelFooting.applies(self) or ModelFooting.face_behind(self, origin):
		return
	var shown: Dictionary = record.duplicate()
	shown["icon"] = "hut"
	shown["model"] = EntranceModels.BUILT
	remove_child(icon)
	icon.free()
	icon = PortalIcon.new()
	add_child(icon)
	icon.build(shown, look())

static func ship_seat(map: MapCatalogue, id: StringName) -> float:
	var layout: MapLayout = map.layout
	var record: Dictionary = layout.space(id)
	if ShipModel.is_wreck(record):
		return 0.0
	var parent: StringName = record.get("parent", MapLayout.WORLD)
	var front_room: String = str(layout.front_way(id).get("room", ""))
	var footing: float = RectIndex.footprint_transform(layout, id).origin.y
	var sea: float = NAN
	if parent != MapLayout.WORLD and not front_room.is_empty():
		sea = SeaRead.sea_level(layout, parent, RectIndex.authored_cell(layout, front_room).z)
	if is_nan(sea) and not front_room.is_empty():
		sea = RectIndex.room_transform(layout, front_room, parent, Vector3i.ZERO).origin.y - GroundKinds.SEA_DROP
	return sea - footing if not is_nan(sea) else 0.0

const SIDE_DOOR_SPOT: float = 5.5
const SEATED_ON_FLOOR: Array[String] = ["cave", "gate", "door"]
const SEATED_LOWEST: float = 0.5
const SIZED_FRONT: float = 0.3

static func side_door_stand(map: MapCatalogue, _visuals: MapOverlay, way: Dictionary) -> Dictionary:
	if way.is_empty():
		return {}
	var room: String = way["room"]
	var side: int = MapLayout.HORIZONTAL.find(str(way["dir"]))
	var inside: bool = way["inside"]
	var normal: Vector3i = Grid.OFFSETS[side]
	var reach: float = Grid.SIZE if not inside else Grid.SIZE * 0.5 - SIDE_DOOR_SPOT * 0.5
	if way.has("sized"):
		var stretch: Basis = RectIndex.size_basis(map.layout, room)
		var along: float = maxf(absf(stretch.x.x) if normal.x != 0 else absf(stretch.z.z), 0.05)
		reach = Grid.SIZE * 0.5 + float(way["sized"]) * (0.5 - float(way.get("sized_front", SIZED_FRONT))) / along
	var at := Vector2(normal.x, normal.y) * reach
	var facing: float = MapLayout.BEARINGS[(side + 2) % 4]
	var front: Dictionary = way["hand_front"] if way.get("hand_front") is Dictionary else {}
	if front.has("along"):
		var half: float = Grid.SIZE * 0.5 - SIDE_DOOR_SPOT * 0.5
		at += Vector2(absf(normal.y), absf(normal.x)) * clampf(float(front["along"]), -half, half)
	if way.get("hand_at") is Vector2:
		at = ((way["hand_at"] as Vector2) - map.layout.centre_of(room)) * Grid.SIZE
	if way.has("hand_facing"):
		facing = float(way["hand_facing"])
	return {"at": at, "facing": facing, "inside": inside, "hand": way.has("sized") or way.get("hand_at") is Vector2 or way.has("hand_facing") or front.has("along")}

static func side_door_front(map: MapCatalogue, visuals: MapOverlay, room: String, side: int, clear: float) -> Vector3:
	var way: Dictionary = map.layout.side_portal(room, side)
	var stands: Dictionary = side_door_stand(map, visuals, way)
	var at: Vector2 = stands["at"]
	var bearing: float = deg_to_rad(float(stands["facing"]))
	var depth: float = float(way["sized"]) if way.has("sized") else SIDE_DOOR_SPOT
	var front: Vector2 = at + Vector2(sin(bearing), cos(bearing)) * (depth * 0.5 + clear)
	var half: float = Grid.SIZE * 0.5 - 0.5
	return Vector3(clampf(front.x, -half, half), 0.0, -clampf(front.y, -half, half))

func configure_portal(map: MapCatalogue, visuals: MapOverlay, way: Dictionary, index: BuildingIndex,
		origin: Vector3i, outer: StringName = MapLayout.WORLD) -> void:
	catalogue = map
	overlay = visuals
	buildings = index
	entry = way
	var layout: MapLayout = map.layout
	var room: String = outside_room()
	var side: int = MapLayout.HORIZONTAL.find(str(way["dir"]))
	space = StringName(way["space"])
	display = "portal"
	name = "SideDoor_%s_%s_%d" % [str(space).replace(":", "_"), room, side]
	set_meta("space", str(space))
	set_meta("side_door", room)
	set_meta("sized_door", way.has("sized"))
	var member: String = way["to"]
	var inside: bool = way["inside"]
	var stands: Dictionary = side_door_stand(map, visuals, way)
	var at: Vector2 = stands["at"]
	var facing: float = stands["facing"]
	var shown: Dictionary = layout.space(space).duplicate()
	shown.merge({"inside": inside, "footprint_by": "hand" if bool(stands.get("hand", false)) else "side"}, true)
	shown["front_fit"] = SpaceSchema.spot_fit(at, Vector2.ONE * (float(way["sized"]) if way.has("sized") else Grid.SIZE if not inside else SIDE_DOOR_SPOT), facing)
	var piece: String = GemStand.way_piece(layout, BakedEdges.portal_on(map, room, str(way["dir"]), str(space)), str(space), room)
	if piece == GemStand.FRONTED or WayRecords.side_hangs_own_gate(map, room, str(way["dir"])): return
	shown["icon"] = "cave" if piece in CaveMouth.SET_IN_PIECES or way.has(BankMouth.SILL) else "hut"
	shown["smial_rooms"] = [member]
	if piece == PortalIcon.WAYMARK:
		shown["icon"] = PortalIcon.WAYMARK
		shown.erase("smial_rooms")
		shown.erase("kind")
		shown["model"] = EntranceModels.BUILT
	elif piece == "path":
		shown["icon"] = "path"
		shown.erase("smial_rooms")
		shown.erase("kind")
		shown["model"] = EntranceModels.BUILT
	elif piece == "gate":
		shown["icon"] = "gate"
		shown["kind"] = "keep"
		shown.erase("model")
	else:
		shown["model"] = EntranceModels.BUILT
	var hand_outside: bool = str(way["by"]) == "hand"
	if hand_outside:
		shown["icon"] = str(way["icon"])
		shown.erase("smial_rooms")
		if not str(way["model"]).is_empty():
			shown["model"] = str(way["model"])
	var height: float = 0.0
	if way.has("sized"):
		height = -float(way.get("sink", 0.0))
	elif not inside and layout.has_land() and outer == MapLayout.WORLD:
		height = layout.ground.at_cell(way["cell"]) - layout.ground.room_floor(room)
		if hand_outside:
			height = maxf(height, 0.0)
		elif str(shown.get("icon", "")) in SEATED_ON_FLOOR:
			height = maxf(height, -SEATED_LOWEST)
			if height > SEATED_LOWEST:
				height = 0.0
	elif inside:
		var indoor: bool = BakedRooms.indoor(map, room)
		var relief: PackedFloat32Array = map.layout.ground.relief(room)
		height = ModelFooting.on_bank(layout, room, way, at, facing, GroundHeight.room_drawn_at(relief, PackedFloat32Array() if indoor else map.layout.ground.edge(room), Vector2(at.x, -at.y)), outer)
	var placement := Transform3D(Basis(Vector3.UP, -deg_to_rad(facing)), Vector3(at.x, height, -at.y))
	shown["placement"] = placement
	record = shown
	var in_room: Transform3D = RectIndex.room_transform(layout, room, outer, origin)
	transform = Transform3D(in_room.basis * RectIndex.size_basis(layout, room).inverse() * placement.basis, in_room * placement.origin)
	stand_model(shown, origin)

func architecture_of(current: String) -> bool:
	return not current.is_empty() and has_meta("side_door") and str(get_meta("side_door")) == current \
		and bool(get_meta("sized_door", false))

func under_rock() -> bool:
	var rock: int = 0
	for id: String in wanted:
		if BakedRooms.sky(catalogue, id) == BakedRooms.UNDERGROUND:
			rock += 1
	return rock * 2 > wanted.size()


func cap_refused() -> bool:
	if natural or SpaceRead.house_model(catalogue.layout, StringName(str(record.get("id", "")))):
		return not natural
	return in_town() and not words_say_rock()

func in_town() -> bool:
	var layout: MapLayout = catalogue.layout
	var outside: String = outside_room()
	if catalogue.room_table.has(outside) and layout.terrain_of(outside) in SettleRead.SETTLED_TERRAIN:
		return true
	var holder: StringName = StringName(str(record.get("parent", MapLayout.WORLD)))
	while holder != MapLayout.WORLD and not str(holder).is_empty():
		var outer: Dictionary = layout.space(holder)
		if str(outer.get("icon", "")) in SettleRead.SETTLED_ICONS or str(outer.get("kind", "")) in SettleRead.SETTLED_ICONS:
			return true
		holder = StringName(str(outer.get("parent", MapLayout.WORLD)))
	if catalogue.room_table.has(outside) and layout.frame_of(outside) == MapLayout.WORLD:
		return layout.ground.settled(outside)
	return false

func words_say_rock() -> bool:
	var name_rule := WordLists.rx("local_space_root.ROCK_NAME")
	var text_rule := WordLists.rx("local_space_root.ROCK_TEXT")
	for id: Variant in record.get("members", wanted):
		var room: String = str(id)
		if not catalogue.room_table.has(room):
			continue
		if name_rule.search(catalogue.room_table.name_of(room).to_lower()) != null \
				or text_rule.search(catalogue.field(room, "description", "").to_lower()) != null:
			return true
	return false

const STONE_WORDS: Dictionary = {
	"\\b(?:limestone|chalk|chalky|white rock|white stone|pale rock|pale stone|marble)\\b": Color(1.13, 1.11, 1.05),
	"\\b(?:sandstone|sandy|ochre|red rock|red stone|reddish|rust)\\b": Color(1.1, 0.97, 0.83),
	"\\b(?:granite)\\b": Color(1.04, 0.97, 0.96),
	"\\b(?:dark rock|dark stone|black rock|black stone|basalt|obsidian|blackened)\\b": Color(0.72, 0.72, 0.76),
	"\\b(?:grey rock|gray rock|grey stone|gray stone|slate|flint)\\b": Color(0.95, 0.98, 1.03),
	"\\b(?:moss|mossy|moss-covered|lichen)\\b": Color(0.93, 1.01, 0.9),
}
func rock_colour(tint: Color) -> Color:
	var layout: MapLayout = catalogue.layout
	var outside: String = outside_room()
	var country: String = layout.terrain_of(outside) if catalogue.room_table.has(outside) else "FIELD"
	var stone: String = country if country in ["MOUNTAINS", "HILLS"] else "CAVERN"
	var grey: Color = terrain_colour("MOUNTAINS")
	var own: Color = terrain_colour(stone)
	var mean: float = (grey.r + grey.g + grey.b) / 3.0
	var hue := Color(own.r / mean, own.g / mean, own.b / mean)
	var words: String = ""
	for id: Variant in record.get("members", wanted):
		if catalogue.room_table.has(str(id)):
			words += " %s %s" % [catalogue.room_table.name_of(str(id)), catalogue.field(str(id), "description", "")]
	words = RoomWords.normalize(words)
	for pattern: String in STONE_WORDS:
		if WordLists.compiled(pattern).search(words) != null:
			hue *= STONE_WORDS[pattern] as Color
			break
	var seed: int = absi(SpaceSchema.seed_of((catalogue.layout if catalogue != null else null), str(space)).hash())
	var value: float = 1.0 + 0.08 * ((seed % 1000) / 500.0 - 1.0)
	var warm: float = 0.03 * (((seed / 1000) % 1000) / 500.0 - 1.0)
	var colour: Color = tint * RockMass.ROCK_TONE * hue * value * Color(1.0 + warm, 1.0, 1.0 - warm)
	return Color(clampf(colour.r, 0.0, 1.0), clampf(colour.g, 0.0, 1.0), clampf(colour.b, 0.0, 1.0))

func terrain_colour(terrain: String) -> Color:
	var patch: Variant = overlay.terrains().get(terrain) if overlay != null else null
	if patch is Dictionary and (patch as Dictionary).has("ground_color"):
		return Color(str((patch as Dictionary)["ground_color"]))
	return Color(Vocab.ground_colour(terrain))

func build_cap() -> void:
	if wanted.is_empty() or not DiscoveryPolicy.of(catalogue).space_drawn(catalogue, space):
		return
	var layout: MapLayout = catalogue.layout
	var cells: Array[Vector2i] = []
	var mouths: Array[Dictionary] = []
	var doors: Array[Dictionary] = []
	for id: String in wanted:
		var cell: Vector3i = RectIndex.authored_cell(layout, id)
		var flat := Vector2i(cell.x, cell.y)
		for covered: Vector3i in RectIndex.authored_cells_under(layout, id):
			if not Vector2i(covered.x, covered.y) in cells:
				cells.append(Vector2i(covered.x, covered.y))
		for side: int in range(4):
			var edge: Dictionary = KnownExits.closure_on(catalogue, id, side)
			if bool(edge.get("mouth", false)):
				mouths.append({"cell": flat, "side": side})
			elif cap_door(id, side, edge):
				doors.append({"cell": flat, "side": side})
	if mouths.is_empty():
		mouths = doors
	var entrance: int = int(record.get("front_level", 0))
	var level: float = RectIndex.units(Vector3i(0, 0, entrance)).y
	var parent: StringName = record.get("parent", MapLayout.WORLD)
	var placed: Transform3D = layout.frame_transform(space)
	var even: bool = placed.basis.is_equal_approx(Basis.IDENTITY)
	var massif: Array[Vector2i] = []
	if even:
		massif = cap_massif(cells, mouths)
	elif natural:
		massif = natural_massif(cells, mouths)
	var inside: Array[Vector2i] = cells.duplicate()
	inside.append_array(massif)
	var base: float = cap_floor()
	var crowded: Array[Dictionary] = []
	var floors: Array[Vector2i] = []
	var ground: Dictionary[Vector2i, float] = {}
	var seen: Dictionary[Vector2i, bool] = {}
	for flat: Vector2i in inside:
		for dy: int in range(-2, 3):
			for dx: int in range(-2, 3):
				var near := Vector2i(flat.x + dx, flat.y + dy)
				if seen.has(near):
					continue
				seen[near] = true
				var there: Vector3i = cap_parent_cell(placed, near)
				var standing: String = "" if near in cells else cap_cell(parent, there)
				if standing == "" and even and parent == MapLayout.WORLD and layout.has_land() and not near in inside:
					var land: Color = LandRead.land_kind(layout, there)
					if land.a > 0.15 or land.b > 0.3:
						standing = "road"
				if standing != "" and absi(dx) <= 1 and absi(dy) <= 1 and not near in inside:
					floors.append(near)
				if even:
					ground[near] = cap_ground(parent, there, standing, near in cells) - base
		for side: int in range(4):
			var beyond: Vector2i = flat + RockMass.CELL_STEPS[side]
			if not beyond in inside and cap_cell(parent, cap_parent_cell(placed, beyond)) == "room":
				crowded.append({"cell": flat, "side": side})
	var entered_from: String = outside_room()
	var known: bool = catalogue.room_table.has(entered_from)
	var country: String = catalogue.field(entered_from, "terrain", "FIELD") if known else "FIELD"
	var turf: Color = Color(str((overlay.resolve(catalogue, entered_from) if known else {}).get("ground_color",
		Vocab.ground_colours().get(country, Vocab.ground_colour("FIELD")))))
	var outside: Dictionary = look()
	var shown: Dictionary = {"rock_colour": rock_colour(outside["tint"] as Color), "turf_colour": turf * Color(1.04, 1.06, 1.0),
		"tint": (outside["tint"] as Color) * Color(0.86, 0.85, 0.84), "saturation": outside["saturation"]}
	var words: String = "%s %s" % [catalogue.room_table.name_of(entered_from), catalogue.field(entered_from, "description", "")] if known else ""
	var land_at := Callable()
	if even and parent == MapLayout.WORLD and layout.has_land():
		var ground_of: GroundHeight = layout.ground
		land_at = func(x: float, z: float) -> float:
			var at: Vector3 = placed * Vector3(x, 0.0, z)
			return ground_of.land_at_point(at.x, at.z) - base
	cap = RockMass.build(cells, mouths, crowded, SpaceSchema.seed_of((catalogue.layout if catalogue != null else null), str(space)).hash(), "crag" if natural else RockMass.style_for(country, words), shown, massif, ground,
		floors, land_at)
	cap.position = Vector3(0.0, level, 0.0)
	cap.set_meta("cells", cells.size())
	cap.set_meta("massif", massif)
	cap.set_meta("floors", floors.size() + crowded.size())
	add_child(cap)

func cap_door(id: String, side: int, edge: Dictionary) -> bool:
	if not bool(edge.get("opening", false)) or not bool(edge.get("door", false)):
		return false
	var layout: MapLayout = catalogue.layout
	for target: Variant in catalogue.known_outgoing(id, BakedRooms.SIDES[side]):
		if catalogue.room_table.has(str(target)) and not SpaceRead.within(layout, layout.space_of(str(target)), space):
			return true
	return false

func cap_massif(cells: Array[Vector2i], mouths: Array[Dictionary]) -> Array[Vector2i]:
	var massif: Array[Vector2i] = []
	var layout: MapLayout = catalogue.layout
	if StringName(str(record.get("parent", MapLayout.WORLD))) != MapLayout.WORLD or not layout.has_land():
		return massif
	var placed: Transform3D = layout.frame_transform(space)
	var floor_height: float = cap_floor()
	var claims: Dictionary = SpaceRead.footprints(layout, MapLayout.WORLD)
	var ahead := func(cell: Vector2i) -> int:
		var most: int = -1 if not mouths.is_empty() else 0
		for mouth: Dictionary in mouths:
			var out: Vector2i = RockMass.CELL_STEPS[int(mouth["side"])]
			var off: Vector2i = cell - (mouth["cell"] as Vector2i)
			most = maxi(most, off.x * out.x + off.y * out.y)
		return most
	var land := func(cell: Vector2i) -> float:
		var there: Vector3i = cap_parent_cell(placed, cell)
		return layout.ground.at_cell(there) + there.z * Grid.LEVEL_HEIGHT
	var free := func(cell: Vector2i) -> bool:
		if cell in cells or cell in massif or int(ahead.call(cell)) > 0:
			return false
		var there: Vector3i = cap_parent_cell(placed, cell)
		if cap_cell(MapLayout.WORLD, there) != "":
			return false
		for step: Vector2i in RockMass.CELL_STEPS:
			var claim: Variant = claims.get(there + Vector3i(step.x, step.y, 0))
			if claim != null and StringName(str(claim)) != space and SpaceSchema.precedes(layout, str(claim), str(space)) \
					and str(layout.space(StringName(str(claim))).get("icon", "")) == "cave":
				return false
		var kind: Color = LandRead.land_kind(layout, there)
		return kind.a < 0.05 and kind.b < 0.25 and absf(float(land.call(cell)) - floor_height) <= RockMass.MASSIF_GROUND
	var behind: Array[Vector2i] = []
	var beside: Array[Vector2i] = []
	for cell: Vector2i in cells:
		for side: int in range(4):
			var beyond: Vector2i = cell + RockMass.CELL_STEPS[side]
			if beyond in behind or beyond in beside or not free.call(beyond):
				continue
			if int(ahead.call(beyond)) < 0:
				behind.append(beyond)
			else:
				beside.append(beyond)
	beside.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return float(land.call(a)) > float(land.call(b)))
	for cell: Vector2i in behind + beside:
		if massif.size() >= RockMass.MASSIF_CELLS or (cell in beside and massif.size() > behind.size()):
			break
		massif.append(cell)
	for cell: Vector2i in cells:
		for corner: Vector2i in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var across := Vector2i(cell.x + corner.x, cell.y + corner.y)
			if massif.size() < RockMass.MASSIF_CELLS and Vector2i(across.x, cell.y) in massif and Vector2i(cell.x, across.y) in massif \
					and free.call(across):
				massif.append(across)
	return massif

func natural_massif(cells: Array[Vector2i], mouths: Array[Dictionary]) -> Array[Vector2i]:
	var massif: Array[Vector2i] = []
	var behind: Array[Vector2i] = []
	var beside: Array[Vector2i] = []
	for cell: Vector2i in cells:
		for side: int in range(4):
			var beyond: Vector2i = cell + RockMass.CELL_STEPS[side]
			if beyond in cells or beyond in behind or beyond in beside:
				continue
			var most: int = -1 if not mouths.is_empty() else 0
			for mouth: Dictionary in mouths:
				var out: Vector2i = RockMass.CELL_STEPS[int(mouth["side"])]
				var off: Vector2i = beyond - (mouth["cell"] as Vector2i)
				most = maxi(most, off.x * out.x + off.y * out.y)
			if most > 0:
				continue
			if most < 0:
				behind.append(beyond)
			else:
				beside.append(beyond)
	for cell: Vector2i in behind + beside:
		if massif.size() >= RockMass.MASSIF_CELLS or (cell in beside and massif.size() > behind.size()):
			break
		massif.append(cell)
	return massif

func cap_parent_cell(placed: Transform3D, flat: Vector2i) -> Vector3i:
	var there: Vector3 = placed * RectIndex.units(Vector3i(flat.x, flat.y, int(record.get("front_level", 0))))
	var lifted: float = float(record.get("land", 0.0)) + float(record.get("relief", 0.0))
	return Vector3i(roundi(there.x / Grid.SIZE), roundi(-there.z / Grid.SIZE),
		roundi((there.y - lifted) / Grid.LEVEL_HEIGHT))

func cap_cell(parent: StringName, there: Vector3i) -> String:
	var layout: MapLayout = catalogue.layout
	for room: Variant in layout.rooms_at(parent, there):
		if not SpaceRead.within(layout, layout.space_of(str(room)), space):
			return "room"
	var claim: Variant = SpaceRead.footprints(layout, parent).get(there)
	if claim != null and StringName(str(claim)) != space:
		return "taken"
	if claim == null and not layout.cell_free(parent, there):
		return "taken"
	return ""

func cap_ground(parent: StringName, there: Vector3i, standing: String, own: bool) -> float:
	var layout: MapLayout = catalogue.layout
	var storey: float = there.z * Grid.LEVEL_HEIGHT
	if not own and standing == "room":
		for room: Variant in layout.rooms_at(parent, there):
			if not SpaceRead.within(layout, layout.space_of(str(room)), space):
				return storey + layout.ground.room_floor(str(room))
	if not own and parent == MapLayout.WORLD and layout.has_land():
		return storey + layout.ground.at_cell(there)
	return cap_floor()

func cap_floor() -> float:
	var level: float = RectIndex.units(Vector3i(0, 0, int(record.get("front_level", 0)))).y
	return (catalogue.layout.frame_transform(space) * Vector3(0.0, level, 0.0)).y

func look() -> Dictionary:
	var outside: String = outside_room()
	var colours: Array = Palette.for_room(overlay.resolve(catalogue, outside) if catalogue.room_table.has(outside) else {})
	return {"tint": colours[0], "saturation": float(colours[1])}

func drawn_scale() -> float:
	return float(record.get("scale", 1.0)) if display == "miniature" else 1.0

func window_scale() -> float:
	return transform.basis.get_scale().y if display == "miniature" else 1.0

func complete() -> bool:
	return true

static func unstretch_by(view: MapRoomView, stretch: Vector2, scale: float = 1.0) -> void:
	var relief: float = view.ground_facts.relief_scale
	var back: Basis = RectIndex.shape_back(stretch, scale, relief)
	if back == Basis.IDENTITY:
		return
	var things: Array[Node3D] = []
	var props := view.get_node_or_null("Props") as Node3D
	if props != null:
		for child: Node in props.get_children():
			if child is Node3D:
				things.append(child as Node3D)
	var mobs := view.get_node_or_null("Mobs") as Node3D
	if mobs != null:
		mobs.set_meta("back", back)
	for child: Node in view.get_children():
		var name: String = str(child.name)
		if name.begins_with("ExitWarning_") or name.begins_with("ExitManner_") or name.begins_with("ExitSign_"):
			var post := child.get_node_or_null(RoomExits.POST_NAME) as Node3D
			if post != null:
				things.append(post)
			var marks := child.get_node_or_null("Marks")
			if marks != null:
				for road: Node in marks.get_children():
					if road is Node3D and str(road.name).begins_with(RoomExits.SIGN_PREFIX):
						things.append(road as Node3D)
		if name in ["Frontage", "TownProps"]:
			for piece: Node in child.get_children():
				if piece is Node3D:
					things.append(piece as Node3D)
	for thing: Node3D in things:
		var carry := Basis.IDENTITY
		var walk: Node = thing.get_parent()
		while walk != null and walk != view:
			if walk is Node3D:
				carry = (walk as Node3D).basis * carry
			walk = walk.get_parent()
		thing.basis = carry.inverse() * (DeckShape.turned(thing, carry, back) if thing.get_parent() == props else back) * carry * thing.basis
	for child: Node in view.get_children():
		var patch := child as MultiMeshInstance3D
		if patch == null or patch.multimesh == null:
			continue
		var source: MultiMesh = patch.multimesh
		var plants := MultiMesh.new()
		plants.transform_format = source.transform_format
		plants.use_colors = source.use_colors
		plants.use_custom_data = source.use_custom_data
		plants.mesh = source.mesh
		plants.instance_count = source.instance_count
		for i: int in range(source.instance_count):
			var placed: Transform3D = source.get_instance_transform(i)
			plants.set_instance_transform(i, Transform3D(back * placed.basis, placed.origin))
			if source.use_colors:
				plants.set_instance_color(i, source.get_instance_color(i))
			if source.use_custom_data:
				plants.set_instance_custom_data(i, source.get_instance_custom_data(i))
		patch.multimesh = plants

func room_placement(id: String) -> Transform3D:
	return RectIndex.authored_placement(catalogue.layout, id)

func follow(current: String) -> void:
	if display != "miniature":
		return
	var layout: MapLayout = catalogue.layout
	var entrance: int = int(record.get("front_level", 0))
	var shown: Vector2i = StoreyRead.shown_storeys(layout, space, current) + Vector2i.ONE * entrance
	body_room = current if catalogue.room_table.has(current) and layout.space_of(current) == space else ""
	if shown == levels and _followed and not covers_changed():
		stand_over_body()
		return
	_followed = true
	levels = shown
	wanted.clear()
	for level: int in range(shown.x, shown.y + 1):
		wanted.append_array(SpaceRead.members_at(layout, space, level))
	want_drawn()
	lids_waiting.clear()
	for id: String in wanted + outsides:
		var key: String = lid_key(id)
		if not key.is_empty() and not lids_waiting.has(key):
			lids_waiting[key] = id
	for key: String in roofs.keys():
		if not lids_waiting.has(key):
			drop_lid(key)
	if window == null:
		settle_lids()
	else:
		clear_covered()
		stand_over_body()
	var entrance_drawn: bool = shown.x <= entrance and entrance <= shown.y
	for mass: Node3D in masses:
		mass.visible = entrance_drawn
	if ground != null:
		ground.visible = entrance_drawn

var drawn_signature: int = 0

var _followed: bool = false

var lid_covers: Dictionary[String, Array] = {}

var lid_boards: Dictionary[String, bool] = {}

func lids_seen() -> BuildingIndex.Seen:
	return window.lids_seen() if window != null else null

func boarded(key: String) -> bool:
	return roofs.has(key) and HouseKitCrown.boarded(catalogue, roofs[key].rooms)

func board_outdated(key: String) -> bool:
	return roofs.has(key) and lid_boards.has(key) and lid_boards[key] != boarded(key)

func covers_changed() -> bool:
	for key: String in lid_boards:
		if board_outdated(key):
			return true
	for key: String in lid_covers:
		if BuildingIndex.covers(buildings.building(key), catalogue.layout, lids_seen()) != lid_covers[key]:
			return true
	return false

func cellar_only() -> bool:
	return display == "miniature" and levels.y < int(record.get("front_level", 0))

func open_ground(nested: Dictionary, open: bool) -> void:
	if ground == null:
		return
	for piece: Node in ground.get_children():
		var part := piece as Node3D
		if part != null and covers(nested, ground.transform * part.position):
			part.visible = not open

static func covers(space_record: Dictionary, at: Vector3) -> bool:
	var centre: Vector3 = space_record.get("footprint_centre", Vector3.INF)
	var size: Vector2 = SpaceSchema.fit_units(space_record, Vector2.ZERO)
	var reach: float = maxf(size.x, size.y) * 0.5 + Grid.SIZE * 0.5
	return absf(at.x - centre.x) < reach and absf(at.z - centre.z) < reach \
		and absf(at.y - centre.y) < Grid.LEVEL_HEIGHT * 0.5

static func welcome(view: MapRoomView, scale: float) -> void:
	RoomExits.set_exit_labels_visible(view, true)
	view.build_mouth_lights(scale)
	if view.has_node("RoomLamp"):
		return
	view.miniature = false
	view.build_lamp()
	view.miniature = true
	var lamp: OmniLight3D = view.get_node_or_null("RoomLamp")
	if lamp != null:
		var stretched: Vector3 = view.transform.basis.get_scale()
		lamp.scale = Vector3(1.0 / maxf(stretched.x, 0.01), 1.0, 1.0 / maxf(stretched.z, 0.01))
		lamp.position.y *= scale
		lamp.omni_range *= scale

static func leave(view: MapRoomView) -> void:
	RoomExits.set_exit_labels_visible(view, false)
	for light: Node in view.get_children():
		if light.name == "RoomLamp" or str(light.name).begins_with("MouthLight"):
			view.remove_child(light)
			light.queue_free()

func build_masses() -> void:
	var level: int = int(record.get("front_level", 0))
	for cell: Vector3i in SpaceRead.holes(catalogue.layout, space):
		if cell.z != level or not DiscoveryPolicy.of(catalogue).hole_drawn(catalogue, space, cell):
			continue
		var mass: Node3D = VacatedMass.build(self, catalogue, overlay, buildings, space, cell, RectIndex.units(cell),
			"a room of %s stood in this cell and is drawn with a space nested in it" % space)
		masses.append(mass)

static func quiet_labels(view: MapRoomView, scale: float) -> void:
	for node: Node in view.find_children("*", "Label3D", true, false):
		var label := node as Label3D
		if label in view.exit_labels or label.has_meta(&"way_arrow"):
			continue
		if label.text == "DEATHTRAP":
			var stretched: Vector3 = view.transform.basis.get_scale()
			label.scale = Vector3(1.0 / maxf(stretched.x, 0.01), 1.0, 1.0 / maxf(stretched.z, 0.01))
		else:
			label.visible = false

var shell: PortalIcon = null
const UNDER_SHELL: String = "UnderShell"

static func shelled(space_record: Dictionary, shown_as: String) -> bool:
	var path: String = str(space_record.get("model", ""))
	return shown_as == "miniature" and not path.is_empty() and path != EntranceModels.BUILT

func want_drawn() -> void:
	var houses := BuildingIndex.standing(catalogue)
	outsides = wanted.filter(func(id: String) -> bool: return houses.has(id) and not catalogue.drawn(id))
	wanted = wanted.filter(func(id: String) -> bool: return catalogue.drawn(id))

func covered_by_plan(outer: StringName) -> bool:
	if (wanted.is_empty() and outsides.is_empty()) or natural:
		return false
	var fronts := BuildingIndex.resolved(catalogue, "fronts")
	for room: String in wanted + outsides:
		if fronts.get(room) != outer:
			return false
	return true

func build_shell() -> void:
	if not shelled(record, display):
		return
	var path: String = str(record.get("model", ""))
	var layout: MapLayout = catalogue.layout
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
	var quarter: bool = posmod(roundi(SpaceSchema.fit_facing(record) / 90.0), 2) == 1
	var made := PortalIcon.new()
	made.name = "Shell"
	made.space = space
	add_child(made)
	made.transform = layout.frame_transform(space).affine_inverse() * RectIndex.footprint_transform(layout, space)
	if HouseKitCrown.is_shell(path):
		if made.place_shell(path, window.shell_draft(space) if window != null else null, "Shell"):
			stand_shell(made)
		else:
			remove_child(made)
			made.free()
		return
	var deep: float = size.x if quarter else size.y
	var tallest: float = float(record.get("model_height", INF))
	var grown: float = float(record.get("model_scale", 1.0))
	if not made.place_model(path, (size.y if quarter else size.x) * grown, deep * grown, tallest, 0.0, false, "Shell"):
		remove_child(made)
		made.free()
		return
	HillDoor.bank_shell(made, path, (size.y if quarter else size.x) * grown, deep * grown, catalogue, outside_room(), float(look()["saturation"]))
	var shift := Vector3(0.0, 0.0, -deep * 0.5 - made.extent.position.z)
	made.position += made.transform.basis * shift
	var moved: Vector2 = record.get("model_shift", Vector2.ZERO)
	made.position += Vector3(moved.x, 0.0, moved.y)
	stand_shell(made)

func stand_shell(made: PortalIcon) -> void:
	made.set_meta("shell", true)
	made.refresh_extent()
	made.attach_inhabited_porch(str(record.get("icon", record.get("family", "house"))), record)
	shell = made

func under_shell_ground() -> Node3D:
	var made := ground.get_node_or_null(UNDER_SHELL) as Node3D
	if made == null:
		made = Node3D.new()
		made.name = UNDER_SHELL
		ground.add_child(made)
	return made

func apply_shell(current: String) -> void:
	if shell == null:
		return
	var inside: bool = under_shell(current)
	shell.visible = not inside
	var fill := ground.get_node_or_null(UNDER_SHELL) as Node3D if ground != null else null
	if fill != null:
		fill.visible = not inside
	if window == null:
		return
	for id: String in wanted:
		var view: MapRoomView = window.views.get(id)
		if view != null and view.is_inside_tree():
			view.visible = inside and window.details_shown

func hides(id: String, current: String) -> bool:
	return shell != null and id in wanted and not under_shell(current)

func under_shell(current: String) -> bool:
	if shell == null or current.is_empty() or not catalogue.room_table.has(current):
		return false
	return SpaceRead.within(catalogue.layout, catalogue.layout.space_of(current), space)

var lids_waiting: Dictionary[String, String] = {}

func lid_key(id: String) -> String:
	return "" if buildings == null or shell != null or natural else buildings.key_of(id)

func lacks_lid() -> bool:
	return lids_waiting.keys().any(func(key: String) -> bool: return not roofs.has(key))

func drop_lid(key: String) -> void:
	var old: MapRoof = roofs[key]
	remove_child(old)
	old.queue_free()
	roofs.erase(key)
	lid_covers.erase(key)
	lid_boards.erase(key)

func stand_lid(key: String, made: HouseDraft = null) -> void:
	var id: String = lids_waiting[key]
	lids_waiting.erase(key)
	if roofs.has(key):
		drop_lid(key)
	add_lid_for(id, made)

func take_over(old: LocalSpaceRoot) -> void:
	for key: String in old.roofs.keys():
		if lids_waiting.has(key) and not roofs.has(key):
			var lid: MapRoof = old.roofs[key]
			old.roofs.erase(key)
			lid.reparent(self, false)
			roofs[key] = lid
			if old.lid_covers.has(key):
				lid_covers[key] = old.lid_covers[key]
			if old.lid_boards.has(key):
				lid_boards[key] = old.lid_boards[key]

func settle_lids() -> void:
	for key: String in lids_waiting.keys():
		stand_lid(key)

func stand_over_body() -> void:
	if body_room.is_empty():
		return
	for key: String in lids_waiting.keys():
		if TypedRead.arr(buildings.building(key), "rooms").has(body_room):
			stand_lid(key)

func clear_covered() -> void:
	for key: String in lids_waiting.keys():
		if board_outdated(key) or (roofs.has(key) and buildings.building(key).has("over") and BuildingIndex.under_rooms(lid_cluster(key))):
			stand_lid(key)

func lid_cluster(key: String) -> Dictionary:
	return BuildingIndex.on_level(buildings.building(key), levels.y, levels.y, catalogue.layout, lids_seen())

func add_lid_for(id: String, made: HouseDraft = null) -> void:
	var key: String = lid_key(id)
	if key.is_empty():
		return
	if not roofs.has(key):
		var cluster: Dictionary = lid_cluster(key)
		if cluster.is_empty():
			return
		var roof := MapRoof.new()
		roof.draft = made
		roof.framed = true
		roof.map_catalogue = catalogue
		roof.map_overlay = overlay
		add_child(roof)
		roof.position = RectIndex.units(RectIndex.authored_cell(catalogue.layout, str(cluster["anchor"])))
		var colours: Array = Palette.for_room(overlay.resolve(catalogue, str(cluster["anchor"])))
		var wash: Color = (colours[0] as Color).lerp(Color.WHITE, 0.5)
		roof.build(cluster, {"tint": colours[0], "saturation": float(colours[1]),
			"roof": Color(0.63, 0.47, 0.33) * wash, "gable": Color(0.58, 0.53, 0.45) * wash})
		fit_lid(roof, cluster)
		roofs[key] = roof
		lid_boards[key] = boarded(key)
		if buildings.building(key).has("over"):
			lid_covers[key] = BuildingIndex.covers(buildings.building(key), catalogue.layout, lids_seen())
		if window != null:
			WindowRoofs.follow_turf_walls(window, roof, roof.holds(window.current))
	if window != null:
		roofs[key].fit(window.views, catalogue)

func fit_lid(roof: MapRoof, cluster: Dictionary) -> void:
	var anchor: String = str(cluster["anchor"])
	if window == null or not catalogue.layout.realised(anchor):
		return
	var frame: StringName = catalogue.layout.frame_of(anchor)
	var placed: Transform3D = LidPlacement.of_house(catalogue, cluster, frame, window.origin)
	placed.origin.y = RectIndex.room_transform(catalogue.layout, anchor, frame, window.origin).origin.y
	roof.transform = transform.affine_inverse() * placed

static func lays_footprint_ground(record: Dictionary, shown_as: String = "portal") -> bool:
	return shown_as == "miniature" or str(record.get("icon", "")) != "cave"

func ground_holes(placed: Transform3D) -> Array[Rect2]:
	var layout: MapLayout = catalogue.layout
	var holes: Array[Rect2] = []
	if display != "miniature":
		return holes
	for id: String in wanted + outsides:
		if layout.ground.entrance_lift(id) > ElevationRead.SAME:
			continue
		var size: Vector2 = RectIndex.authored_rect(layout, id).size
		var middle: Vector3 = room_placement(id).origin - Vector3.UP * layout.ground.entrance_lift(id)
		var reach := Vector3(size.x * Grid.SIZE * 0.5 - RoomFloor.GROUND_TUCK, 0.0, size.y * Grid.SIZE * 0.5 - RoomFloor.GROUND_TUCK)
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
			var at: Vector3 = placed * (middle + corner * reach)
			low = low.min(Vector2(at.x, at.z))
			high = high.max(Vector2(at.x, at.z))
		holes.append(Rect2(low, high - low))
	return holes

func build_ground() -> void:
	if not lays_footprint_ground(record, display) or bool(record.get("inside", true)) or outside_room().is_empty() or not DiscoveryPolicy.of(catalogue).space_drawn(catalogue, space) \
			or (StringName(record["parent"]) != MapLayout.WORLD and FrameLandFile.has(catalogue, StringName(record["parent"]))):
		return
	var layout: MapLayout = catalogue.layout
	var outside: String = outside_room()
	if display == "miniature" and FootRead.stands_on_land(layout, space):
		return
	if FootRead.cuts_land(layout, space) or str(record.get("footing", "")) == "draped":
		return
	var parent: StringName = record["parent"]
	var outside_cell: Vector3i = RectIndex.authored_cell(layout, outside)
	var fit: Dictionary = record["front_fit"]
	var centre: Vector2 = fit["at"]
	var half: Vector2 = (fit["size"] as Vector2) * 0.5
	ground = Node3D.new()
	ground.name = "Ground"
	add_child(ground)
	var placed: Transform3D = layout.frame_transform(space) if display == "miniature" else RectIndex.footprint_transform(layout, space)
	ground.transform = placed.affine_inverse()
	var terrain: String = FootRead.ground_terrain(catalogue, record, outside)
	var tint := Color(Vocab.ground_colour(terrain)) if FootRead.stated_ground(record) \
		else Color(str(overlay.resolve(catalogue, outside).get("ground_color", Vocab.ground_colour(terrain))))
	var holes := ground_holes(placed)
	var blend: bool = display != "miniature" and FootRead.blends_with_land(layout, space)
	var cells: Array[Vector3i] = []
	if record.has("cells"):
		cells.assign(record["cells"])
	else:
		for y: int in range(floori(centre.y - half.y + 0.5), ceili(centre.y + half.y - 0.5) + 1):
			for x: int in range(floori(centre.x - half.x + 0.5), ceili(centre.x + half.x - 0.5) + 1):
				cells.append(Vector3i(x, y, outside_cell.z))
	cells = FootRead.ground_cells(layout, space, cells)
	var roads: Dictionary = {} if display == "miniature" \
		else GroundTable.foot_roads(cells, FootRead.beside_rooms(layout, cells, parent), GroundTable.data_roads(catalogue))
	var level: float = float(record.get("land", 0.0)) + SurfaceRank.offset(SurfaceRank.Layer.FOOT_GROUND)
	var memo: Dictionary = {}
	var seated: bool = blend and seated_space(layout, space, memo)
	var land_owned: bool = parent == MapLayout.WORLD and FootRead.land_owns_foot(layout, space, cells)
	for cell: Vector3i in cells:
		if parent == MapLayout.WORLD and display != "miniature" and (land_owned or layout.ground.owns(Vector2i(cell.x, cell.y))):
			continue
		var widths := Vector4.ZERO
		var styles := Vector4.ZERO
		var painted: Color = roads.get(cell, Color(0, 0, 0, 0))
		for side: int in range(4):
			if painted[side] <= 0.0:
				continue
			widths[side] = painted[side]
			for room: String in layout.rooms_at(parent, cell + Grid.OFFSETS[side]):
				var road: Dictionary = BakedRooms.exit_record(catalogue, room, Grid.SIDES[(side + 2) % 4], "road")
				if not road.is_empty():
					styles[side] = float(RoadLines.STYLE_IDS[road["style"]])
		var middle: Vector3 = RectIndex.units(cell)
		var parts: Array[Rect2] = [Rect2(middle.x - Grid.SIZE * 0.5, middle.z - Grid.SIZE * 0.5, Grid.SIZE, Grid.SIZE)]
		var fills: Array[Rect2] = []
		for hole: Rect2 in holes:
			var left: Array[Rect2] = []
			for part: Rect2 in parts:
				left.append_array(RectCut.less(part, hole))
				var under: Rect2 = part.intersection(hole)
				if shell != null and under.has_area():
					fills.append(under)
			parts = left
		var sides := Vector4.ZERO
		var rim := PackedFloat32Array()
		var grounds := PackedColorArray()
		if blend:
			var baked: Dictionary = FootRead.rim(layout, space, cell)
			sides = baked.get("s", Vector4.ZERO)
			var targets: Array[PackedFloat32Array] = []
			var lower: Array[PackedFloat32Array] = []
			var joined: bool = false
			for side: int in range(4):
				targets.append(PackedFloat32Array())
				lower.append(PackedFloat32Array())
				if sides[side] > 0.5 or baked.is_empty():
					continue
				var across: Array = baked["o"][side]
				if int(across[0]) == GroundKinds.FOOT and StringName(str(across[1])) == space:
					continue
				if int(baked["j"][side]) != GroundKinds.GROUND:
					if int(across[0]) == GroundKinds.ROOM:
						for value: Variant in TypedRead.arr_of(baked["r"][side]):
							lower[side].append(float(value) - level)
						joined = true
					elif int(across[0]) == GroundKinds.FOOT:
						for k: int in range(RIM_STEPS + 1):
							lower[side].append(foot_level(layout, StringName(str(across[1])), cell, side, -8.0 + 16.0 * k / RIM_STEPS, memo) - level)
						joined = true
					continue
				for value: Variant in TypedRead.arr_of(baked["l"][side]):
					targets[side].append(float(value) - level)
				joined = true
			grounds = baked.get("g", PackedColorArray())
			if sides != Vector4.ZERO or joined or seated:
				rim = edge_heights(layout, cell, sides, targets, level, lower, seated)
		for part: Rect2 in parts + fills:
			if part.size.x < 0.02 or part.size.y < 0.02:
				continue
			var piece: MeshInstance3D = ground_piece(cell, tint, GroundKinds.TYPES.get(terrain, 0), widths, styles,
				Rect2(part.position - Vector2(middle.x, middle.z), part.size) if not holes.is_empty() else Rect2(), sides, rim, grounds)
			(piece.material_override as ShaderMaterial).set_shader_parameter("weathered", blend)
			piece.position.y += float(record.get("land", 0.0))
			(under_shell_ground() if part in fills else ground).add_child(piece)
	if seated and icon != null and not ModelFooting.applies(self):
		if str(record.get("stands", "")) == "room":
			build_foot(layout, placed)
		else:
			icon.position.y += seat_of(layout, placed, level)

const FOOT_OUTSET: float = 0.3
const FOOT_BATTER: float = 0.1
const FOOT_REACH: float = 1.2
const FOOT_SINK: float = 0.8
const FOOT_PIECE: String = "night_crag_foot"
const FOOT_SHELF := Rect2(0.265, 0.13, 0.621, 0.687)

func build_foot(layout: MapLayout, placed: Transform3D) -> void:
	var footprint: Vector2 = SpaceSchema.fit_units(record, Vector2.ZERO)
	var box: AABB = icon.transform * icon.extent
	var low := Vector2(maxf(box.position.x - FOOT_OUTSET, -footprint.x * 0.5), -footprint.y * 0.5)
	var high := Vector2(minf(box.end.x + FOOT_OUTSET, footprint.x * 0.5), minf(box.end.z + FOOT_OUTSET, footprint.y * 0.5))
	var lowest: float = 0.0
	for j: int in range(5):
		for i: int in range(5):
			var local := Vector3(lerpf(low.x - FOOT_REACH, high.x + FOOT_REACH, i / 4.0), 0.0, lerpf(low.y, high.y + FOOT_REACH, j / 4.0))
			var at: Vector3 = placed * local
			lowest = minf(lowest, GroundHeight.land_between(layout, Vector2(at.x / Grid.SIZE, -at.z / Grid.SIZE)) - SurfaceRank.LAND_UNDER - float(record.get("land", 0.0)))
	var depth: float = -lowest + FOOT_SINK
	var lean: float = minf(depth * FOOT_BATTER, FOOT_REACH)
	var top: float = box.position.y + SurfaceRank.offset(SurfaceRank.Layer.FOOT_GROUND)
	var upper: Array[Vector3] = [Vector3(low.x, top, low.y), Vector3(high.x, top, low.y), Vector3(high.x, top, high.y), Vector3(low.x, top, high.y)]
	var under: Array[Vector3] = [Vector3(low.x - lean, top - depth, low.y), Vector3(high.x + lean, top - depth, low.y),
		Vector3(high.x + lean, top - depth, high.y + lean), Vector3(low.x - lean, top - depth, high.y + lean)]
	var crag: Mesh = NatureMeshes.mesh(FOOT_PIECE)
	if crag != null:
		var shape: AABB = crag.get_aabb()
		var across: float = (high.x - low.x) / (FOOT_SHELF.size.x * shape.size.x)
		var along: float = (high.y - low.y) / (FOOT_SHELF.size.y * shape.size.z)
		var down: float = depth / shape.size.y
		var seat := Vector3(low.x - (shape.position.x + FOOT_SHELF.position.x * shape.size.x) * across, top - shape.end.y * down,
			low.y - (shape.position.z + FOOT_SHELF.position.y * shape.size.z) * along)
		var rock: ShaderMaterial = Palette.shade(crag.surface_get_material(0) as StandardMaterial3D, look()["tint"] as Color, float(look()["saturation"]))
		icon.add_piece(crag, icon.transform.affine_inverse() * Transform3D(Basis.from_scale(Vector3(across, down, along)), seat), rock, Placement.FOOT)
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for corner: Vector3 in [upper[0], upper[1], upper[2], upper[0], upper[2], upper[3]]:
		tool.add_vertex(corner)
	for side: int in range(4):
		var next: int = (side + 1) % 4
		for corner: Vector3 in [upper[side], under[side], under[next], upper[side], under[next], upper[next]]:
			tool.add_vertex(corner)
	tool.generate_normals()
	icon.add_piece(GpuReadback.made(tool), Transform3D(icon.transform.affine_inverse()), PortalIcon.plain_material((look()["tint"] as Color) * RockMass.ROCK_TONE), Placement.FOOT)

const SEAT_LIMIT: float = Grid.LEVEL_HEIGHT

static func seated_space(layout: MapLayout, space: StringName, memo: Dictionary = {}) -> bool:
	var key: String = "seated|" + str(space)
	if memo.has(key):
		return bool(memo[key])
	var record: Dictionary = layout.space(space)
	var seated: bool = false
	if FootRead.blends_with_land(layout, space):
		var level: float = float(record.get("land", 0.0)) + SurfaceRank.offset(SurfaceRank.Layer.FOOT_GROUND)
		var claimed: Dictionary = SpaceRead.footprints(layout, MapLayout.WORLD)
		for cell: Variant in claimed:
			if seated or StringName(str(claimed[cell])) != space:
				continue
			for j: int in range(5):
				for i: int in range(5):
					var land: float = GroundHeight.land_between(layout, Vector2((cell as Vector3i).x - 0.5 + i * 0.25, (cell as Vector3i).y - 0.5 + j * 0.25))
					seated = seated or absf(land - SurfaceRank.LAND_UNDER - level) > SEAT_LIMIT
	memo[key] = seated
	return seated

static func foot_level(layout: MapLayout, other: StringName, cell: Vector3i, side: int, along: float, memo: Dictionary) -> float:
	if seated_space(layout, other, memo):
		var normal := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
		var point: Vector2 = Vector2(cell.x, cell.y) + normal * 0.5 \
			+ (Vector2(along / Grid.SIZE, 0.0) if side % 2 == 1 else Vector2(0.0, -along / Grid.SIZE))
		return GroundHeight.land_between(layout, point) - SurfaceRank.LAND_UNDER
	return float(layout.space(other).get("land", 0.0)) + SurfaceRank.offset(SurfaceRank.Layer.FOOT_GROUND)

static func seat_of(layout: MapLayout, placed: Transform3D, level: float) -> float:
	var middle := Vector2(placed.origin.x / Grid.SIZE, -placed.origin.z / Grid.SIZE)
	return GroundHeight.land_between(layout, middle) - SurfaceRank.LAND_UNDER - level

const RIM_REACH: float = 7.6
const RIM_EASE: float = 6.0
const GROUND_EASE: float = 5.0
const RIM_STEPS: int = FootRead.RIM_STEPS

static func rim_heights(layout: MapLayout, cell: Vector3i, sides: Vector4, level: float) -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	heights.resize((RIM_STEPS + 1) * (RIM_STEPS + 1))
	for j: int in range(RIM_STEPS + 1):
		for i: int in range(RIM_STEPS + 1):
			var local := Vector2(-8.0 + 16.0 * i / RIM_STEPS, -8.0 + 16.0 * j / RIM_STEPS)
			var share: float = 1.0 - smoothstep(RIM_REACH, RIM_REACH + RIM_EASE, GroundKinds.from_land(sides, local))
			var land: float = GroundHeight.land_between(layout, Vector2(cell.x + local.x / Grid.SIZE, cell.y - local.y / Grid.SIZE))
			heights[j * (RIM_STEPS + 1) + i] = share * (land - SurfaceRank.LAND_UNDER - level)
	return heights

static func edge_heights(layout: MapLayout, cell: Vector3i, sides: Vector4, targets: Array[PackedFloat32Array], level: float,
		lower: Array[PackedFloat32Array] = [], seated: bool = false) -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	heights.resize((RIM_STEPS + 1) * (RIM_STEPS + 1))
	var reach: float = GROUND_EASE
	for j: int in range(RIM_STEPS + 1):
		for i: int in range(RIM_STEPS + 1):
			var local := Vector2(-8.0 + 16.0 * i / RIM_STEPS, -8.0 + 16.0 * j / RIM_STEPS)
			var height: float = 0.0
			if sides != Vector4.ZERO or seated:
				var share: float = 1.0 if seated else 1.0 - smoothstep(RIM_REACH, RIM_REACH + RIM_EASE, GroundKinds.from_land(sides, local))
				if share > 0.0:
					var land: float = GroundHeight.land_between(layout, Vector2(cell.x + local.x / Grid.SIZE, cell.y - local.y / Grid.SIZE))
					height += share * (land - SurfaceRank.LAND_UNDER - level)
			var own: float = height
			var pull: float = 0.0
			var pulled: float = 0.0
			var most: float = 0.0
			var from_side := Vector4(local.x + 8.0, local.y + 8.0, 8.0 - local.x, 8.0 - local.y)
			for side: int in range(4):
				var target: float = NAN
				if not targets[side].is_empty():
					target = targets[side][i if side % 2 == 1 else j]
				elif side < lower.size() and not lower[side].is_empty() and lower[side][i if side % 2 == 1 else j] < own:
					target = lower[side][i if side % 2 == 1 else j]
				if is_nan(target):
					continue
				var share: float = 1.0 - smoothstep(0.0, reach, from_side[side])
				if share <= 0.0:
					continue
				pull += share * target
				pulled += share
				most = maxf(most, share)
			heights[j * (RIM_STEPS + 1) + i] = own if pulled <= 0.0 else lerpf(own, pull / pulled, most)
	return heights

static func rim_mesh(heights: PackedFloat32Array) -> ArrayMesh:
	var plane := ShapeLibrary.make_plane(Vector2.ONE * Grid.SIZE, RIM_STEPS - 1)
	var arrays: Array = plane.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var step: float = Grid.SIZE / RIM_STEPS
	var height_at := func(i: int, j: int) -> float:
		return heights[clampi(j, 0, RIM_STEPS) * (RIM_STEPS + 1) + clampi(i, 0, RIM_STEPS)]
	for k: int in range(vertices.size()):
		var i: int = roundi((vertices[k].x + 8.0) / step)
		var j: int = roundi((vertices[k].z + 8.0) / step)
		vertices[k].y = height_at.call(i, j)
		var dx: float = (float(height_at.call(i + 1, j)) - float(height_at.call(i - 1, j))) / (2.0 * step)
		var dz: float = (float(height_at.call(i, j + 1)) - float(height_at.call(i, j - 1))) / (2.0 * step)
		normals[k] = Vector3(-dx, 1.0, -dz).normalized()
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func warm_drawn() -> Array[Dictionary]:
	var rim := PackedFloat32Array()
	rim.resize((RIM_STEPS + 1) * (RIM_STEPS + 1))
	return [{"piece": ground_piece(Vector3i.ZERO, Color.WHITE, 0, Vector4.ZERO, Vector4.ZERO)},
		{"piece": ground_piece(Vector3i.ZERO, Color.WHITE, 0, Vector4.ZERO, Vector4.ZERO, Rect2(), Vector4.ZERO, rim)}]

static func ground_piece(cell: Vector3i, tint: Color, terrain_type: int, widths: Vector4, styles: Vector4,
		part: Rect2 = Rect2(), sides: Vector4 = Vector4.ZERO, rim: PackedFloat32Array = PackedFloat32Array(),
		grounds: PackedColorArray = PackedColorArray()) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = MapTerrain.GROUND_SHADER
	material.set_shader_parameter("ground_color", tint)
	material.set_shader_parameter("map_origin", Vector2(cell.x, -cell.y) * Grid.SIZE)
	material.set_shader_parameter("terrain_type", terrain_type)
	material.set_shader_parameter("road_widths", widths)
	material.set_shader_parameter("edge_widths", widths)
	material.set_shader_parameter("road_styles", styles)
	var view := MeshInstance3D.new()
	if sides != Vector4.ZERO:
		material.set_shader_parameter("land_sides", sides)
		material.set_shader_parameter("land_round", GroundKinds.LAND_ROUND)
		material.set_shader_parameter("relief_in_uv2", true)
	if not grounds.is_empty():
		material.set_shader_parameter("cell_blend", true)
		material.set_shader_parameter("cell_grounds", grounds)
	if not rim.is_empty() and not part.has_area():
		material.set_shader_parameter("relief_in_uv2", true)
		view.mesh = rim_mesh(rim)
	else:
		var plane := ShapeLibrary.make_plane(Vector2.ONE * Grid.SIZE)
		if part.has_area():
			plane.size = part.size
			plane.center_offset = Vector3(part.get_center().x, 0.0, part.get_center().y)
		view.mesh = plane
	view.name = "FootprintGround"
	SightLand.mark(view)
	view.material_override = material
	DrawReach.none(view)
	view.position = RectIndex.units(cell) + Vector3(0.0, SurfaceRank.offset(SurfaceRank.Layer.FOOT_GROUND), 0.0)
	return view

func update_lids(camera: Camera3D, focus: Vector3, see_through: bool, current: String = "", over_rooms: Dictionary = {}) -> void:
	var eye: Vector3 = camera.get_camera_transform().origin
	for key: String in roofs:
		var roof: MapRoof = roofs[key]
		var over: bool = not over_rooms.is_empty() and roof.rooms.any(func(id: String) -> bool: return over_rooms.has(id))
		var inside: bool = roof.holds(current) or over
		roof.take_off(inside)
		WindowRoofs.follow_turf_walls(window, roof, inside)
		if window != null:
			WindowRoofs.follow_way_lids(window.views, roof, inside)
		if over:
			roof.set_faded(false)
		elif inside:
			roof.set_faded(see_through and roof.front_blocks(eye, focus))
		else:
			roof.set_faded(see_through and roof.blocks(eye, focus))
	if icon != null:
		icon.set_faded(over_rooms.has(outside_room()) or (see_through and not architecture_of(current) and icon.blocks(eye, focus)))
	if shell != null:
		var inside: bool = under_shell(current)
		shell.visible = not inside
		shell.set_faded(not inside and see_through and shell.blocks(eye, focus))
		apply_shell(current)
	if cap != null:
		cap.visible = body_room.is_empty()
		var box: AABB = cap.global_transform * (cap.get_meta("rooms_box", cap.mesh.get_aabb()) as AABB)
		var blocking: bool = see_through and (box.grow(CAP_MARGIN).has_point(eye)
			or box.grow(CAP_MARGIN).intersects_segment(eye, focus) != null)
		var now: int = Time.get_ticks_msec()
		if blocking:
			_cap_clear_at = now + CAP_HOLD_MS
		var fade: bool = blocking or (cap_faded and now < _cap_clear_at)
		if fade != cap_faded:
			cap_faded = fade
			var parts: Array[Node] = [cap]
			parts.append_array(cap.get_children())
			for part: Node in parts:
				var piece := part as MeshInstance3D
				if piece == null or not piece.has_meta("opaque_material"):
					continue
				var material: Material = piece.get_meta("opaque_material") as Material
				piece.material_override = Chamber.translucent_copy(material) if fade else material

func lamp_count() -> int:
	var count: int = 0
	for node: Node in find_children("*", "OmniLight3D", true, false):
		count += 1
	return count
