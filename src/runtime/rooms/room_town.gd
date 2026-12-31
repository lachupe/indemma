class_name RoomTown
extends RefCounted
const LapSpy_room_town = preload("res://tools/lap_spy.gd")

## What a settlement puts in a room: the props left about, and the stairs of the town and
## cave kits. Moved out of MapRoomView as a group (the optimisation plan's R2); each function takes the room it builds in
## as `view`, which keeps the state; callers call it here (no forwarders).

## No random house fronts along streets. Only explicitly requested, surveyed plots are built.
## Previously, the pack's cottages and the houses made for
## our rooms stood against a street's sides as fronts, and in a town they looked silly whichever model (the user,
## 2026-11-07: "Please remove them from all cities. They may be placed outside in the outdoor map"; FEAT.116). A house
## beside a room of the open land stays (the readings' frontage props, MapProps).
static func build_town(view: MapRoomView) -> void:
	LapSpy_room_town.lap("room_town:14")
	if not TownKit.available() or not view.terrain in ["CITY", "INDOORS"] or view.bridge:
		LapSpy_room_town.lap("room_town:15")
		return
	# A town's room of natural ground (MapPresentation.natural_city(), MAPEDIT.37: Rocky Crag 1619) has no street's houses or props.
	LapSpy_room_town.lap("room_town:17")
	var catalogue: MapCatalogue = view._catalogue
	LapSpy_room_town.lap("room_town:18")
	if catalogue != null and BakedRooms.flag(catalogue, view.id, "natural_city"):
		LapSpy_room_town.lap("room_town:19")
		return
	LapSpy_room_town.lap("room_town:20")
	StreetDressing.build(view, catalogue)
	LapSpy_room_town.lap("room_town:21")
	if catalogue != null and view.terrain == "CITY":
		LapSpy_room_town.lap("room_town:22")
		street_plot(view, catalogue)
		LapSpy_room_town.lap("room_town:23")
		alley_houses(view, catalogue)
	LapSpy_room_town.lap("room_town:24")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_town.lap("room_town:25")
	rng.seed = (view.id + ":town").hash()
	# A city room under a roof -- a dwarves' delving, a shop -- is furnished, not a street.
	LapSpy_room_town.lap("room_town:27")
	var street: bool = view.terrain == "CITY" and view.frontage > 0
	LapSpy_room_town.lap("room_town:28")
	build_town_props(view, rng, TownKit.STREET_PROPS if street else TownKit.INDOOR_PROPS)

## Where to put a piece so that it stands on the ground at `point`.
##
## `basis` is the turn and scale it will be drawn with, so the bounds are the ones it will
## actually occupy rather than the ones the model was authored with. The pack's models are
## not centred on their origins and do not agree about where their floor is.
static func grounded(view: MapRoomView, mesh: Mesh, basis: Basis, point: Vector3) -> Vector3:
	LapSpy_room_town.lap("room_town:36")
	return point - Vector3.UP * bounds(view, mesh, basis).position.y

## A mesh's bounds once turned and scaled. A Basis alone cannot transform an AABB, so it is
## given an origin here rather than at each call.
static func bounds(view: MapRoomView, mesh: Mesh, basis: Basis) -> AABB:
	LapSpy_room_town.lap("room_town:41")
	return Transform3D(basis, Vector3.ZERO) * mesh.get_aabb()

