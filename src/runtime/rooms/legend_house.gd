class_name LegendHouse
extends RefCounted

const NODE: String = "LegendHouse"

static func build(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary) -> Node3D:
	var entrance: String = SpaceSchema.front_into(record)
	var unturn := Transform3D(root.transform.basis.orthonormalized().inverse(), Vector3.ZERO)
	var design_name: String = plot_design(catalogue, entrance)
	if not design_name.is_empty():
		var made := stored_house(root, catalogue, overlay, record, entrance, design_name, unturn)
		if made != null:
			return made
	return wall_kit_house(root, catalogue, overlay, record, entrance, unturn)

static func plot_design(catalogue: MapCatalogue, entrance: String) -> String:
	for row_variant: Variant in BakedEdges.plots_on(catalogue):
		var row := TypedRead.dict_of(row_variant)
		if TypedRead.arr(row, "rooms").has(entrance):
			return TypedRead.text(row, "design")
	return ""

static func sealed_plan(design: Dictionary, entrance: String) -> Dictionary:
	if design.is_empty() or not design.has("placements") or not design.has("miniature_ground"):
		return {}
	var plan: Dictionary = design.duplicate()
	plan["placements"] = TypedRead.arr(design, "miniature_ground") + TypedRead.arr(design, "placements")
	plan["rooms"] = [entrance]
	return plan

static func home_rooms(record: Dictionary, entrance: String) -> Array[String]:
	var found: Array[String] = [entrance]
	for member_variant: Variant in TypedRead.arr(record, "members"):
		var member: String = str(member_variant)
		if not found.has(member):
			found.append(member)
	return found

static func stored_house(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, entrance: String,
		design_name: String, unturn: Transform3D) -> MapRoof:
	var design := TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PLOT_FOLDER + design_name + ".json"))
	var plan := sealed_plan(design, entrance)
	if plan.is_empty():
		return null
	var house := MapRoof.new()
	house.name = NODE
	house.set_meta("origin", "legend_house")
	house.set_meta("evidence", "the house of the legend's home %s, its stored plot house %s" % [str(record.get("id", "")), design_name])
	house.set_meta("design", design_name)
	house.transform = unturn
	house.map_catalogue = catalogue
	house.map_overlay = overlay
	house.rooms.assign(home_rooms(record, entrance))
	house.cells.assign([Vector3i.ZERO])
	house.anchor_id = entrance
	root.add_child(house)
	var targets: Array[Dictionary] = [{"crown": plan, "shift": Vector3.ZERO}]
	if not HouseKitCrown.draw_plans(house, entrance, targets):
		root.remove_child(house)
		house.free()
		return null
	house.refresh_extent()
	house.set_meta("lid", house)
	if root is LocalSpaceRoot:
		(root as LocalSpaceRoot).roofs[entrance] = house
	MaterialLibrary.keep_under(house)
	return house

static func wall_kit_house(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, entrance: String,
		unturn: Transform3D) -> Node3D:
	var house := Node3D.new()
	house.name = NODE
	house.set_meta("origin", "legend_house")
	house.set_meta("evidence", "the house of the legend's home %s, the town's roofed house" % str(record.get("id", "")))
	house.transform = unturn
	root.add_child(house)
	var front: String = SpaceSchema.front_room(record)
	var street: Dictionary = overlay.resolve(catalogue, front) if catalogue.rooms.has(front) else {}
	var family: String = BakedRooms.word(catalogue, entrance, "masonry") if catalogue.rooms.has(entrance) else WallKits.DEFAULT_FAMILY
	var baked: Dictionary = SettleRead.legend_house(catalogue.layout, StringName(str(record.get("id", ""))))
	var culture: String = str(baked.get("culture", ""))
	var kit: String = str(baked.get("kit", ""))
	var colours: Array = Palette.for_room(street)
	var tint: Color = colours[0]
	var saturation: float = float(colours[1])
	var door_side: int = (SpaceSchema.front_side(record) + 2) % 4
	var roof := MapRoof.new()
	roof.transform = unturn
	roof.map_catalogue = catalogue
	roof.map_overlay = overlay
	root.add_child(roof)
	var light: Color = tint.lerp(Color.WHITE, 0.35)
	roof.build({"rooms": [entrance], "cells": [Vector3i.ZERO], "anchor": front if not front.is_empty() else entrance, "ridge_x": door_side % 2 == 1,
		"culture": culture, "roof": baked.get("roof", {}),
		"capped": [false], "eaves": [[true, true, true, true]]}, {"tint": tint, "saturation": saturation,
		"roof": Color(0.63, 0.47, 0.33) * light, "gable": Color(0.58, 0.53, 0.45) * light})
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
			var mesh: Mesh = CaveKit.mesh(str(segment["piece"]), family, kit, "%s:%d:%s" % [entrance, side, str(segment["offset"])])
			if mesh == null:
				continue
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.position = plane + tangent * float(segment["offset"])
			node.rotation = Vector3(0.0, CaveKit.facing(normal), 0.0)
			node.scale = Vector3(float(segment["scale"]), 1.0, CaveKit.FACE_DEPTH)
			var own: bool = WallKits.own_colour(CaveKit.kit_of(mesh))
			node.material_override = Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D,
				WallKits.tint_of(CaveKit.kit_of(mesh)) if own else tint, 1.0 if own else saturation)
			node.set_meta("opaque_material", node.material_override)
			house.add_child(node)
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
