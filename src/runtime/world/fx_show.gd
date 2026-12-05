class_name FxShow
extends Node3D

# One effect playing (FEAT.520): a node of FxPlayer's pool, never made per hit. It holds the same few pieces whatever
# it plays -- a glow, a ring, two strips, sparks and puffs -- and a look (LOOKS) says which of them it moves and how,
# frame by frame, from the times it was given: when it started and, for a spell that strikes, the moment the blow lands
# (CombatDirector's impact time, never one of its own). Everything is drawn in three shaders of the project's
# (fx_glow, fx_ring, fx_beam: one material of each per show, its uniforms set here; no per-instance uniforms) and the
# fires' spark and smoke materials for the particles. No lights, no trails, no meshes built per frame.
#
# Its size comes from one number, `size` (FxPlayer.scale_of() of the spell's level, times the setting's share), and
# how many dots it throws from `share`; nothing else makes an effect larger.

const GLOW_SHADER: Shader = preload("res://src/runtime/world/shaders/fx_glow.gdshader")
const RING_SHADER: Shader = preload("res://src/runtime/world/shaders/fx_ring.gdshader")
const BEAM_SHADER: Shader = preload("res://src/runtime/world/shaders/fx_beam.gdshader")

## The looks a cue of data/fx/effects.json may name.
const LOOKS: PackedStringArray = ["gather", "release", "fizzle", "backfire", "orb", "bolt", "flame", "grasp", "heal", "sparks"]
## How long each look plays from its start (orb, bolt, flame and grasp: after the blow lands); a gather is held until
## let go. Short, as the user asked ("No awfully flashy and long lasting effects"): a second at most but the heal.
const AFTER: Dictionary[String, float] = {"release": 0.45, "fizzle": 0.8, "backfire": 0.6, "orb": 0.42, "bolt": 0.2,
	"flame": 0.35, "grasp": 0.35, "heal": 1.6, "sparks": 0.5}
## An orb's flight: it is launched this long before the blow lands and arrives exactly then (never delaying the
## hit); with less time left it is drawn from where it would be by now.
const FLIGHT: float = 0.3
## How long a gather takes to go out once let go, and a show finished early.
const LET_GO: float = 0.2
const CUT: float = 0.1
## The strip: this many quads from 0 to 1 along z.
const STRIP_QUADS: int = 24

static var _strip: ArrayMesh

var cue: String = ""
var look: String = ""
var colour: Color = Color.WHITE
## The scale (FxPlayer.scale_of() of the level, times the setting's) and the share of dots thrown.
var size: float = 1.0
var share: float = 1.0
var caster: EntityView = null
var target: EntityView = null
## Where the show plays when it has no figure to play on (a clang, or the air ahead of a caster with no target).
var point: Vector3 = Vector3.ZERO
var started: float = 0.0
var lands_at: float = 0.0
## Until when it plays; INF while a gather is held.
var until: float = 0.0
var priority: int = 0
var live: bool = false
## When a held gather was let go, or -1.
var let_go_at: float = -1.0

var glow := MeshInstance3D.new()
var ring := MeshInstance3D.new()
var beam_a := MeshInstance3D.new()
var beam_b := MeshInstance3D.new()
var sparks := CPUParticles3D.new()
var puffs := CPUParticles3D.new()
var _from: Vector3 = Vector3.ZERO
var _thrown: Dictionary[String, bool] = {}

func _init() -> void:
	name = "FxShow"
	for piece: MeshInstance3D in [glow, ring]:
		piece.mesh = FireView.dot(1.0)
	for piece: MeshInstance3D in [beam_a, beam_b]:
		piece.mesh = strip()
	glow.material_override = _material(GLOW_SHADER)
	ring.material_override = _material(RING_SHADER)
	beam_a.material_override = _material(BEAM_SHADER)
	beam_b.material_override = _material(BEAM_SHADER)
	for piece: MeshInstance3D in [glow, ring, beam_a, beam_b]:
		DrawReach.none(piece)
		piece.visible = false
		add_child(piece)
	_particles(sparks, FireView.spark_material())
	_particles(puffs, FireView.smoke_material())
	visible = false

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

