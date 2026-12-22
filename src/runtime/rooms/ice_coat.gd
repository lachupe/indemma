class_name IceCoat
extends RefCounted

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
	if catalogue == null or catalogue.layout == null:
		return &""
	var top: String = MapLayout.resolve_key(catalogue.layout, SPACE_KEY)
	return catalogue.layout.frame_of(top) if not top.is_empty() else &""

static func kind_of(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null or catalogue.layout == null or not catalogue.rooms.has(id):
		return ""
	return str(WORDS.get(SpaceRead.key_of(catalogue.layout, id), ""))

static func amount_of(catalogue: MapCatalogue, id: String) -> float:
	if catalogue == null or catalogue.layout == null or not catalogue.rooms.has(id):
		return 0.0
	var layout: MapLayout = catalogue.layout
	var space: StringName = space_of(catalogue)
	if space.is_empty() or space == MapLayout.WORLD or layout.frame_of(id) != space:
		return 0.0
	var kind: String = kind_of(catalogue, id)
	if kind == "solid":
		return FLOOR_AMOUNT
	var top: float = -INF
	for member: String in SpaceRead.members_of(layout, space):
		top = maxf(top, layout.ground.stand_height(member))
	var floor_id: String = MapLayout.resolve_key(layout, FLOOR_KEY)
	var bottom: float = layout.ground.stand_height(floor_id) if not floor_id.is_empty() else top - 1.0
	var depth: float = clampf((top - layout.ground.stand_height(id)) / maxf(top - bottom, 0.01), 0.0, 1.0)
	var amount: float = lerpf(TOP_AMOUNT, FLOOR_AMOUNT, depth)
	if kind == "iced":
		amount = maxf(amount, ICED_LEAST)
	elif kind == "spared":
		amount = minf(amount, SPARED_MOST)
	elif kind == "warm":
		amount = minf(amount, WARM_MOST)
	return maxf(snappedf(amount, STEP), STEP)

static func material(amount: float) -> ShaderMaterial:
	return MaterialLibrary.shaded_with(SHADER, {"amount": snappedf(clampf(amount, 0.0, 1.0), STEP)})

static func warm_drawn() -> Array[Dictionary]:
	return [{"material": material(FLOOR_AMOUNT), "on": [ShaderWarmup.ON_KITS, ShaderWarmup.ON_WALKED]}]

static func coat(view: MapRoomView, catalogue: MapCatalogue) -> void:
	if view == null or view.id.is_empty():
		return
	var amount: float = amount_of(catalogue, view.id)
	if amount <= 0.0:
		return
	view.set_meta(META, amount)
	_coat_under(view, material(amount))
	for batch: DrawnBatch in view.dressing.batches:
		batch.coat(material(amount))

const MOBS_GROUP: String = "Mobs"

static func _coat_under(node: Node, over: ShaderMaterial) -> void:
	for child: Node in node.get_children():
		if str(child.name) == MOBS_GROUP or child is Label3D or child is SpriteBase3D:
			continue
		var shape := child as GeometryInstance3D
		if shape != null and shape.material_overlay == null:
			shape.material_overlay = over
		_coat_under(child, over)

static func coated(shape: GeometryInstance3D) -> bool:
	var over := shape.material_overlay as ShaderMaterial
	return over != null and over.shader == SHADER
