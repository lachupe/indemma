# tier: fast
extends "res://tests/test_support.gd"

const ADAPTER: String = "AMD Radeon Pro 5300M"
const ADAPTER_OPENGL: String = "AMD Radeon Pro 5300M OpenGL Engine"
const OTHER: String = "Some Card Of 2031"
const WARMS: Array[String] = [StartLadder.WARM_ON, StartLadder.WARM_NONE, StartLadder.WARM_FORCED]

var failed: bool = false
var path: String = test_path("start-ladder.cfg")
var record: String = test_path("start-ladder.json")


func run() -> void:
	check_tables()
	check_every_stage_and_setting()
	check_never_twice_the_same()
	check_stage_rules()
	check_own_start()
	check_other_adapter_and_off()
	check_rows_written()
	check_smoothing_follows()
	check_players_choice_kept()
	check_stage_record()
	check_killed_at_each_stage()
	check_clean_start()
	check_land_rule()
	check_land_record()
	check_launcher_stage()
	print("start_ladder_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func fresh() -> void:
	for file: String in [path, record]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))


func text() -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func settings(method: String = "forward_plus", minimum: bool = false, warm: String = StartLadder.WARM_ON,
		land: String = "medium", from: String = "") -> Dictionary:
	return {"method": method, "minimum": minimum, "warm": warm, "land": land, "from": from}


func seen(adapter: String = ADAPTER, method: String = "forward_plus") -> Dictionary:
	return {"adapter": adapter, "method": method, "restarted": false, "launch": "", "time": "t1"}


func died(stage: String, ran: Dictionary, adapter: String = ADAPTER, by: String = StartLadder.BY_GAME) -> Dictionary:
	var found: Dictionary = StartLadder.normal(null)
	found["open"] = {"stages": [StartLadder.WORLD_FRAME, stage] if stage != StartLadder.WORLD_FRAME else [stage], "by": by,
		"id": "", "adapter": adapter, "time": "t0", "settings": ran, "device": "forward_plus|AMD|%s|1.2 abc" % adapter}
	return found


func all_settings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for method: String in RendererChoice.METHODS:
		for minimum: bool in [false, true]:
			for warm: String in WARMS:
				for land: String in GraphicsSettings.LAND_DETAIL_CHOICES:
					out.append(settings(method, minimum, warm, land))
	return out


func check_tables() -> void:
	for stage: String in StartLadder.STAGES:
		check(StartLadder.LADDERS.has(stage) and StartLadder.STAGE_WORDS.has(stage), "stage %s has a ladder and words" % stage)
		var ladder: Array = StartLadder.LADDERS[stage]
		check(ladder.back() == StartLadder.COMPATIBILITY, "stage %s ends on the Compatibility renderer" % stage)
		for rung: String in ladder:
			check(rung in StartLadder.RUNGS and StartLadder.RUNG_WORDS.has(rung), "rung %s of stage %s is known and has words" % [rung, stage])
	for stage: String in [StartLadder.WORLD_FRAME, StartLadder.FIRST_MINUTE]:
		check(StartLadder.LADDERS[stage] == StartLadder.FALLBACK, "stage %s keeps the order Minimum, Mobile, Compatibility" % stage)


func check_every_stage_and_setting() -> void:
	for stage: String in StartLadder.STAGES:
		for ran: Dictionary in all_settings():
			var found: Dictionary = StartLadder.decide(died(stage, ran), seen(), StartLadder.AUTO)
			var says: String = str(found["sentence"])
			check(found["died"] and found["stage"] == stage and (found["record"]["open"] as Dictionary).is_empty(),
				"a death in %s on %s is found and the record closed" % [stage, ran])
			check(bool(found["taken"]) != bool(found["final"]), "it either takes a rung or is final: %s on %s" % [stage, ran])
			check(says.contains(StartLadder.STAGE_WORDS[stage]) and says.count(".") == 1 and not says.contains("/"),
				"one sentence naming the stage: %s" % says)
			if found["rung"] == StartLadder.AGAIN:
				check(stage == StartLadder.WARM_PASS and (found["rows"] as Dictionary).is_empty() and str(found["preset"]).is_empty()
					and str(found["method"]).is_empty() and says.contains(StartLadder.RUNG_WORDS[StartLadder.AGAIN]),
					"only a first death in the warm-up is tried again, on the same settings: %s on %s" % [stage, ran])
			elif bool(found["taken"]):
				var next: Dictionary = StartLadder.after(str(found["rung"]), StartLadder.settings_of(ran))
				check(next != StartLadder.settings_of(ran) and says.contains(StartLadder.RUNG_WORDS[found["rung"]]),
					"the rung changes the settings the start died on and is named: %s on %s -> %s" % [stage, ran, found["rung"]])
			else:
				check(ran["method"] == "gl_compatibility" and says.contains("safest"),
					"only a start on Compatibility has no rung left: %s on %s" % [stage, ran])