## The strip every beam and ribbon is drawn on: STRIP_QUADS quads along z from 0 to 1, one unit wide (UV.x across,
## UV.y along); fx_beam.gdshader turns and moves it. Its bounds are kept wide, since the shader moves it aside.
static func strip() -> ArrayMesh:
	if _strip != null:
		return _strip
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
	_strip = ArrayMesh.new()
	_strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_strip.custom_aabb = AABB(Vector3(-2.0, -2.0, -1.0), Vector3(4.0, 4.0, 3.0))
	return _strip

# -- Starting and ending ------------------------------------------------------------------------------------------------

func begin(now: float) -> void:
	live = true
	visible = true
	let_go_at = -1.0
	_thrown.clear()
	started = now
	if look == "gather":
		until = INF
	elif look in ["orb", "bolt", "flame", "grasp"]:
		until = maxf(lands_at, now) + float(AFTER[look])
	else:
		until = now + float(AFTER.get(look, 0.5))
	_from = hands_of(caster) if caster != null else point

## A held gather goes out (its ring ended, its spell released or broken).
func let_go(now: float) -> void:
	if live and let_go_at < 0.0:
		let_go_at = now
		until = now + LET_GO

## Finished early, to make room for another (FxPlayer's budget).
func cut(now: float) -> void:
	until = minf(until, now + CUT)

## Everything hidden and the show back in the pool.
func stop() -> void:
	live = false
	visible = false
	caster = null
	target = null
	for piece: MeshInstance3D in [glow, ring, beam_a, beam_b]:
		piece.visible = false
	sparks.emitting = false
	puffs.emitting = false

# -- Where on a figure ----------------------------------------------------------------------------------------------------

## Where a figure's hands are: between both hands where it has both bones and holds them near each other, the right
## hand otherwise (CombatBlows.hand_of()), its chest where it has no hand bone.
static func hands_of(view: EntityView) -> Vector3:
	var right: Vector3 = CombatBlows.hand_of(view)
	var skeleton: Skeleton3D = view.skeleton
	if skeleton != null and is_instance_valid(skeleton):
		var bone: int = skeleton.find_bone("LeftHand")
		if bone >= 0:
			var left: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
			if left.distance_to(right) < height_of(view) * 0.35:
				return (left + right) * 0.5
	return right

static func height_of(view: EntityView) -> float:
	var height: float = view.figure_height() * view.global_transform.basis.get_scale().y
	return height if height > 0.1 else 1.8

static func chest_of(view: EntityView) -> Vector3:
	return view.global_position + Vector3.UP * height_of(view) * 0.62

func _alive(view: EntityView) -> bool:
	return view != null and is_instance_valid(view) and view.is_inside_tree()

## Where the show's spell goes: the target's chest, or the point it was given (ahead of a caster with no target).
func _aim() -> Vector3:
	return chest_of(target) if _alive(target) else point

func _hands() -> Vector3:
	if _alive(caster):
		_from = hands_of(caster)
	return _from

# -- Frame by frame -------------------------------------------------------------------------------------------------------

## Moves every piece for `now`; false once the show is over (FxPlayer puts it back in the pool).
func advance(now: float) -> bool:
	if not live:
		return false
	if now >= until or (look == "gather" and not _alive(caster)):
		stop()
		return false
	for piece: MeshInstance3D in [glow, ring, beam_a, beam_b]:
		piece.visible = false
	var t: float = now - started
	match look:
		"gather": _gather(now, t)
		"release": _release(t)
		"fizzle": _fizzle(t)
		"backfire": _backfire(t)
		"orb": _orb(now)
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

## A strip from `from` to `to` (fx_beam.gdshader).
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
	material.set_shader_parameter("colour", colour)
	var defaults: Dictionary = {"strength": 1.0, "width": 0.06, "jag": 0.0, "rate": 18.0, "twist": 0.0, "turns": 1.0,
		"spin": 3.0, "reveal": 1.0, "tail": 0.0, "ends": 0.08, "seed": 0.0}
	for key: String in defaults:
		var value: float = float(parameters.get(key, defaults[key]))
		if key in ["width", "jag", "twist"]:
			value *= size
		material.set_shader_parameter(key, value)

