extends Node3D

const MODELS: String = "res://assets/props/quaternius-items/%s.fbx"
const ID_LOOK: int = 201
const ID_OPEN: int = 202
const ID_CLOSE: int = 203
const ID_UNLOCK: int = 204
const ID_PICK: int = 205
const ID_LOCK: int = 206
const ID_GET: int = 207
const ID_EXAMINE: int = 208
const ID_BUTCHER: int = 209
const ID_ITEMS: int = 220
const ID_LAST: int = 299
const MENU_IDS: Dictionary[StringName, int] = {
	&"look_in": ID_LOOK, &"examine": ID_EXAMINE, &"open": ID_OPEN, &"close": ID_CLOSE,
	&"unlock": ID_UNLOCK, &"pick": ID_PICK, &"lock": ID_LOCK, &"get_all": ID_GET, &"butcher": ID_BUTCHER,
	&"drag": 210, &"bury": 211, &"empty": 212}
const ACTION: String = "interact"
const CAMPFIRE_PIECE: String = "rustic_campfire"
const CAMPFIRE_WIDTH: float = 1.1
const CHEST_WORDS: Array[String] = ["chest", "coffer", "casket", "strongbox", "trunk", "box", "cabinet",
	"cupboard", "wardrobe", "cage"]
const STAND_INS: Dictionary = {
	"barrel": {"piece": "rustic_barrel", "height": 0.9}, "cask": {"piece": "rustic_barrel", "height": 0.7},
	"keg": {"piece": "rustic_barrel", "height": 0.55}, "crate": {"piece": "rustic_crate", "height": 0.7},
	"urn": {"piece": "rustic_urn", "height": 0.7}, "coffin": {"piece": "temple_coffin_and_lid", "height": 0.5},
	"cart": {"piece": "rustic_cart", "height": 1.2}, "table": {"piece": "made_table_trestle", "height": 0.85}, "desk": {"piece": "made_table_trestle", "height": 0.8},
	"sarcophagus": {"procedural": "sarcophagus"}, "corpse": {"piece": "corpse_lying_human", "height": 0.36},
	"remains": {"piece": "skeleton_lying_humanoid", "height": 0.24}, "skeleton": {"procedural": "bones"},
	"rack": {"procedural": "shelf"}, "peg": {"procedural": "shelf"}, "bookshelf": {"procedural": "shelf"},
	"backpack": {"model": "Backpack", "height": 0.5}, "sack": {"model": "Bag", "height": 0.45},
	"bag": {"model": "Bag", "height": 0.4}, "pouch": {"model": "Bag", "height": 0.3},
	"basket": {"model": "Bag", "height": 0.4}, "quiver": {"model": "Bag", "height": 0.4},
}

static func warm_drawn() -> Array[Dictionary]:
	var kinds: Dictionary[String, bool] = {}
	RoomObjectView.named_in(STAND_INS, kinds)
	var drawn: Array[Dictionary] = RoomObjectView.built(kinds)
	drawn.append({"piece": ring_piece(1.0, RING_STRENGTH)})
	return drawn

static func ring_material() -> StandardMaterial3D:
	var held: StandardMaterial3D = MaterialLibrary.held(RING_KEY) as StandardMaterial3D
	if held != null:
		return held
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = RING_COLOUR
	MaterialLibrary.hold(RING_KEY, material)
	return material

