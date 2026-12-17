class_name RoomArches
extends RefCounted
## An arch where the room's words name one, only ever set in a wall (FEAT.144 T10; ADR 0427, the user, 2026-12-17: "Never put a single
## archway anywhere. Never"; 2026-12-18: "thats archway with a wall, not without it").
## A way with no door whose words put an arch on its side (the bake's `arch` on the edge, the bake's door look) has an arch standing in the opening, in the place's own stone: the elven kit's `gate_open` where
## the room is elven, a ruined arch where the words say ruin, else the dressed-stone doorway of the existing kits (the side's wall
## kit where it has a doorway, the dungeon kit's `gate`, as a door's). No new model. It stands only in a wall: the bare gap of a kit
## wall the bake draws (kit_way "-"), or the room's own wall where the bake draws no side; where the bake draws the side with no kit, its
## frame (side_frame.frame_stands(), course on both sides of the gap) decides, and a side with no wall ("none") stands none. A side whose
## kit already stands an archway in the way (the edge's doorway, KitFace.doorway(): build_cave_boundary()'s piece, the bake's kit_way) is left to it.

## The ruined doorway a named ruin shows (a file, not a variant: a named ruin always shows broken): the desolation models' Mannish doorway, its
## opening empty and broken wall steps either side (FEAT.318), in place of the dwarven kit's cracked hall door, which stood in farmsteads.
const RUIN_FILE: String = "res://assets/props/meshy-desolation-models/Ruin_Doorway_Mannish.glb"
## The timber kit's doorway frame: an arch the words make of wood (a carved wooden arch), whatever the place's stone.
const TIMBER_FILE: String = "res://assets/wallkits/timber/gate.glb"

## What stands in the opening of side `side`: {"piece": "gate" | "gate_open", "kit": the kit or "", "ruin": bool, "bars": bool} (+ "wood", or
## piece "growth"), {} for no arch. Pure over the edge's baked `arch` ({kind, kit, bars}, the bake's door look): the game reads the bake's answer.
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

## Whether room `id` builds the arch of side `side`: the lowest-numbered room of the edge does (as MapProps' shared ways are owned),
## so the two rooms that read one arch stand it once.
static func owns(catalogue: MapCatalogue, id: String, side: int) -> bool:
	for other: String in catalogue.layout.beside(id, side):
		if other != id and int(other) < int(id):
			return false
	return true

## How far a portcullis' barred leaf is raised, as a share of the opening's height: the bars hang in the top of the doorway.
const BARS_RAISED: float = 0.55

## Stands the arch in side `side`'s opening, or nothing. `plane` the side's middle, `lift` the side's rise.
static func stand(view: MapRoomView, catalogue: MapCatalogue, surface: Node3D, side: int, plane: Vector3, lift: float, opening: bool, door: bool) -> Node3D:
	if catalogue == null or standing(surface, plane) or not owns(catalogue, view.id, side) or (view.room_build != null and view.room_build.in_shell(view.id)):
		return null
	var drawn: String = view.room_build.kit_way(view.id, side) if view.room_build != null else ""
	if not drawn.is_empty() and drawn != "-":
		return null
	if view.room_build != null and not is_nan(view.room_build.entrance_of(view.id, side).x):
		return null
	if drawn.is_empty() and view.room_build != null and view.room_build.drawn_by_bake(view.id, side):
		return null
	if side >= view.boundary_styles.size() or view.boundary_styles[side] == "none":
		return null
	var edge: EdgeWay = view.room_build.edge_at(view.id, side) if view.room_build != null else null
	var picked: Dictionary = choice(edge.arch if edge != null else {}, opening, door)
	if picked.is_empty():
		return null
	# In a barrier of growth (a hedge, a wood's edge) the bake made the arch of the green over a timber frame (arch kind "growth").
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
	var file: String = ""      # the arch's file, whose opening the bars fill (WayOpening, FIX.922 F5)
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

## A portcullis: the barred leaf (WayLid.bars_leaf()) raised in the top of the arch's opening, never shut across the way.
static func hang_bars(view: MapRoomView, surface: Node3D, arch: MeshInstance3D, side: int, file: String) -> void:
	var bars: WallKits.Leaf = WayLid.bars_leaf()
	if bars == null:
		return
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[side])), arch.position)
	var clear: Vector3 = WayLid.shut_clear(arch, turn, DoorwayOpenings.clear(file))       # the arch's opening (WayOpening, measured once on its model)
	var before: Array[Node] = surface.get_children()
	WayLid.hang_own_leaf(view, surface, turn, false, clear, bars, CaveKit.loaded("look/leaf/%s" % bars.path.get_file(), bars.path))
	for child: Node in surface.get_children():
		var leaf := child as MeshInstance3D
		if leaf == null or child in before:
			continue
		leaf.name = "Bars" + leaf.name
		leaf.remove_meta(Door.META)
		leaf.transform = Transform3D(leaf.transform.basis, leaf.transform.origin + Vector3.UP * clear.y * BARS_RAISED)

## Whether the side's kit already stands a doorway in the opening (build_cave_boundary()'s "Mouth" or "DoorArch", the elven open archway).
static func standing(surface: Node3D, plane: Vector3) -> bool:
	for child: Node in surface.get_children():
		var piece := child as MeshInstance3D
		if piece != null and (piece.name.begins_with("Mouth") or piece.name.begins_with("DoorArch")) \
				and Vector2(piece.position.x - plane.x, piece.position.z - plane.z).length() < CaveKit.SEGMENT * 0.5:
			return true
	return false

## Whether the bake gave `view`'s side `side` the elven open archway (the edge's arch of kind "elven_open"); an unbaked edge: no.
static func elven_open(view: MapRoomView, side: int) -> bool:
	var edge: EdgeWay = view.room_build.edge_at(view.id, side) if view.room_build != null else null
	return edge != null and str(edge.arch.get("kind", "")) == "elven_open"
