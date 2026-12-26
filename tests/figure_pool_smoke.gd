# tier: fast
extends "res://tests/test_support.gd"

# The room's pool of built bodies (RigPool, TODO P.5; archive: perf/figures-2026-10-02.md (git tag docs-archive-2026-10-21)).
#
#     ./run.sh --headless --script tests/figure_pool_smoke.gd
#
# A made-up room (a RoomChars and a RoomOccupants in the tree, as tests/combat_smoke.gd's crowd checks build it),
# its figures given their models by a hook so that two kinds share one body:
# - A model new to the room is made ready over frames, not in the frame its figure comes: the figure waits
#   without a body while the pool reads the scene, builds the body and reads its skin a share at a time, then
#   takes that body. A second of the kind gets its body in the call.
# - A figure gone leaves its body in the pool, and the pool's body is as it was built: nothing the wearer hung on
#   it (the breathing, a two-hander with its grip's reach, a shield, a hat, a cloak, a light), every mesh shown
#   and in its own materials (no tint, no spirit's material, no overlay), the root where it was built, the players
#   stopped, the bones at rest, and no connection the wearer made (a light's handler waiting for the body to stand).
# - The next figure of that model takes it: no body is built (the pool's count), and dressed as another kind (a
#   tint, a girth, a hat) it is, node for node and material for material, what a figure built from nothing with the
#   same looks is.
# - A body swapped (rebody()) goes back too, and the caps hold: PER_MODEL of a model, TOTAL in all, the model least
#   lately used giving way.
# - With nothing waiting, a spare of each model in the room is built ahead.
# - The room freed, the pool is empty, no node is left, and the engine reported nothing (`rest_updated` among it).

const ORC: String = "res://assets/creatures/meshy/Orc_Warrior_Meshy.glb"
const HUNTER: String = "res://assets/creatures/meshy/Man_Ranger_Male_Meshy.glb"
const WOMAN: String = "res://assets/creatures/quaternius/people/Medieval_Woman.gltf"
## A four-legged body: the Quaternius husky (the pack's wolf is a clip source only since FEAT.399).
const WOLF: String = "res://assets/creatures/quaternius/animals/Husky.gltf"
const NORTH := Vector3(0.0, 0.0, -1.0)
## The looks the hook gives by a word of the name: a plain orc, and a "troll" on the orc's body, greyed, broader
## and hatted, as the catalogue's stand-ins are.
const LOOKS: Dictionary = {
	"orc": {"model": ORC, "height": 1.55},
	"troll": {"model": ORC, "height": 2.2, "body_tint": "#a4ab9c", "girth": 1.3, "accessories": ["hat"]},
	"hunter": {"model": HUNTER, "height": 1.7},
	"woman": {"model": WOMAN, "height": 1.6},
	"wolf": {"model": WOLF, "height": 0.9},
}

## Counts the engine's errors while the test runs, and keeps the first few.
class EngineErrors extends Logger:
	var count: int = 0
	var first: PackedStringArray = []
	var lock := Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_ERROR:
			return
		lock.lock()
		count += 1
		if first.size() < 6:
			first.append(rationale if not rationale.is_empty() else code)
		lock.unlock()

var errors := EngineErrors.new()
var failures: int = 0

func _initialize() -> void:
	OS.add_logger(errors)
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failures += 1
		printerr("FAILED: " + message)

func frames(count: int) -> void:
	for _frame: int in range(count):
		await process_frame

static func looks_of(mob: Dictionary, _identity: String) -> Dictionary:
	var name: String = str(mob.get("name", ""))
	for word: String in LOOKS:
		if word in name:
			return (LOOKS[word] as Dictionary).duplicate(true)
	return {}

func room() -> RoomOccupants:
	var chars := RoomChars.new()
	var occupants := RoomOccupants.new()
	occupants.appearance_hooks.append(looks_of)
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3(0.0, 0.0, 5.0), NORTH, true, Rect2(-8.0, -8.0, 16.0, 16.0), [], NORTH, false)
	return occupants

func close(occupants: RoomOccupants) -> void:
	var chars: RoomChars = occupants.chars
	occupants.queue_free()
	await frames(2)
	chars.free()

static func mob(id: int, name: String) -> Dictionary:
	return {"id": id, "name": name, "type": "npc", "position": "standing"}

## Waits until everyone has a body and the pool has nothing in the making; the frames it took.
func settled(occupants: RoomOccupants) -> int:
	var waited: int = 0
	while (not occupants._unbodied.is_empty() or occupants.rigs.busy()) and waited < 900:
		await process_frame
		waited += 1
	return waited

static func bodied(view: EntityView) -> bool:
	return view != null and view.model != null and view.plate.get_parent() == view

