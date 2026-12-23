class_name WarmFirst
extends Node

const FRAMES: int = 3
const SIDE: float = 2.0
const VIEW_SIDE := Vector2i(2, 2)
const SEPARATE_SCALE: float = 0.5

var items: Array[CanvasItem] = []
var views: Array[SubViewport] = []
var _frames: int = 0


static func covers(path: String) -> bool:
	return ShaderCatalogue.mode_of(path) == Shader.MODE_CANVAS_ITEM


static func canvas_shaders(under: String = ShaderCatalogue.UNDER) -> Array[String]:
	return ShaderCatalogue.of_mode(Shader.MODE_CANVAS_ITEM, under)


static func build(mobile: bool, under: String = ShaderCatalogue.UNDER) -> WarmFirst:
	var first := WarmFirst.new()
	first.name = "WarmFirst"
	for path: String in canvas_shaders(under):
		first.add_canvas(ShaderCatalogue.shader_of(path))
	if mobile:
		first.add_view(SEPARATE_SCALE)
		first.add_view(1.0)
	return first


func add_canvas(shader: Shader) -> void:
	var item := ColorRect.new()
	item.material = MaterialLibrary.shaded(shader)
	item.size = Vector2(SIDE, SIDE)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	items.append(item)
	add_child(item)


func add_view(scale: float) -> void:
	var view := SubViewport.new()
	view.size = VIEW_SIDE
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderScale.choose(view, scale)
	var camera := Camera3D.new()
	camera.cull_mask = 0
	camera.environment = Environment.new()
	camera.current = true
	view.add_child(camera)
	views.append(view)
	add_child(view)


func shaders() -> Array[String]:
	var found: Array[String] = []
	for item: CanvasItem in items:
		var material := item.material as ShaderMaterial
		if material != null and material.shader != null:
			found.append(material.shader.resource_path)
	return found


func _ready() -> void:
	var low: float = get_viewport().get_visible_rect().size.y - SIDE
	for item: CanvasItem in items:
		(item as Control).position = Vector2(0.0, low)


func _process(_delta: float) -> void:
	FrameBudget.begin(&"render.warm_first")
	_frames += 1
	if _frames >= FRAMES:
		queue_free()
	FrameBudget.end(&"render.warm_first")