static func ring_mesh(radius: float, width: float, segments: int) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var inner: float = maxf(radius - width / 2, 0.0)
	var outer: float = radius + width / 2
	for i: int in range(segments):
		var a: float = TAU * i / segments
		var b: float = TAU * (i + 1) / segments
		var da := Vector3(cos(a), 0.0, sin(a))
		var db := Vector3(cos(b), 0.0, sin(b))
		vertices.append_array([da * inner, da * outer, db * outer, da * inner, db * outer, db * inner])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func ring_piece(radius: float, strength: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	ring.mesh = ring_mesh(radius, RING_WIDTH, 40)
	ring.material_override = ring_material()
	ring.set_meta("strength", strength)
	shine(ring, 1.0)
	return ring

static func shine(ring: MeshInstance3D, alpha: float) -> void:
	ring.transparency = 1.0 - float(ring.get_meta("strength", RING_STRENGTH)) * alpha

const CHEST_HEIGHT: float = 0.75
const PADLOCK_HEIGHT: float = 0.2
const PADLOCK_AT: float = 0.5
const LOCK_COLOUR := Color(0.74, 0.6, 0.34)
const DARK_IRON := Color(0.15, 0.14, 0.16)
const RING_COLOUR := Color(0.95, 0.5, 0.2)
const RING_KEY: String = "container_view.ring"
const RING_STRENGTH: float = 0.75
const EMPTY_STRENGTH: float = 0.28
const RING_WIDTH: float = 0.06
const RING_MARGIN: float = 0.3
const LABEL_HEIGHT: float = 0.85
const LABEL_OVER: float = 0.35
const RING_LIFT: float = 0.05
const FADE_NEAR: float = Nameplate.FADE_NEAR
const FADE_FAR: float = Nameplate.FADE_FAR
const WALL_INSET: float = 1.1
const WALL_OFFSETS: Array[float] = [0.0, -3.6, 3.6, -5.6, 5.6]
const STAND_RADIUS: float = 0.55
const AHEAD := Vector3(0.0, 0.0, -1.0)
const FAR_SHARES: Array[float] = [1.0, 0.75, 0.5]
const FAR_STEPS: Array[int] = [0, 1, -1, 2, -2, 3, -3, 4, -4]
const BEHIND_DEGREES: float = 100.0
const AT_FEET: float = 1.0
const LOOT_SPACING: float = 1.2
const NORMALS: Array[Vector3] = [Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1)]

var ctx: Contexts = null
var contents: Node = null
var shown: Array[Dictionary] = []
var shown_room: String = ""
var _shown_view: Node3D = null
var _ground: GroundField = null
var _ground_version: int = -1
var _displayed: bool = false
var _dirty: bool = false
var _menu_index: int = -1
var _menu_line: String = ""
var _menu_verbs: Array[Dictionary] = []
var card: ThingCard = null
var _holder := Node3D.new()
var reaches: int = 0
func _init() -> void:
	name = "Containers"
	top_level = true
	_holder.name = "Observed"
	add_child(_holder)

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts
	contents = ctx.session.readers.room_contents

func _ready() -> void:
	if contents == null:
		return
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
		contents.contents_changed.connect(_lay_on_ground)

func _lay_on_ground(_server_id: int, _objects: Array) -> void:
	var lay: Callable = func() -> void: ctx.session.room_objects.take_contents(contents.objects)
	var occupants: RoomOccupants = ctx.session.occupants
	if occupants != null and belongs():
		occupants.take_listing(not contents.from_event, lay)
	else:
		lay.call()

func forget() -> void:
	clear_shown()
	shown_room = ""
	_menu_index = -1
	if ctx != null and ctx.session.occupants != null:
		ctx.session.occupants.corpses.forget()
	if ctx != null and ctx.session.room_objects != null:
		ctx.session.room_objects.clear(true)

func _on_contents(_server_id: int, _objects: Array) -> void:
	_dirty = true
	_displayed = _displayed or (contents.entered and not contents.from_event)

func _on_event(_event: Dictionary) -> void:
	pass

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
		return
	settle_heights()
	fade()

func _still_standing() -> bool:
	if shown_room.is_empty():
		return true
	if _shown_view != null and not is_instance_valid(_shown_view):
		return false
	if _listing_view() != _shown_view:
		return false
	for record: Dictionary in shown:
		if not is_instance_valid(record["node"]):
			return false
	return true

func _listing_view() -> Node3D:
	if contents.objects.is_empty() or not _belongs_to(shown_room):
		return null
	return _room_view(shown_room)

func belongs() -> bool:
	return ctx != null and _belongs_to(ctx.body.room())

func _belongs_to(room: String) -> bool:
	if room.is_empty() or contents.contents_received == 0:
		return false
	var server: int = -1
	var catalogue: MapCatalogue = ctx.map.catalogue()
	if catalogue != null:
		var said: String = catalogue.room_table.server_of(room)
		server = int(said) if said.is_valid_int() else -1
	return contents.is_for_room(server)

