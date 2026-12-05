class_name FxShow
extends Node3D

const GLOW_SHADER: Shader = preload("res://src/runtime/world/shaders/fx_glow.gdshader")
const RING_SHADER: Shader = preload("res://src/runtime/world/shaders/fx_ring.gdshader")
const BEAM_SHADER: Shader = preload("res://src/runtime/world/shaders/fx_beam.gdshader")

const LOOKS: PackedStringArray = ["gather", "release", "fizzle", "backfire", "fireball", "darts", "bolt", "flame", "grasp",
	"heal", "sparks"]
const CARRIERS: PackedStringArray = ["fireball", "darts", "bolt", "flame", "grasp"]
const AFTER: Dictionary[String, float] = {"release": 0.45, "fizzle": 0.9, "backfire": 0.6, "fireball": 0.75, "darts": 0.3,
	"bolt": 0.2, "flame": 0.6, "grasp": 0.35, "heal": 1.6, "sparks": 0.5}
const FLIGHT: Dictionary[String, float] = {"fireball": 0.3, "darts": 0.22}
const DARTS: int = 3
const DART_GAP: float = 0.05
const FLAMES: int = 4
const LET_GO: float = 0.2
const CUT: float = 0.1
const STRIP_QUADS: int = 24
const MUTED_FIRE: Dictionary = {"core": Color(0.86, 0.68, 0.5), "flame": Color(0.66, 0.38, 0.22), "tip": Color(0.42, 0.22, 0.15),
	"intensity": 0.72, "speed": 1.2, "body": 0.85}
const SCORCH := Color(0.2, 0.17, 0.15)
const FIZZLE_GREY := Color(0.64, 0.64, 0.64)

var cue: String = ""
var look: String = ""
var colour: Color = Color.WHITE
var size: float = 1.0
var share: float = 1.0
var caster: EntityView = null
var target: EntityView = null
var point: Vector3 = Vector3.ZERO
var started: float = 0.0
var lands_at: float = 0.0
var until: float = 0.0
var priority: int = 0
var live: bool = false
var let_go_at: float = -1.0

var glow := MeshInstance3D.new()
var ring := MeshInstance3D.new()
var beam_a := MeshInstance3D.new()
var beam_b := MeshInstance3D.new()
var beam_c := MeshInstance3D.new()
var flames: Array[MeshInstance3D] = []
var sparks := CPUParticles3D.new()
var puffs := CPUParticles3D.new()
var _from: Vector3 = Vector3.ZERO
var _now: float = 0.0
var _thrown: Dictionary[String, bool] = {}

func _init() -> void:
	name = "FxShow"
	for piece: MeshInstance3D in [glow, ring]:
		piece.mesh = FireView.dot(1.0)
	var shared_strip: ArrayMesh = strip()
	for piece: MeshInstance3D in [beam_a, beam_b, beam_c]:
		piece.mesh = shared_strip
		piece.material_override = _material(BEAM_SHADER)
	glow.material_override = _material(GLOW_SHADER)
	ring.material_override = _material(RING_SHADER)
	for index: int in range(FLAMES):
		var flame := MeshInstance3D.new()
		flame.mesh = FireView.quad()
		flame.material_override = MaterialLibrary.shaded_with(FireView.FLAME_SHADER, MUTED_FIRE)
		flames.append(flame)
	for piece: MeshInstance3D in pieces():
		DrawReach.none(piece)
		piece.visible = false
		add_child(piece)
	_particles(sparks, FireView.spark_material())
	_particles(puffs, FireView.smoke_material())
	visible = false

func pieces() -> Array[MeshInstance3D]:
	var all: Array[MeshInstance3D] = [glow, ring, beam_a, beam_b, beam_c]
	all.append_array(flames)
	return all

