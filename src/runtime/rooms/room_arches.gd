class_name RoomArches
extends RefCounted

const RUIN_FILE: String = "res://assets/props/meshy-desolation-models/Ruin_Doorway_Mannish.glb"
const TIMBER_FILE: String = "res://assets/wallkits/timber/gate.glb"

static func choice(arch: Dictionary, opening: bool, door: bool) -> Dictionary:
	if not opening or door or arch.is_empty():
		return {}
	var bars: bool = bool(arch.get("bars", false))
	match str(arch.get("kind", "")):
		"ruin":
			return {"piece": "gate", "kit": "", "ruin": true, "bars": bars}
		"timber":
			return {"piece": "gate", "kit": "timber", "ruin": false, "wood": true, "bars": bars}
		"elven_open":
			return {"piece": "gate_open", "kit": "elven", "ruin": false, "bars": bars}
		"growth":
			return {"piece": "growth", "kit": "", "ruin": false, "bars": false}
		"kit":
			return {"piece": "gate", "kit": str(arch.get("kit", "")), "ruin": false, "bars": bars}
	return {}

static func owns(catalogue: MapCatalogue, id: String, side: int) -> bool:
	for other: String in catalogue.layout.beside(id, side):
		if other != id and int(other) < int(id):
			return false
	return true

const BARS_RAISED: float = 0.55

static func stand(view: MapRoomView, catalogue: MapCatalogue, surface: Node3D, side: int, plane: Vector3, lift: float, opening: bool, door: bool) -> Node3D:
	if catalogue == null or standing(surface, plane) or not owns(catalogue, view.id, side) or (view.room_build != null and view.room_build.in_shell(view.id)):
		return null
	var drawn: String = view.room_build.kit_way(view.id, side) if view.room_build != null else ""
	if not drawn.is_empty() and drawn != "-":
		return null
	if view.room_build == null or not is_nan(view.room_build.entrance_of(view.id, side).x) or not view.room_build.arch_stands(view.id, side):
		return null
	var edge: EdgeWay = view.room_build.edge_at(view.id, side) if view.room_build != null else null
	var picked: Dictionary = choice(edge.arch if edge != null else {}, opening, door)
	if picked.is_empty():
		return null
	if str(picked["piece"]) == "growth":
		var grown := RoomObjectView.new()
		grown.build("archway", "growth")
		grown.name = "Arch"
		grown.set_meta("arch_choice", picked)
		grown.rotation.y = PropSlots.facing(-view.normals[side])
		grown.position = plane
		surface.add_child(grown)
		return grown
	var mesh: Mesh = null
	var file: String = ""
	if bool(picked["ruin"]):
		mesh = CaveKit.loaded("ruin/doorway", RUIN_FILE)
		file = RUIN_FILE
	elif bool(picked.get("wood", false)):
		mesh = CaveKit.loaded("timber/gate", TIMBER_FILE)
		file = TIMBER_FILE
	if mesh == null:
		mesh = CaveKit.mesh(str(picked["piece"]), "worked", str(picked["kit"]))
		var kit: String = str(picked["kit"])
		file = WallKits.path_of(kit, str(picked["piece"])) if not kit.is_empty() and WallKits.base(kit) == "worked" \
				and WallKits.has_piece(kit, str(picked["piece"])) else CaveKit.path_of(str(picked["piece"]), "worked")
	if mesh == null:
		return null
	var arch := MeshInstance3D.new()
	arch.name = "Arch"
	arch.mesh = mesh
	var material: ShaderMaterial = view.kit_material(mesh)
	arch.material_override = material
	arch.set_meta("opaque_material", material)
	arch.set_meta("arch_choice", picked)
	arch.rotation = Vector3(0.0, CaveKit.facing(view.normals[side]), 0.0)
	var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
	var at: Vector3 = plane
	at.y += RoomGroundFrame.lowest_ground(view, at, CaveKit.SEGMENT * 0.5, tangent, view.normals[side]) - lift
	arch.position = at
	surface.add_child(arch)
	RoomGroundFrame.reach_to_ground(view, arch)
	if bool(picked["bars"]):
		hang_bars(view, surface, arch, side, file.trim_prefix("res://assets/").trim_suffix(".glb"))
	return arch

static func hang_bars(view: MapRoomView, surface: Node3D, arch: MeshInstance3D, side: int, file: String) -> void:
	var bars: WallKits.Leaf = WayLid.bars_leaf()
	if bars == null:
		return
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[side])), arch.position)
	var clear: Vector3 = WayLid.shut_clear(arch, turn, DoorwayOpenings.clear(file))
	var before: Array[Node] = surface.get_children()
	WayLid.hang_own_leaf(view, surface, turn, false, clear, bars, CaveKit.loaded("look/leaf/%s" % bars.path.get_file(), bars.path))
	for child: Node in surface.get_children():
		var leaf := child as MeshInstance3D
		if leaf == null or child in before:
			continue
		leaf.name = "Bars" + leaf.name
		leaf.remove_meta(Door.META)
		leaf.transform = Transform3D(leaf.transform.basis, leaf.transform.origin + Vector3.UP * clear.y * BARS_RAISED)

static func standing(surface: Node3D, plane: Vector3) -> bool:
	for child: Node in surface.get_children():
		var piece := child as MeshInstance3D
		if piece != null and (piece.name.begins_with("Mouth") or piece.name.begins_with("DoorArch")) \
				and Vector2(piece.position.x - plane.x, piece.position.z - plane.z).length() < CaveKit.SEGMENT * 0.5:
			return true
	return false

static func elven_open(view: MapRoomView, side: int) -> bool:
	var edge: EdgeWay = view.room_build.edge_at(view.id, side) if view.room_build != null else null
	return edge != null and str(edge.arch.get("kind", "")) == "elven_open"
