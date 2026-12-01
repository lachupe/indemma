class_name DoorArch
extends RefCounted
## What a doorway piece (a side's arch, a way's doorway) tells the door hung in it (ARCH.15): the opening the leaf
## fills, the kit whose own leaf it takes, whether the doorway hangs a leaf at all and whether that leaf is stone, and
## the two pieces of a doorway that carries its own doors (shut, and standing open). One record on the piece, set once
## by whoever builds the doorway; RoomDoors reads the fields.

const META: StringName = &"door_arch"

## The opening the leaf shuts (CaveKit.clear_of()).
var clear: Vector3 = Vector3.ZERO
## The kit whose own leaf hangs here, or "".
var leaf_kit: String = ""
## False where the kit's doorway carries its own doors (WallKitRule.hangs_leaf()).
var hangs_leaf: bool = true
## Whether the kit's leaf is of stone (WallKitRule.stone_leaf()).
var stone_leaf: bool = false
## The doorway with its doors and the same standing open, where the kit has both (set_door_open() swaps them).
var shut_mesh: Mesh = null
var shut_material: Material = null
var open_mesh: Mesh = null
var open_material: Material = null
## Whether the doorway stands open now.
var open: bool = false

## Records a doorway's facts on `piece` (one record, replacing any) and returns it.
static func attach(piece: Node, kit: String, piece_name: String) -> DoorArch:
	var arch := DoorArch.new()
	arch.clear = CaveKit.clear_of(piece_name, kit)
	arch.leaf_kit = kit
	arch.hangs_leaf = WallKitRule.hangs_leaf(kit)
	arch.stone_leaf = WallKitRule.stone_leaf(kit)
	piece.set_meta(META, arch)
	return arch

## The record on a node, or null for a piece that is no doorway.
static func of(node: Node) -> DoorArch:
	if node == null or not node.has_meta(META):
		return null
	return node.get_meta(META) as DoorArch

## Whether the doorway carries its own open and shut pieces.
func swaps() -> bool:
	return open_mesh != null

## The pieces a way through a kit wall holds (bake/side_kits.py WAY_ROLES), by their file's name: the doorway, the rock's mouth, the open archway.
const WAY_PIECES: Dictionary = {"gate": "gate", "gate-rock": "gate_rock", "gate-open": "gate_open"}

## For a door in a kit wall the bake draws on the world's land (FEAT.67 P2.2 S3.3 C: SideDraw draws the walls and the doorway's piece, the room
## hangs the leaf alone): a hidden holder named "DoorArch" at `at` in `surface`, turned as `view`'s side `side` faces, with the doorway's mesh
## (CaveKit.mesh(), never drawn: RoomDoors.shut_clear() casts its rays through it) and its facts (attach()), so that RoomDoors.build_doorway()
## hangs the leaf in it as in an arch the room built (hang_arch_leaf()). Returns the family the side's wall is built in (the door's wall kind:
## a bare gap's leaf, a piece of the wall, is sized to it), "" where the bake laid no kit wall on the side.
static func hold(view: MapRoomView, surface: Node3D, side: int, at: Vector3) -> String:
	var build: RoomBuild = view.room_build
	var file: String = build.kit_way(view.id, side) if build != null else ""
	if file.is_empty():
		return ""
	var family: String = str(view.cave_sides[side]) if side < view.cave_sides.size() and not str(view.cave_sides[side]).is_empty() else view.masonry
	var piece: String = str(WAY_PIECES.get(file.get_file().trim_suffix(":m"), "gate"))
	var kit: String = view.side_kits[side] if side < view.side_kits.size() else ""
	var mesh: Mesh = CaveKit.mesh(piece, family, kit) if file != "-" else null
	# The bake's own doorway file where the room's kit and family name none: the bake may stand another kit's doorway in its wall (FIX.597:
	# 108301's west, dungeon kit walls round the elven gate-open, no DoorArch and no leaf).
	if mesh == null and file != "-":
		mesh = CaveKit.loaded(file.trim_suffix(":m"), WallKitRule.ROOT % file.trim_prefix("wallkits/").trim_suffix(":m"))
	if mesh != null:
		var holder := MeshInstance3D.new()
		holder.name = "DoorArch"
		holder.mesh = mesh
		holder.visible = false
		holder.position = at
		holder.rotation.y = CaveKit.facing(view.normals[side])
		surface.add_child(holder)
		attach(holder, kit if not CaveKit.kit_of(mesh).is_empty() else "", piece)
	return family
