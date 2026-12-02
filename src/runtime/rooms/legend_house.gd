class_name LegendHouse
extends RefCounted

# A legend's home's house (LayoutPlacement.legend_house()): the town's own ordinary roofed house standing in the free cell
# across the side of the room it is entered from, not an instance's cottage icon. The user, 2026-10-25: "Oh, no. I did not
# mean the cottage houses. I mean the normal city roofed houses"; and of Rivendell: "In rivendell the houses are also not of
# elven architecture. They should be just like the rest of elven roofed houses".
#
# So it is built as the town's built rooms are: walls of the wall kit its builders' roofed rooms wear (the home's entrance
# room's `wall_kit` under a roof, WallKitRule.under_roof(), over its masonry's own pieces; CaveKit.mesh()), in the street's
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
	var entrance: String = SpaceEntries.front_into(record)
	var front: String = SpaceEntries.front_room(record)
	var inside: Dictionary = overlay.resolve(catalogue, entrance) if catalogue.rooms.has(entrance) else {}
	var street: Dictionary = overlay.resolve(catalogue, front) if catalogue.rooms.has(front) else {}
	var terrain: String = catalogue.layout.terrain_of(entrance) if catalogue.rooms.has(entrance) else "INDOORS"
	var family: String = str(inside.get("masonry", CaveRule.default_family(terrain)))
	# Who built the town: the street's own builders (its readings' culture over its area's region's, WallKitRule.culture_of(),
	# as MapRoomView reads a room's), else the town's (town_culture()): Rivendell's residency street has neither area nor
	# reading in several rooms, and its houses are elven all the same.
	var culture: String = WallKitRule.culture_of(street.get("materials"), str(street.get("culture", "")))
	if culture.is_empty():
		culture = town_culture(catalogue, overlay, front)
	# The home's own kit, else the roofed kit its builders' houses wear (WallKitRule.kit_for()), as the town's other houses.
	var own_kit: String = str(inside.get("wall_kit", ""))
	var kit: String = WallKitRule.under_roof(own_kit if not own_kit.is_empty() else WallKitRule.kit_for(culture, "", family, true))
	# FIX.793 S2a: no kit of its builders, their indoor wall (WallKitRule.built_of(), the rule KitFace.room_kit() reads), never the
	# dungeon kit's slabs; a look of its own (timber) is not drawn here, so a home of such builders keeps its masonry's pieces as before.
	if kit.is_empty() and family == "worked":
		kit = WallKitRule.built_of(culture, true)[0]
	var colours: Array = Palette.for_room(street)
	var tint: Color = colours[0]
	var saturation: float = float(colours[1])
	# The house's side towards the street, where the street's doorway stands.
	var door_side: int = (SpaceEntries.front_side(record) + 2) % 4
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
		"culture": culture,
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
		for segment: Dictionary in CaveKit.segments(door, door, false, family):
			if bool(segment.get("single", false)):
				continue
			var mesh: Mesh = CaveKit.mesh(str(segment["piece"]), family, kit, "%s:%d:%s" % [entrance, side, str(segment["offset"])])
			if mesh == null:
				continue
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.position = plane + tangent * float(segment["offset"])
			node.rotation = Vector3(0.0, CaveKit.facing(normal), 0.0)
			node.scale = Vector3(float(segment["scale"]), 1.0, CaveKit.FACE_DEPTH)
			var own: bool = WallKitRule.own_colour(CaveKit.kit_of(mesh))
			node.material_override = Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D,
				WallKitRule.tint_of(CaveKit.kit_of(mesh)) if own else tint, 1.0 if own else saturation)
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

## Who built the town the room `id` stands in: the first culture an area or region states (MapOverlay.place_culture()) among
## the rooms of its frame (the town's space, MapLayout.frame_of()), "" where none does or it stands in the world's frame.
static func town_culture(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	if id.is_empty() or not catalogue.rooms.has(id):
		return ""
	var frame: StringName = catalogue.layout.frame_of(id)
	if frame == &"":
		return ""
	for member: Variant in catalogue.layout.space(frame).get("members", []):
		var found: String = overlay.place_culture(catalogue, str(member)) if catalogue.rooms.has(str(member)) else ""
		if not found.is_empty():
			return found
	return ""
