# tier: fast
extends "res://tests/test_support.gd"

const CASTLE: String = "3863"
const HOUSE: String = "3858"
const SightSurface := preload("res://tools/lib/sight_surface.gd")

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
	crown_owns_side()
	below_the_floor()
	lid_rule()
	storey_cut()
	faded_twice()
	stretched_room()
	later_surface_over_head()
	between_samples()
	floor_over_head()
	rails()
	hidden_sides()
	shaft_tower()
	hit_surface()
	cutaway_at_the_hit()
	wall_samples()
	replaced_wall()
	tower_over_part_of_the_figure()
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
	return piece.material_override != piece.get_meta("opaque_material")


func look(at: Vector3, aside: float) -> void:
	var off := Vector3.RIGHT * aside
	camera.position = at + Vector3(0, 6, 20) + off
	window.roofing.update_roofs(camera, at - Vector3(0, 6, 20) + off)


func opacity(piece: MeshInstance3D) -> float:
	if not piece.visible:
		return 0.0
	var plain := piece.material_override as BaseMaterial3D
	if plain != null:
		return 1.0 if plain.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED else plain.albedo_color.a
	var shaded := piece.material_override as ShaderMaterial
	if shaded == null:
		return 1.0
	var told: Variant = shaded.get_shader_parameter("house_cutaway")
	if shaded.shader == HouseScans.RELIEF_SHADER and told == true:
		return SightCone.House.FAINT
	var given: Variant = shaded.get_shader_parameter("opacity")
	if given is float:
		var value: float = given
		return value
	return 1.0


func faint(piece: MeshInstance3D) -> bool:
	var drawn_at := opacity(piece)
	return drawn_at > 0.0 and drawn_at < 0.5


func solid(piece: MeshInstance3D) -> bool:
	return is_equal_approx(opacity(piece), 1.0)


func side(tile: Node3D, base: float, ids: PackedStringArray) -> MeshInstance3D:
	var from := Vector3(-8.0, base, 8.0)
	var to := Vector3(8.0, base, 8.0)
	var holder := Node3D.new()
	tile.add_child(holder)
	holder.set_meta("rooms", ids)
	holder.set_meta("plane_center", (from + to) * 0.5)
	holder.set_meta("plane_normal", Vector3.BACK)
	holder.set_meta("plane_span", [from, to])
	var piece := MeshInstance3D.new()
	piece.mesh = ShapeLibrary.make_box(Vector3(16.0, 3.0, 0.3))
	piece.position = (from + to) * 0.5 + Vector3.UP * 1.5
	var stone: StandardMaterial3D = MaterialLibrary.standard(Color(0.5, 0.45, 0.4), Chamber.PLAIN_ROUGHNESS)
	piece.material_override = stone
	piece.set_meta("opaque_material", stone)
	holder.add_child(piece)
	return piece


func fade_sides(tile: Node3D, focus: Vector3, crowned: Dictionary[String, bool], rooms: Dictionary = {}) -> void:
	camera.position = focus + Vector3(0, 14, 18)
	camera.look_at(focus)
	SideKitDraw.fade({0: tile}, camera, focus, true, rooms, null, {}, {}, crowned)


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
	for piece: MeshInstance3D in castle.pieces:
		if piece.has_meta(MapRoof.STANDS_WALL):
			check(faint(piece), "A crown wall before the figure is drawn faint, not gone: %s at %.2f" % [piece.name, opacity(piece)])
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
	var stood := get_nodes_in_group(MapRoof.STANDING_HOUSE).hash()
	HouseKitCrown.stand_house(holder, "white_house", Vector3.ZERO, "edge")
	check(get_nodes_in_group(MapRoof.STANDING_HOUSE).hash() != stood, "A house stood while the camera rests asks for a new pass")
	var house := holder.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is MapRoof).front() as MapRoof
	look(middle(house), 0.0)
	check(house.visible and house.pieces.all(cut), "A house that is only scenery fades like any other")
	look(middle(house), 200.0)
	check(not house.pieces.any(cut), "It comes back")
	holder.free()


