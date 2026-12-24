class_name FxShow
extends Node3D

const GLOW_SHADER: Shader = preload("res://src/runtime/world/shaders/fx_glow.gdshader")
const RING_SHADER: Shader = preload("res://src/runtime/world/shaders/fx_ring.gdshader")
const BEAM_SHADER: Shader = preload("res://src/runtime/world/shaders/fx_beam.gdshader")

const LOOKS: PackedStringArray = ["gather", "release", "fizzle", "backfire", "fireball", "darts", "bolt", "flame", "grasp",
	"harm", "dispel", "spray", "chill", "smother", "breath", "skybolt", "debris", "quake", "dust", "heal", "aura", "ward",
	"disc", "sparks", "shroud", "arcs"]
const CARRIERS: PackedStringArray = ["fireball", "darts", "bolt", "flame", "grasp", "harm", "dispel", "spray", "chill",
	"smother", "breath", "skybolt", "debris"]
const AFTER: Dictionary[String, float] = {"release": 0.45, "fizzle": 0.9, "backfire": 0.6, "fireball": 0.75, "darts": 0.35,
	"bolt": 0.32, "flame": 0.6, "grasp": 0.35, "harm": 0.75, "dispel": 0.65, "spray": 0.45, "chill": 0.55, "smother": 0.6,
	"breath": 0.45, "skybolt": 0.6, "debris": 0.6, "quake": 1.1, "dust": 0.95, "heal": 1.6, "aura": 0.9, "ward": 0.75,
	"disc": 0.7, "sparks": 0.5, "shroud": 1.7, "arcs": 0.5}
const LEAD: Dictionary[String, float] = {"harm": 0.2, "dispel": 0.28, "spray": 0.3, "chill": 0.14, "smother": 0.28,
	"breath": 0.4, "debris": 0.42}
const KILL_AFTER: Dictionary[String, float] = {"fireball": 0.6, "darts": 0.4, "bolt": 0.35, "flame": 0.6, "grasp": 0.35,
	"harm": 0.5, "dispel": 0.8, "spray": 0.6, "chill": 0.45, "smother": 0.45, "breath": 0.3, "skybolt": 0.8, "debris": 0.3}
const SPRAY_HUES: Array[Color] = [Color(0.86, 0.5, 0.46), Color(0.6, 0.8, 0.56), Color(0.52, 0.62, 0.9), Color(0.88, 0.8, 0.5)]
const FALL_LANDS: float = 0.35
const EARTH := Color(0.62, 0.52, 0.4)
const DUST := Color(0.6, 0.55, 0.48)
const GRIT := Color(0.42, 0.37, 0.31)
const DISPEL_WHITE := Color(1.0, 0.96, 0.86)
const KILL_FLASH := Color(0.95, 0.95, 1.0)
const FLIGHT: Dictionary[String, float] = {"fireball": 0.3, "darts": 0.22}
const DARTS: int = 3
const DART_GAP: float = 0.05
const FLAMES: int = 4
const LET_GO: float = 0.2
const CUT: float = 0.1
const STRIP_QUADS: int = 24
const MUTED_FIRE: Dictionary = {"core": Color(1.0, 0.86, 0.62), "flame": Color(0.74, 0.42, 0.22), "tip": Color(0.46, 0.24, 0.15),
	"intensity": 0.85, "speed": 1.3, "body": 1.25}
const FIRE_GLOW := Color(0.95, 0.62, 0.34)
const BOLT_FADE: float = 0.2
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
var kill: bool = false
var serial: int = 0

var glow := MeshInstance3D.new()
var ring := MeshInstance3D.new()
var beam_a := MeshInstance3D.new()
var beam_b := MeshInstance3D.new()
var beam_c := MeshInstance3D.new()
var flames: Array[MeshInstance3D] = []
var sparks := CPUParticles3D.new()
var puffs := CPUParticles3D.new()
var grit := CPUParticles3D.new()
var _from: Vector3 = Vector3.ZERO
var _now: float = 0.0
var _trail_from: Vector3 = Vector3.ZERO
var _thrown: Dictionary[String, bool] = {}

static var _dust_material: StandardMaterial3D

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
	_particles(puffs, dust_material())
	_particles(grit, dust_material())
	visible = false

static func warm_drawn() -> Array[Dictionary]:
	return [{"piece": FxShow.new()}]

func pieces() -> Array[MeshInstance3D]:
	var all: Array[MeshInstance3D] = [glow, ring, beam_a, beam_b, beam_c]
	all.append_array(flames)
	return all

func emitters() -> Array[CPUParticles3D]:
	return [sparks, puffs, grit]

func land(now: float) -> void:
	if not live or not look in CARRIERS or lands_at <= now:
		return
	until -= lands_at - now
	lands_at = now

func slay() -> void:
	if not live or kill or not look in CARRIERS:
		return
	kill = true
	until += float(KILL_AFTER.get(look, 0.0))

func span() -> float:
	return float(AFTER.get(look, 0.5)) + (float(KILL_AFTER.get(look, 0.0)) if kill else 0.0)

static func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

static func dust_material() -> StandardMaterial3D:
	if _dust_material == null:
		_dust_material = FireView.smoke_material().duplicate() as StandardMaterial3D
		_dust_material.billboard_keep_scale = true
	return _dust_material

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
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.custom_aabb = AABB(Vector3(-2.0, -2.0, -1.0), Vector3(4.0, 4.0, 3.0))
	return made

