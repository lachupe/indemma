class_name BodyMarks
extends RefCounted

var view: EntityView
var _solid: Dictionary[int, Array] = {}
var target_ring: MeshInstance3D
var chosen_ring: MeshInstance3D
var bond_ring: MeshInstance3D
var _overlay: StandardMaterial3D
var _overlaid: Dictionary[int, Array] = {}
var _pulse_colour := Color(1.0, 1.0, 1.0, 0.0)
var _pulse_weight: float = 0.0
var _pulsing: Tween
var bleed_at: float = 0.0
var shell_allowed: bool = true
var _laid: Material = null
var _hover: Material = null
var _shell_shown: String = ""
var _shell_weight: float = 0.0
var _shelling: Tween

const TARGET_COLOUR := Color(0.92, 0.16, 0.12)
const CHOSEN_COLOUR := Color(0.25, 0.58, 1.0)
const CHOSEN_RING := Vector2(0.77, 0.82)
const CHOSEN_DASHES: int = 10
const SHELL_SHADER: Shader = preload("res://src/runtime/world/shaders/body_shell.gdshader")
const SHELL_ORDER: PackedStringArray = ["sanctuary", "armour", "shield"]
const SHELLS: Dictionary[String, Dictionary] = {
	"sanctuary": {"colour": Color(0.94, 0.95, 0.98), "strength": 0.6, "grow": 0.03},
	"armour": {"colour": Color(0.6, 0.74, 0.95), "strength": 0.32, "grow": 0.022},
	"shield": {"colour": Color(0.78, 0.84, 0.98), "strength": 0.28, "grow": 0.015},
}
const SHELL_STEPS: int = 4
const SHELL_IN: float = 0.6
const SHELL_OUT: float = 0.5
## A prop's overlay under its highlight, kept on the mesh while the highlight lies over it.
const UNDER_HIGHLIGHT: StringName = &"under_highlight"

func _init(figure: EntityView) -> void:
	view = figure

func owns(child: Node) -> bool:
	return child == target_ring or child == chosen_ring or child == bond_ring

func forget_body() -> void:
	_overlaid.clear()
	_laid = null
	_hover = null

func set_targeted(on: bool) -> void:
	if on and target_ring == null:
		var disc := ShapeLibrary.make_torus(0.46, 0.62, 24)
		target_ring = pick_ring(disc, TARGET_COLOUR, 0.05)
	if target_ring != null:
		target_ring.visible = on

func set_chosen(on: bool) -> void:
	if on and chosen_ring == null:
		chosen_ring = pick_ring(dashed_ring(), CHOSEN_COLOUR, 0.055)
	if chosen_ring != null:
		chosen_ring.visible = on

func pick_ring(mesh: Mesh, colour: Color, lift: float) -> MeshInstance3D:
	var ring: MeshInstance3D = ring_piece(mesh, colour)
	ring.position.y = lift
	view.add_child(ring)
	return ring

static func ring_piece(mesh: Mesh, colour: Color) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	ring.mesh = mesh
	ring.material_override = MaterialLibrary.standard(colour, 1.0, MaterialLibrary.UNSHADED)
	return ring

static func dashed_ring() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var step: float = TAU / float(CHOSEN_DASHES * 2)
	for dash: int in range(CHOSEN_DASHES):
		for half: int in range(2):
			var from: float = step * (float(dash * 2) + float(half) * 0.5)
			var near := Vector3(cos(from), 0.0, sin(from))
			var far := Vector3(cos(from + step * 0.5), 0.0, sin(from + step * 0.5))
			for corner: Vector3 in [near * CHOSEN_RING.x, near * CHOSEN_RING.y, far * CHOSEN_RING.y,
					near * CHOSEN_RING.x, far * CHOSEN_RING.y, far * CHOSEN_RING.x]:
				tool.add_vertex(corner)
	return GpuReadback.made(tool)

func refresh_equipment() -> void:
	if view.spirit:
		set_spirit(false)
		set_spirit(true)
	if overlaid():
		lift_overlay()
		refresh_overlay()
	view.fader.refresh()

func set_spirit(on: bool) -> void:
	if view.spirit == on:
		return
	view.spirit = on
	view.fader.lift_veil()
	var spirit_material: ShaderMaterial = MaterialLibrary.shaded(EntityView.SPIRIT_SHADER)
	for node: Node in view.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.get_parent() is FireView or owns(mesh):
			continue
		if on:
			_solid[mesh.get_instance_id()] = [mesh.material_override, mesh.cast_shadow]
			mesh.material_override = spirit_material
			DrawReach.none(mesh)
		elif _solid.has(mesh.get_instance_id()):
			var kept: Array = _solid[mesh.get_instance_id()]
			mesh.material_override = kept[0]
			DrawReach.put_back(mesh, kept[1])
	if not on:
		_solid.clear()
		view.fader.lay_veil()

