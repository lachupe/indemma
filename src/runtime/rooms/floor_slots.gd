class_name FloorSlots
extends RefCounted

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
	return TypedRead.dict_of(JsonFile.cached(TABLE_PATH))

static func arrays() -> Dictionary[StringName, Texture]:
	var result: Dictionary[StringName, Texture] = {}
	for key: StringName in PICTURES:
		result[key] = MaterialLibrary.texture_layers(PICTURES[key])
	return result

static func kind_material(kind: int, culture: int) -> String:
	var named: Dictionary = TypedRead.dict(table(), "kinds")
	var found: String = TypedRead.text(named, str(kind), "")
	if found.is_empty():
		push_error("FloorSlots: the table names no material for slot kind %d" % kind)
		return "grass"
	if found == "street_flags" and culture != 0:
		return own_material(PAVING, 0, culture)
	return found

static func is_street(terrain_type: int, floor_kind: int, culture_floor: int) -> bool:
	return terrain_type == PAVING and (culture_floor != 0 or floor_kind in STREET_FLOOR_KINDS)

static func bed_material(terrain_type: int, floor_kind: int) -> String:
	var beds: Dictionary = TypedRead.dict(table(), "beds")
	if terrain_type in RIVER_TYPES:
		var own: String = TypedRead.text(TypedRead.dict(beds, "floor_kinds"), str(floor_kind), "")
		if not own.is_empty():
			return own
	var found: String = TypedRead.text(TypedRead.dict(beds, "terrain_types"), str(terrain_type), "")
	if found.is_empty():
		push_error("FloorSlots: the table names no bed for terrain type %d" % terrain_type)
		return "river_bed"
	return found

static func own_material(terrain_type: int, floor_kind: int, culture_floor: int) -> String:
	if terrain_type in WATER_TYPES or terrain_type == UNDERWATER:
		return bed_material(terrain_type, floor_kind)
	if terrain_type != PAVING:
		return kind_material(terrain_type, 0)
	if culture_floor == DWARVEN_TILES:
		return "dwarven_tiles"
	if culture_floor == DWARVEN_GRAND:
		return "dwarven_grand"
	if culture_floor == CULTURE_PICTURE:
		return "grass"
	return FLOOR_MATERIALS.get(floor_kind, "paving")

static func laid_inputs(name: String) -> Dictionary:
	var inputs: Dictionary = {"terrain_type": PAVING, "ground_color": Color(Vocab.ground_colour("CITY"))}
	for look: int in [DWARVEN_TILES, DWARVEN_GRAND]:
		if own_material(PAVING, 0, look) == name:
			return inputs.merged({"culture_floor": look})
	if name in FloorLook.named_floors() and CultureFloors.look_of("", name) == CULTURE_PICTURE:
		var scale: Vector2 = CultureFloors.picture_scale("", name)
		return inputs.merged({"culture_floor": CULTURE_PICTURE, "culture_floor_picture": CultureFloors.picture_of("", name),
			"culture_floor_tile": scale.x, "culture_floor_level": scale.y})
	var kind: Variant = FLOOR_MATERIALS.find_key(name)
	if kind == null:
		push_error("FloorSlots: no floor is laid of \"%s\"" % name)
		return inputs
	return inputs.merged({"floor_kind": int(kind)})

static func own_weights(terrain_type: int, floor_kind: int, culture_floor: int) -> Vector3:
	if terrain_type != PAVING or culture_floor != 0:
		return Vector3.ZERO
	if floor_kind == 2:
		return EARTH_WEIGHTS
	if floor_kind == 8 or floor_kind == 10:
		return GRAVEL_WEIGHTS
	return PAVED_WEIGHTS if floor_kind in [0, 4, 9] else Vector3.ZERO

static func road_material(style: int, terrain_type: int, floor_kind: int, culture_floor: int) -> String:
	if style < 3:
		return TypedRead.text(TypedRead.dict(table(), "road_styles"), str(style), "trail")
	if is_street(terrain_type, floor_kind, culture_floor):
		return own_material(terrain_type, floor_kind, culture_floor)
	return "setts_road" if terrain_type == PAVING else "field"

