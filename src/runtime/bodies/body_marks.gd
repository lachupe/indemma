class_name BodyMarks
extends RefCounted
# What is drawn on and around a figure's body rather than by it, moved out of EntityView (the architecture plan's
# phase 3): the rings at its feet (its tint, the target's, the bond's), the spirit's see-through material, and the
# layer over the body for a condition's tint and an affect's pulse, with the drips of bleeding. One per figure
# (EntityView.marks), holding the rings, the layer and the pulse; the materials stay the figure's own, since they
# are changed in place.

## The figure these are drawn on.
var view: EntityView
## Each mesh's own material and shadow setting while the figure is drawn as a spirit, by instance id.
var _solid: Dictionary[int, Array] = {}
var _ring_material: StandardMaterial3D
## The ring at the feet itself, hidden for a figure that does not matter to the player (set_ring_shown()).
var _ring_node: MeshInstance3D = null
## The target's ring (set_selected()) and the bond's (set_bond()).
var selection: MeshInstance3D
var bond_ring: MeshInstance3D
## The see-through layer drawn over the body for a condition's tint and an affect's pulse, and each
## mesh it lies on with the overlay that mesh had before, to be given back exactly: refresh_overlay().
var _overlay: StandardMaterial3D
var _overlaid: Dictionary[int, Array] = {}
## The pulse under way: its colour and how far it has risen, 0 to 1.
var _pulse_colour := Color(1.0, 1.0, 1.0, 0.0)
var _pulse_weight: float = 0.0
var _pulsing: Tween
## When a bleeding figure lets its next drop fall, in seconds on the ticks clock.
var bleed_at: float = 0.0

func _init(figure: EntityView) -> void:
	view = figure

## Whether `child` of the figure is one of these rings, which a new body keeps (EntityView.rebody()).
func owns(child: Node) -> bool:
	return child == selection or child == bond_ring

## The old body is gone (EntityView.rebody()): its ring's material and the meshes the layer lay on with it.
func forget_body() -> void:
	_ring_material = null
	_overlaid.clear()

## A flat ring at the feet, which is what actually identifies someone from the map camera.
func mark(tint: Color) -> void:
	if not view.stylised:
		return
	var ring := MeshInstance3D.new()
	# Thin and half seen through since 2026-10-09 (the user: "Keep, but subtler"): 0.34-0.46 was a bright disc under
	# every figure.
	var disc := ShapeLibrary.make_torus(0.38, 0.44, 16)
	ring.mesh = disc
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(tint, RING_ALPHA)
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 0.3
	ring.material_override = material
	ring.position.y = 0.04
	# A ring flat on the floor has no shadow to see, and drawing it into the shadow maps was one to two draw
	# calls a figure (archive: perf/figures-2026-10-02.md (git tag docs-archive-2026-10-21)).
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(ring)
	_ring_material = material
	_ring_node = ring

## How much of the ring's colour shows: half, so the floor reads through it.
const RING_ALPHA: float = 0.5

## Recolours the ring at the feet, which is how the view says someone has turned on you.
func set_ring_tint(tint: Color) -> void:
	if _ring_material == null:
		return
	_ring_material.albedo_color = Color(tint, RING_ALPHA)
	_ring_material.emission = tint

## Shows or hides the ring at the feet: only a figure that matters to the player wears one (RoomOccupants.ring_matters()).
func set_ring_shown(on: bool) -> void:
	if _ring_node != null:
		_ring_node.visible = on

## A second, brighter ring for the figure the player has picked out as a target.
func set_selected(on: bool) -> void:
	if on and selection == null:
		selection = MeshInstance3D.new()
		var disc := ShapeLibrary.make_torus(0.52, 0.58, 24)
		selection.mesh = disc
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.98, 0.94, 0.72)
		selection.material_override = material
		selection.position.y = 0.05
		view.add_child(selection)
	if selection != null:
		selection.visible = on

## Draws the figure as a spirit, or as its own solid self again. A spirit is a body that is not
## really standing there: the player travelling while no session is attached, before MMapper has
## said where the body is, or as a ghost sent ahead with Alt while the body stays put.
##
## Every mesh under the figure is given the same see-through material and gets its own back
## afterwards, so a pack model's textures are not lost and nothing needs rebuilding.
func set_spirit(on: bool) -> void:
	if view.spirit == on:
		return
	view.spirit = on
	var spirit_material: ShaderMaterial = MaterialLibrary.shaded(EntityView.SPIRIT_SHADER)
	for node: Node in view.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		# A carried torch's fire keeps burning (FireView): its flame is a quad its own shader turns to
		# the camera, which the spirit's material would leave a flat square.
		if mesh.get_parent() is FireView:
			continue
		if on:
			# Kept here rather than as metadata: most meshes have no override at all, and setting
			# a null meta erases it, which would leave them see-through for good.
			_solid[mesh.get_instance_id()] = [mesh.material_override, mesh.cast_shadow]
			mesh.material_override = spirit_material
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif _solid.has(mesh.get_instance_id()):
			var kept: Array = _solid[mesh.get_instance_id()]
			mesh.material_override = kept[0]
			mesh.cast_shadow = kept[1]
	if not on:
		_solid.clear()