func check_never_twice_the_same() -> void:
	for stage: String in StartLadder.STAGES:
		for ran: Dictionary in all_settings():
			var now: Dictionary = StartLadder.settings_of(ran)
			var met: Array[Dictionary] = [now]
			var deaths: int = 0
			while deaths < 12:
				deaths += 1
				var rung: String = StartLadder.next_rung(stage, now)
				if rung.is_empty():
					break
				now = StartLadder.after(rung, now)
				check(not now in met, "no two deaths in %s on the same settings: %s" % [stage, now])
				met.append(now)
			check(deaths < 12 and now["method"] == "gl_compatibility", "the ladder of %s ends, on Compatibility, from %s" % [stage, ran])


func check_stage_rules() -> void:
	var rows: Array = [
		[StartLadder.RENDERER, settings("mobile", false, StartLadder.WARM_ON, "medium", "forward_plus"), StartLadder.BACK,
			"the renderer a restart came from, where the one it went to died coming up"],
		[StartLadder.RENDERER, settings("forward_plus"), StartLadder.MOBILE, "Forward+ died coming up: Mobile"],
		[StartLadder.RENDERER, settings("mobile"), StartLadder.COMPATIBILITY, "Mobile died coming up: Compatibility"],
		[StartLadder.WARM_PASS, settings(), StartLadder.MINIMUM, "the pass died again: Minimum, the warm-up kept"],
		[StartLadder.WARM_PASS, settings("forward_plus", false, StartLadder.WARM_FORCED), StartLadder.MINIMUM,
			"a pass forced on the command line: Minimum too"],
		[StartLadder.WARM_PASS, settings("forward_plus", true, StartLadder.WARM_FORCED, "off"), StartLadder.MOBILE,
			"forced again on Minimum: Mobile"],
		[StartLadder.LAND_VARIANTS, settings(), StartLadder.LAND_OFF, "the land's shaders died compiling: Land detail off"],
		[StartLadder.LAND_DRAW, settings("mobile", false, StartLadder.WARM_NONE, "low"), StartLadder.LAND_OFF,
			"the land bake's draw died: Land detail off"],
		[StartLadder.LAND_DRAW, settings("forward_plus", false, StartLadder.WARM_NONE, "off"), StartLadder.MINIMUM,
			"with Land detail off already: Minimum"],
		[StartLadder.WORLD_FRAME, settings(), StartLadder.MINIMUM, "died before the world was shown: Minimum on the same renderer"],
		[StartLadder.WORLD_FRAME, settings("forward_plus", true), StartLadder.MOBILE, "on Minimum and Forward+: Mobile"],
		[StartLadder.FIRST_MINUTE, settings("mobile", true), StartLadder.COMPATIBILITY, "on Minimum and Mobile: Compatibility"],
		[StartLadder.FIRST_MINUTE, settings("gl_compatibility", true), "", "on Minimum and Compatibility: nothing left"],
	]
	for row: Array in rows:
		check(StartLadder.next_rung(row[0], StartLadder.settings_of(row[1])) == row[2], str(row[3]))


