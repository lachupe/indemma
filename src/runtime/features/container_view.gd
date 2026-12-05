extends Node3D

# The containers MUME lists in the room where the body stands, drawn as themselves and made to
# stand out a little, because they can be looked in and looted.
#
# A chest the room's words name is scenery: the description may mention one that is not an
# object at all, and the map's saved contents only say one was there when the room was mapped.
# A container in the room's live object list -- MMapper.Room.Contents, read by RoomContents --
# is there now. This draws those, and only those, apart from the anonymous pile on the floor
# (which stops naming them), and puts what can be done with them in the room menu.
#
# Where one stands. A corpse is the one exception: it lies where the figure it was fell, since MUME
# takes the dead out of Room.Chars and into the room's object list (RoomOccupants.note_corpse()), and
# the words over it say whose it is (TODO FIX.138). Everything else keeps to the floor: if the room's
# props already hold one whose evidence is this very line of the
# saved contents ("contents: a wooden chest stands in the corner."), that prop is this container:
# it is marked observed on its node for as long as it is listed, and nothing is written to the
# overlay, whose props keep only what the room's words and the hand said. Such a prop standing
# behind the player (more than BEHIND_DEGREES off the way they face) or at their feet is moved, for as long as it is listed and at runtime only, to
# where a container with no prop would stand, since nobody and nothing of the room's that can be
# acted on stands behind the player or the camera. Otherwise it stands on the room's "loot" spot
# where a hand has set one, and by default at a wall slot ahead of the player, never behind them,
# on a side that has a wall (an open side under the sky is no wall to set a chest against).
#
# How it stands out. A thin warm ring on the floor round it, unshaded and added to what is under
# it so that it darkens nothing, fading out as the camera pulls back past room framing, as the
# nameplates do. What is known of it is shown by the model and not in words: open is the open
# chest, known locked a small padlock on its front, pickproof the padlock in dark iron, known
# empty a dimmer ring; while nothing is known it is a closed chest and nothing more. The state is
# MMapper's, carried in each MMapper.Room.Contents; a reply to a command changes nothing here
# until the contents that follow it.
#
# What can be done, as in MUME itself. A right click on one in the body's room adds its name to the room menu as a
# heading, then its verbs (SubjectVerbs.container(), the list its card shows too: ThingCard, which a left click on it
# or its row opens), each sent with MMapper's target ("chest", "2.corpse") and off where what is known makes it
# pointless; act() is a press in either place: the command goes through the send path once the action model allows
# it, and the figure reaches for it ("interact"). MUME's reply is the truth; nothing here pretends a command worked.
# A fixture a prop draws (a well, a rack) is tied the same way (FixtureTies, FEAT.189), with the card's verbs.
#
# It joins the explorer through add_feature(), and brings RoomContents in with it the same way,
# so that both forget what they saw when the link drops. No class_name: preload it.

const RoomContentsScript = preload("res://src/runtime/session/room_contents.gd")

const MODELS: String = "res://assets/props/quaternius-items/%s.fbx"
## The room menu's ids, inside the containers' range, 200-299; the name heads the group, a labelled separator.
const ID_LOOK: int = 201
const ID_OPEN: int = 202
const ID_CLOSE: int = 203
const ID_UNLOCK: int = 204
const ID_PICK: int = 205
const ID_LOCK: int = 206
const ID_GET: int = 207
const ID_EXAMINE: int = 208
const ID_BUTCHER: int = 209
## One Get per thing a looked-into container held from here on; a tied fixture's verbs in order (FixtureTies).
const ID_ITEMS: int = 220
const ID_LAST: int = 299
## The room menu's id for each of a container's verbs (SubjectVerbs.CONTAINER, which says what each sends).
const MENU_IDS: Dictionary[StringName, int] = {
	&"look_in": ID_LOOK, &"examine": ID_EXAMINE, &"open": ID_OPEN, &"close": ID_CLOSE,
	&"unlock": ID_UNLOCK, &"pick": ID_PICK, &"lock": ID_LOCK, &"get_all": ID_GET, &"butcher": ID_BUTCHER,
	&"drag": 210, &"bury": 211, &"empty": 212}
## What the figure plays for any of them.
const ACTION: String = "interact"
## Keywords drawn as the chest, whose lid can be shown open.
const CHEST_WORDS: Array[String] = ["chest", "coffer", "casket", "strongbox", "trunk", "box", "cabinet",
	"cupboard", "wardrobe", "cage"]
