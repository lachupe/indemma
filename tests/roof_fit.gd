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
const FLOAT: float = 0.1
const SUNK: float = 0.05
const WALL: int = 1
const GROUND_WALL: int = 2
const PLINTH: int = 4
const ROOF_GABLE: int = 8
const ROOF_PARAPET: int = 16
const ROOF_PLANE: int = 32
const CELL: float = 200.0
const MISSING: Vector3i = Vector3i(2147483647, 2147483647, 2147483647)

## One record per lid with any covered room built: {"key", "space", "anchor", "name", "scale", "rooms", "sides"
## (west, north, east, south: the lid's edge past the rooms' edge, outward positive, in the lid's units; a planned elven lid's in its pieces' own), "gap" (eaves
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
			var one: Dictionary = home_lid(catalogue, root, root.roofs[key], key) if SpaceSchema.legend_house(root.record) \
					else measure_lid(window, catalogue, root.roofs[key], key, str(space))
			if not one.is_empty():
				found.append(one)
	settle_bare(found)
	return found

static func lid_box(roof: MapRoof) -> AABB:
	var lid := AABB()
	var first: bool = true
	for piece: MeshInstance3D in roof.pieces:
		if piece == roof.fascia or piece.mesh == null or roof.label_of(piece) == HouseKitCrown.ANNEX:
			continue
		var box: AABB = piece.global_transform * piece.mesh.get_aabb()
		lid = box if first else lid.merge(box)
		first = false
	return lid

static func home_lid(catalogue: MapCatalogue, root: LocalSpaceRoot, roof: MapRoof, key: String) -> Dictionary:
	var lid: AABB = lid_box(roof)
	if roof.pieces.is_empty() or not roof.is_visible_in_tree() or not lid.has_surface():
		return {}
	return {"key": key, "space": str(root.space), "anchor": roof.anchor_id, "home": true, "lid": lid, "span": roof.global_transform.basis.get_scale(),
		"stand": FootRead.footprint_rect(catalogue.layout, root.space), "name": catalogue.room_table.name_of(roof.anchor_id),
		"scale": maxf(roof.global_transform.basis.get_scale().y, 0.001), "rooms": [] as Array[String], "sides": [0.0, 0.0, 0.0, 0.0] as Array[float],
		"gap": NAN, "faults": [] as Array[String], "base": roof.base, "covering": roof.covering, "walls": NAN, "grounded": false, "panes": 0, "planned": false}

