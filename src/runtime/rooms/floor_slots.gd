class_name FloorSlots
extends RefCounted
const LapSpy_floor_slots = preload("res://tools/lap_spy.gd")

const TABLE_PATH: String = "res://data/render/floor_tiles.json"
const SLOTS: int = 4
const WHERE_FLAG: int = 1
const SHADE_FLAG: int = 2
const GROUNDS_FLAG: int = 4
const LAND_SHARE_FLAG: int = 8
const LAND_SHARE_B_FLAG: int = 16
const WATER_TYPES: Array[int] = [4, 5, 6]
const RIVER_TYPES: Array[int] = [4, 6]
const UNDERWATER: int = 7
const BED_CLEAR_KIND: int = 8
const BED_STREAM_KIND: int = 10
const PAVING: int = 3
const STREET_FLOOR_KINDS: Array[int] = [0, 1, 3, 4, 5, 6, 9]
const BOARDED_FLOOR_KINDS: Array[int] = [1, 3]
const DWARVEN_TILES: int = 2
const DWARVEN_GRAND: int = 3
const CULTURE_PICTURE: int = 1
const FLOOR_MATERIALS: Dictionary[int, String] = {0: "paving", 1: "planks", 2: "earth", 3: "rushes", 4: "setts", 5: "flags", 6: "marble",
	7: "rock", 8: "sand", 9: "broken_flags", 10: "gravel"}
const EARTH_WEIGHTS: Vector3 = Vector3(1.0, 0.0, 0.0)
const GRAVEL_WEIGHTS: Vector3 = Vector3(0.0, 1.0, 0.0)
const PAVED_WEIGHTS: Vector3 = Vector3(0.0, 0.0, 1.0)
const FITTED: Array[StringName] = [&"terrain_type", &"floor_kind", &"culture_floor", &"ground_color", &"weathered", &"smooth_rock"]
const PASSED: Array[StringName] = [&"map_origin", &"room_scale", &"relief_in_uv2", &"has_frontage", &"wall_runs", &"wall_feet", &"entry_centres",
	&"entry_half_widths", &"street_widths", &"kept_sides", &"street_bend", &"wall_grime_sides", &"wall_grime", &"land_sides", &"cover", &"culture_floor_picture", &"culture_floor_tile",
	&"culture_floor_level", &"floor_grain_on", &"gs_albedo_map", &"gs_normal_map", &"earth_sample", &"gravel_sample", &"stone_sample",
	&"rock_sample", &"yard_sample", &"worn_lane"]
const BOUND: Array[StringName] = [&"floor_look", &"floor_slope", &"floor_stain", &"floor_where", &"floor_shade", &"where_uv", &"shade_uv",
	&"has_where", &"has_shade", &"where_roads", &"own_sloped", &"water_floor", &"cut_channel", &"culture_on", &"grass_floor", &"feet_layer", &"slot_tile", &"slot_more", &"slot_base", &"slot_tint", &"slot_wet"]
const FEET_STAIN: String = "stain_feet"
const FACTS_META: StringName = &"floor_facts"
const DEFAULT_GROUND: Color = Color(0.32, 0.40, 0.23)

const PICTURES: Dictionary[StringName, String] = {
	&"floor_look": "res://assets/floors/floor_albedo_height.webp",
	&"floor_slope": "res://assets/floors/floor_normals.webp",
	&"floor_stain": "res://assets/floors/floor_stain.webp",
}

static func table() -> Dictionary:
	LapSpy_floor_slots.lap("floor_slots:45")
	return TypedRead.dict_of(JsonFile.cached(TABLE_PATH))

static func arrays() -> Dictionary[StringName, Texture]:
	LapSpy_floor_slots.lap("floor_slots:48")
	var result: Dictionary[StringName, Texture] = {}
	LapSpy_floor_slots.lap("floor_slots:49")
	for key: StringName in PICTURES:
		LapSpy_floor_slots.lap("floor_slots:50")
		result[key] = MaterialLibrary.texture_layers(PICTURES[key])
	LapSpy_floor_slots.lap("floor_slots:51")
	return result