func refresh() -> void:
	clear_shown()
	_dirty = false
	shown_room = ctx.body.room()
	_shown_view = _listing_view()
	if ctx.session.occupants == null:
		return
	if ctx.ui.combat != null:
		ctx.ui.combat.acts.corpse_way = listed_corpse
	var view: Node3D = _shown_view
	var objects: Array[Dictionary] = placing_order(contents.objects)
	var corpses: RoomCorpses = ctx.session.occupants.corpses
	var lain: Dictionary[int, RoomCorpses.Corpse] = {}
	if belongs():
		lain = corpses.listed(objects.filter(is_corpse), _displayed)
		_displayed = false
	if view == null:
		corpses.put_away()
		return
	if not corpses.changed.is_connected(refit):
		corpses.changed.connect(refit)
	var props: Array[Node3D] = []
	if view.has_node("Props"):
		for child: Node in view.get_node("Props").get_children():
			if child is Node3D:
				props.append(child)
	var taken: Array[Vector3] = []
	var used: Array[Node3D] = []
	var spawned: int = 0
	for object: Dictionary in objects:
		var index: int = int(object.get("index", -1))
		var keyword: String = str(object.get("keyword", "")) if object.get("keyword") != null else ""
		var line: String = str(object.get("line", ""))
		var record: Dictionary = {"index": index, "line": line, "keyword": keyword, "room": shown_room,
			"matched": false, "padlock": null, "hidden": [], "added": []}
		var corpse: RoomCorpses.Corpse = lain.get(index)
		var prop: Node3D = null if corpse != null else FixtureTies.matching_prop(props, used, line)
		if prop != null:
			used.append(prop)
			record["node"] = prop
			record["matched"] = true
			prop.set_meta("observed", true)
			prop.set_meta("container_index", index)
		else:
			if corpse == null and is_corpse(object):
				corpse = corpses.from_listing(object)
			var figure: EntityView = corpses.figure(corpse) if corpse != null else null
			var node: Node3D = figure if figure != null else stand_in(keyword, contents.state_of(index), view)
			var spot: Vector3
			var yaw: float = 0.0
			if corpse == null or not corpse.place.is_finite():
				var slot: Dictionary = loot_slot(view, taken, spawned, props)
				spawned += 1
				spot = slot["position"]
				yaw = float(slot["yaw"])
				if corpse != null:
					corpses.lay(corpse, view.to_global(Vector3(spot.x, 0.0, spot.z)), yaw)
			else:
				spot = view.to_local(corpse.place)
				yaw = corpse.yaw
			taken.append(Vector3(spot.x, spot.z, STAND_RADIUS))
			node.rotation.y = yaw
			record["node"] = node
			record["floor_spot"] = spot
			if figure != null:
				record["corpse"] = corpse
				fit_figure(record)
			else:
				_holder.add_child(node)
				var extent: AABB = MapProps.extent_of(node)
				node.set_meta("extent", extent)
				record["footing_extent"] = extent
				if corpse != null and not corpse.title.is_empty():
					record["label"] = RoomCorpses.words_over(node, corpse.title)
					seat_words(record, 0.0)
		shown.append(record)
		show_state(record, view)
	shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["index"]) < int(b["index"]))
	for record: Dictionary in FixtureTies.tie(contents.objects, props, used, ctx.session.readers.room_objects.fixed, shown_room):
		shown.append(record)
		show_state(record, view)
	spawned = stand_campfires(view, props, taken, spawned)
	settle_heights()
	fade()
	corpses.laid()

static func is_corpse(object: Dictionary) -> bool:
	return str(object.get("keyword", "")) == "corpse"

func placing_order(objects: Array[Dictionary]) -> Array[Dictionary]:
	var sorter: FixedObjects = ctx.session.readers.room_objects.fixed
	var ordered: Array[Dictionary] = objects.filter(func(object: Dictionary) -> bool: return bool(object.get("container", false)))
	var rank: Callable = func(object: Dictionary) -> String:
		var passing: bool = is_corpse(object) or sorter.taken_by_get_all(object)
		return "%d|%s|%06d" % [int(passing), str(object.get("line", "")), int(object.get("index", 0))]
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(rank.call(a)) < str(rank.call(b)))
	return ordered