func check_own_start() -> void:
	var restart: Dictionary = died(StartLadder.WORLD_FRAME, settings("mobile"), ADAPTER, StartLadder.BY_RESTART)
	restart["open"]["stages"] = [StartLadder.RENDERER]
	var restarted: Dictionary = seen()
	restarted["restarted"] = true
	check(not StartLadder.decide(restart, restarted, StartLadder.AUTO)["died"],
		"the start a restart wrote the renderer stage for is that start, not a death")
	check(StartLadder.decide(restart, seen(), StartLadder.AUTO)["died"], "a later start that finds it is after a death")
	var launched: Dictionary = died(StartLadder.WORLD_FRAME, settings(), ADAPTER, StartLadder.BY_LAUNCHER)
	launched["open"]["stages"] = [StartLadder.RENDERER]
	launched["open"]["id"] = "7-7"
	var mine: Dictionary = seen()
	mine["launch"] = "7-7"
	var another: Dictionary = seen()
	another["launch"] = "8-8"
	check(not StartLadder.decide(launched, mine, StartLadder.AUTO)["died"], "the start the launcher wrote the stage for is that start")
	check(StartLadder.decide(launched, another, StartLadder.AUTO)["died"] and StartLadder.decide(launched, seen(), StartLadder.AUTO)["died"],
		"another launch, or a start without the launcher, finds a death")
	var later: Dictionary = died(StartLadder.WARM_PASS, settings(), ADAPTER, StartLadder.BY_RESTART)
	check(StartLadder.decide(later, restarted, StartLadder.AUTO)["died"], "a record past the renderer stage is never a start's own")


func check_other_adapter_and_off() -> void:
	var elsewhere: Dictionary = StartLadder.decide(died(StartLadder.LAND_DRAW, settings()), seen(OTHER), StartLadder.AUTO)
	check(elsewhere["died"] and elsewhere["elsewhere"] and not elsewhere["taken"] and str(elsewhere["sentence"]).is_empty()
		and (elsewhere["record"]["open"] as Dictionary).is_empty(), "a death on another adapter changes nothing here and closes the record")
	var same: Dictionary = StartLadder.decide(died(StartLadder.LAND_DRAW, settings()), seen(ADAPTER_OPENGL), StartLadder.AUTO)
	check(same["taken"], "one card under its Vulkan and its OpenGL name is one adapter")
	var off: Dictionary = StartLadder.decide(died(StartLadder.LAND_DRAW, settings()), seen(), StartLadder.OFF)
	check(off["died"] and not off["taken"] and str(off["sentence"]).is_empty() and (off["record"]["open"] as Dictionary).is_empty(),
		"safe_start off: no rung, nothing said, the record closed")
	check(not StartLadder.decide(StartLadder.normal(null), seen(), StartLadder.AUTO)["died"], "no open record: no death")
	check(StartLadder.same_adapter(ADAPTER, ADAPTER_OPENGL) and not StartLadder.same_adapter(ADAPTER, OTHER)
		and not StartLadder.same_adapter("", ADAPTER), "adapters are told apart by their naming words")


func leave_death(stage: String, ran: Dictionary) -> void:
	StartLadder.write(record, died(stage, ran))