func begin(now: float) -> void:
	live = true
	visible = true
	let_go_at = -1.0
	kill = false
	serial += 1
	_thrown.clear()
	started = now
	_now = now
	if look == "gather":
		until = INF
	elif look in CARRIERS:
		until = maxf(lands_at, now) + float(AFTER[look])
	else:
		until = now + float(AFTER.get(look, 0.5))
	_from = caster.hand_anchor() if caster != null else point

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
	for dots: CPUParticles3D in emitters():
		dots.restart()
		dots.emitting = false

static func height_of(view: EntityView) -> float:
	var height: float = view.figure_height() * view.global_transform.basis.get_scale().y
	return height if height > 0.1 else 1.8

static func chest_of(view: EntityView) -> Vector3:
	return view.global_position + Vector3.UP * height_of(view) * 0.62

static func head_of(view: EntityView) -> Vector3:
	return view.global_position + Vector3.UP * height_of(view) * 0.9

static func forward_of(view: EntityView) -> Vector3:
	var ahead: Vector3 = view.global_transform.basis.z
	ahead.y = 0.0
	return ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD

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

func origin() -> Vector3:
	if _alive(caster):
		_from = caster.hand_anchor()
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
		"harm": _harm(now)
		"dispel": _dispel(now)
		"spray": _spray(now)
		"chill": _chill(now)
		"smother": _smother(now)
		"breath": _breath(now)
		"skybolt": _skybolt(now)
		"debris": _debris(now)
		"quake": _quake(t)
		"dust": _dust(t)
		"aura": _aura(t)
		"ward": _ward(t)
		"disc": _disc(t)
		"heal": _heal(t)
		"sparks": _sparks(t)
		"shroud": _shroud(t)
		"arcs": _arcs(now, t)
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

func _ring(at: Vector3, across: float, progress: float, strength: float, flat: bool = false, tint: Color = colour,
		facing: Vector3 = Vector3.ZERO) -> void:
	ring.visible = strength > 0.002
	var basis := Basis.from_scale(Vector3.ONE * across * size)
	if flat:
		basis = Basis(Vector3.RIGHT, -PI / 2.0) * basis
	elif facing.length() > 0.01:
		basis = Basis.looking_at(facing.normalized()) * basis
	ring.global_transform = Transform3D(basis, at)
	var material := ring.material_override as ShaderMaterial
	material.set_shader_parameter("colour", tint)
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("progress", clampf(progress, 0.0, 1.0))
	material.set_shader_parameter("facing", 0.0 if flat or facing.length() > 0.01 else 1.0)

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

func _fire_front(view: EntityView, from: Vector3, height: float, now: float) -> void:
	var front: Vector3 = struck_at(view, from)
	var toward := Vector3(from.x - front.x, 0.0, from.z - front.z)
	toward = toward.normalized() if toward.length() > 0.01 else Vector3.FORWARD
	var across: Vector3 = toward.cross(Vector3.UP).normalized()
	var base_y: float = view.global_position.y + height_of(view) * 0.38
	for index: int in range(FLAMES):
		var spread: float = (float(index) - float(FLAMES - 1) * 0.5) * 0.14 * size
		var lick: float = 0.8 + 0.2 * sin(now * 11.0 + float(index) * 1.7)
		var at := Vector3(front.x, base_y, front.z) + across * spread + toward * 0.1
		_fire(index, at, height * lick * (1.0 - 0.18 * absf(float(index) - float(FLAMES - 1) * 0.5)))

func _fire_round(view: EntityView, from: float, height: float, count: int, turn: float) -> void:
	var feet: Vector3 = view.global_position
	var tall: float = height_of(view)
	for index: int in range(mini(count, FLAMES)):
		var angle: float = turn + TAU * float(index) / float(count)
		var round_it := Vector3(cos(angle), 0.0, sin(angle)) * 0.2 * size
		_fire(index, feet + round_it + Vector3.UP * tall * from, height * (0.8 + 0.2 * float(index % 2)))

static func pulse(since: float, fall: float) -> float:
	if since < 0.0:
		return 0.0
	return maxf(0.0, 1.0 - since / fall)

func _burst(at: Vector3, since: float, across: float, strength: float, fall: float, tint: Color = colour) -> void:
	var p: float = pulse(since, fall)
	_glow(at, across * (0.7 + 0.5 * clampf(since / fall, 0.0, 1.0)), strength * p, 0.6, 0.2, tint)

func _trail(at: Vector3) -> void:
	var points := PackedVector3Array()
	for step: int in range(6):
		points.append(_trail_from.lerp(at, float(step) / 5.0) - at)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	sparks.emission_points = points
	sparks.global_transform = Transform3D(Basis.IDENTITY, at)
	_trail_from = at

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
	dots.damping_min = float(spec.get("damping", 1.0))
	dots.damping_max = float(spec.get("damping", 1.0)) * 3.0
	dots.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE if spec.has("radius") else CPUParticles3D.EMISSION_SHAPE_POINT
	dots.emission_sphere_radius = float(spec.get("radius", 0.0)) * size
	if spec.has("ring"):
		dots.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		dots.emission_ring_axis = Vector3.UP
		dots.emission_ring_radius = float(spec.get("ring", 0.0)) * size
		dots.emission_ring_inner_radius = float(spec.get("ring", 0.0)) * size * 0.75
		dots.emission_ring_height = 0.05
	dots.radial_accel_min = float(spec.get("pull", 0.0))
	dots.radial_accel_max = float(spec.get("pull", 0.0))
	var hues: Array = spec.get("hues", [])
	if hues.is_empty():
		dots.color_initial_ramp = null
	else:
		var picked := Gradient.new()
		picked.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		picked.offsets = PackedFloat32Array(range(hues.size()).map(func(index: int) -> float: return float(index) / hues.size()))
		picked.colors = PackedColorArray(hues)
		dots.color_initial_ramp = picked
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
	_glow(origin(), 0.42 + 0.18 * charge, (0.8 + 0.4 * charge) * out, 0.4, 0.25)