## A few things left about: crates against a wall, a bench, a woodpile. Kept out of the
## middle for the same reason the trees are.
static func build_town_props(view: MapRoomView, rng: RandomNumberGenerator, choices: Array[String]) -> void:
	LapSpy_room_town.lap("room_town:46")
	if choices.is_empty():
		LapSpy_room_town.lap("room_town:47")
		return
	LapSpy_room_town.lap("room_town:48")
	var things := Node3D.new()
	LapSpy_room_town.lap("room_town:49")
	things.name = "TownProps"
	LapSpy_room_town.lap("room_town:50")
	view.add_child(things)
	LapSpy_room_town.lap("room_town:51")
	var lane := HouseKitCrown.street_widths(view.id)
	LapSpy_room_town.lap("room_town:52")
	var bend := StreetDressing.lane_bend(view.catalogue_of(), view.id)
	LapSpy_room_town.lap("room_town:53")
	var plot := StreetDressing.breadth(view.catalogue_of(), view.id)
	LapSpy_room_town.lap("room_town:54")
	for i: int in range(3):
		LapSpy_room_town.lap("room_town:55")
		if rng.randf() > 0.45:
			LapSpy_room_town.lap("room_town:56")
			continue
		LapSpy_room_town.lap("room_town:57")
		var piece: String = choices[rng.randi() % choices.size()]
		LapSpy_room_town.lap("room_town:58")
		var mesh: Mesh = TownKit.mesh(piece)
		LapSpy_room_town.lap("room_town:59")
		if mesh == null:
			LapSpy_room_town.lap("room_town:60")
			continue
		# Against the sides, never across the walkable cross in the middle.
		LapSpy_room_town.lap("room_town:62")
		var along: float = rng.randf_range(-6.2, 6.2)
		LapSpy_room_town.lap("room_town:63")
		var out: float = rng.randf_range(4.0, 6.8) * (1.0 if rng.randf() < 0.5 else -1.0)
		LapSpy_room_town.lap("room_town:64")
		var point := Vector3(along, 0.0, out) if rng.randf() < 0.5 else Vector3(out, 0.0, along)
		# A crate is knee high whatever the pack thought, so props are sized by height too.
		LapSpy_room_town.lap("room_town:66")
		var wanted: float = rng.randf_range(0.5, 0.95) * (2.6 if piece in TownKit.LANDMARKS else 1.0)
		LapSpy_room_town.lap("room_town:67")
		var scale: float = wanted / TownKit.height_of(piece)
		LapSpy_room_town.lap("room_town:68")
		var node := MeshInstance3D.new()
		LapSpy_room_town.lap("room_town:69")
		node.name = "Prop_" + piece
		LapSpy_room_town.lap("room_town:70")
		node.mesh = mesh
		LapSpy_room_town.lap("room_town:71")
		node.material_override = town_material(view)
		LapSpy_room_town.lap("room_town:72")
		node.scale = Vector3.ONE * scale
		LapSpy_room_town.lap("room_town:73")
		node.rotation = Vector3(0.0, TownKit.facing(piece) + rng.randf_range(0.0, TAU), 0.0)
		# On the ground there, which slopes towards a side where a room beside is raised.
		LapSpy_room_town.lap("room_town:75")
		node.position = grounded(view, mesh, node.basis, point) + Vector3.UP * DrawnGround.in_room(view, point)
		LapSpy_room_town.lap("room_town:76")
		var box: AABB = node.transform * mesh.get_aabb()
		LapSpy_room_town.lap("room_town:77")
		if overlaps_alley(view, box) or (bend != Vector2.ZERO and StreetDressing.in_lane(lane, bend, box.get_center(), maxf(box.size.x, box.size.z) * 0.5, plot)):
			LapSpy_room_town.lap("room_town:78")
			node.free()
			LapSpy_room_town.lap("room_town:79")
			continue
		LapSpy_room_town.lap("room_town:80")
		node.set_meta("decorative", true)
		LapSpy_room_town.lap("room_town:81")
		things.add_child(node)

const PLOT_STEPS: int = 16

static func alley_plot(lane: Vector4, side: int, bend: Vector2 = Vector2.ZERO) -> Rect2:
	LapSpy_room_town.lap("room_town:86")
	if lane.y <= 0.0 or side < 0 or side >= Grid.SIDES.size() or side % 2 != int(lane.w):
		LapSpy_room_town.lap("room_town:87")
		return Rect2()
	LapSpy_room_town.lap("room_town:88")
	var half_run := Grid.SIZE * 0.30
	LapSpy_room_town.lap("room_town:89")
	var far := Grid.SIZE * 0.5
	LapSpy_room_town.lap("room_town:90")
	var toward := bend * (-1.0 if side < 2 else 1.0)
	LapSpy_room_town.lap("room_town:91")
	var middle := 0.0
	LapSpy_room_town.lap("room_town:92")
	if toward.x > 0.0 and toward.y <= 0.0:
		LapSpy_room_town.lap("room_town:93")
		middle = far - half_run
	elif toward.y > 0.0 and toward.x <= 0.0:
		LapSpy_room_town.lap("room_town:95")
		middle = half_run - far
	LapSpy_room_town.lap("room_town:96")
	var edge := lane.y * 0.5
	LapSpy_room_town.lap("room_town:97")
	for step: int in range(PLOT_STEPS + 1):
		LapSpy_room_town.lap("room_town:98")
		edge = maxf(edge, StreetDressing.bent_edge(lane, bend, side, middle + half_run * (step * 2.0 / PLOT_STEPS - 1.0)))
	LapSpy_room_town.lap("room_town:99")
	var near := edge + StreetDressing.CURB_WIDTH + 0.15
	LapSpy_room_town.lap("room_town:100")
	if far - near < 4.0:
		LapSpy_room_town.lap("room_town:101")
		return Rect2()
	LapSpy_room_town.lap("room_town:102")
	var normal := RectIndex.side_normal(side)
	LapSpy_room_town.lap("room_town:103")
	var across := Vector2(normal.x, normal.z)
	LapSpy_room_town.lap("room_town:104")
	var size := across.abs() * (far - near) + across.orthogonal().abs() * half_run * 2.0
	LapSpy_room_town.lap("room_town:105")
	return Rect2(across * (near + far) * 0.5 + across.orthogonal().abs() * middle - size * 0.5, size)