func crown_owns_side() -> void:
	var castle := drawn(CASTLE)
	castle.rooms.append("3864")
	castle.rooms.append("3865")
	window.roofing.roofs["castle"] = castle
	var crowned := window.roofing.crowned_rooms()
	check(crowned.has("3864"), "A crown with walls of its own names its rooms")
	var tile := Node3D.new()
	root.add_child(tile)
	var outer := side(tile, 0.0, ["3864"])
	var between := side(tile, 0.0, ["3864", "3865"])
	var focus := Vector3(0.0, 0.7, 0.0)
	fade_sides(tile, focus, crowned)
	check(opacity(outer) == 0.0, "The side the crown's own wall stands on is left to the crown")
	check(faint(between), "A wall between two rooms of the castle fades: %.2f" % opacity(between))
	fade_sides(tile, focus + Vector3(200.0, 0.0, 0.0), crowned)
	check(solid(outer) and solid(between), "Both sides come back")
	fade_sides(tile, focus, {})
	check(faint(outer), "Without a crown the side fades: %.2f" % opacity(outer))
	window.roofing.roofs.clear()
	tile.free()
	castle.free()


func hidden_sides() -> void:
	var tile := Node3D.new()
	root.add_child(tile)
	var piece := side(tile, 0.0, ["1"])
	var holder := piece.get_parent() as Node3D
	var focus := Vector3(0.0, 0.7, 0.0)
	var none: Dictionary[String, bool] = {}
	for way: int in 3:
		var rooms: Dictionary = {}
		fade_sides(tile, focus, none, rooms)
		check(faint(piece) and rooms.size() == 1, "The side fades and counts its room")
		put_away(tile, holder, way, true)
		fade_sides(tile, focus, none, rooms)
		check(piece.material_override == piece.get_meta("opaque_material") and rooms.is_empty() and not bool(holder.get_meta("faded", false)), "A hidden side gives back its mark, material and count (%d)" % way)
		put_away(tile, holder, way, false)
		fade_sides(tile, focus + Vector3(200.0, 0.0, 0.0), none, rooms)
		check(solid(piece) and rooms.is_empty(), "It comes back whole when nothing is in the way (%d)" % way)
	var crowned: Dictionary[String, bool] = {"1": true}
	fade_sides(tile, focus, crowned)
	check(not piece.visible, "The side under a crown is left to the crown")
	put_away(tile, holder, 2, true)
	fade_sides(tile, focus, crowned)
	check(not piece.visible, "A masked side is not shown again by the fade")
	tile.free()


func put_away(tile: Node3D, holder: Node3D, way: int, away: bool) -> void:
	if way == 0:
		tile.visible = not away
	elif way == 1:
		holder.visible = not away
	else:
		holder.set_meta(SideKitDraw.MASKED_META, away)
		for layer: Node in holder.get_children():
			(layer as Node3D).visible = not away


func below_the_floor() -> void:
	var tile := Node3D.new()
	root.add_child(tile)
	var gate := side(tile, 0.0, ["17854"])
	var here := side(tile, 8.0, ["17857"])
	fade_sides(tile, Vector3(0.0, 8.7, 0.0), {})
	check(solid(gate), "A gate a storey under the figure stays solid: %.2f" % opacity(gate))
	check(faint(here), "A wall on the figure's own floor fades: %.2f" % opacity(here))
	check(is_equal_approx(SightCone.FOCUS_OVER, OrbitRig.FOLLOW_OFFSET.y), "The floor is reckoned from the point the camera follows")
	tile.free()