func _release(t: float) -> void:
	var k: float = clampf(t / float(AFTER["release"]), 0.0, 1.0)
	var at: Vector3 = origin()
	_glow(at, 0.28 + 0.3 * k, 1.1 * pow(1.0 - k, 1.5), 0.5)
	_ring(at, 1.0, 0.15 + 0.85 * ease(k, 0.4), 0.9 * (1.0 - k))
	_throw("burst", sparks, at, 12.0 * size, {"life": 0.35, "speed": Vector2(1.0, 2.4)})

func _fizzle(t: float) -> void:
	var at: Vector3 = origin()
	if t < 0.35:
		var gutter: float = (1.0 if sin(t * 45.0) > 0.0 else 0.15) * (1.0 - t / 0.35)
		_glow(at, 0.26, 0.7 * gutter, 0.2)
	if t >= 0.12:
		_throw("puffs", puffs, at, 18.0, {"life": 0.85, "speed": Vector2(0.4, 1.0), "gravity": Vector3(0.0, 0.4, 0.0),
			"radius": 0.1, "dot": 3.5, "colour": FIZZLE_GREY, "light": 0.1, "alpha": 0.45})

func _backfire(t: float) -> void:
	var k: float = clampf(t / float(AFTER["backfire"]), 0.0, 1.0)
	var at: Vector3 = origin()
	_glow(at, 0.3 + 0.2 * k, 0.9 * pow(1.0 - k, 2.0), 0.1)
	_ring(at, 0.8, 0.1 + 0.9 * ease(k, 0.4), 0.8 * (1.0 - k))
	_throw("burst", sparks, at, 10.0, {"life": 0.4, "speed": Vector2(0.8, 1.8)})
	_throw("puffs", puffs, at, 5.0, {"life": 0.5, "speed": Vector2(0.2, 0.5), "gravity": Vector3(0.0, 0.4, 0.0),
		"radius": 0.06, "dot": 2.0, "colour": colour.darkened(0.4)})

func flight(now: float) -> float:
	return 1.0 - (lands_at - now) / float(FLIGHT.get(look, 0.3))

func orb_at(u: float) -> Vector3:
	return origin().lerp(_aim(), u)

func _fireball(now: float) -> void:
	if now >= lands_at:
		var since: float = now - lands_at
		var k: float = _k(now)
		var at: Vector3 = _aim()
		_burst(at, since, 1.1, 1.5, 0.5, FIRE_GLOW)
		if _alive(target):
			var rise: float = smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.5, 1.0, k)) * (1.15 - 0.3 * k)
			_fire_round(target, 0.12, height_of(target) * 0.9 * size * rise, FLAMES, now * 2.0)
		_throw("impact", sparks, at, 24.0 * size, {"life": 0.5, "speed": Vector2(1.5, 3.5), "gravity": Vector3(0.0, 1.0, 0.0),
			"radius": 0.2, "dot": 1.4, "colour": FIRE_GLOW})
		if k >= 0.4:
			_throw("scorch", puffs, at, 8.0 * size, {"life": 0.45, "speed": Vector2(0.2, 0.5), "gravity": Vector3(0.0, 1.0, 0.0),
				"radius": 0.15, "dot": 4.0, "colour": SCORCH, "light": 0.05})
		return
	var u: float = flight(now)
	if u < 0.0 or caster == null:
		return
	var at: Vector3 = orb_at(u)
	_glow(at, 0.42, 1.2, 0.6, 0.35, FIRE_GLOW)
	_beam(beam_a, orb_at(maxf(0.0, u - 0.3)), at, {"width": 0.02, "flare": 7.0, "strength": 0.7, "ends": 0.5,
		"colour": FIRE_GLOW})
	_beam(beam_b, orb_at(maxf(0.0, u - 0.16)), at, {"width": 0.01, "flare": 6.0, "strength": 0.9, "ends": 0.45,
		"colour": FIRE_GLOW.lightened(0.35)})
	if not _thrown.has("embers"):
		_trail_from = at
	_throw("embers", sparks, at, 16.0 * size, {"life": 0.22, "explosive": 0.0, "speed": Vector2(0.1, 0.4),
		"gravity": Vector3(0.0, 0.6, 0.0), "dot": 1.4, "colour": FIRE_GLOW})
	_trail(at)

