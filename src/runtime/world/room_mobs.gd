class_name RoomMobs
extends Node

# The mobs standing in the rooms where they in theory belong (the user, 2026-10-09: "Work on placing mobs in the
# rooms where they in theory belong. Per switch. We need to test mobs, we need to test their placement and
# performance of the engine."). Off as shipped: MapWindow.mobs is null, nothing is read and nothing is built.
# Switched on (MapWindow.set_theory_mobs(); Game > Mobs where they belong, `--theory-mobs`) the window owns one of
# these, and:
#   - the layer data/mobs/room_mobs.json (tools/room_mobs.gd: per room who stands there, how many, and why) is read
#     once;
#   - build(), called by MapWindow.make_room() after the room's props, puts a "Mobs" node under the room's view with
#     what the layer says stands there. That is all a room pays as it is built. When the room first comes into view
#     stand() plans where its mobs stand (plan()) and puts a holder for each under that node: a Node3D with what the
#     layer says of it (its metas `mob`, `kind`, `role`, `source`, `evidence`), a few rooms a frame (step()). The node
#     is the view's child, so it is kept with it in the frame cache, built with it by the reach preload, and freed
#     with it;
#   - step(), called by MapWindow.stream() under the frame's budget (its owner `mobs`), gives the holders of the
#     rooms drawn their bodies, BODIES_PER_FRAME a frame at the most and one whatever the budget says: an
#     EntityView, as the live game draws a mob (the creature catalogue's reading of its name, a notable's look, a
#     hand's choice in the mob database: `resolver`), scaled by its kind, playing its idle clip. A model's first
#     use is made ready over some frames by a RigPool of its own, as a live figure's is. A room hidden (at rest,
#     in the cache) gives no bodies and its figures do not animate.
#
# It gives way to the real list: while MUME itself says who is in the room (`yields`, MapExplorer: a character is
# in the game, Navigator.free_travel() false) every theoretical mob is hidden and none is given a body. The live
# crowd (RoomOccupants) is untouched by any of this.
#
# Where they stand (plan(); room-local, the room's cell being Grid.SIZE across): on the room's ground
# (GroundHeight.in_room(), as the props stand), on a lattice of spots PITCH apart that are inside the walls
# (WALL_MARGIN), inside the room's active area (RoomArea, FEAT.303) -- a crowd too big for it spills along the area's
# ways, and only then into the rest of the room -- off the room's roads, off the
# ways up and down and a space standing in the room (RoomExits.in_stairwell()), and off the props and the scatter
# (MapProps' footprints). A keeper stands behind the room's counter or stall facing over it (at its front where the
# counter stands at a wall and has no floor behind it, as the live game's keeper does), or at the back of the room
# facing the way in; a guard beside a way out, facing into the room; mounts, people and animals where they
# are furthest from each other, a person facing the way in and an animal any way. Each keeps its own width
# (radius_of(): by its kind's height), so several spread out and none stack. One with no spot left is not stood
# (the group's `unplaced`).
#
# The pieces along a room's sides (trees, boulders: RoomBands) are obstacles too (band_pieces_in()), and a long
# animal's footprint is its length (footprint(), HALF_LENGTHS), laid along the room's long side.
#
# Not done: walking; no MultiMesh (every body is a scene with its own skeleton; the meshes and
# materials are shared, the model's scene pinned in MaterialLibrary).