## Other containers, as the piece or built shape standing for them and its height.
const STAND_INS: Dictionary = {
	"barrel": {"piece": "barrel_wood", "height": 0.9}, "cask": {"piece": "barrel_wood", "height": 0.7},
	"keg": {"piece": "barrel_wood", "height": 0.55}, "crate": {"piece": "crate", "height": 0.7},
	"urn": {"piece": "urn", "height": 0.7}, "coffin": {"piece": "coffin", "height": 0.5},
	"cart": {"piece": "cart_kit", "height": 1.2}, "table": {"piece": "made_table_trestle", "height": 0.85}, "desk": {"piece": "made_table_trestle", "height": 0.8},
	"sarcophagus": {"procedural": "sarcophagus"}, "corpse": {"procedural": "corpse"},
	"remains": {"procedural": "corpse"}, "skeleton": {"procedural": "bones"},
	"rack": {"procedural": "shelf"}, "peg": {"procedural": "shelf"}, "bookshelf": {"procedural": "shelf"},
	"backpack": {"model": "Backpack", "height": 0.5}, "sack": {"model": "Bag", "height": 0.45},
	"bag": {"model": "Bag", "height": 0.4}, "pouch": {"model": "Bag", "height": 0.3},
	"basket": {"model": "Bag", "height": 0.4}, "quiver": {"model": "Bag", "height": 0.4},
}
## How tall a chest stands: the same as the chest the room's words earn.
const CHEST_HEIGHT: float = 0.75
## The padlock's height against a chest of CHEST_HEIGHT, and where on its front it hangs, as a
## share of the chest's height.
const PADLOCK_HEIGHT: float = 0.2
const PADLOCK_AT: float = 0.5
## A padlock known to be locked, and one no lockpick opens.
const LOCK_COLOUR := Color(0.74, 0.6, 0.34)
const DARK_IRON := Color(0.15, 0.14, 0.16)
## The ring: warm copper, so that it is not the editor's selection gold, thin, and a little wider
## than what it rings. Its strength, and the lesser strength of one known to be empty.
const RING_COLOUR := Color(0.95, 0.5, 0.2)
const RING_STRENGTH: float = 0.75
const EMPTY_STRENGTH: float = 0.28
const RING_WIDTH: float = 0.06
const RING_MARGIN: float = 0.3
const RING_LIFT: float = 0.05
## Past room framing the ring fades, and past this it is gone, as a nameplate is.
const FADE_NEAR: float = Nameplate.FADE_NEAR
const FADE_FAR: float = Nameplate.FADE_FAR
## The wall slots a container may take by default: how far in from the room's edge, and where
## along each side, the middle first (a doorway's middle is skipped).
const WALL_INSET: float = 1.1
const WALL_OFFSETS: Array[float] = [0.0, -3.6, 3.6, -5.6, 5.6]
const STAND_RADIUS: float = 0.55
## A prop of the room's words further than this off the way the player faces, or nearer than
## AT_FEET, is behind them and is stood ahead while listed.
const BEHIND_DEGREES: float = 100.0
const AT_FEET: float = 1.0
## How far apart containers set on a hand's loot spot stand, side by side.
const LOOT_SPACING: float = 1.2
## How far over the floor the words over a corpse stand: over the body as it lies, whose head is at
## about half a unit.
const LABEL_HEIGHT: float = 0.85
## Those words' colour: dimmer than a living figure's nameplate, since a corpse is not the creature.
const LABEL_COLOUR := Color(0.76, 0.73, 0.65)
## The room's sides, as MapRoomView numbers them, and the way each faces out.
const NORMALS: Array[Vector3] = [Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1)]

## What is read of the explorer, typed; set by its add_feature() through bind_contexts(), before
## _ready(). Null for a view standing on its own, which then draws nothing.
var ctx: Contexts = null
## The room's objects and what is known of its containers, from MMapper.
var contents: Node = null
## One record per container drawn, in MUME's order: "index", "line", "keyword", "node" (the
## prop from the room's words, or the stand-in placed here), "matched" (true for a prop),
## "ring", "padlock" (or null), "hidden" (a prop's own pieces hidden behind the open chest) and
## "added" (what was hung on a prop, taken off again when it stops being listed).
var shown: Array[Dictionary] = []
## The room those records stand in, and the room view they were placed in.
var shown_room: String = ""
var _shown_view: Node3D = null
## Where each corpse drawn was put, in world space, by "room|index|line": {"place", "title", "yaw"}
## (corpse_spot()). A corpse is MUME's object in the room from the death on, and the body it was is
## gone in a moment while the line naming it stays in MUME's list, so the place it was given is kept
## and given again -- the corpse does not slide across the floor because the room was laid out afresh.
var _corpse_at: Dictionary = {}
## True when the records must be placed again at the next frame.
var _dirty: bool = false
## The container the room menu was opened on: its index and line, or -1.
var _menu_index: int = -1
var _menu_line: String = ""
var _menu_verbs: Array[Dictionary] = [] # a tied fixture's verbs as its menu showed them (FixtureTies)
var card: ThingCard = null # the thing card, whose verbs and presses a tied fixture's menu takes; set by the explorer
var _holder := Node3D.new()
var reaches: int = 0 # the figure's reaches for a container, for the tests
static var _meshes: Dictionary[String, Mesh] = {}
func _init() -> void:
	name = "Containers"
	# Placed in the world's own frame, like the pile.
	top_level = true
	_holder.name = "Observed"
	add_child(_holder)

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts
	contents = ctx.session.readers.room_contents

