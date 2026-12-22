class_name TravelZoom
extends RefCounted

# How far out the map camera sits while the character is on the move, and where it looks.
#
# Standing still, or stepping now and then, the camera keeps the one room in focus. Moving
# steadily, it eases out to frame the ground the recent steps have covered: the rooms visited in
# the last few seconds, plus about half a room on every side, and the next room ahead when a step
# broke new ground. Pacing back and forth between two rooms frames those two rooms and a little
# more, and the view settles between them; a long run down a road opens up as far as MAX_SIZE,
# which keeps the rooms ahead in sight rather than the ones behind. The size follows the area, not
# only the pace: it used to go by the pace alone, and pacing w, e, w, e took the camera out as far
# as a run did, to ten rooms by ten.
#
# It starts on the first sign of steady movement and takes the first bit quickly, but grows no
# faster than OUT_SPEED, so a long run opens up gently. When the moves stop it holds for a moment,
# so that a short hesitation does not bounce the view, and then comes back in, more quickly than it
# went out.
#
# In a place drawn apart from the world -- an instance, a local space in a frame of its own (a cave, a
# house, Moria, Bree's patch), or a miniature drawn in place smaller (the Prancing Pony) or shut in (a
# one-room cave in the hills) -- the pace frames no more than the place: the size no more than its rooms
# on the storey walked plus half a room take (`bounds`, place_extent()), and the room ahead only where
# the place has ground, so that steps in a small house or cave no longer pull out over the rock or
# ground round it. A place the view about takes whole is framed on its middle; along a larger one the
# view stays on the character as in the world, at its edge too (FIX.218). The world has no bounds and
# frames as it always did. Where the bounds come or go
# the size eases as it always does, out no faster than OUT_SPEED and in at IN_RATE.
#
# A place drawn apart that is drawn as rock -- Moria, a cave, a mine: a delving, most of its rooms under
# rock (`under_rock`, rock_place()) -- is capped nearer, at ROCK_MAX_SIZE, since a run there opened to the
# world's cap and showed more rock between the tunnels than tunnels. Open-air places (Bree's patch) and
# the world keep MAX_SIZE. Coming in under rock, or out of it, the size eases as it does at the bounds.
#
# It works on top of whatever zoom the player chose. That is the base, and the pace only ever takes
# the camera further out than the base, never nearer.

## A position that is not known.
const NOWHERE := Vector3(INF, INF, INF)
## A room is this many units across (Grid.SIZE).
const ROOM: float = Grid.SIZE  # FIX.800: the one home of a cell's size
## How far back the pace is judged, in milliseconds.
const WINDOW_MS: int = 4000
## Moving steadily: at least this many steps in the window, the last two no more than this apart.
## The gap was two seconds, which missed the first steps of a slower walk; the ease out now starts
## on them.
const STEADY_STEPS: int = 2
const STEADY_GAP_MS: int = 2600
## The furthest the pace takes the camera out, as a camera size: seventy per cent of the 98 it went
## to before, which was still too far.
const MAX_SIZE: float = 98.0 * 0.7
## The furthest out in a place drawn apart under rock (`under_rock`), as a camera size, scaled for a
## miniature as MAX_SIZE is. The user chose it from captures of Moria and a cave at the world's cap.
const ROCK_MAX_SIZE: float = 40.0
## Room left around the ground covered, in rooms, on every side.
const MARGIN_ROOMS: float = 0.5
## How far the view may settle away from the room the character is in, in rooms, so that framing
## where the character has been never turns the view away from where it is going.
const MAX_SHIFT_ROOMS: float = 1.0
## After the last step, how long the view holds before easing back in. It was two seconds.
const HOLD_MS: int = 1200
## How quickly it goes out, and comes back in, as rates per second, and the fastest it grows, in
## camera size per second. Going out was 3.0 with no limit, and a run took the camera from 21 to
## 98 in well under a second; now the first bit comes a little sooner, and a long way out no faster
## than OUT_SPEED. Coming back in was 2.4, which left the view out for too long.
const OUT_RATE: float = 5.0
const OUT_SPEED: float = 60.0
const IN_RATE: float = 5.0
## How quickly the view's middle moves to where the pace wants it.
const LOOK_RATE: float = 6.0

