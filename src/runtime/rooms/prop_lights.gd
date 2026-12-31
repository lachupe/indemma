class_name PropLights
extends RefCounted
const LapSpy_prop_lights = preload("res://tools/lap_spy.gd")

const SOURCE_POINT: StringName = &"prop_lamp_source"

const GLOW_SHADER: Shader = preload("res://src/runtime/world/shaders/lamp_glow.gdshader")

const COLOR_STREET := Color(1.0, 0.74, 0.36)
const COLOR_TORCH := Color(1.0, 0.64, 0.30)
const COLOR_CAMPFIRE := Color(1.0, 0.58, 0.24)
const COLOR_LANTERN := Color(1.0, 0.76, 0.42)
const COLOR_BOWL := Color(0.95, 0.94, 0.86)
const COLOR_COLD := Color(0.62, 0.82, 1.0)
const COLOR_CANDLE := Color(1.0, 0.78, 0.44)
const COLOR_PALE_ROCK := Color(1.0, 0.93, 0.80)
const COLOR_PORCH := Color(1.0, 0.72, 0.34)
const PORCH_LAMP: StringName = &"porch_lamp"
const PORCH_ENERGY: float = 1.8

const KIND_SPECS: Dictionary[String, Dictionary] = {
	"street": {"color": COLOR_STREET, "energy": 2.1, "range": 10.5, "attenuation": 1.65, "at": 0.86, "orb": 0.14, "night": true},
	"wall_lantern": {"color": COLOR_LANTERN, "energy": 1.5, "range": 8.5, "attenuation": 1.65, "at": 0.55, "orb": 0.10, "night": false},
	"pedestal": {"color": COLOR_LANTERN, "energy": 1.7, "range": 9.0, "attenuation": 1.65, "at": 0.82, "orb": 0.13, "night": false},
	"stone_bowl": {"color": COLOR_BOWL, "energy": 1.2, "range": 8.0, "attenuation": 1.5, "at": 0.65, "orb": 0.12, "night": false},
	"blue_bowl": {"color": Color(0.25, 0.53, 1.0), "energy": 2.4, "range": 11.0, "attenuation": 1.35, "at": 0.82, "night": false},
	"gem_inlay": {"color": COLOR_COLD, "energy": 0.9, "range": 10.0, "attenuation": 1.6, "at": 0.50, "night": false},
	"cold_lamp": {"color": COLOR_COLD, "energy": 1.5, "range": 9.0, "attenuation": 1.6, "at": 0.78, "orb": 0.12, "night": false},
	"chandelier": {"color": COLOR_CANDLE, "energy": 1.7, "range": 9.5, "attenuation": 1.55, "at": 0.62, "orb": 0.14, "night": false},
	"torch": {"color": COLOR_TORCH, "energy": 1.45, "range": 8.5, "attenuation": 1.7, "at": 0.82, "fire": "torch", "night": false},
	"brazier": {"color": COLOR_TORCH, "energy": 1.9, "range": 9.5, "attenuation": 1.65, "at": 0.78, "fire": "brazier", "night": false},
	"campfire": {"color": COLOR_CAMPFIRE, "energy": 2.4, "range": 10.5, "attenuation": 1.6, "at": 0.42, "fire": "campfire", "night": false},
	"hearth": {"color": COLOR_CAMPFIRE, "energy": 2.2, "range": 10.0, "attenuation": 1.6, "at": 0.35, "fire": "hearth", "night": false},
	"pale_rock": {"color": COLOR_PALE_ROCK, "energy": 0.8, "range": 6.0, "attenuation": 1.3, "at": 1.0, "night": false},
	"candle": {"color": COLOR_CANDLE, "energy": 0.75, "range": 5.0, "attenuation": 1.8, "at": 0.90, "orb": 0.045, "night": false},
}