func check_rows_written() -> void:
	fresh()
	GraphicsSettings.store_preset("balanced", path)
	leave_death(StartLadder.LAND_DRAW, StartLadder.settings_in(path, "forward_plus"))
	var first: Dictionary = StartLadder.settle("auto", seen(), path, record)
	check(first["choice"] == "auto" and GraphicsSettings.land_detail_in(path) == "off" and RendererChoice.configured_in(path).is_empty()
		and GraphicsSettings.shadows_in(path), "a death in the land's draw writes Land detail off and nothing else")
	check(str(first["note"]).contains("land") and not StartLadder.unfinished(record), "says so, and the record is closed: %s" % first["note"])
	leave_death(StartLadder.FIRST_MINUTE, StartLadder.settings_in(path, "forward_plus"))
	StartLadder.settle("auto", seen(), path, record)
	check(GraphicsSettings.preset_of(GraphicsSettings.preset_rows(path)) == "minimum" and RendererChoice.configured_in(path).is_empty(),
		"a death in the first minute writes the Minimum rows, the renderer untouched")
	check(GraphicsSettings.warm_up_in(path) == "on", "the Minimum rung keeps the warm-up on")
	leave_death(StartLadder.FIRST_MINUTE, StartLadder.settings_in(path, "forward_plus"))
	var third: Dictionary = StartLadder.settle("auto", seen(), path, record)
	check(third["choice"] == "mobile" and RendererChoice.configured_in(path) == "mobile"
		and GraphicsSettings.stored(StartLadder.HELD_KEY, "", path) == "mobile", "then Mobile, which the start takes as its renderer")
	var after_restart: String = text()
	var clean: Dictionary = StartLadder.settle("auto", seen(ADAPTER, "mobile"), path, record)
	check(clean["choice"] == "mobile" and text() == after_restart and str(clean["note"]).is_empty(),
		"a start with no death keeps the ladder's renderer, writes nothing and says nothing")
	leave_death(StartLadder.WORLD_FRAME, StartLadder.settings_in(path, "mobile"))
	var fourth: Dictionary = StartLadder.settle("auto", seen(ADAPTER, "mobile"), path, record)
	check(fourth["choice"] == "gl_compatibility" and RendererChoice.configured_in(path) == "gl_compatibility", "then Compatibility")
	var at_bottom: String = text()
	leave_death(StartLadder.WORLD_FRAME, StartLadder.settings_in(path, "gl_compatibility"))
	var last: Dictionary = StartLadder.settle("auto", seen(ADAPTER, "gl_compatibility"), path, record)
	check(text() == at_bottom and str(last["note"]).contains("safest"), "a death on Compatibility changes nothing: %s" % last["note"])
	fresh()
	leave_death(StartLadder.WARM_PASS, settings())
	var again: Dictionary = StartLadder.settle("auto", seen(), path, record)
	check(text().is_empty() and again["rung"] == StartLadder.AGAIN and str(again["note"]).contains("once more"),
		"a first death in the warm-up writes nothing and says it is tried once more: %s" % again["note"])
	var kept: Dictionary = StartLadder.read(record)
	kept["open"] = died(StartLadder.WARM_PASS, settings())["open"]
	StartLadder.write(record, kept)
	check(StartLadder.settle("auto", seen(), path, record)["rung"] == StartLadder.MINIMUM
		and GraphicsSettings.preset_of(GraphicsSettings.preset_rows(path)) == "minimum" and GraphicsSettings.warm_up_in(path) == "on",
		"a second in a row takes Minimum and the warm-up stays on")
	fresh()
	kept = died(StartLadder.WARM_PASS, settings())
	kept[StartLadder.WARM_DEATHS] = 1
	kept["watch"] = {"pid": OS.get_process_id()}
	StartLadder.write(record, kept)
	StartLadder.leave(StartLadder.WARM_PASS, record)
	check(StartLadder.read(record)[StartLadder.WARM_DEATHS] == 0, "a warm-up gone through starts the count over")
	StartLadder.write(record, kept)
	StartLadder.closed(record)
	check(StartLadder.read(record)[StartLadder.WARM_DEATHS] == 0 and not StartLadder.unfinished(record),
		"and so does a game that ends by itself in it")
	fresh()
	leave_death(StartLadder.WARM_PASS, settings())
	StartLadder.launch({"adapter": ADAPTER}, path, record)
	StartLadder.watch(seen(), path, record)
	check(StartLadder.read(record)[StartLadder.WARM_DEATHS] == 1, "a start through the launcher keeps the count")
	StartLadder.begin(StartLadder.RENDERER, StartLadder.BY_RESTART, seen(), path, record, "mobile")
	StartLadder.closed(record)
	check(StartLadder.read(record)[StartLadder.WARM_DEATHS] == 1, "and so does a restart for another renderer")
	OS.unset_environment(StartLadder.LAUNCH_ENV)
	fresh()
	GraphicsSettings.store(StartLadder.KEY, StartLadder.OFF, path)
	var before: String = text()
	leave_death(StartLadder.WORLD_FRAME, settings())
	var off: Dictionary = StartLadder.settle("auto", seen(), path, record)
	check(text() == before and str(off["note"]).is_empty() and StartLadder.mode_in(path) == StartLadder.OFF,
		"safe_start = \"off\" under [indemma]: nothing written, nothing said")
	fresh()
	check(StartLadder.settle("auto", seen(), path, record)["choice"] == "auto" and text().is_empty() and not FileAccess.file_exists(record),
		"a start with no record writes nothing")


