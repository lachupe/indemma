class_name LegendHouse
extends RefCounted
const LapSpy_legend_house = preload("res://tools/lap_spy.gd")

const NODE: String = "LegendHouse"

static func build(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary) -> Node3D:
	LapSpy_legend_house.lap("legend_house:7")
	var entrance: String = SpaceSchema.front_into(record)
	LapSpy_legend_house.lap("legend_house:8")
	var unturn := Transform3D(root.transform.basis.orthonormalized().inverse(), Vector3.ZERO)
	LapSpy_legend_house.lap("legend_house:9")
	var row := HouseKitCrown.outer_row(str(record.get("id", "")))
	LapSpy_legend_house.lap("legend_house:10")
	if not row.is_empty():
		LapSpy_legend_house.lap("legend_house:11")
		var placed := planned_house(root, catalogue, overlay, record, entrance, row, unturn, "its outer plan %s" % str(row.get("key", "")))
		LapSpy_legend_house.lap("legend_house:12")
		if placed != null:
			LapSpy_legend_house.lap("legend_house:13")
			return placed
	LapSpy_legend_house.lap("legend_house:14")
	var design_name: String = plot_design(catalogue, entrance)
	LapSpy_legend_house.lap("legend_house:15")
	if not design_name.is_empty():
		LapSpy_legend_house.lap("legend_house:16")
		var made := stored_house(root, catalogue, overlay, record, entrance, design_name, unturn)
		LapSpy_legend_house.lap("legend_house:17")
		if made != null:
			LapSpy_legend_house.lap("legend_house:18")
			return made
	LapSpy_legend_house.lap("legend_house:19")
	if garden_home(record):
		LapSpy_legend_house.lap("legend_house:20")
		return garden_house(root, catalogue, overlay, record, entrance, unturn)
	LapSpy_legend_house.lap("legend_house:21")
	return wall_kit_house(root, catalogue, overlay, record, entrance, unturn)

static func plot_design(catalogue: MapCatalogue, entrance: String) -> String:
	LapSpy_legend_house.lap("legend_house:24")
	for row_variant: Variant in BakedEdges.plots_on(catalogue):
		LapSpy_legend_house.lap("legend_house:25")
		var row := TypedRead.dict_of(row_variant)
		LapSpy_legend_house.lap("legend_house:26")
		if TypedRead.arr(row, "rooms").has(entrance):
			LapSpy_legend_house.lap("legend_house:27")
			return TypedRead.text(row, "design")
	LapSpy_legend_house.lap("legend_house:28")
	return ""

static func stored_plan(catalogue: MapCatalogue, design: Dictionary, entrance: String, members: Array = []) -> Dictionary:
	LapSpy_legend_house.lap("legend_house:31")
	if design.is_empty() or not design.has("placements") or not design.has("miniature_ground"):
		LapSpy_legend_house.lap("legend_house:32")
		return {}
	LapSpy_legend_house.lap("legend_house:33")
	var plan := HouseKitCrown.stood_on([entrance], design)
	LapSpy_legend_house.lap("legend_house:34")
	if plan.is_empty():
		LapSpy_legend_house.lap("legend_house:35")
		return {}
	LapSpy_legend_house.lap("legend_house:36")
	var ground: Array = TypedRead.arr(plan, "miniature_ground")
	LapSpy_legend_house.lap("legend_house:37")
	var hung: Array = []
	LapSpy_legend_house.lap("legend_house:38")
	for side: String in Grid.SIDES:
		LapSpy_legend_house.lap("legend_house:39")
		var part := HouseWays.part_on(catalogue, plan, side)
		LapSpy_legend_house.lap("legend_house:40")
		if part.is_empty() or TypedRead.arr(part, "ways").is_empty():
			LapSpy_legend_house.lap("legend_house:41")
			continue
		LapSpy_legend_house.lap("legend_house:42")
		var opened := HouseWays.opened_by(plan, part)
		LapSpy_legend_house.lap("legend_house:43")
		var opened_ground := TypedRead.arr(opened, "miniature_ground")
		LapSpy_legend_house.lap("legend_house:44")
		var opened_keys := {}
		LapSpy_legend_house.lap("legend_house:45")
		for piece: Variant in opened_ground:
			LapSpy_legend_house.lap("legend_house:46")
			opened_keys[str((piece as Dictionary).get("key", ""))] = true
		LapSpy_legend_house.lap("legend_house:47")
		var kept: Array = []
		LapSpy_legend_house.lap("legend_house:48")
		for piece: Variant in ground:
			LapSpy_legend_house.lap("legend_house:49")
			var key := str((piece as Dictionary).get("key", ""))
			LapSpy_legend_house.lap("legend_house:50")
			if not key.begins_with(side + "/") and not opened_keys.has(key):
				LapSpy_legend_house.lap("legend_house:51")
				kept.append(piece)
		LapSpy_legend_house.lap("legend_house:52")
		ground = kept + opened_ground
		LapSpy_legend_house.lap("legend_house:53")
		plan["miniature_ground"] = ground
		LapSpy_legend_house.lap("legend_house:54")
		hung.append_array(TypedRead.arr(part, "hung"))
	LapSpy_legend_house.lap("legend_house:55")
	plan["placements"] = ground + TypedRead.arr(plan, "placements") + hung
	LapSpy_legend_house.lap("legend_house:56")
	plan["rooms"] = [entrance]
	LapSpy_legend_house.lap("legend_house:57")
	plan["members"] = members if not members.is_empty() else [entrance]
	LapSpy_legend_house.lap("legend_house:58")
	return plan

