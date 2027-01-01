class_name RoomTown
extends RefCounted

const COURTS := "res://data/house_kit/fort_courts.json"

static func build_court(view: MapRoomView, court: Dictionary) -> void:
	var seat := HouseKitParts.point(court, "seat")
	var rise := Vector3.UP * DrawnGround.in_room(view, seat)
	var plans := TypedRead.arr(court, "courses")
	for course: Dictionary in plans:
		var side := Grid.SIDES.find(TypedRead.text(course, "side"))
		var plan: Array[Dictionary] = [{"crown": course, "shift": rise}]
		var draft := HouseDraft.ready_for(null, view.id, plan, false)
		for node: MeshInstance3D in draft.pour.nodes():
			PieceSurfaces.dress(node, {&"house_shade": HouseKitCrown.shade_of(view.id)})
			view.add_child(node)
			if side >= 0:
				view.fade_with_side(side, node)
	var cut := TypedRead.arr(court, "cut")
	if cut.size() == 4:
		LandHoles.mark_rect(view, Transform3D.IDENTITY, Rect2(TypedRead.num_of(cut[0]), TypedRead.num_of(cut[1]), TypedRead.num_of(cut[2]), TypedRead.num_of(cut[3])))

static func in_town(view: MapRoomView) -> bool:
	var catalogue: MapCatalogue = view.catalogue_of()
	return TownKit.available() and view.terrain in ["CITY", "INDOORS"] and not view.bridge \
		and (catalogue == null or not BakedRooms.flag(catalogue, view.id, "natural_city"))

static func houses_ahead(view: MapRoomView) -> Dictionary[String, String]:
	var designs: Dictionary[String, String] = {}
	var catalogue: MapCatalogue = view.catalogue_of()
	if catalogue == null or view.terrain != "CITY" or not in_town(view):
		return designs
	var plot := plot_beside(view, catalogue)
	if not plot.is_empty():
		designs[view.id] = TypedRead.text(plot, "design")
	var fronts := alley_fronts(view, catalogue)
	for direction: String in fronts:
		designs[view.id + direction] = TypedRead.text(fronts, direction)
	return designs

static func build_town(view: MapRoomView) -> void:
	if view.surfaced:
		var courts := TypedRead.dict_of(JsonFile.fixed(COURTS))
		if courts.has(view.id):
			build_court(view, TypedRead.dict(courts, view.id))
	if not in_town(view):
		return
	var catalogue: MapCatalogue = view.catalogue_of()
	StreetDressing.build(view, catalogue)
	if catalogue != null and view.terrain == "CITY":
		street_plot(view, catalogue)
		alley_houses(view, catalogue)
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.id + ":town").hash()
	var street: bool = view.terrain == "CITY" and view.frontage > 0
	build_town_props(view, rng, TownKit.STREET_PROPS if street else TownKit.INDOOR_PROPS)

## Where to put a piece so that it stands on the ground at `point`.
##
## `basis` is the turn and scale it will be drawn with, so the bounds are the ones it will
## actually occupy rather than the ones the model was authored with. The pack's models are
## not centred on their origins and do not agree about where their floor is.
static func grounded(view: MapRoomView, mesh: Mesh, basis: Basis, point: Vector3) -> Vector3:
	return point - Vector3.UP * bounds(view, mesh, basis).position.y

## A mesh's bounds once turned and scaled. A Basis alone cannot transform an AABB, so it is
## given an origin here rather than at each call.
static func bounds(view: MapRoomView, mesh: Mesh, basis: Basis) -> AABB:
	return Transform3D(basis, Vector3.ZERO) * mesh.get_aabb()