func dart_at(index: int, now: float) -> Vector3:
	var arrives: float = lands_at - DART_GAP * float(DARTS - 1 - index)
	var u: float = 1.0 - (arrives - now) / float(FLIGHT["darts"])
	var from: Vector3 = origin()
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
				_throw("hit%d" % index, sparks, _aim(), 12.0 * size, {"life": 0.3, "speed": Vector2(1.2, 3.0), "dot": 1.8})
			continue
		var tail: Vector3 = dart_at(index, now - 0.025)
		var tip: Vector3 = dart_at(index, now)
		_beam(beams[index], tail, tip, {"width": 0.02, "flare": 3.0, "strength": 1.4, "ends": 0.25,
			"colour": colour.lightened(0.35)})
		if index == DARTS - 1:
			_glow(tip, 0.16, 1.2, 0.8)
	var first: float = lands_at - DART_GAP * float(DARTS - 1)
	if now >= first:
		var flash: float = 0.0
		for index: int in range(DARTS):
			flash = maxf(flash, pulse(now - (lands_at - DART_GAP * float(DARTS - 1 - index)), 0.14))
		_glow(_aim(), 0.75 + 0.25 * flash, 1.4 * flash, 0.65, 0.0)
	if now >= lands_at:
		var k: float = _k(now)
		_ring(_aim(), 1.3, 0.15 + 0.85 * ease(k, 0.4), 0.7 * (1.0 - k))
		if kill and now >= lands_at + 0.06:
			_glow(_chest(), 1.7, 1.5 * pulse(now - lands_at - 0.06, 0.4), 0.15, 0.0, KILL_FLASH)

func _bolt(now: float) -> void:
	if now >= lands_at:
		var since: float = now - lands_at
		var k: float = _k(now)
		var at: Vector3 = _aim()
		_burst(at, since, 1.3 if kill else 0.9, 1.9 if kill else 1.6, 0.4 if kill else 0.25, colour.lightened(0.3))
		_ring(at, 0.6, 0.1 + 0.9 * ease(k, 0.4), 0.8 * (1.0 - k))
		_throw("impact", sparks, at, 14.0 * size, {"life": 0.3, "speed": Vector2(1.5, 3.2), "dot": 1.0})
		if _alive(target):
			_crackle(beam_c, target, now, 1.0 - k)
	var showing: float = now - (lands_at - 0.2)
	if showing < 0.0 or caster == null or now > lands_at + BOLT_FADE:
		return
	var fade: float = 1.0 if now < lands_at else clampf(1.0 - (now - lands_at) / BOLT_FADE, 0.0, 1.0)
	var reveal: float = clampf(showing / 0.06, 0.0, 1.0)
	var seed: float = floor(now * 20.0) * 0.173
	_beam(beam_a, origin(), _aim(), {"width": 0.05, "jag": 0.14, "rate": 22.0, "strength": 1.1 * fade, "reveal": reveal,
		"ends": 0.02, "seed": fmod(seed, 1.0)})
	_beam(beam_b, origin(), _aim(), {"width": 0.025, "jag": 0.24, "rate": 22.0, "strength": 0.7 * fade, "reveal": reveal,
		"ends": 0.02, "seed": fmod(seed + 0.5, 1.0)})

func _crackle(piece: MeshInstance3D, view: EntityView, now: float, strength: float) -> void:
	var seed: float = floor(now * 18.0) * 0.41
	var front: Vector3 = struck_at(view, _from)
	var toward := Vector3(_from.x - front.x, 0.0, _from.z - front.z)
	toward = toward.normalized() if toward.length() > 0.01 else Vector3.FORWARD
	var across: Vector3 = toward.cross(Vector3.UP).normalized() * 0.16 * size * (fmod(seed * 7.0, 2.0) - 1.0)
	var tall: float = height_of(view)
	var low: Vector3 = front + toward * 0.05 - Vector3.UP * tall * (0.2 + 0.15 * fmod(seed * 3.0, 1.0)) + across
	var high: Vector3 = front + toward * 0.05 + Vector3.UP * tall * (0.12 + 0.12 * fmod(seed * 5.0, 1.0)) - across
	_beam(piece, low, high, {"width": 0.02, "jag": 0.08, "rate": 30.0, "strength": 1.2 * strength, "ends": 0.1,
		"seed": fmod(seed, 1.0), "colour": colour.lightened(0.3)})

func _flame(now: float) -> void:
	var at: Vector3 = origin()
	var aim: Vector3 = _aim()
	var start: float = lands_at - 0.25
	if now >= start and now < lands_at + 0.15 and caster != null:
		var fade: float = 1.0 - clampf((now - lands_at) / 0.15, 0.0, 1.0)
		var way: Vector3 = aim - at
		_beam(beam_a, at, aim, {"width": 0.03, "flare": 6.0, "strength": 0.45 * fade, "ends": 0.3,
			"reveal": clampf((now - start) / 0.12, 0.0, 1.0), "colour": FIRE_GLOW})
		_glow(at, 0.3, 0.9 * fade, 0.6, 0.4, FIRE_GLOW)
		_throw("cone", sparks, at, 46.0 * size, {"life": 0.3, "explosive": 0.1, "direction": way.normalized(),
			"spread": 13.0, "speed": Vector2(way.length() / 0.3 * 0.85, way.length() / 0.3 * 1.05),
			"gravity": Vector3(0.0, 0.8, 0.0), "dot": 4.5, "colour": FIRE_GLOW, "light": 0.2})
	if now >= lands_at:
		var since: float = now - lands_at
		var k: float = _k(now)
		if _alive(target):
			var rise: float = smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.45, 1.0, k))
			_fire_front(target, at, height_of(target) * 0.55 * size * rise, now)
		if now >= lands_at + 0.15:
			_burst(aim, since, 0.8, 1.0, 0.45, FIRE_GLOW)
		if kill and since >= 0.3:
			_throw("embers", sparks, _feet() + Vector3.UP * _tall() * 0.4, 26.0 * size, {"life": 0.7, "explosive": 0.3,
				"speed": Vector2(0.3, 0.8), "gravity": Vector3(0.0, 2.0, 0.0), "radius": 0.25, "dot": 1.2, "colour": FIRE_GLOW})