const LAYER_PATH: String = "res://data/mobs/room_mobs.json"
## The node under a room's view that holds its mobs, and the scene-tree group every such node is in.
const GROUP_NAME: String = "Mobs"
const TREE_GROUP: StringName = &"theory_mobs"
## The most bodies given in one frame, and the frame-budget owner they are charged to.
const BODIES_PER_FRAME: int = 2
const OWNER: StringName = &"mobs"
## The most rooms whose mobs are stood in one frame (stand(): 0.3 to 0.5 ms a room).
const STANDS_PER_FRAME: int = 6
## The lattice the mobs stand on, and how far inside the cell's edge its outermost spots are.
const PITCH: float = 1.25
const WALL_MARGIN: float = 1.6
## How much wider than itself the floor a mob keeps from the next mob is: on the lattice two guards of a door stood
## 1.25 apart, shoulder to shoulder (Fornost's Guard Barracks, 3768), and read as one figure from the map's camera.
const PERSONAL: float = 1.6
## How far behind a counter its keeper stands, from the counter's back.
const COUNTER_GAP: float = 0.7
## The kinds of prop a keeper stands behind.
const COUNTERS: Array[String] = ["counter", "stall"]
## The order the roles are stood in: who has a place of their own first.
const ROLE_ORDER: Array[String] = ["keeper", "guard", "mount", "person", "animal"]

## The layer: a room's stable key to its entries. Empty until load_layer().
var rooms: Dictionary = {}
var looks: CreatureCatalogue = CreatureCatalogue.load_default()
var rigs := RigPool.new()
## func(mob: Dictionary) -> Dictionary: the appearance the live game would draw this mob with
## (RoomOccupants.appearance_for()). Without one the catalogue reads the name.
var resolver: Callable = Callable()
## func() -> bool: whether MUME says who is in the room now; the theoretical mobs are hidden while it does.
var yields: Callable = Callable()
## What was built and given since it was made: {rooms, holders, bodies, unplaced, build_usec, body_usec, body_most_usec}.
var counters: Dictionary = {"rooms": 0, "holders": 0, "bodies": 0, "unplaced": 0, "build_usec": 0, "body_usec": 0, "body_most_usec": 0}
var _due: Array[Node3D] = []
var _to_stand: Array[Node3D] = []
var _yielding: bool = false
var _appearances: Dictionary[String, Dictionary] = {}

func _init() -> void:
	name = "RoomMobs"
	rigs.holder = self
	# A model's first use is made ready over some frames (RigPool.want(), step()), as the live crowd's is.
	rigs.spread = true

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		rigs.close()

## Reads the layer. Whether it held any room.
func load_layer(path: String = LAYER_PATH) -> bool:
	rooms = {}
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JsonFile.read(path)
	if parsed is Dictionary and (parsed as Dictionary).get("rooms") is Dictionary:
		rooms = (parsed as Dictionary)["rooms"]
	return not rooms.is_empty()

## A room's entries in the layer.
func entries_of(catalogue: MapCatalogue, id: String) -> Array:
	if rooms.is_empty() or not catalogue.rooms.has(id):
		return []
	var found: Variant = rooms.get(OverlayKeys.stable_key(catalogue, id), [])
	return found if found is Array else []

## The room's "Mobs" node, or null where the layer names none: what the layer says stands in the room, kept on the
## node (`entries`) until the room first comes into view, when its mobs are stood (stand(), from step()). That is all
## a room pays as it is built. After the room's props (MapProps.build()), which the mobs keep off.
func build(view: MapRoomView, catalogue: MapCatalogue) -> Node3D:
	var entries: Array = entries_of(catalogue, view.id)
	if entries.is_empty():
		return null
	var group := Node3D.new()
	group.name = GROUP_NAME
	group.add_to_group(TREE_GROUP)
	group.visible = not _yielding
	group.set_meta("entries", entries)
	group.set_meta("dims", catalogue.layout.dims_of(view.id) if catalogue.layout != null else Vector2.ONE)
	group.set_meta("stood", false)
	view.add_child(group)
	group.visibility_changed.connect(_shown_changed.bind(group))
	_shown_changed(group)
	counters["rooms"] += 1
	return group