## A few things left about: crates against a wall, a bench, a woodpile. Kept out of the
## middle for the same reason the trees are.
static func build_town_props(view: MapRoomView, rng: RandomNumberGenerator, choices: Array[String]) -> void:
	if choices.is_empty():
		return
	var things := Node3D.new()
	things.name = "TownProps"
	view.add_child(things)
	var lane := HouseKitCrown.street_widths(view.id)
	var bend := StreetDressing.lane_bend(view.catalogue_of(), view.id)
	var plot := StreetDressing.breadth(view.catalogue_of(), view.id)
	for i: int in range(3):
		if rng.randf() > 0.45:
			continue
		var piece: String = choices[rng.randi() % choices.size()]
		var mesh: Mesh = TownKit.mesh(piece)
		if mesh == null:
			continue
		# Against the sides, never across the walkable cross in the middle.
		var along: float = rng.randf_range(-6.2, 6.2)
		var out: float = rng.randf_range(4.0, 6.8) * (1.0 if rng.randf() < 0.5 else -1.0)
		var point := Vector3(along, 0.0, out) if rng.randf() < 0.5 else Vector3(out, 0.0, along)
		# A crate is knee high whatever the pack thought, so props are sized by height too.
		var wanted: float = rng.randf_range(0.5, 0.95) * (2.6 if piece in TownKit.LANDMARKS else 1.0)
		var scale: float = wanted / TownKit.height_of(piece)
		var node := MeshInstance3D.new()
		node.name = "Prop_" + piece
		node.mesh = mesh
		node.material_override = town_material(view)
		node.scale = Vector3.ONE * scale
		node.rotation = Vector3(0.0, TownKit.facing(piece) + rng.randf_range(0.0, TAU), 0.0)
		# On the ground there, which slopes towards a side where a room beside is raised.
		node.position = grounded(view, mesh, node.basis, point) + Vector3.UP * DrawnGround.in_room(view, point)
		var box: AABB = node.transform * mesh.get_aabb()
		if overlaps_alley(view, box) or (bend != Vector2.ZERO and StreetDressing.in_lane(lane, bend, box.get_center(), maxf(box.size.x, box.size.z) * 0.5, plot)):
			node.free()
			continue
		node.set_meta("decorative", true)
		things.add_child(node)

const PLOT_STEPS: int = 16

static func alley_plot(lane: Vector4, side: int, bend: Vector2 = Vector2.ZERO,
		units: Vector2 = Vector2.ONE, setback_m: float = 0.0) -> Rect2:
	if lane.y <= 0.0 or side < 0 or side >= Grid.SIDES.size() or side % 2 != int(lane.w):
		return Rect2()
	var across_units := units[side % 2]
	if across_units <= 0.0 or units[1 - side % 2] != 1.0:
		return Rect2()
	var half_run := Grid.SIZE * 0.30
	var far := Grid.SIZE * 0.5
	var toward := bend * (-1.0 if side < 2 else 1.0)
	var middle := 0.0
	if toward.x > 0.0 and toward.y <= 0.0:
		middle = far - half_run
	elif toward.y > 0.0 and toward.x <= 0.0:
		middle = half_run - far
	if setback_m < 0.0 or setback_m >= half_run:
		return Rect2()
	half_run -= setback_m
	far -= setback_m / across_units
	var edge := lane.y * 0.5
	for step: int in range(PLOT_STEPS + 1):
		edge = maxf(edge, StreetDressing.bent_edge(lane, bend, side, middle + half_run * (step * 2.0 / PLOT_STEPS - 1.0), units))
	var near := (edge + StreetDressing.CURB_WIDTH + 0.15) / across_units
	if far - near < 4.0 or (far - near) * across_units < 3.0:
		return Rect2()
	var normal := RectIndex.side_normal(side)
	var across := Vector2(normal.x, normal.z)
	var size := across.abs() * (far - near) + across.orthogonal().abs() * half_run * 2.0
	return Rect2(across * (near + far) * 0.5 + across.orthogonal().abs() * middle - size * 0.5, size)

class AlleyHouses extends Node3D:
	var plots: Array[Rect2] = []

static func alley_plots(view: Node) -> Array[Rect2]:
	var houses := view.get_node_or_null("AlleyHouses") as AlleyHouses
	if houses == null:
		return []
	return houses.plots