static func kind_material(kind: int, culture: int) -> String:
	LapSpy_floor_slots.lap("floor_slots:54")
	var named: Dictionary = TypedRead.dict(table(), "kinds")
	LapSpy_floor_slots.lap("floor_slots:55")
	var found: String = TypedRead.text(named, str(kind), "")
	LapSpy_floor_slots.lap("floor_slots:56")
	if found.is_empty():
		LapSpy_floor_slots.lap("floor_slots:57")
		push_error("FloorSlots: the table names no material for slot kind %d" % kind)
		LapSpy_floor_slots.lap("floor_slots:58")
		return "grass"
	LapSpy_floor_slots.lap("floor_slots:59")
	if found == "street_flags" and culture != 0:
		LapSpy_floor_slots.lap("floor_slots:60")
		return own_material(PAVING, 0, culture)
	LapSpy_floor_slots.lap("floor_slots:61")
	return found

static func is_street(terrain_type: int, floor_kind: int, culture_floor: int) -> bool:
	LapSpy_floor_slots.lap("floor_slots:64")
	return terrain_type == PAVING and (culture_floor != 0 or floor_kind in STREET_FLOOR_KINDS)

static func bed_material(terrain_type: int, floor_kind: int) -> String:
	LapSpy_floor_slots.lap("floor_slots:67")
	var beds: Dictionary = TypedRead.dict(table(), "beds")
	LapSpy_floor_slots.lap("floor_slots:68")
	if terrain_type in RIVER_TYPES:
		LapSpy_floor_slots.lap("floor_slots:69")
		var own: String = TypedRead.text(TypedRead.dict(beds, "floor_kinds"), str(floor_kind), "")
		LapSpy_floor_slots.lap("floor_slots:70")
		if not own.is_empty():
			LapSpy_floor_slots.lap("floor_slots:71")
			return own
	LapSpy_floor_slots.lap("floor_slots:72")
	var found: String = TypedRead.text(TypedRead.dict(beds, "terrain_types"), str(terrain_type), "")
	LapSpy_floor_slots.lap("floor_slots:73")
	if found.is_empty():
		LapSpy_floor_slots.lap("floor_slots:74")
		push_error("FloorSlots: the table names no bed for terrain type %d" % terrain_type)
		LapSpy_floor_slots.lap("floor_slots:75")
		return "river_bed"
	LapSpy_floor_slots.lap("floor_slots:76")
	return found

static func own_material(terrain_type: int, floor_kind: int, culture_floor: int) -> String:
	LapSpy_floor_slots.lap("floor_slots:79")
	if terrain_type in WATER_TYPES or terrain_type == UNDERWATER:
		LapSpy_floor_slots.lap("floor_slots:80")
		return bed_material(terrain_type, floor_kind)
	LapSpy_floor_slots.lap("floor_slots:81")
	if terrain_type != PAVING:
		LapSpy_floor_slots.lap("floor_slots:82")
		return kind_material(terrain_type, 0)
	LapSpy_floor_slots.lap("floor_slots:83")
	if culture_floor == DWARVEN_TILES:
		LapSpy_floor_slots.lap("floor_slots:84")
		return "dwarven_tiles"
	LapSpy_floor_slots.lap("floor_slots:85")
	if culture_floor == DWARVEN_GRAND:
		LapSpy_floor_slots.lap("floor_slots:86")
		return "dwarven_grand"
	LapSpy_floor_slots.lap("floor_slots:87")
	if culture_floor == CULTURE_PICTURE:
		LapSpy_floor_slots.lap("floor_slots:88")
		return "grass"
	LapSpy_floor_slots.lap("floor_slots:89")
	return FLOOR_MATERIALS.get(floor_kind, "paving")