## The steps in the window: when each was taken, where it went and where it came from.
var steps: Array[int] = []
var places: Array[Vector3] = []
var origins: Array[Vector3] = []
## How far out the pace has the camera now, as a multiple of the base.
var scale: float = 1.0
## Where the pace has the view look, on the ground, and how much of the view it has: 0 is the
## camera on the character as it follows it, and 1 the camera on `look`.
var look: Vector3 = Vector3.ZERO
var weight: float = 0.0
## How large the rooms the character walks are drawn: 1, but in a miniature walked in place its scale,
## where a room is that much smaller and every margin, shift and limit here in rooms shrinks with it.
## They were in rooms of the world's size, so a few steps in a miniature at half size framed the view as
## a run through the world does: "When moving fast the camera zooms out to the normal level, as if
## without miniature".
var room_scale: float = 1.0
## The ground of the place the character walks in, on the map's floor (x east, y the map's z), as drawn:
## its rooms' rectangles on the storey walked (place_extent()). A rectangle with no area -- the world --
## bounds nothing.
var bounds: Rect2 = Rect2()
## Room left round a place's rooms, in rooms, on every side: what a place drawn apart shows past its
## last rooms while the pace has the camera out.
const BOUNDS_MARGIN_ROOMS: float = 0.5
## Over how many rooms of a place's length more than the view's the view is drawn onto it less and less (pull()).
const PULL_ROOMS: float = 2.0
## Whether the place of `bounds` is drawn as rock (rock_place()): its pace is capped at ROCK_MAX_SIZE.
## Only with bounds: the world is never under rock here.
var under_rock: bool = false
## Returns where the room the character is in stands, as the map draws it, or NOWHERE. Unbound,
## the steps are taken as a run in a straight line.
var locate: Callable = Callable()
## How much of the ground the view shows for each unit of camera size, across the screen and into
## it, and which way the camera faces. set_view() works them out from the window.
var across: float = 1.7
var deep: float = 0.84
var yaw: float = 0.0

## The furthest out the pace takes this view, as a camera size at full size (scaled by room_scale as the rest); INF: as made
## (MAX_SIZE, the high view). Third person sets it low (CameraController.third_walk_most()): the user, 2026-11-17, "at least
## disable or heavily decrease the effect of the move or running camera in TPS. May be double the current zoom when very
## zoomed in", one and a half times at the view as made. A view so held also stays on the character: the
## pace moves its middle nowhere (weight stays 0), since a shift of a room is most of so near a view.
var most_size: float = INF

var _here: Vector3 = NOWHERE
var _goal_look: Vector3 = Vector3.ZERO

## What the pace wants of a framing of `size`, as a multiple of `base`: never nearer than the base, never past most_size.
func goal_of(size: float, base: float) -> float:
	return maxf(1.0, minf(size, most_size * room_scale) / maxf(base, 0.001))

## A step was taken at `now_ms`, to `to` from `from`; either one not given is worked out.
func stepped(now_ms: int, to: Vector3 = NOWHERE, from: Vector3 = NOWHERE) -> void:
	prune(now_ms)
	if not from.is_finite():
		from = _here
	if not to.is_finite():
		to = located()
	if not to.is_finite():
		to = (from if from.is_finite() else Vector3.ZERO) + Vector3(ROOM, 0.0, 0.0)
	steps.append(now_ms)
	places.append(to)
	origins.append(from)
	_here = to

## A relocation, or a view chosen by hand: whatever pace there was says nothing any more.
func reset() -> void:
	steps.clear()
	places.clear()
	origins.clear()
	scale = 1.0
	weight = 0.0
	_here = NOWHERE

func prune(now_ms: int) -> void:
	while not steps.is_empty() and now_ms - steps[0] > WINDOW_MS:
		steps.remove_at(0)
		places.remove_at(0)
		origins.remove_at(0)

## Where the character's room is now, as far as is known.
func where() -> Vector3:
	var found: Vector3 = located()
	return found if found.is_finite() else _here

## Where `locate` says the character's room is, or NOWHERE.
func located() -> Vector3:
	if locate.is_valid():
		var found: Variant = locate.call()
		if found is Vector3:
			return found
	return NOWHERE