## What a figure looks like, node by node: each node under it by its class and its name (an unnamed one by its
## class alone), each mesh with whether it shows, its shadow, its override and overlay and its surfaces' colours,
## and where the body's root stands.
static func fingerprint(view: Node3D, body: Node3D) -> PackedStringArray:
	var found: PackedStringArray = []
	for node: Node in view.find_children("*", "", true, false):
		var name: String = str(node.name)
		var line: String = "%s %s" % [node.get_class(), "" if name.begins_with("@") or name.begins_with("_") else name]
		var mesh := node as MeshInstance3D
		if mesh != null:
			line += " shown=%s shadow=%d layers=%d" % [mesh.visible, mesh.cast_shadow, mesh.layers]
			line += " override=%s overlay=%s" % [material_of(mesh.material_override), material_of(mesh.material_overlay)]
			for surface: int in range(mesh.get_surface_override_material_count()):
				line += " s%d=%s" % [surface, material_of(mesh.get_surface_override_material(surface))]
		elif node is Node3D:
			line += " shown=%s" % (node as Node3D).visible
		found.append(line)
	found.append("root scale %.4v turn %.4v at %.4v" % [body.scale, body.rotation, body.position])
	return found

static func material_of(material: Material) -> String:
	if material == null:
		return "-"
	var plain := material as BaseMaterial3D
	return material.get_class() if plain == null else "%s:%s:%s" % [plain.albedo_color.to_html(), plain.emission_enabled,
		plain.transparency]

## The connections on a body's skeletons, players and root that go anywhere but to one of its own nodes.
static func foreign_connections(body: Node3D) -> int:
	var count: int = 0
	var nodes: Array[Node] = [body]
	nodes.append_array(body.find_children("*", "Skeleton3D", true, false))
	nodes.append_array(body.find_children("*", "AnimationPlayer", true, false))
	for node: Node in nodes:
		for entry: Dictionary in node.get_signal_list():
			for connection: Dictionary in node.get_signal_connection_list(entry["name"]):
				var target: Object = (connection["callable"] as Callable).get_object()
				if (connection["callable"] as Callable).is_custom() and target == null:
					count += 1
				elif target is Node and target != body and not body.is_ancestor_of(target as Node):
					count += 1
	return count

## What a body in the pool must be: as built.
func check_clean(body: Node3D, what: String) -> void:
	check(body.get_parent() == null and not body.is_inside_tree(), "%s: kept out of the tree" % what)
	var names: PackedStringArray = []
	for node: Node in body.find_children("*", "", true, false):
		var name: String = str(node.name)
		if name == "Life" or name.begins_with("Worn_") or name == "SaddleLock":
			names.append(name)
	check(names.is_empty(), "%s: nothing the wearer hung on it is left (%s)" % [what, ", ".join(names)])
	var dressed: PackedStringArray = []
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.material_override != null or mesh.material_overlay != null:
			dressed.append("%s override/overlay" % mesh.name)
		for surface: int in range(mesh.get_surface_override_material_count()):
			if mesh.get_surface_override_material(surface) != null:
				dressed.append("%s surface %d" % [mesh.name, surface])
	check(dressed.is_empty(), "%s: every mesh in its own materials (%s)" % [what, ", ".join(dressed)])
	check(body.scale.is_equal_approx(Vector3.ONE) and body.position.is_zero_approx() and body.rotation.is_zero_approx(),
		"%s: its root where it was built (scale %s, at %s, turned %s)" % [what, body.scale, body.position, body.rotation])
	var playing: int = 0
	for node: Node in body.find_children("*", "AnimationPlayer", true, false):
		if (node as AnimationPlayer).is_playing() or not is_equal_approx((node as AnimationPlayer).speed_scale, 1.0):
			playing += 1
	check(playing == 0, "%s: its players stopped at their own speed" % what)
	var posed: int = 0
	for node: Node in body.find_children("*", "Skeleton3D", true, false):
		var skeleton := node as Skeleton3D
		for bone: int in range(skeleton.get_bone_count()):
			if not skeleton.get_bone_pose(bone).is_equal_approx(skeleton.get_bone_rest(bone)):
				posed += 1
	check(posed == 0, "%s: every bone at rest (%d are not)" % [what, posed])
	check(foreign_connections(body) == 0, "%s: no connection of the wearer's is left (%d)" % [what, foreign_connections(body)])

