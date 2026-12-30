class_name ClosedBays
extends RefCounted

const GAP: float = 4.0
const WIDE: float = 2.95
const FARTHEST: float = 5.0
const LAPPED: float = 1.02
const NEAR: float = 0.3
const KIT: String = "kit:"
const LOOKS: String = "look/"
const DETAIL: String = "wall_detail"
const CAVE: String = "cavekit/"

var middle := Vector3.ZERO
var tangent := Vector3.RIGHT
var half: float = Grid.SIZE * 0.5
var door: String = ""
var kits: Array[String] = []
var outer: bool = false
var meshes: Dictionary = {}

static func of_side(pieces: SidePieces, catalogue: MapCatalogue, edge: String, tile: Vector4i) -> ClosedBays:
	var bays := ClosedBays.new()
	var faces := SidePieces.sides_of(edge)
	var first := str(faces[0][0])
	var side := TypedRead.int_val(faces[0][1])
	var line := SideKitDraw.wall_line(pieces, edge, {first: true}, catalogue.layout, tile)
	bays.middle = Vector3(line.x, line.y, line.z)
	bays.half = line.w
	bays.tangent = Vector3.UP.cross(RectIndex.side_normal(side))
	bays.meshes = pieces.kit_meshes
	var entrance := TypedRead.arr(pieces.entrances, edge)
	bays.door = str(entrance[3]) if entrance.size() > 3 else ""
	bays.outer = faces.any(func(face: Array) -> bool: return BakedRooms.sky(catalogue, str(face[0])) == BakedRooms.OPEN)
	for face: Dictionary in TypedRead.dict(WayRecords.side_row(catalogue, first, Grid.SIDES[side]), "faces").values():
		bays.kits.append(TypedRead.text(TypedRead.dict(face, "cover"), "kit"))
	return bays

func over(groups: Dictionary) -> Dictionary:
	var closed: Dictionary = {}
	var scale := scale_of(groups)
	var narrow := WIDE * scale
	var near := NEAR * scale
	for group: String in groups:
		var row := TypedRead.arr(groups, group)
		var mesh_name := str(row[0])
		if mesh_name == door:
			continue
		var whole := whole_of(mesh_name)
		var bay := fill_of(mesh_name)
		var kept: Array = []
		var grown: Array = []
		var beside: Array = kept if bay == mesh_name else []
		for pose: Transform3D in SideKitDraw.poses_of(row[4]):
			var along := (pose.origin - middle).dot(tangent)
			var wide := width_of(mesh_name) * pose.basis.x.length() / LAPPED
			var inner := absf(along) - wide * 0.5
			if absf(along) > half - near or inner >= FARTHEST * scale or (wide < narrow and inner > GAP * scale * 0.5 + near):
				kept.append(pose)
			elif wide >= narrow:
				kept.append(pose)
				beside.append_array(filled(refitted(pose, mesh_name, bay), along, inner, width_of(bay), narrow))
			elif inner + wide > half - near:
				grown.append_array(filled(pose, along, half, width_of(whole), narrow))
		if not kept.is_empty():
			closed[group] = laid(row, mesh_name, kept)
		if not beside.is_empty() and bay != mesh_name:
			closed[group + "|" + bay] = laid(row, bay, beside)
		if not grown.is_empty():
			closed[group + "|" + whole] = laid(row, whole, grown)
	return closed

func scale_of(groups: Dictionary) -> float:
	var largest: float = 0.0
	for row: Array in groups.values():
		var mesh_name := str(row[0])
		if mesh_name == door or width_of(mesh_name) < GAP * 0.5:
			continue
		for pose: Transform3D in SideKitDraw.poses_of(row[4]):
			largest = maxf(largest, pose.basis.x.length() / LAPPED)
	return largest if largest > 0.0 and largest < 1.0 else 1.0

func fill_of(mesh_name: String) -> String:
	var file := mesh_name.trim_prefix(KIT).get_slice(":", 0)
	if kits.any(func(kit: String) -> bool: return leads(kit, file)):
		return mesh_name
	if not kits.any(func(kit: String) -> bool: return names(details_of(kit), file)) and WallKits.kits().keys().any(func(kit: String) -> bool: return leads(kit, file)):
		return mesh_name
	return plain_of(mesh_name)

