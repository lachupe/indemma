# tier: fast
extends "res://tests/hidden_house_side_smoke.gd"

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const RoomBuild = preload("res://src/runtime/rooms/room_build.gd")
const CEILING: float = 4.03
var turned := Basis()
var edge: float = 0.0

class RowSides extends PlotSides:
	func _init(rows: Array) -> void:
		super()
		roles = PackedStringArray(["kit_wall", "kit_door"])
		_role_flags = PackedByteArray([SidePiecesFile.KIT, 0])
		data = PackedByteArray()
		data.resize(rows.size() * SidePieces.RECORD)
		for i: int in range(rows.size()):
			var row: Array = rows[i]
			var at: int = i * SidePieces.RECORD
			data.encode_u16(at + 2, int((16.0 + float(row[0])) / SidePieces.TILE * 65535.0))
			data.encode_u16(at + 4, int(7.75 / SidePieces.TILE * 65535.0))
			data.encode_u16(at + 10, int(float(row[1]) * 100.0))
			data.encode_u16(at + 12, int(float(row[2]) * 100.0))
			data.encode_u32(at + 17, 0)
			if row.size() > 3:
				data[at + 1] = 1
		tiles = {Vector2i(0, 0): Vector2i(0, rows.size())}

class WalledRows extends RowSides:
	func wall_layout(key: String) -> Array:
		return [0, [[0, 0, 403]]] if key == DOOR_EDGE else []

	func wall_spans(_wall: Array) -> Array:
		return []

class FoundEdges extends BakedEdges:
	func loaded() -> bool:
		return true

func faced(map: MapCatalogue, overlay: MapOverlay) -> bool:
	var view := MapRoomView.new()
	view.id = "home"
	view.bake_sides = RoomBuild.new(map, overlay).bake_sides("home")
	var plan := RoomCeiling.plan_for(view, map, overlay)
	view.free()
	return (plan["run_skirts"][Grid.SIDES.find("north")] as Array).any(func(run: Vector3) -> bool: return run.x < 0.0 and run.y > 0.0 and run.z < 3.0)

func found_in_play() -> void:
	var map := town(way_row("covered", "covered"))
	var edges := FoundEdges.new()
	edges.bake_pieces = WalledRows.new([[-5.0, 6.0, CEILING], [0.0, 4.0, 2.4, true], [5.0, 6.0, CEILING]])
	map.set_meta(BakedEdges.HELD, edges)
	var overlay := MapOverlay.new()
	overlay.looks = func(_id: String) -> Variant: return {}
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	check(BuildingIndex.resolved(map, "owners").has("home"), "the room's facts are the kept kind")
	var sockets := BuildingIndex.resolved(map, "sockets")
	sockets["home"] = Vector2((sockets["home"] as Vector2).x, 0.0)
	var north: Dictionary = RoomBuild.new(map, overlay).bake_sides("home")[Grid.SIDES.find("north")]
	check(north.has("shut_runs") and not north.has("storey_top"), "and its wall holds both forms, under no storey above")
	check(not faced(map, overlay), "before the find the whole wall needs no face over the way")
	policy.learn("home", "north")
	check(faced(map, overlay), "found in play, the door has its wall closed above it in the room built again")

func closed_at(mesh: Mesh, x: float, height: float) -> bool:
	var faces := mesh.get_faces()
	for t: int in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(turned * Vector3(x, height, -6.0), turned * Vector3(x, height, -9.0), faces[t], faces[t + 1], faces[t + 2]) != null:
			return true
	return false

func north_wall(rows: Array, covered: bool = false) -> Mesh:
	var map := town(way_row("", ""))
	var pieces := RowSides.new(rows)
	var view := MapRoomView.new()
	view.id = "home"
	view.boundary_styles = ["none", "wall", "none", "none"]
	view.bake_sides = [{}, {"walled": true, "top": CEILING, "own_top": CEILING, "runs": pieces.own_wall_runs(map.layout, "home", DOOR_EDGE, 0.0, covered)}] as Array[Dictionary]
	var overlay := MapOverlay.new()
	overlay.looks = func(_id: String) -> Variant: return {}
	var plan := RoomCeiling.plan_for(view, map, overlay)
	view.free()
	turned = Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0)
	edge = float(plan["edge"])
	return RoomCeiling.mesh_for(plan)

func run() -> void:
	found_in_play()
	var level := north_wall([[-4.0, 8.0, CEILING], [4.0, 8.0, CEILING]])
	check(not closed_at(level, 4.0, 3.5) and not closed_at(level, -4.0, 3.5), "a wall that reaches its ceiling gets no face down behind it")
	check(closed_at(level, 4.0, edge - 0.07) and closed_at(level, -4.0, edge - 0.07), "just under its edge a worked ceiling is closed behind a wall that reaches it, for kit walls have dipped tops")
	var slit := north_wall([[-4.0, 8.0, CEILING], [4.0, 8.0, 3.0]])
	check(closed_at(slit, 4.0, 3.5), "over the lower stretch of a side the wall is closed to the ceiling")
	check(not closed_at(slit, -4.0, 3.5), "and nothing is put behind the stretch that reaches it")
	check(not closed_at(slit, 4.0, 2.5), "nor behind the lower wall itself")
	var cover := north_wall([[-5.0, 6.0, CEILING], [0.0, 4.0, 2.4], [5.0, 6.0, CEILING]])
	check(closed_at(cover, 0.0, 3.0), "the wall over a door piece lower than the walls beside it is closed")
	var stacked := north_wall([[-4.0, 8.0, CEILING], [4.0, 8.0, 2.0]])
	check(closed_at(stacked, 4.0, 2.5), "a wall half the height of the one beside it is closed from its own top")
	var doorway := north_wall([[-5.0, 6.0, CEILING], [0.0, 4.0, 2.4, true], [5.0, 6.0, CEILING]])
	check(closed_at(doorway, 0.0, 3.0), "over a shown door lower than its ceiling the wall is closed")
	check(not closed_at(doorway, 0.0, 1.8) and not closed_at(doorway, -5.0, 3.5), "and nothing stands behind the door or the walls beside it")
	var walled := north_wall([[-5.0, 6.0, CEILING], [0.0, 4.0, 2.4, true], [5.0, 6.0, 3.0]], true)
	check(closed_at(walled, 0.0, 3.5), "a covered door beside a lower wall is closed from that wall to the ceiling")
	check(not closed_at(walled, 0.0, 2.3), "and no face is put far down behind its cover")
	check(closed_at(doorway, 0.0, 2.1), "a door's posts stand above its lintel, and no slit is left between the lintel and the wall over it")
	var bowed := north_wall([[-4.0, 8.0, CEILING], [4.0, 8.0, CEILING - 0.3]])
	check(closed_at(bowed, 4.0, CEILING - 0.6), "a wall just short of its ceiling leaves no slit where its top edge dips")
	print("room_skirt_runs_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
