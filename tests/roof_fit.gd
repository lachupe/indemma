extends RefCounted
## Every lid standing in the built window, the window's own and each miniature's (LocalSpaceRoot.roofs), measured
## against the rooms it covers as they are drawn (TODO FIX.75, MAPEDIT.14). Used by tests/buildings_smoke.gd.
##
## Per lid, in the world's units: the box of its roof pieces (the board under the eaves left out) against the box of
## its covered rooms' floors, side by side, and its eave line against the top of the tallest wall built round those
## rooms. A side is `short` where the lid ends inside the rooms' box, `over` where it reaches further out than an eave
## does; the lid `floats` where its eaves stand more than FLOAT over the walls' top, and is `sunk` where they stand
## under it. All in the lid's own units (a miniature's lid is drawn at the miniature's scale, and stretched with it).

## How far inside its rooms' edge a lid may end, and how far past an eave it may reach.
const SHORT: float = 0.3
const OVER: float = 0.6
## How far over the tallest wall the eaves may stand (MapRoof.CLEARANCE and the arch over a doorway), and under it.
const FLOAT: float = 0.8
const SUNK: float = 0.05

## One record per lid with any covered room built: {"key", "space", "anchor", "name", "scale", "rooms", "sides"
## (west, north, east, south: the lid's edge past the rooms' edge, outward positive, in the lid's units), "gap" (eaves
## over the walls' top, in the lid's units; NAN with no wall), "faults": [String]}.
static func measure(window: MapWindow, catalogue: MapCatalogue) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for key: String in window.roofing.roofs:
		var one: Dictionary = measure_lid(window, catalogue, window.roofing.roofs[key], key, "")
		if not one.is_empty():
			found.append(one)
	for space: StringName in window.local_spaces.space_roots:
		var root: LocalSpaceRoot = window.local_spaces.space_roots[space]
		if not root.visible:
			continue
		for key: String in root.roofs:
			var one: Dictionary = measure_lid(window, catalogue, root.roofs[key], key, str(space))
			if not one.is_empty():
				found.append(one)
	return found

static func measure_lid(window: MapWindow, catalogue: MapCatalogue, roof: MapRoof, key: String, space: String) -> Dictionary:
	if roof.pieces.is_empty() or roof.covering == "turf" or not roof.is_visible_in_tree():
		return {}
	var lid := AABB()
	var first: bool = true
	for piece: MeshInstance3D in roof.pieces:
		if piece == roof.fascia or piece.mesh == null:
			continue
		var box: AABB = piece.global_transform * piece.mesh.get_aabb()
		lid = box if first else lid.merge(box)
		first = false
	if first:
		return {}
	var floors := AABB()
	var walls_top: float = -INF
	var built: Array[String] = []
	var half: float = Grid.SIZE * 0.5
	var bake := RoomBuild.new(catalogue, window.overlay)     # the views drop theirs once built
	for i: int in range(mini(roof.rooms.size(), roof.cells.size())):
		if not roof.cells[i] in roof.covered_cells:
			continue
		var view: MapRoomView = window.view_of(roof.rooms[i])
		if view == null or not view.is_visible_in_tree():
			continue
		var floor_box: AABB = view.global_transform * AABB(Vector3(-half, 0.0, -half), Vector3(Grid.SIZE, 0.0, Grid.SIZE))
		floors = floor_box if built.is_empty() else floors.merge(floor_box)
		built.append(roof.rooms[i])
		for shell: Node3D in view.wall_shells:
			for child: Node in shell.find_children("*", "MeshInstance3D", true, false):
				var mesh_view := child as MeshInstance3D
				# Not what stands on the wall for the room across (a higher floor's wall, a risen neighbour's courses:
				# MapRoof.over_face()), which the lid does not go by.
				if mesh_view.mesh != null and not MapRoof.over_face(mesh_view, shell):
					walls_top = maxf(walls_top, (mesh_view.global_transform * mesh_view.mesh.get_aabb()).end.y)
		# A wall the bake draws (SideDraw) is the side's height too, as the roof takes it (RoomSides.side_top(); FEAT.67 S4b B6: a city's rooms).
		for side: int in range(Grid.SIDES.size()):
			var baked: float = bake.wall_top_by_bake(view.id, side)
			if baked > 0.0:
				walls_top = maxf(walls_top, (view.global_transform * Vector3(0.0, baked, 0.0)).y)
	# Only a lid with every room it covers built: a building reaching past the window's edge is not measured.
	if built.is_empty() or built.size() != roof.covered_cells.size():
		return {}
	# A miniature stretched to fill its footprint is longer one way than the other, its walls and its eaves with it:
	# each side in the lid's own units that way.
	var drawn: Vector3 = roof.global_transform.basis.get_scale()
	var scale: float = maxf(drawn.y, 0.001)
	var sides: Array[float] = [
		(floors.position.x - lid.position.x) / maxf(drawn.x, 0.001), (floors.position.z - lid.position.z) / maxf(drawn.z, 0.001),
		(lid.end.x - floors.end.x) / maxf(drawn.x, 0.001), (lid.end.z - floors.end.z) / maxf(drawn.z, 0.001)]
	var eaves: float = (roof.global_transform * Vector3(0.0, roof.base, 0.0)).y
	var gap: float = NAN if walls_top == -INF else (eaves - walls_top) / scale
	var faults: Array[String] = []
	for side: int in range(4):
		if sides[side] < -SHORT:
			faults.append("short %s %.2f" % [Grid.SIDES[side], -sides[side]])
		elif sides[side] > MapRoof.EAVE + OVER:
			faults.append("over %s %.2f" % [Grid.SIDES[side], sides[side]])
	if not is_nan(gap) and gap > FLOAT:
		faults.append("floats %.2f" % gap)
	elif not is_nan(gap) and gap < -SUNK:
		faults.append("sunk %.2f" % -gap)
	return {"key": key, "space": space, "anchor": roof.anchor_id,
		"name": str((catalogue.rooms.get(roof.anchor_id, {}) as Dictionary).get("name", "")), "scale": scale,
		"rooms": built, "sides": sides, "gap": gap, "faults": faults, "base": roof.base, "covering": roof.covering,
		"walls": NAN if walls_top == -INF else (walls_top - floors.position.y) / scale}

static func line(one: Dictionary) -> String:
	var sides: Array = one["sides"]
	return "%s %s [%s] x%.2f rooms %s  W %.2f N %.2f E %.2f S %.2f  gap %.2f base %.2f walls %.2f %s  %s" % [one["anchor"], one["name"], one["space"],
		one["scale"], one["rooms"], sides[0], sides[1], sides[2], sides[3], one["gap"], one["base"], one["walls"], one["covering"], one["faults"]]
