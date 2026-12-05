class_name SocialBillboard
extends Sprite3D

# A stamp raised over someone's head when they use a social: a dwarf bowing, an orc spitting. Cheap
# and a little out of the game's style, on purpose: MUME's socials are many and funny, and animating
# each one on every body is not worth it.
#
# Three cases, one language (TODO 7.13, docs/current/session-and-protocol.md, "Socials"):
#
#   * Untargeted ("Bob smiles happily."): it pops up over the actor, holds and fades.
#   * At someone else ("Bob smiles at Sam."): it pops over the actor, flies in a short arc to the
#     target, lands over the target's head, pulses once, holds and fades. The arc leaves a dotted
#     trail in the category's colour, bowed upward on screen: a social is never drawn straight,
#     which is how a blow's tether (on the floor, red) and a spell bolt (a straight streak) go.
#   * At you ("Bob smiles at you."): the same arc, landing at the screen edge nearest the player's
#     figure (or where the director says in first person), held a beat longer, with a faint ring at
#     the actor's feet so the eye finds who did it.
#
# By you ("You smile at Sam.", only from MMapper.Room.Social with actor "you") it flies from the
# player's figure, or in first person from the bottom of the screen.
#
# The picture is assets/ui/socials/<race>/<social>.png, else assets/ui/socials/_default/<social>.png
# (an OpenMoji glyph on the parchment disc, tools/build_social_icons.py), else a disc drawn here in
# the social's category colour with the first letters of its name. A second social by the same
# figure replaces the first in place rather than stacking over it.
#
# Size and place: about a third of the figure's height on screen (within MIN_PIXELS and MAX_PIXELS,
# so it neither vanishes when the camera pulls back nor covers the room close up), its lower edge
# just over the nameplate, so the name reads under the picture. In a fight it is drawn smaller, has
# no pop, and flies faster on a thinner trail (`combat`). It is drawn through walls: it is about
# someone in the player's own room.
#
# The node is a child of the figure it belongs to, so it goes when the figure goes, but top_level:
# it is placed in world space every frame, which is what lets it leave the figure and fly.

const ART_ROOT: String = "res://assets/ui/socials/"
const DEFAULT_RACE: String = "_default"
const NODE_NAME: String = "SocialBillboard"

## Where it goes: nowhere (over the actor), to another figure, or to the player's screen edge.
const AIM_NONE: int = 0
const AIM_FIGURE: int = 1
const AIM_YOU: int = 2

## The life of one, in seconds: popping up, over the actor before it flies, the flight, the pulse
## on landing, held, fading out.
const POP_SECONDS: float = 0.14
const LIFT_SECONDS: float = 0.22
const FLIGHT_SECONDS: float = 0.5
const PULSE_SECONDS: float = 0.22
const HOLD_SECONDS: float = 1.0
const FADE_SECONDS: float = 0.4
## A stamp aimed at the player is held this much longer: it is the one the player must not miss.
const YOU_HOLD_EXTRA: float = 0.6
## In a fight: no pop, a shorter wait before the flight, a faster flight, a shorter hold, and the
## stamp at this share of its size.
const COMBAT_LIFT_SECONDS: float = 0.08
const COMBAT_FLIGHT_SECONDS: float = 0.3
const COMBAT_HOLD_SECONDS: float = 0.7
const COMBAT_SHRINK: float = 0.6

## The stamp's height on screen as a share of its figure's, and the bounds on it, in pixels.
const FIGURE_SHARE: float = 1.0 / 3.0
const MIN_PIXELS: float = 28.0
const MAX_PIXELS: float = 150.0
## Its size where it lands at the player's screen edge, or starts from the bottom of the screen in
## first person: the actor's own, within these bounds.
const EDGE_MIN_PIXELS: float = 48.0
const EDGE_MAX_PIXELS: float = 96.0
## The nameplate's height over the figure (EntityView.configure_creature), for a holder that is not
## an EntityView; and the clearance kept over the plate's text, in pixels (its half height and a gap).
const PLATE_ABOVE: float = 0.32
const PLATE_CLEAR_PIXELS: float = 12.0

