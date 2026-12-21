class_name RoomTown
extends RefCounted

## What a settlement puts in a room: the props left about, and the stairs of the town and
## cave kits. Moved out of MapRoomView as a group (the optimisation plan's R2); each function takes the room it builds in
## as `view`, which keeps the state; callers call it here (no forwarders).

## No random house fronts along streets. Only explicitly requested, surveyed plots are built.
## Previously, the pack's cottages and the houses made for
## our rooms stood against a street's sides as fronts, and in a town they looked silly whichever model (the user,
## 2026-11-07: "Please remove them from all cities. They may be placed outside in the outdoor map"; FEAT.116). A house
## beside a room of the open land stays (the readings' frontage props, MapProps).
static func build_town(view: MapRoomView) -> void:
	if not TownKit.available() or not view.terrain in ["CITY", "INDOORS"] or view.bridge:
		return
	# A town's room of natural ground (MapPresentation.natural_city(), MAPEDIT.37: Rocky Crag 1619) has no street's houses or props.
	var catalogue: MapCatalogue = view._catalogue
	if catalogue != null and BakedRooms.flag(catalogue, view.id, "natural_city"):
		return
	if catalogue != null and view.terrain == "CITY":
		street_plot(view, catalogue)
		alley_houses(view, catalogue)
	StreetDressing.build(view, catalogue)
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.id + ":town").hash()
	# A city room under a roof -- a dwarves' delving, a shop -- is furnished, not a street.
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
		if view.has_node("AlleyHouses") and overlaps_alley(view, node.transform * mesh.get_aabb()):
			node.free()
			continue
		node.set_meta("decorative", true)
		things.add_child(node)

static func alley_plot(lane: Vector4, side: int) -> Rect2:
	if lane.y <= 0.0 or side < 0 or side >= Grid.SIDES.size() or side % 2 != int(lane.w):
		return Rect2()
	var half_run := Grid.SIZE * 0.30
	var edge := maxf(StreetDressing.lane_edge(lane, -half_run), StreetDressing.lane_edge(lane, half_run))
	var near := maxf(edge, lane.y * 0.5) + StreetDressing.FRONT_MARGIN
	var far := Grid.SIZE * 0.5
	if far - near < 4.0:
		return Rect2()
	var normal := RectIndex.side_normal(side)
	var across := Vector2(normal.x, normal.z)
	var size := across.abs() * (far - near) + across.orthogonal().abs() * half_run * 2.0
	return Rect2(across * (near + far) * 0.5 - size * 0.5, size)

static func corner_plot(lane: Vector4, side: int, end_side: int, face: Dictionary) -> Rect2:
	if lane.y <= 0.0 or side < 0 or end_side < 0 or side % 2 != int(lane.w) or side % 2 == end_side % 2:
		return Rect2()
	var sign_end := -1.0 if end_side < 2 else 1.0
	var clearance := 2.8
	if not face.is_empty():
		var entry := RoomAttach.doorway(face, side, Vector2.ONE)
		if entry.y <= 0.0 or TypedRead.flag(face, "secret"):
			return Rect2()
		clearance = maxf(clearance, sign_end * entry.x + entry.y + 1.0)
	var far := Grid.SIZE * 0.5 - 0.65
	var edge := maxf(StreetDressing.lane_edge(lane, sign_end * clearance), StreetDressing.lane_edge(lane, sign_end * far))
	var near := maxf(edge, lane.y * 0.5) + StreetDressing.FRONT_MARGIN
	if far - clearance < 4.0 or far - near < 4.0:
		return Rect2()
	var normal := RectIndex.side_normal(side)
	var along := RectIndex.side_normal(end_side)
	var centre := (normal * (near + far) + along * (clearance + far)) * 0.5
	var size := normal.abs() * (far - near) + along.abs() * (far - clearance)
	return Rect2(Vector2(centre.x, centre.z) - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z))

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