static func home_rooms(record: Dictionary, entrance: String) -> Array[String]:
	LapSpy_legend_house.lap("legend_house:61")
	var found: Array[String] = [entrance]
	LapSpy_legend_house.lap("legend_house:62")
	for member_variant: Variant in TypedRead.arr(record, "members"):
		LapSpy_legend_house.lap("legend_house:63")
		var member: String = str(member_variant)
		LapSpy_legend_house.lap("legend_house:64")
		if not found.has(member):
			LapSpy_legend_house.lap("legend_house:65")
			found.append(member)
	LapSpy_legend_house.lap("legend_house:66")
	return found

static func stored_house(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, entrance: String,
		design_name: String, unturn: Transform3D) -> MapRoof:
	LapSpy_legend_house.lap("legend_house:70")
	var design := TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PLOT_FOLDER + design_name + ".json"))
	LapSpy_legend_house.lap("legend_house:71")
	var plan := stored_plan(catalogue, design, entrance, home_rooms(record, entrance))
	LapSpy_legend_house.lap("legend_house:72")
	if plan.is_empty():
		LapSpy_legend_house.lap("legend_house:73")
		return null
	LapSpy_legend_house.lap("legend_house:74")
	var house := planned_house(root, catalogue, overlay, record, entrance, plan, unturn, "its stored plot house %s" % design_name)
	LapSpy_legend_house.lap("legend_house:75")
	if house != null:
		LapSpy_legend_house.lap("legend_house:76")
		house.set_meta("design", design_name)
	LapSpy_legend_house.lap("legend_house:77")
	return house