## How high the arc bows, as a share of the distance flown, within bounds in room units.
const ARC_SHARE: float = 0.18
const ARC_MIN: float = 0.2
const ARC_MAX: float = 1.2
## The trail: dots along the arc flown so far, their size on screen, and how fast it goes on landing.
## The dots are parchment and the category's dark rim colour in turn, like the disc, so the trail
## reads on pale ground and dark alike.
const TRAIL_DOTS: int = 26
const TRAIL_PIXELS: float = 6.0
const COMBAT_TRAIL_PIXELS: float = 3.0
const PARCHMENT := Color(0.93, 0.89, 0.78)
const TRAIL_FADE_SECONDS: float = 0.35
## The faint ring at the feet of someone who socials at the player.
const GLOW_COLOUR := Color(1.0, 0.82, 0.45, 0.5)

## The placeholder disc's size in pixels, and the size an icon of any resolution is drawn at in
## world units before the screen-size correction.
const PLACEHOLDER_SIZE: int = 128
const WORLD_SIZE: float = 0.5
## Textures by path, and "" for a path that has none, so a missing file is looked for once.
static var _textures: Dictionary[String, Texture2D] = {}
static var _missing: Dictionary[String, bool] = {}
static var _placeholders: Dictionary[String, Texture2D] = {}

var social: String = ""
var race: String = ""
var category_id: String = ""
var age: float = 0.0
## Where the texture came from: "race", "default" or "placeholder".
var art: String = ""
var aim: int = AIM_NONE
## Drawn the fight's way: smaller, no pop, a faster flight on a thinner trail.
var combat: bool = false
## Who did it and their height; null where the stamp starts from a point on the screen instead
## (`start_screen`), as the player's own social does in first person.
var actor_view: Node3D
var actor_height: float = EntityView.HEIGHT
var start_screen := Vector2(-1.0, -1.0)
## Where it flies: a figure and its height, or for AIM_YOU a Callable giving the screen point.
var target_view: Node3D
var target_height: float = EntityView.HEIGHT
var you_point: Callable = Callable()

var _trail: MultiMeshInstance3D
## The newest trail dot's size in room units, as last drawn (read back by the test: a headless
## rendering server does not keep instance transforms).
var trail_width: float = 0.0
var _glow: MeshInstance3D

func _init() -> void:
	name = NODE_NAME
	top_level = true
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shaded = false
	transparent = true
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	no_depth_test = true
	render_priority = 3
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Raises the stamp for `social_name` on `holder` -- the actor's figure, or a stage node where the
## stamp belongs to no figure -- or restarts the one already there with the new social. `height` is
## the actor's height in its own units; `category` colours the placeholder and the trail. `aim`:
##   actor         the figure it pops over (default: the holder; null to start from start_screen)
##   start_screen  a screen point to start from where there is no actor figure
##   target        a figure to fly to, with target_height
##   you           a Callable returning the screen point to fly to (the player's edge)
##   combat        drawn the fight's way
static func raise(holder: Node3D, social_name: String, race_id: String, category_name: String,
		height: float, aim_spec: Dictionary = {}) -> SocialBillboard:
	if holder == null:
		return null
	var board := holder.get_node_or_null(NODE_NAME) as SocialBillboard
	if board == null or board.is_queued_for_deletion():
		board = SocialBillboard.new()
		holder.add_child(board)
	var actor: Node3D = holder
	if aim_spec.has("actor"):
		var actor_value: Variant = aim_spec["actor"]
		actor = actor_value if actor_value is Node3D else null
	board.actor_view = actor
	board.actor_height = height
	board.start_screen = aim_spec.get("start_screen", Vector2(-1.0, -1.0))
	var target_value: Variant = aim_spec.get("target")
	board.target_view = target_value if target_value is Node3D else null
	board.target_height = TypedRead.num(aim_spec, "target_height", EntityView.HEIGHT)
	board.you_point = aim_spec.get("you", Callable())
	board.combat = TypedRead.flag(aim_spec, "combat")
	board.aim = AIM_NONE
	if board.target_view != null:
		board.aim = AIM_FIGURE
	elif board.you_point.is_valid():
		board.aim = AIM_YOU
	board.show_social(social_name, race_id, category_name)
	return board

func show_social(social_name: String, race_id: String, category_name: String) -> void:
	social = social_name
	race = race_id
	category_id = category_name
	var found: Array = texture_for(race_id, social_name, category_name)
	texture = found[0]
	art = found[1]
	pixel_size = WORLD_SIZE / float(maxi(texture.get_height(), 1))
	age = 0.0
	modulate = Color(1, 1, 1, 1)
	visible = true
	_prepare_trail()
	_prepare_glow()
	_apply(0.0)

# -- The timeline ------------------------------------------------------------------------