## Stands a room's mobs: plans where each stands (plan()) and puts a holder for each under the room's "Mobs" node, a
## Node3D with what the layer says of it. Once, when the room first comes into view: by then the pieces along its
## sides stand (a room built in steps is shown only once its plan is laid), and the mobs keep off them.
func stand(group: Node3D) -> void:
	if bool(group.get_meta("stood", true)):
		return
	group.set_meta("stood", true)
	var view := group.get_parent() as MapRoomView
	if view == null:
		return
	var began: int = Time.get_ticks_usec()
	var entries: Array = group.get_meta("entries", [])
	var taken: Array[Vector3] = taken_in(view)
	taken.append_array(band_pieces_in(view))
	var placed: Array[Dictionary] = plan(view, entries, taken, counters_in(view), looks, group.get_meta("dims", Vector2.ONE))
	var wanted: int = 0
	for entry: Variant in entries:
		wanted += int((entry as Dictionary).get("n", 1))
	group.set_meta("unplaced", wanted - placed.size())
	# A room drawn stretched or small: what stands in it keeps its shape, at the room's scale (LocalSpaceRoot.unstretch_by()).
	var back: Basis = group.get_meta("back", Basis.IDENTITY)
	for index: int in range(placed.size()):
		var spot: Dictionary = placed[index]
		var entry: Dictionary = spot["entry"]
		var holder := Node3D.new()
		holder.name = "Mob%d" % index
		var at: Vector3 = spot["position"]
		at.y = CaveRoomField.height_in(view, at)
		holder.position = at
		# In a play zone (FEAT.268) the mobs are drawn at its scale, for every viewer (PlayZone).
		holder.basis = (back * Basis(Vector3.UP, float(spot["yaw"]))).scaled(Vector3.ONE * PlayZone.scale_of(view.id))
		var mob: Dictionary = {"name": str(entry.get("name", "")), "desc": str(entry.get("line", "")), "type": "npc"}
		if entry.has("kind_from"):
			# The kind the layer found where the name says none (the mob's race, the area's people): appearance_of().
			mob["kind"] = str(entry.get("kind", ""))
		holder.set_meta("mob", mob)
		holder.set_meta("kind", str(entry.get("kind", "")))
		holder.set_meta("role", str(entry.get("role", "")))
		holder.set_meta("source", str(entry.get("source", "")))
		holder.set_meta("evidence", str(entry.get("evidence", entry.get("line", ""))))
		holder.set_meta("radius", float(spot["radius"]))
		holder.set_meta("length", float(spot["length"]))
		holder.set_meta("yaw", float(spot["yaw"]))
		group.add_child(holder)
	counters["holders"] += placed.size()
	counters["unplaced"] += wanted - placed.size()
	counters["build_usec"] += Time.get_ticks_usec() - began
	if group.is_inside_tree() and group.is_visible_in_tree():
		_want_bodies(group)

## Stands the mobs of every room built that has not stood them yet, in view or not: for a test or a tool that
## looks at once.
func settle() -> void:
	_to_stand.clear()
	if not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(TREE_GROUP):
		stand(node as Node3D)

## A room's mobs come into view or go out of it: in view, they are stood if they were not, and those without a body
## wait for one; out of it, its figures stop animating.
func _shown_changed(group: Node3D) -> void:
	if not is_instance_valid(group) or not group.is_inside_tree():
		return
	var shown: bool = group.is_visible_in_tree()
	group.process_mode = Node.PROCESS_MODE_INHERIT if shown else Node.PROCESS_MODE_DISABLED
	if not shown:
		return
	if not bool(group.get_meta("stood", true)):
		if not bool(group.get_meta("queued", false)):
			group.set_meta("queued", true)
			_to_stand.append(group)
		return
	_want_bodies(group)

func _want_bodies(group: Node3D) -> void:
	for child: Node in group.get_children():
		var holder := child as Node3D
		if holder != null and holder.get_child_count() == 0 and not bool(holder.get_meta("due", false)):
			holder.set_meta("due", true)
			_due.append(holder)

