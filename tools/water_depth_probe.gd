# ticket: FIX.45
extends SceneTree

# How deep the player's figure stands in a room's water (FIX.45, the user's live test 2026-10-03: in A Gravel-bedded
# Creek, #5939, the figure "stands sunk in water up to the head"). On the real map through the explorer as the game
# runs it: the body is put in each room asked, and once it stands still this prints, with the source of each, the
# room's floor (the view's y), the ground drawn under the feet (TerrainSurface triangles, which in a room of water are
# its surface), app.window.shaped.surface_at(), the land and the layout's numbers behind the floor, how the figure is in the
# water (walker.room_water(), EntityView.water, swims(), the depth it is lowered by), and its feet, hips and head.
#
#   ./run.sh --headless --script tools/water_depth_probe.gd -- --map=/path/to/adra.xml [--rooms=5939,...]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Probe = preload("res://tools/figures_ground_probe.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

const ROOMS: Array[String] = ["5939"]

var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(2)
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	if HeadlessWorld.argument("pools") == "1":
		var found: PackedStringArray = []
		for id: String in app.catalogue.rooms:
			if app.catalogue.field(id, "terrain", "") in Vocab.terrain("open_water") and WaterRooms.pool_shape(app.catalogue, app.overlay, id) != Vector4.ZERO:
				found.append("%s %s %s" % [id, app.catalogue.field(id, "name", ""), str(WaterRooms.pool_shape(app.catalogue, app.overlay, id).x)])
		print("lone rooms of open water (pool 1, run 2): %d\n  %s" % [found.size(), "\n  ".join(found)])
	var rooms: Array[String] = []
	for id: String in HeadlessWorld.argument("rooms", ",".join(ROOMS)).split(",", false):
		rooms.append(id)
	for row: Dictionary in await survey(self, app, rooms):
		print(describe(row))
	quit(0)