func pop_seconds() -> float:
	return 0.0 if combat else POP_SECONDS

func lift_seconds() -> float:
	if aim == AIM_NONE:
		return 0.0
	return COMBAT_LIFT_SECONDS if combat else LIFT_SECONDS

func flight_seconds() -> float:
	if aim == AIM_NONE:
		return 0.0
	return COMBAT_FLIGHT_SECONDS if combat else FLIGHT_SECONDS

func pulse_seconds() -> float:
	if aim == AIM_NONE:
		return 0.0
	return PULSE_SECONDS * (0.7 if combat else 1.0)

func hold_seconds() -> float:
	return (COMBAT_HOLD_SECONDS if combat else HOLD_SECONDS) + (YOU_HOLD_EXTRA if aim == AIM_YOU else 0.0)

## When it leaves the actor, and when it lands.
func launch_time() -> float:
	return pop_seconds() + lift_seconds()

func landing_time() -> float:
	return launch_time() + flight_seconds()

func lifetime() -> float:
	return landing_time() + pulse_seconds() + hold_seconds() + FADE_SECONDS

## How far along the flight it is at `time`, eased in and out: 0 at the actor, 1 landed.
func progress(time: float) -> float:
	if aim == AIM_NONE or flight_seconds() <= 0.0:
		return 0.0
	var linear: float = clampf((time - launch_time()) / flight_seconds(), 0.0, 1.0)
	return 0.5 - 0.5 * cos(PI * linear)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"bodies.social_billboard")
	process_frame_work(delta)
	FrameBudget.end(&"bodies.social_billboard")

func process_frame_work(delta: float) -> void:
	age += delta
	if age >= lifetime():
		queue_free()
		return
	_apply(age)

## Everything at `time` seconds into its life: where it is, how big, how opaque; the trail and the ring.
func _apply(time: float) -> void:
	var alpha: float = 1.0
	var fade_from: float = lifetime() - FADE_SECONDS
	if time > fade_from:
		alpha = 1.0 - clampf((time - fade_from) / FADE_SECONDS, 0.0, 1.0)
	modulate = Color(1, 1, 1, alpha)
	var point: Vector3 = point_at(time)
	global_position = point
	var factor: float = pop_factor(time) * pulse_factor(time) * (COMBAT_SHRINK if combat else 1.0)
	var camera: Camera3D = _camera()
	var world: float
	if camera != null:
		world = pixels_at(time) * world_per_pixel(camera, point)
	else:
		world = lerpf(actor_height, target_height, progress(time)) * FIGURE_SHARE
	scale = Vector3.ONE * maxf(world * factor / WORLD_SIZE, 0.001)
	_apply_trail(time)
	_apply_glow(time, alpha)

## The pop: overshoots a little and settles, the way a speech bubble springs up. None in a fight.
func pop_factor(time: float) -> float:
	var seconds: float = pop_seconds()
	if seconds <= 0.0 or time >= seconds:
		return 1.0
	var t: float = time / seconds
	return 0.35 + 0.65 * (1.0 + 0.25 * sin(t * PI)) * t

## The pulse on landing: swells once and settles.
func pulse_factor(time: float) -> float:
	var seconds: float = pulse_seconds()
	if seconds <= 0.0 or time < landing_time() or time > landing_time() + seconds:
		return 1.0
	return 1.0 + 0.28 * sin(PI * (time - landing_time()) / seconds)

# -- Where it is ---------------------------------------------------------------------------

## Where it is at `time`: over the actor, along the arc, or where it landed.
func point_at(time: float) -> Vector3:
	var start: Vector3 = start_point()
	if aim == AIM_NONE or time <= launch_time():
		return start
	var end: Vector3 = end_point()
	var along: float = progress(time)
	if along >= 1.0:
		return end
	return arc_point(start, end, arc_lift(start, end), along, _up())

## Over the actor's head, or the start point on the screen.
func start_point() -> Vector3:
	if is_instance_valid(actor_view):
		return head_point(actor_view, actor_height, _figure_pixels(actor_view, actor_height))
	return screen_point(start_screen)

## Over the target's head, or at the player's screen edge.
func end_point() -> Vector3:
	if aim == AIM_FIGURE and is_instance_valid(target_view):
		return head_point(target_view, target_height, _figure_pixels(target_view, target_height))
	if aim == AIM_YOU and you_point.is_valid():
		var you_at: Vector2 = you_point.call()
		return screen_point(you_at)
	return start_point()

