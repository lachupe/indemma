extends SceneTree

# The bands' bodies of many rooms, collected and run again on their own (the native-bands experiment, 2026-10-09):
# GDScript's RoomBands.band_body() against the C++ one (native/band_body/, NativeBands, BandBodies), on 1 to 3 worker
# threads. Headless, nothing drawn, nothing in src/ changed by it:
#
#   ./run.sh --headless --script tools/band_body_probe.gd -- --map=$(tools/store_paths.py map) --mode=MODE [--rooms=N]
#       [--from=K] [--rounds=3] [--workers=3] [--configs=gd1,cpp1,cpp2,cpp3] [--gd-threaded]
#
# Modes:
# - compare: every room's bands (--rooms=N of the map's drawn rooms in id order, an even stride; 0 for all), each body
#   by GDScript (on the main thread, filling the kit's table as the game does) and by C++ on the same ctx, frozen; the
#   pieces compared (piece, role, mesh, material token, the transform within 1e-4 and bit for bit, shadow) and the depth.
#   Prints the first differences. Exit 1 on any.
# - throughput: band bodies a second over the set, in rounds that alternate between the configurations (--configs:
#   gd1 GDScript on one worker with the lane, as today; gd3 GDScript on three without it, only with --gd-threaded;
#   cpp1, cpp2, cpp3 C++ on 1 to 3), --rounds each; medians and spread.
# - stress: the set's bodies --rounds times on --workers threads, C++, then (with --gd-threaded) GDScript without the
#   lane; every round's output compared with the main thread's. With --cold (as the game would meet it) the collecting
#   runs GDScript's body on the main thread for one band of each kind (kind and style) only, after RoomPlans.warm(); the
#   kit's table is filled from what the C++ bodies say they lack (BandKit.kit_fill()), and the reference is the C++ body
#   on the main thread (compare shows it equal to GDScript's). A crash ends the process: the last BANDS line says how far
#   it came.
# - fill: no collecting; the window relocated to the field (5170) and to the Old Forest (3162) from Bree, and the time
#   until it has built all its rooms and laid all their plans. The configuration is the game's own switches:
#   INDEMMA_NATIVE_BANDS, INDEMMA_PLAN_WORKERS (`--unlaned` for GDScript without the lane). --rounds relocations each.
# Prints `BANDS` lines.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var app: Node3D
## The rooms' bands: each {"room", "bands": [ctx...]}, a ctx frozen with the kit's table filled, and "reference" its
## out as GDScript's body made it on the main thread.
var rooms: Array[Dictionary] = []
var band_count: int = 0
var kit: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

func out(text: String) -> void:
	print("BANDS " + text)

func run() -> void:
	create_timer(5400.0).timeout.connect(func() -> void:
		out("OUT OF TIME")
		quit(2))
	var mode: String = HeadlessWorld.argument("mode", "compare")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	if mode == "fill":
		app.initial_reference = "local:117089"
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	for i: int in range(10):
		await process_frame
	var window: MapWindow = app.window
	if mode == "fill":
		await fill(window)
		quit(0)
		return
	window.set_process(false)
	window.plans.queue.drain()
	await collect(window)
	var code: int = 0
	match mode:
		"compare":
			code = compare()
		"throughput":
			throughput()
		"stress":
			code = stress()
	quit(code)