class AlleyHouses extends Node3D:
	var plots: Array[Rect2] = []

static func alley_plots(view: Node) -> Array[Rect2]:
	LapSpy_room_town.lap("room_town:111")
	var houses := view.get_node_or_null("AlleyHouses") as AlleyHouses
	LapSpy_room_town.lap("room_town:112")
	if houses == null:
		LapSpy_room_town.lap("room_town:113")
		return []
	LapSpy_room_town.lap("room_town:114")
	return houses.plots

static func overlaps_alley(view: MapRoomView, box: AABB) -> bool:
	LapSpy_room_town.lap("room_town:117")
	var rect := Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))
	LapSpy_room_town.lap("room_town:118")
	for plot: Rect2 in alley_plots(view):
		LapSpy_room_town.lap("room_town:119")
		if plot.intersects(rect):
			LapSpy_room_town.lap("room_town:120")
			return true
	LapSpy_room_town.lap("room_town:121")
	return false

static func bay_plot(lane: Vector4, units: Vector2, side: int, end: float) -> Rect2:
	LapSpy_room_town.lap("room_town:124")
	var axis := side % 2
	LapSpy_room_town.lap("room_town:125")
	var along := 1 - axis
	LapSpy_room_town.lap("room_town:126")
	var far := StreetDressing.HALF * units[axis]
	LapSpy_room_town.lap("room_town:127")
	var run := CaveKit.SEGMENT
	LapSpy_room_town.lap("room_town:128")
	var outer := (run + 1.0) / units[along]
	LapSpy_room_town.lap("room_town:129")
	if outer > StreetDressing.HALF - StreetDressing.RUN_MIN or axis != int(lane.w):
		LapSpy_room_town.lap("room_town:130")
		return Rect2()
	LapSpy_room_town.lap("room_town:131")
	var near := lane.y * 0.5 + StreetDressing.CURB_WIDTH + 0.01
	LapSpy_room_town.lap("room_town:132")
	if far - near < 1.1 or far - near > 2.5:
		LapSpy_room_town.lap("room_town:133")
		return Rect2()
	LapSpy_room_town.lap("room_town:134")
	var size := Vector2.ZERO
	LapSpy_room_town.lap("room_town:135")
	var centre := Vector2.ZERO
	LapSpy_room_town.lap("room_town:136")
	size[axis] = (far - near) / units[axis]
	LapSpy_room_town.lap("room_town:137")
	size[along] = run / units[along]
	LapSpy_room_town.lap("room_town:138")
	centre[axis] = (far + near) * (0.5 if side >= 2 else -0.5) / units[axis]
	LapSpy_room_town.lap("room_town:139")
	centre[along] = end * (1.0 + run * 0.5) / units[along]
	LapSpy_room_town.lap("room_town:140")
	return Rect2(centre - size * 0.5, size)