func lid_rule() -> void:
	var lid := MapRoof.new()
	root.add_child(lid)
	var box := BoxMesh.new()
	box.size = Vector3(8, 1, 8)
	lid.add_mesh(box, StandardMaterial3D.new(), "Lid")
	var piece := lid.pieces.front() as MeshInstance3D
	var focus := Vector3(0.0, 0.7, 0.0)
	var eye := focus + Vector3(0, 14, 18)
	WindowRoofs.open_lid(lid, false, false, true, eye, focus, true)
	check(lid.visible and faint(piece), "A lid in the way is drawn faint: %.2f" % opacity(piece))
	WindowRoofs.open_lid(lid, true, false, true, eye, focus, false)
	check(not lid.visible, "A lid over the figure's head comes off")
	WindowRoofs.open_lid(lid, false, false, true, eye, focus, false)
	check(lid.visible and solid(piece), "A lid out of the way is solid")
	lid.free()


func storey_cut() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var piece := MeshInstance3D.new()
	piece.mesh = BoxMesh.new()
	piece.position = Vector3(0, 10, 0)
	piece.material_override = MaterialLibrary.standard(Color(0.5, 0.45, 0.4), Chamber.PLAIN_ROUGHNESS)
	holder.add_child(piece)
	WallFade.apply_storey_cut(holder, 5.0)
	check(piece.visible and faint(piece), "A piece above the cut that cannot be cut is drawn faint: %.2f" % opacity(piece))
	WallFade.apply_storey_cut(holder, WallFade.STOREY_UNCUT)
	check(solid(piece), "It is solid again without the cut")
	holder.free()


func faded_twice() -> void:
	var wall: ShaderMaterial = MaterialLibrary.shaded(Palette.HOUSE_WALL)
	var ghost: ShaderMaterial = Palette.faded(wall)
	check(ghost.shader == Palette.HOUSE_WALL_FADE and Palette.faded(ghost) == ghost, "A faded house wall faded again keeps its look")
	check(PieceSurfaces.is_fade_material(ghost), "A faded house wall is known as see-through")
	var turf: ShaderMaterial = Palette.faded(MaterialLibrary.shaded(Palette.TURF_SHADER))
	var left: float = turf.get_shader_parameter("over_head")
	check(turf.shader == Palette.TURF_SHADER and is_equal_approx(left, Palette.FADE_OPACITY), "A faded turf roof keeps the turf")


func stretched_room() -> void:
	var view := MapRoomView.new()
	root.add_child(view)
	view.scale = Vector3(4.0, 1.0, 1.0)
	view.position = Vector3(30.0, 0.0, 0.0)
	var fade := WallFade.new(window)
	var planes: Array[Plane] = [Plane(Vector3.RIGHT, 0.0)]
	fade.look_from(planes, INF)
	check(fade.may_fade(view), "A stretched room whose near wall is on screen can fade")
	view.scale = Vector3.ONE
	check(not fade.may_fade(view), "A room of one cell that far off screen cannot")
	view.free()


func later_surface_over_head() -> void:
	var above := Node3D.new()
	root.add_child(above)
	var box := BoxMesh.new()
	var shape := ArrayMesh.new()
	var arrays: Array = box.get_mesh_arrays()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var flame := ShaderMaterial.new()
	flame.shader = Shader.new()
	flame.shader.code = "shader_type spatial;"
	shape.surface_set_material(0, flame)
	shape.surface_set_material(1, StandardMaterial3D.new())
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	above.add_child(piece)
	WallFade.fade_all(above, true)
	check(piece.get_surface_override_material(1) != null and piece.get_surface_override_material(0) == null,
		"A plain surface behind a shader of its own is seen through, the shader is left")
	WallFade.fade_all(above, false)
	check(piece.get_surface_override_material(1) == null, "And is solid again")
	above.free()