static func planned_house(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, entrance: String,
		plan: Dictionary, unturn: Transform3D, source: String) -> MapRoof:
	LapSpy_legend_house.lap("legend_house:81")
	var house := MapRoof.new()
	LapSpy_legend_house.lap("legend_house:82")
	house.name = NODE
	LapSpy_legend_house.lap("legend_house:83")
	house.set_meta("origin", "legend_house")
	LapSpy_legend_house.lap("legend_house:84")
	house.set_meta("evidence", "the house of the legend's home %s, %s" % [str(record.get("id", "")), source])
	LapSpy_legend_house.lap("legend_house:85")
	house.transform = unturn
	LapSpy_legend_house.lap("legend_house:86")
	house.map_catalogue = catalogue
	LapSpy_legend_house.lap("legend_house:87")
	house.map_overlay = overlay
	LapSpy_legend_house.lap("legend_house:88")
	house.rooms.assign(home_rooms(record, entrance))
	LapSpy_legend_house.lap("legend_house:89")
	house.cells.assign([Vector3i.ZERO])
	LapSpy_legend_house.lap("legend_house:90")
	house.anchor_id = entrance
	LapSpy_legend_house.lap("legend_house:91")
	root.add_child(house)
	LapSpy_legend_house.lap("legend_house:92")
	var targets: Array[Dictionary] = [{"crown": plan, "shift": Vector3.ZERO}]
	LapSpy_legend_house.lap("legend_house:93")
	if not HouseKitCrown.draw_plans(house, entrance, targets):
		LapSpy_legend_house.lap("legend_house:94")
		root.remove_child(house)
		LapSpy_legend_house.lap("legend_house:95")
		house.free()
		LapSpy_legend_house.lap("legend_house:96")
		return null
	LapSpy_legend_house.lap("legend_house:97")
	darken_secret_front(house, catalogue, record)
	LapSpy_legend_house.lap("legend_house:98")
	house.refresh_extent()
	LapSpy_legend_house.lap("legend_house:99")
	house.set_meta("lid", house)
	LapSpy_legend_house.lap("legend_house:100")
	MaterialLibrary.keep_under(house)
	LapSpy_legend_house.lap("legend_house:101")
	return house

static func darken_secret_front(drawn: Node3D, catalogue: MapCatalogue, record: Dictionary) -> void:
	LapSpy_legend_house.lap("legend_house:104")
	var front: Dictionary = TypedRead.dict(record, "front")
	LapSpy_legend_house.lap("legend_house:105")
	SecretDark.hang(drawn, catalogue, SpaceSchema.front_room(record), str(front.get("dir", "")))

static func garden_home(record: Dictionary) -> bool:
	LapSpy_legend_house.lap("legend_house:108")
	return bool(record.get("legend_garden", false))

static func wall_kit_facts(catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, entrance: String) -> Dictionary:
	LapSpy_legend_house.lap("legend_house:111")
	var front: String = SpaceSchema.front_room(record)
	LapSpy_legend_house.lap("legend_house:112")
	var street: Dictionary = overlay.resolve(catalogue, front) if catalogue.room_table.has(front) else {}
	LapSpy_legend_house.lap("legend_house:113")
	var family: String = BakedRooms.word(catalogue, entrance, "masonry") if catalogue.room_table.has(entrance) else WallKits.DEFAULT_FAMILY
	LapSpy_legend_house.lap("legend_house:114")
	var baked: Dictionary = SettleRead.legend_house(catalogue.layout, StringName(str(record.get("id", ""))))
	LapSpy_legend_house.lap("legend_house:115")
	var colours: Array = Palette.for_room(street)
	LapSpy_legend_house.lap("legend_house:116")
	return {"front": front, "family": family, "baked": baked, "culture": str(baked.get("culture", "")), "kit": str(baked.get("kit", "")),
		"look": str(baked.get("look", "")), "tint": colours[0], "saturation": float(colours[1]), "door_side": (SpaceSchema.front_side(record) + 2) % 4}