const PIECE_KINDS: Dictionary[String, String] = {
	"rustic_lamp_post": "street",
	"single_lantern_post": "street",
	"lamp_post": "street",
	"lamp_post_elven": "street",
	"rustic_stone_lantern": "street",
	"procedural:lamp": "street",
	"bmh_pedestal_lamp": "pedestal",
	"bmh_wall_lantern": "wall_lantern",
	"bmh_stone_bowl_lamp": "stone_bowl",
	"havens_light_court_tree": "stone_bowl",
	"bmh_gem_chandelier": "chandelier",
	"single_chandelier_candlelit": "chandelier",
	"east_temple_cold_lamp": "cold_lamp",
	"lorien_flet_crystal": "cold_lamp",
	"rivendell_blue_room_table": "blue_bowl",
	"rivendell_grand_chandelier": "chandelier",
	"rivendell_crystal_inlay": "gem_inlay",
	"arcane_lantern_hanging_a": "wall_lantern",
	"arcane_lantern_hanging_b": "wall_lantern",
	"arcane_lantern_hanging_c": "wall_lantern",
	"arcane_lantern_hanging_d": "wall_lantern",
	"arcane_lantern_hanging_e": "wall_lantern",
	"arcane_lantern_hanging_f": "wall_lantern",
	"arcane_lantern_hanging_g": "wall_lantern",
	"arcane_lantern_jar_hanging": "wall_lantern",
	"dungeon_hanging_lantern_chain_a": "wall_lantern",
	"dungeon_hanging_lantern_chain_b": "wall_lantern",
	"bmh_dwarven_torch_bracket": "torch",
	"made_torch_sconce": "torch",
	"beorn_pillar": "torch",
	"night_torch_post": "torch",
	"procedural:torch": "torch",
	"night_brazier": "brazier",
	"brazier": "brazier",
	"arcane_brazier_goblet_tall": "brazier",
	"dungeon_fire_altar_and_tall_banner": "brazier",
	"rustic_campfire": "campfire",
	"campfire": "campfire",
	"outpost_campfire_logs": "campfire",
	"outpost_fire_pit_embers": "campfire",
	"outpost_fire_pit_embers_b": "campfire",
	"outpost_spit_roast_fire": "campfire",
	"outpost_spit_hide_rack_fire": "campfire",
	"outpost_cauldron_tripod_fire": "campfire",
	"rustic_cauldron_fire": "campfire",
	"orc_firepit": "campfire",
	"night_troll_cooking_pit": "campfire",
	"procedural:campfire": "campfire",
	"single_hearth_stone": "hearth",
	"beorn_hearth": "hearth",
	"bmc_bloomery_furnace": "hearth",
	"bmh_dwarven_fireplace": "hearth",
	"next_hut_hearth_fire_pit": "hearth",
	"procedural:hearth": "hearth",
	"procedural:hearth_fire": "hearth",
	"alchemy_side_table_candle": "candle",
	"decor_candle_holder_handled": "candle",
	"decor_candlestick_brass_tall": "candle",
	"decor_candlesticks_pair": "candle",
	"dungeon_candlestick_tall_a": "candle",
	"dungeon_candlestick_tall_b": "candle",
	"dungeon_candelabrum_three": "candle",
	"arcane_candelabra": "candle",
	"alchemy_candelabra_brass": "candle",
	"temple_candelabra_double": "candle",
	"temple_candelabra_triple": "candle",
	"decor_candelabra_iron": "candle",
	"temple_candle_single": "candle",
	"temple_candles_base": "candle",
	"temple_candles_base_small": "candle",
	"temple_desk_candle_jar": "candle",
	"candles": "candle",
	"white_rock_blade": "pale_rock",
}

const UNDERGROUND_ENERGY_SCALE: float = 0.72
const LIGHT_REACH: float = 65.0

static func kind_of(laid: Array[String]) -> String:
	LapSpy_prop_lights.lap("prop_lights:117")
	for name: String in laid:
		LapSpy_prop_lights.lap("prop_lights:118")
		if PIECE_KINDS.has(name):
			LapSpy_prop_lights.lap("prop_lights:119")
			return PIECE_KINDS[name]
	LapSpy_prop_lights.lap("prop_lights:120")
	return ""

static func source_effect(mesh: Node) -> bool:
	LapSpy_prop_lights.lap("prop_lights:123")
	var fire := mesh.get_parent() as FireView
	LapSpy_prop_lights.lap("prop_lights:124")
	return fire != null and fire.has_meta(SOURCE_POINT)