static func bay_levels(view: MapRoomView, plot: Rect2) -> Vector2:
	LapSpy_room_town.lap("room_town:143")
	var levels := Vector2(INF, -INF)
	LapSpy_room_town.lap("room_town:144")
	for x: float in [plot.position.x, plot.get_center().x, plot.end.x]:
		LapSpy_room_town.lap("room_town:145")
		for z: float in [plot.position.y, plot.get_center().y, plot.end.y]:
			LapSpy_room_town.lap("room_town:146")
			var level := DrawnGround.in_room(view, Vector3(x, 0.0, z))
			LapSpy_room_town.lap("room_town:147")
			levels.x = minf(levels.x, level)
			LapSpy_room_town.lap("room_town:148")
			levels.y = maxf(levels.y, level)
	LapSpy_room_town.lap("room_town:149")
	return Vector2(levels.x - 0.06, levels.y + StreetDressing.CURB_HEIGHT + 0.04)

static func bay_limestone(tint: String) -> Material:
	LapSpy_room_town.lap("room_town:152")
	var values := HouseScans.scan_values("white_stone", tint)
	LapSpy_room_town.lap("room_town:153")
	if values.is_empty():
		LapSpy_room_town.lap("room_town:154")
		return MaterialLibrary.standard(Color(tint), 0.6)
	LapSpy_room_town.lap("room_town:155")
	values["even"] = 0.85
	LapSpy_room_town.lap("room_town:156")
	values["bump"] = 0.06
	LapSpy_room_town.lap("room_town:157")
	return MaterialLibrary.shaded_with(Palette.HOUSE_WALL, values)

static func bay_band(bands: Array[AABB], half: float, depth: float, y: float, height: float, projection: float) -> void:
	LapSpy_room_town.lap("room_town:160")
	var outer := half + projection
	LapSpy_room_town.lap("room_town:161")
	var front := -depth * 0.5 + 0.05 - projection
	LapSpy_room_town.lap("room_town:162")
	var joint := -depth * 0.5 + 0.07
	LapSpy_room_town.lap("room_town:163")
	bands.append(AABB(Vector3(-outer, y, front), Vector3(outer * 2.0, height, joint - front)))
	LapSpy_room_town.lap("room_town:164")
	var thickness := projection + 0.02
	LapSpy_room_town.lap("room_town:165")
	for edge: float in [-outer, outer - thickness]:
		LapSpy_room_town.lap("room_town:166")
		bands.append(AABB(Vector3(edge, y, joint), Vector3(thickness, height, depth * 0.5 - joint)))

