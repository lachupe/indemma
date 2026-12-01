class_name CaveRule
extends RefCounted

# Which rooms are caves and which stone their walls are cut from: the rule half of CaveKit, which the model (RoomWays'
# wall depths, MapPresentation's masonry) and the light (MapLighting) read without the kit's meshes. Moved out of
# src/runtime/rooms/cave_kit.gd (the architecture's leftovers, 2026-10-02) so that those files no longer name a file of the
# rooms layer; CaveKit keeps its names for these as aliases, and the pieces, the meshes and their sizes stay there.

## Two families of the same shapes. Natural rock is a cave; worked stone is a hall someone
## cut. The pieces are dimensionally identical, so a room is built the same way either way
## and only the directory changes.
const FAMILIES: Dictionary = {"natural": "cavekit", "worked": "dungeonkit"}
const DEFAULT_FAMILY: String = "natural"
const ROOT: String = "res://assets/%s/%s.glb"
## The file of the kit's wall piece (CaveKit.PIECES["wall"]): whether it is there says whether the pack is.
const WALL_FILE: String = "template-wall"

## True when a room of this terrain should be built from cave geometry rather than the
## outdoor scatter and boundary blobs.
static func applies_to(terrain: String) -> bool:
	return terrain in ["TUNNEL", "CAVERN"]

## True when the pack is present. It is bulky and optional; without it rooms fall back to
## the built-in boundaries rather than failing to build.
static func available(family: String = DEFAULT_FAMILY) -> bool:
	return ResourceLoader.exists(ROOT % [str(FAMILIES.get(family, FAMILIES[DEFAULT_FAMILY])), WALL_FILE])

## Which family a room of this terrain is walled in when nothing says otherwise.
##
## Only a cave is natural rock. Everything above ground that has a stone wall at all has
## one because somebody built it, and a town walled in boulders read as a cave with
## streets in it.
static func default_family(terrain: String) -> String:
	return "natural" if applies_to(terrain) else "worked"