func _ready() -> void:
	if contents == null:
		# A view standing on its own (a test's) keeps the room's contents itself.
		contents = RoomContentsScript.new()
	contents.contents_changed.connect(_on_contents)
	contents.container_event.connect(_on_event)
	if contents.get_parent() == null:
		if ctx != null and ctx.ui.can_add_feature():
			ctx.ui.add_feature(contents)
		else:
			add_child(contents)
	if ctx != null and ctx.session.link != null:
		contents.listen(ctx.session.link)
	if ctx == null:
		return
	ctx.ui.context_providers.append(self)
	var objects: GroundItems = ctx.session.room_objects
	if objects != null:
		objects.keeps = belongs
		contents.contents_changed.connect(func(_server_id: int, _objects: Array) -> void:
			objects.take_contents(contents.objects))

## The link went away: nothing observed is drawn, and the floor goes back to the markup.
func forget() -> void:
	clear_shown()
	shown_room = ""
	_menu_index = -1
	_corpse_at.clear()
	if ctx != null and ctx.session.room_objects != null:
		ctx.session.room_objects.clear(true)

func _on_contents(_server_id: int, _objects: Array) -> void:
	_dirty = true
	# A listing of the body's room: the corpses lying out of Room.Chars give way to the listing's (FIX.187).
	var occupants: RoomOccupants = ctx.session.occupants if ctx != null else null
	if occupants != null and belongs():
		occupants.contents_listed()

## A reply to a container command. What it implies arrives with the next contents, so nothing
## changes here; the figure has no clip for handling a chest to play meanwhile.
func _on_event(_event: Dictionary) -> void:
	pass

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"features.container_view")
	process_frame_work(_delta)
	FrameBudget.end(&"features.container_view")

func process_frame_work(_delta: float) -> void:
	if ctx == null:
		return
	var room: String = ctx.body.room()
	if room != shown_room or _dirty or not _still_standing():
		refresh()
	fade()

## Whether what was placed still stands where it was put: the room view and every prop used.
func _still_standing() -> bool:
	if shown_room.is_empty():
		return true
	if _shown_view != null and not is_instance_valid(_shown_view):
		return false
	var view: Node3D = _room_view(shown_room)
	if view != _shown_view:
		return false
	for record: Dictionary in shown:
		if not is_instance_valid(record["node"]):
			return false
	return true

## Whether MMapper's objects lie in the room the body stands in.
func belongs() -> bool:
	if ctx == null or contents.contents_received == 0:
		return false
	var room: String = ctx.body.room()
	if room.is_empty():
		return false
	var server: int = -1
	var catalogue: MapCatalogue = ctx.map.catalogue()
	if catalogue != null and catalogue.rooms.has(room):
		var said: String = str(catalogue.rooms[room].get("server_id", ""))
		server = int(said) if said.is_valid_int() else -1
	return contents.is_for_room(server)

