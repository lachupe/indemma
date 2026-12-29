# tier: fast
extends "res://tests/test_support.gd"

const CASTLE: String = "3863"
const HOUSE: String = "3858"

var window: MapWindow
var camera: Camera3D


func run() -> void:
	window = MapWindow.new()
	camera = Camera3D.new()
	root.add_child(camera)
	wall()
	crown()
	roof(Vector3(8, 1, 8), "a lid over the figure")
	roof(Vector3(4, 12, 4), "a tower between camera and figure")
	ring_house()
	camera.free()
	window.free()
	end_test()


func drawn(anchor: String) -> MapRoof:
	var crowns := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.FORNOST_PATH)), "crowns")
	var made := MapRoof.new()
	made.rooms = [anchor]
	root.add_child(made)
	HouseKitCrown.draw_plans(made, anchor, [{"crown": TypedRead.dict(crowns, anchor), "shift": Vector3.ZERO}])
	return made


func cut(piece: MeshInstance3D) -> bool:
	var told: Variant = piece.get_instance_shader_parameter("house_cutaway")
	return told == true or piece.material_override != piece.get_meta("opaque_material")


func look(at: Vector3, aside: float) -> void:
	var off := Vector3.RIGHT * aside
	camera.position = at + Vector3(0, 6, 20) + off
	window.roofing.update_roofs(camera, at - Vector3(0, 6, 20) + off)


func middle(of: MapRoof) -> Vector3:
	return of.global_transform * of.extent.get_center()


func wall() -> void:
	var castle := drawn(CASTLE)
	check(castle.walls_stand(), "A castle crown says which of its pieces are its walls")
	castle.take_off(true)
	var walls := 0
	var lids := 0
	for piece: MeshInstance3D in castle.pieces:
		if piece.has_meta(MapRoof.STANDS_WALL):
			walls += 1
			check(castle.visible and piece.visible, "A wall of the castle stands while the figure is inside")
		else:
			lids += 1
			check(not piece.visible, "The roof over the figure comes off")
	check(walls > 0 and lids > 0, "The castle crown holds both walls and roof: %d, %d" % [walls, lids])
	window.roofing.roofs["castle"] = castle
	window.near_houses[CASTLE] = true
	window.current = CASTLE
	look(middle(castle), 0.0)
	check(castle.pieces.any(func(piece: MeshInstance3D) -> bool: return piece.visible and cut(piece)), "A wall before the figure fades from inside")
	look(middle(castle), 200.0)
	check(not castle.pieces.any(cut), "The wall comes back")
	castle.take_off(false)
	check(castle.pieces.all(func(piece: MeshInstance3D) -> bool: return piece.visible), "The whole crown returns outside")
	window.current = ""
	window.near_houses.clear()
	window.roofing.roofs.clear()
	castle.free()


func crown() -> void:
	var house := drawn(HOUSE)
	check(not house.walls_stand(), "A house crown comes off whole over the room's own walls")
	house.take_off(true)
	check(not house.visible, "Nothing of a house crown stays over the figure")
	house.take_off(false)
	window.roofing.roofs["house"] = house
	look(middle(house), 0.0)
	check(house.visible and house.pieces.all(cut), "A crown out of detail fades when it covers the figure")
	look(middle(house), 200.0)
	check(not house.pieces.any(cut), "The crown comes back")
	window.roofing.roofs.clear()
	house.free()


func roof(size: Vector3, said: String) -> void:
	var lid := MapRoof.new()
	root.add_child(lid)
	var box := BoxMesh.new()
	box.size = size
	lid.add_mesh(box, StandardMaterial3D.new(), "Lid")
	lid.extent = AABB(size * -0.5, size)
	lid.position = Vector3(0, 8, 0)
	window.roofing.roofs["lid"] = lid
	var piece := lid.pieces.front() as MeshInstance3D
	var own := piece.material_override
	look(lid.position, 0.0)
	var worn := piece.material_override as BaseMaterial3D
	check(piece.visible and worn != own and worn.albedo_color.a > 0.0, "See-through and still drawn: " + said)
	look(lid.position, 200.0)
	check(piece.material_override == own, "Solid again: " + said)
	window.roofing.roofs.clear()
	lid.free()


func ring_house() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	HouseKitCrown.stand_house(holder, "white_house", Vector3.ZERO, "edge")
	var house := holder.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is MapRoof).front() as MapRoof
	look(middle(house), 0.0)
	check(house.visible and house.pieces.all(cut), "A house that is only scenery fades like any other")
	look(middle(house), 200.0)
	check(not house.pieces.any(cut), "It comes back")
	holder.free()