## Builds the rooms in steps and keeps copies of their bands' contexts, each made once by GDScript's body on the main
## thread (filling the kit's table) and kept as the reference.
func collect(window: MapWindow) -> void:
	var plans: RoomPlans = window.plans
	# Nothing goes to the pool: the contexts are this probe's.
	plans.held_back = true
	var layout: MapLayout = app.catalogue.layout
	var ids: Array = []
	for id: String in app.catalogue.rooms:
		if app.catalogue.drawn(id):
			ids.append(id)
	ids.sort()
	var want: int = int(HeadlessWorld.argument("rooms", "1000"))
	var stride: int = 1 if want <= 0 else maxi(1, ids.size() / want)
	var picked: Array = []
	for index: int in range(int(HeadlessWorld.argument("from", "0")), ids.size(), stride):
		picked.append(ids[index])
		if want > 0 and picked.size() >= want:
			break
	var began: int = Time.get_ticks_msec()
	RoomPlans.warm()
	var cold: bool = HeadlessWorld.flag("cold")
	var kinds_warm: Dictionary = {}
	var ways_cache: Dictionary = {}
	var gd_usec: int = 0
	var gd_styled_usec: int = 0
	for index: int in range(picked.size()):
		var id: String = picked[index]
		var view: MapRoomView = window.make_room(id, ways_cache, layout.frame_of(id), false, false, true)
		if view == null:
			continue
		var entry: Dictionary = plans.waiting.get(view.get_instance_id(), {})
		var bands: Array[Dictionary] = []
		for job: PlanJob in entry.get("jobs", []):
			if not job is BandSite:
				continue
			var ctx: Dictionary = (job as BandSite).ctx
			ctx.erase("kit")
			var copy: Dictionary = ctx.duplicate(true)
			copy["kit"] = kit
			copy["frozen"] = false
			# SideKindBands.cliff() writes "" over a cliff it falls back from: every run starts from the style given.
			copy["style_given"] = copy.get("style", "")
			fresh(copy)
			var kind_key: String = "%s/%s" % [copy["kind"], copy["style_given"]]
			if cold and kinds_warm.has(kind_key):
				copy["frozen"] = true
				bands.append(copy)
				continue
			kinds_warm[kind_key] = true
			var t0: int = Time.get_ticks_usec()
			RoomBands.band_body(copy)
			gd_usec += Time.get_ticks_usec() - t0
			if not str(copy.get("style", "")).is_empty():
				gd_styled_usec += Time.get_ticks_usec() - t0
			copy["reference"] = copy["out"]
			copy["style_made"] = copy.get("style", "")
			copy["frozen"] = true
			bands.append(copy)
		if not bands.is_empty():
			rooms.append({"room": id, "bands": bands})
			band_count += bands.size()
		plans.forget(view)
		window.remove_child(view)
		view.free()
		if index % 200 == 199:
			ways_cache.clear()
			out("collecting: %d of %d rooms, %d bands, %.0f s" % [index + 1, picked.size(), band_count,
				(Time.get_ticks_msec() - began) / 1000.0])
			await process_frame
	plans.held_back = false
	plans._urgent.clear()
	plans._queued.clear()
	if cold:
		cold_reference()
	var styled: int = 0
	for room: Dictionary in rooms:
		for ctx: Dictionary in room["bands"]:
			if not str(ctx.get("style", "")).is_empty():
				styled += 1
	out("collected %d bands (%d of a finer kind) of %d rooms (%d with bands) in %.1f s; GDScript bodies on the main thread %.1f ms a band, %.1f ms a band of a finer kind (%.0f%% of the time)"
		% [band_count, styled, picked.size(), rooms.size(), (Time.get_ticks_msec() - began) / 1000.0,
		gd_usec / 1000.0 / maxi(1, band_count), gd_styled_usec / 1000.0 / maxi(1, styled), 100.0 * gd_styled_usec / maxi(1, gd_usec)])

## The kit's table filled from what the C++ bodies lack (BandKit.kit_fill(), main thread, nothing of the bands'
## GDScript run), then the C++ body on the main thread as every band's reference.
func cold_reference() -> void:
	var native: Object = BandBodies.native()
	if native == null:
		out("cold: no native library")
		return
	for attempt: int in range(6):
		var lacking: Dictionary = {}
		for room: Dictionary in rooms:
			for ctx: Dictionary in room["bands"]:
				fresh(ctx)
				ctx["style"] = ctx["style_given"]
				native.call(&"body", ctx)
				lacking.merge((ctx["out"] as Dictionary).get("missing", {}))
		out("cold: kit's table %d entries, %d lacking" % [kit.size(), lacking.size()])
		if lacking.is_empty():
			break
		BandKit.kit_fill(kit, lacking)
	for room: Dictionary in rooms:
		for ctx: Dictionary in room["bands"]:
			ctx["reference"] = ctx["out"]
			ctx["style_made"] = ctx["style"]

static func fresh(ctx: Dictionary) -> void:
	var adds: Array = []
	ctx["out"] = {"adds": adds, "depth": 0.0, "missed": false}

## Every ctx's out fresh and its style as given, before a round.
func reset_all() -> void:
	for room: Dictionary in rooms:
		for ctx: Dictionary in room["bands"]:
			fresh(ctx)
			ctx["style"] = ctx["style_given"]