static func wall_kit_body(house: Node3D, entrance: String, data: Dictionary, modelled: bool, face_out: float = 0.0) -> void:
	LapSpy_legend_house.lap("legend_house:120")
	var tint: Color = data["tint"]
	LapSpy_legend_house.lap("legend_house:121")
	var family: String = data["family"]
	LapSpy_legend_house.lap("legend_house:122")
	var kit: String = data["kit"]
	LapSpy_legend_house.lap("legend_house:123")
	var look: String = data["look"]
	LapSpy_legend_house.lap("legend_house:124")
	for side: int in range(0 if modelled else 4):
		LapSpy_legend_house.lap("legend_house:125")
		var offset: Vector3i = Grid.OFFSETS[side]
		LapSpy_legend_house.lap("legend_house:126")
		var normal := Vector3(offset.x, 0.0, -offset.y)
		LapSpy_legend_house.lap("legend_house:127")
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		LapSpy_legend_house.lap("legend_house:128")
		var plane: Vector3 = normal * (Grid.SIZE * 0.5 + face_out)
		LapSpy_legend_house.lap("legend_house:129")
		var door: bool = side == int(data["door_side"])
		LapSpy_legend_house.lap("legend_house:130")
		for segment: Dictionary in CaveKit.segments(door, "gate" if door else ""):
			LapSpy_legend_house.lap("legend_house:131")
			if bool(segment.get("single", false)):
				LapSpy_legend_house.lap("legend_house:132")
				continue
			LapSpy_legend_house.lap("legend_house:133")
			var piece: String = str(segment["piece"])
			LapSpy_legend_house.lap("legend_house:134")
			var mesh: Mesh = WallPieces.mesh(piece, look) if not look.is_empty() \
				else CaveKit.mesh(piece, family, kit, "%s:%d:%s" % [entrance, side, str(segment["offset"])])
			LapSpy_legend_house.lap("legend_house:136")
			if mesh == null:
				LapSpy_legend_house.lap("legend_house:137")
				continue
			LapSpy_legend_house.lap("legend_house:138")
			var node := MeshInstance3D.new()
			LapSpy_legend_house.lap("legend_house:139")
			node.mesh = mesh
			LapSpy_legend_house.lap("legend_house:140")
			node.position = plane + tangent * float(segment["offset"])
			LapSpy_legend_house.lap("legend_house:141")
			node.rotation = Vector3(0.0, CaveKit.facing(normal), 0.0)
			LapSpy_legend_house.lap("legend_house:142")
			node.scale = Vector3(float(segment["scale"]), 1.0, CaveKit.FACE_DEPTH)
			LapSpy_legend_house.lap("legend_house:143")
			var own: bool = WallKits.own_colour(CaveKit.kit_of(mesh))
			LapSpy_legend_house.lap("legend_house:144")
			node.material_override = HouseScans.piece_material(mesh)
			LapSpy_legend_house.lap("legend_house:145")
			if node.material_override == null:
				LapSpy_legend_house.lap("legend_house:146")
				node.material_override = WallPieces.material(look, tint, float(data["saturation"])) if not look.is_empty() and not WallPieces.is_model(mesh) \
					else Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D,
						WallKits.tint_of(CaveKit.kit_of(mesh)) if own else tint, 1.0 if own else float(data["saturation"]))
			LapSpy_legend_house.lap("legend_house:149")
			node.set_meta("opaque_material", node.material_override)
			LapSpy_legend_house.lap("legend_house:150")
			house.add_child(node)
	LapSpy_legend_house.lap("legend_house:151")
	if house.get_child_count() == 0 and not modelled:
		LapSpy_legend_house.lap("legend_house:152")
		var walls := MeshInstance3D.new()
		LapSpy_legend_house.lap("legend_house:153")
		walls.name = "Walls"
		LapSpy_legend_house.lap("legend_house:154")
		walls.mesh = ShapeLibrary.make_box(Vector3(Grid.SIZE - 0.1, MapRoof.BASE, Grid.SIZE - 0.1))
		LapSpy_legend_house.lap("legend_house:155")
		walls.position = Vector3(0.0, MapRoof.BASE * 0.5, 0.0)
		LapSpy_legend_house.lap("legend_house:156")
		walls.material_override = Palette.shade(null, tint.lerp(Color.WHITE, 0.35) * Color(0.82, 0.78, 0.72), 1.0, 0.0, Palette.DETAIL_ROCK)
		LapSpy_legend_house.lap("legend_house:157")
		house.add_child(walls)

static func wall_kit_node(root: Node3D, record: Dictionary, unturn: Transform3D, evidence: String) -> Node3D:
	LapSpy_legend_house.lap("legend_house:160")
	var house := Node3D.new()
	LapSpy_legend_house.lap("legend_house:161")
	house.name = NODE
	LapSpy_legend_house.lap("legend_house:162")
	house.set_meta("origin", "legend_house")
	LapSpy_legend_house.lap("legend_house:163")
	house.set_meta("evidence", evidence % str(record.get("id", "")))
	LapSpy_legend_house.lap("legend_house:164")
	house.transform = unturn
	LapSpy_legend_house.lap("legend_house:165")
	root.add_child(house)
	LapSpy_legend_house.lap("legend_house:166")
	return house