static func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _particles(dots: CPUParticles3D, material: Material) -> void:
	dots.one_shot = true
	dots.emitting = false
	dots.explosiveness = 1.0
	dots.local_coords = false
	dots.mesh = FireView.dot(0.05)
	dots.material_override = material
	dots.color_ramp = Gradient.new()
	DrawReach.none(dots)
	add_child(dots)

static func strip() -> ArrayMesh:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for step: int in range(STRIP_QUADS + 1):
		var z: float = float(step) / STRIP_QUADS
		points.append(Vector3(-0.5, 0.0, z))
		points.append(Vector3(0.5, 0.0, z))
		uvs.append(Vector2(0.0, z))
		uvs.append(Vector2(1.0, z))
		if step < STRIP_QUADS:
			var at: int = step * 2
			indices.append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.custom_aabb = AABB(Vector3(-2.0, -2.0, -1.0), Vector3(4.0, 4.0, 3.0))
	return made

func begin(now: float) -> void:
	live = true
	visible = true
	let_go_at = -1.0
	_thrown.clear()
	started = now
	_now = now
	if look == "gather":
		until = INF
	elif look in CARRIERS:
		until = maxf(lands_at, now) + float(AFTER[look])
	else:
		until = now + float(AFTER.get(look, 0.5))
	_from = hands_of(caster) if caster != null else point

func let_go(now: float) -> void:
	if live and let_go_at < 0.0:
		let_go_at = now
		until = now + LET_GO

func cut(now: float) -> void:
	until = minf(until, now + CUT)

func stop() -> void:
	live = false
	visible = false
	caster = null
	target = null
	for piece: MeshInstance3D in pieces():
		piece.visible = false
	for dots: CPUParticles3D in [sparks, puffs]:
		dots.restart()
		dots.emitting = false

static func hands_of(view: EntityView) -> Vector3:
	var right: Vector3 = CombatBlows.hand_of(view)
	var skeleton: Skeleton3D = view.skeleton
	if skeleton != null and is_instance_valid(skeleton):
		var bone: int = skeleton.find_bone("LeftHand")
		if bone >= 0:
			var left: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
			if left.distance_to(right) < height_of(view) * 0.35:
				return (left + right) * 0.5
			return left if reach_of(view, left) > reach_of(view, right) else right
	return right

static func reach_of(view: EntityView, hand: Vector3) -> float:
	var out: Vector3 = hand - view.global_position
	return Vector2(out.x, out.z).length() + out.y

static func height_of(view: EntityView) -> float:
	var height: float = view.figure_height() * view.global_transform.basis.get_scale().y
	return height if height > 0.1 else 1.8

static func chest_of(view: EntityView) -> Vector3:
	return view.global_position + Vector3.UP * height_of(view) * 0.62

func _alive(view: EntityView) -> bool:
	return view != null and is_instance_valid(view) and view.is_inside_tree()

static func struck_at(view: EntityView, from: Vector3) -> Vector3:
	var chest: Vector3 = chest_of(view)
	var toward := Vector3(from.x - chest.x, 0.0, from.z - chest.z)
	if toward.length() < 0.01:
		return chest
	return chest + toward.normalized() * height_of(view) * 0.12

func _aim() -> Vector3:
	return struck_at(target, _from) if _alive(target) else point

func _hands() -> Vector3:
	if _alive(caster):
		_from = hands_of(caster)
	return _from

func advance(now: float) -> bool:
	if not live:
		return false
	if now >= until or (look == "gather" and not _alive(caster)):
		stop()
		return false
	_now = now
	for piece: MeshInstance3D in pieces():
		piece.visible = false
	var t: float = now - started
	match look:
		"gather": _gather(now, t)
		"release": _release(t)
		"fizzle": _fizzle(t)
		"backfire": _backfire(t)
		"fireball": _fireball(now)
		"darts": _darts(now)
		"bolt": _bolt(now)
		"flame": _flame(now)
		"grasp": _grasp(now)
		"heal": _heal(t)
		"sparks": _sparks(t)
	return true

