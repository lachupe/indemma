class_name RoomArches
extends RefCounted
const LapSpy_room_arches = preload("res://tools/lap_spy.gd")

const RUIN_FILE: String = "res://assets/props/meshy-desolation-models/Ruin_Doorway_Mannish.glb"
const TIMBER_FILE: String = "res://assets/house_parts/timber/gate.glb"

static func choice(arch: Dictionary, opening: bool, door: bool) -> Dictionary:
	LapSpy_room_arches.lap("room_arches:8")
	if not opening or door or arch.is_empty():
		LapSpy_room_arches.lap("room_arches:9")
		return {}
	LapSpy_room_arches.lap("room_arches:10")
	var bars: bool = bool(arch.get("bars", false))
	LapSpy_room_arches.lap("room_arches:11")
	match str(arch.get("kind", "")):
		"ruin":
			LapSpy_room_arches.lap("room_arches:13")
			return {"piece": "gate", "kit": "", "ruin": true, "bars": bars}
		"timber":
			LapSpy_room_arches.lap("room_arches:15")
			return {"piece": "gate", "kit": "timber", "ruin": false, "wood": true, "bars": bars}
		"elven_open":
			LapSpy_room_arches.lap("room_arches:17")
			return {"piece": "gate_open", "kit": TypedRead.text(arch, "kit"), "ruin": false, "bars": bars}
		"growth":
			LapSpy_room_arches.lap("room_arches:19")
			return {"piece": "growth", "kit": "", "ruin": false, "bars": false}
		"kit":
			LapSpy_room_arches.lap("room_arches:21")
			return {"piece": "gate", "kit": str(arch.get("kit", "")), "ruin": false, "bars": bars}
	LapSpy_room_arches.lap("room_arches:22")
	return {}

static func owns(catalogue: MapCatalogue, id: String, side: int) -> bool:
	LapSpy_room_arches.lap("room_arches:25")
	for other: String in catalogue.layout.beside(id, side):
		LapSpy_room_arches.lap("room_arches:26")
		if other != id and int(other) < int(id):
			LapSpy_room_arches.lap("room_arches:27")
			return false
	LapSpy_room_arches.lap("room_arches:28")
	return true

const BARS_RAISED: float = 0.55