static func own_weights(terrain_type: int, floor_kind: int, culture_floor: int) -> Vector3:
	LapSpy_floor_slots.lap("floor_slots:92")
	if terrain_type != PAVING or culture_floor != 0:
		LapSpy_floor_slots.lap("floor_slots:93")
		return Vector3.ZERO
	LapSpy_floor_slots.lap("floor_slots:94")
	if floor_kind == 2:
		LapSpy_floor_slots.lap("floor_slots:95")
		return EARTH_WEIGHTS
	LapSpy_floor_slots.lap("floor_slots:96")
	if floor_kind == 8 or floor_kind == 10:
		LapSpy_floor_slots.lap("floor_slots:97")
		return GRAVEL_WEIGHTS
	LapSpy_floor_slots.lap("floor_slots:98")
	return PAVED_WEIGHTS if floor_kind in [0, 4, 9] else Vector3.ZERO

static func road_material(style: int, terrain_type: int, floor_kind: int, culture_floor: int) -> String:
	LapSpy_floor_slots.lap("floor_slots:101")
	if style < 3:
		LapSpy_floor_slots.lap("floor_slots:102")
		return TypedRead.text(TypedRead.dict(table(), "road_styles"), str(style), "trail")
	LapSpy_floor_slots.lap("floor_slots:103")
	if is_street(terrain_type, floor_kind, culture_floor):
		LapSpy_floor_slots.lap("floor_slots:104")
		return own_material(terrain_type, floor_kind, culture_floor)
	LapSpy_floor_slots.lap("floor_slots:105")
	return "setts_road" if terrain_type == PAVING else "field"

static func road_weights(style: int, own: Vector3, street: bool) -> Vector3:
	LapSpy_floor_slots.lap("floor_slots:108")
	if style > 2:
		LapSpy_floor_slots.lap("floor_slots:109")
		return own if street else PAVED_WEIGHTS
	LapSpy_floor_slots.lap("floor_slots:110")
	return GRAVEL_WEIGHTS if style > 1 else EARTH_WEIGHTS

static func worn_row(name: String, weathered: bool, data: Dictionary) -> String:
	LapSpy_floor_slots.lap("floor_slots:113")
	return TypedRead.text(TypedRead.dict(data, "worn"), name, name) if weathered else name

static func is_worn(name: String, data: Dictionary) -> bool:
	LapSpy_floor_slots.lap("floor_slots:116")
	return name in TypedRead.dict(data, "worn").values()

static func ground_share(part: Dictionary, colour: Vector3) -> Vector3:
	LapSpy_floor_slots.lap("floor_slots:119")
	var share: Variant = part.get("ground", 0.0)
	LapSpy_floor_slots.lap("floor_slots:120")
	if share is Array:
		LapSpy_floor_slots.lap("floor_slots:121")
		return colour * _vector(share as Array)
	LapSpy_floor_slots.lap("floor_slots:122")
	return colour * TypedRead.num_of(share)

static func slot(name: String, ground: Color, weights: Vector3, hollow: float, data: Dictionary) -> Dictionary:
	LapSpy_floor_slots.lap("floor_slots:125")
	var line: Dictionary = TypedRead.dict(TypedRead.dict(data, "materials"), name)
	LapSpy_floor_slots.lap("floor_slots:126")
	var stain: float = float(TypedRead.int_of(line, "stain", -1))
	LapSpy_floor_slots.lap("floor_slots:127")
	if name in ["grass", "grass_worn"]:
		LapSpy_floor_slots.lap("floor_slots:128")
		ground = PlantColours.calmed(ground)
	LapSpy_floor_slots.lap("floor_slots:129")
	var colour := Vector3(ground.r, ground.g, ground.b)
	LapSpy_floor_slots.lap("floor_slots:130")
	var base: Dictionary = TypedRead.dict(line, "base")
	LapSpy_floor_slots.lap("floor_slots:131")
	var tint: Dictionary = TypedRead.dict(line, "tint")
	LapSpy_floor_slots.lap("floor_slots:132")
	var base_rgb: Vector3 = ground_share(base, colour) + _vector(TypedRead.arr(base, "colour"))
	LapSpy_floor_slots.lap("floor_slots:133")
	var tint_rgb: Vector3 = ground_share(tint, colour) + _vector(TypedRead.arr(tint, "colour"))
	LapSpy_floor_slots.lap("floor_slots:134")
	return {
		"tile": Vector4(float(TypedRead.int_of(line, "layer")), TypedRead.num(line, "scale", 1.0) / TypedRead.num(line, "period", 8.0),
			TypedRead.num(line, "march"), stain),
		"more": Vector4(float(TypedRead.int_of(line, "stain2", int(stain))), TypedRead.num(line, "rocky"), 1.0 if is_worn(name, data) else 0.0, 0.0),
		"base": Vector4(base_rgb.x, base_rgb.y, base_rgb.z, TypedRead.num(line, "level", 0.5)),
		"tint": Vector4(tint_rgb.x, tint_rgb.y, tint_rgb.z, TypedRead.num(line, "slope_scale", 1.0)),
		"wet": Vector4(weights.x, weights.y, weights.z, hollow),
	}

