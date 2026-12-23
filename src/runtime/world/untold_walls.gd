class_name UntoldWalls
extends RefCounted

var bays: ClosedBays
var outward: Array[Vector3] = []

static func side_of(face: Array) -> String:
	var side := TypedRead.int_val(face[1])
	return Grid.SIDES[side] if side >= 0 else ""

static func tells_on(edge: String) -> bool:
	return SidePieces.sides_of(edge).any(func(face: Array) -> bool: return HouseKitRoofs.tells(str(face[0])).has(side_of(face)))

static func shown_on(catalogue: MapCatalogue, edge: String) -> Array:
	return SidePieces.sides_of(edge).map(func(face: Array) -> bool: return HouseKitRoofs.untold_sides(catalogue, str(face[0])).has(side_of(face)))

static func of_side(pieces: SidePieces, catalogue: MapCatalogue, edge: String, tile: Vector4i) -> UntoldWalls:
	var walls := UntoldWalls.new()
	walls.bays = ClosedBays.of_side(pieces, catalogue, edge, tile)
	var shown := shown_on(catalogue, edge)
	var faces := SidePieces.sides_of(edge)
	for at: int in faces.size():
		if shown[at]:
			walls.outward.append(RectIndex.side_normal(TypedRead.int_val(faces[at][1])))
	return walls

func over(groups: Dictionary) -> Dictionary:
	if outward.is_empty():
		return groups
	var made: Dictionary = {}
	for group: String in groups:
		var row := TypedRead.arr(groups, group)
		var mesh_name := str(row[0])
		var laid: Dictionary[String, Array] = {}
		for pose: Transform3D in SideKitDraw.poses_of(row[4]):
			var shown := front_of(mesh_name, bay_of(pose)) if looks_out(pose) else mesh_name
			if shown != mesh_name and bays.width_of(mesh_name) * pose.basis.x.length() / ClosedBays.LAPPED < ClosedBays.WIDE:
				shown = bays.half_of(shown)
			if not laid.has(shown):
				laid[shown] = []
			laid[shown].append(pose if shown == mesh_name else bays.refitted(pose, mesh_name, shown))
		for shown: String in laid:
			made[group if shown == mesh_name else group + "|" + shown] = ClosedBays.laid(row, shown, laid[shown])
	return made

func looks_out(pose: Transform3D) -> bool:
	return outward.any(func(normal: Vector3) -> bool: return pose.basis.z.dot(normal) < 0.0)

func bay_of(pose: Transform3D) -> int:
	return maxi(0, floori((bays.half - absf((pose.origin - bays.middle).dot(bays.tangent))) / ClosedBays.GAP))

func front_of(mesh_name: String, bay: int) -> String:
	var file := mesh_name.trim_prefix(ClosedBays.KIT).get_slice(":", 0)
	if file.begins_with(ClosedBays.LOOKS):
		return bays.made_as(file.get_base_dir() + "/" + JoinedWalls.DETAIL, mesh_name) if file.get_file() == "wall" else mesh_name
	for kit: String in bays.kits + WallKits.kits().keys():
		var files := TypedRead.dict(WallKits.row(kit), "files")
		var front := TypedRead.arr(WallKits.row(kit), "front")
		var own := [TypedRead.text(files, "wall"), TypedRead.text(files, JoinedWalls.DETAIL)] + WallKits.variants_of(kit, JoinedWalls.DETAIL)
		if not front.is_empty() and JoinedWalls.names(own, file):
			return bays.made_as(WallKits.kit_file(TypedRead.text(files, str(front[bay % front.size()]))), mesh_name)
	return mesh_name
