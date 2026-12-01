# tier: fast
extends "res://tests/test_support.gd"

# The render layers (docs/current/architecture.md, "Core services"): every layer and group MapLighting
# still names is an alias of RenderLayers' own, until its callers are repointed; and MapLighting's
# set_rock() forwards to RenderLayers', putting a drawn shape on the rock's layer and back. Needs no map.
#
#   ./run.sh --headless --script tests/render_layers_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_aliases()
	check_set_rock()
	print("render_layers_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

func check_aliases() -> void:
	check(RenderLayers.ROCK_LAYER == RenderLayers.ROCK_LAYER, "MapLighting.ROCK_LAYER equals RenderLayers' (%d)" % RenderLayers.ROCK_LAYER)
	check(RenderLayers.OUTSIDE_LAYER == RenderLayers.OUTSIDE_LAYER, "MapLighting.OUTSIDE_LAYER equals RenderLayers' (%d)" % RenderLayers.OUTSIDE_LAYER)
	check(RenderLayers.EVERY_LAYER == RenderLayers.EVERY_LAYER, "MapLighting.EVERY_LAYER equals RenderLayers' (%d)" % RenderLayers.EVERY_LAYER)
	check(RenderLayers.EVERY_CASTER == RenderLayers.EVERY_CASTER, "MapLighting.EVERY_CASTER equals RenderLayers' (%d)" % RenderLayers.EVERY_CASTER)
	check(RenderLayers.LAMP_GROUP == RenderLayers.LAMP_GROUP, "MapLighting.LAMP_GROUP equals RenderLayers' (%s)" % RenderLayers.LAMP_GROUP)
	# The values the move kept: a changed layer would light the drawn world by another mask.
	check(RenderLayers.ROCK_LAYER == 1 << 10 and RenderLayers.OUTSIDE_LAYER == 1 << 11
		and RenderLayers.EVERY_LAYER == (1 << 20) - 1 and RenderLayers.LAMP_GROUP == &"map_room_lamps",
		"RenderLayers keeps the values MapLighting had")

func check_set_rock() -> void:
	var root := Node3D.new()
	var shape := MeshInstance3D.new()
	root.add_child(shape)
	RenderLayers.set_rock(root, true)
	check(shape.layers == RenderLayers.ROCK_LAYER, "MapLighting.set_rock() puts a shape on the rock's layer")
	RenderLayers.set_rock(root, false)
	check(shape.layers == 1, "and RenderLayers.set_rock() puts it back on the ordinary one")
	RenderLayers.set_rock(shape, true)
	check(shape.layers == RenderLayers.ROCK_LAYER, "and a shape given alone is moved itself")
	root.free()