## Throws `dots` once (each burst of a show only once, by `key`): `amount` dots scaled by the share, from `at`.
func _throw(key: String, dots: CPUParticles3D, at: Vector3, amount: float, spec: Dictionary) -> void:
	if _thrown.has(key):
		return
	_thrown[key] = true
	var count: int = int(round(amount * share))
	if count < 1:
		return
	dots.amount = count
	dots.lifetime = float(spec.get("life", 0.4))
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
	dots.scale_amount_min = float(spec.get("dot", 1.0)) * size
	dots.scale_amount_max = float(spec.get("dot", 1.0)) * size * 1.3
	var tint: Color = spec.get("colour", colour)
	var ramp: Gradient = dots.color_ramp
	ramp.set_color(0, Color(tint.lightened(0.45), 1.0))
	ramp.set_color(1, Color(tint.darkened(0.3), 0.0))
	dots.global_transform = Transform3D(Basis.IDENTITY, at)
	dots.restart()
	dots.emitting = true

# -- The looks --------------------------------------------------------------------------------------------------------------

## Light gathering in the caster's hands while the cast is held, growing as the delayed-action ring fills (the same
## curve, CastRing.indeterminate()), neutral for everybody (the player's own spell is not known at the start); out
## within LET_GO once let go.
func _gather(now: float, t: float) -> void:
	var charge: float = CastRing.indeterminate(t)
	var out: float = 1.0 if let_go_at < 0.0 else clampf(1.0 - (now - let_go_at) / LET_GO, 0.0, 1.0)
	_glow(_hands(), 0.16 + 0.16 * charge, (0.35 + 0.5 * charge) * out, 0.4, 0.3)

## The spell goes off: the gathered light snaps outward from the hands, a ring wave and a few sparks.
func _release(t: float) -> void:
	var k: float = clampf(t / float(AFTER["release"]), 0.0, 1.0)
	var at: Vector3 = _hands()
	_glow(at, 0.28 + 0.3 * k, 1.1 * pow(1.0 - k, 1.5), 0.5)
	_ring(at, 1.0, 0.15 + 0.85 * ease(k, 0.4), 0.9 * (1.0 - k))
	_throw("burst", sparks, at, 12.0 * size, {"life": 0.35, "speed": Vector2(1.0, 2.4)})

## The cast broken: the glow gutters -- two flickers -- and falls away as grey puffs.
func _fizzle(t: float) -> void:
	var at: Vector3 = _hands()
	if t < 0.35:
		var gutter: float = (1.0 if sin(t * 45.0) > 0.0 else 0.15) * (1.0 - t / 0.35)
		_glow(at, 0.2, 0.6 * gutter, 0.2)
	if t >= 0.2:
		_throw("puffs", puffs, at, 9.0, {"life": 0.6, "speed": Vector2(0.2, 0.6), "gravity": Vector3(0.0, -1.2, 0.0),
			"radius": 0.08, "dot": 2.4, "colour": Color(0.55, 0.55, 0.55)})

## The spell backfired: a small dark pop at the caster's own hands (the flinch and the dark wash are the body's,
## CombatDirector's).
func _backfire(t: float) -> void:
	var k: float = clampf(t / float(AFTER["backfire"]), 0.0, 1.0)
	var at: Vector3 = _hands()
	_glow(at, 0.3 + 0.2 * k, 0.9 * pow(1.0 - k, 2.0), 0.1)
	_ring(at, 0.8, 0.1 + 0.9 * ease(k, 0.4), 0.8 * (1.0 - k))
	_throw("burst", sparks, at, 10.0, {"life": 0.4, "speed": Vector2(0.8, 1.8)})
	_throw("puffs", puffs, at, 5.0, {"life": 0.5, "speed": Vector2(0.2, 0.5), "gravity": Vector3(0.0, 0.4, 0.0),
		"radius": 0.06, "dot": 2.0, "colour": colour.darkened(0.4)})

## The impact on the one struck: a flash, a ring and sparks, all by the show's size.
func _impact(now: float, flash: float, dots: float, spec: Dictionary = {}) -> void:
	var k: float = clampf((now - lands_at) / float(AFTER[look]), 0.0, 1.0)
	var at: Vector3 = _aim()
	_glow(at, flash * (0.75 + 0.6 * k), 1.2 * pow(1.0 - k, 1.3), 0.5)
	_ring(at, flash * 2.0, 0.1 + 0.9 * ease(k, 0.4), 0.8 * (1.0 - k))
	_throw("impact", sparks, at, dots * size, spec)