static func is_campfire(object: Dictionary) -> bool:
	if bool(object.get("container", false)):
		return false
	return str(object.get("keyword", "")) == "campfire" or GroundItems.shown_name(object).ends_with("campfire")

static func burns(line: String) -> bool:
	return line.contains("burn") and not line.contains("embers")

static func built_campfire(props: Array[Node3D], lit: bool) -> bool:
	for prop: Node3D in props:
		if str(prop.get_meta("kind", "")) == "campfire" and (not lit or not prop.find_children("*", "FireView", true, false).is_empty()):
			return true
	return false

func stand_campfires(view: Node3D, props: Array[Node3D], taken: Array[Vector3], spawned: int) -> int:
	for object: Dictionary in contents.objects:
		if not is_campfire(object):
			continue
		var line: String = str(object.get("line", ""))
		var lit: bool = burns(line)
		if built_campfire(props, lit):
			continue
		var node := Node3D.new()
		node.name = "Campfire"
		node.add_child(MapProps.kit_piece({"piece": CAMPFIRE_PIECE, "width": CAMPFIRE_WIDTH}, view as MapRoomView))
		var slot: Dictionary = loot_slot(view, taken, spawned, props)
		spawned += 1
		var spot: Vector3 = slot["position"]
		taken.append(Vector3(spot.x, spot.z, STAND_RADIUS))
		_holder.add_child(node, true)
		var extent: AABB = MapProps.extent_of(node)
		node.set_meta("extent", extent)
		if lit:
			var laid: Array[String] = [CAMPFIRE_PIECE]
			PropLights.attach(node, laid, extent, view as MapRoomView, "")
		var record: Dictionary = {"index": int(object.get("index", -1)), "line": line, "keyword": "campfire",
			"room": shown_room, "matched": false, "padlock": null, "hidden": [], "added": [], "floor_spot": spot,
			"footing_extent": extent, "node": node}
		shown.append(record)
		show_state(record, view)
	return spawned

func settle_heights() -> void:
	if shown.is_empty():
		return
	var ground: GroundField = ctx.session.occupants.ground_field()
	var version: int = ground.shaped_version()
	if ground == _ground and version == _ground_version:
		return
	_ground = ground
	_ground_version = version
	for record: Dictionary in shown:
		if record.has("floor_spot"):
			stand_on_floor(record)

func stand_on_floor(record: Dictionary) -> void:
	var node: Node3D = record["node"]
	var parent: Node3D = node.get_parent() as Node3D
	var spot: Vector3 = record["floor_spot"]
	var world: Vector3 = _shown_view.to_global(Vector3(spot.x, 0.0, spot.z))
	var height: float = _ground.stand_y(world.x, world.z, world.y, world.y)
	var foot: Vector3 = parent.to_local(Vector3(world.x, height, world.z))
	var extent: AABB = record["footing_extent"]
	var where: Placement.Spot = Placement.spot(func(_at: Vector3) -> float: return foot.y,
		Vector2(foot.x, foot.z), -Placement.bottom_of(node, extent))
	where.box = extent
	Placement.place(node, where, Placement.Footing.STAND)
	place_ring(record, height)

func listed_corpse(object: String) -> Vector3:
	var wanted: String = object.to_lower()
	for record: Dictionary in shown:
		var node: Node3D = record["node"]
		if str(record["keyword"]) == "corpse" and not wanted.is_empty() and str(record["line"]).to_lower().contains(wanted) \
				and is_instance_valid(node) and node.is_inside_tree():
			return node.global_position
	return Vector3.INF

func fit_figure(record: Dictionary) -> void:
	var corpse: RoomCorpses.Corpse = record["corpse"]
	var figure: EntityView = corpse.view
	var box: AABB = RoomCorpses.box_of(corpse)
	record["footing_extent"] = box
	record["held"] = figure.sizing.held
	figure.set_meta("extent", AABB(box.position * figure.sizing.held, box.size * figure.sizing.held))
	RoomCorpses.show_as_thing(figure, corpse.title)
	record["label"] = figure.plate
	seat_words(record, box.end.y)

static func seat_words(record: Dictionary, top: float) -> void:
	(record["label"] as Nameplate).position.y = maxf(LABEL_HEIGHT, top + LABEL_OVER)