static func measure_lid(window: MapWindow, catalogue: MapCatalogue, roof: MapRoof, key: String, space: String) -> Dictionary:
	if roof.pieces.is_empty() or roof.covering == "turf" or not roof.is_visible_in_tree():
		return {}
	var lid: AABB = lid_box(roof)
	if not lid.has_surface():
		return {}
	var crown: bool = roof.get_node_or_null("HouseKitCrown") != null
	var authored: Dictionary = {"placements": [], "panes": [], "grounded": false}
	if crown:
		authored = _authored(catalogue, roof)
	var placements: Array = authored["placements"]
	var panes: Array = authored["panes"]
	var grounded: bool = bool(authored["grounded"])
	var tower: Array = tower_rows(roof) if crown else []
	var floors := AABB()
	var walls_top: float = -INF
	var built: Array[String] = []
	var half: float = Grid.SIZE * 0.5
	for i: int in range(mini(roof.rooms.size(), roof.cells.size())):
		if not roof.cells[i] in roof.covered_cells:
			continue
		var view: MapRoomView = window.view_of(roof.rooms[i])
		if view == null or not view.is_visible_in_tree():
			continue
		var floor_box: AABB = view.global_transform * AABB(Vector3(-half, 0.0, -half), Vector3(Grid.SIZE, 0.0, Grid.SIZE))
		floors = floor_box if built.is_empty() else floors.merge(floor_box)
		built.append(roof.rooms[i])
		if not grounded and tower.is_empty():
			for shell: Node3D in view.wall_shells:
				for child: Node in shell.find_children("*", "MeshInstance3D", true, false):
					var mesh_view := child as MeshInstance3D
					if mesh_view.mesh != null and not MapRoof.over_face(mesh_view, shell):
						walls_top = maxf(walls_top, (mesh_view.global_transform * mesh_view.mesh.get_aabb()).end.y)
			for side: int in range(Grid.SIDES.size()):
				var baked: float = RoomBuild.wall_top(view, side)
				if baked > 0.0:
					walls_top = maxf(walls_top, (view.global_transform * Vector3(0.0, baked, 0.0)).y)
	if built.is_empty() or built.size() != roof.covered_cells.size():
		return {}
	var drawn: Vector3 = roof.global_transform.basis.get_scale()
	var scale: float = maxf(drawn.y, 0.001)
	var plans: Array[Dictionary] = [] if roof.map_catalogue == null else HouseKitCrown.roofs_over(roof, roof.anchor_id)
	var planned: bool = not plans.is_empty()
	var layout: MapLayout = null if roof.map_catalogue == null else roof.map_catalogue.layout
	if planned and bare(plans):
		var centres: Array[Vector2] = []
		for room: String in built:
			centres.append(layout.centre_of(room))
		return {"key": key, "space": space, "anchor": roof.anchor_id, "bare": true, "centres": centres, "floors": floors,
			"name": catalogue.room_table.name_of(roof.anchor_id), "scale": scale, "rooms": built,
			"sides": [0.0, 0.0, 0.0, 0.0] as Array[float], "gap": NAN, "faults": [] as Array[String], "base": roof.base,
			"covering": roof.covering, "walls": NAN, "grounded": false, "panes": 0, "planned": true}
	var sides: Array[float] = edge_gaps(lid, floors, true_scale(drawn, roof.pieces[0].scale, planned))
	var faults: Array[String] = []
	if crown:
		_check_panes(roof, panes, grounded, faults)
	var gap: float = NAN
	if grounded:
		var measured: Dictionary = _measure_crown(roof, authored, faults)
		var wall_local: float = float(measured.get("wall_top", -INF))
		var junction_local: float = _roof_junction(measured)
		if wall_local == -INF:
			faults.append("walls missing")
		elif junction_local == INF:
			faults.append("roof missing")
		else:
			walls_top = (roof.global_transform * Vector3(0.0, wall_local, 0.0)).y
			var junction: float = (roof.global_transform * Vector3(0.0, junction_local, 0.0)).y
			gap = (junction - walls_top) / scale
		var ground_min: float = float(measured.get("ground_min", INF))
		if ground_min == INF:
			faults.append("wall foot missing")
		else:
			var foot: float = ((roof.global_transform * Vector3(0.0, ground_min, 0.0)).y - floors.position.y) / scale
			if absf(foot) > 0.01:
				faults.append("wall foot %.2f" % foot)
		if bool(measured.get("has_plinth", false)):
			var plinth_min: float = float(measured.get("plinth_min", INF))
			var plinth_max: float = float(measured.get("plinth_max", -INF))
			if plinth_min == INF or plinth_max == -INF:
				faults.append("plinth missing")
			else:
				var plinth_bottom: float = ((roof.global_transform * Vector3(0.0, plinth_min, 0.0)).y - floors.position.y) / scale
				var plinth_top: float = ((roof.global_transform * Vector3(0.0, plinth_max, 0.0)).y - floors.position.y) / scale
				if not (plinth_bottom < 0.0 and plinth_top > 0.0):
					faults.append("plinth %.2f..%.2f" % [plinth_bottom, plinth_top])
	elif not tower.is_empty():
		faults.append_array(standing_faults(tower) + drawn_faults(roof, tower, "HouseKitCrown"))
		walls_top = (roof.global_transform * Vector3(0.0, box_of(tower.filter(is_wall_row)).end.y, 0.0)).y
	else:
		var eaves: float = (roof.global_transform * Vector3(0.0, roof.base, 0.0)).y
		gap = NAN if walls_top == -INF else (eaves - walls_top) / scale
	faults.append_array(side_faults(sides))
	var annex: Array = HouseKitCrown.annex_of(roof.anchor_id)
	if not annex.is_empty():
		for fault: String in annex_faults(annex) + drawn_faults(roof, annex, HouseKitCrown.ANNEX):
			faults.append("annex " + fault)
	if not is_nan(gap) and gap > FLOAT:
		faults.append("floats %.2f" % gap)
	elif not is_nan(gap) and gap < -SUNK:
		faults.append("sunk %.2f" % -gap)
	return {"key": key, "space": space, "anchor": roof.anchor_id,
		"name": catalogue.room_table.name_of(roof.anchor_id), "scale": scale,
		"rooms": built, "sides": sides, "gap": gap, "faults": faults, "base": roof.base, "covering": roof.covering,
		"walls": NAN if walls_top == -INF else (walls_top - floors.position.y) / scale,
		"grounded": grounded, "panes": panes.size(), "planned": planned}

