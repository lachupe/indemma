class_name LegendHouse
extends RefCounted

const NODE: String = "LegendHouse"

static func build(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, ahead: HouseDraft = null) -> Node3D:
	var entrance: String = SpaceSchema.front_into(record)
	var unturn := Transform3D(root.transform.basis.orthonormalized().inverse(), Vector3.ZERO)
	var row := HouseKitCrown.outer_row(str(record.get("id", "")))
	if not row.is_empty():
		var placed := planned_house(root, catalogue, overlay, record, entrance, row, unturn, "its outer plan %s" % str(row.get("key", "")), ahead)
		if placed != null:
			return placed
	var design_name: String = plot_design(catalogue, entrance)
	if not design_name.is_empty():
		var made := stored_house(root, catalogue, overlay, record, entrance, design_name, unturn, ahead)
		if made != null:
			return made
	if not OldKit.stands(catalogue, [entrance], OldKit.FRONTS):
		return wall_kit_node(root, record, unturn, "nothing, the legend's home %s has no plan")
	if garden_home(record):
		return garden_house(root, catalogue, overlay, record, entrance, unturn)
	return wall_kit_house(root, catalogue, overlay, record, entrance, unturn)

static func draft_of(catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary) -> HouseDraft:
	var entrance: String = SpaceSchema.front_into(record)
	var plan := HouseKitCrown.outer_row(str(record.get("id", "")))
	if plan.is_empty():
		var design_name: String = plot_design(catalogue, entrance)
		if not design_name.is_empty():
			plan = stored_plan(catalogue, plot_of(design_name), entrance, home_rooms(record, entrance))
	if plan.is_empty():
		return null
	var house := roof_of(catalogue, overlay, record, entrance)
	var draft := HouseDraft.planned(house, entrance, targets_of(plan))
	house.free()
	return draft

static func plot_of(design_name: String) -> Dictionary:
	return TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PLOT_FOLDER + design_name + ".json"))

static func targets_of(plan: Dictionary) -> Array[Dictionary]:
	return [{"crown": plan, "shift": Vector3.ZERO}]

static func roof_of(catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, entrance: String) -> MapRoof:
	var house := MapRoof.new()
	house.map_catalogue = catalogue
	house.map_overlay = overlay
	house.rooms.assign(home_rooms(record, entrance))
	house.cells.assign([Vector3i.ZERO])
	house.anchor_id = entrance
	return house

static func plot_design(catalogue: MapCatalogue, entrance: String) -> String:
	for row_variant: Variant in BakedEdges.plots_on(catalogue):
		var row := TypedRead.dict_of(row_variant)
		if TypedRead.arr(row, "rooms").has(entrance):
			return TypedRead.text(row, "design")
	return ""

static func stored_plan(catalogue: MapCatalogue, design: Dictionary, entrance: String, members: Array = []) -> Dictionary:
	if design.is_empty() or not design.has("placements") or not design.has("miniature_ground"):
		return {}
	var plan := HouseKitCrown.stood_on([entrance], design)
	if plan.is_empty():
		return {}
	var ground: Array = TypedRead.arr(plan, "miniature_ground")
	var hung: Array = []
	for side: String in Grid.SIDES:
		var part := HouseWays.part_on(catalogue, plan, side)
		if part.is_empty() or TypedRead.arr(part, "ways").is_empty():
			continue
		var opened := HouseWays.opened_by(plan, part)
		var opened_ground := TypedRead.arr(opened, "miniature_ground")
		var opened_keys := {}
		for piece: Variant in opened_ground:
			opened_keys[str((piece as Dictionary).get("key", ""))] = true
		var kept: Array = []
		for piece: Variant in ground:
			var key := str((piece as Dictionary).get("key", ""))
			if not key.begins_with(side + "/") and not opened_keys.has(key):
				kept.append(piece)
		ground = kept + opened_ground
		plan["miniature_ground"] = ground
		hung.append_array(TypedRead.arr(part, "hung"))
	plan["placements"] = ground + TypedRead.arr(plan, "placements") + hung
	plan["rooms"] = [entrance]
	plan["members"] = members if not members.is_empty() else [entrance]
	return plan

static func home_rooms(record: Dictionary, entrance: String) -> Array[String]:
	var found: Array[String] = [entrance]
	for member_variant: Variant in TypedRead.arr(record, "members"):
		var member: String = str(member_variant)
		if not found.has(member):
			found.append(member)
	return found

static func stored_house(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, entrance: String,
		design_name: String, unturn: Transform3D, ahead: HouseDraft = null) -> MapRoof:
	var plan := stored_plan(catalogue, plot_of(design_name), entrance, home_rooms(record, entrance))
	if plan.is_empty():
		return null
	var house := planned_house(root, catalogue, overlay, record, entrance, plan, unturn, "its stored plot house %s" % design_name, ahead)
	if house != null:
		house.set_meta("design", design_name)
	return house

static func planned_house(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, entrance: String,
		plan: Dictionary, unturn: Transform3D, source: String, ahead: HouseDraft = null) -> MapRoof:
	var house := roof_of(catalogue, overlay, record, entrance)
	house.draft = ahead
	house.name = NODE
	house.set_meta("origin", "legend_house")
	house.set_meta("evidence", "the house of the legend's home %s, %s" % [str(record.get("id", "")), source])
	house.transform = unturn
	root.add_child(house)
	var stood: bool = HouseKitCrown.draw_plans(house, entrance, targets_of(plan))
	house.draft = null
	if not stood:
		root.remove_child(house)
		house.free()
		return null
	darken_secret_front(house, catalogue, record)
	house.refresh_extent()
	house.set_meta("lid", house)
	MaterialLibrary.keep_under(house)
	return house

