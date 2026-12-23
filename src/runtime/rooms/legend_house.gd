class_name LegendHouse
extends RefCounted

# A legend's home's house (SpaceSchema.legend_house()): the town's own ordinary roofed house standing in the free cell
# across the side of the room it is entered from, not an instance's cottage icon. The user, 2026-10-25: "Oh, no. I did not
# mean the cottage houses. I mean the normal city roofed houses"; and of Rivendell: "In rivendell the houses are also not of
# elven architecture. They should be just like the rest of elven roofed houses".
#
# So it is built as the town's built rooms are: walls of the wall kit its builders' roofed rooms wear (the home's entrance
# room's `wall_kit` under a roof, WallKits.under_roof(), over its masonry's own pieces; CaveKit.mesh()), in the street's
# palette (Palette.for_room() of the room it is entered from, the kit's own colours where the kit keeps them), and the
# lid every building of the town has (MapRoof: the elven slate in the elven lands, the area's covering elsewhere, chosen
# by the street it stands on, as a building's lid is by its anchor). Closed on three sides; on the side towards the street the
# street's own doorway arch stands (RoomSides, the legend's home's door), so the house leaves the arch's gap there. It
# fills the cell as a room of the town does.

## The node's name, which the tests look for.
const NODE: String = "LegendHouse"

## Builds the house under `root` (its LocalSpaceRoot, whose transform stands at the footprint's middle): the walls in a
## child laid along the parent frame's axes, the lid beside it, a child of the root so that it reads the window's map and
## overlay (MapRoof.build()). Returns the walls' node.
static func build(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary) -> Node3D:
	var house := Node3D.new()
	house.name = NODE
	house.set_meta("origin", "legend_house")
	house.set_meta("evidence", "the house of the legend's home %s, the town's roofed house" % str(record.get("id", "")))
	# Along the parent frame's axes, whatever way the footprint faces: the root's turn taken back out.
	var unturn := Transform3D(root.transform.basis.orthonormalized().inverse(), Vector3.ZERO)
	house.transform = unturn
	root.add_child(house)
	var entrance: String = SpaceSchema.front_into(record)
	var front: String = SpaceSchema.front_room(record)
	var street: Dictionary = overlay.resolve(catalogue, front) if catalogue.rooms.has(front) else {}
	var family: String = BakedRooms.word(catalogue, entrance, "masonry") if catalogue.rooms.has(entrance) else WallKits.DEFAULT_FAMILY
	var baked: Dictionary = SettleRead.legend_house(catalogue.layout, StringName(str(record.get("id", ""))))
	var culture: String = str(baked.get("culture", ""))
	var kit: String = str(baked.get("kit", ""))
	var look: String = str(baked.get("look", ""))
	var colours: Array = Palette.for_room(street)
	var tint: Color = colours[0]
	var saturation: float = float(colours[1])
	# The house's side towards the street, where the street's doorway stands.
	var door_side: int = (SpaceSchema.front_side(record) + 2) % 4
	var roof := MapRoof.new()
	roof.transform = unturn
	roof.map_catalogue = catalogue
	roof.map_overlay = overlay
	root.add_child(roof)
	var light: Color = tint.lerp(Color.WHITE, 0.35)
	# Its covering chosen by the street it stands on (MapRoof.choose_covering(): the culture and the area of its anchor), as
	# the town's own houses' are: the home's rooms are a frame of their own, whose rooms no region's culture reaches. The
	# builders found above ride along as the cluster's `culture`: Rivendell's streets have no area for the anchor's culture
	# to be read from, and its houses wear the elven lid.
	roof.build({"rooms": [entrance], "cells": [Vector3i.ZERO], "anchor": front if not front.is_empty() else entrance, "ridge_x": door_side % 2 == 1,
		"culture": culture, "roof": baked.get("roof", {}),
		"capped": [false], "eaves": [[true, true, true, true]]}, {"tint": tint, "saturation": saturation,
		"roof": Color(0.63, 0.47, 0.33) * light, "gable": Color(0.58, 0.53, 0.45) * light})
	# A whole house model over the home (MapRoof.build_turf_model(): a hand's `house_model`, a Shire hobbit-house) is the house:
	# no ring of kit walls round it. The user, 2026-11-16 (MAPEDIT.875, 878): "house 1n sealed with walls, though its a model".
	var modelled: bool = roof.has_meta("turf_model")
	for side: int in range(0 if modelled else 4):
		var offset: Vector3i = Grid.OFFSETS[side]
		var normal := Vector3(offset.x, 0.0, -offset.y)
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var plane: Vector3 = normal * Grid.SIZE * 0.5
		var door: bool = side == door_side
		for segment: Dictionary in CaveKit.segments(door, "gate" if door else ""):
			if bool(segment.get("single", false)):
				continue
			var piece: String = str(segment["piece"])
			var mesh: Mesh = WallPieces.mesh(piece, look) if not look.is_empty() \
				else CaveKit.mesh(piece, family, kit, "%s:%d:%s" % [entrance, side, str(segment["offset"])])
			if mesh == null:
				continue
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.position = plane + tangent * float(segment["offset"])
			node.rotation = Vector3(0.0, CaveKit.facing(normal), 0.0)
			node.scale = Vector3(float(segment["scale"]), 1.0, CaveKit.FACE_DEPTH)
			var own: bool = WallKits.own_colour(CaveKit.kit_of(mesh))
			node.material_override = WallPieces.material(look, tint, saturation) if not look.is_empty() and not WallPieces.is_model(mesh) \
				else Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D,
					WallKits.tint_of(CaveKit.kit_of(mesh)) if own else tint, 1.0 if own else saturation)
			node.set_meta("opaque_material", node.material_override)
			house.add_child(node)
	# Without the pack: the closed building's plain walls, as a vacated cell's (MapWindow.build_mass()).
	if house.get_child_count() == 0 and not modelled:
		var walls := MeshInstance3D.new()
		walls.name = "Walls"
		walls.mesh = ShapeLibrary.make_box(Vector3(Grid.SIZE - 0.1, MapRoof.BASE, Grid.SIZE - 0.1))
		walls.position = Vector3(0.0, MapRoof.BASE * 0.5, 0.0)
		walls.material_override = Palette.shade(null, tint.lerp(Color.WHITE, 0.35) * Color(0.82, 0.78, 0.72), 1.0, 0.0, Palette.DETAIL_ROCK)
		house.add_child(walls)
	house.set_meta("lid", roof)
	MaterialLibrary.keep_under(house)
	return house