## Places every listed container again, from what MMapper last said.
func refresh() -> void:
	clear_shown()
	_dirty = false
	shown_room = ctx.body.room()
	_shown_view = null
	# What another room's corpses were given is no use here, and the room the body comes to is where
	# the next corpse of a line may well be another's (a room entered again).
	var here: String = shown_room + "|"
	var stale: Array = []
	for key: String in _corpse_at.keys():
		if not key.begins_with(here):
			stale.append(key)
	for key: Variant in stale:
		_corpse_at.erase(key)
	if shown_room.is_empty() or not belongs():
		return
	var view: Node3D = _room_view(shown_room)
	if view == null:
		# The room is still being built; try again once it is.
		_dirty = true
		return
	_shown_view = view
	var props: Array[Node3D] = []
	if view.has_node("Props"):
		for child: Node in view.get_node("Props").get_children():
			if child is Node3D:
				props.append(child)
	var taken: Array[Vector3] = []
	if view is MapRoomView:
		taken = PropSlots.occupied(view as MapRoomView)
	for prop: Node3D in props:
		taken.append(Vector3(prop.position.x, prop.position.z, float(prop.get_meta("footprint", 0.5))))
	var used: Array[Node3D] = []
	var used_places: Array[Vector3] = []
	var spawned: int = 0
	var sight: Array[Vector3] = _viewpoint(view)
	for object: Dictionary in contents.objects:
		if not bool(object.get("container", false)):
			continue
		var index: int = int(object.get("index", -1))
		var keyword: String = str(object.get("keyword", "")) if object.get("keyword") != null else ""
		var line: String = str(object.get("line", ""))
		var record: Dictionary = {"index": index, "line": line, "keyword": keyword, "room": shown_room,
			"matched": false, "padlock": null, "hidden": [], "added": []}
		# A corpse just listed is the figure of that name that died here, and it lies where it fell:
		# no place of its own on the floor, and not the room's words' own corpse either.
		var corpse: Dictionary = corpse_spot(record, used_places)
		var prop: Node3D = null if not corpse.is_empty() else FixtureTies.matching_prop(props, used, line)
		if prop != null:
			used.append(prop)
			record["node"] = prop
			record["matched"] = true
			# Observed, at runtime only: the node says so for as long as MUME lists it, and the
			# overlay, which keeps the room's words and the hand's, never hears of it.
			prop.set_meta("observed", true)
			prop.set_meta("container_index", index)
			# Behind the player, or at their feet: stood where a container with no prop would be,
			# until it is no longer listed (clear_shown() puts it back). The overlay editor takes it
			# for where it was authored (OverlayEditor.placement_of()).
			if prop.get_parent() is Node3D and behind(sight[0], sight[1], view.to_local(prop.global_position)):
				var moved: Dictionary = loot_slot(view, taken, spawned)
				spawned += 1
				record["moved_from"] = prop.transform
				var spot: Vector3 = moved["position"]
				var world: Vector3 = view.to_global(spot + Vector3.UP * GroundHeight.in_room(view, spot))
				prop.position = (prop.get_parent() as Node3D).to_local(world)
				prop.rotation.y = float(moved["yaw"])
				prop.set_meta("stood_for_view", [record["moved_from"], prop.transform])
				taken.append(Vector3(spot.x, spot.z, STAND_RADIUS))
		else:
			var node: Node3D = stand_in(keyword, contents.state_of(index), view)
			var at: Vector3 = Vector3.INF
			var yaw: float = 0.0
			if corpse.is_empty():
				var slot: Dictionary = loot_slot(view, taken, spawned)
				spawned += 1
				at = view.to_global(Vector3(slot["position"].x, 0.0, slot["position"].z)
					+ Vector3.UP * GroundHeight.in_room(view, slot["position"]))
				yaw = float(slot["yaw"])
				taken.append(Vector3(slot["position"].x, slot["position"].z, STAND_RADIUS))
			else:
				# On the ground where its figure fell, lying the way it fell, and nobody else stands
				# there: the floor's own places keep clear of a corpse as the crowd's do.
				var lie: Vector3 = view.to_local(Vector3(corpse["place"]))
				lie.y = 0.0
				at = view.to_global(lie + Vector3.UP * GroundHeight.in_room(view, lie))
				yaw = float(corpse.get("yaw", 0.0))
				used_places.append(Vector3(corpse["place"]))
				taken.append(Vector3(lie.x, lie.z, STAND_RADIUS))
			node.position = at
			node.rotation.y = yaw
			_holder.add_child(node)
			node.set_meta("extent", MapProps.extent_of(node))
			if corpse.has("title"):
				record["label"] = words_over(node, str(corpse["title"]))
			record["node"] = node
		shown.append(record)
		show_state(record, view)
	# FEAT.189: the fixtures a prop draws (a well, a rack, a lever) are tied to their object, picked and ringed as a container.
	for record: Dictionary in FixtureTies.tie(contents.objects, props, used, ctx.session.readers.room_objects.fixed, shown_room):
		shown.append(record)
		show_state(record, view)
	fade()

## Where a corpse MUME lists is to lie (corpse_spot()), as the record it is, with "place", "title"
## and "yaw" in world space.
func corpse_spot(record: Dictionary, used: Array[Vector3]) -> Dictionary:
	# MUME's line for a figure that has died: MMapper's list tells it from every other container's
	# by its keyword (RoomContents, docs/specs/mmapper_frontend_protocol_spec.md).
	if str(record["keyword"]) != "corpse":
		return {}
	var occupants: RoomOccupants = ctx.session.occupants if ctx != null else null
	var spot: Dictionary = occupants.corpse_of(str(record["line"]), used) if occupants != null else {}
	if spot.is_empty():
		# The body is gone, and a new room display may have laid the room out afresh, but the line
		# naming the corpse is still in MUME's list: it keeps the place it was given.
		var kept: Variant = _corpse_at.get(corpse_key(record))
		if kept is Dictionary and not RoomOccupants.already_taken((kept as Dictionary)["place"], used):
			spot = kept
	if not spot.is_empty():
		_corpse_at[corpse_key(record)] = spot
	return spot

## A corpse's key in _corpse_at: the room, its place in MUME's list and its line.
static func corpse_key(record: Dictionary) -> String:
	return "%s|%d|%s" % [str(record["room"]), int(record["index"]), str(record["line"])]

## The words standing over a corpse that lies where its figure fell: "corpse of X", in the name its figure's own nameplate
## carried -- the room's panel and the menu name it by MUME's line for it; this says whose it is where it lies (TODO FIX.138).
func words_over(node: Node3D, title: String) -> Nameplate:
	var plate := Nameplate.new()
	plate.wrap_names(LabelKinds.THINGS)
	plate.set_colour(LABEL_COLOUR)
	plate.set_title("corpse of %s" % title)
	plate.position.y = LABEL_HEIGHT
	node.add_child(plate)
	return plate