## A frame's work, until `until` (Time.get_ticks_usec()): the real list asked after, a step of the model being made
## ready, and bodies for the holders in view. How many bodies it gave.
func step(until: int) -> int:
	var yielding: bool = yields.is_valid() and bool(yields.call())
	if yielding != _yielding:
		_yielding = yielding
		for node: Node in get_tree().get_nodes_in_group(TREE_GROUP):
			(node as Node3D).visible = not yielding
	if yielding:
		return 0
	# The rooms come into view whose mobs are not stood yet: STANDS_PER_FRAME at the most, one whatever the budget says.
	var stood: int = 0
	while not _to_stand.is_empty() and stood < STANDS_PER_FRAME and (stood == 0 or Time.get_ticks_usec() < until):
		var group: Node3D = _to_stand.pop_front()
		if is_instance_valid(group) and not group.is_queued_for_deletion() and group.is_inside_tree():
			group.set_meta("queued", false)
			if group.is_visible_in_tree():
				stand(group)
				stood += 1
	rigs.step(_due.is_empty(), true)
	var given: int = 0
	var at: int = 0
	while at < _due.size() and given < BODIES_PER_FRAME and (given == 0 or Time.get_ticks_usec() < until):
		var holder: Node3D = _due[at]
		if not is_instance_valid(holder) or holder.is_queued_for_deletion() or not holder.is_inside_tree() \
				or not holder.is_visible_in_tree() or holder.get_child_count() > 0:
			if is_instance_valid(holder):
				holder.set_meta("due", false)
			_due.remove_at(at)
			continue
		var mob: Dictionary = holder.get_meta("mob", {})
		var appearance: Dictionary = appearance_of(mob)
		var model: String = str(appearance.get("model", ""))
		if rigs.first_use(model):
			# A model new to the game is made ready over some frames (RigPool.step()); those behind it are served.
			rigs.want(model)
			at += 1
			continue
		_due.remove_at(at)
		holder.set_meta("due", false)
		var began: int = Time.get_ticks_usec()
		embody(holder, mob, appearance)
		var took: int = Time.get_ticks_usec() - began
		counters["bodies"] += 1
		counters["body_usec"] += took
		counters["body_most_usec"] = maxi(int(counters["body_most_usec"]), took)
		given += 1
	return given

## How many rooms in view wait for their mobs to be stood, and holders in view for a body.
func waiting() -> int:
	return _due.size() + _to_stand.size()

## What a mob is drawn as: the live game's own answer (`resolver`), or the catalogue's reading of its name; where
## that says no people (a trade, or nothing) and the layer names the mob's kind (`kind`: its race, the area's people),
## that kind's body, unless a hand or the notables' table chose one; and its size by the words of its name
## (size_factor()).
func appearance_of(mob: Dictionary) -> Dictionary:
	var key: String = "%s|%s|%s" % [str(mob.get("name", "")), str(mob.get("desc", "")), str(mob.get("kind", ""))]
	if not _appearances.has(key):
		var answer: Variant = resolver.call(mob) if resolver.is_valid() else null
		var appearance: Dictionary = (answer as Dictionary).duplicate() if answer is Dictionary and not (answer as Dictionary).is_empty() \
			else looks.resolve(RoomChars.identity(mob))
		var kind: String = str(mob.get("kind", ""))
		if not kind.is_empty() and looks.archetypes.has(kind) and str(appearance.get("archetype", "")) in ["", "civilian"] \
				and str(appearance.get("model", "")) == str(looks.resolve(RoomChars.identity(mob)).get("model", "")):
			# (A body other than the catalogue's own reading is a hand's or the notables' choice, and stays.)
			appearance = looks.appearance_of(kind, RoomChars.identity(mob))
		appearance["height"] = float(appearance.get("height", 1.7)) * size_factor(looks, str(mob.get("name", "")), str(appearance.get("archetype", "")))
		_appearances[key] = appearance
	return _appearances[key]

## The size words of a name, each the factor it puts on its kind's height; bounded by SIZE_BOUNDS whatever they say.
const SIZE_WORDS: Dictionary[String, float] = {"huge": 1.3, "giant": 1.35, "enormous": 1.35, "massive": 1.3, "great": 1.2, "large": 1.15,
	"big": 1.15, "tall": 1.1, "small": 0.85, "little": 0.85, "short": 0.9, "young": 0.85, "old": 0.95, "aged": 0.95, "tiny": 0.6,
	"cub": 0.6, "pup": 0.6, "baby": 0.6, "newborn": 0.6, "kitten": 0.6, "calf": 0.65, "foal": 0.65, "fawn": 0.65, "piglet": 0.6}
