class_name FireView
extends Node3D

# A fire that burns: the flame of a torch, a hearth, a campfire, a brazier or a candle, and a torch
# carried in the hand.
#
# Every flame was an emissive cone standing still, which from the map read as an orange traffic cone
# and in first person as a lamp. This is the fire itself: a flame made in its shader (fire.gdshader) on
# a quad turned to the camera, two tongues licking upwards and torn by rising noise; sparks drifting up
# off it and dying out; a thin smoke over a hearth, a campfire or a brazier; and a soft glow round it
# that shows in the dark and all but vanishes by day.
#
# It gives no light. A real light per fire would run into the Compatibility renderer's limits (32 in a
# frame, 8 on a mesh) and flicker as lights are dropped, which is what made the underground lamps "way
# too obvious" before they were taken out; the glow is only drawn, and it does not flicker. The flames
# move, as flames do. Everything is kept small and dies out with distance, so a view reading the map is
# not carpeted with sparks and smoke, and the materials are shared, so fires of one kind batch.
#
# Built at its base: the node stands where the fire burns, on the logs or in the torch's head, and the
# flame rises from there.

const FLAME_SHADER: Shader = preload("res://src/runtime/world/shaders/fire.gdshader")

## What each kind of fire has: how many sparks and wisps of smoke, how strong its glow and how wide
## as a share of the flame, how fast its flame moves and how much of it is core. A candle is a still
## little flame; a campfire throws sparks and smokes.
const KINDS: Dictionary = {
	"candle": {"sparks": 0, "smoke": 0, "glow": 0.1, "halo": 3.0, "speed": 1.7, "body": 1.4},
	"torch": {"sparks": 5, "smoke": 0, "glow": 0.12, "halo": 2.4, "speed": 1.35, "body": 1.0},
	"hearth": {"sparks": 7, "smoke": 4, "glow": 0.13, "halo": 2.2, "speed": 1.0, "body": 0.9},
	"campfire": {"sparks": 10, "smoke": 6, "glow": 0.14, "halo": 2.2, "speed": 0.95, "body": 0.85},
	"brazier": {"sparks": 7, "smoke": 3, "glow": 0.12, "halo": 2.2, "speed": 1.1, "body": 0.95},
}
const FLAME_REACH: float = 110.0
const SPARK_REACH: float = 45.0
const SMOKE_REACH: float = 60.0
const GLOW_REACH: float = 70.0

const EMITTERS: StringName = &"fire_emitters"
const EMITTER_MARGIN: float = 32.0
const EYE_STEP: float = 4.0
const FOLLOW_MSEC: int = 500

static var _flames: Dictionary[String, ShaderMaterial] = {}
static var _quad: QuadMesh
static var _dots: Dictionary[String, QuadMesh] = {}
static var _soft: Dictionary[bool, GradientTexture2D] = {}
static var _spark_material: StandardMaterial3D
static var _smoke_material: StandardMaterial3D
static var _glow_materials: Dictionary[String, StandardMaterial3D] = {}
static var _spark_ramp: Gradient
static var _smoke_ramp: Gradient
static var _smoke_growth: Curve

## What kind of fire this is, one of KINDS, and the flame's size.
var kind: String = "torch"
var flame_size := Vector2.ONE

## A fire of `kind` whose flame is `width` across and `height` tall, its base at the node's origin.
static func make(fire_kind: String, width: float, height: float) -> FireView:
	var fire := FireView.new()
	fire.build(fire_kind, width, height)
	return fire

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for fire_kind: String in KINDS:
		drawn.append({"piece": make(fire_kind, 1.0, 1.0)})
	return drawn

class Follow extends RefCounted:
	var _followed_at := Vector3.INF
	var _followed_msec: int = 0

	func follow(eye: Camera3D) -> void:
		if eye == null:
			return
		var at: Vector3 = eye.global_position
		var now: int = Time.get_ticks_msec()
		if now - _followed_msec < FOLLOW_MSEC and at.distance_squared_to(_followed_at) < EYE_STEP * EYE_STEP:
			return
		_followed_at = at
		_followed_msec = now
		var seen: Viewport = eye.get_viewport()
		for node: Node in eye.get_tree().get_nodes_in_group(EMITTERS):
			var emitter := node as CPUParticles3D
			if emitter.get_viewport() != seen:
				continue
			var near: bool = emitter.global_position.distance_to(at) <= emitter.visibility_range_end + EMITTER_MARGIN
			if near == emitter.visible:
				continue
			emitter.visible = near
			if near:
				emitter.restart()