func check_smoothing_follows() -> void:
	fresh()
	GraphicsSettings.store_preset("balanced", path)
	GraphicsSettings.store(StartPick.KEY, StartPick.OFF, path)
	var view := SubViewport.new()
	AntiAliasing.lay(view, GraphicsSettings.anti_aliasing_in(path), "forward_plus")
	check(AntiAliasing.shown(view) == "smaa", "Balanced on Forward+ smooths before the ladder looks")
	leave_death(StartLadder.FIRST_MINUTE, StartLadder.settings_in(path, "forward_plus"))
	RendererChoice.settle_start("auto", view, StartPick.machine(ADAPTER, "discrete", 16384, "Linux"), seen(), PackedStringArray(), path, record)
	check(GraphicsSettings.anti_aliasing_in(path) == "off" and AntiAliasing.shown(view) == "off",
		"a failed start that writes Minimum draws without smoothing at once: %s" % AntiAliasing.shown(view))
	leave_death(StartLadder.FIRST_MINUTE, StartLadder.settings_in(path, "forward_plus"))
	RendererChoice.settle_start("auto", view, StartPick.machine(ADAPTER, "discrete", 16384, "Linux"), seen(),
		PackedStringArray(["--anti-aliasing=fxaa"]), path, record)
	check(AntiAliasing.shown(view) == "fxaa", "the command line's choice holds over what the ladder writes")
	view.free()


func check_players_choice_kept() -> void:
	fresh()
	leave_death(StartLadder.LAND_DRAW, settings())
	StartLadder.settle("auto", seen(), path, record)
	GraphicsSettings.write_land_detail("high", path)
	StartLadder.settle("auto", seen(), path, record)
	check(GraphicsSettings.land_detail_in(path) == "high", "a row the player raised afterwards stays raised")
	leave_death(StartLadder.FIRST_MINUTE, StartLadder.settings_in(path, "forward_plus"))
	StartLadder.settle("auto", seen(), path, record)
	leave_death(StartLadder.FIRST_MINUTE, StartLadder.settings_in(path, "forward_plus"))
	check(StartLadder.settle("auto", seen(), path, record)["choice"] == "mobile", "the ladder reaches Mobile")
	RendererChoice.write("forward_plus", path)
	check(StartLadder.settle("auto", seen(), path, record)["choice"] == "auto" and RendererChoice.configured_in(path) == "forward_plus",
		"a renderer the player set afterwards is not taken back")
	var preview: String = path + ".preview"
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(preview))
	leave_death(StartLadder.WORLD_FRAME, StartLadder.settings_in(path, "forward_plus"))
	var looked: Dictionary = StartLadder.settle("auto", seen(), preview, record, true)
	check(looked["died"] and StartLadder.unfinished(record), "a look that keeps the record leaves the death for the start itself")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(preview))


func check_stage_record() -> void:
	var open: Dictionary = StartLadder.entry(StartLadder.WORLD_FRAME, StartLadder.BY_GAME, seen(), settings())
	check(StartLadder.stage_stopped(open) == StartLadder.WORLD_FRAME, "a start is heading for its first world frame")
	open = StartLadder.entered(open, StartLadder.WARM_PASS, {"warm": StartLadder.WARM_FORCED, "device": "d", "flags": "f"})
	check(StartLadder.stage_stopped(open) == StartLadder.WARM_PASS and open["settings"]["warm"] == StartLadder.WARM_FORCED
		and open["device"] == "d", "a stage entered is the one that stops, with what its owner says of the settings")
	open = StartLadder.moved_on(open, StartLadder.WORLD_FRAME, StartLadder.FIRST_MINUTE)
	open = StartLadder.entered(open, StartLadder.LAND_VARIANTS, {"land": "high"})
	check(StartLadder.stages_of(open) == [StartLadder.FIRST_MINUTE, StartLadder.WARM_PASS, StartLadder.LAND_VARIANTS]
		and open["settings"]["land"] == "high", "the last stage entered is named: %s" % [open["stages"]])
	open = StartLadder.left(open, StartLadder.LAND_VARIANTS)
	open = StartLadder.left(open, StartLadder.WARM_PASS)
	check(StartLadder.stage_stopped(open) == StartLadder.FIRST_MINUTE, "a stage left gives the start back to the one before")
	check(StartLadder.left(open, StartLadder.FIRST_MINUTE).is_empty(), "the last stage left ends the row")
	check(StartLadder.entered(open, "no such stage") == open, "a stage that is none is not entered")
	var rows: Array = [[-1, 999999, true, false, "not settled yet: never clean"],
		[0, StartLadder.STABLE_MS - 1, true, false, "settled, the land baked, but not long enough"],
		[0, StartLadder.STABLE_MS, true, true, "settled long enough with the land baked (or none to bake)"],
		[0, StartLadder.STABLE_MS, false, false, "long enough, but the land bake still has chunks queued"],
		[0, StartLadder.STABLE_MOST_MS - 1, false, false, "the land bake still busy before the ceiling"],
		[0, StartLadder.STABLE_MOST_MS, false, true, "the ceiling: a land bake that never goes idle does not keep the record forever"]]
	check(StartLadder.STABLE_MS >= 30000 and StartLadder.STABLE_MOST_MS > StartLadder.STABLE_MS, "the first minute lasts at least 30 s")
	for row: Array in rows:
		check(StartLadder.stable(row[0], row[1], row[2]) == row[3], str(row[4]))