func floor_over_head() -> void:
	var above := Node3D.new()
	root.add_child(above)
	var ground := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(16.0, 0.2, 16.0)
	ground.mesh = plate
	var floor_look: ShaderMaterial = RoomAttach.ground_material(null, {})
	ground.material_override = floor_look
	above.add_child(ground)
	var relief: ShaderMaterial = MaterialLibrary.shaded(HouseScans.RELIEF_SHADER)
	var slab := BoxMesh.new()
	slab.material = relief
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = slab
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D.IDENTITY)
	var row := MultiMeshInstance3D.new()
	row.multimesh = many
	above.add_child(row)
	WallFade.fade_all(above, true)
	var both: Array[GeometryInstance3D] = [ground, row]
	for piece: GeometryInstance3D in both:
		var worn := piece.material_override as ShaderMaterial
		var told: Variant = worn.get_shader_parameter("over_head") if worn != null else null
		var left: float = 1.0
		if told is float:
			left = told
		check(piece.visible and left > 0.0 and left < 0.5, "A floor over the figure's head is see-through and still drawn: %s at %.2f" % [piece.get_class(), left])
	WallFade.fade_all(above, false)
	check(ground.material_override == floor_look and row.material_override == null, "The floor is solid again")
	above.free()


func rails() -> void:
	var deck := Node3D.new()
	root.add_child(deck)
	var lines: Array[PackedVector2Array] = [PackedVector2Array([Vector2(-8, 8), Vector2(8, 8)])]
	TreeDeck.build_rails(deck, WoodsmanDeck.FOLDER + "rail", WoodsmanDeck.RAIL_LONG, WoodsmanDeck.FOLDER + "rail-post", false, lines)
	var drawn_rails := deck.find_children("*", "MultiMeshInstance3D", true, false)
	check(not drawn_rails.is_empty(), "The deck has rails")
	for node: Node in drawn_rails:
		var told: Variant = ((node as MultiMeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("house_cutaway")
		check(told == true, "A rail between camera and figure fades: %s" % node.name)
	deck.free()


func shaft_tower() -> void:
	var shaft := ChimneyShaft.new()
	root.add_child(shaft)
	var tower := Node3D.new()
	shaft.add_child(tower)
	shaft.tower = tower
	var box := BoxMesh.new()
	box.size = Vector3(4, 16, 4)
	var stone: StandardMaterial3D = MaterialLibrary.standard(Color(0.5, 0.48, 0.45), 1.0, MaterialLibrary.MATTE)
	var looks: Array[Material] = [stone]
	tower.set_meta("looks", looks)
	var lit := MeshInstance3D.new()
	lit.mesh = box
	lit.set_surface_override_material(0, stone)
	tower.add_child(lit)
	var dim := MeshInstance3D.new()
	dim.mesh = box
	dim.position = Vector3(0, -16, 0)
	dim.material_override = stone
	dim.set_meta("dim", stone)
	tower.add_child(dim)
	var focus := Vector3(0.0, 0.7, -8.0)
	camera.position = focus + Vector3(0, 14, 18)
	shaft.see_past(camera, focus, true)
	var worn := lit.get_surface_override_material(0) as BaseMaterial3D
	var under := dim.material_override as BaseMaterial3D
	check(lit.visible and worn != stone and worn.albedo_color.a < 0.5, "A tower between camera and figure is drawn faint")
	check(under != stone and under.albedo_color.a < 0.5, "The whole tower fades, its dark sections with it")
	shaft.see_past(camera, focus + Vector3(200.0, 0.0, 0.0), true)
	check(lit.get_surface_override_material(0) == stone and dim.material_override == stone, "The tower is solid again out of the way")
	shaft.see_past(camera, focus, true)
	shaft.see_past(camera, focus, false)
	check(lit.get_surface_override_material(0) == stone, "No see-through, no faded tower")
	shaft.free()


func between_samples() -> void:
	var lid := AABB(Vector3(-1.0, 9.95, 19.0), Vector3(2.0, 0.1, 2.0))
	check(SightCone.covers_box(Vector3(0, 20, 40), Vector3.ZERO, SightCone.RADIUS, lid), "A thin lid between two samples of the line is in the way")


func quad(mesh: ArrayMesh, left: float) -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(left, -1, 0), Vector3(left, 1, 0), Vector3(left + 2, 1, 0), Vector3(left, -1, 0), Vector3(left + 2, 1, 0), Vector3(left + 2, -1, 0)])
	GpuReadback.add_surface(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)