func run() -> void:
	var figure := EntityView.new()
	root.add_child(figure)
	figure.stylised = true
	figure.marks.mark(Color.WHITE)
	var previous := figure.get_child(-1) as MeshInstance3D
	figure.rebody({}, "Fallback")
	figure.marks.set_ring_shown(false)
	check(previous != null and previous.get_parent() == null and previous.visible, "fallback leaves the old ring untouched")
	figure.stylised = true
	figure.marks.mark(Color.WHITE)
	var current_ring := figure.get_child(-1) as MeshInstance3D
	figure.marks.set_ring_shown(false)
	check(current_ring != null and not current_ring.visible and previous.visible, "only the replacement ring responds")
	figure.free()
	for path: String in [ORC, HUNTER, WOMAN, WOLF]:
		if not ResourceLoader.exists(path):
			skip("the character packs are not installed (%s)" % path)
			end_test(0)
			return
	# Once through first, outside any pool: the library and the weapons stay loaded, and are not what is counted.
	var first := EntityView.new()
	root.add_child(first)
	first.configure_creature({"model": HUNTER, "height": 1.7}, "")
	first.weapons.set_weapon("a great warsword", true)
	first.weapons.set_shield("a small shield")
	for kind: String in ["hat", "cloak", "light"]:
		first.attach_accessory(kind)
	await frames(2)
	first.free()
	await frames(2)
	var nodes: float = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var orphans: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)

	# -- A model new to the room is made ready over frames ---------------------------------------
	var occupants: RoomOccupants = room()
	var chars: RoomChars = occupants.chars
	var pool: RigPool = occupants.rigs
	# As the game has it (MapExplorer): off, a bare room builds every body in the call.
	check(not pool.spread, "a bare room builds its bodies in the call")
	pool.spread = true
	await frames(2)
	chars.apply_set([mob(10, "an orc")])
	var orc: EntityView = occupants.views.get(10)
	check(orc != null and not bodied(orc), "a figure of a model new to the room waits for its body")
	check(pool.built == 0, "nothing is built in the frame it comes (%d)" % pool.built)
	var waited: int = await settled(occupants)
	check(bodied(orc), "it has its body %d frames later" % waited)
	check(waited >= 3 and pool.steps >= 3, "the model was made ready over frames (%d frames, %d steps)" % [waited, pool.steps])
	check(pool.reused == 1, "it took the body the pool made ready (%d taken)" % pool.reused)
	check(RetargetedBody.has_contact(ORC), "the model's skin was read")
	check((orc.model as RetargetedBody).hip_motion.contact_bones.size() > 0, "the body made ready has what was read of its skin")
	check(pool.held(ORC) == 1, "with nothing waiting a spare of the room's model was built ahead (%d kept)" % pool.held(ORC))
	var built: int = pool.built
	chars.apply_add(mob(11, "an orc"))
	check(bodied(occupants.views.get(11)), "a second of the kind has its body in the call")
	check(pool.built == built and pool.reused == 2, "and it is the spare, not a new one (%d built, %d taken)" % [pool.built, pool.reused])
	await settled(occupants)

	# -- A figure gone leaves its body, as built ---------------------------------------------------
	# Everything a wearer does to a body: a two-hander with its reach, a shield, what is worn, a spirit's
	# material, an affect's overlay, a pose on the floor, a blow under way, a tint.
	orc.weapons.set_weapon("a great warsword", true)
	orc.weapons.set_shield("a small shield")
	for kind: String in ["hat", "cloak", "light"]:
		orc.attach_accessory(kind)
	orc.marks.set_affect("poison", true)
	orc.set_pose("sleeping")
	orc.actions.act("attack")
	await frames(4)
	orc.marks.set_spirit(true)
	var body: Node3D = orc.model
	built = pool.built
	var kept: int = pool.held(ORC)
	occupants.views.erase(10)
	orc.retire()
	check(pool.held(ORC) == kept + 1, "the figure gone, its body is in the pool (%d kept)" % pool.held(ORC))
	check_clean(body, "the body given back")
	await frames(2)
	check(not is_instance_valid(orc), "the figure itself is freed")

	# -- The next of its model takes it, and is dressed as another kind ---------------------------
	chars.apply_set([])
	await frames(2)
	var taken: int = pool.reused
	built = pool.built
	chars.apply_set([mob(20, "a troll")])
	var troll: EntityView = occupants.views.get(20)
	check(bodied(troll), "a figure of a kept model has its body in the call")
	check(pool.built == built and pool.reused == taken + 1, "no body was built for it (%d built, %d taken)" % [pool.built - built, pool.reused - taken])
	# The same looks on a body built from nothing, outside any pool.
	var looks: Dictionary = RoomOccupantsBodies.dressed(occupants, mob(20, "a troll"))
	var fresh := EntityView.new()
	root.add_child(fresh)
	fresh.configure_creature(looks, "A troll")
	occupants.catalogue.dress(fresh, looks)
	RoomOccupants.arm(fresh, mob(20, "a troll"))
	await frames(3)
	var worn: PackedStringArray = fingerprint(troll, troll.model)
	var wanted: PackedStringArray = fingerprint(fresh, fresh.model)
	var differing: PackedStringArray = []
	for index: int in range(maxi(worn.size(), wanted.size())):
		var a: String = worn[index] if index < worn.size() else "(nothing)"
		var b: String = wanted[index] if index < wanted.size() else "(nothing)"
		if a != b and differing.size() < 4:
			differing.append("%s / %s" % [a, b])
	check(differing.is_empty(), "the kept body dressed as a troll is what a new one is (%d nodes; %s)" % [worn.size(), " | ".join(differing)])
	check(worn.size() > 8, "and that is a whole figure (%d nodes)" % worn.size())
	check(troll.animator != null and troll.animator.is_playing() and troll.life != null, "it stands and breathes")
	var bent: int = 0
	await frames(3)
	for bone: int in range(troll.skeleton.get_bone_count()):
		if not troll.skeleton.get_bone_pose(bone).is_equal_approx(troll.skeleton.get_bone_rest(bone)):
			bent += 1
	check(bent > 5, "and its clips move it (%d bones off their rest)" % bent)
	check(troll.weapons.weapon_name.is_empty() and troll.skeleton.find_children("Worn_weapon*", "", true, false).is_empty(),
		"with nothing of the last wearer's in its hands")
	fresh.free()

	# -- A body swapped goes back too ---------------------------------------------------------------
	kept = pool.held(ORC)
	troll.rebody(RoomOccupantsBodies.dressed(occupants, mob(21, "a hunter")), "A hunter")
	check(pool.held(ORC) == kept + 1, "a body swapped for another goes back to the pool (%d kept)" % pool.held(ORC))
	check(bodied(troll) and str(troll.model.get_meta(RigPool.PRISTINE).path) == ModelTextures.resolve(HUNTER), "and the figure wears the new one")
	await frames(3)

	# -- The caps -----------------------------------------------------------------------------------
	chars.apply_set([])
	await settled(occupants)
	pool.spread = false
	var crowd: Array = []
	for index: int in range(RigPool.PER_MODEL + 3):
		crowd.append(mob(30 + index, "an orc"))
	chars.apply_set(crowd)
	await settled(occupants)
	chars.apply_set([])
	await frames(2)
	check(pool.held(ORC) == RigPool.PER_MODEL, "no more than %d bodies of a model are kept (%d)" % [RigPool.PER_MODEL, pool.held(ORC)])
	check(pool.dropped >= 3, "the rest were let go (%d)" % pool.dropped)
	pool.total = pool.held() + 1
	chars.apply_set([mob(50, "a wolf"), mob(51, "a woman"), mob(52, "a wolf")])
	await settled(occupants)
	chars.apply_set([])
	await frames(2)
	check(pool.held() == pool.total, "no more than the total are kept (%d of %d)" % [pool.held(), pool.total])
	check(pool.held(WOLF) + pool.held(WOMAN) >= 2, "the models just used are kept, those least lately used giving way (%d wolves, %d women, %d orcs, %d hunters)"
		% [pool.held(WOLF), pool.held(WOMAN), pool.held(ORC), pool.held(HUNTER)])
	for path: String in [WOLF, WOMAN]:
		var spare: Node3D = pool.take(path)
		if spare != null:
			check_clean(spare, "a kept %s" % path.get_file().get_basename())
			spare.free()

	# -- The room freed ------------------------------------------------------------------------------
	pool.spread = true
	chars.apply_set([mob(60, "an orc"), mob(61, "a hunter"), mob(62, "a wolf")])
	await settled(occupants)
	check(pool.held() > 0, "the pool holds bodies as the room goes (%d)" % pool.held())
	await close(occupants)
	await frames(3)
	check(pool.held() == 0, "the room freed, the pool is empty (%d)" % pool.held())
	pool = null
	var nodes_after: float = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var orphans_after: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	check(nodes_after <= nodes, "no node is left behind (%d nodes before, %d after)" % [int(nodes), int(nodes_after)])
	check(orphans_after <= orphans, "no orphan is left behind (%d before, %d after)" % [int(orphans), int(orphans_after)])
	check(errors.count == 0, "the engine reported nothing (%d: %s)" % [errors.count, " | ".join(errors.first)])
	OS.remove_logger(errors)
	if failures > 0:
		printerr("figure pool smoke: %d checks failed" % failures)
		end_test(1)
		return
	print("figure pool smoke OK: a new model made ready over frames, bodies kept as built and taken again, the caps held, the pool emptied with its room (%d nodes, %d orphans)"
		% [int(nodes_after), int(orphans_after)])
	end_test(0)