func start(method: String = "forward_plus") -> void:
	StartLadder.settle("auto", seen(ADAPTER, method), path, record)
	StartLadder.watch(seen(ADAPTER, method), path, record)
	StartLadder.enter(StartLadder.WORLD_FRAME, {}, record)


func warmed(device: String) -> ShaderWarmup:
	var warmup := ShaderWarmup.new()
	warmup.shipped_path = ""
	warmup.ladder_path = record
	warmup.sentinel_key = device
	warmup.device_facts = {"method": "forward_plus", "vendor": "AMD", "adapter": ADAPTER, "driver": "1.2 abc"}
	root.add_child(warmup)
	warmup.begin(true)
	return warmup


func check_killed_at_each_stage() -> void:
	for stage: String in StartLadder.STAGES:
		fresh()
		GraphicsSettings.store_preset("balanced", path)
		start()
		match stage:
			StartLadder.RENDERER:
				StartLadder.begin(StartLadder.RENDERER, StartLadder.BY_RESTART, seen(), path, record, "mobile")
			StartLadder.WARM_PASS:
				StartLadder.enter(stage, {"warm": StartLadder.WARM_ON, "device": "forward_plus|AMD|%s|1.2 abc" % ADAPTER, "flags": "f"},
					record)
			StartLadder.LAND_VARIANTS, StartLadder.LAND_DRAW:
				StartLadder.move(StartLadder.WORLD_FRAME, StartLadder.FIRST_MINUTE, record)
				StartLadder.enter(stage, {"land": "medium"}, record)
			StartLadder.FIRST_MINUTE:
				StartLadder.move(StartLadder.WORLD_FRAME, StartLadder.FIRST_MINUTE, record)
		check(StartLadder.unfinished(record) and StartLadder.stage_stopped(StartLadder.read(record)["open"]) == stage,
			"a start killed in %s leaves that stage in the record" % stage)
		var before: String = text()
		var next: Dictionary = StartLadder.settle("auto", seen(), path, record)
		check(next["died"] and next["stage"] == stage and str(next["note"]).contains(StartLadder.STAGE_WORDS[stage]),
			"the start after it names the stage: %s" % next["note"])
		check((text() == before) == (stage == StartLadder.WARM_PASS) and (next["rung"] == StartLadder.AGAIN) == (stage == StartLadder.WARM_PASS),
			"and comes up on other settings, but once more on the same after the warm-up (%s)" % next["rung"])
		check(not StartLadder.unfinished(record) and StartLadder.read(record)["last"]["stage"] == stage,
			"the record is closed and keeps what it found")
		if stage == StartLadder.RENDERER:
			check(next["choice"] == "forward_plus", "a restart's renderer that died coming up: back on the one that worked")