func hit_surface() -> void:
	var mesh := ArrayMesh.new()
	quad(mesh, -2.0)
	quad(mesh, 0.0)
	var surfaces: Array[TriangleMesh] = SightSurface.shapes(mesh)
	var culls := PackedInt32Array([BaseMaterial3D.CULL_DISABLED, BaseMaterial3D.CULL_DISABLED])
	for surface: int in 2:
		var across: float = -1.0 + 2.0 * surface
		var hits: Array[Dictionary] = SightSurface.crossed(surfaces, culls, Transform3D.IDENTITY, Vector3(across, 0, 5), Vector3(across, 0, -5))
		var found: int = -1
		if hits.size() == 1:
			found = hits[0]["surface"]
		check(found == surface, "A ray names the surface it hits, not another of the mesh: %d for %d" % [found, surface])


func cutaway_at_the_hit() -> void:
	var eye := Vector3(0, 10, 20)
	var figure := Vector3.ZERO
	var width: float = SightCone.radius(1.0, false)
	var inside: float = SightSurface.kept_share(eye.lerp(figure, 0.5), eye, figure, width, Vector3.RIGHT)
	var outside: float = SightSurface.kept_share(eye.lerp(figure, 0.5) + Vector3.RIGHT * 30.0, eye, figure, width, Vector3.RIGHT)
	var feet := figure + Vector3.DOWN * SightCone.MIDDLE * width / SightCone.RADIUS
	var low := feet + (eye - figure).slide(Vector3.UP).normalized() * width * 0.3
	check(SightSurface.kept_share(low + Vector3.UP * width * 0.02, eye, figure, width, Vector3.RIGHT) < 1.0, "A wall opens down to the figure's feet")
	check(is_equal_approx(SightSurface.kept_share(low + Vector3.DOWN * width * 0.05, eye, figure, width, Vector3.RIGHT), 1.0), "The wall under the figure's floor stays whole")
	check(SightSurface.kept_share(low.lerp(low + Vector3.DOWN * width, 0.5), low + Vector3.DOWN * width * 2.0, figure, width, Vector3.RIGHT) < 1.0,
		"Seen from below the wall under the floor opens")
	check(is_equal_approx(inside, Palette.FADE_OPACITY), "A point on the line to the figure is inside the cutaway: %.2f" % inside)
	check(is_equal_approx(outside, 1.0), "A point far aside is outside the cutaway: %.2f" % outside)


func wall_samples() -> void:
	var mesh := ArrayMesh.new()
	quad(mesh, -1.0)
	var samples: Array[PackedVector3Array] = SightSurface.wall_points(SightSurface.shapes(mesh))
	check(not samples.is_empty(), "An upright face gives points to ask what stands there")
	for sample: PackedVector3Array in samples:
		var segment: PackedVector3Array = SightSurface.across(sample, Transform3D.IDENTITY, Vector3(0, 0, 5))
		check(segment[0].z > 0.0 and segment[1].z < 0.0, "The look goes through the face from the camera's side")
		check(is_equal_approx(segment[0].distance_to(segment[1]), 2.0 * SightSurface.IN_PLACE), "The look reaches the same way to both sides of the face")


func stand(left: float, depth: float, drawn_as: float) -> SightSurface.Cover:
	var mesh := ArrayMesh.new()
	quad(mesh, left)
	var cover := SightSurface.Cover.new()
	cover.surfaces = SightSurface.shapes(mesh)
	cover.culls = PackedInt32Array([BaseMaterial3D.CULL_DISABLED])
	cover.placed = Transform3D(Basis.IDENTITY, Vector3(0, 0, depth))
	cover.box = cover.placed * mesh.get_aabb()
	cover.opacity = func(_at: Vector3, _surface: int) -> float: return drawn_as
	return cover