static func _vector(values: Array) -> Vector3:
	LapSpy_floor_slots.lap("floor_slots:144")
	return Vector3(TypedRead.num_of(values[0]), TypedRead.num_of(values[1]), TypedRead.num_of(values[2])) if values.size() >= 3 else Vector3.ZERO

static func slots_of(inputs: Dictionary, picture: FloorPicture) -> Array[Dictionary]:
	LapSpy_floor_slots.lap("floor_slots:147")
	var data_table: Dictionary = table()
	LapSpy_floor_slots.lap("floor_slots:148")
	var terrain: int = TypedRead.int_of(inputs, "terrain_type")
	LapSpy_floor_slots.lap("floor_slots:149")
	var kind: int = TypedRead.int_of(inputs, "floor_kind")
	LapSpy_floor_slots.lap("floor_slots:150")
	var culture: int = TypedRead.int_of(inputs, "culture_floor")
	LapSpy_floor_slots.lap("floor_slots:151")
	var ground: Color = inputs.get("ground_color", DEFAULT_GROUND) as Color
	LapSpy_floor_slots.lap("floor_slots:152")
	var stone: bool = terrain == PAVING
	LapSpy_floor_slots.lap("floor_slots:153")
	var own: Vector3 = own_weights(terrain, kind, culture)
	LapSpy_floor_slots.lap("floor_slots:154")
	var street: bool = is_street(terrain, kind, culture)
	LapSpy_floor_slots.lap("floor_slots:155")
	var weathered: bool = TypedRead.flag(inputs, "weathered")
	LapSpy_floor_slots.lap("floor_slots:156")
	var surface: String = own_material(terrain, kind, culture)
	LapSpy_floor_slots.lap("floor_slots:157")
	if stone and surface == "rock" and TypedRead.flag(inputs, FloorLook.SMOOTH_ROCK):
		LapSpy_floor_slots.lap("floor_slots:158")
		surface = FloorLook.SMOOTH_ROCK
	LapSpy_floor_slots.lap("floor_slots:159")
	var first: Dictionary = slot(worn_row(surface, weathered, data_table), ground, own, 1.0 if stone else 0.0, data_table)
	LapSpy_floor_slots.lap("floor_slots:160")
	var made: Array[Dictionary] = [first]
	LapSpy_floor_slots.lap("floor_slots:161")
	var grounds: bool = picture != null and (picture.flags & GROUNDS_FLAG) != 0
	LapSpy_floor_slots.lap("floor_slots:162")
	for index: int in range(1, SLOTS):
		LapSpy_floor_slots.lap("floor_slots:163")
		var told_kind: int = picture.kinds[index] if picture != null and index < picture.kinds.size() else -1
		LapSpy_floor_slots.lap("floor_slots:164")
		if told_kind < 0:
			LapSpy_floor_slots.lap("floor_slots:165")
			made.append(first)
			LapSpy_floor_slots.lap("floor_slots:166")
			continue
		LapSpy_floor_slots.lap("floor_slots:167")
		var colour: Color = picture.colours[index] if index < picture.colours.size() else ground
		LapSpy_floor_slots.lap("floor_slots:168")
		if index < 2 or grounds:
			LapSpy_floor_slots.lap("floor_slots:169")
			made.append(slot(worn_row(kind_material(told_kind, culture), weathered, data_table), colour, Vector3.ZERO, 0.0, data_table))
		elif told_kind > 2 and street and culture == 0 and kind in BOARDED_FLOOR_KINDS:
			LapSpy_floor_slots.lap("floor_slots:171")
			made.append(first)
		else:
			LapSpy_floor_slots.lap("floor_slots:173")
			made.append(slot(road_material(told_kind, terrain, kind, culture), colour, road_weights(told_kind, own, street),
				1.0 if stone or told_kind > 2 else 0.0, data_table))
	LapSpy_floor_slots.lap("floor_slots:175")
	return made