func check_clean_start() -> void:
	fresh()
	StartLadder.settle("auto", seen(), path, record)
	StartLadder.watch(seen(), path, record)
	check(not StartLadder.unfinished(record) and StartLadder.watching(record),
		"a game that has not begun a load has no stage open: leaving it there is no death")
	var device: String = "forward_plus|AMD|%s|1.2 abc" % ADAPTER
	var warmup: ShaderWarmup = warmed(device)
	check(StartLadder.stages_of(StartLadder.read(record)["open"]) == [StartLadder.WORLD_FRAME, StartLadder.WARM_PASS],
		"the load's beginning opens the row: heading for the first world frame, in the warm-up's pass")
	check(StartLadder.stage_stopped(StartLadder.read(record)["open"]) == StartLadder.WARM_PASS
		and StartLadder.read(record)["open"]["device"] == device, "the warm-up's pass is a stage of the start's record")
	StartLadder.leave(StartLadder.WARM_PASS, record)
	warmup.start_settled(true, 1000)
	check(StartLadder.stage_stopped(StartLadder.read(record)["open"]) == StartLadder.FIRST_MINUTE, "loaded: the first minute begins")
	warmup.start_settled(true, 1000 + StartLadder.STABLE_MS - 1)
	warmup.start_settled(false, 1000 + StartLadder.STABLE_MS)
	check(StartLadder.unfinished(record) and not StartLadder.clean_on(ADAPTER, record),
		"not clean before its time, nor while the land bake still draws its first tiles")
	warmup.start_settled(true, 1000 + StartLadder.STABLE_MS)
	check(not StartLadder.unfinished(record) and StartLadder.clean_on(ADAPTER, record) and StartLadder.clean_on(ADAPTER_OPENGL, record)
		and not StartLadder.clean_on(OTHER, record) and not StartLadder.clean_on("", record),
		"a clean start ends the row and is on record for its adapter, under either of its names")
	var cfg_before: String = text()
	StartLadder.enter(StartLadder.LAND_VARIANTS, {"land": "high"}, record)
	check(StartLadder.stage_stopped(StartLadder.read(record)["open"]) == StartLadder.LAND_VARIANTS,
		"a risky stage entered after the clean mark opens the record again")
	StartLadder.leave(StartLadder.LAND_VARIANTS, record)
	check(not StartLadder.unfinished(record) and text() == cfg_before, "and left, closes it")
	StartLadder.enter(StartLadder.LAND_DRAW, {}, record)
	root.remove_child(warmup)
	warmup.free()
	check(not StartLadder.unfinished(record) and not StartLadder.watching(record), "a game that ends by itself closes its record")
	StartLadder.enter(StartLadder.LAND_DRAW, {}, record)
	check(not StartLadder.unfinished(record), "and writes nothing after that")
	fresh()
	start()
	StartLadder.begin(StartLadder.RENDERER, StartLadder.BY_RESTART, seen(), path, record, "mobile")
	StartLadder.closed(record)
	check(StartLadder.unfinished(record), "the stage a restart wrote for the next start outlives the game that wrote it")
	fresh()
	warmup = warmed(device)
	warmup.start_settled(true, 0)
	warmup.start_settled(true, StartLadder.STABLE_MOST_MS)
	StartLadder.enter(StartLadder.LAND_DRAW, {}, record)
	root.remove_child(warmup)
	warmup.free()
	check(not FileAccess.file_exists(record) and StartLadder.land_allowed("high", record), "a run that never began a record writes none")