func replaced_wall() -> void:
	var mesh := ArrayMesh.new()
	quad(mesh, -1.0)
	var samples: Array[PackedVector3Array] = SightSurface.wall_points(SightSurface.shapes(mesh))
	var eye := Vector3(0, 0, 5)
	var cases: Array[Array] = [
		["a wall with nothing in its place is a hole", null, "yes"],
		["a crown that draws the edge closes it", stand(-1.0, 0.2, 1.0), "no"],
		["a crown that misses the edge leaves a hole", stand(1.5, 0.2, 1.0), "yes"],
		["cover over part of the edge is part", stand(-0.3, 0.2, 1.0), "part"],
		["a faded wall is neither hole nor closed", stand(-1.0, 0.2, Palette.FADE_OPACITY), "faded"],
	]
	for case: Array in cases:
		var what: String = case[0]
		var wanted: String = case[2]
		var covers: Array[SightSurface.Cover] = []
		if case[1] != null:
			var cover: SightSurface.Cover = case[1]
			covers.append(cover)
		var used: Array[SightSurface.Cover] = []
		var judged: String = SightSurface.verdict(SightSurface.looked(samples, Transform3D.IDENTITY, eye, covers, used))
		check(judged == wanted, "%s: %s" % [what, judged])
	var front: Array[SightSurface.Cover] = [stand(-1.0, 2.0, 1.0)]
	var thin: Array[SightSurface.Cover] = [stand(-1.0, 2.0, Palette.FADE_OPACITY), stand(3.0, 2.0, 1.0)]
	check(not SightSurface.clear(eye, Vector3(0.3, 0.1, 0.0), front), "A wall in front takes the edge out of sight")
	check(SightSurface.clear(eye, Vector3(0.3, 0.1, 0.0), thin), "A faded wall or one aside leaves the edge in sight")
	var rooms: Array[String] = ["a", "b"]
	var home: Dictionary[String, bool] = {"b": true, "c": true}
	check(SightSurface.belongs(rooms, "a", home) == "own room" and SightSurface.belongs(rooms, "c", home) == "same building", "An edge of the room or its building is told apart")
	check(SightSurface.belongs(rooms, "d", {}) == "other building", "An edge of another building is told apart")
	check(SightSurface.tallied("yes", "own room", true) == "hole" and SightSurface.tallied("yes", "same building", true) == "hole", "A hole in sight at home is the headline")
	check(SightSurface.tallied("yes", "other building", true) == "hole other" and SightSurface.tallied("yes", "own room", false) == "hole unseen", "Other holes are counted apart")


func tower_over_part_of_the_figure() -> void:
	var shaft := ChimneyShaft.new()
	root.add_child(shaft)
	var tower := Node3D.new()
	shaft.add_child(tower)
	shaft.tower = tower
	var box := BoxMesh.new()
	box.size = Vector3(4, 0.2, 1)
	var stone: StandardMaterial3D = MaterialLibrary.standard(Color(0.5, 0.48, 0.45), 1.0, MaterialLibrary.MATTE)
	var looks: Array[Material] = [stone]
	tower.set_meta("looks", looks)
	var part := MeshInstance3D.new()
	part.mesh = box
	part.set_surface_override_material(0, stone)
	tower.add_child(part)
	var focus := Vector3(0.0, SightCone.FOCUS_OVER, -8.0)
	camera.position = Vector3(0.0, SightCone.MIDDLE, 10.0)
	for case: Array in [[0.43, true, "the feet"], [1.29, true, "the head"], [2.0, false, "nothing"]]:
		var height: float = case[0]
		var faint: bool = case[1]
		var what: String = case[2]
		part.position = Vector3(0.0, height, 0.0)
		shaft.see_past(camera, focus, true)
		check((part.get_surface_override_material(0) != stone) == faint, "A tower that hides %s is judged by it" % what)
	shaft.free()