static func window_bay(group: Node3D, centre: Vector3, normal: Vector3, depth: float, footing: float,
		front: Mesh, cheek: Mesh, finish: Material, returns: Material, tracery: Mesh) -> void:
	LapSpy_room_town.lap("room_town:170")
	var holder := Node3D.new()
	LapSpy_room_town.lap("room_town:171")
	group.add_child(holder)
	LapSpy_room_town.lap("room_town:172")
	holder.basis = Basis.looking_at(-normal)
	LapSpy_room_town.lap("room_town:173")
	holder.position = centre
	LapSpy_room_town.lap("room_town:174")
	var bounds := front.get_aabb()
	LapSpy_room_town.lap("room_town:175")
	var window := MeshInstance3D.new()
	LapSpy_room_town.lap("room_town:176")
	window.mesh = front
	LapSpy_room_town.lap("room_town:177")
	window.material_override = finish
	LapSpy_room_town.lap("room_town:178")
	window.position.z = -depth * 0.5 - bounds.position.z
	LapSpy_room_town.lap("room_town:179")
	holder.add_child(window)
	LapSpy_room_town.lap("room_town:180")
	var reach := depth - 0.058
	LapSpy_room_town.lap("room_town:181")
	var half := bounds.size.x * 0.5 + 0.006
	LapSpy_room_town.lap("room_town:182")
	var skirt := half + 0.05
	LapSpy_room_town.lap("room_town:183")
	for flank: float in [-1.0, 1.0]:
		LapSpy_room_town.lap("room_town:184")
		var panel := MeshInstance3D.new()
		LapSpy_room_town.lap("room_town:185")
		panel.mesh = cheek
		LapSpy_room_town.lap("room_town:186")
		panel.material_override = returns
		LapSpy_room_town.lap("room_town:187")
		panel.rotation.y = -flank * PI * 0.5
		LapSpy_room_town.lap("room_town:188")
		panel.scale.x = reach / cheek.get_aabb().size.x
		LapSpy_room_town.lap("room_town:189")
		panel.position = Vector3(flank * (skirt + cheek.get_aabb().position.z), 0.0, (depth - reach) * 0.5)
		LapSpy_room_town.lap("room_town:190")
		holder.add_child(panel)
	LapSpy_room_town.lap("room_town:191")
	var face := -depth * 0.5
	LapSpy_room_town.lap("room_town:192")
	var base := AABB(Vector3(-skirt, -footing, face - 0.01), Vector3(skirt * 2.0, footing, depth + 0.01))
	LapSpy_room_town.lap("room_town:193")
	var limestone := bay_limestone("b8b8b0")
	LapSpy_room_town.lap("room_town:194")
	HouseKitCrown.add_course(holder, "Plinth", [base], limestone)
	LapSpy_room_town.lap("room_town:195")
	var bands: Array[AABB] = []
	LapSpy_room_town.lap("room_town:196")
	for height: float in [0.44, 0.92]:
		LapSpy_room_town.lap("room_town:197")
		bay_band(bands, half, depth, height, 0.05, 0.04)
		LapSpy_room_town.lap("room_town:198")
		bay_band(bands, half, depth, height - 0.025, 0.025, 0.024)
	LapSpy_room_town.lap("room_town:199")
	for edge: float in [-skirt - 0.004, skirt - 0.116]:
		LapSpy_room_town.lap("room_town:200")
		bands.append(AABB(Vector3(edge, 0.0, face - 0.004), Vector3(0.12, 0.415, 0.13)))
	LapSpy_room_town.lap("room_town:201")
	for edge: float in [-half - 0.015, half - 0.05]:
		LapSpy_room_town.lap("room_town:202")
		bands.append(AABB(Vector3(edge, 0.32, face + 0.035), Vector3(0.065, 3.48, 0.07)))
	LapSpy_room_town.lap("room_town:203")
	HouseKitCrown.add_course(holder, "Stringcourse", bands, bay_limestone("f7f2e3"))
	LapSpy_room_town.lap("room_town:204")
	var leaves := MeshInstance3D.new()
	LapSpy_room_town.lap("room_town:205")
	leaves.name = "Leaves"
	LapSpy_room_town.lap("room_town:206")
	leaves.mesh = tracery
	LapSpy_room_town.lap("room_town:207")
	leaves.position.z = face + 0.05
	LapSpy_room_town.lap("room_town:208")
	leaves.material_override = MaterialLibrary.standard(Color("77958f"), 0.52, 0, 0.18)
	LapSpy_room_town.lap("room_town:209")
	holder.add_child(leaves)
	LapSpy_room_town.lap("room_town:210")
	var cap := Vector3(skirt * 2.0 + 0.02, 0.12, depth + 0.04)
	LapSpy_room_town.lap("room_town:211")
	HouseKitCrown.add_course(holder, "Coping", [AABB(Vector3(-cap.x * 0.5, bounds.end.y - 0.02, depth * 0.5 - cap.z), cap)], limestone)

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_room_town.lap("room_town:214")
	var kit := "havens_house"
	LapSpy_room_town.lap("room_town:215")
	var front := CaveKit.mesh("wall_detail", WallKits.base(kit), kit)
	LapSpy_room_town.lap("room_town:216")
	var cheek := CaveKit.mesh("wall_half", WallKits.base(kit), kit)
	LapSpy_room_town.lap("room_town:217")
	if front == null or cheek == null:
		LapSpy_room_town.lap("room_town:218")
		return []
	LapSpy_room_town.lap("room_town:219")
	var group := AlleyHouses.new()
	LapSpy_room_town.lap("room_town:220")
	window_bay(group, Vector3.ZERO, Vector3.FORWARD, 1.5, 0.3, front, cheek,
		HavensCarving.honed(front), HavensCarving.honed(cheek), HavensCarving.new().well_window())
	LapSpy_room_town.lap("room_town:222")
	return [{"piece": group, "bare": true}]