## A point along the arc from `from` to `to`, `along` of the way (0 to 1), bowed by `lift` along `up`.
static func arc_point(from: Vector3, to: Vector3, lift: float, along: float, up: Vector3 = Vector3.UP) -> Vector3:
	return from.lerp(to, along) + up * lift * 4.0 * along * (1.0 - along)

## How high the arc from `from` to `to` bows: with the distance, within bounds; lower in a fight.
func arc_lift(from: Vector3, to: Vector3) -> float:
	return clampf(from.distance_to(to) * ARC_SHARE, ARC_MIN, ARC_MAX) * (0.7 if combat else 1.0)

## The stamp's centre over a figure: the nameplate's point, then up by the plate's clearance and
## half the stamp, on screen. With no camera, the same in room units.
func head_point(view: Node3D, height: float, pixels: float) -> Vector3:
	var plate_y: float = height + PLATE_ABOVE
	var figure := view as EntityView
	if figure != null:
		plate_y = figure.plate.position.y
	var grown: float = view.global_transform.basis.get_scale().y
	var anchor: Vector3 = view.global_position + Vector3.UP * plate_y * grown
	var camera: Camera3D = _camera()
	if camera == null or pixels <= 0.0:
		return anchor + Vector3.UP * (0.12 + height * grown * FIGURE_SHARE * 0.5)
	var size: float = pixels * (COMBAT_SHRINK if combat else 1.0)
	return anchor + camera.global_transform.basis.y * world_per_pixel(camera, anchor) * (PLATE_CLEAR_PIXELS + size * 0.5)

## A point on the screen as a point in the world, as deep as the actor stands (or six units).
func screen_point(screen: Vector2) -> Vector3:
	var camera: Camera3D = _camera()
	if camera == null:
		return global_position
	var depth: float = 6.0
	if is_instance_valid(actor_view):
		depth = maxf(camera.global_position.distance_to(actor_view.global_position), camera.near + 0.5)
	return camera.project_position(screen, depth)

## The screen edge point nearest `point` inside `rect`, `inset` pixels in from the edge: where a
## stamp aimed at the player lands. Ties go to the bottom edge, then the sides.
static func nearest_edge(rect: Rect2, point: Vector2, inset: float) -> Vector2:
	var inner: Rect2 = rect.grow(-inset)
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		return rect.get_center()
	var p := Vector2(clampf(point.x, inner.position.x, inner.end.x), clampf(point.y, inner.position.y, inner.end.y))
	var to_bottom: float = inner.end.y - p.y
	var to_left: float = p.x - inner.position.x
	var to_right: float = inner.end.x - p.x
	var to_top: float = p.y - inner.position.y
	var least: float = minf(minf(to_bottom, to_top), minf(to_left, to_right))
	if is_equal_approx(least, to_bottom):
		return Vector2(p.x, inner.end.y)
	if is_equal_approx(least, to_left):
		return Vector2(inner.position.x, p.y)
	if is_equal_approx(least, to_right):
		return Vector2(inner.end.x, p.y)
	return Vector2(p.x, inner.position.y)

# -- How big it is --------------------------------------------------------------------------

## Its height on screen at `time`, before the pop, the pulse and the fight's shrink.
func pixels_at(time: float) -> float:
	var from: float = _figure_pixels(actor_view, actor_height) if is_instance_valid(actor_view) else -1.0
	if from <= 0.0:
		from = EDGE_MIN_PIXELS
	if aim == AIM_NONE or time <= launch_time():
		return from
	var to: float = from
	if aim == AIM_FIGURE and is_instance_valid(target_view):
		to = _figure_pixels(target_view, target_height)
		if to <= 0.0:
			to = from
	elif aim == AIM_YOU:
		to = clampf(from, EDGE_MIN_PIXELS, EDGE_MAX_PIXELS)
	return lerpf(from, to, progress(time))

## A third of the figure's height as drawn on screen, within bounds; -1 with no camera.
func _figure_pixels(view: Node3D, height: float) -> float:
	var camera: Camera3D = _camera()
	if camera == null or view == null:
		return -1.0
	var feet: Vector3 = view.global_position
	var head: Vector3 = feet + Vector3.UP * height * view.global_transform.basis.get_scale().y
	if camera.is_position_behind(feet) and camera.is_position_behind(head):
		return MIN_PIXELS
	var drawn: float = camera.unproject_position(feet).distance_to(camera.unproject_position(head))
	return clampf(drawn * FIGURE_SHARE, MIN_PIXELS, MAX_PIXELS)

