# tier: map
extends "res://tests/test_support.gd"

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const LandSignatures = preload("res://tools/land_signatures.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

const SAMPLES: int = 4
const SHOWN_MOST: int = 12

var failed: bool = false
var layout: MapLayout
var inputs: LandInputsFile
var roots: Dictionary[StringName, LocalSpaceRoot] = {}
var hidden: Dictionary[String, StringName] = {}
var ground_rects: Array[Rect2] = []
var shell_plates: Array[Rect2] = []

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		print("drawn_ground_smoke: no --map, nothing to judge")
		end_test(0)
		return
	var world: Dictionary = LandSignatures.load_world(map_path, HeadlessWorld.layers())
	check(not world.has("error"), "The map loads: %s" % world.get("error", ""))
	if world.has("error"):
		end_test(1)
		return
	var catalogue: MapCatalogue = world["catalogue"]
	layout = catalogue.layout
	var surface: WorldSurfaceScript = world["surface"]
	if surface != null and MapBake.fits(surface, catalogue):
		inputs = LandInputsFile.new()
		var refused: String = inputs.read_in(surface.bake_dir)
		check(refused.is_empty(), "The world's land inputs open: %s" % refused)
		if not refused.is_empty():
			end_test(1)
			return
	var holder := Node3D.new()
	get_root().add_child(holder)
	stand_shells(catalogue, world["overlay"], holder)
	print("drawn_ground_smoke: %d rooms the land holds until their floor draws (a house model may stand over them)"
		% (held_in(MapLayout.WORLD).size()))
	for state: String in ["shells standing", "body under every shell"]:
		var standing: bool = state == "shells standing"
		for root: LocalSpaceRoot in roots.values():
			root.apply_shell("" if standing else first_room(root))
		gather_drawers()
		for floors: bool in [false, true]:
			var told: String = "%s, %s" % [state, "every held floor drawn" if floors else "house models standing over the body outside"]
			var world_points: int = world_holes(standing, floors, told)
			check(world_points == 0, "World, %s: no point of the land is cut with nothing drawn in it: %d points" % [told, world_points])
			var frame_points: int = frame_holes(standing, floors, told)
			check(frame_points == 0, "Frames, %s: no point of a footprint the surround gives way to is left with nothing drawn: %d points" % [told, frame_points])
	holder.free()
	print("drawn_ground_smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func stand_shells(catalogue: MapCatalogue, overlay: MapOverlay, holder: Node3D) -> void:
	for space: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(space)
		if not LocalSpaceRoot.shelled(record, str(record.get("display", ""))):
			continue
		var root := LocalSpaceRoot.new()
		holder.add_child(root)
		root.configure(catalogue, overlay, space, null, Vector3i.ZERO, record.get("parent", MapLayout.WORLD))
		if root.shell == null:
			holder.remove_child(root)
			root.free()
			continue
		roots[space] = root
		for id: String in root.wanted:
			hidden[id] = space
	print("drawn_ground_smoke: %d places stand a model over their rooms (%d rooms under them)" % [roots.size(), hidden.size()])

static func first_room(root: LocalSpaceRoot) -> String:
	return root.wanted[0] if not root.wanted.is_empty() else ""

func gather_drawers() -> void:
	ground_rects.clear()
	shell_plates.clear()
	for root: LocalSpaceRoot in roots.values():
		for node: Node in root.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.mesh == null or not mesh.is_visible_in_tree():
				continue
			if root.ground != null and root.ground.is_ancestor_of(mesh):
				ground_rects.append(plan_rect(mesh))
			elif root.shell != null and root.shell.is_ancestor_of(mesh) and mesh.get_aabb().size.y < 0.01:
				shell_plates.append(plan_rect(mesh))

static func plan_rect(mesh: MeshInstance3D) -> Rect2:
	var box: AABB = mesh.global_transform * mesh.get_aabb()
	return Rect2(box.position.x / Grid.SIZE, -box.end.z / Grid.SIZE, box.size.x / Grid.SIZE, box.size.z / Grid.SIZE)

func plate_drawn(id: String, standing: bool) -> bool:
	return not (standing and hidden.has(id))

func held_in(frame: StringName) -> Dictionary[String, bool]:
	if inputs == null:
		var none: Dictionary[String, bool] = {}
		return none
	return inputs.held_in(frame)

func held_plate_drawn(id: String, held: Dictionary[String, bool], standing: bool, floors: bool) -> bool:
	return plate_drawn(id, standing) and (floors or not held.has(id))

func world_plate_drawn(id: String, standing: bool, floors: bool) -> bool:
	return held_plate_drawn(id, held_in(MapLayout.WORLD), standing, floors)

func left_in(frame: StringName, standing: bool, floors: bool) -> Dictionary[String, bool]:
	var held: Dictionary[String, bool] = held_in(frame)
	var floor_drawn: Callable = func(id: String) -> bool: return held_plate_drawn(id, held, standing, floors)
	var left: Dictionary[String, bool] = {}
	for id: String in held:
		if GroundTextures.left_to_land(false, held, id, floor_drawn):
			left[id] = true
	return left

func detail_cuts(plates: Dictionary[String, Rect2], standing: bool, floors: bool) -> Array[Rect2]:
	var cuts: Array[Rect2] = []
	var held: Dictionary[String, bool] = held_in(MapLayout.WORLD)
	var floor_drawn: Callable = func(id: String) -> bool: return world_plate_drawn(id, standing, floors)
	for id: String in held:
		if plates.has(id) and not GroundTextures.left_to_land(layout.ground.land_draws(id), held, id, floor_drawn):
			cuts.append(plates[id])
	return cuts

static func points_of(cell: Vector3i) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for j: int in range(SAMPLES):
		for i: int in range(SAMPLES):
			found.append(Vector2(cell.x - 0.5 + (i + 0.5) / SAMPLES, cell.y - 0.5 + (j + 0.5) / SAMPLES))
	return found

func cut_at(owned: Image, detail: Array[Rect2], point: Vector2) -> bool:
	var cell := Vector2i(roundi(point.x) - inputs.west, inputs.north - roundi(point.y))
	if cell.x >= 0 and cell.y >= 0 and cell.x < inputs.width and cell.y < inputs.height and owned.get_pixelv(cell).r8 == 0:
		return true
	return inside_any(inputs.plate_cuts, point) or inside_any(detail, point)

static func inside_any(rects: Array[Rect2], point: Vector2) -> bool:
	for rect: Rect2 in rects:
		if rect.grow(MapLayout.RECT_EPSILON).has_point(point):
			return true
	return false

func world_holes(standing: bool, floors: bool, state: String) -> int:
	if layout.ground == null or not layout.ground.owns_any():
		print("drawn_ground_smoke: no solved land; the world part not judged")
		return 0
	check(inputs != null, "A world whose land owns cells has its land inputs")
	if inputs == null:
		return 1
	var plates: Dictionary[String, Rect2] = layout.ground.plate_rects()
	var owned: Image = inputs.owned()
	var detail: Array[Rect2] = detail_cuts(plates, standing, floors)
	var drawn: Array[Rect2] = []
	for id: String in plates:
		if world_plate_drawn(id, standing, floors):
			drawn.append(plates[id])
	var seen: Dictionary = {}
	var points: int = 0
	var shell_only: int = 0
	var shown: int = 0
	for id: String in plates:
		for cell: Vector3i in RectIndex.rect_cells(plates[id], 0):
			if seen.has(cell) or not layout.ground.owns(Vector2i(cell.x, cell.y)):
				continue
			seen[cell] = true
			var holes: int = 0
			for point: Vector2 in points_of(cell):
				if not cut_at(owned, detail, point) or inside_any(drawn, point) or inside_any(ground_rects, point):
					continue
				holes += 1
				shell_only += int(inside_any(shell_plates, point))
			if holes > 0:
				points += holes
				if shown < SHOWN_MOST:
					shown += 1
					print("drawn_ground_smoke: HOLE world (%s) room %s cell %d,%d: %d of %d points (under %s)" % [state, id, cell.x, cell.y,
						holes, SAMPLES * SAMPLES, hidden.get(id, "held until its floor draws" if held_in(MapLayout.WORLD).has(id) else "no shell")])
	print("drawn_ground_smoke: world (%s): %d cells of the land under plates, %d points cut with nothing drawn, %d of them only under a shell's flat plate"
		% [state, seen.size(), points, shell_only])
	return points

func frame_holes(standing: bool, floors: bool, state: String) -> int:
	var points: int = 0
	var shell_only: int = 0
	var cells: int = 0
	var shown: int = 0
	for frame: StringName in SpaceRead.space_ids(layout):
		if not FrameLandFile.has(layout.catalogue(), frame):
			continue
		var claims: Dictionary = SpaceRead.footprints(layout, frame)
		var held: Dictionary[String, bool] = held_in(frame)
		var left: Dictionary[String, bool] = left_in(frame, standing, floors)
		for cell: Vector3i in claims:
			var claimed := StringName(str(claims[cell]))
			var inside: StringName = &"" if standing else claimed
			var cuts: Array[Rect2] = InstanceSurround.claimed_cut(layout, frame, cell, claimed, inside, left)
			if cuts.is_empty():
				continue
			var drawn: Array[Rect2] = []
			var standing_here: bool = false
			for id: String in layout.rooms_at(frame, cell):
				var plate: Rect2 = layout.ground.plate_rect(id)
				if not plate.has_area():
					continue
				standing_here = standing_here or layout.space_of(id) == claimed
				if held_plate_drawn(id, held, standing, floors):
					drawn.append(plate)
			if not standing_here:
				continue
			cells += 1
			var holes: int = 0
			for point: Vector2 in points_of(cell):
				if not inside_any(cuts, point) or inside_any(drawn, point):
					continue
				holes += 1
				shell_only += int(inside_any(shell_plates, point))
			if holes > 0:
				points += holes
				if shown < SHOWN_MOST:
					shown += 1
					print("drawn_ground_smoke: HOLE frame (%s) %s footprint %s cell %d,%d,%d: %d of %d points" % [state, frame, claimed,
						cell.x, cell.y, cell.z, holes, SAMPLES * SAMPLES])
	print("drawn_ground_smoke: frames (%s): %d footprint cells with their rooms standing, %d points cut with nothing drawn, %d of them only under a shell's flat plate"
		% [state, cells, points, shell_only])
	return points