static func attach(holder: Node3D, laid: Array[String], extent: AABB, room: MapRoomView, item_state: String) -> void:
	LapSpy_prop_lights.lap("prop_lights:127")
	if holder == null or extent.size == Vector3.ZERO:
		LapSpy_prop_lights.lap("prop_lights:128")
		return
	LapSpy_prop_lights.lap("prop_lights:129")
	if room != null and room.miniature:
		LapSpy_prop_lights.lap("prop_lights:130")
		return
	LapSpy_prop_lights.lap("prop_lights:131")
	var kind: String = kind_of(laid)
	LapSpy_prop_lights.lap("prop_lights:132")
	if kind.is_empty() or PropLooks.unlit(item_state):
		LapSpy_prop_lights.lap("prop_lights:133")
		return
	LapSpy_prop_lights.lap("prop_lights:134")
	var spec: Dictionary = KIND_SPECS[kind]
	LapSpy_prop_lights.lap("prop_lights:135")
	var sky: String = room.sky if room != null else BakedRooms.OPEN
	LapSpy_prop_lights.lap("prop_lights:136")
	var night_only: bool = bool(spec["night"]) and sky == BakedRooms.OPEN
	LapSpy_prop_lights.lap("prop_lights:137")
	var center: Vector3 = extent.get_center()
	LapSpy_prop_lights.lap("prop_lights:138")
	var at := Vector3(center.x, extent.position.y + extent.size.y * float(spec["at"]), center.z)
	LapSpy_prop_lights.lap("prop_lights:139")
	var flames: Array[Node] = holder.find_children("*", "FireView", true, false)
	LapSpy_prop_lights.lap("prop_lights:140")
	var sources: Array[Node] = flames.filter(func(child: Node) -> bool: return child.has_meta(SOURCE_POINT))
	LapSpy_prop_lights.lap("prop_lights:141")
	if not sources.is_empty():
		LapSpy_prop_lights.lap("prop_lights:142")
		at = NatureMeshes.relative_transform(sources[0] as Node3D, holder).origin
	elif not flames.is_empty():
		LapSpy_prop_lights.lap("prop_lights:144")
		var burns_at: Vector3 = NatureMeshes.relative_transform(flames[0] as Node3D, holder).origin
		LapSpy_prop_lights.lap("prop_lights:145")
		at = Vector3(burns_at.x, at.y, burns_at.z)
	elif spec.has("fire"):
		LapSpy_prop_lights.lap("prop_lights:147")
		var span: float = clampf(maxf(extent.size.x, extent.size.z), 0.25, 1.4)
		LapSpy_prop_lights.lap("prop_lights:148")
		var fire_kind: String = str(spec["fire"])
		LapSpy_prop_lights.lap("prop_lights:149")
		var scale_w: float = 0.42 if fire_kind == "campfire" else (0.36 if fire_kind == "hearth" else 0.45)
		LapSpy_prop_lights.lap("prop_lights:150")
		var scale_h: float = 0.68 if fire_kind == "campfire" else (0.58 if fire_kind == "hearth" else 0.72)
		LapSpy_prop_lights.lap("prop_lights:151")
		var fire: FireView = FireView.make(fire_kind, span * scale_w, span * scale_h)
		LapSpy_prop_lights.lap("prop_lights:152")
		fire.position = at
		LapSpy_prop_lights.lap("prop_lights:153")
		holder.add_child(fire)
	LapSpy_prop_lights.lap("prop_lights:154")
	if spec.has("orb"):
		LapSpy_prop_lights.lap("prop_lights:155")
		add_glow_orb(holder, at, float(spec["orb"]), spec["color"] as Color, night_only, 1.0)
	LapSpy_prop_lights.lap("prop_lights:156")
	var energy: float = float(spec["energy"])
	LapSpy_prop_lights.lap("prop_lights:157")
	if sky == BakedRooms.UNDERGROUND:
		LapSpy_prop_lights.lap("prop_lights:158")
		energy *= UNDERGROUND_ENERGY_SCALE
	LapSpy_prop_lights.lap("prop_lights:159")
	add_prop_lamp(holder, at + Vector3.UP * 0.12, spec["color"] as Color, energy, float(spec["range"]), float(spec["attenuation"]), night_only)

static func attach_porch(parent: Node3D, at: Vector3) -> MeshInstance3D:
	LapSpy_prop_lights.lap("prop_lights:162")
	if parent == null:
		LapSpy_prop_lights.lap("prop_lights:163")
		return null
	LapSpy_prop_lights.lap("prop_lights:164")
	var orb := add_glow_orb(parent, at, 0.11, COLOR_PORCH, true, 1.0)
	LapSpy_prop_lights.lap("prop_lights:165")
	orb.set_meta(PORCH_LAMP, add_prop_lamp(parent, at + Vector3.DOWN * 0.1, COLOR_PORCH, PORCH_ENERGY, 9.5, 1.65, true))
	LapSpy_prop_lights.lap("prop_lights:166")
	return orb