## Room units per screen pixel at `point`, in either projection.
static func world_per_pixel(camera: Camera3D, point: Vector3) -> float:
	var height: float = float(camera.get_viewport().get_visible_rect().size.y)
	if height < 1.0:
		return 0.01
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		return camera.size / height
	var depth: float = maxf(-(camera.global_transform.affine_inverse() * point).z, camera.near)
	return 2.0 * tan(deg_to_rad(camera.fov) / 2.0) * depth / height

func _camera() -> Camera3D:
	if not is_inside_tree():
		return null
	return get_viewport().get_camera_3d()

## Up on the screen, so the arc always bows upward as seen; the world's up without a camera.
func _up() -> Vector3:
	var camera: Camera3D = _camera()
	return camera.global_transform.basis.y if camera != null else Vector3.UP

# -- The trail and the ring ------------------------------------------------------------------

func _prepare_trail() -> void:
	if aim == AIM_NONE:
		if _trail != null:
			_trail.visible = false
		return
	if _trail == null:
		_trail = MultiMeshInstance3D.new()
		_trail.name = "Trail"
		_trail.top_level = true
		_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dot := ShapeLibrary.make_sphere(0.5, 1.0, 8, 4)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.vertex_color_use_as_albedo = true
		# The dots' colours are in sRGB: without this Forward+ and Mobile take them as linear, paler.
		material.vertex_color_is_srgb = true
		material.no_depth_test = true
		material.render_priority = 2
		dot.material = material
		var dots := MultiMesh.new()
		dots.transform_format = MultiMesh.TRANSFORM_3D
		dots.use_colors = true
		dots.mesh = dot
		dots.instance_count = TRAIL_DOTS
		_trail.multimesh = dots
		add_child(_trail)
	_trail.visible = true

## The dots along the arc flown so far, the newest brightest, gone shortly after the landing.
func _apply_trail(time: float) -> void:
	if _trail == null or aim == AIM_NONE:
		return
	var along: float = progress(time)
	var after: float = time - landing_time()
	var fade: float = 1.0 - clampf(after / TRAIL_FADE_SECONDS, 0.0, 1.0) if after > 0.0 else 1.0
	if time <= launch_time() or fade <= 0.0:
		_trail.visible = false
		return
	_trail.visible = true
	var start: Vector3 = start_point()
	var end: Vector3 = end_point()
	var lift: float = arc_lift(start, end)
	var up: Vector3 = _up()
	var camera: Camera3D = _camera()
	var dark: Color = SocialMatcher.shared().colour_of(category_id).darkened(0.45)
	var dots: MultiMesh = _trail.multimesh
	for index: int in TRAIL_DOTS:
		var share: float = float(index) / float(TRAIL_DOTS - 1)
		var point: Vector3 = arc_point(start, end, lift, along * share, up)
		var size: float = (COMBAT_TRAIL_PIXELS if combat else TRAIL_PIXELS)
		size *= world_per_pixel(camera, point) if camera != null else 0.012
		dots.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * size), point))
		trail_width = size
		var tint: Color = PARCHMENT if index % 2 == 0 else dark
		dots.set_instance_color(index, Color(tint, (0.35 + 0.6 * share) * fade))

func _prepare_glow() -> void:
	var wanted: bool = aim == AIM_YOU and is_instance_valid(actor_view)
	if not wanted:
		if _glow != null:
			_glow.visible = false
		return
	if _glow == null:
		_glow = MeshInstance3D.new()
		_glow.name = "Glow"
		_glow.top_level = true
		var ring := ShapeLibrary.make_torus(0.6, 0.76, 24)
		_glow.mesh = ring
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = GLOW_COLOUR
		_glow.material_override = material
		_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_glow)
	_glow.visible = true

## The faint ring at the feet of whoever socialed at the player, as long as the stamp lives.
func _apply_glow(_time: float, alpha: float) -> void:
	if _glow == null or not _glow.visible or not is_instance_valid(actor_view):
		return
	var grown: float = actor_view.global_transform.basis.get_scale().y * actor_height / EntityView.HEIGHT
	_glow.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(grown, 0.3)),
		actor_view.global_position + Vector3.UP * 0.06)
	var material := _glow.material_override as StandardMaterial3D
	material.albedo_color = Color(GLOW_COLOUR, GLOW_COLOUR.a * alpha)