static func overlaps_alley(view: MapRoomView, box: AABB) -> bool:
	var rect := Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))
	for plot: Rect2 in alley_plots(view):
		if plot.intersects(rect):
			return true
	return false

static func bay_plot(lane: Vector4, units: Vector2, side: int, end: float) -> Rect2:
	var axis := side % 2
	var along := 1 - axis
	var far := StreetDressing.HALF * units[axis]
	var run := CaveKit.SEGMENT
	var outer := (run + 1.0) / units[along]
	if outer > StreetDressing.HALF - StreetDressing.RUN_MIN or axis != int(lane.w):
		return Rect2()
	var near := lane.y * 0.5 + StreetDressing.CURB_WIDTH + 0.01
	if far - near < 1.1 or far - near > 2.5:
		return Rect2()
	var size := Vector2.ZERO
	var centre := Vector2.ZERO
	size[axis] = (far - near) / units[axis]
	size[along] = run / units[along]
	centre[axis] = (far + near) * (0.5 if side >= 2 else -0.5) / units[axis]
	centre[along] = end * (1.0 + run * 0.5) / units[along]
	return Rect2(centre - size * 0.5, size)

static func bay_levels(view: MapRoomView, plot: Rect2) -> Vector2:
	var levels := Vector2(INF, -INF)
	for x: float in [plot.position.x, plot.get_center().x, plot.end.x]:
		for z: float in [plot.position.y, plot.get_center().y, plot.end.y]:
			var level := DrawnGround.in_room(view, Vector3(x, 0.0, z))
			levels.x = minf(levels.x, level)
			levels.y = maxf(levels.y, level)
	return Vector2(levels.x - 0.06, levels.y + StreetDressing.CURB_HEIGHT + 0.04)

static func bay_limestone(tint: String) -> Material:
	var values := HouseScans.scan_values("white_stone", tint)
	if values.is_empty():
		return MaterialLibrary.standard(Color(tint), 0.6)
	values["even"] = 0.85
	values["bump"] = 0.06
	return MaterialLibrary.shaded_with(Palette.HOUSE_WALL, values)

static func bay_band(bands: Array[AABB], half: float, depth: float, y: float, height: float, projection: float) -> void:
	var outer := half + projection
	var front := -depth * 0.5 + 0.05 - projection
	var joint := -depth * 0.5 + 0.07
	bands.append(AABB(Vector3(-outer, y, front), Vector3(outer * 2.0, height, joint - front)))
	var thickness := projection + 0.02
	for edge: float in [-outer, outer - thickness]:
		bands.append(AABB(Vector3(edge, y, joint), Vector3(thickness, height, depth * 0.5 - joint)))