## A brief wash of `colour` over the body and back to what it was: an affect taking hold or wearing
## off, a tunic shimmering. `colour`'s alpha is how strongly it shows at its height, and kept low.
## Only the see-through layer over the body changes, never the body's own materials, so nothing is
## left different once it has passed.
func pulse(colour: Color, rise: float = EntityView.PULSE_RISE, fall: float = EntityView.PULSE_FALL) -> void:
	if view.model == null or not is_instance_valid(view.model) or not view.is_inside_tree():
		return
	if _pulsing != null and _pulsing.is_valid():
		_pulsing.kill()
	_pulse_colour = colour
	_pulsing = view.create_tween()
	# From wherever a pulse under way had got to, so one on top of another does not blink off first.
	_pulsing.tween_method(_set_pulse, _pulse_weight, 1.0, rise).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pulsing.tween_method(_set_pulse, 1.0, 0.0, fall).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

func _set_pulse(weight: float) -> void:
	_pulse_weight = weight
	refresh_overlay()

## The colour the layer over the body has now: the conditions' tint, with the pulse under way over it.
func overlay_colour() -> Color:
	var base: Color = condition_tint()
	if _pulse_weight <= 0.0:
		return base
	var from: Color = base if base.a > 0.0 else Color(_pulse_colour, 0.0)
	return from.lerp(_pulse_colour, _pulse_weight)

## Lays the see-through layer over the body's meshes in overlay_colour(), or with nothing to show takes
## it off again, giving each mesh the overlay it had before.
func refresh_overlay() -> void:
	var colour: Color = overlay_colour()
	if colour.a < 0.004 or view.model == null or not is_instance_valid(view.model):
		lift_overlay()
		return
	if _overlay == null:
		_overlay = StandardMaterial3D.new()
		_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.albedo_color = colour
	if not _overlaid.is_empty():
		return
	for node: Node in view.model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		# A carried torch's flame is its own shader's quad (see set_spirit()).
		if mesh.get_parent() is FireView:
			continue
		_overlaid[mesh.get_instance_id()] = [mesh, mesh.material_overlay]
		mesh.material_overlay = _overlay

func lift_overlay() -> void:
	for id: int in _overlaid:
		var kept: Array = _overlaid[id]
		if is_instance_valid(kept[0]):
			var kept_mesh: MeshInstance3D = kept[0]
			kept_mesh.material_overlay = kept[1]
	_overlaid.clear()

## A bleeding figure lets a small dark drop fall from its middle to the floor every so often
## (BLEED_EVERY). Not while a camera looks out through its eyes, nor while it is hidden.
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
	drip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drip.position = Vector3(randf_range(-0.12, 0.12), view.figure_height() * 0.5, randf_range(-0.06, 0.1))
	view.add_child(drip)
	var fall: Tween = drip.create_tween()
	fall.tween_property(drip, "position:y", 0.02, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(drip, "scale", Vector3(1.6, 0.2, 1.6), 0.5)
	fall.tween_callback(drip.queue_free)

## Marks the figure as one of the player's own: a third ring, outside the tint's and the target's. Kept through
## a change of body (rebody()).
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

## The ring's colour now: the danger colour while in peril, else the bond's.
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
		bond_ring.mesh = TorusMesh.new()
		bond_ring.position.y = 0.045
		view.add_child(bond_ring)
	var ring: Vector2 = EntityView.BOND_RING_PICKED if view.bond == EntityView.Bond.PICKED or view.peril else EntityView.BOND_RING
	var disc: TorusMesh = bond_ring.mesh
	disc.inner_radius = ring.x
	disc.outer_radius = ring.y
	disc.rings = 24
	bond_ring.material_override = MaterialLibrary.standard(bond_colour(), 1.0, MaterialLibrary.UNSHADED)
	bond_ring.visible = true

## Records that MUME says `name` took hold on this figure (or was renewed), or with `on` false that it
## ended, and shows what lasts of it: a condition's tint (CONDITION_TINTS), the drips of bleeding, the
## hold of entangled (HELD_STILL). See `affects`.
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
		# Caught mid-swing: the webs stop it where it is.
		view.actions.cut()
		view.actions.resume()
	refresh_overlay()

## Forgets everything MUME said was on the figure, and takes its tint away: a death, or the link gone.
func clear_affects() -> void:
	if view.affects.is_empty():
		return
	view.affects.clear()
	bleed_at = 0.0
	refresh_overlay()

## The lasting tint the figure's conditions call for, the most opaque of them setting how strong it is;
## transparent with none.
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

## Whether a pulse is under way.
func pulsing() -> bool:
	return _pulsing != null and _pulsing.is_running()

## Whether the layer is over the body now.
func overlaid() -> bool:
	return not _overlaid.is_empty()