func _grasp(now: float) -> void:
	if now < lands_at - 0.05:
		return
	var aim: Vector3 = _aim()
	var touch: Vector3 = aim
	if caster != null:
		touch = aim + (origin() - aim).normalized() * 0.18
	var k: float = _k(now)
	var strength: float = 1.0 - k
	var seed: float = floor(now * 16.0) * 0.291
	var beams: Array[MeshInstance3D] = [beam_a, beam_b, beam_c]
	for index: int in range(beams.size()):
		var angle: float = seed * 11.0 + TAU * float(index) / float(beams.size())
		var lift: float = sin(seed * 7.0 + float(index) * 2.1) * 0.6
		var out: Vector3 = Vector3(cos(angle), lift, sin(angle)).normalized() * (0.32 + 0.15 * float(index % 2)) * size
		_beam(beams[index], touch, touch + out, {"width": 0.02, "jag": 0.06, "rate": 26.0, "strength": 1.2 * strength,
			"ends": 0.15, "seed": fmod(seed + 0.31 * float(index), 1.0), "colour": colour.lightened(0.3)})
	var since: float = now - lands_at
	var jolt: float = maxf(pulse(since, 0.1), pulse(since - 0.12, 0.12))
	_glow(touch, 0.5 + 0.4 * jolt, (0.6 + 0.9 * jolt) * strength, 0.6, 0.6, colour.lightened(0.3))
	if now >= lands_at:
		_throw("impact", sparks, touch, 18.0 * size, {"life": 0.3, "speed": Vector2(1.4, 3.0), "dot": 1.0})
	if kill and since >= 0.22 and _alive(target):
		_crackle(beam_a, target, now, 1.4 * (1.0 - k))
		_glow(_chest(), 1.0, 1.2 * pulse(since - 0.22, 0.3), 0.5, 0.6, colour.lightened(0.4))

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

func _shroud(t: float) -> void:
	if not _alive(caster):
		return
	var k: float = clampf(t / float(AFTER["shroud"]), 0.0, 1.0)
	var swell: float = sin(PI * k)
	_glow(origin(), 0.5 + 0.25 * swell, 0.85 * swell, 0.1, 0.35)
	_ring(origin(), 0.9, 1.0 - 0.7 * k, 0.6 * swell)
	_throw("smoke", puffs, origin(), 9.0 * size, {"life": 1.2, "explosive": 0.1, "speed": Vector2(0.05, 0.25),
		"gravity": Vector3(0.0, 0.25, 0.0), "radius": 0.2, "dot": 3.0, "colour": colour.darkened(0.55), "light": 0.0, "alpha": 0.5})

func _arcs(now: float, t: float) -> void:
	if not _alive(caster):
		return
	var fade: float = 1.0 - clampf(t / float(AFTER["arcs"]), 0.0, 1.0)
	var seed: float = floor(now * 18.0) * 0.31
	var beams: Array[MeshInstance3D] = [beam_a, beam_b, beam_c]
	var tall: float = height_of(caster)
	for index: int in range(beams.size()):
		var angle: float = seed * 9.0 + TAU * float(index) / float(beams.size())
		var end: Vector3 = caster.global_position + Vector3(cos(angle), 0.0, sin(angle)) * tall * 0.4 \
			+ Vector3.UP * tall * (0.1 + 0.8 * fmod(absf(seed) * 3.0 + 0.37 * index, 1.0))
		_beam(beams[index], origin(), end, {"width": 0.025, "jag": 0.12, "rate": 26.0, "strength": 1.2 * fade, "ends": 0.1,
			"seed": fmod(absf(seed) + 0.31 * float(index), 1.0), "colour": colour.lightened(0.3)})
	_glow(origin(), 0.5, 1.2 * fade, 0.5, 0.6, colour.lightened(0.3))
	_throw("burst", sparks, origin(), 12.0 * size, {"life": 0.35, "speed": Vector2(1.0, 2.4)})

func _sparks(_t: float) -> void:
	_throw("clang", sparks, point, 14.0, {"life": 0.35, "speed": Vector2(1.2, 2.8), "dot": 0.9})

func _k(now: float) -> float:
	return clampf((now - lands_at) / span(), 0.0, 1.0)

func _ahead(now: float) -> float:
	return clampf(1.0 - (lands_at - now) / float(LEAD.get(look, 0.2)), 0.0, 1.0)

func _feet() -> Vector3:
	return target.global_position if _alive(target) else point - Vector3.UP * 1.1

func _chest() -> Vector3:
	return chest_of(target) if _alive(target) else point

func _tall() -> float:
	return height_of(target) if _alive(target) else 1.8

func _touch(aim: Vector3) -> Vector3:
	return aim + (origin() - aim).normalized() * 0.18 if _alive(caster) else aim