static func garden_house(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, entrance: String,
		unturn: Transform3D) -> Node3D:
	LapSpy_legend_house.lap("legend_house:170")
	var house := wall_kit_node(root, record, unturn, "the walls and gate of the legend's garden %s, under the open sky")
	LapSpy_legend_house.lap("legend_house:171")
	var data := wall_kit_facts(catalogue, overlay, record, entrance)
	LapSpy_legend_house.lap("legend_house:172")
	wall_kit_body(house, entrance, data, false, HouseKitCrown.PROUD)
	LapSpy_legend_house.lap("legend_house:173")
	MaterialLibrary.keep_under(house)
	LapSpy_legend_house.lap("legend_house:174")
	return house

static func wall_kit_house(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, entrance: String,
		unturn: Transform3D) -> Node3D:
	LapSpy_legend_house.lap("legend_house:178")
	var data := wall_kit_facts(catalogue, overlay, record, entrance)
	LapSpy_legend_house.lap("legend_house:179")
	var tint: Color = data["tint"]
	LapSpy_legend_house.lap("legend_house:180")
	var saturation: float = data["saturation"]
	LapSpy_legend_house.lap("legend_house:181")
	var door_side: int = int(data["door_side"])
	LapSpy_legend_house.lap("legend_house:182")
	var house := wall_kit_node(root, record, unturn, "the house of the legend's home %s, the town's roofed house")
	LapSpy_legend_house.lap("legend_house:183")
	var plan := HouseKitRoofs.known_plan(catalogue, entrance)
	LapSpy_legend_house.lap("legend_house:184")
	var planned := HouseKitRoofs.fits(catalogue.layout, entrance, plan)
	LapSpy_legend_house.lap("legend_house:185")
	if planned and TypedRead.arr(plan, "placements").is_empty():
		LapSpy_legend_house.lap("legend_house:186")
		wall_kit_body(house, entrance, data, false)
		LapSpy_legend_house.lap("legend_house:187")
		MaterialLibrary.keep_under(house)
		LapSpy_legend_house.lap("legend_house:188")
		return house
	LapSpy_legend_house.lap("legend_house:189")
	var roof := MapRoof.new()
	LapSpy_legend_house.lap("legend_house:190")
	roof.transform = unturn
	LapSpy_legend_house.lap("legend_house:191")
	roof.map_catalogue = catalogue
	LapSpy_legend_house.lap("legend_house:192")
	roof.map_overlay = overlay
	LapSpy_legend_house.lap("legend_house:193")
	root.add_child(roof)
	LapSpy_legend_house.lap("legend_house:194")
	var light: Color = tint.lerp(Color.WHITE, 0.35)
	LapSpy_legend_house.lap("legend_house:195")
	var front: String = str(data["front"])
	LapSpy_legend_house.lap("legend_house:196")
	roof.build({"rooms": [entrance], "cells": [Vector3i.ZERO], "cutaway_rooms": home_rooms(record, entrance),
		"anchor": entrance if planned or front.is_empty() else front, "ridge_x": door_side % 2 == 1,
		"culture": data["culture"], "roof": (data["baked"] as Dictionary).get("roof", {}),
		"capped": [false], "eaves": [[true, true, true, true]]}, {"tint": tint, "saturation": saturation,
		"roof": Color(0.63, 0.47, 0.33) * light, "gable": Color(0.58, 0.53, 0.45) * light})
	LapSpy_legend_house.lap("legend_house:201")
	darken_secret_front(roof, catalogue, record)
	LapSpy_legend_house.lap("legend_house:202")
	var modelled: bool = roof.has_meta("turf_model")
	LapSpy_legend_house.lap("legend_house:203")
	wall_kit_body(house, entrance, data, modelled)
	LapSpy_legend_house.lap("legend_house:204")
	house.set_meta("lid", roof)
	LapSpy_legend_house.lap("legend_house:205")
	MaterialLibrary.keep_under(house)
	LapSpy_legend_house.lap("legend_house:206")
	return house