const TOUCH: float = 0.06
const TOWER_WALL: float = 0.9
const OFF_PLAN: float = 0.3

static func tower_rows(roof: MapRoof) -> Array:
	var tower := TypedRead.dict(BuildingIndex.tower_bodies(), roof.anchor_id)
	if TypedRead.arr(tower, "placements").is_empty() or roof.map_catalogue == null or not HouseKitCrown.roofs_over(roof, roof.anchor_id).is_empty():
		return []
	var rows: Array = TypedRead.arr(TowerWays.opened(roof.map_catalogue, tower), "placements")
	var stood: Array[Dictionary] = HouseKitCrown.crowns_on(roof, roof.anchor_id)
	return rows if stood.size() == 1 and TypedRead.arr(TypedRead.dict(stood[0], "crown"), "placements") == rows else []

static func is_wall_row(row: Dictionary) -> bool:
	return TypedRead.text(row, "layer") == "wall" and TypedRead.text(row, "part") != "tower_curtain"

static func is_roof_row(row: Dictionary) -> bool:
	return TypedRead.text(row, "layer") == "roof"

static func row_box(row: Dictionary) -> AABB:
	var size: Vector3 = _v3(row.get("size"))
	return AABB(_v3(row.get("origin")) - size * 0.5, size)

static func box_of(rows: Array) -> AABB:
	var whole := AABB()
	for at: int in rows.size():
		var box: AABB = row_box(TypedRead.dict_of(rows[at]))
		whole = box if at == 0 else whole.merge(box)
	return whole

static func standing_faults(rows: Array) -> Array[String]:
	var held: Array = rows.filter(is_wall_row).map(row_box)
	var roofs: Array = rows.filter(is_roof_row).map(row_box)
	roofs.sort_custom(func(one: AABB, other: AABB) -> bool: return one.position.y < other.position.y)
	var worst: float = -INF
	for box: AABB in roofs:
		var gap: float = INF
		for under: AABB in held:
			var near: AABB = under.grow(TOUCH)
			if near.position.x < box.end.x and box.position.x < near.end.x and near.position.z < box.end.z and box.position.z < near.end.z \
					and under.position.y < box.end.y:
				gap = minf(gap, box.position.y - under.end.y)
		if gap <= FLOAT:
			held.append(box)
		else:
			worst = maxf(worst, gap)
	var faults: Array[String] = []
	if worst > FLOAT:
		faults.append("floats %.2f" % worst if worst < INF else "roof over no wall")
	return faults

static func annex_faults(rows: Array) -> Array[String]:
	var faults: Array[String] = standing_faults(rows)
	var roofs: Array = rows.filter(is_roof_row)
	if roofs.is_empty():
		return faults
	var sides: Array[float] = edge_gaps(box_of(roofs), box_of(rows.filter(is_wall_row)), Vector3.ONE)
	for side: int in range(4):
		if sides[side] > OVER:
			faults.append("over %s %.2f" % [Grid.SIDES[side], sides[side]])
		elif sides[side] < -TOWER_WALL - SHORT:
			faults.append("short %s %.2f" % [Grid.SIDES[side], -sides[side]])
	return faults

static func drawn_faults(roof: MapRoof, rows: Array, label: String) -> Array[String]:
	var drawn := AABB()
	var inverse: Transform3D = roof.global_transform.affine_inverse()
	for piece: MeshInstance3D in roof.pieces:
		if piece.mesh != null and roof.label_of(piece) == label:
			var box: AABB = inverse * piece.global_transform * piece.mesh.get_aabb()
			drawn = box if drawn.size == Vector3.ZERO else drawn.merge(box)
	return off_plan(drawn, box_of(rows))