func check_land_rule() -> void:
	var land: Dictionary = StartLadder.land_verdict({}, ADAPTER, "mobile", "medium")
	check(land["allowed"] and land["land"]["trips"] == 0, "no trips on record: the bake may run")
	var once: Dictionary = StartLadder.land_after(land["land"], true)
	check(StartLadder.land_verdict(once, ADAPTER, "mobile", "medium")["allowed"], "one trip: tried again")
	var twice: Dictionary = StartLadder.land_after(StartLadder.land_verdict(once, ADAPTER, "mobile", "medium")["land"], true)
	var held_off: Dictionary = StartLadder.land_verdict(twice, ADAPTER, "mobile", "medium")
	check(not held_off["allowed"] and not held_off["changed"], "two trips on consecutive starts: the bake stays off")
	check(not StartLadder.land_verdict(held_off["land"], ADAPTER_OPENGL, "mobile", "medium")["allowed"], "and on the same card under its other name")
	check(StartLadder.land_words(held_off["land"]).contains("Land detail") and StartLadder.land_words(held_off["land"]).begins_with("LandBake:"),
		"the line says how to turn it on again: %s" % StartLadder.land_words(held_off["land"]))
	for changed: Array in [[ADAPTER, "mobile", "high", "Land detail"], [ADAPTER, "forward_plus", "medium", "renderer"],
			[OTHER, "mobile", "medium", "adapter"], [ADAPTER, "mobile", "off", "Land detail switched off"]]:
		var cleared: Dictionary = StartLadder.land_verdict(twice, changed[0], changed[1], changed[2])
		check(cleared["allowed"] and cleared["changed"] and cleared["land"]["trips"] == 0, "a changed %s clears the count" % changed[3])
	check(StartLadder.land_after(once, false)["trips"] == 0, "a clean fill resets the count")
	var counted: Dictionary = StartLadder.land_after(land["land"], true, "start one")
	check(StartLadder.land_after(counted, true, "start one")["trips"] == 1 and StartLadder.land_after(counted, true, "start two")["trips"] == 2,
		"the trips of one start count once, the next start's again")
	check(StartLadder.land_verdict({"adapter": ADAPTER, "method": "mobile", "detail": "medium", "trips": 1.0}, ADAPTER, "mobile",
		"medium")["land"]["trips"] == 1, "a count read back from the file is the same count")


func land_start() -> bool:
	start("mobile")
	return StartLadder.land_allowed("medium", record)


func check_land_record() -> void:
	fresh()
	check(land_start(), "the first start may bake")
	StartLadder.land_tripped("medium", record)
	StartLadder.land_tripped("medium", record)
	StartLadder.closed(record)
	check(land_start() and StartLadder.read(record)["land"]["trips"] == 1, "a start's trips count once")
	StartLadder.closed(record)
	check(land_start() and StartLadder.read(record)["land"]["trips"] == 1, "a start that neither fills nor trips leaves the count")
	StartLadder.land_tripped("medium", record)
	StartLadder.land_filled(record)
	StartLadder.closed(record)
	check(not land_start(), "after two starts that tripped the bake stays off")
	check(not StartLadder.land_allowed("medium", record) and StartLadder.land_allowed("high", record)
		and StartLadder.land_allowed("medium", record), "until the player changes Land detail")
	check(StartLadder.read(record)["land"]["trips"] == 0, "and the count is cleared in the record")
	StartLadder.land_tripped("medium", record)
	StartLadder.closed(record)
	check(land_start(), "one trip again")
	StartLadder.land_filled(record)
	check(StartLadder.read(record)["land"]["trips"] == 0, "a clean fill resets the count in the record")
	StartLadder.closed(record)
	StartLadder.land_tripped("medium", record)
	check(StartLadder.read(record)["land"]["trips"] == 0, "a run with no record of its own counts nothing")


func check_launcher_stage() -> void:
	fresh()
	StartLadder.write(record, died(StartLadder.LAND_DRAW, settings()))
	StartLadder.launch({"adapter": ADAPTER}, path, record)
	var written: Dictionary = StartLadder.read(record)
	var id: String = OS.get_environment(StartLadder.LAUNCH_ENV)
	check(written["open"]["by"] == StartLadder.BY_LAUNCHER and StartLadder.stage_stopped(written["open"]) == StartLadder.RENDERER
		and not id.is_empty() and written["open"]["id"] == id and written["last"]["stage"] == StartLadder.LAND_DRAW,
		"the launcher closes the death it showed and writes the renderer stage for the start it makes")
	var mine: Dictionary = seen()
	mine["launch"] = id
	var before: String = text()
	check(not StartLadder.settle("auto", mine, path, record)["died"] and text() == before, "that start takes no rung of its own")
	OS.unset_environment(StartLadder.LAUNCH_ENV)
	var next: Dictionary = StartLadder.settle("auto", seen(), path, record)
	check(next["died"] and next["stage"] == StartLadder.RENDERER and next["choice"] == "mobile",
		"a start that died before any script ran is found by the next one: %s" % next["note"])
