class_name DoorArch
extends RefCounted
const LapSpy_door_arch = preload("res://tools/lap_spy.gd")
## What a doorway piece (a side's arch, a way's doorway) tells the door hung in it (ARCH.15): the opening the leaf
## fills, the kit whose own leaf it takes, whether the doorway hangs a leaf at all and whether that leaf is stone. One record on the
## piece, set once by whoever builds the doorway; WayLid reads it for a way's lid in its doorway. The arch only: it swaps no mesh for a
## door's state (a side's leaf is its WayObject's, FIX.794).

const META: StringName = &"door_arch"

## The opening the leaf shuts (DoorwayOpenings.clear() of the piece's file, FIX.922: half its width, its height, half its depth).
var clear: Vector3 = Vector3.ZERO
## The kit whose own leaf hangs here, or "".
var leaf_kit: String = ""
## False where the kit's doorway carries its own doors (WallKits.hangs_leaf()).
var hangs_leaf: bool = true
## Whether the kit's leaf is of stone (WallKits.stone_leaf()).
var stone_leaf: bool = false
## Records a doorway's facts on `piece` (one record, replacing any) and returns it: `file` the piece's file (the edge's doorway file,
## KitFace.doorway()), whose opening is measured (WayOpening).
static func attach(piece: Node, kit: String, file: String) -> DoorArch:
	LapSpy_door_arch.lap("door_arch:21")
	var arch := DoorArch.new()
	LapSpy_door_arch.lap("door_arch:22")
	arch.clear = DoorwayOpenings.clear(file)
	LapSpy_door_arch.lap("door_arch:23")
	arch.leaf_kit = kit
	LapSpy_door_arch.lap("door_arch:24")
	arch.hangs_leaf = WallKits.hangs_leaf(kit)
	LapSpy_door_arch.lap("door_arch:25")
	arch.stone_leaf = WallKits.stone_leaf(kit)
	LapSpy_door_arch.lap("door_arch:26")
	piece.set_meta(META, arch)
	LapSpy_door_arch.lap("door_arch:27")
	return arch

## The record on a node, or null for a piece that is no doorway.
static func of(node: Node) -> DoorArch:
	LapSpy_door_arch.lap("door_arch:31")
	if node == null or not node.has_meta(META):
		LapSpy_door_arch.lap("door_arch:32")
		return null
	LapSpy_door_arch.lap("door_arch:33")
	return node.get_meta(META) as DoorArch

## The pieces a way through a kit wall holds (bake/side_pieces/side_kits.py WAY_ROLES), by their file's name: the doorway, the rock's mouth, the open archway.
const WAY_PIECES: Dictionary = {"gate": "gate", "gate-rock": "gate_rock", "gate-open": "gate_open"}
