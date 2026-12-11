class_name LabelKinds
extends RefCounted
## The words drawn over the world, by kind (FEAT.316; the user, 2026-11-18: "make these labels and texts appearing on the screen
## in third person configurable ... distance and dial"). Each kind has an on/off and a size (Settings > Interface > Labels in
## third person; kept in the user settings), and one show-distance rule: how far from the figure its words show is
## DistanceDial.label_reach() (the kind's base, scaled by the dial's tier and by the camera's zoom). The words ask here, each
## frame: SteadyLabel (the exits' words, the way arrows, the letters, the place names), Nameplate (a figure's name, a corpse's
## words, the flee marks) and GroundItemsView (the names of what lies about) each carry their `kind` and call share().
##
## In third person only: the high view and the eyes keep the words as they were (their own outer limits stay: the plates' fade,
## the exit words' visibility range), so share() is 1 and size_factor() 1 there. MapExplorer sends the frame (frame()).
##
##   share(kind, point)      0 where the kind is off or `point` lies past its reach, 1 well within, between over the fade
##   size_factor(kind)       the size setting's factor on the words' pixels

## The kinds, in the order the settings list them, and what the settings call them.
const PLACES: StringName = &"places"
const FIGURES: StringName = &"figures"
const THINGS: StringName = &"things"
const EXITS: StringName = &"exits"
const LETTERS: StringName = &"letters"
const ORDER: Array[StringName] = [PLACES, FIGURES, THINGS, EXITS, LETTERS]
const NAMES: Dictionary[StringName, String] = {PLACES: "Place names", FIGURES: "Names of mobs, people and corpses",
	THINGS: "Names of things on the ground", EXITS: "Words at exits, doors and ways", LETTERS: "Walking letters at the exits"}

## The sizes: small, normal, large; each its factor on the words' pixels.
const SIZES: Dictionary[StringName, float] = {&"small": 0.8, &"normal": 1.0, &"large": 1.3}
const SIZE_NAMES: Dictionary[StringName, String] = {&"small": "Small", &"normal": "Normal", &"large": "Large"}
const SIZE_DEFAULT: StringName = &"normal"

var on: Dictionary[StringName, bool] = {}
var sizes: Dictionary[StringName, StringName] = {}
## The one live state (settings and the frame), read by every word.
static var live := LabelKinds.new()
## The frame as DialFollow last sent it: third person or not, the figure, and each kind's reach.
var third: bool = false
var focus := Vector3.ZERO
var reaches: Dictionary[StringName, float] = {}
var fade: float = 0.25
## The dial's side of the frame (FEAT.299, ReadableSize): the held size rule for this frame, (point: Vector3, pixels: float) ->
## float (DistanceDial.held() at the point's t, which DialFollow binds: the dial lives in rooms/, above these words), or none
## where the held sizes do not apply (the eyes, a room off the dial).
var held_at: Callable = Callable()
## The crowding (FEAT.299, declutter()): each word's share left by the words more important than it, by instance id, easing
## to 0 while a more important word covers it and back to 1 once it is clear.
var room_left: Dictionary[int, float] = {}
## The crowding's lift (FIX.347): how far up the screen a word that can stack (a figure's name, `liftable`) is drawn over its
## own place, in pixels, by instance id, easing to its new place at LIFT_SPEED.
var lifts: Dictionary[int, float] = {}
## Whether the crowding ran this frame (a camera given): then the words read room() and lift().
var crowding: bool = false
## Whether a word was still easing out, back or to its lift at the last frame (at_rest()).
var easing: bool = false