static func off_plan(drawn: AABB, plan: AABB) -> Array[String]:
	var off: float = maxf((drawn.end - plan.end).abs()[(drawn.end - plan.end).abs().max_axis_index()],
		maxf(absf(drawn.position.x - plan.position.x), absf(drawn.position.z - plan.position.z)))
	var faults: Array[String] = []
	if off > OFF_PLAN:
		faults.append("drawn %.2f off its plan" % off)
	return faults

static func settle_bare(found: Array[Dictionary]) -> void:
	var group: Dictionary = {}
	for one: Dictionary in found:
		if not bool(one.get("bare", false)):
			continue
		var home: int = -1
		for at: int in found.size():
			var stand: Rect2 = found[at].get("stand", Rect2())
			if bool(found[at].get("home", false)) and stand.has_area() \
					and (one["centres"] as Array[Vector2]).all(func(centre: Vector2) -> bool: return stand.grow(0.01).has_point(centre)):
				home = at
				break
		if home < 0:
			(one["faults"] as Array[String]).append("no roof over it")
		else:
			group[home] = (group.get(home, []) as Array) + [one]
	for at: int in group:
		var home: Dictionary = found[at]
		var stand: Rect2 = home["stand"]
		var reference: Dictionary = (group[at] as Array)[0]
		var near: AABB = reference["floors"]
		var from: Vector2 = (reference["centres"] as Array[Vector2])[0]
		var corner: Vector2 = (stand.position - from) * Grid.SIZE
		var far: Vector2 = (stand.end - from) * Grid.SIZE
		var origin: Vector3 = near.get_center()
		var floors := AABB(Vector3(origin.x + corner.x, near.position.y, origin.z - far.y), Vector3(far.x - corner.x, 0.0, far.y - corner.y))
		for one: Dictionary in group[at]:
			floors = floors.merge(one["floors"])
		var sides: Array[float] = edge_gaps(home["lid"], floors, home["span"])
		var faults: Array[String] = side_faults(sides)
		for one: Dictionary in group[at]:
			one["sides"] = sides
			(one["faults"] as Array[String]).append_array(faults)

static func bare(plans: Array[Dictionary]) -> bool:
	return plans.all(func(plan: Dictionary) -> bool: return TypedRead.arr(TypedRead.dict(plan, "crown"), "placements").is_empty())

static func true_scale(root: Vector3, piece: Vector3, planned: bool) -> Vector3:
	return root * piece if planned else root

static func edge_gaps(lid: AABB, floors: AABB, drawn: Vector3) -> Array[float]:
	var wide: float = maxf(drawn.x, 0.001)
	var deep: float = maxf(drawn.z, 0.001)
	return [(floors.position.x - lid.position.x) / wide, (floors.position.z - lid.position.z) / deep,
		(lid.end.x - floors.end.x) / wide, (lid.end.z - floors.end.z) / deep]

static func side_faults(sides: Array[float]) -> Array[String]:
	var faults: Array[String] = []
	for side: int in range(4):
		if sides[side] < -SHORT:
			faults.append("short %s %.2f" % [Grid.SIDES[side], -sides[side]])
		elif sides[side] > MapRoof.EAVE + OVER:
			faults.append("over %s %.2f" % [Grid.SIDES[side], sides[side]])
	return faults

