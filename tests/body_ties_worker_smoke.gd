# tier: fast
extends "res://tests/test_support.gd"

const DIRECT: String = "res://assets/creatures/meshy/players/Beorning_Warrior_Female_Meshy.glb"
const POOLED: Array[String] = [
	"res://assets/creatures/meshy/Orc_Warrior_Meshy.glb",
	"res://assets/creatures/meshy/players/Man_Scout_Male_Meshy.glb",
	"res://assets/creatures/meshy/players/Man_Warrior_Male_Meshy.glb",
]
const FRAMES_MOST: int = 900

var failed: bool = false

func run() -> void:
	for path: String in POOLED + [DIRECT]:
		if not ResourceLoader.exists(path):
			skip("the character packs are not installed (%s)" % path)
			end_test(0)
			return
	var holder := Node3D.new()
	root.add_child(holder)
	check_direct(holder)
	await check_pooled(holder)
	await check_closed(holder)
	await check_skin(holder)
	holder.queue_free()
	await process_frame
	end_test(1 if failed else 0)

func check_direct(holder: Node3D) -> void:
	var before: Dictionary = GpuReadback.count()
	var rig := RetargetedBody.new()
	holder.add_child(rig)
	check(rig.build(DIRECT), "a body is built directly")
	check(since(before, "main_ties") > 0, "a direct build ties its head on the main thread, and is counted")
	check(since(before, "main_reads") > 0, "and reads its model's vertices there, and is counted")
	rig.free()

func check_pooled(holder: Node3D) -> void:
	var pool: RigPool = pool_in(holder)
	var before: Dictionary = GpuReadback.count()
	for path: String in POOLED:
		pool.want(path)
	var frames: int = 0
	while pool.busy() and frames < FRAMES_MOST:
		pool.step(false)
		frames += 1
		await process_frame
	check(not pool.busy(), "the pool ends its work (%d frames)" % frames)
	check_eq(pool.built, POOLED.size(), "a body of every model is made")
	check_eq(since(before, "main_ties"), 0, "no head is tied on the main thread for a body made ready")
	check_eq(since(before, "main_reads"), 0, "and no model's vertices are read there")
	for asked: String in POOLED:
		var path: String = ModelTextures.resolve(asked)
		var body: RetargetedBody = pool.take(path) as RetargetedBody
		check(body != null, "the pool holds %s" % path.get_file())
		if body == null:
			continue
		check(RetargetedBody.has_contact(path), "%s: its skin is read for the floor" % path.get_file())
		check(tied_meshes(body) > 0, "%s: its head is tied" % path.get_file())
		body.free()
	pool.close()

func check_closed(holder: Node3D) -> void:
	var paths: PackedStringArray = CreatureCatalogue.find_models("res://assets/creatures/meshy")
	for path: String in paths:
		if path in POOLED:
			continue
		var pool: RigPool = pool_in(holder)
		pool.want(path)
		var steps: int = 0
		while not pool.tying() and pool.busy() and steps < FRAMES_MOST:
			pool.step(false)
			steps += 1
			await process_frame
		var running: bool = pool.tying()
		pool.close()
		if running:
			check(not pool.busy() and pool.held() == 0, "a pool closed while a head is being tied keeps nothing")
			return
	check(false, "a body was in the making when its pool closed")

func check_skin(holder: Node3D) -> void:
	var unread: Array[String] = []
	for found: String in CreatureCatalogue.find_models("res://assets/creatures/meshy/players"):
		if not found in POOLED and found != DIRECT and not RetargetedBody.has_contact(found):
			unread.append(found)
	check(unread.size() >= 2, "two models whose skin is not read yet")
	if unread.size() < 2:
		return
	var dropped := BodyMaking.new(unread[0], holder)
	check(await stepped(dropped, BodyMaking.State.SCAN) and dropped.working(), "a skin is read for the floor on a worker")
	dropped.drop()
	dropped = null
	Workers.end_all()
	check(not RetargetedBody.has_contact(unread[0]), "a reading let go keeps nothing")
	var first := BodyMaking.new(unread[1], holder)
	var second := BodyMaking.new(unread[1], holder)
	check(await stepped(second, BodyMaking.State.TIES), "two bodies of one model are in the making")
	check(await stepped(first, BodyMaking.State.DONE) and await stepped(second, BodyMaking.State.DONE), "and both are made")
	for making: BodyMaking in [first, second]:
		var body: RetargetedBody = making.take() as RetargetedBody
		check(body != null and not body.hip_motion.contact_bones.is_empty(), "each holds the skin's points for the floor")
		if body != null:
			body.free()

func stepped(making: BodyMaking, until: BodyMaking.State) -> bool:
	var frames: int = 0
	while making.state != until and not making.ended() and frames < FRAMES_MOST:
		making.step()
		frames += 1
		await process_frame
	return making.state == until

func pool_in(holder: Node3D) -> RigPool:
	var pool := RigPool.new()
	pool.holder = holder
	pool.spread = true
	return pool

static func since(before: Dictionary, key: String) -> int:
	return int(GpuReadback.count()[key]) - int(before[key])

static func tied_meshes(body: RetargetedBody) -> int:
	var found: int = 0
	for node: Node in body.target_skeleton.find_children("*", "MeshInstance3D", true, false):
		var ties: HeadTies = HeadTies.of(node as MeshInstance3D)
		found += int(ties != null and ties.head >= 0)
	return found