static func window_bay(group: Node3D, centre: Vector3, normal: Vector3, depth: float, footing: float,
		front: Mesh, cheek: Mesh, finish: Material, returns: Material, tracery: Mesh) -> void:
	var holder := Node3D.new()
	group.add_child(holder)
	holder.basis = Basis.looking_at(-normal)
	holder.position = centre
	var bounds := front.get_aabb()
	var window := MeshInstance3D.new()
	window.mesh = front
	window.material_override = finish
	window.position.z = -depth * 0.5 - bounds.position.z
	holder.add_child(window)
	var reach := depth - 0.058
	var half := bounds.size.x * 0.5 + 0.006
	var skirt := half + 0.05
	for flank: float in [-1.0, 1.0]:
		var panel := MeshInstance3D.new()
		panel.mesh = cheek
		panel.material_override = returns
		panel.rotation.y = -flank * PI * 0.5
		panel.scale.x = reach / cheek.get_aabb().size.x
		panel.position = Vector3(flank * (skirt + cheek.get_aabb().position.z), 0.0, (depth - reach) * 0.5)
		holder.add_child(panel)
	var face := -depth * 0.5
	var base := AABB(Vector3(-skirt, -footing, face - 0.01), Vector3(skirt * 2.0, footing, depth + 0.01))
	var limestone := bay_limestone("b8b8b0")
	HouseKitCrown.add_course(holder, "Plinth", [base], limestone)
	var bands: Array[AABB] = []
	for height: float in [0.44, 0.92]:
		bay_band(bands, half, depth, height, 0.05, 0.04)
		bay_band(bands, half, depth, height - 0.025, 0.025, 0.024)
	for edge: float in [-skirt - 0.004, skirt - 0.116]:
		bands.append(AABB(Vector3(edge, 0.0, face - 0.004), Vector3(0.12, 0.415, 0.13)))
	for edge: float in [-half - 0.015, half - 0.05]:
		bands.append(AABB(Vector3(edge, 0.32, face + 0.035), Vector3(0.065, 3.48, 0.07)))
	HouseKitCrown.add_course(holder, "Stringcourse", bands, bay_limestone("f7f2e3"))
	var leaves := MeshInstance3D.new()
	leaves.name = "Leaves"
	leaves.mesh = tracery
	leaves.position.z = face + 0.05
	leaves.material_override = MaterialLibrary.standard(Color("77958f"), 0.52, 0, 0.18)
	holder.add_child(leaves)
	var cap := Vector3(skirt * 2.0 + 0.02, 0.12, depth + 0.04)
	HouseKitCrown.add_course(holder, "Coping", [AABB(Vector3(-cap.x * 0.5, bounds.end.y - 0.02, depth * 0.5 - cap.z), cap)], limestone)

static func warm_drawn() -> Array[Dictionary]:
	var kit := "havens_house"
	var front := CaveKit.mesh("wall_detail", WallKits.base(kit), kit)
	var cheek := CaveKit.mesh("wall_half", WallKits.base(kit), kit)
	if front == null or cheek == null:
		return []
	var group := AlleyHouses.new()
	window_bay(group, Vector3.ZERO, Vector3.FORWARD, 1.5, 0.3, front, cheek,
		HavensCarving.honed(front), HavensCarving.honed(cheek), HavensCarving.new().well_window())
	return [{"piece": group, "bare": true}]

static func facing_bays(view: MapRoomView, catalogue: MapCatalogue, kit: String) -> void:
	var lane := HouseKitCrown.street_widths(view.id)
	if lane.y <= 0.0 or not StreetDressing.lane_bend(catalogue, view.id).is_zero_approx():
		return
	var units := StreetDressing.breadth(catalogue, view.id)
	var axis := int(lane.w)
	for side: int in [axis, axis + 2]:
		var direction: String = Grid.SIDES[side]
		if view.open_sides[side] or direction in view.doors or not catalogue.room_table.leads(view.id, direction).is_empty():
			return
	var front := CaveKit.mesh("wall_detail", WallKits.base(kit), kit)
	var cheek := CaveKit.mesh("wall_half", WallKits.base(kit), kit)
	if front == null or cheek == null:
		return
	var finish := HavensCarving.honed(front)
	var returns := HavensCarving.honed(cheek)
	var tracery := HavensCarving.new().well_window()
	var group := AlleyHouses.new()
	group.name = "AlleyHouses"
	group.scale = Vector3(1.0 / units.x, 1.0, 1.0 / units.y)
	for side: int in [axis, axis + 2]:
		for end: float in [-1.0, 1.0]:
			var plot := bay_plot(lane, units, side, end)
			if not plot.has_area():
				group.free()
				return
			var at := plot.get_center()
			var levels := bay_levels(view, plot)
			var centre := Vector3(at.x * units.x, levels.y, at.y * units.y)
			window_bay(group, centre, RectIndex.side_normal(side), plot.size[axis] * units[axis],
				levels.y - levels.x, front, cheek, finish, returns, tracery)
			group.plots.append(plot)
	view.add_child(group)