func refit(corpse: RoomCorpses.Corpse) -> void:
	for record: Dictionary in shown:
		if record.get("corpse") == corpse and record["node"] == corpse.view:
			fit_figure(record)
			lay_ring(record, contents.state_of(int(record["index"])).get("empty") == true)
			stand_on_floor(record)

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
			for added: Variant in record["added"]:
				if is_instance_valid(added):
					(added as Node).free()
			for hidden: Variant in record["hidden"]:
				if is_instance_valid(hidden):
					(hidden as Node3D).visible = true
		elif not node is EntityView:
			(node as Node).free()
	shown.clear()
	_ground = null
	_ground_version = -1

func _take_footprints(view: Node3D, props: Array[Node3D], taken: Array[Vector3]) -> void:
	if view is MapRoomView:
		taken.append_array(PropSlots.occupied(view as MapRoomView))
	for prop: Node3D in props:
		taken.append_array(FigureFloor.placed_footprints(prop))

func loot_slot(view: Node3D, taken: Array[Vector3], order: int, props: Array[Node3D]) -> Dictionary:
	var anchors: Dictionary = view.get("anchors") if "anchors" in view else {}
	var loot: Dictionary = anchors.get("spot:loot", {})
	if bool(loot.get("by_hand", false)):
		var yaw: float = Compass.yaw_of(float(loot.get("facing", 180.0)))
		var aside: Vector3 = Basis(Vector3.UP, yaw) * Vector3.RIGHT
		var step: float = LOOT_SPACING * floorf((order + 1) / 2.0) * (1.0 if order % 2 == 1 else -1.0)
		return {"position": WayShape.point(loot) + aside * step, "yaw": yaw}
	if order == 0:
		_take_footprints(view, props, taken)
	var viewer: Vector3 = Vector3.ZERO
	var candidates: Array[Dictionary] = []
	var half: float = Grid.SIZE / 2.0
	for side: int in range(4):
		var normal: Vector3 = NORMALS[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var boundary: Dictionary = _boundary(side)
		if str(boundary.get("kind", "stone")) == "none":
			continue
		var doorway: bool = bool(boundary.get("opening", false))
		for offset: float in WALL_OFFSETS:
			if doorway and is_zero_approx(offset):
				continue
			var point: Vector3 = normal * (half - WALL_INSET) + tangent * offset
			candidates.append({"position": point, "yaw": PropSlots.facing(-normal),
				"ahead": (point - viewer).normalized().dot(AHEAD), "order": candidates.size()})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(float(a["ahead"]), float(b["ahead"])):
			return float(a["ahead"]) > float(b["ahead"])
		return int(a["order"]) < int(b["order"]))
	for candidate: Dictionary in candidates:
		var point: Vector3 = candidate["position"]
		if not RoomSpots.in_view(viewer, AHEAD, point):
			continue
		if view is MapRoomView and RoomExits.in_stairwell(view as MapRoomView, point, STAND_RADIUS):
			continue
		if not PropSlots.unoccupied(point, STAND_RADIUS, taken):
			continue
		return candidate
	var far: Vector3 = RoomSpots.far_spot(viewer, AHEAD, Rect2(-half, -half, Grid.SIZE, Grid.SIZE),
		LOOT_SPACING * float(order))
	far = _open_spot(view, viewer, AHEAD, Vector3(far.x, 0.0, far.z), taken, props)
	var back: Vector3 = viewer - far
	return {"position": far, "yaw": PropSlots.facing(back) if back.length() > 0.01 else 0.0}

func _open_spot(view: Node3D, viewer: Vector3, ahead: Vector3, far: Vector3, taken: Array[Vector3],
		props: Array[Node3D]) -> Vector3:
	var standing: Array[Vector3] = []
	for prop: Node3D in props:
		standing.append_array(FigureFloor.placed_footprints(prop))
	var aside := Vector3(-ahead.z, 0.0, ahead.x) * LOOT_SPACING
	var edge: float = Grid.SIZE / 2.0 - WALL_INSET
	for blockers: Array[Vector3] in [taken, standing]:
		for share: float in FAR_SHARES:
			for step: int in FAR_STEPS:
				var point: Vector3 = viewer.lerp(far, share) + aside * step
				point = point.clamp(Vector3(-edge, 0.0, -edge), Vector3(edge, 0.0, edge))
				if view is MapRoomView and RoomExits.in_stairwell(view as MapRoomView, point, STAND_RADIUS):
					continue
				if PropSlots.unoccupied(point, STAND_RADIUS, blockers):
					return point
	return far

