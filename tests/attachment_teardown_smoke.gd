# tier: fast
extends "res://tests/test_support.gd"

# A body goes away cleanly (the user's release play, 2026-10-01: "Attempt to disconnect a nonexistent
# connection from 'Skeleton3D...'. Signal: 'rest_updated'" at every body freed -- twice at the profile screen,
# the player's body and its ghost given their bodies, and twice at the renderer restart's quit).
#
#     ./run.sh --headless --script tests/attachment_teardown_smoke.gd
#
# Bodies are built as the game builds them -- a retargeted Meshy body, a Modular person and an orc, with a
# two-hander (its mount and its grip reach), a shield, a hat, a cloak and a light on their bones -- and taken
# away in each order the game uses: free() at once, queue_free() in the tree (the profile screen's preview, a
# room's occupants), the parent freed with the body in it (the preview's viewport, the tree at quit), taken out
# of the tree and then freed, taken out and put back, another body put on the same figure (rebody()), the
# weapons hung afresh, a rider and its mount.
# - The engine reports nothing: no connection it could not drop, no other error (a Logger counts them).
# - The order holds: by the time a body's RetargetModifier3D leaves the tree, the body's skeleton under it has
#   let go of the modifier's watch on its rests (RetargetedBody.release_rests()). The errors are the release
#   template's alone (the editor's build, which this test runs in, drops the connection itself), so this is the
#   check that fails here when the order is lost.
# - No node is left behind: the count of nodes and of orphans is back where it was.
#
# In a release build, where the errors themselves show: tools/export_bench.sh <dir outside the project> release,
# then from that folder, with DISPLAY and WAYLAND_DISPLAY unset and XDG_DATA_HOME a scratch folder,
# ./indemma_release.x86_64 --headless -- --script=res://tests/attachment_teardown_smoke.gd (2026-10-01: every
# scenario of every body failed before release_rests(), none after).

const BODIES: PackedStringArray = [
	"res://assets/creatures/meshy/players/Man_Scout_Male_Meshy.glb",
	"res://assets/creatures/quaternius/people/Medieval_Woman.gltf",
	"res://assets/creatures/meshy/Orc_Warrior_Meshy.glb",
]
const HORSE: String = "res://assets/creatures/quaternius/animals/Horse.gltf"

## Counts the engine's errors while the test runs, and keeps the first few.
class EngineErrors extends Logger:
	var count: int = 0
	var unbound: int = 0
	var first: PackedStringArray = []
	var lock := Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_ERROR:
			return
		lock.lock()
		count += 1
		if "nonexistent connection" in code or "nonexistent connection" in rationale:
			unbound += 1
		if first.size() < 6:
			first.append(rationale if not rationale.is_empty() else code)
		lock.unlock()

var errors := EngineErrors.new()
var failures: int = 0
## RetargetModifier3Ds seen leaving the tree, and how many still watched a child skeleton's rests then.
var leavings: int = 0
var watching: int = 0

func _initialize() -> void:
	OS.add_logger(errors)
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failures += 1
		printerr("FAILED: " + message)

## A figure as the game dresses one: a two-hander with its reach, a shield, and what BodyProps hangs.
func dressed(model: String, parent: Node) -> EntityView:
	var view := EntityView.new()
	parent.add_child(view)
	view.configure_creature({"model": model, "height": 1.7}, "")
	view.weapons.set_weapon("a great warsword", true)
	view.weapons.set_shield("a small shield")
	for kind: String in ["hat", "cloak", "light"]:
		view.attach_accessory(kind)
	watch(view)
	return view

## Has the figure's retarget looked at as it leaves the tree (on_leaving()).
func watch(view: EntityView) -> void:
	for node: Node in view.find_children("*", "RetargetModifier3D", true, false):
		if node.tree_exiting.get_connections().is_empty():
			node.tree_exiting.connect(on_leaving.bind(node))

## A node's `tree_exiting` comes before its own handling of leaving the tree, and after its children's.
func on_leaving(modifier: Node) -> void:
	leavings += 1
	for child: Node in modifier.get_children():
		if not child is Skeleton3D:
			continue
		for connection: Dictionary in child.get_signal_connection_list(&"rest_updated"):
			if (connection["callable"] as Callable).get_object() is RetargetModifier3D:
				watching += 1

## The hand props of `view` waiting on its skeleton to be drawn standing (BodyProps.HandSettle).
func settling(view: EntityView) -> int:
	return view.skeleton.skeleton_updated.get_connections().filter(func(connection: Dictionary) -> bool:
		return (connection["callable"] as Callable).get_object() is EntityView.BodyProps.HandSettle).size()

## The skeleton_updated connections of `view`'s skeleton that no node holds: nothing drops them when the figure goes.
func unowned(view: EntityView) -> Array[String]:
	var found: Array[String] = []
	for connection: Dictionary in view.skeleton.skeleton_updated.get_connections():
		var made: Callable = connection["callable"]
		if not made.get_object() is Node:
			found.append(str(made))
	return found