## The differences between two outs of one band, as lines; none where they are alike. `exact` counts the transforms
## alike bit for bit, [alike, all].
static func differences(a: Dictionary, b: Dictionary, exact: Array[int]) -> PackedStringArray:
	var lines: PackedStringArray = []
	var adds_a: Array = a["adds"]
	var adds_b: Array = b["adds"]
	if absf(float(a["depth"]) - float(b["depth"])) > 1e-4:
		lines.append("depth %.6f vs %.6f" % [float(a["depth"]), float(b["depth"])])
	if bool(a["missed"]) != bool(b["missed"]):
		lines.append("missed %s vs %s" % [a["missed"], b["missed"]])
	if adds_a.size() != adds_b.size():
		lines.append("%d pieces vs %d" % [adds_a.size(), adds_b.size()])
	for k: int in range(mini(adds_a.size(), adds_b.size())):
		var x: Array = adds_a[k]
		var y: Array = adds_b[k]
		var what: PackedStringArray = []
		if str(x[0]) != str(y[0]) or str(x[1]) != str(y[1]):
			what.append("%s/%s vs %s/%s" % [x[0], x[1], y[0], y[1]])
		if x[2] != y[2]:
			what.append("mesh")
		if x[3] != y[3]:
			what.append("token %s vs %s" % [x[3], y[3]])
		if bool(x[5]) != bool(y[5]):
			what.append("shadow")
		var t: Transform3D = x[4]
		var u: Transform3D = y[4]
		exact[1] += 1
		if t == u:
			exact[0] += 1
		else:
			var most: float = 0.0
			for c: int in range(3):
				most = maxf(most, (t.basis[c] - u.basis[c]).abs()[(t.basis[c] - u.basis[c]).abs().max_axis_index()])
			most = maxf(most, (t.origin - u.origin).abs()[(t.origin - u.origin).abs().max_axis_index()])
			if most > 1e-4:
				what.append("transform off by %.6f" % most)
		if not what.is_empty():
			lines.append("piece %d (%s %s): %s" % [k, x[0], x[1], ", ".join(what)])
		if lines.size() > 6:
			break
	var strips_a: Array = a.get("strips", [])
	var strips_b: Array = b.get("strips", [])
	if strips_a.size() != strips_b.size():
		lines.append("%d strips vs %d" % [strips_a.size(), strips_b.size()])
	else:
		for k: int in range(strips_a.size()):
			var x: Dictionary = strips_a[k]
			var y: Dictionary = strips_b[k]
			var pa: PackedVector3Array = x["points"]
			var pb: PackedVector3Array = y["points"]
			var off: float = 0.0 if pa.size() == pb.size() else INF
			for i: int in range(mini(pa.size(), pb.size())):
				off = maxf(off, pa[i].distance_to(pb[i]))
			var ra: Array = x["ridge"]
			var rb: Array = y["ridge"]
			if ra.size() != rb.size():
				off = INF
			else:
				for i: int in range(ra.size()):
					off = maxf(off, (ra[i] as Transform3D).origin.distance_to((rb[i] as Transform3D).origin))
			if off > 1e-4 or x["indices"] != y["indices"] or x["colours"] != y["colours"] or x["material"] != y["material"] \
					or x["role"] != y["role"] or x["key"] != y["key"]:
				lines.append("strip %d differs (points off by %.6f)" % [k, off])
	return lines

func compare() -> int:
	var native: Object = BandBodies.native()
	if native == null:
		out("compare: no native library")
		return 1
	var same: int = 0
	var differing: int = 0
	var skipped: int = 0
	var missed: int = 0
	var exact: Array[int] = [0, 0]
	var shown: int = 0
	var gd_ms: float = 0.0
	var native_usec: int = 0
	for room: Dictionary in rooms:
		for ctx: Dictionary in room["bands"]:
			if not bool(native.call(&"supports", ctx)):
				skipped += 1
				continue
			var mine: Dictionary = ctx.duplicate(false)
			mine["style"] = ctx["style_given"]
			fresh(mine)
			var t0: int = Time.get_ticks_usec()
			native.call(&"body", mine)
			native_usec += Time.get_ticks_usec() - t0
			if bool((mine["out"] as Dictionary)["missed"]):
				missed += 1
			var lines: PackedStringArray = differences(ctx["reference"], mine["out"], exact)
			if str(mine["style"]) != str(ctx["style_made"]):
				lines.append("style '%s' vs '%s' after the body" % [ctx["style_made"], mine["style"]])
			if lines.is_empty():
				same += 1
				continue
			differing += 1
			if shown < 12:
				shown += 1
				out("DIFF room %s key %s kind %s style '%s': %s" % [room["room"], ctx["key"], ctx["kind"], ctx.get("style", ""),
					" | ".join(lines)])
	var styles: Dictionary = {}
	for room: Dictionary in rooms:
		for ctx: Dictionary in room["bands"]:
			var style: String = str(ctx["style_given"])
			styles[style] = int(styles.get(style, 0)) + 1
	out("compare: styles %s" % styles)
	out("compare: %d bands alike, %d differ, %d left to GDScript, %d missed the kit; transforms bit for bit %d of %d; C++ %.2f ms a band"
		% [same, differing, skipped, missed, exact[0], exact[1], native_usec / 1000.0 / maxi(1, same + differing)])
	return 0 if differing == 0 and missed == 0 else 1

