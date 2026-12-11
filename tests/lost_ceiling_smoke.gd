# tier: fast
extends "res://tests/test_support.gd"

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func lost_plan(sides: Array[String]) -> Dictionary:
	return {"skirts": [2.0, -1.0, 1.5, -1.0], "scale": 1.0, "kind": RoomCeiling.ROCK, "edge": 7.5, "rise": 0.0, "variant": 3, "turn": 0,
		"family": "natural", "hole": Rect2(), "room_hole": Rect2(), "large": false, "cap": INF, "sides": sides,
		"through": [false, false, false, false], "room_sides": sides.duplicate(), "axis": 0, "lift": 4.4, "tops": [7.5, 7.5, 7.5, 7.5],
		"unseen": true, "dark_aprons": [-1.0, -1.0, -1.0, -1.0], "hall": Rect2(), "hall_id": "", "painted": false}

func unlit(material: StandardMaterial3D, what: String) -> void:
	check(material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "%s takes no light" % what)
	check(material.disable_fog, "%s is out of the fog: the haze under rock is lighter than it" % what)

func no_lighter(colour: Color, than: Color) -> bool:
	return colour.r <= than.r + 0.0001 and colour.g <= than.g + 0.0001 and colour.b <= than.b + 0.0001

func stored(colour: Color) -> Color:
	return Color(floorf(colour.r * 255.0) / 255.0, floorf(colour.g * 255.0) / 255.0, floorf(colour.b * 255.0) / 255.0, colour.a)

func dark_enough(material: StandardMaterial3D, what: String) -> void:
	unlit(material, what)
	check(no_lighter(material.albedo_color, CaveLight.UNSEEN), "%s is no lighter than CaveLight.UNSEEN: %s" % [what, material.albedo_color])

func run() -> void:
	var lost: StandardMaterial3D = CaveLight.lost_ceiling()
	dark_enough(lost, "a ceiling lost in darkness")
	check(not lost.vertex_color_use_as_albedo, "a lost ceiling's mesh colours do not light it")
	dark_enough(CaveLight.lost_veil(), "the veil under a lost ceiling")
	var toned: StandardMaterial3D = CaveLight.lost_toned()
	unlit(toned, "a room's lost ceiling with its ribs")
	check(no_lighter(toned.albedo_color, Color.WHITE) and toned.vertex_color_use_as_albedo, "a room's lost ceiling takes its tones from its mesh alone")
	var walled: Array[String] = [RoomCeiling.WALL, RoomCeiling.WALL, RoomCeiling.WALL, RoomCeiling.WALL]
	var opened: Array[String] = [RoomCeiling.MOUTH, RoomCeiling.OPEN, RoomCeiling.WALL, RoomCeiling.MOUTH]
	for sides: Array[String] in [walled, opened] as Array[Array]:
		var plan: Dictionary = lost_plan(sides)
		check(RoomCeiling.material_for(null, plan) == toned, "a room's lost ceiling (%s) is drawn in the dark's toned material" % [sides])
		var mesh: ArrayMesh = RoomCeiling.mesh_for(plan)
		check(mesh != null and mesh.get_surface_count() > 0, "a room's lost ceiling (%s) has its sheet" % [sides])
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var tones: Dictionary = {}
		var lighter: Array[Color] = []
		for tone: Color in mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray:
			tones[tone] = true
			if not no_lighter(tone, stored(CaveLight.BACKDROP)) or not no_lighter(stored(CaveLight.UNSEEN), tone):
				lighter.append(tone)
		check(lighter.is_empty(), "a room's lost ceiling (%s) lies between CaveLight.UNSEEN and the haze as its 8-bit vertex colours store them: %s" % [sides, lighter.slice(0, 3)])
		check(tones.size() >= 4, "a room's lost ceiling (%s) reads as depth: faint ribs under its sheet (%d tones)" % [sides, tones.size()])
		var holed: Dictionary = plan.duplicate()
		holed["hole"] = Rect2(-1.0, -1.0, 2.0, 2.0)
		check(RoomCeiling.material_for(null, holed) == lost, "a lost ceiling with a way up through it (%s) is the plain dark" % [sides])
	var shell := CaveShellDraw.new()
	check(shell.dark_material() == lost, "the cave shell's dark sheet is the same dark as a room's lost ceiling")
	shell.free()
	check(PlaceEnvelope.canopy_material() == lost, "a vast place's canopy over its lost ceiling is the same dark")
	var faded: Color = CaveLight.lit(CaveLight.FADE, CaveLight.FILL_COLOR, CaveLight.FILL)
	check(faded.get_luminance() <= CaveLight.UNSEEN.get_luminance() + 0.0001,
		"what lit rock fades into under rock is no lighter under the fill than a lost ceiling: %.4f against %.4f" % [faded.get_luminance(), CaveLight.UNSEEN.get_luminance()])
	print("Lost ceiling smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