static func alley_fronts(view: MapRoomView, catalogue: MapCatalogue) -> Dictionary:
	var profile := HouseKitCrown.street_profile(view.id)
	var fronts := TypedRead.dict(profile, "fronts")
	if fronts.is_empty() or not TypedRead.text(profile, "bay_kit").is_empty() or view.miniature or not StreetDressing.is_street(catalogue, view.id) \
			or PlayZone.has(catalogue, view.id):
		return {}
	var free := {}
	for direction: String in fronts:
		var side: Dictionary = view.shell_facts.sides[Grid.SIDES.find(direction)]
		if catalogue.room_table.leads(view.id, direction).is_empty() and not bool(side[ShellFacts.SEGMENTED]):
			free[direction] = fronts[direction]
	return free

static func alley_houses(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var profile := HouseKitCrown.street_profile(view.id)
	var kit := TypedRead.text(profile, "bay_kit")
	if not kit.is_empty():
		if not view.miniature and StreetDressing.is_street(catalogue, view.id):
			facing_bays(view, catalogue, kit)
		return
	var fronts := alley_fronts(view, catalogue)
	if fronts.is_empty():
		return
	var lane := HouseKitCrown.street_widths(view.id)
	var bend := StreetDressing.lane_bend(catalogue, view.id)
	var plots: Array[Rect2] = []
	var group := AlleyHouses.new()
	group.name = "AlleyHouses"
	for direction: String in fronts:
		var side := Grid.SIDES.find(direction)
		var plot := alley_plot(lane, side, bend, StreetDressing.breadth(catalogue, view.id), TypedRead.num(profile, "front_setback_m"))
		if not plot.has_area() or view.open_sides[side] or direction in view.doors:
			continue
		var top := -INF
		var bottom := INF
		for u: float in [0.0, 0.5, 1.0]:
			for v: float in [0.0, 0.5, 1.0]:
				var at := plot.position + plot.size * Vector2(u, v)
				var level := DrawnGround.in_room(view, Vector3(at.x, 0.0, at.y))
				top = maxf(top, level)
				bottom = minf(bottom, level)
		if not is_finite(top) or not is_finite(bottom) or top - bottom > 1.0:
			continue
		if plots.is_empty():
			view.add_child(group)
		plots.append(plot)
		var holder := Node3D.new()
		holder.name = direction
		group.add_child(holder)
		var middle := plot.get_center()
		var centre := Vector3(middle.x, top + StreetDressing.SIDEWALK_HEIGHT, middle.y)
		var size := Vector3(plot.size.x, centre.y - bottom + 0.35, plot.size.y)
		var base := AABB(centre - size * 0.5 - Vector3.UP * size.y * 0.5, size)
		HouseKitCrown.add_course(holder, "Foundation", [base], HouseScans.material_for("stone"))
		var stretch := Vector3(plot.size.x / Grid.SIZE, 0.68, plot.size.y / Grid.SIZE)
		stand_laid(view, holder, TypedRead.text(fronts, direction), centre, view.id + direction, stretch)
	if plots.is_empty():
		group.free()
	else:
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
	return Palette.shade(TownKit.source_material(), view.kit_tint.lerp(Color.WHITE, 0.55),
		maxf(view.kit_saturation, 0.55), 0.03)

const PLOT_COVER := 0.02

static func adjoining_lot(street: Rect2, side: int, inset_m: float = 0.0, depth_m: float = Grid.SIZE) -> Rect2:
	if street.size[1 - side % 2] != 1.0 or inset_m < 0.0 or inset_m * 2.0 >= minf(Grid.SIZE, depth_m):
		return Rect2()
	var step := Grid.OFFSETS[side]
	var extent := Vector2.ONE
	extent[side % 2] = depth_m / Grid.SIZE
	var middle := street.get_center() + Vector2(step.x, step.y) * (street.size + extent) * 0.5
	return Rect2(middle - extent * 0.5, extent).grow(-inset_m / Grid.SIZE)

static func plot_lost(view: MapRoomView, direction: String, why: String) -> void:
	push_warning("RoomTown: the planned house %s of room %s is not built: %s" % [direction, view.id, why])

static func stand_laid(view: MapRoomView, holder: Node3D, design: String, centre: Vector3, edge: String, stretch: Vector3) -> void:
	var ahead: HouseDraft = view.houses_laid.get(edge)
	view.houses_laid.erase(edge)
	HouseKitCrown.stand_house(holder, design, centre, edge, stretch, "", ahead)

static func plot_row(view: MapRoomView, catalogue: MapCatalogue) -> Dictionary:
	var plots: Dictionary = JsonFile.fixed("res://data/house_kit/street_plots.json")
	return TypedRead.dict(plots, OverlayKeys.stable_key(catalogue, view.id))

static func plot_beside(view: MapRoomView, catalogue: MapCatalogue) -> Dictionary:
	var plot := plot_row(view, catalogue)
	var direction := TypedRead.text(plot, "side")
	if not direction in Grid.SIDES or catalogue.layout.frame_of(view.id) != TypedRead.text(plot, "frame") \
			or not StreetDressing.is_street(catalogue, view.id) or not catalogue.room_table.leads(view.id, direction).is_empty():
		return {}
	return plot

static func street_plot(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var plot := plot_beside(view, catalogue)
	if plot.is_empty():
		var planned := plot_row(view, catalogue)
		if not planned.is_empty():
			plot_lost(view, TypedRead.text(planned, "side"), "the room is no street with that side free in the frame %s" % TypedRead.text(planned, "frame"))
		return
	var layout := catalogue.layout
	var frame := layout.frame_of(view.id)
	var street := layout.rect_of(view.id)
	var lot := adjoining_lot(street, Grid.SIDES.find(TypedRead.text(plot, "side")), TypedRead.num(plot, "inset_m"), TypedRead.num(plot, "depth_m", Grid.SIZE))
	if not lot.has_area():
		plot_lost(view, TypedRead.text(plot, "side"), "the side is no whole cell long")
		return
	var level := layout.storey_of(view.id)
	for floor_index: int in range(level - 1, level + 3):
		if not layout.is_free(lot, frame, floor_index):
			plot_lost(view, TypedRead.text(plot, "side"), "another room takes the lot on storey %d" % floor_index)
			return
	var land := FrameLandFile.of(catalogue)
	var floor_y := SpaceRead.floor_in_frame(layout, view.id, frame)
	var bottom := floor_y
	var top := floor_y + StreetDressing.SIDEWALK_HEIGHT
	var per := TypedRead.int_of(land.header, "per", 8)
	var samples := (lot.size * per).ceil()
	for y: int in int(samples.y):
		for x: int in int(samples.x):
			var sample := lot.position + lot.size * Vector2(x + 0.5, y + 0.5) / samples
			var ground := land.bed_at(frame, sample)
			if not is_finite(ground) or not land.body_at(frame, sample).is_empty() or ground > floor_y + 0.35:
				plot_lost(view, TypedRead.text(plot, "side"), "the ground of the lot is missing, under water or higher than the street")
				return
			bottom = minf(bottom, ground)
			top = maxf(top, ground + PLOT_COVER)
	var offset := (lot.get_center() - street.get_center()) / street.size * Grid.SIZE
	var centre := Vector3(offset.x, top - floor_y, -offset.y)
	var back := RectIndex.shape_back(street.size / lot.size)
	var size := back * Vector3(Grid.SIZE, top - bottom + 0.35, Grid.SIZE)
	var base := AABB(centre - size * 0.5 - Vector3.UP * size.y * 0.5, size)
	HouseKitCrown.add_course(view, "PlotBase", [base], StreetDressing.edge_material(StreetDressing.paving_of(view), false))
	var scale_xz := 1.0 if TypedRead.flag(plot, "fill") else 0.85
	stand_laid(view, view, TypedRead.text(plot, "design"), centre, view.id, back * Vector3(scale_xz, 1.0, scale_xz))