static func facing_bays(view: MapRoomView, catalogue: MapCatalogue, kit: String) -> void:
	LapSpy_room_town.lap("room_town:225")
	var lane := HouseKitCrown.street_widths(view.id)
	LapSpy_room_town.lap("room_town:226")
	if lane.y <= 0.0 or not StreetDressing.lane_bend(catalogue, view.id).is_zero_approx():
		LapSpy_room_town.lap("room_town:227")
		return
	LapSpy_room_town.lap("room_town:228")
	var units := StreetDressing.breadth(catalogue, view.id)
	LapSpy_room_town.lap("room_town:229")
	var axis := int(lane.w)
	LapSpy_room_town.lap("room_town:230")
	for side: int in [axis, axis + 2]:
		LapSpy_room_town.lap("room_town:231")
		var direction: String = Grid.SIDES[side]
		LapSpy_room_town.lap("room_town:232")
		if view.open_sides[side] or direction in view.doors or not catalogue.room_table.leads(view.id, direction).is_empty():
			LapSpy_room_town.lap("room_town:233")
			return
	LapSpy_room_town.lap("room_town:234")
	var front := CaveKit.mesh("wall_detail", WallKits.base(kit), kit)
	LapSpy_room_town.lap("room_town:235")
	var cheek := CaveKit.mesh("wall_half", WallKits.base(kit), kit)
	LapSpy_room_town.lap("room_town:236")
	if front == null or cheek == null:
		LapSpy_room_town.lap("room_town:237")
		return
	LapSpy_room_town.lap("room_town:238")
	var finish := HavensCarving.honed(front)
	LapSpy_room_town.lap("room_town:239")
	var returns := HavensCarving.honed(cheek)
	LapSpy_room_town.lap("room_town:240")
	var tracery := HavensCarving.new().well_window()
	LapSpy_room_town.lap("room_town:241")
	var group := AlleyHouses.new()
	LapSpy_room_town.lap("room_town:242")
	group.name = "AlleyHouses"
	LapSpy_room_town.lap("room_town:243")
	group.scale = Vector3(1.0 / units.x, 1.0, 1.0 / units.y)
	LapSpy_room_town.lap("room_town:244")
	for side: int in [axis, axis + 2]:
		LapSpy_room_town.lap("room_town:245")
		for end: float in [-1.0, 1.0]:
			LapSpy_room_town.lap("room_town:246")
			var plot := bay_plot(lane, units, side, end)
			LapSpy_room_town.lap("room_town:247")
			if not plot.has_area():
				LapSpy_room_town.lap("room_town:248")
				group.free()
				LapSpy_room_town.lap("room_town:249")
				return
			LapSpy_room_town.lap("room_town:250")
			var at := plot.get_center()
			LapSpy_room_town.lap("room_town:251")
			var levels := bay_levels(view, plot)
			LapSpy_room_town.lap("room_town:252")
			var centre := Vector3(at.x * units.x, levels.y, at.y * units.y)
			LapSpy_room_town.lap("room_town:253")
			window_bay(group, centre, RectIndex.side_normal(side), plot.size[axis] * units[axis],
				levels.y - levels.x, front, cheek, finish, returns, tracery)
			LapSpy_room_town.lap("room_town:255")
			group.plots.append(plot)
	LapSpy_room_town.lap("room_town:256")
	view.add_child(group)