static func put_porch_out(orb: GeometryInstance3D, out: bool) -> void:
	LapSpy_prop_lights.lap("prop_lights:169")
	PieceSurfaces.dress(orb, {&"glow_strength": 0.0 if out else 1.0})
	LapSpy_prop_lights.lap("prop_lights:170")
	var lamp: OmniLight3D = orb.get_meta(PORCH_LAMP)
	LapSpy_prop_lights.lap("prop_lights:171")
	lamp.set_meta("energy", 0.0 if out else PORCH_ENERGY)
	LapSpy_prop_lights.lap("prop_lights:172")
	if out:
		LapSpy_prop_lights.lap("prop_lights:173")
		lamp.light_energy = 0.0
		LapSpy_prop_lights.lap("prop_lights:174")
		lamp.visible = false
	LapSpy_prop_lights.lap("prop_lights:175")
	MapLighting.lamp_built()

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_prop_lights.lap("prop_lights:178")
	var holder := Node3D.new()
	LapSpy_prop_lights.lap("prop_lights:179")
	add_glow_orb(holder, Vector3.ZERO, 1.0, Color.WHITE, false, 1.0)
	LapSpy_prop_lights.lap("prop_lights:180")
	return [{"piece": holder}]

static func add_glow_orb(parent: Node3D, at: Vector3, radius: float, color: Color, night_only: bool, strength: float) -> MeshInstance3D:
	LapSpy_prop_lights.lap("prop_lights:183")
	var orb := MeshInstance3D.new()
	LapSpy_prop_lights.lap("prop_lights:184")
	orb.name = "LampGlow"
	LapSpy_prop_lights.lap("prop_lights:185")
	orb.mesh = MaterialLibrary.shapes().sphere(radius, radius * 2.0, 8, 5)
	LapSpy_prop_lights.lap("prop_lights:186")
	orb.material_override = MaterialLibrary.shaded(GLOW_SHADER)
	LapSpy_prop_lights.lap("prop_lights:187")
	PieceSurfaces.dress(orb, {&"glow_tint": Vector3(color.r, color.g, color.b), &"night_only": 1.0 if night_only else 0.0, &"glow_strength": strength})
	LapSpy_prop_lights.lap("prop_lights:188")
	orb.position = at
	LapSpy_prop_lights.lap("prop_lights:189")
	DrawReach.none(orb)
	LapSpy_prop_lights.lap("prop_lights:190")
	DrawReach.camera_end(orb, LIGHT_REACH)
	LapSpy_prop_lights.lap("prop_lights:191")
	parent.add_child(orb)
	LapSpy_prop_lights.lap("prop_lights:192")
	return orb

static func add_prop_lamp(parent: Node3D, at: Vector3, color: Color, energy: float, light_range: float, attenuation: float, night_only: bool) -> OmniLight3D:
	LapSpy_prop_lights.lap("prop_lights:195")
	var lamp := OmniLight3D.new()
	LapSpy_prop_lights.lap("prop_lights:196")
	lamp.name = "PropLamp"
	LapSpy_prop_lights.lap("prop_lights:197")
	lamp.position = at
	LapSpy_prop_lights.lap("prop_lights:198")
	lamp.light_color = color
	LapSpy_prop_lights.lap("prop_lights:199")
	lamp.light_energy = 0.0
	LapSpy_prop_lights.lap("prop_lights:200")
	lamp.visible = false
	LapSpy_prop_lights.lap("prop_lights:201")
	lamp.omni_range = light_range
	LapSpy_prop_lights.lap("prop_lights:202")
	lamp.omni_attenuation = attenuation
	LapSpy_prop_lights.lap("prop_lights:203")
	lamp.shadow_enabled = false
	LapSpy_prop_lights.lap("prop_lights:204")
	lamp.set_meta("energy", energy)
	LapSpy_prop_lights.lap("prop_lights:205")
	lamp.set_meta("prop_lamp", true)
	LapSpy_prop_lights.lap("prop_lights:206")
	if night_only:
		LapSpy_prop_lights.lap("prop_lights:207")
		lamp.set_meta("night_only", true)
	LapSpy_prop_lights.lap("prop_lights:208")
	lamp.add_to_group(RenderLayers.LAMP_GROUP)
	LapSpy_prop_lights.lap("prop_lights:209")
	MapLighting.lamp_built()
	LapSpy_prop_lights.lap("prop_lights:210")
	parent.add_child(lamp)
	LapSpy_prop_lights.lap("prop_lights:211")
	return lamp