func _glow(at: Vector3, across: float, strength: float, core: float = 0.35, flicker: float = 0.0, tint: Color = colour) -> void:
	glow.visible = strength > 0.002 and across > 0.001
	glow.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * across * size), at)
	var material := glow.material_override as ShaderMaterial
	material.set_shader_parameter("colour", tint)
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("core", core)
	material.set_shader_parameter("flicker", flicker)
	material.set_shader_parameter("seed", fmod(float(get_instance_id() % 97) * 0.13, 1.0))

func _ring(at: Vector3, across: float, progress: float, strength: float, flat: bool = false) -> void:
	ring.visible = strength > 0.002
	var basis := Basis.from_scale(Vector3.ONE * across * size)
	if flat:
		basis = Basis(Vector3.RIGHT, -PI / 2.0) * basis
	ring.global_transform = Transform3D(basis, at)
	var material := ring.material_override as ShaderMaterial
	material.set_shader_parameter("colour", colour)
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("progress", clampf(progress, 0.0, 1.0))
	material.set_shader_parameter("facing", 0.0 if flat else 1.0)

func _beam(piece: MeshInstance3D, from: Vector3, to: Vector3, parameters: Dictionary) -> void:
	var reach: Vector3 = to - from
	if reach.length() < 0.01:
		piece.visible = false
		return
	var along: Vector3 = reach.normalized()
	var side: Vector3 = along.cross(Vector3.UP)
	if side.length() < 0.01:
		side = along.cross(Vector3.RIGHT)
	side = side.normalized()
	piece.global_transform = Transform3D(Basis(side, along.cross(side).normalized(), reach), from)
	piece.visible = true
	var material := piece.material_override as ShaderMaterial
	var tint: Color = parameters.get("colour", colour)
	material.set_shader_parameter("colour", tint)
	var defaults: Dictionary = {"strength": 1.0, "width": 0.06, "flare": 1.0, "jag": 0.0, "rate": 18.0, "twist": 0.0,
		"turns": 1.0, "spin": 3.0, "reveal": 1.0, "tail": 0.0, "ends": 0.08, "seed": 0.0}
	for key: String in defaults:
		var value: float = float(parameters.get(key, defaults[key]))
		if key in ["width", "jag", "twist"]:
			value *= size
		material.set_shader_parameter(key, value)

func _fire(index: int, base: Vector3, height: float) -> void:
	var flame: MeshInstance3D = flames[index]
	flame.visible = height > 0.02
	flame.global_transform = Transform3D(Basis.from_scale(Vector3(height * 0.62, height, 1.0)), base)

func _fire_front(view: EntityView, from: Vector3, height: float) -> void:
	var front: Vector3 = struck_at(view, from)
	var toward := Vector3(from.x - front.x, 0.0, from.z - front.z)
	toward = toward.normalized() if toward.length() > 0.01 else Vector3.FORWARD
	var across: Vector3 = toward.cross(Vector3.UP).normalized()
	var base_y: float = view.global_position.y + height_of(view) * 0.3
	for index: int in range(FLAMES):
		var spread: float = (float(index) - float(FLAMES - 1) * 0.5) * 0.14 * size
		var at := Vector3(front.x, base_y, front.z) + across * spread + toward * 0.06
		_fire(index, at, height * (1.0 - 0.18 * absf(float(index) - float(FLAMES - 1) * 0.5)))

func _fire_round(view: EntityView, from: float, height: float, count: int, turn: float) -> void:
	var feet: Vector3 = view.global_position
	var tall: float = height_of(view)
	for index: int in range(mini(count, FLAMES)):
		var angle: float = turn + TAU * float(index) / float(count)
		var round_it := Vector3(cos(angle), 0.0, sin(angle)) * 0.2 * size
		_fire(index, feet + round_it + Vector3.UP * tall * from, height * (0.8 + 0.2 * float(index % 2)))

