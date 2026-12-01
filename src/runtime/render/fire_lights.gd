class_name FireLights
extends Node3D
## Real light from the fires that burn in place (FEAT.285; the user, 2026-12-01: "a better torch fire. like, throwing shadows,
## moving and giving more light"; chose a pool of the nearest torches' lights). A FireView gives no light of its own: one light
## per fire ran into the Mobile and Compatibility renderers' limits (8 lights on a mesh, 32 in a frame) and flickered as lights
## were dropped. So a small pool of OmniLights is moved to the fires nearest the character: each flickers as a flame does, fades in
## and out as fires come into and leave the nearest set, and the nearest SHADOWS_MOST cast shadows where the renderer is Forward+.
## Far fires keep the drawn glow only. MapLighting drives it (update()).

## The group every fixed FireView is in (FireView._enter_tree()).
const GROUP: StringName = &"fire_sources"
## How many lights the pool holds: with the room lamps near the character, within the per-mesh limit of the lighter renderers.
const POOL: int = 6
## How many of the nearest cast shadows (Forward+ only).
const SHADOWS_MOST: int = 2
## How far from the character a fire is lit, full to NEAR, gone by FAR.
const NEAR: float = 16.0
const FAR: float = 28.0
## How often the nearest fires are looked for again, in seconds.
const RESEEK: float = 0.25
## How fast a light comes to its strength (per second, exponential).
const RESPONSE: float = 6.0
## Per kind: strength, reach and colour of the light a fire gives.
const KINDS: Dictionary = {
	"torch": {"energy": 1.8, "range": 7.5, "color": Color(1.0, 0.66, 0.36)},
	"brazier": {"energy": 2.2, "range": 9.0, "color": Color(1.0, 0.62, 0.32)},
	"hearth": {"energy": 2.4, "range": 9.5, "color": Color(1.0, 0.6, 0.3)},
	"campfire": {"energy": 2.2, "range": 9.0, "color": Color(1.0, 0.62, 0.32)},
	"candle": {"energy": 0.5, "range": 3.5, "color": Color(1.0, 0.78, 0.5)},
}

var _lights: Array[OmniLight3D] = []
## The fire each light follows (null for none) and the strength it is going to.
var _targets: Array[FireView] = []
var _seek_left: float = 0.0
var _time: float = 0.0
var _shadows: bool = false

func _ready() -> void:
	_shadows = RenderingServer.get_current_rendering_method() == "forward_plus"
	for i: int in range(POOL):
		var light := OmniLight3D.new()
		light.name = "FireLight%d" % i
		light.light_energy = 0.0
		light.visible = false
		light.shadow_enabled = false
		light.omni_attenuation = 1.4
		add_child(light)
		_lights.append(light)
		_targets.append(null)

## Moves the pool to the fires nearest `bearer` and lets each flicker. `dark` is how much the fires count, 1 under rock or at
## night, less in daylight.
func update(delta: float, bearer: Vector3, dark: float) -> void:
	_time += delta
	_seek_left -= delta
	if _seek_left <= 0.0:
		_seek_left = RESEEK
		seek(bearer)
	var ease: float = 1.0 - exp(-RESPONSE * delta)
	for i: int in range(POOL):
		var light: OmniLight3D = _lights[i]
		var fire: FireView = _targets[i]
		var wanted: float = 0.0
		if fire != null and is_instance_valid(fire) and fire.is_visible_in_tree():
			var spec: Dictionary = KINDS.get(fire.kind, KINDS["torch"])
			var off: float = Vector2(fire.global_position.x - bearer.x, fire.global_position.z - bearer.z).length()
			wanted = float(spec["energy"]) * (1.0 - smoothstep(NEAR, FAR, off)) * clampf(dark, 0.0, 1.0) * flicker(i)
		elif fire != null:
			_targets[i] = null
		light.light_energy = lerpf(light.light_energy, wanted, ease)
		light.visible = light.light_energy > 0.02

## A flame's unsteady strength: a slow sway and a quick shiver, apart for each light.
func flicker(i: int) -> float:
	var t: float = _time + float(i) * 1.37
	return 0.86 + 0.08 * sin(t * 7.3) + 0.04 * sin(t * 17.9 + 1.1) + 0.03 * sin(t * 2.1 + 0.4)

## The POOL fires nearest `bearer` within FAR get a light each; a light whose fire left the set fades out (its energy goes to 0
## before it is moved: a fire newly in the set takes a free or faded light).
func seek(bearer: Vector3) -> void:
	var near: Array = []
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var fire := node as FireView
		if fire == null or not fire.is_visible_in_tree():
			continue
		var off: float = Vector2(fire.global_position.x - bearer.x, fire.global_position.z - bearer.z).length()
		if off < FAR:
			near.append([off, fire])
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	near = near.slice(0, POOL)
	var wanted: Array[FireView] = []
	for pair: Array in near:
		wanted.append(pair[1] as FireView)
	# Lights already on a wanted fire keep it; the others are free once faded.
	for i: int in range(POOL):
		if _targets[i] != null and not _targets[i] in wanted:
			_targets[i] = null
	for fire: FireView in wanted:
		if fire in _targets:
			continue
		for i: int in range(POOL):
			if _targets[i] == null and _lights[i].light_energy < 0.05:
				_targets[i] = fire
				var spec: Dictionary = KINDS.get(fire.kind, KINDS["torch"])
				_lights[i].omni_range = float(spec["range"])
				_lights[i].light_color = spec["color"]
				# A little out from the wall and over the flame, so the wall behind it is lit and not cut.
				_lights[i].global_position = fire.global_position + Vector3.UP * 0.25
				break
	# The nearest SHADOWS_MOST cast shadows (Forward+): a shadow per light is a cube map each.
	for i: int in range(POOL):
		var fire: FireView = _targets[i]
		_lights[i].shadow_enabled = _shadows and fire != null and wanted.find(fire) >= 0 and wanted.find(fire) < SHADOWS_MOST