## The words over the world that take part in the crowding rule (declutter()): a node of this group has `kind` and
## word_box(camera) -> Rect2, its box on screen as it would be drawn without the crowding (an empty one: not drawn now).
const WORDS: StringName = &"label_words"
## The importance of the kinds when words overlap, first kept (FEAT.299): the walking letters are the keys, then the names of
## the figures (mobs, people), then what lies about (loot, corpses), the words at the exits, and the place names last. Within a
## kind the word nearer the figure is kept.
const IMPORTANCE: Array[StringName] = [LETTERS, FIGURES, THINGS, EXITS, PLACES]
## A word drawn less than this tall on screen (pixels: the way arrows far off, kept at their least size) cannot be read, so it
## neither takes room nor gives way.
const LEAST_PIXELS: float = 4.0
## How long a word takes to give way to a more important one, or to come back (seconds): no flicker at an edge.
const CROWD_SECONDS: float = 0.2
## FIX.347 (the user's inn, 2026-11-25: "Experienced Dunadan officer" printed over "Docile horse" at play distance, in the
## high view where nothing gave way): the crowding runs in every view, and a word that can stack -- a figure's name, whose
## node has `liftable` true -- tries up to LIFT_STEPS places each a line higher (its box's height and LIFT_GAP) before it gives
## way. A word with `fixed_word` true (the heap's row of pictures and names, GroundItemsView) is laid first and never moves or
## gives way: the names stack clear of it.
const LIFT_STEPS: int = 3
const LIFT_GAP: float = 2.0
## How fast a lifted word reaches its new place (pixels a second).
const LIFT_SPEED: float = 240.0

static func is_on(kind: StringName) -> bool:
	return live.on.get(kind, true)

static func set_on(kind: StringName, value: bool) -> void:
	live.on[kind] = value

static func size_name(kind: StringName) -> StringName:
	return live.sizes.get(kind, SIZE_DEFAULT)

static func set_size(kind: StringName, size: StringName) -> void:
	live.sizes[kind] = size if SIZES.has(size) else SIZE_DEFAULT

## The camera's frame: whether third person is shown, the figure at `at`, each kind's reach in units (`reaches`, DistanceDial.
## label_reach(), which DialFollow asks) and the share of it a word fades out over (`fading`, DistanceDial.label_fade()).
static func frame(reaches: Dictionary, fading: float, at: Vector3, in_third: bool) -> void:
	live.third = in_third
	live.held_at = Callable()
	live.focus = at
	live.fade = fading
	for kind: StringName in ORDER:
		live.reaches[kind] = TypedRead.num_of(reaches.get(kind, INF))

## The size setting's factor for `kind` (1 outside third person).
static func size_factor(kind: StringName) -> float:
	return float(SIZES[size_name(kind)]) if live.third else 1.0

## How much of a word of `kind` standing at `point` is shown, 0 to 1: nothing where the kind is off or the point is past the
## reach (ground distance from the figure), all of it within the fade's span of the reach's near side (1 outside third person).
static func share(kind: StringName, point: Vector3) -> float:
	if not live.third:
		return 1.0
	if not is_on(kind):
		return 0.0
	var reach: float = live.reaches.get(kind, INF)
	var away: float = Vector2(point.x - live.focus.x, point.z - live.focus.z).length()
	return 1.0 - smoothstep(reach * (1.0 - live.fade), reach, away)

## The rows of the client's settings file (the user settings): "label_kinds": {kind: {"on", "size"}}.
static func saved() -> Dictionary:
	var rows: Dictionary = {}
	for kind: StringName in ORDER:
		rows[String(kind)] = {"on": is_on(kind), "size": String(size_name(kind))}
	return {"label_kinds": rows}

## Reads them back, each kind as shipped (on, normal) where the file says nothing.
static func load_settings(settings: Dictionary) -> void:
	var rows: Dictionary = TypedRead.dict(settings, "label_kinds")
	for kind: StringName in ORDER:
		var entry: Dictionary = TypedRead.dict_of(rows.get(String(kind), {}))
		live.on[kind] = TypedRead.flag(entry, "on", true)
		set_size(kind, StringName(str(entry.get("size", SIZE_DEFAULT))))

static func end_frame() -> void:
	var settings := LabelKinds.new()
	settings.on = live.on
	settings.sizes = live.sizes
	live = settings

## The dial's frame for the held sizes (ReadableSize, FEAT.299): the rule bound for this frame (held_at), or none. DialFollow
## sends it after frame().
static func dial_frame(rule: Callable) -> void:
	live.held_at = rule