# -- The picture -----------------------------------------------------------------------------

## The picture for a race's social, and where it came from: [texture, "race"|"default"|"placeholder"].
static func texture_for(race_id: String, social_name: String, category: String) -> Array:
	var clean: String = race_id.strip_edges().to_lower()
	if not clean.is_empty() and clean != DEFAULT_RACE:
		var own: Texture2D = load_art(ART_ROOT + clean + "/" + social_name + ".png")
		if own != null:
			return [own, "race"]
	var fallback: Texture2D = load_art(ART_ROOT + DEFAULT_RACE + "/" + social_name + ".png")
	if fallback != null:
		return [fallback, "default"]
	return [placeholder(social_name, category), "placeholder"]

## An icon file, imported or not: a PNG dropped into the folder works before the editor has
## imported it, read straight from the disk.
static func load_art(path: String) -> Texture2D:
	if _textures.has(path):
		return _textures[path]
	if _missing.has(path):
		return null
	var found: Texture2D = null
	if ResourceLoader.exists(path):
		found = load(path) as Texture2D
	if found == null and FileAccess.file_exists(path):
		var image := Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
			image.generate_mipmaps()
			found = ImageTexture.create_from_image(image)
	if found == null:
		_missing[path] = true
		return null
	_textures[path] = found
	return found

## Forgets what was looked for, so art added while the game runs is found.
static func clear_cache() -> void:
	_textures.clear()
	_missing.clear()

## The disc drawn when no picture exists: the category's colour, a darker rim, and the first two
## letters of the social in pale capitals. Made once per social and kept.
static func placeholder(social_name: String, category: String) -> Texture2D:
	var key: String = social_name + "|" + category
	if _placeholders.has(key):
		return _placeholders[key]
	var colour: Color = SocialMatcher.shared().colour_of(category)
	var image := draw_placeholder(initials(social_name), colour, PLACEHOLDER_SIZE)
	var made := ImageTexture.create_from_image(image)
	_placeholders[key] = made
	return made

static func initials(social_name: String) -> String:
	var letters: String = ""
	for character: String in social_name.to_upper():
		if GLYPHS.has(character):
			letters += character
		if letters.length() == 2:
			break
	return letters

static func draw_placeholder(letters: String, colour: Color, size: int) -> Image:
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var centre: float = (float(size) - 1.0) / 2.0
	var radius: float = float(size) * 0.46
	var rim: float = float(size) * 0.05
	var dark: Color = colour.darkened(0.45)
	var parchment := Color(0.93, 0.89, 0.78)
	for y: int in size:
		for x: int in size:
			var distance: float = Vector2(float(x) - centre, float(y) - centre).length()
			var alpha: float = clampf(radius - distance + 0.5, 0.0, 1.0)
			if alpha <= 0.0:
				image.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			# A little light from the top left, so the disc reads as a token rather than a hole.
			var shade: float = 0.08 * (centre - float(y)) / radius
			var fill: Color = colour.lightened(shade) if shade > 0.0 else colour.darkened(-shade)
			var paint: Color = dark if distance > radius - rim else fill
			image.set_pixel(x, y, Color(paint, alpha))
	# The letters, from a 5 by 7 bitmap font, scaled up and centred.
	var count: int = letters.length()
	if count > 0:
		var cell: int = maxi(size / 22, 1)
		var gap: int = cell * 2
		var width: int = count * 5 * cell + (count - 1) * gap
		var left: int = (size - width) / 2
		var top: int = (size - 7 * cell) / 2
		for index: int in count:
			var rows: Array = GLYPHS.get(letters[index], [])
			for row: int in rows.size():
				for column: int in 5:
					if str(rows[row])[column] != "#":
						continue
					for dy: int in cell:
						for dx: int in cell:
							image.set_pixel(left + index * (5 * cell + gap) + column * cell + dx, top + row * cell + dy, parchment)
	image.generate_mipmaps()
	return image

## Capital letters, five columns by seven rows, for the placeholder.
const GLYPHS: Dictionary = {
	"A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
	"C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
	"D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
	"E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
	"F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
	"G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
	"H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
	"J": ["..###", "...#.", "...#.", "...#.", "...#.", "#..#.", ".##.."],
	"K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
	"L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
	"M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
	"N": ["#...#", "#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#"],
	"O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
	"Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
	"R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
	"S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
	"T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
	"U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
	"W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "#.#.#", ".#.#."],
	"X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
	"Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
	"Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
}