func build(fire_kind: String, width: float, height: float) -> void:
	kind = fire_kind if KINDS.has(fire_kind) else "torch"
	flame_size = Vector2(width, height)
	name = "Fire"
	if SoundMarks.FIRES.has(kind):
		add_to_group(SoundMarks.FIRES[kind])
	var spec: Dictionary = KINDS[kind]
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	flame.mesh = quad()
	flame.material_override = flame_material(kind)
	flame.scale = Vector3(width, height, 1.0)
	DrawReach.none(flame)
	DrawReach.camera_end(flame, FLAME_REACH)
	add_child(flame)
	if TypedRead.num(spec, "glow") > 0.0:
		add_glow(width * TypedRead.num(spec, "halo"), height * 0.35, TypedRead.num(spec, "glow"))
	if TypedRead.int_of(spec, "sparks") > 0:
		add_sparks(TypedRead.int_of(spec, "sparks"), width, height)
	if TypedRead.int_of(spec, "smoke") > 0:
		add_smoke(TypedRead.int_of(spec, "smoke"), width, height)

## A soft, still halo round the flame, added to what is behind it: plain in the dark, all but
## invisible by day. It does not pulse; a flicker of light was what the user disliked underground.
func add_glow(across: float, at: float, strength: float) -> void:
	var glow := MeshInstance3D.new()
	glow.name = "Glow"
	glow.mesh = MaterialLibrary.shapes().quad(Vector2(across, across))
	glow.material_override = glow_material(strength)
	glow.position = Vector3(0.0, at, 0.0)
	DrawReach.none(glow)
	DrawReach.camera_end(glow, GLOW_REACH)
	add_child(glow)

func add_sparks(count: int, width: float, height: float) -> void:
	var sparks := CPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.amount = count
	sparks.lifetime = 1.3
	sparks.preprocess = 1.3
	sparks.randomness = 0.6
	sparks.local_coords = false
	sparks.position = Vector3(0.0, height * 0.3, 0.0)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = width * 0.22
	sparks.direction = Vector3.UP
	sparks.spread = 22.0
	sparks.initial_velocity_min = height * 0.9
	sparks.initial_velocity_max = height * 1.8
	sparks.gravity = Vector3(0.0, -height * 0.25, 0.0)
	sparks.damping_min = height * 0.4
	sparks.damping_max = height * 0.9
	sparks.scale_amount_min = 0.6
	sparks.scale_amount_max = 1.0
	sparks.color_ramp = spark_ramp()
	sparks.mesh = dot(maxf(width * 0.08, 0.02))
	sparks.material_override = spark_material()
	DrawReach.none(sparks)
	DrawReach.camera_end(sparks, SPARK_REACH)
	sparks.add_to_group(EMITTERS)
	add_child(sparks)

func add_smoke(count: int, width: float, height: float) -> void:
	var smoke := CPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.amount = count
	smoke.lifetime = 3.6
	smoke.preprocess = 3.6
	smoke.randomness = 0.5
	smoke.local_coords = false
	smoke.position = Vector3(0.0, height * 0.85, 0.0)
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = width * 0.18
	smoke.direction = Vector3.UP
	smoke.spread = 10.0
	smoke.initial_velocity_min = height * 0.35
	smoke.initial_velocity_max = height * 0.6
	smoke.gravity = Vector3(0.0, height * 0.04, 0.0)
	smoke.damping_min = 0.05
	smoke.damping_max = 0.15
	smoke.scale_amount_min = 0.75
	smoke.scale_amount_max = 1.25
	smoke.scale_amount_curve = smoke_growth()
	smoke.angle_min = -180.0
	smoke.angle_max = 180.0
	smoke.angular_velocity_min = -12.0
	smoke.angular_velocity_max = 12.0
	smoke.color_ramp = smoke_ramp()
	smoke.mesh = dot(width * 1.2)
	smoke.material_override = smoke_material()
	DrawReach.none(smoke)
	DrawReach.camera_end(smoke, SMOKE_REACH)
	smoke.add_to_group(EMITTERS)
	add_child(smoke)

# -- Shared pieces ----------------------------------------------------------------------------------

## A unit quad standing on its lower edge, the flame's.
static func quad() -> QuadMesh:
	if _quad == null:
		_quad = ShapeLibrary.make_quad(Vector2.ONE, Vector3(0.0, 0.5, 0.0))
	return _quad

## A square quad round its middle, `across` wide, a spark's or a wisp's; one per size, shared.
static func dot(across: float) -> QuadMesh:
	var key: String = "%.3f" % across
	if not _dots.has(key):
		var made := ShapeLibrary.make_quad(Vector2(across, across))
		_dots[key] = made
	return _dots[key]

static func flame_material(fire_kind: String) -> ShaderMaterial:
	if _flames.has(fire_kind):
		return _flames[fire_kind]
	var spec: Dictionary = KINDS[fire_kind]
	var material := ShaderMaterial.new()
	material.shader = FLAME_SHADER
	material.set_shader_parameter("speed", TypedRead.num(spec, "speed"))
	material.set_shader_parameter("body", TypedRead.num(spec, "body"))
	_flames[fire_kind] = material
	return material

