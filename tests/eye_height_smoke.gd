# tier: fast
extends "res://tests/test_support.gd"

# The first-person eye sits in the figure's own head: low in a hobbit, high in a troll, at the
# old fixed height in a person of ordinary height, and it follows a figure given another body.
# Needs no map.
#
#   ./run.sh --headless --script tests/eye_height_smoke.gd

const HUNTER: String = "res://assets/creatures/meshy/players/Man_Scout_Male_Meshy.glb"
const ORC: String = "res://assets/creatures/meshy/Orc_Warrior_Meshy.glb"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## A figure drawn as `model` at `height`, standing where a room might put it.
func figure(model: String, height: float) -> EntityView:
	var view := EntityView.new()
	root.add_child(view)
	view.position = Vector3(3.0, 0.5, -2.0)
	view.configure_creature({"model": model, "height": height}, "")
	return view

## How tall the figure's body is drawn, measured from its meshes.
static func drawn_height(view: EntityView) -> float:
	var tallest: float = 0.0
	for child: Node in view.get_children():
		var body := child as Node3D
		if body == null or body == view.plate or body is MeshInstance3D:
			continue
		tallest = maxf(tallest, BodyModel.measure(body).size.y * body.scale.y)
	return tallest

func run() -> void:
	# The bodies figure_pool_smoke.gd took when the Standout 7 packs went (7931a76a1): the old paths,
	# MODEL_ROOT + "villager/Hunter.fbx" and "orc/Ironbound_Marauder.fbx", load nothing, and a capsule has no head.
	var hunter: String = HUNTER
	var person: EntityView = figure(hunter, EntityView.HEIGHT)
	var hobbit: EntityView = figure(hunter, 1.10)
	var troll: EntityView = figure(ORC, 2.30)
	await settle()
	check(is_equal_approx(FirstPersonView.eye_height(person), FirstPersonView.EYE),
		"a person of ordinary height looks out from the old eye height: %.3f" % FirstPersonView.eye_height(person))
	var low: float = FirstPersonView.eye_height(hobbit)
	var high: float = FirstPersonView.eye_height(troll)
	check(low < 1.1 and low > 0.9, "a hobbit's eye is low: %.3f" % low)
	check(high > 2.0 and high < 2.3, "a troll's eye is high: %.3f" % high)
	for pair: Array in [[hobbit, "the hobbit"], [troll, "the troll"], [person, "the person"]]:
		var view: EntityView = pair[0]
		var drawn: float = drawn_height(view)
		var eye: float = FirstPersonView.eye_height(view)
		check(drawn > 0.0 and eye < drawn and eye > drawn * 0.8, "%s's eye is in its head: eye %.2f of a body %.2f tall" % [pair[1], eye, drawn])
	var plain := Node3D.new()
	root.add_child(plain)
	check(is_equal_approx(FirstPersonView.eye_height(plain), FirstPersonView.EYE), "anything that keeps no height gets the old eye height")

	# The view itself, riding in the hobbit and then in the same figure rebodied as a troll.
	var view := FirstPersonView.new()
	root.add_child(view)
	await settle(1)
	view.enable(hobbit, 0.0)
	check(view.global_position.distance_to(hobbit.global_position + Vector3.UP * low) < 0.001,
		"enabled in a hobbit, the camera is at the hobbit's eye: %s" % view.global_position)
	hobbit.rebody({"model": ORC, "height": 2.30}, "")
	for frame: int in range(60):
		await process_frame
	check(absf(view.global_position.y - (hobbit.global_position.y + high)) < 0.02,
		"rebodied as a troll, the eye rises to the troll's: %.3f" % view.global_position.y)
	view.disable()

	for node: Node in [person, hobbit, troll, plain, view]:
		node.queue_free()
	await settle()
	if failed:
		end_test(1)
		return
	print("eye height smoke OK: the first-person eye follows the figure's height")
	end_test(0)