## Where the flight is at `now`, 0 at the hands to 1 at the target; below 0 before the launch.
func flight(now: float) -> float:
	return 1.0 - (lands_at - now) / FLIGHT

## An orb (fireball, magic missile): from the hands on a short arc, with a streak behind it, arriving as the blow lands.
func _orb(now: float) -> void:
	if now >= lands_at:
		_impact(now, 0.45, 18.0, {"life": 0.5, "speed": Vector2(1.2, 3.2), "gravity": Vector3(0.0, -4.0, 0.0)})
		return
	var u: float = flight(now)
	if u < 0.0 or caster == null:
		return
	var at: Vector3 = orb_at(u)
	_glow(at, 0.3, 1.0, 0.6)
	_beam(beam_a, orb_at(maxf(0.0, u - 0.35)), at, {"width": 0.1, "strength": 0.55, "ends": 0.0, "tail": 0.0})

func orb_at(u: float) -> Vector3:
	return _hands().lerp(_aim(), u) + Vector3.UP * 0.35 * size * 4.0 * u * (1.0 - u)

## A bolt (lightning bolt): a jagged strip from the hands to the target, drawn anew many times a second, there for a
## moment before the blow lands and a moment after.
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

## Burning hands: a short fan of flame from the hands to the one struck, at arm's reach, then flames on it.
func _flame(now: float) -> void:
	var at: Vector3 = _hands()
	var aim: Vector3 = _aim()
	if now >= lands_at - 0.2 and caster != null:
		var way: Vector3 = aim - at
		_throw("fan", sparks, at, 26.0 * size, {"life": 0.32, "explosive": 0.4, "direction": way.normalized(),
			"spread": 16.0, "speed": Vector2(way.length() / 0.32 * 0.8, way.length() / 0.32 * 1.1),
			"gravity": Vector3(0.0, 1.0, 0.0), "dot": 1.4})
		if now < lands_at:
			_glow(at, 0.22, 0.8, 0.4)
	if now >= lands_at:
		var k: float = clampf((now - lands_at) / float(AFTER["flame"]), 0.0, 1.0)
		_glow(aim, 0.55 + 0.2 * k, 1.0 * (1.0 - k), 0.3, 0.4)

## Shocking grasp: crackling arcs from the hand to the one struck and over it.
func _grasp(now: float) -> void:
	if now < lands_at - 0.1:
		return
	var aim: Vector3 = _aim()
	var k: float = clampf((now - lands_at) / float(AFTER["grasp"]), 0.0, 1.0)
	var seed: float = floor(now * 14.0) * 0.291
	var strength: float = 1.0 - k
	if caster != null:
		_beam(beam_a, _hands(), aim, {"width": 0.035, "jag": 0.1, "rate": 24.0, "strength": strength, "ends": 0.02,
			"seed": fmod(seed, 1.0)})
	var round_it: Vector3 = Vector3(cos(seed * 9.0), 0.0, sin(seed * 9.0)) * 0.22
	_beam(beam_b, aim - Vector3.UP * 0.35 + round_it, aim + Vector3.UP * 0.3 - round_it, {"width": 0.03, "jag": 0.12,
		"rate": 24.0, "strength": strength * 0.8, "ends": 0.02, "seed": fmod(seed + 0.4, 1.0)})
	if now >= lands_at:
		_glow(aim, 0.35, 0.7 * strength, 0.4, 0.6)
		_throw("impact", sparks, aim, 10.0 * size, {"life": 0.3, "speed": Vector2(1.0, 2.2)})

## A heal: two ribbons of light winding up round the one healed from its feet, motes rising, a ring at its feet, and a
## gentle glow as it ends; one strength for now (MMapper does not yet say which heal it was: FEAT.523).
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

## A parried blow's clang: a short burst of sparks between the blades, thrown out and falling.
func _sparks(_t: float) -> void:
	_throw("clang", sparks, point, 14.0, {"life": 0.35, "speed": Vector2(1.2, 2.8), "dot": 0.9})