## The rooms in batches of RoomPlans.BATCH_MOST, as RoomPlans hands them to the pool: each a list of rooms, each its jobs (BandSite).
func batches() -> Array:
	var result: Array = []
	var batch: Array = []
	for room: Dictionary in rooms:
		var jobs: Array[PlanJob] = []
		for ctx: Dictionary in room["bands"]:
			var site := BandSite.new()
			site.ctx = ctx
			jobs.append(site)
		batch.append(jobs)
		if batch.size() >= RoomPlans.BATCH_MOST:
			result.append(batch)
			batch = []
	if not batch.is_empty():
		result.append(batch)
	return result

## On a worker: every `workers`-th batch from `index`, through RoomPlans.work() as the game runs it.
static func share(index: int, all: Array, workers: int, lane: Mutex, native: Object, has_native: bool, laned: bool) -> void:
	var k: int = index
	while k < all.size():
		RoomPlans.work(lane, all[k], native, has_native, laned)
		k += workers

## One round of every band's body on `workers` threads: C++ (`native`) or GDScript, with the lane or without. Seconds.
func round_of(workers: int, native: Object, laned: bool) -> float:
	reset_all()
	var all: Array = batches()
	var lane := Mutex.new()
	var t0: int = Time.get_ticks_usec()
	var group: int = WorkerThreadPool.add_group_task(share.bind(all, workers, lane, native, native != null, laned), workers, workers,
		true, "band_body_probe")
	WorkerThreadPool.wait_for_group_task_completion(group)
	return (Time.get_ticks_usec() - t0) / 1000000.0

## How many bands' outs differ from the reference after a round.
func mismatches() -> int:
	var bad: int = 0
	var exact: Array[int] = [0, 0]
	for room: Dictionary in rooms:
		for ctx: Dictionary in room["bands"]:
			if not differences(ctx["reference"], ctx["out"], exact).is_empty() or str(ctx["style"]) != str(ctx["style_made"]):
				bad += 1
	return bad

func config_of(name: String, native: Object) -> Dictionary:
	match name:
		"gd1":
			return {"workers": 1, "native": null, "laned": true}
		"gd3":
			return {"workers": 3, "native": null, "laned": false}
		"cpp1":
			return {"workers": 1, "native": native, "laned": true}
		"cpp2":
			return {"workers": 2, "native": native, "laned": true}
		"cpp3":
			return {"workers": 3, "native": native, "laned": true}
	return {}

func throughput() -> void:
	var native: Object = BandBodies.native()
	var names: PackedStringArray = HeadlessWorld.argument("configs", "gd1,cpp1,cpp2,cpp3").split(",")
	if not HeadlessWorld.flag("gd-threaded"):
		names = PackedStringArray(Array(names).filter(func(n: String) -> bool: return n != "gd3"))
	var rounds: int = int(HeadlessWorld.argument("rounds", "3"))
	# The probe's own worker code once on this thread first, so its first run is not on several at once.
	share(0, [], 1, Mutex.new(), null, false, true)
	var rates: Dictionary = {}
	for round: int in range(rounds):
		for name: String in names:
			var config: Dictionary = config_of(name, native)
			if config.is_empty() or (name.begins_with("cpp") and native == null):
				continue
			var seconds: float = round_of(int(config["workers"]), config["native"], bool(config["laned"]))
			var bad: int = mismatches()
			var rate: float = band_count / maxf(seconds, 0.000001)
			if not rates.has(name):
				rates[name] = []
			(rates[name] as Array).append(rate)
			out("throughput round %d %s: %d bands in %.2f s, %.0f bands/s%s" % [round + 1, name, band_count, seconds, rate,
				"" if bad == 0 else ", %d DIFFER" % bad])
	for name: String in names:
		var list: Array = rates.get(name, [])
		if list.is_empty():
			continue
		list.sort()
		out("throughput %s: median %.0f bands/s (min %.0f, max %.0f) over %d rounds, %d bands of %d rooms" % [name,
			list[list.size() / 2], list[0], list[-1], list.size(), band_count, rooms.size()])