## Takes down everything placed and puts the props used back as the room's words built them.
func clear_shown() -> void:
	for record: Dictionary in shown:
		var node: Variant = record.get("node")
		if is_instance_valid(record.get("ring")):
			(record["ring"] as Node).free()
		if not is_instance_valid(node):
			continue
		if bool(record["matched"]):
			var prop: Node3D = node
			prop.remove_meta("observed")
			prop.remove_meta("container_index")
			if record.has("moved_from"):
				prop.transform = record["moved_from"]
				prop.remove_meta("stood_for_view")
			for added: Variant in record["added"]:
				if is_instance_valid(added):
					(added as Node).free()
			for hidden: Variant in record["hidden"]:
				if is_instance_valid(hidden):
					(hidden as Node3D).visible = true
		else:
			(node as Node).free()
	shown.clear()

## Where the next container with no prop of its own stands, in the room's frame, as
## {"position", "yaw"}: on the loot spot where a hand has set one, side by side from there;
## otherwise the nearest free wall slot straight ahead of the player; failing that, the far side of
## the room ahead of them. Never behind the player, so it is in view whichever way they came in.
func loot_slot(view: Node3D, taken: Array[Vector3], order: int) -> Dictionary:
	var anchors: Dictionary = view.get("anchors") if "anchors" in view else {}
	var loot: Dictionary = anchors.get("spot:loot", {})
	if bool(loot.get("by_hand", false)):
		var yaw: float = Compass.yaw_of(float(loot.get("facing", 180.0)))
		var aside: Vector3 = Basis(Vector3.UP, yaw) * Vector3.RIGHT
		var step: float = LOOT_SPACING * floorf((order + 1) / 2.0) * (1.0 if order % 2 == 1 else -1.0)
		return {"position": RoomLayout.point(loot) + aside * step, "yaw": yaw}
	var sight: Array[Vector3] = _viewpoint(view)
	var viewer: Vector3 = sight[0]
	var ahead: Vector3 = sight[1]
	var candidates: Array[Dictionary] = []
	var half: float = Grid.SIZE / 2.0
	for side: int in range(4):
		var normal: Vector3 = NORMALS[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var boundary: Dictionary = _boundary(side)
		# An open side, a field running on into the next, has no wall to stand a chest against.
		if str(boundary.get("kind", "stone")) == "none":
			continue
		var doorway: bool = bool(boundary.get("opening", false))
		for offset: float in WALL_OFFSETS:
			if doorway and is_zero_approx(offset):
				continue
			var point: Vector3 = normal * (half - WALL_INSET) + tangent * offset
			candidates.append({"position": point, "yaw": PropSlots.facing(-normal),
				"ahead": (point - viewer).normalized().dot(ahead)})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ahead"]) > float(b["ahead"]))
	for candidate: Dictionary in candidates:
		var point: Vector3 = candidate["position"]
		if not RoomLayout.in_view(viewer, ahead, point):
			continue
		if view is MapRoomView and RoomExits.in_stairwell(view as MapRoomView, point, STAND_RADIUS):
			continue
		if not PropSlots.unoccupied(point, STAND_RADIUS, taken):
			continue
		return candidate
	var far: Vector3 = RoomLayout.far_spot(viewer, ahead, Rect2(-half, -half, Grid.SIZE, Grid.SIZE),
		LOOT_SPACING * float(order))
	var back: Vector3 = viewer - far
	return {"position": Vector3(far.x, 0.0, far.z), "yaw": PropSlots.facing(back) if back.length() > 0.01 else 0.0}

## Whether a point of the room is behind the player -- more than BEHIND_DEGREES off the way they
## face -- or at their feet, under the camera. A chest off to one side is in view and stays.
static func behind(viewer: Vector3, ahead: Vector3, point: Vector3) -> bool:
	var towards := Vector3(point.x - viewer.x, 0.0, point.z - viewer.z)
	if towards.length() < AT_FEET:
		return true
	return towards.normalized().dot(ahead) < cos(deg_to_rad(BEHIND_DEGREES))

## Where the player stands in the room's frame and the way they face, flat: [viewer, ahead]. In
## the room view's own frame, which a miniature scales.
func _viewpoint(view: Node3D) -> Array[Vector3]:
	var viewer: Vector3 = Vector3.ZERO
	var ahead := Vector3(0.0, 0.0, -1.0)
	if ctx != null and ctx.body.has_player_spot():
		viewer = view.to_local(ctx.body.player_spot(shown_room, ctx.body.came_from()))
	if ctx != null:
		ahead = view.global_basis.inverse() * ctx.body.facing()
	viewer.y = 0.0
	ahead.y = 0.0
	ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	return [viewer, ahead]

## A side of the body's room as the room draws it: its `kind` ("none" when open, a field running on
## into the next) and whether it is a way through (`opening`), whose middle is kept clear. A wall
## with no way through while the map is not known.
func _boundary(side: int) -> Dictionary:
	var catalogue: MapCatalogue = ctx.map.catalogue() if ctx != null else null
	var overlay: MapOverlay = ctx.map.overlay() if ctx != null else null
	if catalogue == null or overlay == null or not catalogue.rooms.has(shown_room):
		return {"kind": "stone", "opening": false}
	return MapPresentation.boundary(catalogue, overlay, shown_room, side)

## What stands for a container with no prop of its own: the chest for a chest, a barrel, a bag, a
## corpse's built shape for the rest, and the chest for anything else listed.
func stand_in(keyword: String, state: Dictionary, view: Node3D) -> Node3D:
	var node := Node3D.new()
	node.name = "Container"
	var spec: Dictionary = STAND_INS.get(keyword, {})
	if spec.has("piece") and NatureKit.has(str(spec["piece"])):
		var piece: MeshInstance3D = MapProps.kit_piece({"piece": spec["piece"], "height": spec["height"]},
			view as MapRoomView)
		if piece != null:
			node.add_child(piece)
			return node
	if spec.has("procedural"):
		var built := RoomObjectView.new()
		built.build(str(spec["procedural"]), "")
		node.add_child(built)
		return node
	if spec.has("model"):
		var model: MeshInstance3D = model_instance(str(spec["model"]), float(spec["height"]), view)
		if model != null:
			node.add_child(model)
			return node
	var chest: MeshInstance3D = model_instance("Chest_Open" if state.get("open") == true else "Chest_Closed",
		CHEST_HEIGHT, view, "Chest_Closed")
	if chest != null:
		chest.name = "Chest"
		node.add_child(chest)
	return node

## One of the installed models, `height` tall -- or as tall as `sized_by` would be, so that the open
## chest's box is the closed one's -- standing on the floor, through the room's palette.
func model_instance(model: String, height: float, view: Node3D, sized_by: String = "") -> MeshInstance3D:
	var mesh: Mesh = model_mesh(model)
	var reference: Mesh = model_mesh(sized_by) if not sized_by.is_empty() else mesh
	if mesh == null or reference == null:
		return null
	var scale: float = height / maxf(reference.get_aabb().size.y, 0.001)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.scale = Vector3.ONE * scale
	instance.position.y = -mesh.get_aabb().position.y * scale
	if view is MapRoomView:
		for surface: int in range(mesh.get_surface_count()):
			instance.set_surface_override_material(surface, (view as MapRoomView).kit_surface_material(mesh, surface))
	return instance

## A model's meshes as one, loaded once.
static func model_mesh(model: String) -> Mesh:
	if _meshes.has(model):
		return _meshes[model]
	var path: String = MODELS % model
	if not ResourceLoader.exists(path):
		return null
	var root: Node3D = (KitLoad.scene(path)).instantiate()
	var mesh: Mesh = NatureKit.merged_mesh(root)
	root.free()
	if mesh != null:
		_meshes[model] = mesh
	return mesh

## Shows what is known of a container on its model: the open chest while open, the padlock while
## known locked (dark iron when no pick opens it), and the ring, dimmer once it is known empty.
func show_state(record: Dictionary, view: Node3D) -> void:
	var node: Node3D = record["node"]
	var state: Dictionary = contents.state_of(int(record["index"]))
	var open: bool = state.get("open") == true
	if bool(record["matched"]) and open and _is_chest(record):
		# The prop from the room's words is this chest, and it stands open: its own pieces give way
		# to the open chest, as wide as it was.
		var extent: AABB = node.get_meta("extent", AABB())
		var lid: MeshInstance3D = model_instance("Chest_Open", maxf(extent.size.y, 0.1), view, "Chest_Closed")
		if lid != null:
			for child: Node in node.get_children():
				if child is Node3D and (child as Node3D).visible:
					(child as Node3D).visible = false
					(record["hidden"] as Array).append(child)
			lid.name = "OpenChest"
			lid.position.x = extent.get_center().x
			lid.position.z = extent.get_center().z
			node.add_child(lid)
			(record["added"] as Array).append(lid)
	if (state.get("locked") == true or state.get("pickproof") == true) and not open:
		var padlock: MeshInstance3D = padlock_for(node, state.get("pickproof") == true)
		if padlock != null:
			node.add_child(padlock)
			record["padlock"] = padlock
			if bool(record["matched"]):
				(record["added"] as Array).append(padlock)
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	var extent: AABB = node.get_meta("extent", AABB(Vector3(-0.4, 0.0, -0.4), Vector3(0.8, 0.8, 0.8)))
	var reach: float = maxf(extent.size.x, extent.size.z) * 0.5 * maxf(node.scale.x, 0.01)
	ring.mesh = SelectionMarker.ring_mesh(reach + RING_MARGIN, RING_WIDTH, 40)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var strength: float = EMPTY_STRENGTH if state.get("empty") == true else RING_STRENGTH
	material.albedo_color = Color(RING_COLOUR, strength)
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.set_meta("strength", strength)
	_holder.add_child(ring)
	var centre: Vector3 = node.global_transform * extent.get_center() if node.is_inside_tree() else node.position
	ring.global_position = Vector3(centre.x, _floor_height(node) + RING_LIFT, centre.z)
	record["ring"] = ring

func _floor_height(node: Node3D) -> float:
	return node.global_position.y if node.is_inside_tree() else node.position.y

func _is_chest(record: Dictionary) -> bool:
	if str(record["keyword"]) in CHEST_WORDS:
		return true
	var node: Node3D = record["node"]
	return str(node.get_meta("kind", "")) == "chest"

## A small padlock for the front of a container, in its own frame: brass while known locked, dark
## iron when no lockpick opens it.
func padlock_for(node: Node3D, pickproof: bool) -> MeshInstance3D:
	var mesh: Mesh = model_mesh("Padlock")
	if mesh == null:
		return null
	var extent: AABB = node.get_meta("extent", AABB()) if node.has_meta("extent") else MapProps.extent_of(node)
	var tall: float = maxf(extent.size.y, 0.2)
	var box: AABB = mesh.get_aabb()
	var scale: float = PADLOCK_HEIGHT * (tall / CHEST_HEIGHT) / maxf(box.size.y, 0.001)
	var padlock := MeshInstance3D.new()
	padlock.name = "Padlock"
	padlock.mesh = mesh
	padlock.scale = Vector3.ONE * scale
	var middle: Vector3 = box.get_center() * scale
	padlock.position = Vector3(extent.get_center().x - middle.x, extent.position.y + tall * PADLOCK_AT - middle.y,
		extent.end.z + box.size.z * 0.5 * scale - middle.z)
	var material := StandardMaterial3D.new()
	material.albedo_color = DARK_IRON if pickproof else LOCK_COLOUR
	material.metallic = 0.6
	material.roughness = 0.45
	padlock.material_override = material
	padlock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padlock.set_meta("pickproof", pickproof)
	return padlock

## Eases each ring out as the camera pulls back past room framing.
func fade() -> void:
	# The camera the world is seen through now: the map camera, or the character's eyes.
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null and ctx != null and ctx.body.rig != null:
		camera = ctx.body.rig.camera
	if camera == null:
		return
	for record: Dictionary in shown:
		ReadableSize.hold_stand_in(camera, record)
		var ring: MeshInstance3D = record.get("ring") as MeshInstance3D
		if not is_instance_valid(ring):
			continue
		var alpha: float = ring_alpha(camera, ring.global_position)
		var material: StandardMaterial3D = ring.material_override as StandardMaterial3D
		material.albedo_color = Color(RING_COLOUR, float(ring.get_meta("strength", RING_STRENGTH)) * alpha)
		ring.visible = alpha > 0.02

## How much of a ring shows, seen from this camera: all of it within FADE_NEAR, none past FADE_FAR.
## An orthographic camera's distance says nothing about how far out it is framed, so its size is
## taken instead.
static func ring_alpha(camera: Camera3D, at: Vector3) -> float:
	var reach: float = camera.global_position.distance_to(at)
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		reach = camera.size
	return 1.0 - clampf((reach - FADE_NEAR) / maxf(FADE_FAR - FADE_NEAR, 0.001), 0.0, 1.0)

## The record of the container drawn under a point on screen, or an empty Dictionary.
func pick(point: Vector2) -> Dictionary:
	# Through the camera the world is seen through now, as fade() does: the map camera, or the
	# character's eyes with the pointer free (FIX.5).
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null and ctx != null and ctx.body.rig != null:
		camera = ctx.body.rig.camera
	if camera == null:
		return {}
	var best: Dictionary = {}
	var best_distance: float = INF
	for record: Dictionary in shown:
		var node: Node3D = record["node"]
		if not is_instance_valid(node) or not node.has_meta("extent"):
			continue
		var rect: Rect2 = PropTooltip.screen_rect(camera, node.global_transform, node.get_meta("extent"))
		if rect.size == Vector2.ZERO or not rect.grow(PropTooltip.SLACK).has_point(point):
			continue
		var distance: float = rect.get_center().distance_to(point)
		if distance < best_distance:
			best = record
			best_distance = distance
	return best

## The room menu's items for a container under the pointer in the body's room: its name, and what
## can be done with it, each disabled where what is known makes it pointless. Nothing elsewhere.
func context_items(point: Vector2, _room_id: String) -> Array:
	_menu_index = -1
	var index: int = index_at(point)
	if index < 0:
		return []
	_menu_index = index
	_menu_line = str(contents.object_at(index).get("line", ""))
	if contents.object_at(index).get("container") != true:
		_menu_verbs = card.thing_verbs(index) if card != null else _menu_verbs.slice(0, 0)
		return FixtureTies.menu_entries(contents.object_at(index), _menu_verbs, ID_ITEMS)
	return menu_entries(ctx.session.readers.classifier(), contents.object_at(index), contents.looked_into(index), target_of(index), driving())

## Which container is drawn under a point on screen, as its index in the room's objects, or -1: none while
## MMapper's objects are another room's. What the right click's menu and the left click's card are opened on.
func index_at(point: Vector2) -> int:
	if ctx == null or shown_room != ctx.body.room() or not belongs():
		return -1
	var record: Dictionary = pick(point)
	return int(record["index"]) if not record.is_empty() else -1

## Where the container at `index` is drawn, as the screen rectangle of its extent through `camera`; an empty one
## for one that is not drawn or is behind the camera.
func screen_rect_of(index: int, camera: Camera3D) -> Rect2:
	for record: Dictionary in shown:
		var node: Node3D = record.get("node") as Node3D
		if int(record["index"]) == index and is_instance_valid(node) and node.has_meta("extent") and camera != null:
			return PropTooltip.screen_rect(camera, node.global_transform, node.get_meta("extent"))
	return Rect2()

## Whether this client drives the session: an observer's commands are refused, so none is offered.
func driving() -> bool:
	return ctx != null and ctx.sink().driving()

## What can be done with the container at `index` (SubjectVerbs.container()), for the thing card; the room menu's
## entries are the same list (menu_entries()).
func verbs_at(index: int) -> Array[Dictionary]:
	return SubjectVerbs.container(contents.object_at(index), contents.looked_into(index), target_of(index), ctx.session.readers.classifier(), driving())

## The items for one container, as the room menu takes them: its name as the group's heading
## (["-", name]), then [label, id, disabled], one for each of its verbs (SubjectVerbs.container(), the list the
## thing card shows too). `looked` is what it was last listed as holding (RoomContents.looked_into()): each thing
## in it gets a Get, disabled where the listing cannot say which of several namesakes a number would reach.
## `target` is what a command names it by; without one, what the object itself says.
static func menu_entries(sorter: ItemClassifier, object: Dictionary, looked: Dictionary = {}, target: String = "", is_driving: bool = true) -> Array:
	var entries: Array = [["-", GroundItems.shown_name(object).left(60)]]
	var named: String = target
	for field: String in ["target", "keyword"]:
		if named.is_empty() and object.get(field) != null:
			named = str(object[field])
	# The menu keeps to the first few Gets (the card lists all) and puts what changes the world for good after a line (FEAT.187, Fable).
	for verb: Dictionary in SubjectVerbs.container(object, looked, named, sorter, is_driving):
		if verb["id"] == &"get_item" and int(verb["item"]) >= SubjectVerbs.MENU_GETS:
			continue
		if bool(verb.get("late", false)) and entries.slice(1).all(func(entry: Array) -> bool: return str(entry[0]) != "-"):
			entries.append(["-"])
		entries.append([verb["text"], menu_id(verb), not bool(verb["enabled"])])
	return entries

## The room menu's id for a verb of a container: its own, or for the Get of one thing of a listing ID_ITEMS and up.
static func menu_id(verb: Dictionary) -> int:
	if verb["id"] == &"get_item":
		return ID_ITEMS + int(verb["item"])
	return int(MENU_IDS[verb["id"]])

## The room menu's item chosen, for the container the menu was opened on: its verb is taken (act()).
func context_action(id: int) -> bool:
	if id < 200 or id > ID_LAST:
		return false
	if _menu_index < 0 or ctx == null:
		return true
	if contents.object_at(_menu_index).get("container") != true:
		if card != null and id >= ID_ITEMS and id - ID_ITEMS < _menu_verbs.size():
			card.take_thing(_menu_index, _menu_line, _menu_verbs[id - ID_ITEMS])
		return true
	for verb: Dictionary in verbs_at(_menu_index):
		if menu_id(verb) == id:
			act(_menu_index, _menu_line, verb)
			break
	return true

## One verb of the container at `index` taken, at a click in the room menu or on its card: its command goes
## through the explorer's send path, once the action model allows it (the reason of a press it stopped stands on
## the line over the band), and the figure reaches for the container. `line` is the container's line when the menu
## or the card was opened: the list may have changed since, and the command goes only to the same thing. Nothing
## else changes until MUME answers. Says whether a command went.
func act(index: int, line: String, verb: Dictionary) -> bool:
	if index < 0 or ctx == null or not bool(verb.get("enabled", false)):
		return false
	if str(contents.object_at(index).get("line", "")) != line:
		return false
	var command: String = str(verb.get("command", ""))
	if command.is_empty() or target_of(index).is_empty():
		return false
	if not ctx.commands.press(verb.get("action", &"")) or not ctx.commands.send_to_mume(command):
		return false
	reach()
	return true

## The figure's reach for the container: one "interact", where its body has the clip.
func reach() -> void:
	reaches += 1
	var actor: EntityView = ctx.body.actor if ctx != null else null
	if actor != null:
		actor.actions.act(ACTION)

## What a command has to say to reach the container at `index`: MMapper's target, or, where it gave
## none, the keyword counted in MUME's order ("2.chest" for the second chest listed).
func target_of(index: int) -> String:
	var said: String = contents.target_for(index)
	if not said.is_empty():
		return said
	var object: Dictionary = contents.object_at(index)
	if object.get("keyword") == null:
		return ""
	var keyword: String = str(object["keyword"])
	var count: int = 0
	for other: Dictionary in contents.objects:
		if int(other.get("index", -1)) >= index:
			break
		if other.get("keyword") != null and str(other["keyword"]) == keyword:
			count += maxi(int(other.get("count", 1)), 1)
	return keyword if count == 0 else "%d.%s" % [count + 1, keyword]

func _room_view(room: String) -> Node3D:
	var window: MapWindow = ctx.map.window() if ctx != null else null
	if window == null:
		return null
	if window.views.has(room):
		return window.views[room]
	return null