## Every room of `rooms`: the body put there and measured once it stands still; one row of numbers each.
static func survey(tree: SceneTree, explorer: Node3D, rooms: Array[String]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in rooms:
		if not explorer.catalogue.rooms.has(id):
			push_warning("water_depth_probe: no room %s on this map" % id)
			continue
		explorer.navigator.request_room(id, true)
		await Probe.settle(tree, explorer)
		await Probe.still(tree, explorer)
		# The body settles into the water over EntityView.FLOAT_SECONDS.
		await tree.create_timer(EntityView.FLOAT_SECONDS + 0.3).timeout
		out.append(measure(explorer, id, await drawn_bones(tree, explorer.actor)))
		if explorer.actor.swims():
			explorer.actor.actions.play("walk")
			await tree.create_timer(EntityView.FLOAT_SECONDS + 0.3).timeout
			var moving: Dictionary = measure(explorer, id, await drawn_bones(tree, explorer.actor))
			moving["name"] = str(moving["name"]) + " [swimming along]"
			out.append(moving)
			explorer.actor.actions.play("idle")
			await tree.create_timer(EntityView.FLOAT_SECONDS + 0.3).timeout
	return out

## The numbers for the body in room `id`; its head, hips and shoulders from `bones` where given (drawn_bones()).
static func measure(explorer: Node3D, id: String, bones: Dictionary = {}) -> Dictionary:
	var layout: MapLayout = explorer.catalogue.layout
	var body: EntityView = explorer.actor
	var view: MapRoomView = explorer.window.view_of(id)
	var feet: Vector3 = body.global_position
	var row: Dictionary = {"room": id, "name": explorer.catalogue.field(id, "name", ""),
		"terrain": layout.terrain_of(id), "feet": feet.y, "body_room": explorer.body_view.body_room}
	row["water_kind"] = explorer.walker.room_water(id)
	row["figure_water"] = body.water
	row["swims"] = body.swims()
	row["float"] = body.float_offset
	row["height"] = body._height
	row["floor"] = view.global_position.y if view != null else NAN
	var drawn: Dictionary = Probe.drawn_ground(explorer, feet, {}, {}, 20.0)
	row["drawn"] = drawn["height"]
	row["drawn_room"] = drawn["room"]
	row["surface_at"] = explorer.window.shaped.surface_at(feet, NAN)
	row["ground_at"] = float(explorer.walker.ground_field().surface(feet.x, feet.z, feet.y).get("ground_y", NAN))
	row["surface_of"] = layout.ground.ground_under(id)
	row["elevation"] = layout.ground.raise_of(id)
	row["land"] = layout.ground.at_cell(layout.cell_of(id))
	row["water_level"] = MapElevation.water_level(layout, id)
	row["under_bridge"] = LayoutLand.under_bridge(layout, id)
	row["bridge"] = view.bridge if view != null else false
	row.merge(bones if not bones.is_empty() else bone_heights(body))
	row["clip"] = "" if body.animator == null else str(body.animator.current_animation if not str(body.animator.current_animation).is_empty() else body.animator.assigned_animation)
	row["model_y"] = body.model_y
	row["model_at"] = body.model.position.y if body.model != null else NAN
	var top: float = -INF
	for found: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		if mesh.mesh != null and mesh.is_visible_in_tree() and mesh != body.plate:
			var box: AABB = mesh.global_transform * mesh.get_aabb()
			top = maxf(top, box.end.y)
	row["mesh_top"] = top
	row["local"] = view.to_local(feet) if view != null else Vector3.ZERO
	if body.skeleton != null and HeadlessWorld.argument("bones") == "1":
		var skeleton: Skeleton3D = body.skeleton
		var names: PackedStringArray = []
		for bone: int in range(skeleton.get_bone_count()):
			names.append("%s %.2f" % [skeleton.get_bone_name(bone), (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin.y - feet.y - body.float_offset])
		print("bones over the feet, unlowered: ", ", ".join(names))
	return row

## The world heights of the body's head, hips and shoulders bones as drawn: read in the skeleton's
## skeleton_updated, after its modifiers. Read at any other time, a retargeted body's bones are as the
## retarget left them, the hips at rest, before RetargetedBody's HipMotion carries the clip's hips over:
## treading water that read the head 1.4 over where it was drawn (FIX.228). bone_heights() where the
## body has no skeleton of its own, or none updates within a few frames.
static func drawn_bones(tree: SceneTree, body: EntityView) -> Dictionary:
	var skeleton: Skeleton3D = body.skeleton
	if skeleton == null:
		return bone_heights(body)
	var read: Dictionary = {}
	var take := func() -> void:
		read.merge(bone_heights(body))
	skeleton.skeleton_updated.connect(take, CONNECT_ONE_SHOT)
	for frame: int in range(5):
		await tree.process_frame
		if not read.is_empty():
			return read
	if skeleton.skeleton_updated.is_connected(take):
		skeleton.skeleton_updated.disconnect(take)
	return bone_heights(body)

## The world heights of the body's head and hips bones, NAN where it has none, as the bones stand when asked
## (drawn_bones() for the pose as drawn).
static func bone_heights(body: EntityView) -> Dictionary:
	var result: Dictionary = {"head": NAN, "hips": NAN, "shoulders": NAN}
	var skeletons: Array[Node] = body.find_children("*", "Skeleton3D", true, false)
	if body.skeleton != null:
		skeletons.push_front(body.skeleton)
	for found: Node in skeletons:
		var skeleton := found as Skeleton3D
		for pair: Array in [["head", "Head"], ["hips", "Hips"], ["shoulders", "LeftShoulder"]]:
			var bone: int = skeleton.find_bone(pair[1])
			if bone >= 0 and is_nan(float(result[pair[0]])):
				result[pair[0]] = (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin.y
	return result

static func describe(row: Dictionary) -> String:
	return ("room %s %s (%s): body in %s, water '%s' (figure '%s', swims %s, lowered %.2f of height %.2f)\n" +
		"  floor (view y) %.3f; drawn ground/water surface %.3f (%s); surface_at %.3f; GroundField %.3f\n" +
		"  layout: land %.3f, surface_of %.3f, elevation %.3f, water_level %s, under bridge %s, bridge %s\n" +
		"  figure: feet %.3f, hips %.3f, head %.3f; head over the surface %+.3f, feet %+.3f\n" +
		"  clip %s, model y %.3f (built at %.3f), the meshes' top %.3f, local %s") % [
		row["room"], row["name"], row["terrain"], row["body_room"], row["water_kind"], row["figure_water"], row["swims"],
		row["float"], row["height"], row["floor"], row["drawn"], row["drawn_room"], row["surface_at"], row["ground_at"],
		row["land"], row["surface_of"], row["elevation"], row["water_level"], str(row["under_bridge"]),
		row["bridge"], row["feet"], row["hips"], row["head"], float(row["head"]) - float(row["drawn"]),
		float(row["feet"]) - float(row["drawn"]), row["clip"], row["model_at"], row["model_y"], row["mesh_top"], str(row["local"])]