static func darken_secret_front(drawn: Node3D, catalogue: MapCatalogue, record: Dictionary) -> void:
	var front: Dictionary = TypedRead.dict(record, "front")
	SecretDark.hang(drawn, catalogue, SpaceSchema.front_room(record), str(front.get("dir", "")))

static func garden_home(record: Dictionary) -> bool:
	return bool(record.get("legend_garden", false))

static func wall_kit_facts(catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, entrance: String) -> Dictionary:
	var front: String = SpaceSchema.front_room(record)
	var street: Dictionary = overlay.resolve(catalogue, front) if catalogue.room_table.has(front) else {}
	var family: String = BakedRooms.word(catalogue, entrance, "masonry") if catalogue.room_table.has(entrance) else WallKits.DEFAULT_FAMILY
	var baked: Dictionary = SettleRead.legend_house(catalogue.layout, StringName(str(record.get("id", ""))))
	var colours: Array = Palette.for_room(street)
	return {"front": front, "family": family, "baked": baked, "culture": str(baked.get("culture", "")), "kit": str(baked.get("kit", "")),
		"look": str(baked.get("look", "")), "tint": colours[0], "saturation": float(colours[1]), "door_side": (SpaceSchema.front_side(record) + 2) % 4}

static func wall_kit_body(house: Node3D, entrance: String, data: Dictionary, modelled: bool, face_out: float = 0.0,
		bare_side: int = -1) -> void:
	var tint: Color = data["tint"]
	var family: String = data["family"]
	var kit: String = data["kit"]
	var look: String = data["look"]
	for side: int in range(0 if modelled else 4):
		if side == bare_side:
			continue
		var offset: Vector3i = Grid.OFFSETS[side]
		var normal := Vector3(offset.x, 0.0, -offset.y)
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var plane: Vector3 = normal * (Grid.SIZE * 0.5 + face_out)
		var door: bool = side == int(data["door_side"])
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
			node.material_override = HouseScans.piece_material(mesh)
			if node.material_override == null:
				node.material_override = WallPieces.material(look, tint, float(data["saturation"])) if not look.is_empty() and not WallPieces.is_model(mesh) \
					else Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D,
						WallKits.tint_of(CaveKit.kit_of(mesh)) if own else tint, 1.0 if own else float(data["saturation"]))
			node.set_meta("opaque_material", node.material_override)
			house.add_child(node)
	if house.get_child_count() == 0 and not modelled and bare_side < 0:
		var walls := MeshInstance3D.new()
		walls.name = "Walls"
		walls.mesh = ShapeLibrary.make_box(Vector3(Grid.SIZE - 0.1, MapRoof.BASE, Grid.SIZE - 0.1))
		walls.position = Vector3(0.0, MapRoof.BASE * 0.5, 0.0)
		walls.material_override = Palette.shade(null, tint.lerp(Color.WHITE, 0.35) * Color(0.82, 0.78, 0.72), 1.0, 0.0, Palette.DETAIL_ROCK)
		house.add_child(walls)

static func wall_kit_node(root: Node3D, record: Dictionary, unturn: Transform3D, evidence: String) -> Node3D:
	var house := Node3D.new()
	house.name = NODE
	house.set_meta("origin", "legend_house")
	house.set_meta("evidence", evidence % str(record.get("id", "")))
	house.transform = unturn
	root.add_child(house)
	return house

static func garden_house(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, entrance: String,
		unturn: Transform3D) -> Node3D:
	var house := wall_kit_node(root, record, unturn, "the walls of the legend's garden %s, under the open sky, its street side the street's own fence or hedge")
	var data := wall_kit_facts(catalogue, overlay, record, entrance)
	wall_kit_body(house, entrance, data, false, HouseKitCrown.PROUD, int(data["door_side"]))
	MaterialLibrary.keep_under(house)
	return house

static func wall_kit_house(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, entrance: String,
		unturn: Transform3D) -> Node3D:
	var data := wall_kit_facts(catalogue, overlay, record, entrance)
	var tint: Color = data["tint"]
	var saturation: float = data["saturation"]
	var door_side: int = int(data["door_side"])
	var house := wall_kit_node(root, record, unturn, "the house of the legend's home %s, the town's roofed house")
	var plan := HouseKitRoofs.known_plan(catalogue, entrance)
	var planned := HouseKitRoofs.fits(catalogue.layout, entrance, plan)
	if planned and TypedRead.arr(plan, "placements").is_empty():
		wall_kit_body(house, entrance, data, false)
		MaterialLibrary.keep_under(house)
		return house
	var roof := MapRoof.new()
	roof.old_drawer = OldKit.FRONTS
	roof.transform = unturn
	roof.map_catalogue = catalogue
	roof.map_overlay = overlay
	root.add_child(roof)
	var light: Color = tint.lerp(Color.WHITE, 0.35)
	var front: String = str(data["front"])
	roof.build({"rooms": [entrance], "cells": [Vector3i.ZERO], "cutaway_rooms": home_rooms(record, entrance),
		"anchor": entrance if planned or front.is_empty() else front, "ridge_x": door_side % 2 == 1,
		"culture": data["culture"], "roof": (data["baked"] as Dictionary).get("roof", {}),
		"capped": [false], "eaves": [[true, true, true, true]]}, {"tint": tint, "saturation": saturation,
		"roof": Color(0.63, 0.47, 0.33) * light, "gable": Color(0.58, 0.53, 0.45) * light})
	darken_secret_front(roof, catalogue, record)
	var modelled: bool = roof.has_meta("turf_model")
	wall_kit_body(house, entrance, data, modelled)
	house.set_meta("lid", roof)
	MaterialLibrary.keep_under(house)
	return house