static func uniforms(slots: Array[Dictionary]) -> Dictionary:
	LapSpy_floor_slots.lap("floor_slots:178")
	var result: Dictionary = {}
	LapSpy_floor_slots.lap("floor_slots:179")
	for key: String in ["tile", "more", "base", "tint", "wet"]:
		LapSpy_floor_slots.lap("floor_slots:180")
		var column: Array[Vector4] = []
		LapSpy_floor_slots.lap("floor_slots:181")
		for each: Dictionary in slots:
			LapSpy_floor_slots.lap("floor_slots:182")
			column.append(each[key] as Vector4)
		LapSpy_floor_slots.lap("floor_slots:183")
		result["slot_" + key] = column
	LapSpy_floor_slots.lap("floor_slots:184")
	return result

static func picture_inputs(picture: FloorPicture) -> Dictionary:
	LapSpy_floor_slots.lap("floor_slots:187")
	var result: Dictionary = {"has_where": false, "has_shade": false, "where_roads": true, "floor_where": null, "floor_shade": null,
		"cut_channel": 3}
	LapSpy_floor_slots.lap("floor_slots:189")
	if picture == null:
		LapSpy_floor_slots.lap("floor_slots:190")
		return result
	LapSpy_floor_slots.lap("floor_slots:191")
	result["where_roads"] = (picture.flags & GROUNDS_FLAG) == 0
	LapSpy_floor_slots.lap("floor_slots:192")
	result["cut_channel"] = 2 if (picture.flags & LAND_SHARE_B_FLAG) != 0 else 3
	LapSpy_floor_slots.lap("floor_slots:193")
	if (picture.flags & WHERE_FLAG) != 0 and picture.where != null:
		LapSpy_floor_slots.lap("floor_slots:194")
		result["floor_where"] = picture.where
		LapSpy_floor_slots.lap("floor_slots:195")
		result["where_uv"] = _uv(picture.where)
		LapSpy_floor_slots.lap("floor_slots:196")
		result["has_where"] = true
	LapSpy_floor_slots.lap("floor_slots:197")
	if (picture.flags & SHADE_FLAG) != 0 and picture.shade != null:
		LapSpy_floor_slots.lap("floor_slots:198")
		result["floor_shade"] = picture.shade
		LapSpy_floor_slots.lap("floor_slots:199")
		result["shade_uv"] = _uv(picture.shade)
		LapSpy_floor_slots.lap("floor_slots:200")
		result["has_shade"] = true
	LapSpy_floor_slots.lap("floor_slots:201")
	return result

static func _uv(texture: Texture2D) -> Vector4:
	LapSpy_floor_slots.lap("floor_slots:204")
	var across: float = float(texture.get_width())
	LapSpy_floor_slots.lap("floor_slots:205")
	var down: float = float(texture.get_height())
	LapSpy_floor_slots.lap("floor_slots:206")
	return Vector4((across - 1.0) / across / Grid.SIZE, (down - 1.0) / down / Grid.SIZE, 0.5, 0.5)

