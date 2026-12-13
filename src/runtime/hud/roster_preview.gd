class_name RosterPreview
extends TextureRect

const MINIMUM := Vector2(200, 200)
const RENDER_SCALE: float = 2.0
const TURN: float = 0.35

var stage := FigureStage.new()
var body: EntityView
var ring_tint := Color(0.24, 0.8, 0.82)
var model: String = ""

func _init() -> void:
	name = "Preview"
	custom_minimum_size = MINIMUM
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.size = Vector2i(MINIMUM * RENDER_SCALE)
	stage.lit(Vector3(-0.6, 0.5, 0.0), 1.3, Color(0.72, 0.74, 0.78), 0.45)
	stage.camera.fov = 35.0
	stage.presented.connect(frame)
	add_child(stage)
	texture = stage.get_texture()
	resized.connect(func() -> void: stage.size = Vector2i(size.max(custom_minimum_size) * RENDER_SCALE))

func show_model(path: String, height: float) -> void:
	if path == model and body != null:
		return
	clear()
	if path.is_empty() or not is_visible_in_tree():
		return
	model = path
	body = EntityView.new()
	body.high_quality_preview = true
	stage.present(body)
	body.configure_creature({"model": path, "height": height, "tint": ring_tint}, "")
	body.rotation.y = TURN
	body.set_pose("standing")

func frame(figure: Node3D) -> void:
	var height: float = (figure as EntityView).figure_height()
	stage.camera.position = Vector3(0.0, height * 0.52, height * 2.1)
	stage.camera.look_at(Vector3(0.0, height * 0.48, 0.0))
	figure.rotation.y = TURN

func clear() -> void:
	model = ""
	stage.clear()
	body = null