static func _authored(catalogue: MapCatalogue, roof: MapRoof) -> Dictionary:
	var targets: Array[Dictionary] = []
	var crowns: Dictionary = BuildingIndex.resolved(catalogue, "crowns")
	if crowns.has(roof.anchor_id):
		targets.append({"crown": crowns[roof.anchor_id], "shift": Vector3.ZERO})
	else:
		var legacy: Dictionary = JsonFile.fixed(HouseKitCrown.FORNOST_PATH)
		var outside: Dictionary = TypedRead.dict(legacy, "crowns")
		var used: Dictionary[String, bool] = {}
		if not roof.rooms.is_empty() and roof.rooms.size() == roof.cells.size():
			var anchor_cell: Vector3i = roof.cells[maxi(roof.rooms.find(roof.anchor_id), 0)]
			for i: int in range(roof.rooms.size()):
				var rid: String = roof.rooms[i]
				if used.has(rid) or not outside.has(rid):
					continue
				var crown: Dictionary = TypedRead.dict(outside, rid)
				for member: String in TypedRead.arr(crown, "rooms"):
					used[member] = true
				var delta: Vector3i = roof.cells[i] - anchor_cell
				var shift := Vector3(float(delta.x) * Grid.SIZE, 0.0, -float(delta.y) * Grid.SIZE)
				targets.append(HouseKitCrown.storey_target(catalogue, crown, shift))
		elif outside.has(roof.anchor_id):
			targets.append(HouseKitCrown.storey_target(catalogue, TypedRead.dict(outside, roof.anchor_id), Vector3.ZERO))
	var placements: Array = []
	var panes: Array = []
	var grounded: bool = false
	var fills: Array[HouseKitParts.Fill] = []
	for entry: Dictionary in targets:
		var src: Dictionary = entry["crown"]
		var shift: Vector3 = entry["shift"]
		var filled := HouseKitParts.fill(src)
		fills.append(filled)
		var list: Variant = src.get("placements")
		if not list is Array:
			continue
		var rows: Array = list
		for at: int in range(rows.size()):
			var item: Variant = rows[at]
			if not item is Dictionary:
				continue
			var p: Dictionary = item
			if bool(p.get("ground", false)):
				grounded = true
			var sz: Vector3 = _v3(p.get("size"))
			var kind: String = str(p.get("shape", "box"))
			if kind != "hull" and (sz.x <= 0.001 or sz.y <= 0.001 or sz.z <= 0.001):
				continue
			var part: String = str(p.get("part", ""))
			var mat_name: String = str(p.get("material", "plaster"))
			var pos: Vector3 = _v3(p.get("origin")) + shift
			var rot := Vector3(deg_to_rad(_f(p.get("pitch", 0.0))), deg_to_rad(_f(p.get("yaw", 0.0))),
				deg_to_rad(_f(p.get("roll", 0.0))))
			if part == "window_pane" or part == "blind_glass" or mat_name == "glass":
				var scale_v := Vector3(maxf(sz.x, 0.08), maxf(sz.y, 0.08), maxf(sz.z, 0.08))
				var pane := Transform3D(Basis.from_euler(rot) * Basis.from_scale(scale_v), pos)
				if filled.panes.has(at):
					pane = Transform3D(Basis.IDENTITY, shift) * filled.panes[at]
				panes.append(pane)
				placements.append({"pane": true, "transform": pane})
				continue
			placements.append({"pane": false, "p": p, "part": part, "kind": kind, "size": sz,
				"xform": Transform3D(Basis.from_euler(rot), pos), "layer": str(p.get("layer", "")),
				"ground": bool(p.get("ground", false))})
	return {"placements": placements, "panes": panes, "grounded": grounded, "off": parts_off(targets, fills), "drawn": drawn_by(fills)}

const SLOT_SLACK: float = 0.25

static func drawn_by(fills: Array[HouseKitParts.Fill]) -> int:
	var count: int = 0
	for filled: HouseKitParts.Fill in fills:
		for laid: HouseKitParts.Laid in filled.laid:
			count += laid.vertices.size()
	return count