static func road_weights(style: int, own: Vector3, street: bool) -> Vector3:
	if style > 2:
		return own if street else PAVED_WEIGHTS
	return GRAVEL_WEIGHTS if style > 1 else EARTH_WEIGHTS

static func worn_row(name: String, weathered: bool, data: Dictionary) -> String:
	return TypedRead.text(TypedRead.dict(data, "worn"), name, name) if weathered else name

static func is_worn(name: String, data: Dictionary) -> bool:
	return name in TypedRead.dict(data, "worn").values()

static func ground_share(part: Dictionary, colour: Vector3) -> Vector3:
	var share: Variant = part.get("ground", 0.0)
	if share is Array:
		return colour * _vector(share as Array)
	return colour * TypedRead.num_of(share)

static func slot(name: String, ground: Color, weights: Vector3, hollow: float, data: Dictionary) -> Dictionary:
	var line: Dictionary = TypedRead.dict(TypedRead.dict(data, "materials"), name)
	var stain: float = float(TypedRead.int_of(line, "stain", -1))
	if name in ["grass", "grass_worn"]:
		ground = PlantColours.calmed(ground)
	var colour := Vector3(ground.r, ground.g, ground.b)
	var base: Dictionary = TypedRead.dict(line, "base")
	var tint: Dictionary = TypedRead.dict(line, "tint")
	var base_rgb: Vector3 = ground_share(base, colour) + _vector(TypedRead.arr(base, "colour"))
	var tint_rgb: Vector3 = ground_share(tint, colour) + _vector(TypedRead.arr(tint, "colour"))
	return {
		"tile": Vector4(float(TypedRead.int_of(line, "layer")), TypedRead.num(line, "scale", 1.0) / TypedRead.num(line, "period", 8.0),
			TypedRead.num(line, "march"), stain),
		"more": Vector4(float(TypedRead.int_of(line, "stain2", int(stain))), TypedRead.num(line, "rocky"), 1.0 if is_worn(name, data) else 0.0, 0.0),
		"base": Vector4(base_rgb.x, base_rgb.y, base_rgb.z, TypedRead.num(line, "level", 0.5)),
		"tint": Vector4(tint_rgb.x, tint_rgb.y, tint_rgb.z, TypedRead.num(line, "slope_scale", 1.0)),
		"wet": Vector4(weights.x, weights.y, weights.z, hollow),
	}

static func _vector(values: Array) -> Vector3:
	return Vector3(TypedRead.num_of(values[0]), TypedRead.num_of(values[1]), TypedRead.num_of(values[2])) if values.size() >= 3 else Vector3.ZERO

static func slots_of(inputs: Dictionary, picture: FloorPicture) -> Array[Dictionary]:
	var data_table: Dictionary = table()
	var terrain: int = TypedRead.int_of(inputs, "terrain_type")
	var kind: int = TypedRead.int_of(inputs, "floor_kind")
	var culture: int = TypedRead.int_of(inputs, "culture_floor")
	var ground: Color = inputs.get("ground_color", DEFAULT_GROUND) as Color
	var stone: bool = terrain == PAVING
	var own: Vector3 = own_weights(terrain, kind, culture)
	var street: bool = is_street(terrain, kind, culture)
	var weathered: bool = TypedRead.flag(inputs, "weathered")
	var surface: String = own_material(terrain, kind, culture)
	if stone and surface == "rock" and TypedRead.flag(inputs, FloorLook.SMOOTH_ROCK):
		surface = FloorLook.SMOOTH_ROCK
	var first: Dictionary = slot(worn_row(surface, weathered, data_table), ground, own, 1.0 if stone else 0.0, data_table)
	var made: Array[Dictionary] = [first]
	var grounds: bool = picture != null and (picture.flags & GROUNDS_FLAG) != 0
	for index: int in range(1, SLOTS):
		var told_kind: int = picture.kinds[index] if picture != null and index < picture.kinds.size() else -1
		if told_kind < 0:
			made.append(first)
			continue
		var colour: Color = picture.colours[index] if index < picture.colours.size() else ground
		if index < 2 or grounds:
			made.append(slot(worn_row(kind_material(told_kind, culture), weathered, data_table), colour, Vector3.ZERO, 0.0, data_table))
		elif told_kind > 2 and street and culture == 0 and kind in BOARDED_FLOOR_KINDS:
			made.append(first)
		else:
			made.append(slot(road_material(told_kind, terrain, kind, culture), colour, road_weights(told_kind, own, street),
				1.0 if stone or told_kind > 2 else 0.0, data_table))
	return made