## How much of `word` the crowding leaves shown, 0 to 1 (1 for a word not in it, and outside third person).
static func room(word: Node) -> float:
	return live.room_left.get(word.get_instance_id(), 1.0) if live.crowding else 1.0

## Whether every word stands where the crowding lays it (nothing easing): the capture console's camera_settled waits for it.
static func at_rest() -> bool:
	return not live.easing

## How far up the screen the crowding draws `word` over its own place, in pixels (0 for one it does not lift).
static func lift(word: Node) -> float:
	return live.lifts.get(word.get_instance_id(), 0.0) if live.crowding else 0.0

## The order words are kept in when they overlap: [importance (IMPORTANCE's index), ground distance from the figure].
static func rank_of(kind: StringName, point: Vector3, at: Vector3) -> Vector2:
	var index: int = IMPORTANCE.find(kind)
	return Vector2(IMPORTANCE.size() if index < 0 else index, Vector2(point.x - at.x, point.z - at.z).length())

## Which of `boxes` are kept when they overlap, each with its rank (rank_of()): the far area view's rule (PlaceLabels.box_free()),
## greedy in rank order, a box meeting one kept before is left out. A box under LEAST_PIXELS tall takes no part (in_play()). The
## indices kept.
static func kept(boxes: Array[Rect2], ranks: Array[Vector2]) -> PackedInt32Array:
	return PackedInt32Array(laid(boxes, ranks).keys())

## The crowding's layout (FIX.347): which of `boxes` are drawn and how far up each is lifted, {index: pixels}. Greedy in rank order
## (a rank's x under 0: a fixed word, laid first, always kept); a word clear where it stands keeps its place; one marked in
## `liftable` tries LIFT_STEPS places a line higher each; else it is left out. So kept boxes, lifted, never meet.
static func laid(boxes: Array[Rect2], ranks: Array[Vector2], liftable: Array[bool] = []) -> Dictionary:
	var order: Array[int] = []
	for index: int in range(boxes.size()):
		if in_play(boxes[index]):
			order.append(index)
	order.sort_custom(func(a: int, b: int) -> bool: return ranks[a].x < ranks[b].x or (ranks[a].x == ranks[b].x and ranks[a].y < ranks[b].y))
	var taken: Array[Rect2] = []
	var chosen: Dictionary = {}
	for index: int in order:
		var box: Rect2 = boxes[index]
		var steps: int = LIFT_STEPS if index < liftable.size() and liftable[index] else 0
		for step: int in range(steps + 1):
			var up: float = float(step) * (box.size.y + LIFT_GAP)
			var placed := Rect2(box.position - Vector2(0.0, up), box.size)
			if ranks[index].x < 0.0 or free_of(taken, placed):
				taken.append(placed)
				chosen[index] = up
				break
	return chosen

## PlaceLabels.box_free() as a plain loop (it runs for every word every frame): `box` meets none of `taken`, 2 pixels apart.
static func free_of(taken: Array[Rect2], box: Rect2) -> bool:
	var grown: Rect2 = box.grow(2.0)
	for other: Rect2 in taken:
		if other.intersects(grown):
			return false
	return true

## Whether a word's box takes part in the crowding: drawn, and at least LEAST_PIXELS tall.
static func in_play(box: Rect2) -> bool:
	return box.has_area() and box.size.y >= LEAST_PIXELS

