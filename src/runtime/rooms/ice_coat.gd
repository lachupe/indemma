class_name IceCoat
extends RefCounted
const LapSpy_ice_coat = preload("res://tools/lap_spy.gd")

const SHADER: Shader = preload("res://src/runtime/world/shaders/ice_coat.gdshader")

const KINDS: Array[String] = ["iced", "solid", "spared", "warm"]
const ICED_LEAST: float = 0.7
const SPARED_MOST: float = 0.25
const WARM_MOST: float = 0.1
const TOP_AMOUNT: float = 0.1
const FLOOR_AMOUNT: float = 1.0
const SPACE_KEY: String = "mume:15398628"
const FLOOR_KEY: String = "mume:9049025"

const WORDS: Dictionary = {
	"mume:2010589": "iced",
	"mume:7122024": "iced",
	"mume:6704734": "iced",
	"mume:8368279": "solid",
	"mume:9049025": "solid",
	"60814": "solid",
	"mume:1450601": "spared",
	"mume:4016555": "iced",
	"mume:5378584": "iced",
	"mume:9533089": "iced",
	"mume:4226750": "iced",
	"mume:14417797": "iced",
	"mume:1015797": "solid",
	"mume:5335164": "warm",
	"mume:990920": "warm",
	"mume:11629300": "warm",
}

const STEP: float = 0.05
const META: StringName = &"ice_coat"

static func space_of(catalogue: MapCatalogue) -> StringName:
	LapSpy_ice_coat.lap("ice_coat:38")
	if catalogue == null or catalogue.layout == null:
		LapSpy_ice_coat.lap("ice_coat:39")
		return &""
	LapSpy_ice_coat.lap("ice_coat:40")
	var top: String = MapLayout.resolve_key(catalogue.layout, SPACE_KEY)
	LapSpy_ice_coat.lap("ice_coat:41")
	return catalogue.layout.frame_of(top) if not top.is_empty() else &""

static func kind_of(catalogue: MapCatalogue, id: String) -> String:
	LapSpy_ice_coat.lap("ice_coat:44")
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		LapSpy_ice_coat.lap("ice_coat:45")
		return ""
	LapSpy_ice_coat.lap("ice_coat:46")
	return str(WORDS.get(SpaceRead.key_of(catalogue.layout, id), ""))

static func amount_of(catalogue: MapCatalogue, id: String) -> float:
	LapSpy_ice_coat.lap("ice_coat:49")
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		LapSpy_ice_coat.lap("ice_coat:50")
		return 0.0
	LapSpy_ice_coat.lap("ice_coat:51")
	var layout: MapLayout = catalogue.layout
	LapSpy_ice_coat.lap("ice_coat:52")
	var space: StringName = space_of(catalogue)
	LapSpy_ice_coat.lap("ice_coat:53")
	if space.is_empty() or space == MapLayout.WORLD or layout.frame_of(id) != space:
		LapSpy_ice_coat.lap("ice_coat:54")
		return 0.0
	LapSpy_ice_coat.lap("ice_coat:55")
	var kind: String = kind_of(catalogue, id)
	LapSpy_ice_coat.lap("ice_coat:56")
	if kind == "solid":
		LapSpy_ice_coat.lap("ice_coat:57")
		return FLOOR_AMOUNT
	LapSpy_ice_coat.lap("ice_coat:58")
	var top: float = -INF
	LapSpy_ice_coat.lap("ice_coat:59")
	for member: String in SpaceRead.members_of(layout, space):
		LapSpy_ice_coat.lap("ice_coat:60")
		top = maxf(top, layout.ground.stand_height(member))
	LapSpy_ice_coat.lap("ice_coat:61")
	var floor_id: String = MapLayout.resolve_key(layout, FLOOR_KEY)
	LapSpy_ice_coat.lap("ice_coat:62")
	var bottom: float = layout.ground.stand_height(floor_id) if not floor_id.is_empty() else top - 1.0
	LapSpy_ice_coat.lap("ice_coat:63")
	var depth: float = clampf((top - layout.ground.stand_height(id)) / maxf(top - bottom, 0.01), 0.0, 1.0)
	LapSpy_ice_coat.lap("ice_coat:64")
	var amount: float = lerpf(TOP_AMOUNT, FLOOR_AMOUNT, depth)
	LapSpy_ice_coat.lap("ice_coat:65")
	if kind == "iced":
		LapSpy_ice_coat.lap("ice_coat:66")
		amount = maxf(amount, ICED_LEAST)
	elif kind == "spared":
		LapSpy_ice_coat.lap("ice_coat:68")
		amount = minf(amount, SPARED_MOST)
	elif kind == "warm":
		LapSpy_ice_coat.lap("ice_coat:70")
		amount = minf(amount, WARM_MOST)
	LapSpy_ice_coat.lap("ice_coat:71")
	return maxf(snappedf(amount, STEP), STEP)

static func material(amount: float) -> ShaderMaterial:
	LapSpy_ice_coat.lap("ice_coat:74")
	return MaterialLibrary.shaded_with(SHADER, {"amount": snappedf(clampf(amount, 0.0, 1.0), STEP)})

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_ice_coat.lap("ice_coat:77")
	return [{"material": material(FLOOR_AMOUNT), "on": [ShaderWarmup.ON_KITS, ShaderWarmup.ON_WALKED]}]

static func coat(view: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_ice_coat.lap("ice_coat:80")
	if view == null or view.id.is_empty():
		LapSpy_ice_coat.lap("ice_coat:81")
		return
	LapSpy_ice_coat.lap("ice_coat:82")
	var amount: float = amount_of(catalogue, view.id)
	LapSpy_ice_coat.lap("ice_coat:83")
	if amount <= 0.0:
		LapSpy_ice_coat.lap("ice_coat:84")
		return
	LapSpy_ice_coat.lap("ice_coat:85")
	view.set_meta(META, amount)
	LapSpy_ice_coat.lap("ice_coat:86")
	coat_under(view, material(amount))

const MOBS_GROUP: String = "Mobs"

static func coat_under(node: Node, over: ShaderMaterial) -> void:
	LapSpy_ice_coat.lap("ice_coat:91")
	for child: Node in node.get_children():
		LapSpy_ice_coat.lap("ice_coat:92")
		if str(child.name) == MOBS_GROUP or child is Label3D or child is SpriteBase3D:
			LapSpy_ice_coat.lap("ice_coat:93")
			continue
		LapSpy_ice_coat.lap("ice_coat:94")
		var shape := child as GeometryInstance3D
		LapSpy_ice_coat.lap("ice_coat:95")
		if shape != null and BodyMarks.prop_overlay(shape) == null:
			LapSpy_ice_coat.lap("ice_coat:96")
			BodyMarks.coat_prop(shape, RockHeld.overlay(shape, over))
		LapSpy_ice_coat.lap("ice_coat:97")
		coat_under(child, over)

static func coated(shape: GeometryInstance3D) -> bool:
	LapSpy_ice_coat.lap("ice_coat:100")
	var over := shape.material_overlay as ShaderMaterial
	LapSpy_ice_coat.lap("ice_coat:101")
	return over != null and over.shader in [SHADER, RockHeld.ICE]