static func parts_off(targets: Array[Dictionary], fills: Array[HouseKitParts.Fill]) -> PackedStringArray:
	var off := PackedStringArray()
	for i: int in range(targets.size()):
		var rows := TypedRead.arr(TypedRead.dict(targets[i], "crown"), "placements")
		var sets: Dictionary[PackedInt32Array, AABB] = {}
		for laid: HouseKitParts.Laid in fills[i].laid:
			var box := AABB(laid.vertices[0], Vector3.ZERO)
			for vertex: Vector3 in laid.vertices:
				box = box.expand(vertex)
			sets[laid.rows] = box if not sets.has(laid.rows) else sets[laid.rows].merge(box)
		for held: PackedInt32Array in sets:
			var slot := AABB()
			for at: int in held:
				var row := TypedRead.dict_of(rows[at])
				var size := HouseKitParts.point(row, "size")
				var box := Transform3D(HouseKitParts.turn_of(row), HouseKitParts.point(row, "origin")) * AABB(-size * 0.5, size)
				slot = box if slot.size == Vector3.ZERO else slot.merge(box)
			var drawn: AABB = sets[held]
			var stands: bool = TypedRead.text(TypedRead.dict_of(rows[held[0]]), "part") == "chimney"
			if not slot.grow(SLOT_SLACK).encloses(drawn) or not drawn.grow(SLOT_SLACK).encloses(top_of(slot, drawn) if stands else slot):
				off.append(TypedRead.text(TypedRead.dict_of(rows[held[0]]), "key"))
	return off

static func top_of(slot: AABB, drawn: AABB) -> AABB:
	var low := maxf(slot.position.y, drawn.position.y)
	return AABB(Vector3(slot.position.x, low, slot.position.z), Vector3(slot.size.x, slot.end.y - low, slot.size.z))

static func _f(v: Variant, fallback: float = 0.0) -> float:
	if v is float:
		var fv: float = v
		return fv
	if v is int:
		var iv: int = v
		return float(iv)
	return fallback

static func _i(v: Variant, fallback: int = 0) -> int:
	if v is int:
		var iv: int = v
		return iv
	if v is float:
		var fv: float = v
		return int(fv)
	return fallback

static func _v3(v: Variant) -> Vector3:
	if v is Array:
		var arr: Array = v
		if arr.size() >= 3:
			return Vector3(_f(arr[0]), _f(arr[1]), _f(arr[2]))
	return Vector3.ZERO

static func _primitive(p: Dictionary, size: Vector3) -> PrimitiveMesh:
	var kind: String = str(p.get("shape", "box"))
	var apex: float = _f(p.get("apex", 0.5), 0.5)
	if kind == "cylinder" or kind == "frustum":
		var cyl := CylinderMesh.new()
		cyl.height = size.y
		cyl.bottom_radius = size.x * 0.5
		cyl.top_radius = size.x * 0.5 * (apex if kind == "frustum" else 1.0)
		cyl.radial_segments = 12
		return cyl
	if kind == "prism":
		var prism := PrismMesh.new()
		prism.size = size
		prism.left_to_right = apex
		return prism
	var box := BoxMesh.new()
	box.size = size
	return box

static func _placement_vertices(place: Dictionary) -> Array[Vector3]:
	var p: Dictionary = place["p"]
	var kind: String = str(place["kind"])
	var part: String = str(place["part"])
	var sz: Vector3 = place["size"]
	var xform: Transform3D = place["xform"]
	var out: Array[Vector3] = []
	if kind == "box" and part in ["thatch_eave", "thatch_ridge", "ridge"]:
		var profile: Array[Vector2] = []
		if part != "ridge":
			for i: int in range(10):
				var angle: float = TAU * i / 10.0
				profile.append(Vector2(cos(angle), sin(angle) / sin(TAU * 0.2)))
		else:
			profile.append(Vector2(-1, -1))
			profile.append(Vector2(1, -1))
			profile.append(Vector2(1, -0.3))
			profile.append(Vector2(0.35, 1))
			profile.append(Vector2(-0.35, 1))
			profile.append(Vector2(-1, -0.3))
		for sign_x: float in [-1.0, 1.0]:
			for pt: Vector2 in profile:
				out.append(xform * (sz * Vector3(sign_x, pt.y, pt.x) * 0.5))
	elif kind == "box":
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				for szs: float in [-1.0, 1.0]:
					out.append(xform * (sz * Vector3(sx, sy, szs) * 0.5))
	elif kind == "hull":
		var at: Array[Vector3] = []
		var points_v: Variant = p.get("points")
		if points_v is Array:
			for point_v: Variant in points_v:
				at.append(_v3(point_v))
		var faces_v: Variant = p.get("faces")
		if faces_v is Array:
			for face_v: Variant in faces_v:
				if not face_v is Array:
					continue
				var face: Array = face_v
				if face.size() < 3:
					continue
				for index_v: Variant in face:
					var idx: int = _i(index_v)
					if idx >= 0 and idx < at.size():
						out.append(xform * at[idx])
		else:
			for point: Vector3 in at:
				out.append(xform * point)
	else:
		var mesh: PrimitiveMesh = _primitive(p, sz)
		var arrays: Array = mesh.get_mesh_arrays()
		if arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var idx_v: Variant = arrays[Mesh.ARRAY_INDEX]
			if idx_v is PackedInt32Array and (idx_v as PackedInt32Array).size() > 0:
				var idx: PackedInt32Array = idx_v
				for k: int in idx:
					out.append(xform * verts[k])
			else:
				for v: Vector3 in verts:
					out.append(xform * v)
	return out