func _harm(now: float) -> void:
	var feet: Vector3 = _feet()
	var chest: Vector3 = _chest()
	if now < lands_at:
		var u: float = _ahead(now)
		_ring(feet + Vector3.UP * 0.03, 1.6, 1.0 - 0.7 * u, 0.9 * u, true, colour.lightened(0.2))
		_glow(chest, 0.3 + 0.4 * u, 0.9 * u, 0.1, 0.4, colour.lightened(0.3))
		return
	var since: float = now - lands_at
	var k: float = _k(now)
	var top: Vector3 = feet + Vector3.UP * (_tall() + 0.35)
	var fade: float = 1.0 - smoothstep(0.45, 1.0, k)
	_beam(beam_a, feet + Vector3.UP * 0.02, top, {"width": 0.6, "flare": 0.7, "strength": 0.75 * fade,
		"reveal": clampf(since / 0.08, 0.0, 1.0), "tail": 0.6 * smoothstep(0.3, 1.0, k), "ends": 0.25,
		"colour": colour.lightened(0.2)})
	_beam(beam_b, feet + Vector3.UP * 0.02, top, {"width": 0.07, "twist": 0.16, "turns": 2.2, "spin": 6.0,
		"strength": 1.5 * fade, "reveal": clampf(since / 0.06, 0.0, 1.0), "ends": 0.1, "seed": 0.5,
		"colour": colour.lightened(0.3)})
	_burst(chest, since, 1.3, 1.6, 0.4, colour.lightened(0.3))
	_ring(feet + Vector3.UP * 0.03, 1.4, 0.3 + 0.7 * ease(k, 0.4), 0.8 * (1.0 - k), true, colour.lightened(0.2))
	_throw("smoke", puffs, chest, (22.0 if kill else 12.0) * size, {"life": 0.9 if kill else 0.6, "speed": Vector2(0.3, 0.8),
		"gravity": Vector3(0.0, 1.6, 0.0), "radius": 0.3, "dot": 5.0, "colour": colour.darkened(0.45), "light": 0.0,
		"alpha": 0.8})
	_throw("motes", sparks, feet + Vector3.UP * _tall() * 0.3, 18.0 * size, {"life": 0.5, "explosive": 0.3,
		"speed": Vector2(0.4, 1.2), "gravity": Vector3(0.0, 3.0, 0.0), "radius": 0.25, "dot": 1.2})

func _dispel(now: float) -> void:
	var chest: Vector3 = _chest()
	if now < lands_at:
		var u: float = _ahead(now)
		_glow(chest, 0.3 + 0.45 * u, 0.9 * u, 0.5, 0.2)
		_throw("gather", sparks, chest, 20.0 * size, {"life": float(LEAD["dispel"]), "speed": Vector2.ZERO,
			"gravity": Vector3.ZERO, "radius": 0.7, "pull": -16.0, "dot": 1.0})
		if _alive(caster):
			_beam(beam_a, origin(), chest, {"width": 0.14, "strength": 0.22 * u, "ends": 0.35, "reveal": u})
		return
	var since: float = now - lands_at
	var k: float = _k(now)
	if kill and since > 0.3:
		_glow(chest, 1.1, 0.8 * (1.0 - k), 0.2, 0.0, DISPEL_WHITE)
	else:
		_burst(chest, since, 1.2, 1.7, 0.4, DISPEL_WHITE)
	_ring(chest, 1.3, 0.15 + 0.85 * ease(k, 0.4), 0.85 * (1.0 - k), false, DISPEL_WHITE)
	if kill:
		_throw("rise", sparks, _feet() + Vector3.UP * _tall() * 0.5, 48.0 * size, {"life": 1.1, "explosive": 0.25,
			"speed": Vector2(0.2, 0.6), "gravity": Vector3(0.0, 2.2, 0.0), "radius": 0.4, "dot": 1.3, "colour": DISPEL_WHITE})
	else:
		_throw("peel", sparks, chest, 22.0 * size, {"life": 0.55, "speed": Vector2(0.8, 1.8), "gravity": Vector3(0.0, 1.2, 0.0),
			"radius": 0.25, "dot": 1.0, "colour": DISPEL_WHITE})

func _spray(now: float) -> void:
	var aim: Vector3 = _aim()
	var start: float = lands_at - float(LEAD["spray"])
	var beams: Array[MeshInstance3D] = [beam_a, beam_b, beam_c]
	var hue: Color = SPRAY_HUES[floori(maxf(0.0, now - start) * 14.0) % SPRAY_HUES.size()]
	if now < lands_at + 0.12 and _alive(caster):
		var from: Vector3 = origin()
		var way: Vector3 = aim - from
		var side: Vector3 = way.cross(Vector3.UP).normalized() if way.cross(Vector3.UP).length() > 0.01 else Vector3.RIGHT
		var fade: float = 1.0 - clampf((now - lands_at) / 0.12, 0.0, 1.0)
		for index: int in range(beams.size()):
			var spread: float = (float(index) - 1.0) * 0.36 * size + sin(now * 9.0 + float(index) * 2.0) * 0.06 * size
			_beam(beams[index], from, aim + side * spread + Vector3.UP * 0.12 * float(index % 2), {"width": 0.07, "flare": 3.0,
				"strength": 0.8 * fade, "ends": 0.2, "reveal": clampf((now - start) / 0.12, 0.0, 1.0),
				"colour": SPRAY_HUES[index]})
		if now < lands_at:
			_glow(from, 0.3, 0.8 * fade, 0.5, 0.3, hue)
	if now < lands_at:
		return
	var k: float = _k(now)
	_glow(aim, 0.9 + 0.2 * k, 1.3 * (1.0 - k), 0.5, 0.3, hue)
	_throw("rays", sparks, aim, (40.0 if kill else 16.0) * size, {"life": 0.7 if kill else 0.4,
		"speed": Vector2(1.0, 2.6) if kill else Vector2(0.8, 1.8), "gravity": Vector3(0.0, 0.5, 0.0),
		"radius": 0.3 if kill else 0.15, "dot": 1.4, "colour": Color.WHITE, "light": 0.0, "hues": SPRAY_HUES})