## Takes how much of the ground the view shows from the window: its size, the part of it the panels
## leave free, and the orbit camera's turn and tilt.
func set_view(screen: Vector2, free: Rect2, turn: float, pitch: float) -> void:
	if screen.x <= 0.0 or screen.y <= 0.0:
		return
	var aspect: float = screen.x / screen.y
	var width_share: float = clampf(free.size.x / screen.x, 0.2, 1.0) if free.size.x > 0.0 else 1.0
	var height_share: float = clampf(free.size.y / screen.y, 0.2, 1.0) if free.size.y > 0.0 else 1.0
	across = maxf(aspect, 1.6) * width_share
	deep = maxf(1.0, 1.6 / aspect) * height_share / maxf(sin(pitch), 0.2)
	yaw = turn

## Whether the steps in the window make steady movement, still going on at `now_ms`.
func moving(now_ms: int) -> bool:
	prune(now_ms)
	if steps.size() < STEADY_STEPS or now_ms - steps[-1] > HOLD_MS:
		return false
	return steps[-1] - steps[-2] <= STEADY_GAP_MS

## The camera size that frames the ground covered, and where the view should look to frame it, or
## an empty dictionary while the character is not moving steadily.
func framing(now_ms: int) -> Dictionary:
	if not moving(now_ms):
		return {}
	var here: Vector3 = where()
	if not here.is_finite():
		here = places[-1]
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var back := Vector3(sin(yaw), 0.0, cos(yaw))
	# Everything is measured along the screen: across it, and into it.
	var covered: Array[Vector3] = [here]
	for index: int in range(places.size()):
		covered.append(places[index])
		if origins[index].is_finite():
			covered.append(origins[index])
	var must: Array[Vector3] = [here]
	var room: float = ROOM * room_scale
	# A place drawn apart: its ground along the screen, with its margin.
	var place: Rect2 = bounded(right, back, room)
	var ahead: Vector3 = ahead_of(places.size() - 1)
	# The room ahead of a step in a place is framed only where the place has ground: past its last room
	# there is nothing to walk into.
	if ahead.is_finite() and (not place.has_area() or place.has_point(Vector2(ahead.dot(right), ahead.dot(back)))):
		covered.append(ahead)
		must.append(ahead)
	var reach: float = room * (0.5 + MARGIN_ROOMS)
	# The ground covered is not cut to the place: cut at an edge, its middle moved off the character, inwards.
	var box: Rect2 = span(covered, right, back).grow(reach)
	var at := Vector2(here.dot(right), here.dot(back))
	var shift: float = room * MAX_SHIFT_ROOMS
	var near := Rect2(at - Vector2(shift, shift), Vector2(shift, shift) * 2.0)
	var centre: Vector2 = box.get_center().clamp(near.position, near.end)
	var half := Vector2(maxf(box.end.x - centre.x, centre.x - box.position.x),
		maxf(box.end.y - centre.y, centre.y - box.position.y))
	var size: float = minf(maxf(2.0 * half.x / across, 2.0 * half.y / deep), cap() * room_scale)
	if place.has_area():
		# No further out than the whole place takes. The view is drawn onto the place only along an axis where the
		# place about fits in it (pull()): a small house is framed on its middle. Along a place wider than the view the
		# middle stays the world's, on the character: held inside the place near its edge, it swung away from the
		# border as the character walked there (FIX.218, the user, 2026-10-15: "when you move it zooms out like out
		# and to the side away from the instance border"). Nor ever further from the character than MAX_SHIFT_ROOMS.
		size = minf(size, maxf(place.size.x / across, place.size.y / deep))
		var within := Vector2(size * across, size * deep) * 0.5
		for axis: int in range(2):
			var low: float = place.position[axis] + within[axis]
			var high: float = place.end[axis] - within[axis]
			var kept: float = clampf(centre[axis], low, high) if low <= high else place.get_center()[axis]
			centre[axis] = lerpf(centre[axis], kept, pull(within[axis] * 2.0, place.size[axis], room))
		centre = centre.clamp(near.position, near.end)
	# Capped, the view keeps the character's room and the one ahead, and gives up what is behind.
	var seen := Vector2(size * across, size * deep) * 0.5
	var needed: Rect2 = span(must, right, back).grow(room * 0.5)
	for axis: int in range(2):
		var low: float = needed.end[axis] - seen[axis]
		var high: float = needed.position[axis] + seen[axis]
		centre[axis] = clampf(centre[axis], low, high) if low <= high else needed.get_center()[axis]
	return {"size": size, "look": right * centre.x + back * centre.y + Vector3.UP * here.y}