func _throw(key: String, dots: CPUParticles3D, at: Vector3, amount: float, spec: Dictionary) -> void:
	if _thrown.has(key):
		return
	_thrown[key] = true
	var count: int = int(round(amount * share))
	if count < 1:
		return
	dots.amount = count
	dots.lifetime = minf(float(spec.get("life", 0.4)), maxf(0.05, until - _now))
	dots.explosiveness = float(spec.get("explosive", 1.0))
	var direction: Vector3 = spec.get("direction", Vector3.UP)
	dots.direction = direction
	dots.spread = float(spec.get("spread", 180.0))
	var speed: Vector2 = spec.get("speed", Vector2(1.0, 2.5))
	dots.initial_velocity_min = speed.x
	dots.initial_velocity_max = speed.y
	var gravity: Vector3 = spec.get("gravity", Vector3(0.0, -6.0, 0.0))
	dots.gravity = gravity
	dots.damping_min = 1.0
	dots.damping_max = 3.0
	dots.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE if spec.has("radius") else CPUParticles3D.EMISSION_SHAPE_POINT
	dots.emission_sphere_radius = float(spec.get("radius", 0.0)) * size
	dots.mesh = FireView.dot(snappedf(0.05 * float(spec.get("dot", 1.0)) * size, 0.01))
	var tint: Color = spec.get("colour", colour)
	var ramp: Gradient = dots.color_ramp
	ramp.set_color(0, Color(tint.lightened(float(spec.get("light", 0.45))), float(spec.get("alpha", 1.0))))
	ramp.set_color(1, Color(tint.darkened(0.3), 0.0))
	dots.global_transform = Transform3D(Basis.IDENTITY, at)
	dots.restart()
	dots.emitting = true

func _gather(now: float, t: float) -> void:
	var charge: float = CastRing.indeterminate(t)
	var out: float = 1.0 if let_go_at < 0.0 else clampf(1.0 - (now - let_go_at) / LET_GO, 0.0, 1.0)
	_glow(_hands(), 0.42 + 0.18 * charge, (0.8 + 0.4 * charge) * out, 0.4, 0.25)

func _release(t: float) -> void:
	var k: float = clampf(t / float(AFTER["release"]), 0.0, 1.0)
	var at: Vector3 = _hands()
	_glow(at, 0.28 + 0.3 * k, 1.1 * pow(1.0 - k, 1.5), 0.5)
	_ring(at, 1.0, 0.15 + 0.85 * ease(k, 0.4), 0.9 * (1.0 - k))
	_throw("burst", sparks, at, 12.0 * size, {"life": 0.35, "speed": Vector2(1.0, 2.4)})

func _fizzle(t: float) -> void:
	var at: Vector3 = _hands()
	if t < 0.35:
		var gutter: float = (1.0 if sin(t * 45.0) > 0.0 else 0.15) * (1.0 - t / 0.35)
		_glow(at, 0.26, 0.7 * gutter, 0.2)
	if t >= 0.12:
		_throw("puffs", puffs, at, 18.0, {"life": 0.85, "speed": Vector2(0.4, 1.0), "gravity": Vector3(0.0, 0.4, 0.0),
			"radius": 0.1, "dot": 3.5, "colour": FIZZLE_GREY, "light": 0.1, "alpha": 0.45})

func _backfire(t: float) -> void:
	var k: float = clampf(t / float(AFTER["backfire"]), 0.0, 1.0)
	var at: Vector3 = _hands()
	_glow(at, 0.3 + 0.2 * k, 0.9 * pow(1.0 - k, 2.0), 0.1)
	_ring(at, 0.8, 0.1 + 0.9 * ease(k, 0.4), 0.8 * (1.0 - k))
	_throw("burst", sparks, at, 10.0, {"life": 0.4, "speed": Vector2(0.8, 1.8)})
	_throw("puffs", puffs, at, 5.0, {"life": 0.5, "speed": Vector2(0.2, 0.5), "gravity": Vector3(0.0, 0.4, 0.0),
		"radius": 0.06, "dot": 2.0, "colour": colour.darkened(0.4)})