static func flags_of(place: Dictionary) -> int:
	return _flags(place)

static func _flags(place: Dictionary) -> int:
	var flags: int = 0
	var part: String = str(place.get("part", ""))
	var layer: String = str(place.get("layer", ""))
	var ground: bool = bool(place.get("ground", false))
	if layer == "walls":
		flags = flags | WALL
	if ground and part in HouseKitCrown.WALL_BODY_PARTS:
		flags = flags | GROUND_WALL
	if ground and part == "plinth":
		flags = flags | PLINTH
	if layer == "roof":
		if part == "gable":
			flags = flags | ROOF_GABLE
		elif part in ["roof_parapet", "parapet"]:
			flags = flags | ROOF_PARAPET
		elif part == "roof_plane":
			flags = flags | ROOF_PLANE
	return flags

static func _cell(at: Vector3) -> Vector3i:
	return Vector3i(roundi(at.x * CELL), roundi(at.y * CELL), roundi(at.z * CELL))

static func _match(table: Dictionary, at: Vector3) -> Vector3i:
	var key: Vector3i = _cell(at)
	if table.has(key):
		return key
	for dx: int in range(-1, 2):
		for dy: int in range(-1, 2):
			for dz: int in range(-1, 2):
				var near := Vector3i(key.x + dx, key.y + dy, key.z + dz)
				if table.has(near):
					return near
	return MISSING

static func _measure_crown(roof: MapRoof, authored: Dictionary, faults: Array[String]) -> Dictionary:
	var placements: Array = authored["placements"]
	var drawn: int = 0
	var expected: Dictionary = {}
	var has_plinth: bool = false
	for place_v: Variant in placements:
		var place: Dictionary = place_v
		if bool(place.get("pane", false)):
			continue
		var part: String = str(place.get("part", ""))
		if bool(place.get("ground", false)) and part == "plinth":
			has_plinth = true
		var flags: int = _flags(place)
		for point: Vector3 in _placement_vertices(place):
			var key: Vector3i = _cell(point)
			expected[key] = int(expected.get(key, 0)) | flags
	var seen: Dictionary = {}
	var wall_top: float = -INF
	var ground_min: float = INF
	var plinth_min: float = INF
	var plinth_max: float = -INF
	var gable_min: float = INF
	var parapet_min: float = INF
	var plane_min: float = INF
	var extra: bool = false
	var inverse: Transform3D = roof.global_transform.affine_inverse()
	for i: int in range(roof.pieces.size()):
		var piece: MeshInstance3D = roof.pieces[i]
		if piece == roof.fascia or piece == roof.bearing or piece.mesh == null:
			continue
		if i < roof.labels.size() and roof.labels[i] != "HouseKitCrown":
			continue
		var local: Transform3D = inverse * piece.global_transform
		for surface: int in range(piece.mesh.get_surface_count()):
			var arrays: Array = piece.mesh.surface_get_arrays(surface) if GpuReadback.is_shown(piece.mesh) else GpuReadback.arrays(piece.mesh, surface)
			if arrays.size() <= Mesh.ARRAY_VERTEX:
				continue
			var verts_v: Variant = arrays[Mesh.ARRAY_VERTEX]
			if not verts_v is PackedVector3Array:
				continue
			var verts: PackedVector3Array = verts_v
			var tones := PackedColorArray()
			if arrays[Mesh.ARRAY_COLOR] is PackedColorArray:
				tones = arrays[Mesh.ARRAY_COLOR]
			for each: int in range(verts.size()):
				if each < tones.size() and tones[each].a < 0.5:
					drawn += 1
					continue
				var vertex: Vector3 = verts[each]
				var at: Vector3 = local * vertex
				var key: Vector3i = _match(expected, at)
				if key == MISSING:
					extra = true
					continue
				seen[key] = true
				var flags: int = int(expected[key])
				if (flags & WALL) != 0:
					wall_top = maxf(wall_top, at.y)
				if (flags & GROUND_WALL) != 0:
					ground_min = minf(ground_min, at.y)
				if (flags & PLINTH) != 0:
					plinth_min = minf(plinth_min, at.y)
					plinth_max = maxf(plinth_max, at.y)
				if (flags & ROOF_GABLE) != 0:
					gable_min = minf(gable_min, at.y)
				if (flags & ROOF_PARAPET) != 0:
					parapet_min = minf(parapet_min, at.y)
				if (flags & ROOF_PLANE) != 0:
					plane_min = minf(plane_min, at.y)
	if extra:
		faults.append("crown off authored")
	if drawn != TypedRead.int_of(authored, "drawn"):
		faults.append("crown parts %d of %d vertices" % [drawn, TypedRead.int_of(authored, "drawn")])
	for key: String in authored["off"]:
		faults.append("part off its slot %s" % key)
	if seen.size() < expected.size():
		faults.append("crown missing")
	return {"wall_top": wall_top, "ground_min": ground_min, "plinth_min": plinth_min, "plinth_max": plinth_max,
		"gable_min": gable_min, "parapet_min": parapet_min, "plane_min": plane_min, "has_plinth": has_plinth}