func _chill(now: float) -> void:
	var aim: Vector3 = _aim()
	var touch: Vector3 = _touch(aim)
	if now < lands_at:
		var u: float = _ahead(now)
		_glow(touch, 0.1 + 0.3 * u, 0.8 * u, 0.5, 0.2)
		return
	var since: float = now - lands_at
	var k: float = _k(now)
	_burst(touch, since, 0.65, 1.2, 0.3, colour.lightened(0.3))
	_ring(aim, 0.9, 0.2 + 0.8 * ease(k, 0.5), 0.6 * (1.0 - k))
	_throw("frost", sparks, aim, 14.0 * size, {"life": 0.6, "explosive": 0.4, "speed": Vector2(0.1, 0.4),
		"gravity": Vector3(0.0, -0.6, 0.0), "radius": 0.3, "dot": 0.9, "colour": colour.lightened(0.3)})
	_throw("mist", puffs, aim, 6.0 * size, {"life": 0.6, "speed": Vector2(0.05, 0.2), "gravity": Vector3(0.0, -0.3, 0.0),
		"radius": 0.25, "dot": 3.0, "colour": colour, "light": 0.3, "alpha": 0.35})
	if kill and since > 0.25:
		_throw("shatter", grit, aim, 20.0 * size, {"life": 0.5, "speed": Vector2(0.8, 2.0), "gravity": Vector3(0.0, -6.0, 0.0),
			"radius": 0.2, "dot": 0.8, "colour": colour.lightened(0.5), "light": 0.2})

func _smother(now: float) -> void:
	var head: Vector3 = head_of(target) if _alive(target) else point + Vector3.UP * 0.5
	var shade: Color = colour.darkened(0.5)
	if now < lands_at:
		var u: float = _ahead(now)
		_throw("close", puffs, head, 14.0 * size, {"life": float(LEAD["smother"]) + 0.3, "speed": Vector2.ZERO,
			"gravity": Vector3.ZERO, "radius": 0.45, "pull": -6.0, "dot": 2.5, "colour": shade, "light": 0.0, "alpha": 0.55})
		_ring(head, 1.0, 1.0 - 0.6 * u, 0.7 * u)
		return
	var since: float = now - lands_at
	var k: float = _k(now)
	_ring(head, 0.9, 0.1 + 0.3 * (1.0 - k), 0.9 * (1.0 - k))
	_glow(head, 0.55, 1.1 * pulse(since, 0.35) + 0.3 * (1.0 - k), 0.1, 0.5)
	if kill:
		_throw("last", grit, head, 10.0 * size, {"life": 0.7, "speed": Vector2(0.2, 0.5), "gravity": Vector3(0.0, 0.8, 0.0),
			"radius": 0.15, "dot": 2.5, "colour": shade, "light": 0.0, "alpha": 0.6})

func _breath(now: float) -> void:
	if not _alive(caster):
		return
	var ahead: Vector3 = forward_of(caster)
	var mouth: Vector3 = head_of(caster) + ahead * 0.15 - Vector3.UP * 0.05
	var aim: Vector3 = _chest() if _alive(target) else mouth + ahead * 3.2 * size - Vector3.UP * 0.6
	var way: Vector3 = aim - mouth
	var start: float = lands_at - float(LEAD["breath"])
	if now >= start:
		var reach: float = way.length() / 0.6
		_throw("wind", puffs, mouth, 26.0 * size, {"life": 0.6, "explosive": 0.3, "direction": way.normalized(), "spread": 16.0,
			"speed": Vector2(reach * 0.7, reach), "gravity": Vector3(0.0, 0.2, 0.0), "dot": 4.0, "colour": colour.darkened(0.6),
			"light": 0.0, "alpha": 0.7})
		_throw("withers", sparks, mouth, 14.0 * size, {"life": 0.5, "explosive": 0.3, "direction": way.normalized(),
			"spread": 20.0, "speed": Vector2(reach * 0.7, reach), "gravity": Vector3.ZERO, "dot": 1.0})
	if now >= lands_at and _alive(target):
		_burst(_chest(), now - lands_at, 0.8, 0.9, 0.4)
	elif now >= start:
		_glow(mouth, 0.3, 0.6 * clampf((now - start) / 0.15, 0.0, 1.0) * (1.0 - _k(now)), 0.1, 0.4)

func _skybolt(now: float) -> void:
	if now < lands_at:
		return
	var feet: Vector3 = _feet()
	var since: float = now - lands_at
	var k: float = _k(now)
	_ring(feet + Vector3.UP * 0.03, 2.2, 0.1 + 0.9 * ease(k, 0.35), 1.0 - k, true, colour.lightened(0.2))
	_burst(feet + Vector3.UP * 0.25, since, 1.0, 1.4, 0.2, colour.lightened(0.4))
	_throw("ground", sparks, feet + Vector3.UP * 0.05, 22.0 * size, {"life": 0.4, "speed": Vector2(1.2, 3.0),
		"spread": 70.0, "gravity": Vector3(0.0, -7.0, 0.0), "dot": 1.0})
	if since >= 0.12:
		_throw("scorch", puffs, _chest() if kill else feet + Vector3.UP * 0.1, (16.0 if kill else 8.0) * size,
			{"life": 0.9 if kill else 0.5, "speed": Vector2(0.2, 0.6), "gravity": Vector3(0.0, 1.2, 0.0),
			"radius": 0.25 if kill else 0.18, "dot": 5.0 if kill else 4.0, "colour": SCORCH.lightened(0.35) if kill else SCORCH,
			"light": 0.05, "alpha": 0.8})
	if _alive(target):
		_crackle(beam_c, target, now, 1.0 - k)

