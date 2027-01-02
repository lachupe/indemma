# tier: fast
extends "res://tests/test_support.gd"

# A room's plan as jobs (ARCH.15, FEAT.132: PlanJob -- BorderSite, FloorJob, SkirtJob): a rule contract, no map.
#
#   ./run.sh --headless --script tests/plan_job_smoke.gd
#
#   - ONE: RoomPlans alone decides now or later and alone holds its lane: no builder in src/ reads `plans.deferring` or locks the
#     lane (map_terrain.gd's floor, bake-hashed, still asks deferring before it hands its FloorJob over: ratchet 1);
#   - KINDS: each kind is a PlanJob, laid floor, borders, skirt; a skirt is the main thread's, never the worker's;
#   - RESET: a job reset for the main thread has the same inputs and nothing computed.

var failed: bool = false

## Files that may still ask a room's plans whether they defer: the floor's, bake-hashed (bake/shared/manifest.py).
const DEFERRING_LEFT: Array[String] = ["res://src/runtime/rooms/map_terrain.gd"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	one()
	kinds()
	reset()
	end_test(1 if failed else 0)

## Every .gd under `dir`.
func scripts(dir: String, into: Array[String]) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		scripts(dir.path_join(sub), into)
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			into.append(dir.path_join(file))

func one() -> void:
	var files: Array[String] = []
	scripts("res://src", files)
	var deferring: Array[String] = []
	var lanes: Array[String] = []
	for path: String in files:
		if path.ends_with("/room_plans.gd"):
			continue
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			if ".deferring" in line and not path in DEFERRING_LEFT:
				deferring.append(path)
			if "plans.lane" in line or "plan_lane" in line:
				lanes.append(path)
	check(deferring.is_empty(), "ONE: only RoomPlans decides now or later (plans.deferring read in %s)" % [deferring])
	check(lanes.is_empty(), "ONE: only RoomPlans holds its lane (%s)" % [lanes])

func kinds() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var border := BorderSite.new()
	var floor := FloorJob.new([PackedFloat32Array(), [], 0.0, PackedFloat32Array(), PackedFloat32Array(), []])
	var skirt := SkirtJob.new(holder, {})
	var jobs: Array[PlanJob] = [floor, border, skirt]
	var orders: Array[int] = [0, 2, 3]
	for index: int in range(jobs.size()):
		check(jobs[index].lay_order() == orders[index], "KINDS: %s laid %d-th" % [jobs[index].get_script().get_global_name(), orders[index]])
	check(border.on_worker() and floor.on_worker() and not skirt.on_worker(),
		"KINDS: borders and the floor go to the worker, the skirt never")
	check(not skirt.laned() and border.laned() and floor.laned(), "KINDS: the skirt runs without the lane, the rest with it")
	var deck := DeckJob.new()
	check(deck.on_worker() and not deck.laned() and deck.deferrable(null), "KINDS: a bridge's carved deck goes to the worker, without the lane")
	check(deck.apart() and not border.apart() and not floor.apart() and not skirt.apart(), "KINDS: only the deck is kept off the main thread even for a room finished at once")
	border.kind = "built"
	border.threaded = true
	check(not border.deferrable(null), "KINDS: a built border is planned at once")
	border.kind = "natural"
	check(border.deferrable(null), "KINDS: a natural border on the frozen land may wait for the worker")
	check(floor.mesh != null and floor.mesh.has_meta(RoomRelief.FLOOR_INPUTS) and floor.mesh.get_surface_count() == 0,
		"KINDS: a deferred floor's mesh keeps its inputs and has no surface yet")
	holder.queue_free()

func reset() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var border := BorderSite.new()
	border.kind = "natural"
	border.holder = holder
	border.at = 3
	border.planned = true
	border.out = [1]
	var fresh: BorderSite = border.reset({}) as BorderSite
	check(fresh != border and fresh.kind == "natural" and fresh.holder == holder and fresh.at == 3 and not fresh.planned and fresh.out.is_empty(),
		"RESET: a border reset has the same inputs and where it lays, nothing planned")
	var deck := DeckJob.new()
	deck.width = 2.0
	deck.key = [2.0]
	deck.made = [ArrayMesh.new()]
	var again: DeckJob = deck.reset({}) as DeckJob
	check(deck.usable() and again != deck and again.width == 2.0 and again.key == deck.key and not again.usable(),
		"RESET: a deck reset has the same inputs and nothing carved")
	holder.queue_free()
