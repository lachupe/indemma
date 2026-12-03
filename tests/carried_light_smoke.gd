# tier: fast
extends "res://tests/test_support.gd"

# The figure's carried light (FIX.844; the user, 2026-12-03: "So nit render the lantern on a figure in real game, may be
# unless char is holding a lantern for real. Other light sources are magic staff, red ruby (on belt for example)").
# Rules any equipment satisfies (CarriedLight.of(), EntityView.set_carried_light()):
# - nothing used as light, held as a light or worn on the belt as one: no light drawn (a dagger held, a pouch on the belt);
# - MUME's light slot draws what the item is: a lantern, a torch, a staff whose head glows, a gem glowing in its colour;
# - a light on the belt hangs at the hips, one in the hand in the hand;
# - one carried light at a time: a new listing replaces it, an empty one takes it away, and a new body keeps it.
#
#   ./run.sh --headless --script tests/carried_light_smoke.gd

const CarriedLight = preload("res://src/runtime/bodies/carried_light.gd")
const BODY: String = "res://assets/creatures/meshy/players/Man_Scout_Male_Meshy.glb"

func _initialize() -> void: call_deferred("run")

func carried(view: EntityView) -> Array[Node]:
	return view.find_children(EntityView.BodyProps.CARRIED_MOUNT, "", true, false)

func run() -> void:
	var sorter := ItemClassifier.new()
	check(CarriedLight.of([], sorter).is_empty(), "no equipment: no light")
	check(CarriedLight.of([{"name": "a long dagger", "slot": "held"}, {"name": "a leather pouch", "slot": "belt"}], sorter).is_empty(),
			"a dagger held and a pouch on the belt: no light")
	var lantern: Dictionary = CarriedLight.of([{"name": "a brass lantern", "slot": "light"}], sorter)
	check(lantern.get("kind") == "light" and lantern["params"]["style"] == "lantern", "used as light, a lantern: a lantern (%s)" % lantern)
	var torch: Dictionary = CarriedLight.of([{"name": "a wooden torch", "slot": "held"}], sorter)
	check(torch.get("kind") == "light" and torch["params"]["style"] == "torch", "a torch held: a torch (%s)" % torch)
	var staff: Dictionary = CarriedLight.of([{"name": "a gnarled magic staff", "slot": "light"}], sorter)
	check(staff.get("kind") == "staff" and staff["params"].get("glow") is Color, "used as light, a staff: its head glows (%s)" % staff)
	var ruby: Dictionary = CarriedLight.of([{"name": "a red ruby", "slot": "light"}], sorter)
	var red: Color = ruby["params"].get("tint", Color.WHITE)
	check(ruby["params"]["style"] == "gem" and red.r > 0.8 and red.g < 0.4, "used as light, a red ruby: a red gem (%s)" % ruby)
	var belt: Dictionary = CarriedLight.of([{"name": "a brass lantern", "slot": "belt"}], sorter)
	check(belt["params"].get("at") == "belt", "a lantern on the belt hangs at the belt (%s)" % belt)
	var view := EntityView.new()
	root.add_child(view)
	view.configure_creature({"model": BODY, "height": 1.8}, "")
	view.set_carried_light(CarriedLight.TRIAL)
	check(carried(view).size() == 1, "the trial's lantern stands before any listing")
	view.set_carried_light(ruby)
	check(carried(view).size() == 1, "a listing replaces it: one carried light")
	view.rebody({"model": BODY, "height": 1.8}, "")
	check(carried(view).size() == 1, "a new body keeps the carried light")
	view.set_carried_light(CarriedLight.of([{"name": "a long dagger", "slot": "held"}], sorter))
	check(carried(view).is_empty() or carried(view).all(func(n: Node) -> bool: return n.is_queued_for_deletion()),
			"a listing with no light: none drawn")
	view.free()
	end_test(0)