static func stand(view: MapRoomView, catalogue: MapCatalogue, surface: Node3D, side: int, plane: Vector3, lift: float, opening: bool, door: bool) -> Node3D:
	LapSpy_room_arches.lap("room_arches:33")
	if catalogue == null or standing(surface, plane) or not owns(catalogue, view.id, side) or (view.room_build != null and view.room_build.in_shell(view.id)):
		LapSpy_room_arches.lap("room_arches:34")
		return null
	LapSpy_room_arches.lap("room_arches:35")
	var drawn: String = view.room_build.kit_way(view.id, side) if view.room_build != null else ""
	LapSpy_room_arches.lap("room_arches:36")
	if not drawn.is_empty() and drawn != "-":
		LapSpy_room_arches.lap("room_arches:37")
		return null
	LapSpy_room_arches.lap("room_arches:38")
	if view.room_build == null or not view.room_build.arch_stands(view.id, side):
		LapSpy_room_arches.lap("room_arches:39")
		return null
	LapSpy_room_arches.lap("room_arches:40")
	var edge: EdgeWay = view.room_build.edge_at(view.id, side) if view.room_build != null else null
	LapSpy_room_arches.lap("room_arches:41")
	var picked: Dictionary = choice(edge.arch if edge != null else {}, opening, door)
	LapSpy_room_arches.lap("room_arches:42")
	if picked.is_empty():
		LapSpy_room_arches.lap("room_arches:43")
		return null
	LapSpy_room_arches.lap("room_arches:44")
	if str(picked["piece"]) == "growth":
		LapSpy_room_arches.lap("room_arches:45")
		var grown := RoomObjectView.new()
		LapSpy_room_arches.lap("room_arches:46")
		grown.build("archway", "growth")
		LapSpy_room_arches.lap("room_arches:47")
		grown.name = "Arch"
		LapSpy_room_arches.lap("room_arches:48")
		grown.set_meta("arch_choice", picked)
		LapSpy_room_arches.lap("room_arches:49")
		grown.rotation.y = PropSlots.facing(-view.normals[side])
		LapSpy_room_arches.lap("room_arches:50")
		grown.position = plane
		LapSpy_room_arches.lap("room_arches:51")
		surface.add_child(grown)
		LapSpy_room_arches.lap("room_arches:52")
		return grown
	LapSpy_room_arches.lap("room_arches:53")
	var mesh: Mesh = null
	LapSpy_room_arches.lap("room_arches:54")
	var file: String = ""
	LapSpy_room_arches.lap("room_arches:55")
	var kit: String = TypedRead.text(picked, "kit")
	LapSpy_room_arches.lap("room_arches:56")
	var piece: String = TypedRead.text(picked, "piece")
	LapSpy_room_arches.lap("room_arches:57")
	var doorway: Dictionary = TypedRead.dict(edge.kit_facts, "doorway") if edge != null else {}
	LapSpy_room_arches.lap("room_arches:58")
	var model: String = TypedRead.text(doorway, "drawn")
	LapSpy_room_arches.lap("room_arches:59")
	if not model.is_empty():
		LapSpy_room_arches.lap("room_arches:60")
		kit = TypedRead.text(doorway, "kit")
		LapSpy_room_arches.lap("room_arches:61")
		piece = TypedRead.text(doorway, "of", piece)
		LapSpy_room_arches.lap("room_arches:62")
		file = "res://assets/%s.glb" % model
		LapSpy_room_arches.lap("room_arches:63")
		mesh = CaveKit.loaded("%s/%s/%s" % [kit, piece, model], file)
		LapSpy_room_arches.lap("room_arches:64")
		picked["kit"] = kit
		LapSpy_room_arches.lap("room_arches:65")
		picked["piece"] = piece
	elif bool(picked["ruin"]):
		LapSpy_room_arches.lap("room_arches:67")
		mesh = CaveKit.loaded("ruin/doorway", RUIN_FILE)
		LapSpy_room_arches.lap("room_arches:68")
		file = RUIN_FILE
	elif bool(picked.get("wood", false)):
		LapSpy_room_arches.lap("room_arches:70")
		mesh = CaveKit.loaded("house_parts/timber/gate", TIMBER_FILE)
		LapSpy_room_arches.lap("room_arches:71")
		file = TIMBER_FILE
	LapSpy_room_arches.lap("room_arches:72")
	if mesh == null and model.is_empty():
		LapSpy_room_arches.lap("room_arches:73")
		mesh = CaveKit.mesh(piece, "worked", kit)
		LapSpy_room_arches.lap("room_arches:74")
		file = WallKits.path_of(kit, piece) if not kit.is_empty() and WallKits.base(kit) == "worked" \
				and WallKits.has_piece(kit, piece) else CaveKit.path_of(piece, "worked")
	LapSpy_room_arches.lap("room_arches:76")
	if mesh == null:
		LapSpy_room_arches.lap("room_arches:77")
		return null
	LapSpy_room_arches.lap("room_arches:78")
	file = file.trim_prefix("res://assets/").trim_suffix(".glb").simplify_path()
	LapSpy_room_arches.lap("room_arches:79")
	var arch := MeshInstance3D.new()
	LapSpy_room_arches.lap("room_arches:80")
	arch.name = "Arch"
	LapSpy_room_arches.lap("room_arches:81")
	arch.mesh = mesh
	LapSpy_room_arches.lap("room_arches:82")
	var frame: DoorArch = DoorArch.attach(arch, kit, file)
	LapSpy_room_arches.lap("room_arches:83")
	frame.hangs_leaf = false
	LapSpy_room_arches.lap("room_arches:84")
	var material: ShaderMaterial = view.kit_material(mesh)
	LapSpy_room_arches.lap("room_arches:85")
	arch.material_override = material
	LapSpy_room_arches.lap("room_arches:86")
	arch.set_meta("opaque_material", material)
	LapSpy_room_arches.lap("room_arches:87")
	arch.set_meta("arch_choice", picked)
	LapSpy_room_arches.lap("room_arches:88")
	arch.rotation = Vector3(0.0, CaveKit.facing(view.normals[side]), 0.0)
	LapSpy_room_arches.lap("room_arches:89")
	var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
	LapSpy_room_arches.lap("room_arches:90")
	var at: Vector3 = plane
	LapSpy_room_arches.lap("room_arches:91")
	at.y += RoomGroundFrame.lowest_ground(view, at, CaveKit.SEGMENT * 0.5, tangent, view.normals[side]) - lift
	LapSpy_room_arches.lap("room_arches:92")
	at.y -= mesh.get_aabb().position.y
	LapSpy_room_arches.lap("room_arches:93")
	arch.position = at
	LapSpy_room_arches.lap("room_arches:94")
	surface.add_child(arch)
	LapSpy_room_arches.lap("room_arches:95")
	if bool(picked["bars"]):
		LapSpy_room_arches.lap("room_arches:96")
		hang_bars(view, surface, arch, side, frame.clear)
	LapSpy_room_arches.lap("room_arches:97")
	return arch