func _boundary(side: int) -> Dictionary:
	var catalogue: MapCatalogue = ctx.map.catalogue() if ctx != null else null
	var overlay: MapOverlay = ctx.map.overlay() if ctx != null else null
	if catalogue == null or overlay == null or not catalogue.room_table.has(shown_room):
		return {"kind": "stone", "opening": false}
	return KnownExits.closure_on(catalogue, shown_room, side)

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
		CHEST_HEIGHT, view)
	if chest != null:
		chest.name = "Chest"
		node.add_child(chest)
	return node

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

static func model_mesh(model: String) -> Mesh:
	if model == "Chest_Closed":
		return NatureMeshes.mesh("chest_wooden")
	var path: String = MODELS % model
	if not ResourceLoader.exists(path):
		return null
	return ModelMeshes.of("container|" + model, func() -> Mesh:
		var root: Node3D = KitLoad.scene(path).instantiate()
		var mesh: Mesh = NatureMeshes.merged_mesh(root)
		root.free()
		return mesh)

func show_state(record: Dictionary, view: Node3D) -> void:
	var node: Node3D = record["node"]
	var state: Dictionary = contents.state_of(int(record["index"]))
	var open: bool = state.get("open") == true
	if bool(record["matched"]) and open and _is_chest(record):
		var extent: AABB = node.get_meta("extent", AABB())
		var lid: MeshInstance3D = model_instance("Chest_Open", maxf(extent.size.y, 0.1), view)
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
			if record.has("floor_spot"):
				record["footing_extent"] = lid.transform * lid.get_aabb()
	if (state.get("locked") == true or state.get("pickproof") == true) and not open:
		var padlock: MeshInstance3D = padlock_for(node, state.get("pickproof") == true)
		if padlock != null:
			node.add_child(padlock)
			record["padlock"] = padlock
			if bool(record["matched"]):
				(record["added"] as Array).append(padlock)
	lay_ring(record, state.get("empty") == true)
	if not record.has("floor_spot"):
		place_ring(record, node.global_position.y)

func lay_ring(record: Dictionary, empty: bool) -> void:
	var node: Node3D = record["node"]
	if is_instance_valid(record.get("ring")):
		(record["ring"] as Node).free()
	if str(record["keyword"]) == "corpse":
		return
	var extent: AABB = node.get_meta("extent", AABB(Vector3(-0.4, 0.0, -0.4), Vector3(0.8, 0.8, 0.8)))
	var reach: float = maxf(extent.size.x, extent.size.z) * 0.5 * maxf(node.scale.x, 0.01)
	var strength: float = EMPTY_STRENGTH if empty else RING_STRENGTH
	var ring: MeshInstance3D = ring_piece(reach + RING_MARGIN, strength)
	DrawReach.none(ring)
	_holder.add_child(ring)
	record["ring"] = ring

func place_ring(record: Dictionary, height: float) -> void:
	var node: Node3D = record["node"]
	var ring: MeshInstance3D = record.get("ring") as MeshInstance3D
	if not is_instance_valid(ring):
		return
	var extent: AABB = node.get_meta("extent", AABB())
	var centre: Vector3 = node.to_global(extent.get_center())
	ring.global_position = Vector3(centre.x, height + RING_LIFT, centre.z)

func _is_chest(record: Dictionary) -> bool:
	if str(record["keyword"]) in CHEST_WORDS:
		return true
	var node: Node3D = record["node"]
	return str(node.get_meta("kind", "")) == "chest"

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
	padlock.material_override = MaterialLibrary.standard(DARK_IRON if pickproof else LOCK_COLOUR, 0.45, 0, 0.6)
	DrawReach.none(padlock)
	padlock.set_meta("pickproof", pickproof)
	return padlock

