class_name PaintedArch
extends RefCounted

const STANDS: float = 2.0
const PROUD: float = 0.5
const THICK: float = 1.4
const SLIVER: float = 0.1
const PLAIN_SHADE: int = 2
const OWN: Array[float] = [1.0, 1.0, 1.0]

var bays: ClosedBays
var kit: String = ""
var middle := Vector3.ZERO
var outward := Vector3.BACK
var tangent := Vector3.RIGHT

static func face_on(catalogue: MapCatalogue, edge: String) -> Array:
	if catalogue == null or catalogue.layout == null:
		return []
	for face: Array in SidePieces.sides_of(edge):
		var side := TypedRead.int_val(face[1])
		if side >= 0 and HouseKitRoofs.painted_side(catalogue.layout, str(face[0])) == side:
			return face
	return []

static func shown_on(catalogue: MapCatalogue, edge: String) -> bool:
	var face := face_on(catalogue, edge)
	return not face.is_empty() and HouseDoor.house_shut(catalogue, HouseKitRoofs.house_seen(catalogue, str(face[0])))

static func of_side(pieces: SidePieces, catalogue: MapCatalogue, edge: String, tile: Vector4i) -> PaintedArch:
	var face := face_on(catalogue, edge)
	var room := str(face[0])
	var side := TypedRead.int_val(face[1])
	var arch := PaintedArch.new()
	arch.bays = ClosedBays.of_side(pieces, catalogue, edge, tile)
	arch.kit = HouseKitRoofs.kit_of(room)
	arch.outward = RectIndex.side_normal(side)
	arch.tangent = Vector3.UP.cross(arch.outward)
	var rect := catalogue.layout.rect_of(room)
	arch.middle = RectIndex.stretch_middle(rect, side, RectIndex.side_span(rect, side)) - Vector3(tile.z * SidePieces.TILE, 0.0, -tile.w * SidePieces.TILE)
	var line := SideKitDraw.wall_line(pieces, edge, {room: true}, catalogue.layout, tile)
	return arch if absf((Vector3(line.x, line.y, line.z) - arch.middle).dot(arch.tangent)) + STANDS <= line.w + SLIVER else null

func reach_of(mesh_name: String, pose: Transform3D) -> Vector2:
	var along := (pose.origin - middle).dot(tangent)
	var half := bays.width_of(mesh_name) * pose.basis.x.length() / ClosedBays.LAPPED * 0.5
	return Vector2(along - half, along + half)

func crosses(mesh_name: String, pose: Transform3D) -> bool:
	var reach := reach_of(mesh_name, pose)
	return pose.basis.z.dot(outward) < 0.0 and reach.x < STANDS - SLIVER and reach.y > SLIVER - STANDS

func foot_in(groups: Dictionary) -> float:
	var foot := INF
	for row: Array in groups.values():
		for pose: Transform3D in SideKitDraw.poses_of(row[4]):
			if crosses(str(row[0]), pose):
				foot = minf(foot, pose.origin.y)
	return foot

func over(groups: Dictionary) -> Dictionary:
	var foot := foot_in(groups)
	var opened: Dictionary = {}
	for group: String in groups:
		var row := TypedRead.arr(groups, group)
		var mesh_name := str(row[0])
		var kept: Array = []
		var cut: Dictionary[String, Array] = {}
		for pose: Transform3D in SideKitDraw.poses_of(row[4]):
			if pose.origin.y > foot + SLIVER or not crosses(mesh_name, pose):
				kept.append(pose)
				continue
			var reach := reach_of(mesh_name, pose)
			for rest: Vector2 in [Vector2(reach.x, -STANDS), Vector2(STANDS, reach.y)]:
				if rest.y - rest.x > SLIVER:
					var part := bays.half_of(mesh_name) if rest.y - rest.x < ClosedBays.WIDE else mesh_name
					if not cut.has(part):
						cut[part] = []
					cut[part].append(fitted(part, pose, rest))
			if reach.x < -SLIVER and reach.y > -SLIVER:
				opened.merge(door(row, foot))
		if not kept.is_empty():
			opened[group] = ClosedBays.laid(row, mesh_name, kept)
		for part: String in cut:
			opened[group + "|cut|" + part] = ClosedBays.laid(row, part, cut[part])
	return opened

func fitted(mesh_name: String, pose: Transform3D, reach: Vector2) -> Transform3D:
	var along := (pose.origin - middle).dot(tangent)
	var wide := (reach.y - reach.x) * ClosedBays.LAPPED / bays.width_of(mesh_name)
	return Transform3D(Basis(pose.basis.x.normalized() * wide, pose.basis.y, pose.basis.z), pose.origin + tangent * ((reach.x + reach.y) * 0.5 - along))

func door(row: Array, foot: float) -> Dictionary:
	var file := HouseKitRoofs.arch_file(kit)
	var leaf := WallKits.leaf_of(kit)
	var clear := DoorwayOpenings.clear(file)
	var seat := Vector3(middle.x, foot, middle.z) + outward * PROUD * 0.5
	var arch_name := ClosedBays.KIT + file
	var made := {arch_name: drawn(row, arch_name, WallKits.ROOT % file, Transform3D(Basis(tangent, Vector3.UP, outward * PROUD / THICK), seat))}
	if leaf == null or clear == Vector3.ZERO:
		return made
	var plain := row.duplicate()
	plain[1] = []
	plain[2] = PLAIN_SHADE
	var count := leaf.count_in(Vector2(clear.x * 2.0, clear.y))
	var across := clear.x * 2.0 / (leaf.size.x * count)
	var tall := clear.y / leaf.size.y
	var basis := Basis(tangent * across, Vector3.UP * tall, outward * minf(across, tall))
	for at: int in count:
		var hand := (1.0 - 2.0 * at) if count > 1 else 0.0
		var leaf_name := "%s%s%s" % [ClosedBays.KIT, leaf.path.trim_prefix(WallKits.ROOT.get_slice("%", 0)).get_basename(), ":m" if hand < 0.0 else ""]
		made[leaf_name] = drawn(plain, leaf_name, leaf.path, Transform3D(basis, seat + tangent * hand * clear.x * 0.5))
	return made

static func drawn(row: Array, mesh_name: String, path: String, pose: Transform3D) -> Array:
	var made := ClosedBays.laid(row, mesh_name, [pose])
	made[7] = false
	made.append({"path": path, "own": OWN, "mirror": mesh_name.ends_with(":m")})
	return made