func pulse(colour: Color, rise: float = EntityView.PULSE_RISE, fall: float = EntityView.PULSE_FALL) -> void:
	if view.model == null or not is_instance_valid(view.model) or not view.is_inside_tree():
		return
	if _pulsing != null and _pulsing.is_valid():
		_pulsing.kill()
	_pulse_colour = colour
	_pulsing = view.create_tween()
	_pulsing.tween_method(_set_pulse, _pulse_weight, 1.0, rise).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pulsing.tween_method(_set_pulse, 1.0, 0.0, fall).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

func _set_pulse(weight: float) -> void:
	_pulse_weight = weight
	refresh_overlay()

func overlay_colour() -> Color:
	var base: Color = condition_tint()
	if _pulse_weight <= 0.0:
		return base
	var from: Color = base if base.a > 0.0 else Color(_pulse_colour, 0.0)
	return from.lerp(_pulse_colour, _pulse_weight)

func shell_kind() -> String:
	for kind: String in SHELL_ORDER:
		if view.affects.has(kind):
			return kind
	return ""

func set_shell_allowed(on: bool) -> void:
	if on == shell_allowed:
		return
	shell_allowed = on
	_fade_shell()

func shell_step() -> int:
	return roundi(_shell_weight * SHELL_STEPS)

func shell_material() -> ShaderMaterial:
	var step: int = shell_step()
	if step <= 0 or _shell_shown.is_empty():
		return null
	var spec: Dictionary = SHELLS[_shell_shown]
	var share: float = float(step) / SHELL_STEPS
	var strength: float = spec.get("strength", 0.0)
	var grow: float = spec.get("grow", 0.0)
	return MaterialLibrary.shaded_with(SHELL_SHADER, {"colour": spec.get("colour", Color.WHITE), "strength": strength * share,
		"grow": grow * (0.5 + 0.5 * share)})

func _fade_shell() -> void:
	var wanted: String = shell_kind() if shell_allowed else ""
	if not wanted.is_empty():
		_shell_shown = wanted
	var goal: float = 0.0 if wanted.is_empty() else 1.0
	if _shelling != null and _shelling.is_valid():
		_shelling.kill()
	if not view.is_inside_tree() or is_equal_approx(goal, _shell_weight):
		_shell_weight = goal
		refresh_overlay()
		return
	_shelling = view.create_tween()
	_shelling.tween_method(_set_shell, _shell_weight, goal, SHELL_IN if goal > 0.0 else SHELL_OUT)

func _set_shell(weight: float) -> void:
	var before: int = shell_step()
	_shell_weight = weight
	if shell_step() != before:
		refresh_overlay()

func set_hover(mat: Material) -> void:
	if _hover == mat:
		return
	_hover = mat
	refresh_overlay()

static func highlight_prop(mesh: MeshInstance3D, mat: Material) -> void:
	if not mesh.has_meta(UNDER_HIGHLIGHT):
		mesh.set_meta(UNDER_HIGHLIGHT, [mesh.material_overlay])
	mesh.material_overlay = mat

static func lift_prop(mesh: MeshInstance3D, ours: Material) -> void:
	if not mesh.has_meta(UNDER_HIGHLIGHT):
		return
	if mesh.material_overlay == ours:
		mesh.material_overlay = prop_overlay_under(mesh)
	mesh.remove_meta(UNDER_HIGHLIGHT)

static func prop_overlay_under(shape: GeometryInstance3D) -> Material:
	var under: Array = shape.get_meta(UNDER_HIGHLIGHT)
	return under[0]

## The overlay a prop wears of its own, a highlight over it or not.
static func prop_overlay(shape: GeometryInstance3D) -> Material:
	return prop_overlay_under(shape) if shape.has_meta(UNDER_HIGHLIGHT) else shape.material_overlay

static func coat_prop(shape: GeometryInstance3D, mat: Material) -> void:
	if shape.has_meta(UNDER_HIGHLIGHT):
		shape.set_meta(UNDER_HIGHLIGHT, [mat])
	else:
		shape.material_overlay = mat

func layer() -> Material:
	var colour: Color = overlay_colour()
	var shell: ShaderMaterial = shell_material()
	if colour.a < 0.004:
		if shell == null:
			return _hover
		if _hover == null:
			return shell
		var combo_raw: Variant = shell.duplicate()
		if combo_raw is ShaderMaterial:
			var combo: ShaderMaterial = combo_raw
			combo.next_pass = _hover
			return combo
		return shell
	if _overlay == null:
		_overlay = tint_material()
	_overlay.albedo_color = colour
	if shell != null and _hover != null:
		var layered_raw: Variant = shell.duplicate()
		if layered_raw is ShaderMaterial:
			var layered: ShaderMaterial = layered_raw
			layered.next_pass = _hover
			_overlay.next_pass = layered
		else:
			_overlay.next_pass = shell
	else:
		_overlay.next_pass = shell if shell != null else _hover
	return _overlay

static func tint_material() -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return made