func frames(count: int) -> void:
	for _frame: int in range(count):
		await process_frame

## Runs `step` and says what the engine reported during it and the frames after.
func clean(what: String, step: Callable) -> void:
	var before: int = errors.count
	var unbound: int = errors.unbound
	var left: int = leavings
	var held: int = watching
	await step.call()
	await frames(3)
	check(watching == held, "%s: the body's skeleton let go of the retarget's watch before the retarget left the tree (%d of %d had not)"
		% [what, watching - held, leavings - left])
	check(errors.unbound == unbound, "%s: no connection the engine could not drop (%d reported)" % [what, errors.unbound - unbound])
	check(errors.count == before, "%s: no engine error (%d: %s)" % [what, errors.count - before, " | ".join(errors.first)])

func run() -> void:
	# Once through first: the library, the models and the meshes stay loaded, and are not what is counted.
	for model: String in BODIES:
		dressed(model, root).free()
	await frames(3)
	var nodes: float = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var orphans: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for model: String in BODIES:
		var label: String = model.get_file().get_basename()
		check(dressed(model, root).skeleton != null, "%s: a body with a skeleton" % label)
		await clean("%s built" % label, func() -> void:
			await frames(2))
		for child: Node in root.get_children():
			if child is EntityView:
				child.free()
		await clean("%s freed at once" % label, func() -> void:
			dressed(model, root).free())
		await clean("%s freed at the frame's end, as the preview frees it" % label, func() -> void:
			var view: EntityView = dressed(model, root)
			await frames(2)
			view.queue_free())
		await clean("%s freed with its parent, as a viewport or the tree at quit takes it" % label, func() -> void:
			var holder := Node3D.new()
			root.add_child(holder)
			dressed(model, holder)
			dressed(model, holder)
			await frames(2)
			holder.free())
		await clean("%s taken out of the tree, then freed" % label, func() -> void:
			var view: EntityView = dressed(model, root)
			await frames(2)
			root.remove_child(view)
			await frames(1)
			view.free())
		await clean("%s taken out of the tree and put back" % label, func() -> void:
			var view: EntityView = dressed(model, root)
			await frames(2)
			root.remove_child(view)
			root.add_child(view)
			await frames(2)
			view.queue_free())
		await clean("%s taken out of the tree before its hand prop settled, and put back" % label, func() -> void:
			var view: EntityView = dressed(model, root)
			var held: int = view.find_children("Worn_light", "", true, false).size()
			check(settling(view) == held, "%s: the light in its hand waits on its skeleton (%d of %d)" % [label, settling(view), held])
			check(unowned(view).is_empty(), "%s: every wait on the skeleton is a node's, gone with it (%s)" % [label, unowned(view)])
			root.remove_child(view)
			check(settling(view) == 0, "%s: a hand prop out of the tree holds no connection to its skeleton (%d)" % [label, settling(view)])
			root.add_child(view)
			check(settling(view) == held, "%s: put back, the hand prop waits again (%d of %d)" % [label, settling(view), held])
			view.queue_free())
		await clean("%s given another body twice (rebody())" % label, func() -> void:
			var view: EntityView = dressed(model, root)
			await frames(2)
			for other: String in [BODIES[0], model]:
				view.rebody({"model": other, "height": 1.7}, "")
				watch(view)
				await frames(2)
			view.queue_free())
		await clean("%s's weapons hung afresh" % label, func() -> void:
			var view: EntityView = dressed(model, root)
			await frames(2)
			for weapon: String in ["a halberd", "", "an engraved broadsword", "a great warsword"]:
				view.weapons.set_weapon(weapon, weapon != "an engraved broadsword")
				view.weapons.set_shield("" if weapon.is_empty() else "a small shield")
				await frames(1)
			view.free())
	if ResourceLoader.exists(HORSE):
		await clean("a rider and its mount, the mount first", func() -> void:
			var mount := EntityView.new()
			root.add_child(mount)
			mount.configure_creature({"model": HORSE, "height": 1.6}, "")
			var rider: EntityView = dressed(BODIES[0], root)
			rider.saddle.set_mounted(mount)
			await frames(3)
			mount.free()
			await frames(2)
			rider.queue_free())
	await frames(3)
	check(leavings >= BODIES.size() * 9, "the bodies' retargets were seen leaving the tree (%d)" % leavings)
	var nodes_after: float = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var orphans_after: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	check(nodes_after <= nodes, "no node is left behind (%d nodes before, %d after)" % [int(nodes), int(nodes_after)])
	check(orphans_after <= orphans, "no orphan is left behind (%d before, %d after)" % [int(orphans), int(orphans_after)])
	OS.remove_logger(errors)
	if failures > 0:
		printerr("attachment teardown smoke: %d checks failed" % failures)
		end_test(1)
		return
	print("attachment teardown smoke OK: bodies built, rebuilt and freed in every order with no engine error, %d retargets let go of in order and no node left (%d nodes, %d orphans)"
		% [leavings, int(nodes_after), int(orphans_after)])
	end_test(0)