const SIZE_BOUNDS := Vector2(0.6, 1.4)

## What a mob's name puts on its kind's height: the first size word it carries ("a huge, black wolf", "a wolf cub",
## "a young troll", "an old man"), within SIZE_BOUNDS. For a beast the catalogue has put its own size words on the
## height already (CreatureCatalogue.size_of()): only the words it does not know count here. A giant is not a
## giant giant.
static func size_factor(catalogue: CreatureCatalogue, mob_name: String, kind: String) -> float:
	if catalogue != null:
		# The catalogue puts its size words on every kind's height since 2026-10-09 (FIX.122): one table.
		return 1.0
	for word: String in CreatureCatalogue.hyphen_parts(CreatureCatalogue.split_words(mob_name)):
		if not SIZE_WORDS.has(word) or (word == "giant" and kind == "giant"):
			continue
		return clampf(SIZE_WORDS[word], SIZE_BOUNDS.x, SIZE_BOUNDS.y)
	return 1.0

## A holder's body: the figure the live game would draw, standing idle.
func embody(holder: Node3D, mob: Dictionary, appearance: Dictionary) -> EntityView:
	var figure := EntityView.new()
	figure.name = "Figure"
	figure.rigs = rigs
	holder.add_child(figure)
	figure.configure_creature(appearance, RoomChars.plate_title(mob))
	looks.dress(figure, appearance)
	figure.plate.set_colour(RoomOccupants.MOB_TITLE)
	# What it is drawn in stays when it goes, as a live figure's does (RoomOccupantsBodies.keep_looks()).
	MaterialLibrary.pin(str(appearance.get("model", "")))
	MaterialLibrary.keep_under(figure)
	return figure

## Half the length of a kind that is longer than it is wide, at the kind's own height: a horse, a wolf, a cow. Its
## footprint is that long (plan()): circles of its width along its body, which keep off the walls, the ways and the
## other mobs each by itself. A horse that kept a circle stood with its head in a wall and in an archway's reveal
## (Maggot's stable 3142, the Rivendell stables 8042).
const HALF_LENGTHS: Dictionary[String, float] = {"horse": 1.2, "pony": 0.9, "cattle": 1.1, "stag": 1.0, "deer": 0.85, "warg": 1.0,
	"wolf": 0.75, "bear": 0.9, "bigcat": 0.8, "boar": 0.6, "sheep": 0.6, "dog": 0.55, "pig": 0.5, "fox": 0.45, "dragon": 2.5}

## How wide a mob is, as the radius of the floor it keeps to itself across its body: by its kind's height, a troll
## more than a hobbit; a long animal its flank, not its length (length_of()).
static func radius_of(catalogue: CreatureCatalogue, entry: Dictionary) -> float:
	var kind: String = str(entry.get("kind", ""))
	var height: float = float((catalogue.archetypes.get(kind, {}) as Dictionary).get("height", 1.7)) if catalogue != null else 1.7
	if HALF_LENGTHS.has(kind):
		return clampf(height * 0.25, 0.2, 0.5)
	return clampf(height * 0.3, 0.25, 1.0)

## Half a mob's length along its body where that is more than its width (HALF_LENGTHS), else 0.
static func length_of(catalogue: CreatureCatalogue, entry: Dictionary) -> float:
	var half: float = float(HALF_LENGTHS.get(str(entry.get("kind", "")), 0.0))
	return half if half > radius_of(catalogue, entry) else 0.0

## The circles of a mob's footprint at `point`, turned `yaw`: one where it is as wide as long, else its width along
## its length, no further apart than its width.
static func footprint(point: Vector3, yaw: float, radius: float, half_length: float) -> Array[Vector3]:
	var circles: Array[Vector3] = [point]
	var reach: float = half_length - radius
	if reach <= 0.0:
		return circles
	var along := Vector3(sin(yaw), 0.0, cos(yaw))
	var steps: int = int(ceil(reach / maxf(radius, 0.1)))
	for step: int in range(1, steps + 1):
		circles.append(point + along * (reach * step / steps))
		circles.append(point - along * (reach * step / steps))
	return circles

