# tier: fast
extends "res://tests/test_support.gd"


var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_masks()
	check_set_rock()
	print("render_layers_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

func check_masks() -> void:
	check(RenderLayers.ROCK_LAYER == 1 << 10 and RenderLayers.OUTSIDE_LAYER == 1 << 11
		and RenderLayers.EVERY_LAYER == (1 << 20) - 1 and RenderLayers.LAMP_GROUP == &"map_room_lamps",
		"RenderLayers keeps the values MapLighting had")
	check(RenderLayers.PAINTED_ROCK_LAYER & (RenderLayers.EVERY_LAYER | RenderLayers.UNDRAWN_LAYER) == 0,
		"the painted rock's layer is no layer a room, a piece of furniture or the sun's mask uses")

func check_set_rock() -> void:
	var root := Node3D.new()
	var shape := MeshInstance3D.new()
	root.add_child(shape)
	RenderLayers.set_rock(root, true)
	check(shape.layers == RenderLayers.ROCK_LAYER, "RenderLayers.set_rock() puts a shape on the rock's layer")
	RenderLayers.set_rock(root, false)
	check(shape.layers == 1, "and RenderLayers.set_rock() puts it back on the ordinary one")
	RenderLayers.set_rock(shape, true)
	check(shape.layers == RenderLayers.ROCK_LAYER, "and a shape given alone is moved itself")
	root.free()
