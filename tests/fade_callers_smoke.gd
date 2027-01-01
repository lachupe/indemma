# tier: fast
extends "res://tests/test_support.gd"

const CUT: float = 2.0
const PAST := Vector3(3.0, 0.0, 0.0)
const BEFORE := Vector3(-9.0, 0.0, 0.0)
const STEPS: Array[String] = ["side", "cut", "deck"]

var failed: bool = false
var camera: Camera3D

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	camera = Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(-5.0, 2.0, 0.0)
	camera.look_at(Vector3(0.0, 1.0, 0.0))
	camera.current = true
	a_room_wall_in_every_order()
	a_hedge_follows_two_rooms()
	a_late_piece_and_then_rest()
	a_wall_closed_for_art_takes_no_ghost()
	a_mob_under_a_deck_keeps_its_look()
	a_shadow_sheet_over_the_figure_stays_unseen()
	an_open_shell_is_not_drawn_again()
	a_tree_placed_by_hand_is_no_shell()
	print("fade_callers_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func palette(red: float) -> ShaderMaterial:
	return Palette.shade(null, Color(red, 0.4, 0.3), 1.0, 0.0, Palette.DETAIL_NONE)

func new_room() -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	var group := Node3D.new()
	view.add_child(group)
	view.wall_groups.append(group)
	view.normals = [Vector3.RIGHT]
	view.transparent_walls = true
	return view

func shows(piece: GeometryInstance3D, shader: Shader, opacity: float, said: String) -> void:
	var worn := piece.material_override as ShaderMaterial
	check(worn != null and worn.shader == shader, "%s: the right shader" % said)
	if worn != null and opacity > 0.0:
		var told: Variant = worn.get_shader_parameter("opacity")
		check(told is float and is_equal_approx(TypedRead.num_of(told), opacity), "%s: at %.2f (%s)" % [said, opacity, told])

func cut_at(piece: GeometryInstance3D) -> float:
	var worn := piece.material_override as ShaderMaterial
	var told: Variant = worn.get_shader_parameter("cut_y") if worn != null else null
	return TypedRead.num_of(told) if told is float else INF

func ask(room: MapRoomView, step: String, on: bool) -> void:
	match step:
		"side":
			room.update_wall_visibility(camera, PAST if on else BEFORE)
		"cut":
			WallFade.apply_storey_cut(room, CUT if on else WallFade.STOREY_UNCUT)
		"deck":
			WallFade.fade_all(room, on)

func a_room_wall_in_every_order() -> void:
	var own: ShaderMaterial = palette(0.2)
	var plain: StandardMaterial3D = MaterialLibrary.standard(Color(0.3, 0.5, 0.4), Chamber.PLAIN_ROUGHNESS)
	var room: MapRoomView = new_room()
	var wall: MeshInstance3D = room.box(room.wall_groups[0], Vector3.ZERO, Vector3(1.0, 9.0, 1.0), own)
	var bare: MeshInstance3D = room.box(room.wall_groups[0], Vector3.ZERO, Vector3(1.0, 9.0, 1.0), plain)
	var casts: int = wall.cast_shadow
	for first: String in STEPS:
		for second: String in STEPS:
			if first == second:
				continue
			var third: String = STEPS.filter(func(step: String) -> bool: return step != first and step != second)[0]
			var said: String = "%s, %s, %s" % [first, second, third]
			ask(room, first, true)
			match first:
				"side":
					shows(wall, Palette.FADE_SHADER, Palette.FADE_OPACITY, "A wall in the way")
					check(is_equal_approx(alpha(bare), PieceSurfaces.PLAIN_FADE_OPACITY), "A plain wall in the way is as faint")
				"cut":
					shows(wall, Palette.CUT_SHADER, 0.0, "A wall under a storey")
					check(is_equal_approx(cut_at(wall), CUT), "It is cut at the storey")
				"deck":
					shows(wall, Palette.FADE_SHADER, WallFade.DECK_OPACITY, "A wall over the figure")
					check(is_equal_approx(alpha(bare), WallFade.DECK_OPACITY), "A plain wall over the figure is as faint")
			ask(room, second, true)
			ask(room, third, true)
			shows(wall, Palette.FADE_SHADER, WallFade.DECK_OPACITY, "All three (%s)" % said)
			check(is_equal_approx(cut_at(wall), CUT) and wall.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "All three (%s): cut, without shadow" % said)
			ask(room, first, false)
			ask(room, second, false)
			check(wall.material_override != own and bare.material_override != plain, "Only %s left (%s), it still shows" % [third, said])
			ask(room, third, false)
			check(wall.material_override == own and bare.material_override == plain and wall.cast_shadow == casts, "None left (%s), the walls are as built" % said)
	room.free()

func alpha(piece: GeometryInstance3D) -> float:
	var worn := piece.material_override as BaseMaterial3D
	return worn.albedo_color.a if worn != null else -1.0

func a_hedge_follows_two_rooms() -> void:
	var own: ShaderMaterial = palette(0.35)
	var layer := Node3D.new()
	root.add_child(layer)
	var hedge := MeshInstance3D.new()
	hedge.mesh = BoxMesh.new()
	hedge.material_override = own
	layer.add_child(hedge)
	var near: MapRoomView = new_room()
	var far: MapRoomView = new_room()
	near.fade_with_side(0, hedge)
	far.fade_with_side(0, hedge)
	ask(near, "side", true)
	ask(far, "side", false)
	check(hedge.material_override != own, "One room asks and the other then does not: the hedge stays see-through")
	ask(near, "side", false)
	check(hedge.material_override == own, "No room asks: the hedge is solid")
	ask(far, "side", true)
	ask(near, "side", true)
	near.stand_solid()
	check(hedge.material_override != own, "One room put to rest, the other still asks")
	far.free()
	check(hedge.material_override == own, "The last room that asked is gone: the hedge is solid")
	ask(near, "side", true)
	check(hedge.material_override != own, "A rested room asks again when it is looked at")
	near.let_followers_go()
	check(hedge.material_override == own, "A retired room lets go of the hedge")
	near.free()
	layer.free()

func a_late_piece_and_then_rest() -> void:
	var own: ShaderMaterial = palette(0.45)
	var room: MapRoomView = new_room()
	var wall: MeshInstance3D = room.box(room.wall_groups[0], Vector3.ZERO, Vector3(1.0, 9.0, 1.0), own)
	ask(room, "side", true)
	check(wall.material_override != own, "The side is seen through")
	room.fade_with_side(0, room.box(room, Vector3.ZERO, Vector3.ONE, own))
	room.stand_solid()
	check(wall.material_override == own and not wall.has_meta(PieceSurfaces.SIDE), "Put to rest just after a late piece, the wall is solid")
	ask(room, "side", true)
	check(wall.material_override != own, "Looked at again, it is seen through again")
	room.free()

func a_wall_closed_for_art_takes_no_ghost() -> void:
	var kits: Array[String] = []
	for kit: String in WallKits.kits():
		if WallKits.windowed(kit):
			kits.append(kit)
	check(not kits.is_empty(), "Some wall kit has windows")
	if kits.is_empty():
		return
	var own: ShaderMaterial = palette(0.55)
	var room: MapRoomView = new_room()
	room.wall_kit = kits[0]
	var wall: MeshInstance3D = room.box(room.wall_groups[0], Vector3.ZERO, Vector3(1.0, 9.0, 1.0), own)
	WallPieceFacts.set_kind(wall, "wall")
	var window_piece: MeshInstance3D = room.box(room.wall_groups[0], Vector3.ZERO, Vector3(2.0, 9.0, 1.0), palette(0.75))
	WallPieceFacts.set_kind(window_piece, "wall_detail")
	ask(room, "side", true)
	ask(room, "cut", true)
	PropWallArt.close_windows(room, 0)
	check(window_piece.mesh == wall.mesh, "The window is closed with the plain wall")
	check(window_piece.material_override == wall.material_override and wall.material_override != own, "Closed while faded and cut, it shows as the wall beside it")
	ask(room, "side", false)
	ask(room, "cut", false)
	check(wall.material_override == own and window_piece.material_override == own, "Out of the way, both are solid")
	room.free()

func a_shadow_sheet_over_the_figure_stays_unseen() -> void:
	var own: StandardMaterial3D = MaterialLibrary.standard(Color.WHITE, 0.9)
	var above := Node3D.new()
	var sheet := MeshInstance3D.new()
	sheet.mesh = PlaneMesh.new()
	sheet.material_override = own
	DrawReach.shadow_only(sheet)
	above.add_child(sheet)
	for turn: int in 2:
		WallFade.fade_all(above, true)
		PieceSurfaces.claim(sheet, PieceSurfaces.CUT_AT, 50.0 if turn == 1 else null)
		check(is_zero_approx(alpha(sheet)) and sheet.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "A sheet that only shades the room over the figure is not seen, nor its shadow")
		PieceSurfaces.claim(sheet, PieceSurfaces.CUT_AT, null)
		WallFade.fade_all(above, false)
		check(sheet.material_override == own and sheet.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "Gone from over the figure, it shades again")
	above.free()

func a_mob_under_a_deck_keeps_its_look() -> void:
	var own: StandardMaterial3D = MaterialLibrary.standard(Color(0.6, 0.5, 0.4), 0.9)
	var deck := Node3D.new()
	var road := MeshInstance3D.new()
	road.mesh = BoxMesh.new()
	road.material_override = own
	deck.add_child(road)
	var mob := EntityView.new()
	deck.add_child(mob)
	var body := Node3D.new()
	mob.add_child(body)
	mob.model = body
	var skin := MeshInstance3D.new()
	skin.mesh = BoxMesh.new()
	skin.material_override = own
	body.add_child(skin)
	WallFade.fade_all(deck, true)
	check(road.material_override != own and skin.material_override == own, "The deck fades, the mob on it is left to its own veil")
	mob.fader.veil(true)
	check(skin.material_override != own, "The mob is veiled")
	WallFade.fade_all(deck, false)
	mob.fader.veil(false)
	check(road.material_override == own and skin.material_override == own, "Deck and veil gone, both are solid")
	deck.free()

func an_open_shell_is_not_drawn_again() -> void:
	var shell := Node3D.new()
	shell.set_meta("shell_box", AABB(Vector3.ZERO, Vector3.ONE))
	var wall := MeshInstance3D.new()
	wall.mesh = BoxMesh.new()
	wall.material_override = palette(0.45)
	shell.add_child(wall)
	WindowRoofs.open_shell(shell, true, 1.0)
	var drawn: PieceSurfaces.Held = PieceSurfaces.held_of(wall)
	WindowRoofs.open_shell(shell, true, 1.0)
	check(is_same(PieceSurfaces.held_of(wall), drawn), "Opened again at the same floor, a shell is not worked out anew")
	WindowRoofs.open_shell(shell, true, 6.0)
	check(not is_same(PieceSurfaces.held_of(wall), drawn), "At another floor it is")
	shell.free()

func a_tree_placed_by_hand_is_no_shell() -> void:
	for kind: String in [TreeWords.KIND, "tower"]:
		var view := MapRoomView.new()
		root.add_child(view)
		var props := Node3D.new()
		props.name = "Props"
		view.add_child(props)
		var holder := Node3D.new()
		holder.set_meta("kind", kind)
		holder.set_meta("exact", true)
		props.add_child(holder)
		var crown := MeshInstance3D.new()
		var mass := BoxMesh.new()
		mass.size = Vector3(20.0, 24.0, 18.0)
		crown.mesh = mass
		crown.position = Vector3(4.0, 12.0, 4.0)
		holder.add_child(crown)
		check(WindowRoofs.shells_of(view).is_empty() == (kind == TreeWords.KIND),
			"A tower round the room is opened as a shell, a tree whose crown spreads over it is not: %s" % kind)
		view.free()