## Whether every circle of a footprint may stand (stands()).
static func fits(view: MapRoomView, circles: Array[Vector3], radius: float, taken: Array[Vector3]) -> bool:
	for circle: Vector3 in circles:
		if not stands(view, circle, radius, taken):
			return false
	return true

## Whether a mob of `radius` may stand at `point` of the room: inside its walls, off its roads and its ways up and down, and off
## what stands there already (`taken`: x, z, radius). Which part of the room it is taken from is plan()'s: the active area first.
static func stands(view: MapRoomView, point: Vector3, radius: float, taken: Array[Vector3]) -> bool:
	var half: float = Grid.SIZE / 2 - WALL_MARGIN
	if absf(point.x) + radius > half + 0.001 or absf(point.z) + radius > half + 0.001:
		return false
	if not MapTerrain.fits_road(view, point, radius):
		return false
	if view != null and RoomExits.in_stairwell(view, point, radius):
		return false
	return PropSlots.unoccupied(point, radius, taken)

## Where a room's mobs stand: [{position (room-local, on the floor's plane), yaw, radius, entry}], one for each
## mob of `entries` ({name, n, kind, role, ...}) that found a spot. `taken` is what stands in the room already and
## `anchors` its counters ([{at, front, back, reach}]: where one stands, the way it faces, how far its back is behind
## it and how far before it a person stands).
## The same for the same room every time: its seed is the room's id.
## A long animal stands along the room's long side (`dims`: the rectangle the room is drawn over, in cells), either
## way; in a square room along either side.
static func plan(view: MapRoomView, entries: Array, taken: Array[Vector3], anchors: Array[Dictionary],
		catalogue: CreatureCatalogue = null, dims: Vector2 = Vector2.ONE) -> Array[Dictionary]:
	var placed: Array[Dictionary] = []
	var filled: Array[Vector3] = taken.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("mobs:" + (view.id if view != null else ""))
	var half: float = Grid.SIZE / 2
	var lattice: Array[Vector3] = []
	# A play zone's mobs (FEAT.268) are `small` the size, on a lattice as much finer.
	var small: float = PlayZone.scale_of(view.id) if view != null else 1.0
	var steps: int = int(floor((half - WALL_MARGIN) / (PITCH * small)))
	for ix: int in range(-steps, steps + 1):
		for iz: int in range(-steps, steps + 1):
			lattice.append(Vector3(ix * PITCH * small, 0.0, iz * PITCH * small))
	# The active area's spots first; a crowd too big for it spills along the area's ways (stands() keeps each to one or the other).
	var area: ActiveArea = RoomArea.of(view)

	# The ways in: the middle of each open side, at the wall.
	var doors: Array[Vector3] = []
	if view != null:
		for side: int in range(mini(view.open_sides.size(), view.normals.size())):
			if view.open_sides[side]:
				doors.append(view.normals[side] * half)
	var people: Array[Dictionary] = []
	for role: String in ROLE_ORDER:
		for entry: Variant in entries:
			var known: String = str((entry as Dictionary).get("role", "person"))
			if (known if known in ROLE_ORDER else "person") == role:
				for copy: int in range(maxi(int((entry as Dictionary).get("n", 1)), 1)):
					people.append(entry)
	var counters_left: Array[Dictionary] = anchors.duplicate()
	var guards: int = 0
	for entry: Dictionary in people:
		var role: String = str(entry.get("role", "person"))
		var radius: float = radius_of(catalogue, entry) * small
		var half_length: float = length_of(catalogue, entry) * small
		# The ways a long body may lie: along the room's long side, either side of a square room.
		var lies: Array[float] = [0.0]
		if half_length > 0.0:
			if dims.x > dims.y * 1.05:
				lies = [PI * 0.5]
			elif dims.x * 1.05 >= dims.y:
				lies = [0.0, PI * 0.5]
		var spot := Vector3.INF
		var yaw: float = 0.0
		if role == "keeper" and not counters_left.is_empty():
			var anchor: Dictionary = counters_left.pop_front()
			var front: Vector3 = (anchor["front"] as Vector3).normalized()
			var behind: Vector3 = (anchor["at"] as Vector3) - front * (float(anchor.get("back", 0.3)) + COUNTER_GAP)
			behind.y = 0.0
			# A counter stood at a wall has no floor behind it: its keeper stands at its front, as the live game's
			# does (NotableMobs.anchors_for()), facing the room.
			var before: Vector3 = (anchor["at"] as Vector3) + front * float(anchor.get("reach", 1.1))
			before.y = 0.0
			for at: Vector3 in [behind, before]:
				if absf(at.x) + 0.3 <= half - 0.4 and absf(at.z) + 0.3 <= half - 0.4 \
						and (view == null or not RoomExits.in_stairwell(view, at, 0.3)):
					spot = at
					yaw = PropSlots.facing(front)
					break
		if spot == Vector3.INF:
			var best: float = -INF
			var lie: float = 0.0
			# The area first, then its ways, then the rest of the room (a crowd too big for the area spills along the ways first).
			var pool: Array = lattice.filter(func(at: Vector3) -> bool: return area.holds(at, radius))
			if not any_free(view, pool, lies, radius, half_length, filled):
				pool = lattice.filter(func(at: Vector3) -> bool: return not area.holds(at, radius) and area.on_way_wholly(at, radius))
				if not any_free(view, pool, lies, radius, half_length, filled) and area.zone.is_empty():   # (a play zone's crowd stays in it)
					pool = lattice.filter(func(at: Vector3) -> bool: return not area.takes(at, radius))
			for candidate: Vector3 in pool:
				var lay: float = lies[0]
				var free: bool = false
				for way: float in lies:
					if fits(view, footprint(candidate, way, radius, half_length), radius, filled):
						lay = way
						free = true
						break
				if not free:
					continue
				var score: float = rng.randf() * 0.05
				match role:
					"keeper":
						# The back of the room: as far from the ways in as it gets.
						score += nearest(candidate, doors) if not doors.is_empty() else -candidate.length()
					"guard":
						# Beside a way in, the guards taking the ways in turn.
						score -= candidate.distance_to(doors[guards % doors.size()]) if not doors.is_empty() else candidate.length()
					_:
						# Loose in the room: furthest from everyone standing there.
						var others: Array[Vector3] = []
						for other: Dictionary in placed:
							others.append(other["position"])
						score += minf(nearest(candidate, others), Grid.SIZE) if not others.is_empty() else rng.randf() * Grid.SIZE
				if score > best:
					best = score
					spot = candidate
					lie = lay
			if spot == Vector3.INF:
				continue
			if role == "guard" and not doors.is_empty():
				# Into the room, from the way it stands at.
				yaw = PropSlots.facing(-doors[guards % doors.size()])
			elif half_length > 0.0:
				# Along the way it lies, head either end.
				yaw = lie + (PI if rng.randf() < 0.5 else 0.0)
			elif role in ["animal", "mount"]:
				yaw = rng.randf() * TAU
			else:
				var towards: Vector3 = (doors[0] if doors.size() == 1 else closest(spot, doors)) - spot if not doors.is_empty() else -spot
				yaw = PropSlots.facing(towards) if towards.length() > 0.01 else 0.0
		if role == "guard":
			guards += 1
		for circle: Vector3 in footprint(spot, yaw, radius, half_length):
			filled.append(Vector3(circle.x, circle.z, radius * PERSONAL))
		placed.append({"position": spot, "yaw": yaw, "radius": radius, "length": half_length, "entry": entry})
	return placed