func _debris(now: float) -> void:
	var head: Vector3 = head_of(target) if _alive(target) else point
	var drop: float = float(LEAD["debris"])
	var above: Vector3 = head + Vector3.UP * 4.9 * drop * drop
	if now < lands_at - drop:
		return
	_throw("stones", grit, above, 14.0 * size, {"life": drop + 0.25, "explosive": 0.85, "direction": Vector3.DOWN,
		"spread": 25.0, "speed": Vector2(0.0, 0.3), "gravity": Vector3(0.0, -9.8, 0.0), "damping": 0.0, "radius": 0.22,
		"dot": 1.8, "colour": GRIT, "light": 0.05})
	if now < lands_at:
		_throw("dust", puffs, above, 10.0 * size, {"life": drop + 0.2, "explosive": 0.6, "direction": Vector3.DOWN,
			"speed": Vector2(0.6, 1.2), "gravity": Vector3(0.0, -4.0, 0.0), "damping": 0.3, "radius": 0.3, "dot": 4.0,
			"colour": DUST, "light": 0.1, "alpha": 0.5})
	else:
		_throw("settle", puffs, head, 12.0 * size, {"life": 0.6, "speed": Vector2(0.3, 0.8), "gravity": Vector3(0.0, -0.8, 0.0),
			"radius": 0.25, "dot": 4.5, "colour": DUST, "light": 0.1, "alpha": 0.55})

func _quake(t: float) -> void:
	var k: float = clampf(t / float(AFTER["quake"]), 0.0, 1.0)
	_ring(point + Vector3.UP * 0.04, 9.0, 0.05 + 0.95 * ease(k, 0.6), 0.85 * (1.0 - k), true, EARTH)
	_throw("dust", puffs, point + Vector3.UP * 0.05, 30.0 * size, {"life": 0.9, "explosive": 0.5, "speed": Vector2(0.3, 0.9),
		"spread": 40.0, "gravity": Vector3(0.0, 0.3, 0.0), "ring": 1.6, "dot": 5.0, "colour": DUST, "light": 0.1,
		"alpha": 0.45})
	if t >= 0.08:
		_throw("stones", grit, point + Vector3.UP * 0.05, 20.0 * size, {"life": 0.7, "explosive": 0.7,
			"speed": Vector2(1.0, 2.2), "spread": 30.0, "gravity": Vector3(0.0, -9.8, 0.0), "damping": 0.0, "ring": 1.0,
			"dot": 0.9, "colour": GRIT, "light": 0.05})

func _dust(t: float) -> void:
	if t < FALL_LANDS:
		return
	var at: Vector3 = target.global_position if _alive(target) else point
	_throw("dust", puffs, at + Vector3.UP * 0.05, 12.0 * size, {"life": 0.55, "speed": Vector2(0.3, 0.8), "spread": 80.0,
		"gravity": Vector3(0.0, 0.2, 0.0), "ring": 0.35, "dot": 4.0, "colour": DUST, "light": 0.1, "alpha": 0.5})

func _worn() -> EntityView:
	return target if _alive(target) else caster if _alive(caster) else null

func _aura(t: float) -> void:
	var view: EntityView = _worn()
	if view == null:
		return
	var k: float = clampf(t / float(AFTER["aura"]), 0.0, 1.0)
	var bloom: float = smoothstep(0.0, 0.25, k) * (1.0 - smoothstep(0.4, 1.0, k))
	_glow(chest_of(view), 1.5, 0.75 * bloom, 0.15, 0.1)
	_ring(chest_of(view), 1.3, 0.2 + 0.8 * ease(k, 0.4), 0.5 * (1.0 - k))
	_throw("motes", sparks, chest_of(view), 12.0 * size, {"life": 0.8, "explosive": 0.2, "speed": Vector2(0.2, 0.5),
		"gravity": Vector3(0.0, 1.0, 0.0), "radius": 0.35, "dot": 0.9})

func _ward(t: float) -> void:
	var view: EntityView = _worn()
	if view == null:
		return
	var k: float = clampf(t / float(AFTER["ward"]), 0.0, 1.0)
	var at: Vector3 = view.global_position + Vector3.UP * height_of(view) * 1.05 * ease(k, 0.6)
	_ring(at, 1.0, 0.85, 0.8 * (1.0 - 0.6 * k), true)
	_glow(at, 0.9, 0.35 * (1.0 - k), 0.0, 0.0)

func _disc(t: float) -> void:
	var view: EntityView = _worn()
	if view == null:
		return
	var ahead: Vector3 = forward_of(view)
	var at: Vector3 = chest_of(view) + ahead * 0.4
	var k: float = clampf(t / float(AFTER["disc"]), 0.0, 1.0)
	_ring(at, 0.9, 0.3 + 0.6 * ease(k, 0.3), 0.8 * (1.0 - k), false, colour, ahead)
	_glow(at, 0.7, 0.6 * (1.0 - k) * smoothstep(0.0, 0.15, k), 0.3, 0.2)
