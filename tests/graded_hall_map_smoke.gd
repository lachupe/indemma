# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const Hall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const Graded = preload("res://src/runtime/rooms/graded_hall.gd")
const MeshRays = preload("res://tests/mesh_rays.gd")
const HALF := Grid.SIZE * 0.5
const HEAD_ROOM := 3.6
const VAULTS_LEVEL := 0.05
var stepped := 0


func closed_over(grade: Dictionary, level: float, side: int, along: float, top: float) -> bool:
	return TypedRead.arr(grade, "fields").any(func(field: Array) -> bool:
		return field[0] == side and field[1] <= along and along <= field[2] and field[3] <= level and field[4] >= top)


func plan_of(room: String, map: MapCatalogue, overlay: MapOverlay, index: BuildingIndex) -> Dictionary:
	var view := MapRoomView.new()
	view.begin_build(map, overlay, room, index)
	var plan := Ceiling.plan_for(view, map, overlay)
	view.free()
	return plan


func closes_down_to(room: String, side: int, low: float, map: MapCatalogue, plan: Dictionary) -> bool:
	var scale := TypedRead.num(plan, "scale", 1.0)
	var base := Ceiling.floor_of(map, room)
	var from := (low - base) / scale
	var to := TypedRead.num(plan, "edge")
	var faces := Ceiling.mesh_for(plan).get_faces()
	var turned := Basis(Vector3.UP, -TypedRead.int_of(plan, "turn") * PI / 2.0)
	var out := turned * Ceiling.NORMALS[side]
	for hole: Vector2 in Graded.passages(map, room, side):
		for share: float in [0.1, 0.5, 0.9]:
			for along: float in [0.2, 0.5, 0.8]:
				var start := turned * (Graded.at(side, lerpf(hole.x, hole.y, along), HALF - 2.0) + Vector3.UP * lerpf(from, to, share))
				var hit := false
				for at: int in range(0, faces.size() - 2, 3):
					var met: Variant = Geometry3D.ray_intersects_triangle(start, out, faces[at], faces[at + 1], faces[at + 2])
					if met is Vector3 and ((met as Vector3) - start).length() < 3.0:
						hit = true
						break
				if not hit:
					return false
	return true


func hall_vault_meets(room: String, plan: Dictionary, map: MapCatalogue, overlay: MapOverlay, index: BuildingIndex) -> int:
	var compared := 0
	var own := Ceiling.outline_of(map, overlay, room)
	for side: int in 4:
		var beyond: String = own["across"][side]
		if beyond.is_empty():
			continue
		var theirs := Ceiling.outline_of(map, overlay, beyond)
		if theirs["hall_id"] != own["hall_id"] or str(own["hall_id"]).is_empty():
			continue
		var here := Ceiling.vault_level(map, room, own)
		var there := Ceiling.vault_level(map, beyond, theirs)
		compared += 1
		if absf(here - there) <= VAULTS_LEVEL:
			continue
		stepped += int(not Graded.passages(map, room if here > there else beyond, side if here > there else (side + 2) % 4).is_empty())
		var closed: bool = closes_down_to(room, side, there, map, plan) if here > there \
			else closes_down_to(beyond, (side + 2) % 4, here, map, plan_of(beyond, map, overlay, index))
		check(closed, "Where one hall's vault steps between %s and %s the higher one is closed down to the lower: %.2f, %.2f" % [room, beyond, here, there])
	return compared


func hall_on_a_ramp(room: String, plan: Dictionary, edge: PackedFloat32Array, map: MapCatalogue) -> void:
	var grade := TypedRead.dict(plan, "grade")
	var scale := TypedRead.num(plan, "scale", 1.0)
	var turn := TypedRead.int_of(plan, "turn")
	var faces := Ceiling.mesh_for(plan).get_faces()
	var sides: Dictionary[int, bool] = {}
	for field: Array in TypedRead.arr(grade, "fields"):
		sides[int(field[0])] = true
	for side: int in sides:
		var top := TypedRead.num_of(TypedRead.arr(plan, "tops")[side])
		var openings := Graded.passages(map, room, side)
		for run: Vector2 in Ceiling.runs_less(Vector2(-HALF, HALF), openings):
			for along: int in range(ceili(run.x), floori(run.y) + 1):
				var level := Graded.floor_at(edge, Graded.at(side, along, HALF)) / scale
				check(closed_over(grade, level, side, along, top), "Side %d of %s is closed from its ramp to the vault at %d" % [side, room, along])
	for side: int in [1, 3]:
		check(sides.has(side) == Hall.bears(plan, posmod(side + turn, 4)), "The vault of %s springs from the sides that are closed: %d" % [room, side])
		for rib: float in Hall.interior_ribs(plan):
			var local := posmod(side + turn, 4)
			var foot := Hall.pier_foot(plan, local, rib)
			var station := Graded.at(side, rib if local == 1 else -rib, HALF)
			check(is_nan(foot) or foot * scale <= Graded.floor_at(edge, station), "A pier of %s stands on the ramp" % room)
	for head: Array in TypedRead.arr(grade, "heads"):
		for step: int in range(1, 12):
			for out: float in [6.7, 6.9, 7.3, 7.7, 7.8]:
				var point := Graded.at(int(head[0]), lerpf(float(head[1]), float(head[2]), step / 12.0), out)
				var from := point + Vector3.UP * Graded.floor_at(edge, point) / scale
				var clear := MeshRays.over(faces, Basis(Vector3.UP, -turn * PI / 2.0) * from) * scale
				check(clear >= HEAD_ROOM, "Rib, corbel and beam of %s leave the way clear at %s: %.2f" % [room, point, clear])


func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not laid.error.is_empty():
		end_test(1)
		return
	var index := BuildingIndex.new()
	index.configure(laid.catalogue)
	var kit := WallKits.row("dwarven")
	var ramps := 0
	var compared := 0
	for room: String in laid.catalogue.room_table.ids():
		var edge := Graded.edge_of(laid.catalogue, room)
		if edge.is_empty() or not Hall.selected(laid.catalogue, room, kit):
			continue
		var plan := plan_of(room, laid.catalogue, laid.overlay, index)
		if plan.has("grade"):
			ramps += 1
			compared += hall_vault_meets(room, plan, laid.catalogue, laid.overlay, index)
			hall_on_a_ramp(room, plan, edge, laid.catalogue)
	check(ramps > 0, "A dwarven hall on a ramp is measured from its floor")
	check(compared > 0, "A ramp's vault is compared with the hall it belongs to")
	check(stepped > 0, "An open step of a vault is among those compared")
	end_test()