static func alley_houses(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var profile := HouseKitCrown.street_profile(view.id)
	var fronts := TypedRead.dict(profile, "fronts")
	if fronts.is_empty() or view.miniature or not StreetDressing.is_street(catalogue, view.id):
		return
	if catalogue.layout.rect_of(view.id).size != Vector2.ONE or PlayZone.has(catalogue, view.id):
		return
	var lane := HouseKitCrown.street_widths(view.id)
	var plots: Array[Rect2] = []
	var group := AlleyHouses.new()
	group.name = "AlleyHouses"
	for direction: String in fronts:
		var side := Grid.SIDES.find(direction)
		var end_side := Grid.SIDES.find(TypedRead.text(profile, "front_end"))
		if side < 0:
			continue
		var shell: Dictionary = view.shell_facts.sides[side]
		var segmented := TypedRead.flag(shell, ShellFacts.SEGMENTED)
		if segmented and (TypedRead.flag(shell, ShellFacts.OPENED) or TypedRead.flag(shell, ShellFacts.WITH_DOOR)):
			continue
		var ways := ExitRule.of_room(catalogue.rooms, view.id, direction)
		var plot := Rect2()
		if ways.is_empty() and not view.open_sides[side] and direction not in view.doors:
			plot = alley_plot(lane, side) if end_side < 0 else corner_plot(lane, side, end_side, {})
		elif not segmented and end_side >= 0 and ways.size() == 1:
			var face := HouseDoor.entry_face(catalogue, view.id, direction)
			if TypedRead.text(face, "far") != ways[0] or catalogue.layout.frame_of(ways[0]) != catalogue.layout.frame_of(view.id):
				continue
			plot = corner_plot(lane, side, end_side, face)
		if segmented and plot.has_area():
			plot = plot.intersection(Rect2(-7.0, -7.0, 14.0, 14.0))
		if not plot.has_area():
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
		HouseKitCrown.add_course(holder, "Foundation", [base], HouseKitCrown.material_for("stone"))
		var stretch := Vector3(plot.size.x / Grid.SIZE, 0.68, plot.size.y / Grid.SIZE)
		HouseKitCrown.stand_house(holder, TypedRead.text(fronts, direction), centre, view.id + direction,
				stretch, TypedRead.text(profile, "finish"))
	if plots.is_empty():
		group.free()
	else:
		group.plots = plots
		StreetDressing.bind_alley(view, plots)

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

# Only sealed scenery, never a playable building or a substitute for one.
static func street_plot(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var plots: Dictionary = JsonFile.fixed("res://data/house_kit/street_plots.json")
	var plot := TypedRead.dict(plots, OverlayKeys.stable_key(catalogue, view.id))
	if plot.is_empty():
		return
	var layout := catalogue.layout
	var frame := layout.frame_of(view.id)
	var direction := TypedRead.text(plot, "side")
	var side := Grid.SIDES.find(direction)
	if side < 0 or frame != TypedRead.text(plot, "frame") or not StreetDressing.is_street(catalogue, view.id):
		return
	var lot := layout.rect_of(view.id)
	if lot.size != Vector2.ONE or not ExitRule.of_room(catalogue.rooms, view.id, direction).is_empty():
		return
	var normal := RectIndex.side_normal(side)
	lot.position += Vector2(normal.x, -normal.z)
	var level := layout.storey_of(view.id)
	for floor_index: int in range(level - 1, level + 3):
		if not layout.is_free(lot, frame, floor_index):
			return
	var land := FrameLandFile.of(catalogue)
	var floor_y := SpaceRead.floor_in_frame(layout, view.id, frame)
	var bottom := floor_y
	var per := TypedRead.int_of(land.header, "per", 8)
	for y: int in per:
		for x: int in per:
			var sample := lot.position + Vector2(x + 0.5, y + 0.5) / float(per)
			var ground := land.bed_at(frame, sample)
			if not is_finite(ground) or not land.body_at(frame, sample).is_empty() or ground > floor_y + 0.35:
				return
			bottom = minf(bottom, ground)
	var centre := normal * Grid.SIZE
	var size := Vector3(Grid.SIZE * 0.86, floor_y - bottom + 0.35, Grid.SIZE * 0.86)
	var base := AABB(centre - size * 0.5 - Vector3.UP * size.y * 0.5, size)
	HouseKitCrown.add_course(view, "PlotBase", [base], HouseKitCrown.material_for("stone"))
	HouseKitCrown.stand_house(view, TypedRead.text(plot, "design"), centre, view.id)