func stress() -> int:
	var native: Object = BandBodies.native()
	var workers: int = clampi(int(HeadlessWorld.argument("workers", "3")), 1, 3)
	var rounds: int = int(HeadlessWorld.argument("rounds", "3"))
	share(0, [], 1, Mutex.new(), null, false, true)
	var bad: int = 0
	if native != null:
		for round: int in range(rounds):
			var seconds: float = round_of(workers, native, true)
			var wrong: int = mismatches()
			bad += wrong
			out("stress C++ on %d workers, round %d: %d bands in %.2f s, %d differ from the main thread's" % [workers, round + 1,
				band_count, seconds, wrong])
	if HeadlessWorld.flag("gd-threaded"):
		for round: int in range(rounds):
			out("stress GDScript without the lane on %d workers, round %d: starting" % [workers, round + 1])
			var seconds: float = round_of(workers, null, false)
			var wrong: int = mismatches()
			bad += wrong
			out("stress GDScript without the lane on %d workers, round %d: %d bands in %.2f s, %d differ from the main thread's"
				% [workers, round + 1, band_count, seconds, wrong])
	out("stress: done, %d bands differed in all" % bad)
	return 0 if bad == 0 else 1

## The window relocated to each place and the time until it stands built with every plan laid.
func fill(window: MapWindow) -> void:
	window.plans.unlaned = HeadlessWorld.flag("unlaned")
	var plans: RoomPlans = window.plans
	out("fill: native %s, workers %d, lane %s" % [plans.native != null, plans.workers, "off" if plans.unlaned else "on"])
	await settle(window, 120000)
	var rounds: int = int(HeadlessWorld.argument("rounds", "1"))
	var places: Dictionary = {"field": "local:5170", "forest": "local:3162"}
	for round: int in range(rounds):
		for name: String in places:
			var id: String = app.navigator.resolve_reference(str(places[name]))
			if not app.catalogue.rooms.has(id):
				out("fill %s: no room" % name)
				continue
			var t0: int = Time.get_ticks_msec()
			app.navigator.confirm_room(id, true)
			var split: Dictionary = {}
			var done: int = await settle(window, 180000, split)
			out("fill %s round %d: %.2f s, %d rooms built, %d laid from a worker's plan, %d finished at once; main-thread frames %.2f s, waiting on workers %.2f s, %d frames"
				% [name, round + 1, (done - t0) / 1000.0, window.views.size(), plans.laid, plans.finished_at_once,
				int(split["main"]) / 1000.0, int(split["workers"]) / 1000.0, int(split["frames"])])
			# Away again, to a place far off, so the next relocation builds its window anew.
			app.navigator.confirm_room(app.navigator.resolve_reference("local:117089"), true)
			await settle(window, 180000)

## Waits until the window has nothing pending, retiring or waiting for a plan for 30 frames in a row; the msec when that
## began (the last frame with work), or the deadline.
## Also splits the time until then (`split`, msec): "main", frames with rooms still to build or plans made and waiting to
## be laid (the main thread's work); "workers", frames with only plans still on the workers (the main thread waiting).
func settle(window: MapWindow, most_msec: int, split: Dictionary = {}) -> int:
	var quiet: int = 0
	var begun: int = Time.get_ticks_msec()
	var last: int = begun
	var frame_at: int = begun
	split["main"] = 0
	split["workers"] = 0
	split["frames"] = 0
	while quiet < 30 and Time.get_ticks_msec() - begun < most_msec:
		var main_work: bool = not window.pending.is_empty() or not window.plans.ready.is_empty()
		await process_frame
		var now: int = Time.get_ticks_msec()
		if window.pending.is_empty() and window.retiring.is_empty() and window.plans.pending() == 0:
			quiet += 1
		else:
			quiet = 0
			last = now
			split["frames"] += 1
			split["main" if main_work else "workers"] += now - frame_at
		frame_at = now
	return last