func refresh_overlay() -> void:
	var drawn: Material = layer()
	if drawn == null or view.model == null or not is_instance_valid(view.model):
		lift_overlay()
		return
	if not _overlaid.is_empty() and drawn == _laid:
		return
	for node: Node in view.model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.get_parent() is FireView:
			continue
		if not _overlaid.has(mesh.get_instance_id()):
			_overlaid[mesh.get_instance_id()] = [mesh, mesh.material_overlay]
		mesh.material_overlay = drawn
	_laid = drawn

func lift_overlay() -> void:
	for id: int in _overlaid:
		var kept: Array = _overlaid[id]
		if is_instance_valid(kept[0]):
			var kept_mesh: MeshInstance3D = kept[0]
			kept_mesh.material_overlay = kept[1]
	_overlaid.clear()
	_laid = null

func bleed() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < bleed_at:
		return
	bleed_at = now + randf_range(EntityView.BLEED_EVERY.x, EntityView.BLEED_EVERY.y)
	if view.first_person or not view.is_visible_in_tree() or view.model == null:
		return
	var drip := MeshInstance3D.new()
	drip.name = "Drip"
	var drop := ShapeLibrary.make_sphere(0.025, 0.06, 6, 3)
	drip.mesh = drop
	drip.material_override = MaterialLibrary.standard(EntityView.DRIP_COLOUR, 1.0, MaterialLibrary.UNSHADED)
	DrawReach.none(drip)
	drip.position = Vector3(randf_range(-0.12, 0.12), view.figure_height() * 0.5, randf_range(-0.06, 0.1))
	view.add_child(drip)
	var fall: Tween = drip.create_tween()
	fall.tween_property(drip, "position:y", 0.02, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(drip, "scale", Vector3(1.6, 0.2, 1.6), 0.5)
	fall.tween_callback(drip.queue_free)

func set_bond(kind: EntityView.Bond) -> void:
	if kind == view.bond:
		return
	view.bond = kind
	_show_bond()

func set_peril(on: bool) -> void:
	if on == view.peril:
		return
	view.peril = on
	_show_bond()

func bond_colour() -> Color:
	return EntityView.PERIL_COLOUR if view.peril else EntityView.BOND_COLOURS[view.bond]

func _show_bond() -> void:
	if view.bond == EntityView.Bond.NONE and not view.peril:
		if bond_ring != null:
			bond_ring.visible = false
		return
	if bond_ring == null:
		bond_ring = MeshInstance3D.new()
		bond_ring.name = "Bond"
		bond_ring.position.y = 0.045
		view.add_child(bond_ring)
	var ring: Vector2 = EntityView.BOND_RING_PICKED if view.bond == EntityView.Bond.PICKED or view.peril else EntityView.BOND_RING
	bond_ring.mesh = MaterialLibrary.shapes().torus(ring.x, ring.y, 24)
	bond_ring.material_override = MaterialLibrary.standard(Color(bond_colour(), EntityView.BOND_ALPHA), 1.0,
		MaterialLibrary.UNSHADED | MaterialLibrary.ALPHA)
	bond_ring.visible = true

func set_affect(name: String, on: bool) -> void:
	if name.is_empty():
		return
	if on:
		view.affects[name] = Time.get_ticks_msec() / 1000.0
		if name == "bleeding" and bleed_at <= 0.0:
			bleed_at = Time.get_ticks_msec() / 1000.0 + randf_range(0.2, EntityView.BLEED_EVERY.x)
	elif view.affects.has(name):
		view.affects.erase(name)
		if name == "bleeding":
			bleed_at = 0.0
	else:
		return
	if name == "entangled" and on and view.actions.acting in EntityView.HELD_STILL:
		view.actions.cut()
		view.actions.resume()
	if name in SHELL_ORDER:
		_fade_shell()
	else:
		refresh_overlay()

func clear_affects() -> void:
	if view.affects.is_empty():
		return
	view.affects.clear()
	bleed_at = 0.0
	_fade_shell()

func condition_tint() -> Color:
	var tint := Color(0.0, 0.0, 0.0, 0.0)
	for name: String in view.affects:
		if not EntityView.CONDITION_TINTS.has(name):
			continue
		var colour: Color = EntityView.CONDITION_TINTS[name]
		if tint.a <= 0.0:
			tint = colour
		else:
			tint = Color(tint.lerp(colour, 0.5), maxf(tint.a, colour.a))
	return tint

func pulsing() -> bool:
	return _pulsing != null and _pulsing.is_running()

func overlaid() -> bool:
	return not _overlaid.is_empty()

static func warm_drawn() -> Array[Dictionary]:
	return [{"material": MaterialLibrary.shaded(EntityView.SPIRIT_SHADER), "on": [ShaderWarmup.ON_FIGURES]},
		{"material": MaterialLibrary.shaded(SHELL_SHADER), "on": [ShaderWarmup.ON_FIGURES]},
		{"material": tint_material(), "on": [ShaderWarmup.ON_FIGURES]},
		{"piece": ring_piece(dashed_ring(), CHOSEN_COLOUR)}]