static func alley_houses(view: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_room_town.lap("room_town:259")
	var profile := HouseKitCrown.street_profile(view.id)
	LapSpy_room_town.lap("room_town:260")
	var fronts := TypedRead.dict(profile, "fronts")
	LapSpy_room_town.lap("room_town:261")
	var kit := TypedRead.text(profile, "bay_kit")
	LapSpy_room_town.lap("room_town:262")
	if (fronts.is_empty() and kit.is_empty()) or view.miniature or not StreetDressing.is_street(catalogue, view.id):
		LapSpy_room_town.lap("room_town:263")
		return
	LapSpy_room_town.lap("room_town:264")
	if not kit.is_empty():
		LapSpy_room_town.lap("room_town:265")
		facing_bays(view, catalogue, kit)
		LapSpy_room_town.lap("room_town:266")
		return
	LapSpy_room_town.lap("room_town:267")
	if catalogue.layout.rect_of(view.id).size != Vector2.ONE or PlayZone.has(catalogue, view.id):
		LapSpy_room_town.lap("room_town:268")
		return
	LapSpy_room_town.lap("room_town:269")
	var lane := HouseKitCrown.street_widths(view.id)
	LapSpy_room_town.lap("room_town:270")
	var bend := StreetDressing.lane_bend(catalogue, view.id)
	LapSpy_room_town.lap("room_town:271")
	var plots: Array[Rect2] = []
	LapSpy_room_town.lap("room_town:272")
	var group := AlleyHouses.new()
	LapSpy_room_town.lap("room_town:273")
	group.name = "AlleyHouses"
	LapSpy_room_town.lap("room_town:274")
	for direction: String in fronts:
		LapSpy_room_town.lap("room_town:275")
		var side := Grid.SIDES.find(direction)
		LapSpy_room_town.lap("room_town:276")
		var plot := alley_plot(lane, side, bend)
		LapSpy_room_town.lap("room_town:277")
		if not plot.has_area() or not catalogue.room_table.leads(view.id, direction).is_empty():
			LapSpy_room_town.lap("room_town:278")
			continue
		LapSpy_room_town.lap("room_town:279")
		if view.open_sides[side] or direction in view.doors or bool(view.shell_facts.sides[side][ShellFacts.SEGMENTED]):
			LapSpy_room_town.lap("room_town:280")
			continue
		LapSpy_room_town.lap("room_town:281")
		var top := -INF
		LapSpy_room_town.lap("room_town:282")
		var bottom := INF
		LapSpy_room_town.lap("room_town:283")
		for u: float in [0.0, 0.5, 1.0]:
			LapSpy_room_town.lap("room_town:284")
			for v: float in [0.0, 0.5, 1.0]:
				LapSpy_room_town.lap("room_town:285")
				var at := plot.position + plot.size * Vector2(u, v)
				LapSpy_room_town.lap("room_town:286")
				var level := DrawnGround.in_room(view, Vector3(at.x, 0.0, at.y))
				LapSpy_room_town.lap("room_town:287")
				top = maxf(top, level)
				LapSpy_room_town.lap("room_town:288")
				bottom = minf(bottom, level)
		LapSpy_room_town.lap("room_town:289")
		if not is_finite(top) or not is_finite(bottom) or top - bottom > 1.0:
			LapSpy_room_town.lap("room_town:290")
			continue
		LapSpy_room_town.lap("room_town:291")
		if plots.is_empty():
			LapSpy_room_town.lap("room_town:292")
			view.add_child(group)
		LapSpy_room_town.lap("room_town:293")
		plots.append(plot)
		LapSpy_room_town.lap("room_town:294")
		var holder := Node3D.new()
		LapSpy_room_town.lap("room_town:295")
		holder.name = direction
		LapSpy_room_town.lap("room_town:296")
		group.add_child(holder)
		LapSpy_room_town.lap("room_town:297")
		var middle := plot.get_center()
		LapSpy_room_town.lap("room_town:298")
		var centre := Vector3(middle.x, top + StreetDressing.SIDEWALK_HEIGHT, middle.y)
		LapSpy_room_town.lap("room_town:299")
		var size := Vector3(plot.size.x, centre.y - bottom + 0.35, plot.size.y)
		LapSpy_room_town.lap("room_town:300")
		var base := AABB(centre - size * 0.5 - Vector3.UP * size.y * 0.5, size)
		LapSpy_room_town.lap("room_town:301")
		HouseKitCrown.add_course(holder, "Foundation", [base], HouseScans.material_for("stone"))
		LapSpy_room_town.lap("room_town:302")
		var stretch := Vector3(plot.size.x / Grid.SIZE, 0.68, plot.size.y / Grid.SIZE)
		LapSpy_room_town.lap("room_town:303")
		HouseKitCrown.stand_house(holder, TypedRead.text(fronts, direction), centre, view.id + direction, stretch)
	LapSpy_room_town.lap("room_town:304")
	if plots.is_empty():
		LapSpy_room_town.lap("room_town:305")
		group.free()
	else:
		LapSpy_room_town.lap("room_town:307")
		group.plots = plots

## The town pack in this room's colours.
##
## Its own source material rather than the mesh's: the pack's models name a colour sheet it
## does not ship, so every imported material is flat white and a house drawn from it has no
## timber on it at all.
##
## Kept warmer and less muted than the ground around it. A region's palette is chosen for
## rock and vegetation, and putting a Grey Havens grey through a timber wall leaves a dark
## slab where a house should be: built things are the one part of a landscape that has a
## colour of its own.
static func town_material(view: MapRoomView) -> ShaderMaterial:
	LapSpy_room_town.lap("room_town:320")
	return Palette.shade(TownKit.source_material(), view.kit_tint.lerp(Color.WHITE, 0.55),
		maxf(view.kit_saturation, 0.55), 0.03)

const PLOT_COVER := 0.02

static func street_plot(view: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_room_town.lap("room_town:326")
	var plots: Dictionary = JsonFile.fixed("res://data/house_kit/street_plots.json")
	LapSpy_room_town.lap("room_town:327")
	var plot := TypedRead.dict(plots, OverlayKeys.stable_key(catalogue, view.id))
	LapSpy_room_town.lap("room_town:328")
	if plot.is_empty():
		LapSpy_room_town.lap("room_town:329")
		return
	LapSpy_room_town.lap("room_town:330")
	var layout := catalogue.layout
	LapSpy_room_town.lap("room_town:331")
	var frame := layout.frame_of(view.id)
	LapSpy_room_town.lap("room_town:332")
	var direction := TypedRead.text(plot, "side")
	LapSpy_room_town.lap("room_town:333")
	var side := Grid.SIDES.find(direction)
	LapSpy_room_town.lap("room_town:334")
	if side < 0 or frame != TypedRead.text(plot, "frame") or not StreetDressing.is_street(catalogue, view.id):
		LapSpy_room_town.lap("room_town:335")
		return
	LapSpy_room_town.lap("room_town:336")
	var lot := layout.rect_of(view.id)
	LapSpy_room_town.lap("room_town:337")
	if lot.size != Vector2.ONE or not catalogue.room_table.leads(view.id, direction).is_empty():
		LapSpy_room_town.lap("room_town:338")
		return
	LapSpy_room_town.lap("room_town:339")
	var normal := RectIndex.side_normal(side)
	LapSpy_room_town.lap("room_town:340")
	lot.position += Vector2(normal.x, -normal.z)
	LapSpy_room_town.lap("room_town:341")
	var level := layout.storey_of(view.id)
	LapSpy_room_town.lap("room_town:342")
	for floor_index: int in range(level - 1, level + 3):
		LapSpy_room_town.lap("room_town:343")
		if not layout.is_free(lot, frame, floor_index):
			LapSpy_room_town.lap("room_town:344")
			return
	LapSpy_room_town.lap("room_town:345")
	var land := FrameLandFile.of(catalogue)
	LapSpy_room_town.lap("room_town:346")
	var floor_y := SpaceRead.floor_in_frame(layout, view.id, frame)
	LapSpy_room_town.lap("room_town:347")
	var bottom := floor_y
	LapSpy_room_town.lap("room_town:348")
	var top := floor_y + StreetDressing.SIDEWALK_HEIGHT
	LapSpy_room_town.lap("room_town:349")
	var per := TypedRead.int_of(land.header, "per", 8)
	LapSpy_room_town.lap("room_town:350")
	for y: int in per:
		LapSpy_room_town.lap("room_town:351")
		for x: int in per:
			LapSpy_room_town.lap("room_town:352")
			var sample := lot.position + Vector2(x + 0.5, y + 0.5) / float(per)
			LapSpy_room_town.lap("room_town:353")
			var ground := land.bed_at(frame, sample)
			LapSpy_room_town.lap("room_town:354")
			if not is_finite(ground) or not land.body_at(frame, sample).is_empty() or ground > floor_y + 0.35:
				LapSpy_room_town.lap("room_town:355")
				return
			LapSpy_room_town.lap("room_town:356")
			bottom = minf(bottom, ground)
			LapSpy_room_town.lap("room_town:357")
			top = maxf(top, ground + PLOT_COVER)
	LapSpy_room_town.lap("room_town:358")
	var centre := normal * Grid.SIZE + Vector3.UP * (top - floor_y)
	LapSpy_room_town.lap("room_town:359")
	var size := Vector3(Grid.SIZE, top - bottom + 0.35, Grid.SIZE)
	LapSpy_room_town.lap("room_town:360")
	var base := AABB(centre - size * 0.5 - Vector3.UP * size.y * 0.5, size)
	LapSpy_room_town.lap("room_town:361")
	HouseKitCrown.add_course(view, "PlotBase", [base], StreetDressing.edge_material(StreetDressing.paving_of(view), false))
	LapSpy_room_town.lap("room_town:362")
	HouseKitCrown.stand_house(view, TypedRead.text(plot, "design"), centre, view.id)