## One frame of the crowding (FEAT.299; the user: "smart sizing, plus importance, same as we did when zooming out very far in area
## view"): every word of WORDS in `camera`'s tree that is drawn now gives its box; where two overlap the more important stays
## (laid()), a figure's name stacks a line higher where that is clear, and the other eases out over CROWD_SECONDS, back once it
## is clear. In every view (FIX.347: the high view's names printed over each other in a busy inn); the reach and the sizes stay
## third person's.
static func declutter(camera: Camera3D, delta: float) -> void:
	live.crowding = camera != null
	if camera == null:
		live.room_left.clear()
		live.lifts.clear()
		live.easing = false
		return
	var words: Array[Node] = camera.get_tree().get_nodes_in_group(WORDS)
	var boxes: Array[Rect2] = []
	var ranks: Array[Vector2] = []
	var liftable: Array[bool] = []
	for word: Node in words:
		boxes.append(word.call("word_box", camera))
		var word_kind: StringName = word.get("kind")
		var rank: Vector2 = rank_of(word_kind, (word as Node3D).global_position, live.focus)
		if word.get("fixed_word") == true:
			rank.x = -1.0
		ranks.append(rank)
		liftable.append(word.get("liftable") == true)
	var clear: Dictionary = laid(boxes, ranks, liftable)
	var step: float = delta / CROWD_SECONDS
	var left: Dictionary[int, float] = {}
	var lifted: Dictionary[int, float] = {}
	var moving: bool = false
	for index: int in range(words.size()):
		var id: int = words[index].get_instance_id()
		var was: float = live.room_left.get(id, 1.0)
		var goal: float = 1.0 if clear.has(index) or not in_play(boxes[index]) else 0.0
		var now: float = move_toward(was, goal, step)
		if now < 1.0:
			left[id] = now
		# A word giving way keeps the lift it had while it fades; one coming back starts where it is laid.
		var target: float = TypedRead.num_of(clear.get(index, live.lifts.get(id, 0.0)))
		var up: float = move_toward(TypedRead.num_of(live.lifts.get(id, target if was <= 0.0 else 0.0)), target, delta * LIFT_SPEED)
		if up > 0.0:
			lifted[id] = up
		moving = moving or now != goal or up != target
	live.room_left = left
	live.lifts = lifted
	live.easing = moving

## How many pixels of `camera`'s screen one font unit of `label` (Label3D, billboarded) covers where it stands now.
static func pixels_per_unit(camera: Camera3D, label: Label3D) -> float:
	var point: Vector3 = label.global_position
	var height: float = float(camera.get_viewport().get_visible_rect().size.y)
	var depth: float = -(camera.global_transform.affine_inverse() * point).z
	var per: float = height / maxf(camera.size if camera.projection == Camera3D.PROJECTION_ORTHOGONAL \
		else 2.0 * tan(deg_to_rad(camera.fov) * 0.5) * depth, 0.0001)
	return label.pixel_size * label.global_transform.basis.get_scale().y * per

## Where a Label3D `label` stands on `camera`'s screen, its text's box in pixels (Rect2() behind the camera or past its visibility
## range): its text measured in
## its font (lines, alignment, offset) at its global scale, round the point it is drawn at (a billboard faces the screen).
static func screen_box(camera: Camera3D, label: Label3D) -> Rect2:
	var point: Vector3 = label.global_position
	if camera.is_position_behind(point) or label.text.is_empty():
		return Rect2()
	# Past its visibility range the engine draws it not at all (the exits' words' 65): it covers nothing.
	if label.visibility_range_end > 0.0 and camera.global_position.distance_to(point) > label.visibility_range_end:
		return Rect2()
	var font: Font = label.font
	if font == null:
		var theme: Theme = ThemeDB.get_project_theme()
		font = theme.default_font if theme != null and theme.has_default_font() else ThemeDB.fallback_font
	var text: Vector2 = font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, label.font_size) * label.pixel_size
	var middle := Vector2(label.offset.x, label.offset.y) * label.pixel_size
	if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT:
		middle.x += text.x * 0.5
	elif label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		middle.x -= text.x * 0.5
	if label.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM:
		middle.y += text.y * 0.5
	elif label.vertical_alignment == VERTICAL_ALIGNMENT_TOP:
		middle.y -= text.y * 0.5
	var height: float = float(camera.get_viewport().get_visible_rect().size.y)
	var depth: float = -(camera.global_transform.affine_inverse() * point).z
	var per: float = height / maxf(camera.size if camera.projection == Camera3D.PROJECTION_ORTHOGONAL \
		else 2.0 * tan(deg_to_rad(camera.fov) * 0.5) * depth, 0.0001)
	var scale: float = label.global_transform.basis.get_scale().y * per
	var size: Vector2 = text * scale
	var centre: Vector2 = camera.unproject_position(point) + Vector2(middle.x, -middle.y) * scale
	return Rect2(centre - size * 0.5, size)