## How much a place `place` long along an axis draws a view `view` long onto it (framing()): none where the place
## is longer than the view by PULL_ROOMS rooms of `room` units or more, all of it where the view takes it whole, and
## between the two by as much, so that a view growing past the place does not jump to its middle.
static func pull(view: float, place: float, room: float) -> float:
	var fade: float = PULL_ROOMS * room
	return clampf((view - (place - fade)) / maxf(fade, 0.001), 0.0, 1.0)

## The furthest out the pace goes here, at the world's scale: ROCK_MAX_SIZE in a place drawn apart under
## rock, MAX_SIZE elsewhere.
func cap() -> float:
	return ROCK_MAX_SIZE if under_rock and bounds.has_area() else MAX_SIZE

## The place's ground (`bounds`) along the screen's two axes, grown by BOUNDS_MARGIN_ROOMS rooms of
## `room` units; a rectangle with no area where there is none.
func bounded(right: Vector3, back: Vector3, room: float) -> Rect2:
	if not bounds.has_area():
		return Rect2()
	var corners: Array[Vector3] = []
	for corner: Vector2 in [bounds.position, bounds.end, Vector2(bounds.position.x, bounds.end.y), Vector2(bounds.end.x, bounds.position.y)]:
		corners.append(Vector3(corner.x, 0.0, corner.y))
	return span(corners, right, back).grow(room * BOUNDS_MARGIN_ROOMS)

## The ground of the place room `id` is in, as `window` draws it (x east, y the map's z): the rectangles
## of the rooms on its storey -- of the miniature it is in where that is drawn smaller in place or shut in
## (enclosed()), else of the instance, the frame drawn -- or a rectangle with no area in the world, which the
## pace does not bound. A miniature drawn at full size in place under the open sky (a stretch of wood, a
## hamlet's lanes at the world's size) is of the frame it stands in, the world's for most: a run through
## it is a run through the world.
static func place_extent(window: MapWindow, id: String) -> Rect2:
	var catalogue: MapCatalogue = window.catalogue
	if catalogue == null or not catalogue.room_table.has(id):
		return Rect2()
	var layout: MapLayout = catalogue.layout
	var storey: int = layout.storey_of(id)
	var rooms: Array[String] = []
	if miniature_place(window, id):
		for member: String in SpaceRead.members_of(layout, layout.space_of(id)):
			if layout.realised(member) and layout.storey_of(member) == storey:
				rooms.append(member)
	elif instance_place(window, id):
		var seen: Dictionary[String, bool] = {}
		var index: Dictionary = layout.index_of(window.active_frame)
		for cell: Vector3i in index:
			if cell.z != storey:
				continue
			for member: String in index[cell]:
				if not seen.has(member):
					seen[member] = true
					rooms.append(member)
	if rooms.is_empty():
		return Rect2()
	var half: float = ROOM * 0.5
	var box := Rect2()
	var first: bool = true
	for member: String in rooms:
		if not catalogue.room_table.has(member):
			continue
		var placed: Transform3D = window.placement(member)
		for corner: Vector3 in [Vector3(-half, 0.0, -half), Vector3(half, 0.0, -half), Vector3(-half, 0.0, half), Vector3(half, 0.0, half)]:
			var at: Vector3 = placed * corner
			var point := Vector2(at.x, at.z)
			box = Rect2(point, Vector2.ZERO) if first else box.expand(point)
			first = false
	return box

## Whether room `id` is walked in a miniature the pace bounds by its own rooms: drawn smaller in place, or shut in.
static func miniature_place(window: MapWindow, id: String) -> bool:
	var layout: MapLayout = window.catalogue.layout
	return layout.realised(id) and (window.drawn_scale(id) < 0.99 or enclosed(layout.space(layout.space_of(id))))

## Whether room `id` is walked in the instance drawn, the frame the window shows apart from the world.
static func instance_place(window: MapWindow, id: String) -> bool:
	return window.active_frame != MapLayout.WORLD and window.catalogue.layout.frame_of(id) == window.active_frame

