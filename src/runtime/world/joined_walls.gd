class_name JoinedWalls
extends RefCounted

const PIER_REACH: float = 1.0
const DETAIL: String = "wall_detail"

var bays: ClosedBays
var inner: bool = false
var gone: Array[Vector3] = []

static func joined_on(edge: String) -> bool:
	return SidePieces.sides_of(edge).any(func(face: Array) -> bool: return not HouseKitRoofs.joined_to(str(face[0])).is_empty())

static func whole_on(catalogue: MapCatalogue, edge: String) -> Array:
	return SidePieces.sides_of(edge).map(func(face: Array) -> bool: return HouseKitRoofs.one_house(catalogue, str(face[0])))

static func between(edge: String) -> bool:
	var faces := SidePieces.sides_of(edge)
	return faces.size() == 2 and HouseKitRoofs.joined_to(str(faces[0][0])).has(str(faces[1][0]))

static func of_side(pieces: SidePieces, catalogue: MapCatalogue, edge: String, tile: Vector4i) -> JoinedWalls:
	var walls := JoinedWalls.new()
	var whole := whole_on(catalogue, edge)
	walls.bays = ClosedBays.of_side(pieces, catalogue, edge, tile)
	walls.inner = between(edge) and whole.has(true)
	var faces := SidePieces.sides_of(edge)
	for at: int in faces.size():
		if whole[at]:
			walls.gone.append_array(HouseKitRoofs.seams_of(catalogue.layout, str(faces[at][0])))
	var corner := Vector3(tile.z * SidePieces.TILE, 0.0, -tile.w * SidePieces.TILE)
	for at: int in walls.gone.size():
		walls.gone[at] -= corner
	return walls

func over(groups: Dictionary) -> Dictionary:
	var made: Dictionary = {}
	for group: String in groups:
		var row := TypedRead.arr(groups, group)
		var mesh_name := str(row[0])
		var plain := plain_of(mesh_name) if inner else mesh_name
		var poses := SideKitDraw.poses_of(row[4])
		var kept := poses
		if not gone.is_empty() and is_pier(mesh_name):
			kept = poses.filter(stays)
		if plain != mesh_name:
			made[group + "|" + plain] = ClosedBays.laid(row, plain, poses.map(func(pose: Transform3D) -> Transform3D: return refitted(pose, mesh_name, plain)))
		elif kept.size() == poses.size():
			made[group] = row
		elif not kept.is_empty():
			made[group] = ClosedBays.laid(row, mesh_name, kept)
	return made

func stays(pose: Transform3D) -> bool:
	return gone.all(func(corner: Vector3) -> bool: return RectIndex.flat(pose.origin - corner, false).length() > PIER_REACH)

func refitted(pose: Transform3D, from: String, to: String) -> Transform3D:
	var tall := height_of(from) / height_of(to)
	return Transform3D(Basis(pose.basis.x * bays.width_of(from) / bays.width_of(to), pose.basis.y * tall, pose.basis.z), pose.origin)

func height_of(mesh_name: String) -> float:
	return TypedRead.num(TypedRead.dict(bays.meshes, mesh_name), "height", 1.0)

func plain_of(mesh_name: String) -> String:
	var file := mesh_name.trim_prefix(ClosedBays.KIT).get_slice(":", 0)
	if file.begins_with(ClosedBays.LOOKS):
		return bays.made_as(file.get_base_dir() + "/wall", mesh_name) if file.get_file() == DETAIL else mesh_name
	for kit: String in bays.kits + WallKits.kits().keys():
		var files := TypedRead.dict(WallKits.row(kit), "files")
		var details := [TypedRead.text(files, DETAIL)] + WallKits.variants_of(kit, DETAIL)
		var plain := TypedRead.text(files, "wall")
		if not plain.is_empty() and not WallKits.windows().has(plain) and names(details, file):
			return bays.made_as(WallKits.kit_file(plain), mesh_name)
	return mesh_name

static func names(own: Array, file: String) -> bool:
	return own.any(func(piece: Variant) -> bool: return not str(piece).is_empty() and WallKits.kit_file(str(piece)) == file)

static func is_pier(mesh_name: String) -> bool:
	var file := mesh_name.trim_prefix(ClosedBays.KIT).get_slice(":", 0)
	for kit: String in WallKits.kits():
		if names([TypedRead.text(TypedRead.dict(WallKits.row(kit), "files"), "corner")] + WallKits.variants_of(kit, "corner"), file):
			return true
	return false