## Whether any of `spots` takes a mob of this footprint (fits()) any of the ways it may lie.
static func any_free(view: MapRoomView, spots: Array, lies: Array[float], radius: float, half_length: float, filled: Array[Vector3]) -> bool:
	for at: Vector3 in spots:
		for way: float in lies:
			if fits(view, footprint(at, way, radius, half_length), radius, filled):
				return true
	return false

## How far `point` is from the nearest of `others` on the floor.
static func nearest(point: Vector3, others: Array[Vector3]) -> float:
	var least: float = INF
	for other: Vector3 in others:
		least = minf(least, Vector2(point.x - other.x, point.z - other.z).length())
	return least

static func closest(point: Vector3, others: Array[Vector3]) -> Vector3:
	var found: Vector3 = others[0]
	for other: Vector3 in others:
		if point.distance_to(other) < point.distance_to(found):
			found = other
	return found

## What stands on the room's floor, room-local, as (x, z, radius): the scatter and the town's pieces MapProps keeps
## its props off, and the props themselves.
static func taken_in(view: MapRoomView) -> Array[Vector3]:
	var taken: Array[Vector3] = PropSlots.occupied(view)
	var props := view.get_node_or_null("Props") as Node3D
	if props == null:
		return taken
	for child: Node in props.get_children():
		var placed := child as Node3D
		if placed == null:
			continue
		var spec: Dictionary = RoomProps.kinds().get(str(placed.get_meta("kind", "")), {})
		if spec.is_empty() or str(spec.get("place", "")) == "span":
			continue
		taken.append_array(PropSlots.footprints(spec, {"position": placed.position, "yaw": placed.rotation.y}))
	return taken