static func fitted(inputs: Dictionary, picture: FloorPicture) -> Dictionary:
	LapSpy_floor_slots.lap("floor_slots:209")
	var data_table: Dictionary = table()
	LapSpy_floor_slots.lap("floor_slots:210")
	var result: Dictionary = uniforms(slots_of(inputs, picture))
	LapSpy_floor_slots.lap("floor_slots:211")
	var terrain: int = TypedRead.int_of(inputs, "terrain_type")
	LapSpy_floor_slots.lap("floor_slots:212")
	result["own_sloped"] = terrain <= 2 or terrain in WATER_TYPES
	LapSpy_floor_slots.lap("floor_slots:213")
	result["water_floor"] = terrain in WATER_TYPES
	LapSpy_floor_slots.lap("floor_slots:214")
	result["culture_on"] = terrain == PAVING and TypedRead.int_of(inputs, "culture_floor") == CULTURE_PICTURE
	LapSpy_floor_slots.lap("floor_slots:215")
	result["grass_floor"] = terrain == 0
	LapSpy_floor_slots.lap("floor_slots:216")
	result["feet_layer"] = float(TypedRead.int_of(TypedRead.dict(TypedRead.dict(data_table, "stain"), "layers"), FEET_STAIN, -1))
	LapSpy_floor_slots.lap("floor_slots:217")
	return result

static func inputs_for(params: Dictionary, picture: FloorPicture) -> Dictionary:
	LapSpy_floor_slots.lap("floor_slots:220")
	var result: Dictionary = fitted(params, picture)
	LapSpy_floor_slots.lap("floor_slots:221")
	result.merge(picture_inputs(picture), true)
	LapSpy_floor_slots.lap("floor_slots:222")
	result.merge(arrays(), true)
	LapSpy_floor_slots.lap("floor_slots:223")
	for name: StringName in PASSED:
		LapSpy_floor_slots.lap("floor_slots:224")
		if params.has(name):
			LapSpy_floor_slots.lap("floor_slots:225")
			result[name] = params[name]
	LapSpy_floor_slots.lap("floor_slots:226")
	return result

static func facts_of(params: Dictionary) -> Dictionary:
	LapSpy_floor_slots.lap("floor_slots:229")
	var facts: Dictionary = {}
	LapSpy_floor_slots.lap("floor_slots:230")
	for name: StringName in FITTED:
		LapSpy_floor_slots.lap("floor_slots:231")
		if params.has(name):
			LapSpy_floor_slots.lap("floor_slots:232")
			facts[name] = params[name]
	LapSpy_floor_slots.lap("floor_slots:233")
	return facts

static func refit(material: ShaderMaterial) -> void:
	LapSpy_floor_slots.lap("floor_slots:236")
	var facts: Dictionary = TypedRead.dict_of(material.get_meta(FACTS_META, {}))
	LapSpy_floor_slots.lap("floor_slots:237")
	var picture: FloorPicture = FloorPicture.of(material)
	LapSpy_floor_slots.lap("floor_slots:238")
	var made: Dictionary = fitted(facts, picture)
	LapSpy_floor_slots.lap("floor_slots:239")
	made.merge(picture_inputs(picture), true)
	LapSpy_floor_slots.lap("floor_slots:240")
	for uniform: String in made:
		LapSpy_floor_slots.lap("floor_slots:241")
		material.set_shader_parameter(uniform, made[uniform])
	LapSpy_floor_slots.lap("floor_slots:242")
	Palette.follow(material)

static func set_fact(material: ShaderMaterial, name: StringName, value: Variant) -> void:
	LapSpy_floor_slots.lap("floor_slots:245")
	var facts: Dictionary = TypedRead.dict_of(material.get_meta(FACTS_META, {}))
	LapSpy_floor_slots.lap("floor_slots:246")
	facts[name] = value
	LapSpy_floor_slots.lap("floor_slots:247")
	material.set_meta(FACTS_META, facts)
	LapSpy_floor_slots.lap("floor_slots:248")
	refit(material)