func fade() -> void:
	if shown.is_empty():
		return
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null and ctx != null and ctx.body.rig != null:
		camera = ctx.body.rig.camera
	if camera == null:
		return
	for record: Dictionary in shown:
		var node: Node3D = record["node"]
		var scale_x: float = node.scale.x
		ReadableSize.hold_stand_in(camera, record)
		if record.has("floor_spot") and not is_equal_approx(node.scale.x, scale_x):
			stand_on_floor(record)
		var ring: MeshInstance3D = record.get("ring") as MeshInstance3D
		if not is_instance_valid(ring):
			continue
		var alpha: float = ring_alpha(camera, ring.global_position)
		shine(ring, alpha)
		ring.visible = alpha > 0.02

static func ring_alpha(camera: Camera3D, at: Vector3) -> float:
	var reach: float = camera.global_position.distance_to(at)
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		reach = camera.size
	return 1.0 - clampf((reach - FADE_NEAR) / maxf(FADE_FAR - FADE_NEAR, 0.001), 0.0, 1.0)

func pick(point: Vector2) -> Dictionary:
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

func index_at(point: Vector2) -> int:
	if ctx == null or shown_room != ctx.body.room() or not belongs():
		return -1
	var record: Dictionary = pick(point)
	return int(record["index"]) if not record.is_empty() else -1

func fallen_at(point: Vector2) -> Dictionary:
	if ctx == null or ctx.session.occupants == null:
		return {}
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return {}
	var occupants: RoomOccupants = ctx.session.occupants
	var newer: int = 0
	for at: int in range(occupants.corpses.here.size() - 1, -1, -1):
		var corpse: RoomCorpses.Corpse = occupants.corpses.here[at]
		if corpse.listed:
			continue
		newer += 1
		var figure: EntityView = corpse.body()
		if figure == null or figure == occupants.player or not figure.is_visible_in_tree() or occupants.id_of(figure) >= 0:
			continue
		var box: AABB = RoomCorpses.box_of(corpse)
		var held: float = figure.sizing.held
		var drawn: Rect2 = PropTooltip.screen_rect(camera, figure.global_transform, AABB(box.position * held, box.size * held))
		if drawn.has_area() and drawn.grow(PropTooltip.SLACK).has_point(point):
			return {"word": "corpse" if newer == 1 else "%d.corpse" % newer, "title": "corpse of %s" % corpse.title}
	return {}

func node_of(index: int) -> Node3D:
	for record: Dictionary in shown:
		if int(record.get("index", -1)) == index:
			return record.get("node") as Node3D
	return null

func screen_rect_of(index: int, camera: Camera3D) -> Rect2:
	for record: Dictionary in shown:
		var node: Node3D = record.get("node") as Node3D
		if int(record["index"]) == index and is_instance_valid(node) and node.has_meta("extent") and camera != null:
			return PropTooltip.screen_rect(camera, node.global_transform, node.get_meta("extent"))
	return Rect2()

func driving() -> bool:
	return ctx != null and ctx.sink().driving()

func verbs_at(index: int) -> Array[Dictionary]:
	return SubjectVerbs.container(contents.object_at(index), contents.looked_into(index), target_of(index), ctx.session.readers.classifier(), driving())

static func menu_entries(sorter: ItemClassifier, object: Dictionary, looked: Dictionary = {}, target: String = "", is_driving: bool = true) -> Array:
	var entries: Array = [["-", GroundItems.shown_name(object).left(60)]]
	var named: String = target
	for field: String in ["target", "keyword"]:
		if named.is_empty() and object.get(field) != null:
			named = str(object[field])
	for verb: Dictionary in SubjectVerbs.container(object, looked, named, sorter, is_driving):
		if verb["id"] == &"get_item" and int(verb["item"]) >= SubjectVerbs.MENU_GETS:
			continue
		if bool(verb.get("late", false)) and entries.slice(1).all(func(entry: Array) -> bool: return str(entry[0]) != "-"):
			entries.append(["-"])
		entries.append([verb["text"], menu_id(verb), not bool(verb["enabled"])])
	return entries

static func menu_id(verb: Dictionary) -> int:
	if verb["id"] == &"get_item":
		return ID_ITEMS + int(verb["item"])
	return int(MENU_IDS[verb["id"]])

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

func reach() -> void:
	reaches += 1
	var actor: EntityView = ctx.body.actor if ctx != null else null
	if actor != null:
		actor.actions.act(ACTION)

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