## The room's counters and stalls, for its keepers: [{at, front, back}], room-local.
static func counters_in(view: MapRoomView) -> Array[Dictionary]:
	var anchors: Array[Dictionary] = []
	var props := view.get_node_or_null("Props") as Node3D
	if props == null:
		return anchors
	for kind: String in COUNTERS:
		for child: Node in props.get_children():
			var placed := child as Node3D
			if placed == null or str(placed.get_meta("kind", "")) != kind:
				continue
			var extent: AABB = placed.get_meta("extent", AABB())
			anchors.append({"at": placed.position, "front": placed.basis.z, "back": maxf(-extent.position.z, 0.3) * placed.scale.z,
				"reach": maxf(extent.end.z, 0.3) * placed.scale.z + 0.8})
	return anchors

## How high over its foot a piece along a room's side must stand to keep a mob off, how wide, and the widest it
## keeps one off (a tree's crown spreads far wider than its trunk): as the live crowd's (NotableMobs.band_pieces()).
const BAND_PIECE_HEIGHT: float = 0.35
const BAND_PIECE_RADIUS: float = 0.2
const BAND_PIECE_WIDEST: float = 1.5

## The pieces RoomBands lays along a room's sides -- trees, boulders, rocks, hedges -- room-local as (x, z, radius),
## each its own mesh's footprint as it is placed. They stand once the room's plan is laid, which is before it is
## first shown (stand()).
static func band_pieces_in(view: MapRoomView) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if view == null or not view.is_inside_tree():
		return result
	var inverse: Transform3D = view.global_transform.affine_inverse()
	# Its own sides' and the edges' it laid or claimed in the window's layer (EdgeLayer.held_by(), FEAT.132).
	var found_all: Array[Node] = []
	for root: Node in EdgeLayer.held_by(view):
		found_all.append_array(root.find_children("Band*", "MultiMeshInstance3D", true, false))
	for found: Node in found_all:
		var batch := found as MultiMeshInstance3D
		if not batch.has_meta("band") or batch.multimesh == null or batch.multimesh.mesh == null:
			continue
		var box: AABB = batch.multimesh.mesh.get_aabb()
		var local: Transform3D = inverse * batch.global_transform
		for pose: Transform3D in BatchPoses.of(batch):
			var placed: AABB = (local * pose) * box
			var radius: float = minf(maxf(placed.size.x, placed.size.z) * 0.5, BAND_PIECE_WIDEST)
			if placed.size.y < BAND_PIECE_HEIGHT or radius < BAND_PIECE_RADIUS:
				continue
			var middle: Vector3 = placed.get_center()
			result.append(Vector3(middle.x, middle.z, radius))
	return result