func _impact(now: float, flash: float, dots: float, spec: Dictionary = {}) -> void:
	var k: float = clampf((now - lands_at) / float(AFTER[look]), 0.0, 1.0)
	var at: Vector3 = _aim()
	_glow(at, flash * (0.75 + 0.6 * k), 1.2 * pow(1.0 - k, 1.3), 0.5)
	_ring(at, flash * 2.0, 0.1 + 0.9 * ease(k, 0.4), 0.8 * (1.0 - k))
	_throw("impact", sparks, at, dots * size, spec)

func flight(now: float) -> float:
	return 1.0 - (lands_at - now) / float(FLIGHT.get(look, 0.3))

func orb_at(u: float) -> Vector3:
	return _hands().lerp(_aim(), u)

func _fireball(now: float) -> void:
	if now >= lands_at:
		var k: float = clampf((now - lands_at) / float(AFTER["fireball"]), 0.0, 1.0)
		var at: Vector3 = _aim()
		_glow(at, 0.7 * (0.8 + 0.4 * k), 1.3 * pow(1.0 - k, 1.5), 0.45, 0.3)
		if _alive(target):
			var rise: float = smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.5, 1.0, k))
			_fire_round(target, 0.15, height_of(target) * 0.85 * size * rise, FLAMES, now * 2.0)
		_throw("impact", sparks, at, 16.0 * size, {"life": 0.5, "speed": Vector2(0.8, 2.4), "gravity": Vector3(0.0, 1.5, 0.0),
			"radius": 0.15, "dot": 1.2})
		if k >= 0.4:
			_throw("scorch", puffs, at, 8.0 * size, {"life": 0.45, "speed": Vector2(0.2, 0.5), "gravity": Vector3(0.0, 1.0, 0.0),
				"radius": 0.15, "dot": 4.0, "colour": SCORCH, "light": 0.05})
		return
	var u: float = flight(now)
	if u < 0.0 or caster == null:
		return
	var at: Vector3 = orb_at(u)
	var seed: float = fmod(floor(now * 24.0) * 0.37, 1.0)
	_glow(at, 0.4, 1.15, 0.55, 0.45)
	_beam(beam_a, orb_at(maxf(0.0, u - 0.3)), at, {"width": 0.02, "flare": 6.0, "strength": 0.75, "ends": 0.45,
		"jag": 0.025, "rate": 30.0, "seed": seed})
	_beam(beam_b, orb_at(maxf(0.0, u - 0.18)), at, {"width": 0.01, "flare": 5.0, "strength": 0.9, "ends": 0.4,
		"jag": 0.02, "rate": 30.0, "seed": fmod(seed + 0.5, 1.0), "colour": colour.lightened(0.35)})
	_throw("embers", sparks, at, 14.0 * size, {"life": 0.22, "explosive": 0.0, "speed": Vector2(0.1, 0.4),
		"gravity": Vector3(0.0, 0.6, 0.0), "radius": 0.08, "dot": 1.4})
	sparks.global_position = at

func dart_at(index: int, now: float) -> Vector3:
	var arrives: float = lands_at - DART_GAP * float(DARTS - 1 - index)
	var u: float = 1.0 - (arrives - now) / float(FLIGHT["darts"])
	var from: Vector3 = _hands()
	var to: Vector3 = _aim()
	var way: Vector3 = to - from
	var side: Vector3 = way.cross(Vector3.UP).normalized() if way.cross(Vector3.UP).length() > 0.01 else Vector3.RIGHT
	var bend: float = sin(PI * clampf(u, 0.0, 1.0))
	return from.lerp(to, clampf(u, 0.0, 1.0)) + side * bend * 0.3 * size * float(index - 1) + Vector3.UP * bend * 0.15 * size