## A round spot, bright in the middle and fading to nothing at its rim, for sparks, smoke and glow: its alpha falls
## straight from 1 to 0. One `added` to what is behind it (the sparks, the glow) falls as the power 2.2 of that on
## Forward+ and Mobile, which add in linear space: a straight fall added there is a far wider, brighter halo than
## Compatibility's, which adds in sRGB, and the power brings it back to Compatibility's over the dark.
static func soft_spot(added: bool = false) -> GradientTexture2D:
	var curved: bool = added and not RenderPath.srgb_output()
	if not _soft.has(curved):
		var fade := Gradient.new()
		fade.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		if curved:
			for k: int in range(1, 10):
				fade.add_point(k / 10.0, Color(1.0, 1.0, 1.0, pow(1.0 - k / 10.0, 2.2)))
		else:
			fade.add_point(0.45, Color(1.0, 1.0, 1.0, 0.55))
		var spot := GradientTexture2D.new()
		spot.gradient = fade
		spot.fill = GradientTexture2D.FILL_RADIAL
		spot.fill_from = Vector2(0.5, 0.5)
		spot.fill_to = Vector2(0.5, 0.0)
		spot.width = 64
		spot.height = 64
		_soft[curved] = spot
	return _soft[curved]

static func spark_material() -> StandardMaterial3D:
	if _spark_material == null:
		_spark_material = StandardMaterial3D.new()
		_spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spark_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_spark_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_spark_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_spark_material.vertex_color_use_as_albedo = true
		# The ramp is in sRGB: without this Forward+ and Mobile take it as linear, paler (a no-op on Compatibility).
		_spark_material.vertex_color_is_srgb = true
		_spark_material.albedo_texture = soft_spot(true)
		_spark_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return _spark_material

static func smoke_material() -> StandardMaterial3D:
	if _smoke_material == null:
		_smoke_material = StandardMaterial3D.new()
		_smoke_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_smoke_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_smoke_material.vertex_color_use_as_albedo = true
		# The ramp is in sRGB: without this Forward+ and Mobile take its grey as linear, near white.
		_smoke_material.vertex_color_is_srgb = true
		_smoke_material.albedo_texture = soft_spot()
		_smoke_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return _smoke_material

## The halo's material at a strength, one per strength so that fires of a kind share it.
static func glow_material(strength: float) -> StandardMaterial3D:
	var key: String = "%.2f" % strength
	if _glow_materials.has(key):
		return _glow_materials[key]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = Color(1.0, 0.52, 0.18, strength)
	if not RenderPath.srgb_output():
		# Added in linear space, the strength goes into the colour, which is turned linear, rather than the alpha,
		# which is not: over the dark the halo then adds what Compatibility's does (soft_spot()).
		material.albedo_color = Color(strength, 0.52 * strength, 0.18 * strength, 1.0)
	material.albedo_texture = soft_spot(true)
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_glow_materials[key] = material
	return material

## A spark goes from yellow-white to orange to a dying red, and out.
static func spark_ramp() -> Gradient:
	if _spark_ramp == null:
		_spark_ramp = Gradient.new()
		_spark_ramp.set_color(0, Color(1.0, 0.86, 0.5, 1.0))
		_spark_ramp.set_color(1, Color(0.7, 0.14, 0.03, 0.0))
		_spark_ramp.add_point(0.35, Color(1.0, 0.55, 0.15, 0.9))
	return _spark_ramp

## A wisp of smoke comes in from nothing, greys and thins out: a muted grey-brown, never black.
static func smoke_ramp() -> Gradient:
	if _smoke_ramp == null:
		_smoke_ramp = Gradient.new()
		_smoke_ramp.set_color(0, Color(0.32, 0.3, 0.28, 0.0))
		_smoke_ramp.set_color(1, Color(0.46, 0.45, 0.44, 0.0))
		# Blended in linear space (Forward+, Mobile) a wisp over the dark shows about twice as thick as blended in
		# sRGB (Compatibility), so there it is half as opaque.
		var thick: float = 1.0 if RenderPath.srgb_output() else 0.5
		_smoke_ramp.add_point(0.18, Color(0.3, 0.29, 0.27, 0.24 * thick))
		_smoke_ramp.add_point(0.6, Color(0.4, 0.39, 0.38, 0.12 * thick))
	return _smoke_ramp

## A wisp spreads as it rises.
static func smoke_growth() -> Curve:
	if _smoke_growth == null:
		_smoke_growth = Curve.new()
		_smoke_growth.add_point(Vector2(0.0, 0.35))
		_smoke_growth.add_point(Vector2(1.0, 1.0))
	return _smoke_growth