static func uniforms(slots: Array[Dictionary]) -> Dictionary:
	var result: Dictionary = {}
	for key: String in ["tile", "more", "base", "tint", "wet"]:
		var column: Array[Vector4] = []
		for each: Dictionary in slots:
			column.append(each[key] as Vector4)
		result["slot_" + key] = column
	return result

static func picture_inputs(picture: FloorPicture) -> Dictionary:
	var result: Dictionary = {"has_where": false, "has_shade": false, "where_roads": true, "floor_where": null, "floor_shade": null,
		"cut_channel": 3}
	if picture == null:
		return result
	result["where_roads"] = (picture.flags & GROUNDS_FLAG) == 0
	result["cut_channel"] = 2 if (picture.flags & LAND_SHARE_B_FLAG) != 0 else 3
	if (picture.flags & WHERE_FLAG) != 0 and picture.where != null:
		result["floor_where"] = picture.where
		result["where_uv"] = _uv(picture.where)
		result["has_where"] = true
	if (picture.flags & SHADE_FLAG) != 0 and picture.shade != null:
		result["floor_shade"] = picture.shade
		result["shade_uv"] = _uv(picture.shade)
		result["has_shade"] = true
	return result

static func _uv(texture: Texture2D) -> Vector4:
	var across: float = float(texture.get_width())
	var down: float = float(texture.get_height())
	return Vector4((across - 1.0) / across / Grid.SIZE, (down - 1.0) / down / Grid.SIZE, 0.5, 0.5)

static func fitted(inputs: Dictionary, picture: FloorPicture) -> Dictionary:
	var data_table: Dictionary = table()
	var result: Dictionary = uniforms(slots_of(inputs, picture))
	var terrain: int = TypedRead.int_of(inputs, "terrain_type")
	result["own_sloped"] = terrain <= 2 or terrain in WATER_TYPES
	result["water_floor"] = terrain in WATER_TYPES
	result["culture_on"] = terrain == PAVING and TypedRead.int_of(inputs, "culture_floor") == CULTURE_PICTURE
	result["grass_floor"] = terrain == 0
	result["feet_layer"] = float(TypedRead.int_of(TypedRead.dict(TypedRead.dict(data_table, "stain"), "layers"), FEET_STAIN, -1))
	return result

static func inputs_for(params: Dictionary, picture: FloorPicture) -> Dictionary:
	var result: Dictionary = fitted(params, picture)
	result.merge(picture_inputs(picture), true)
	result.merge(arrays(), true)
	for name: StringName in PASSED:
		if params.has(name):
			result[name] = params[name]
	return result

static func facts_of(params: Dictionary) -> Dictionary:
	var facts: Dictionary = {}
	for name: StringName in FITTED:
		if params.has(name):
			facts[name] = params[name]
	return facts

static func refit(material: ShaderMaterial) -> void:
	var facts: Dictionary = TypedRead.dict_of(material.get_meta(FACTS_META, {}))
	var picture: FloorPicture = FloorPicture.of(material)
	var made: Dictionary = fitted(facts, picture)
	made.merge(picture_inputs(picture), true)
	for uniform: String in made:
		material.set_shader_parameter(uniform, made[uniform])
	Palette.follow(material)

static func set_fact(material: ShaderMaterial, name: StringName, value: Variant) -> void:
	var facts: Dictionary = TypedRead.dict_of(material.get_meta(FACTS_META, {}))
	facts[name] = value
	material.set_meta(FACTS_META, facts)
	refit(material)