func _darts(now: float) -> void:
	var beams: Array[MeshInstance3D] = [beam_a, beam_b, beam_c]
	for index: int in range(DARTS):
		var arrives: float = lands_at - DART_GAP * float(DARTS - 1 - index)
		var u: float = 1.0 - (arrives - now) / float(FLIGHT["darts"])
		if u < 0.0 or u > 1.0 or caster == null:
			if u > 1.0:
				_throw("hit%d" % index, sparks, _aim(), 10.0, {"life": 0.3, "speed": Vector2(1.0, 2.6), "dot": 1.6})
			continue
		var tail: Vector3 = dart_at(index, now - 0.025)
		var tip: Vector3 = dart_at(index, now)
		_beam(beams[index], tail, tip, {"width": 0.02, "flare": 3.0, "strength": 1.4, "ends": 0.25,
			"colour": colour.lightened(0.35)})
		if index == DARTS - 1:
			_glow(tip, 0.16, 1.2, 0.8)
	if now >= lands_at:
		var k: float = clampf((now - lands_at) / float(AFTER["darts"]), 0.0, 1.0)
		_glow(_aim(), 1.0 * (0.8 + 0.5 * k), 1.4 * pow(1.0 - k, 1.4), 0.6)
		_ring(_aim(), 1.3, 0.15 + 0.85 * ease(k, 0.4), 0.7 * (1.0 - k))

func _bolt(now: float) -> void:
	if now >= lands_at:
		_impact(now, 0.3, 10.0, {"life": 0.3, "speed": Vector2(1.5, 3.0)})
	var showing: float = now - (lands_at - 0.2)
	if showing < 0.0 or caster == null:
		return
	var fade: float = 1.0 if now < lands_at else clampf(1.0 - (now - lands_at) / float(AFTER["bolt"]), 0.0, 1.0)
	var reveal: float = clampf(showing / 0.06, 0.0, 1.0)
	var seed: float = floor(now * 20.0) * 0.173
	_beam(beam_a, _hands(), _aim(), {"width": 0.05, "jag": 0.14, "rate": 22.0, "strength": 1.1 * fade, "reveal": reveal,
		"ends": 0.02, "seed": fmod(seed, 1.0)})
	_beam(beam_b, _hands(), _aim(), {"width": 0.025, "jag": 0.24, "rate": 22.0, "strength": 0.7 * fade, "reveal": reveal,
		"ends": 0.02, "seed": fmod(seed + 0.5, 1.0)})

func _flame(now: float) -> void:
	var at: Vector3 = _hands()
	var aim: Vector3 = _aim()
	var start: float = lands_at - 0.25
	if now >= start and now < lands_at + 0.15 and caster != null:
		var reveal: float = clampf((now - start) / 0.12, 0.0, 1.0)
		var fade: float = 1.0 - clampf((now - lands_at) / 0.15, 0.0, 1.0)
		var seed: float = fmod(floor(now * 24.0) * 0.37, 1.0)
		_beam(beam_a, at, aim, {"width": 0.06, "flare": 10.0, "jag": 0.04, "rate": 30.0, "strength": 0.6 * fade,
			"reveal": reveal, "ends": 0.25, "seed": seed})
		_beam(beam_b, at, aim, {"width": 0.04, "flare": 6.0, "jag": 0.05, "rate": 30.0, "strength": 0.75 * fade,
			"reveal": reveal, "ends": 0.25, "seed": fmod(seed + 0.33, 1.0)})
		_beam(beam_c, at, aim, {"width": 0.02, "flare": 4.0, "jag": 0.03, "rate": 30.0, "strength": 0.9 * fade,
			"reveal": reveal, "ends": 0.2, "seed": fmod(seed + 0.66, 1.0), "colour": colour.lightened(0.4)})
		_glow(at, 0.24, 0.9 * fade, 0.5, 0.4)
		var way: Vector3 = aim - at
		_throw("fan", sparks, at, 20.0 * size, {"life": 0.3, "explosive": 0.3, "direction": way.normalized(),
			"spread": 14.0, "speed": Vector2(way.length() / 0.3 * 0.8, way.length() / 0.3 * 1.05),
			"gravity": Vector3(0.0, 1.0, 0.0), "dot": 1.3})
	if now >= lands_at:
		var k: float = clampf((now - lands_at) / float(AFTER["flame"]), 0.0, 1.0)
		if _alive(target):
			var rise: float = smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.45, 1.0, k))
			_fire_front(target, at, height_of(target) * 0.5 * size * rise)
		if now >= lands_at + 0.15:
			_glow(aim, 0.5, 0.8 * (1.0 - k), 0.3, 0.4)