static func hang_bars(view: MapRoomView, surface: Node3D, arch: MeshInstance3D, side: int, opening: Vector3) -> void:
	LapSpy_room_arches.lap("room_arches:100")
	var bars: WallKits.Leaf = WayLid.bars_leaf()
	LapSpy_room_arches.lap("room_arches:101")
	if bars == null:
		LapSpy_room_arches.lap("room_arches:102")
		return
	LapSpy_room_arches.lap("room_arches:103")
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[side])), arch.position)
	LapSpy_room_arches.lap("room_arches:104")
	var clear: Vector3 = WayLid.shut_clear(arch, turn, opening)
	LapSpy_room_arches.lap("room_arches:105")
	var before: Array[Node] = surface.get_children()
	LapSpy_room_arches.lap("room_arches:106")
	WayLid.hang_own_leaf(view, surface, turn, false, clear, bars, CaveKit.loaded("look/leaf/%s" % bars.path.get_file(), bars.path))
	LapSpy_room_arches.lap("room_arches:107")
	for child: Node in surface.get_children():
		LapSpy_room_arches.lap("room_arches:108")
		var leaf := child as MeshInstance3D
		LapSpy_room_arches.lap("room_arches:109")
		if leaf == null or child in before:
			LapSpy_room_arches.lap("room_arches:110")
			continue
		LapSpy_room_arches.lap("room_arches:111")
		leaf.name = "Bars" + leaf.name
		LapSpy_room_arches.lap("room_arches:112")
		leaf.remove_meta(Door.META)
		LapSpy_room_arches.lap("room_arches:113")
		var raised := leaf.transform.translated(Vector3.UP * clear.y * BARS_RAISED)
		LapSpy_room_arches.lap("room_arches:114")
		leaf.reparent(arch, false)
		LapSpy_room_arches.lap("room_arches:115")
		leaf.transform = arch.transform.affine_inverse() * raised

static func standing(surface: Node3D, plane: Vector3) -> bool:
	LapSpy_room_arches.lap("room_arches:118")
	for child: Node in surface.get_children():
		LapSpy_room_arches.lap("room_arches:119")
		var piece := child as MeshInstance3D
		LapSpy_room_arches.lap("room_arches:120")
		if piece != null and (piece.name.begins_with("Mouth") or piece.name.begins_with("DoorArch")) \
				and Vector2(piece.position.x - plane.x, piece.position.z - plane.z).length() < CaveKit.SEGMENT * 0.5:
			LapSpy_room_arches.lap("room_arches:122")
			return true
	LapSpy_room_arches.lap("room_arches:123")
	return false

static func elven_open(view: MapRoomView, side: int) -> bool:
	LapSpy_room_arches.lap("room_arches:126")
	var edge: EdgeWay = view.room_build.edge_at(view.id, side) if view.room_build != null else null
	LapSpy_room_arches.lap("room_arches:127")
	return edge != null and str(edge.arch.get("kind", "")) == "elven_open"