static func _roof_junction(measured: Dictionary) -> float:
	var gable: float = float(measured.get("gable_min", INF))
	if gable < INF:
		return gable
	var parapet: float = float(measured.get("parapet_min", INF))
	if parapet < INF:
		return parapet
	return float(measured.get("plane_min", INF))

static func _check_panes(roof: MapRoof, expected: Array, grounded: bool, faults: Array[String]) -> void:
	var panes: MultiMeshInstance3D = roof.window_panes
	if expected.is_empty():
		if panes != null and panes.multimesh != null and panes.multimesh.instance_count > 0:
			faults.append("panes unexpected")
		return
	if panes == null or panes.multimesh == null:
		faults.append("panes missing")
		return
	var batch: MultiMesh = panes.multimesh
	if batch.instance_count != expected.size():
		faults.append("panes missing")
		return
	var rows := batch.buffer
	if rows.size() != expected.size() * 16:
		faults.append("pane transforms missing")
		return
	for i: int in range(expected.size()):
		var want: Transform3D = expected[i]
		var got: Transform3D = BatchPoses.from_rows(rows, 16 * i)
		if not _same_transform(got, want):
			faults.append("pane %d moved" % i)
			return
	var seating := Transform3D.IDENTITY
	if not grounded:
		for piece: MeshInstance3D in roof.pieces:
			if piece.get_parent() == panes.get_parent():
				seating = piece.transform
				break
	if not panes.transform.is_equal_approx(seating):
		faults.append("panes moved %.2f" % panes.position.y)

static func _same_transform(a: Transform3D, b: Transform3D) -> bool:
	if a.origin.distance_to(b.origin) > 0.01:
		return false
	return a.basis.x.distance_to(b.basis.x) <= 0.01 and a.basis.y.distance_to(b.basis.y) <= 0.01 \
		and a.basis.z.distance_to(b.basis.z) <= 0.01

static func line(one: Dictionary) -> String:
	var sides: Array = one["sides"]
	return "%s %s [%s] x%.2f rooms %s  W %.2f N %.2f E %.2f S %.2f  gap %.2f base %.2f walls %.2f %s  %s" % [one["anchor"], one["name"], one["space"],
		one["scale"], one["rooms"], sides[0], sides[1], sides[2], sides[3], one["gap"], one["base"], one["walls"], one["covering"], one["faults"]]