func _grasp(now: float) -> void:
	if now < lands_at - 0.05:
		return
	var aim: Vector3 = _aim()
	var touch: Vector3 = aim
	if caster != null:
		touch = aim + (_hands() - aim).normalized() * 0.18
	var k: float = clampf((now - lands_at) / float(AFTER["grasp"]), 0.0, 1.0)
	var strength: float = 1.0 - k
	var seed: float = floor(now * 16.0) * 0.291
	var beams: Array[MeshInstance3D] = [beam_a, beam_b, beam_c]
	for index: int in range(beams.size()):
		var angle: float = seed * 11.0 + TAU * float(index) / float(beams.size())
		var lift: float = sin(seed * 7.0 + float(index) * 2.1) * 0.6
		var out: Vector3 = Vector3(cos(angle), lift, sin(angle)).normalized() * (0.32 + 0.15 * float(index % 2)) * size
		_beam(beams[index], touch, touch + out, {"width": 0.02, "jag": 0.06, "rate": 26.0, "strength": 1.2 * strength,
			"ends": 0.15, "seed": fmod(seed + 0.31 * float(index), 1.0), "colour": colour.lightened(0.3)})
	_glow(touch, 0.5, 1.0 * strength, 0.6, 0.6)
	if now >= lands_at:
		_throw("impact", sparks, touch, 12.0 * size, {"life": 0.3, "speed": Vector2(1.0, 2.4), "dot": 0.8})

func _heal(t: float) -> void:
	var view: EntityView = target if _alive(target) else caster
	if not _alive(view):
		return
	var feet: Vector3 = view.global_position
	var top: Vector3 = feet + Vector3.UP * (height_of(view) + 0.2)
	var whole: float = float(AFTER["heal"])
	var rise: float = clampf(t / 0.5, 0.0, 1.0)
	var leave: float = clampf((t - 0.9) / (whole - 0.9), 0.0, 1.0)
	for index: int in range(2):
		_beam(beam_a if index == 0 else beam_b, feet + Vector3.UP * 0.05, top, {"width": 0.07, "twist": 0.32,
			"turns": 1.1, "spin": 3.0, "strength": 0.75, "reveal": rise, "tail": leave, "ends": 0.15, "seed": index * 0.5})
	_ring(feet + Vector3.UP * 0.03, 1.5, 0.35 + 0.45 * clampf(t / whole, 0.0, 1.0), 0.6 * sin(PI * clampf(t / whole, 0.0, 1.0)), true)
	_throw("motes", sparks, feet + Vector3.UP * 0.4, 16.0 * size, {"life": 1.0, "explosive": 0.2, "speed": Vector2(0.2, 0.6),
		"gravity": Vector3(0.0, 1.4, 0.0), "radius": 0.3, "dot": 0.9})
	if t > whole - 0.45:
		_glow(chest_of(view), 0.7, 0.45 * sin(PI * clampf((t - (whole - 0.45)) / 0.45, 0.0, 1.0)), 0.2)

func _sparks(_t: float) -> void:
	_throw("clang", sparks, point, 14.0, {"life": 0.35, "speed": Vector2(1.2, 2.8), "dot": 0.9})