## Whether the place room `id` is walked in, as place_extent() takes it, is drawn as rock: a delving
## (MapLayout.delving(), most of its rooms under rock as the space rules counted them, or a cave or a mine by
## its kind) -- Moria, a cave, a mine -- the rule by which a miniature gets its cap of rock
## (LocalSpaceRoot.under_rock()). False in the world, and in a place mostly under the sky or a roof (Bree's
## patch, a house).
static func rock_place(window: MapWindow, id: String) -> bool:
	var catalogue: MapCatalogue = window.catalogue
	if catalogue == null or not catalogue.room_table.has(id):
		return false
	var layout: MapLayout = catalogue.layout
	if miniature_place(window, id):
		return RectIndex.delving(layout.space(layout.space_of(id)))
	if instance_place(window, id):
		return RectIndex.delving(layout.space(window.active_frame))
	return false

## Whether a space is shut in: none of its rooms under the open sky, as the rules counted them (a cave in the
## hills, a house), or a delving or a house by its kind where they did not count.
static func enclosed(record: Dictionary) -> bool:
	var skies: Dictionary = (record.get("found", {}) as Dictionary).get("skies", {})
	var total: int = int(skies.get("open", 0)) + int(skies.get("roofed", 0)) + int(skies.get("underground", 0))
	if total > 0:
		return int(skies.get("open", 0)) == 0
	return RectIndex.delving(record) or str(record.get("kind", "")) == "house"

## The room one step on from step `index`, when that step broke new ground: the room it went to was
## none of those visited before it in the window. NOWHERE otherwise, and for a step up or down.
func ahead_of(index: int) -> Vector3:
	if index < 0 or not origins[index].is_finite():
		return NOWHERE
	var to: Vector3 = places[index]
	var way: Vector3 = to - origins[index]
	way.y = 0.0
	if way.length() < ROOM * room_scale * 0.25:
		return NOWHERE
	for earlier: int in range(index):
		for seen: Vector3 in [places[earlier], origins[earlier]]:
			if seen.is_finite() and Vector2(seen.x - to.x, seen.z - to.z).length() < ROOM * room_scale * 0.25:
				return NOWHERE
	return to + way.normalized() * ROOM * room_scale

## The bounds of `points` along the screen's two axes on the ground.
static func span(points: Array[Vector3], right: Vector3, back: Vector3) -> Rect2:
	var box := Rect2(Vector2(points[0].dot(right), points[0].dot(back)), Vector2.ZERO)
	for point: Vector3 in points:
		box = box.expand(Vector2(point.dot(right), point.dot(back)))
	return box

## How far out the pace wants the camera, as a multiple of `base`.
func wanted(base: float, now_ms: int) -> float:
	var frame: Dictionary = framing(now_ms)
	if frame.is_empty():
		return 1.0
	return goal_of(float(frame["size"]), base)

## Moves the scale towards what the pace wants, and the view's middle with it, and returns the
## camera size to show.
func advance(delta: float, base: float, now_ms: int) -> float:
	var frame: Dictionary = framing(now_ms)
	var goal: float = 1.0
	if not frame.is_empty():
		goal = goal_of(float(frame["size"]), base)
		_goal_look = frame["look"]
	if goal > scale:
		var eased: float = lerpf(scale, goal, 1.0 - exp(-OUT_RATE * delta))
		scale = minf(eased, scale + OUT_SPEED * delta / maxf(base, 0.001))
	else:
		scale = lerpf(scale, goal, 1.0 - exp(-IN_RATE * delta))
	if absf(scale - goal) < 0.002:
		scale = goal
	# The view settles on the ground covered only while the pace has the camera out; with the base
	# at or beyond the framing, the camera stays on the character as it always did.
	# While it has none of the view, where it looks is of no account, and it starts from its goal.
	var aim: float = 1.0 if goal > 1.0 and is_inf(most_size) else 0.0
	if weight <= 0.01:
		look = _goal_look
	else:
		look = look.lerp(_goal_look, 1.0 - exp(-LOOK_RATE * delta))
	weight = lerpf(weight, aim, 1.0 - exp(-(OUT_RATE if aim > weight else IN_RATE) * delta))
	if absf(weight - aim) < 0.002:
		weight = aim
	# Where the next step starts from.
	_here = where()
	return base * scale