static func leads(kit: String, file: String) -> bool:
	var front := TypedRead.arr(WallKits.row(kit), "front")
	return not front.is_empty() and names([TypedRead.text(TypedRead.dict(WallKits.row(kit), "files"), str(front[0]))], file)

static func details_of(kit: String) -> Array:
	return [TypedRead.text(TypedRead.dict(WallKits.row(kit), "files"), DETAIL)] + WallKits.variants_of(kit, DETAIL)

func plain_of(mesh_name: String) -> String:
	var file := mesh_name.trim_prefix(KIT).get_slice(":", 0)
	if file.begins_with(LOOKS):
		return made_as(file.get_base_dir() + "/wall", mesh_name) if file.get_file() == DETAIL else mesh_name
	if file.begins_with(CAVE) and file.contains("-detail"):
		return made_as(file.get_slice("-detail", 0), mesh_name)
	for kit: String in kits + WallKits.kits().keys():
		var files := TypedRead.dict(WallKits.row(kit), "files")
		var plain := TypedRead.text(files, "wall")
		if not plain.is_empty() and not WallKits.windows().has(plain) and names(details_of(kit), file):
			return made_as(WallKits.kit_file(plain), mesh_name)
	return mesh_name

static func names(own: Array, file: String) -> bool:
	return own.any(func(piece: Variant) -> bool: return not str(piece).is_empty() and WallKits.kit_file(str(piece)) == file)

func width_of(mesh_name: String) -> float:
	return TypedRead.num(TypedRead.dict(meshes, mesh_name), "width", GAP)

func height_of(mesh_name: String) -> float:
	return TypedRead.num(TypedRead.dict(meshes, mesh_name), "height", 1.0)

func refitted(pose: Transform3D, from: String, to: String) -> Transform3D:
	var tall := height_of(from) / height_of(to)
	return Transform3D(Basis(pose.basis.x * width_of(from) / width_of(to), pose.basis.y * tall, pose.basis.z), pose.origin)

func filled(pose: Transform3D, along: float, reach: float, width: float, narrow: float) -> Array:
	var hand := signf(along)
	var single := reach < narrow
	if single and hand > 0.0:
		return []
	var span := reach * 2.0 if single else reach
	var at := 0.0 if single else hand * reach * 0.5
	var basis := Basis(pose.basis.x.normalized() * span * LAPPED / width, pose.basis.y, pose.basis.z)
	return [Transform3D(basis, pose.origin + tangent * (at - along))]

func half_of(whole_name: String) -> String:
	var file := whole_name.trim_prefix(KIT).get_slice(":", 0)
	var half_file := file.get_base_dir() + "/wall_half" if file.begins_with(LOOKS) else ""
	for kit: String in kits + WallKits.kits().keys():
		var files := TypedRead.dict(WallKits.row(kit), "files")
		var held := files.values() + WallKits.variants_of(kit, "wall_detail")
		if half_file.is_empty() and files.has("wall_half") and held.any(func(own: Variant) -> bool: return WallKits.kit_file(str(own)) == file):
			half_file = WallKits.kit_file(TypedRead.text(files, "wall_half"))
	return made_as(half_file, whole_name)

func made_as(file: String, like: String) -> String:
	var finish := like.trim_prefix(KIT + like.trim_prefix(KIT).get_slice(":", 0))
	for found: String in [KIT + file + finish, KIT + file]:
		if meshes.has(found):
			return found
	return like

func whole_of(half_name: String) -> String:
	var file := half_name.trim_prefix(KIT).get_slice(":", 0)
	var whole := ""
	if file.begins_with(LOOKS):
		whole = file.get_base_dir() + "/wall"
	else:
		for kit: String in kits + WallKits.kits().keys():
			var files := TypedRead.dict(WallKits.row(kit), "files")
			if files.has("wall_half") and WallKits.kit_file(TypedRead.text(files, "wall_half")) == file:
				var front := TypedRead.arr(WallKits.row(kit), "front")
				whole = WallKits.kit_file(TypedRead.text(files, str(front[0]) if outer and not front.is_empty() else "wall"))
				break
	return made_as(whole, half_name)

static func laid(row: Array, mesh_name: String, poses: Array) -> Array:
	var made := row.duplicate()
	made[0] = mesh_name
	made[3] = poses.size()
	made[4] = BatchPoses.to_rows(poses)
	made[5] = FarLevels.bias_of(poses)
	made[6] = FarLevels.plan_of(poses)
	return made
