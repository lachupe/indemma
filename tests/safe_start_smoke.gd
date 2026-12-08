# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var path: String = test_path("safe-start.cfg")
var folder: String = test_path("safe-start-files")


func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	check_rule_table()
	check_no_loop()
	check_rows_written()
	check_off_key()
	check_clean_start_writes_nothing()
	check_death_record()
	check_stable_mark()
	check_start_watch()
	print("safe_start_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func fresh() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func text() -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func died(step: int, method: String) -> Dictionary:
	return {"key": "%s|vendor|adapter|driver" % method, "method": method, "step": step, "pass": false}


func check_rule_table() -> void:
	var rows: Array = [
		[{}, SafeStart.NONE, SafeStart.AUTO, SafeStart.NONE, false, false, "", "", "a clean start takes no step"],
		[died(SafeStart.NONE, "forward_plus"), SafeStart.NONE, SafeStart.AUTO, SafeStart.MINIMUM, true, false, "minimum", "",
			"a death on Forward+ at full settings: Minimum on the same renderer"],
		[died(SafeStart.NONE, "mobile"), SafeStart.NONE, SafeStart.AUTO, SafeStart.MINIMUM, true, false, "minimum", "",
			"a death on Mobile at full settings: Minimum on the same renderer"],
		[died(SafeStart.MINIMUM, "forward_plus"), SafeStart.MINIMUM, SafeStart.AUTO, SafeStart.MOBILE, true, false, "", "mobile",
			"a death on Forward+ at Minimum: Mobile"],
		[died(SafeStart.MINIMUM, "mobile"), SafeStart.MINIMUM, SafeStart.AUTO, SafeStart.COMPATIBILITY, true, false, "",
			"gl_compatibility", "a death on Mobile at Minimum: Compatibility"],
		[died(SafeStart.MOBILE, "mobile"), SafeStart.MOBILE, SafeStart.AUTO, SafeStart.COMPATIBILITY, true, false, "",
			"gl_compatibility", "a death on the Mobile step: Compatibility"],
		[died(SafeStart.MOBILE, "forward_plus"), SafeStart.MOBILE, SafeStart.AUTO, SafeStart.COMPATIBILITY, true, false, "",
			"gl_compatibility", "a death after the player put Forward+ back on the Mobile step: Compatibility"],
		[died(SafeStart.COMPATIBILITY, "gl_compatibility"), SafeStart.COMPATIBILITY, SafeStart.AUTO, SafeStart.COMPATIBILITY,
			false, true, "", "", "a death at Compatibility is final: nothing changes"],
		[died(SafeStart.MINIMUM, "gl_compatibility"), SafeStart.MINIMUM, SafeStart.AUTO, SafeStart.MINIMUM, false, true, "", "",
			"a death on Compatibility at Minimum is final: nothing changes"],
		[died(SafeStart.MINIMUM, "forward_plus"), SafeStart.MOBILE, SafeStart.AUTO, SafeStart.MOBILE, false, false, "", "",
			"the same death seen again after the step's restart takes no second step"],
		[died(SafeStart.NONE, "forward_plus"), SafeStart.NONE, SafeStart.OFF, SafeStart.NONE, false, false, "", "",
			"safe_start off: no step"],
		[died(SafeStart.MINIMUM, "mobile"), SafeStart.MINIMUM, SafeStart.OFF, SafeStart.MINIMUM, false, false, "", "",
			"safe_start off: no step on Mobile either"],
	]
	for row: Array in rows:
		var next: Dictionary = SafeStart.next_step(row[0], row[1], row[2])
		check(int(next["step"]) == row[3] and bool(next["taken"]) == row[4] and bool(next["final"]) == row[5]
			and str(next["preset"]) == row[6] and str(next["method"]) == row[7]
			and (next["rows"] as Dictionary) == ({SafeStart.STEP_KEY: row[3]} if row[4] else {}),
			"%s: %s" % [row[8], next])


func check_no_loop() -> void:
	var held: int = SafeStart.NONE
	var method: String = "forward_plus"
	var steps: Array[int] = []
	for death: int in range(6):
		var next: Dictionary = SafeStart.next_step(died(held, method), held, SafeStart.AUTO)
		held = int(next["step"])
		if not str(next["method"]).is_empty():
			method = str(next["method"])
		steps.append(held)
	check(steps == [SafeStart.MINIMUM, SafeStart.MOBILE, SafeStart.COMPATIBILITY, SafeStart.COMPATIBILITY,
		SafeStart.COMPATIBILITY, SafeStart.COMPATIBILITY] and method == "gl_compatibility",
		"one step down per death, Compatibility the last, no loop: %s" % [steps])


func check_rows_written() -> void:
	fresh()
	var first: Dictionary = SafeStart.settle("auto", died(SafeStart.NONE, "forward_plus"), path)
	check(first["choice"] == "auto" and RendererChoice.configured_in(path).is_empty()
		and GraphicsSettings.preset_of(GraphicsSettings.preset_rows(path)) == "minimum" and SafeStart.held_step(path) == SafeStart.MINIMUM,
		"step one writes the Minimum rows and its step, the renderer untouched")
	check(str(first["note"]).contains("Minimum") and not str(first["note"]).contains("/"), "and says so in plain words: %s" % first["note"])
	var second: Dictionary = SafeStart.settle("auto", died(SafeStart.MINIMUM, "forward_plus"), path)
	check(second["choice"] == "mobile" and RendererChoice.configured_in(path) == "mobile" and SafeStart.held_step(path) == SafeStart.MOBILE
		and GraphicsSettings.preset_of(GraphicsSettings.preset_rows(path)) == "minimum",
		"step two writes Mobile, the start takes it as the renderer, the Minimum rows kept")
	var after_restart: String = text()
	var again: Dictionary = SafeStart.settle("auto", died(SafeStart.MINIMUM, "forward_plus"), path)
	check(again["choice"] == "mobile" and text() == after_restart and str(again["note"]).contains("Mobile"),
		"the start after the restart sees the same death and writes nothing: %s" % again["note"])
	var clean: Dictionary = SafeStart.settle("auto", {}, path)
	check(clean["choice"] == "mobile" and text() == after_restart and str(clean["note"]).is_empty(),
		"a clean start keeps the step's renderer, writes nothing and says nothing")
	GraphicsSettings.write_land_detail("high", path)
	SafeStart.settle("auto", {}, path)
	check(GraphicsSettings.land_detail_in(path) == "high", "a row the player raised afterwards stays raised")
	var third: Dictionary = SafeStart.settle("auto", died(SafeStart.MOBILE, "mobile"), path)
	check(third["choice"] == "gl_compatibility" and RendererChoice.configured_in(path) == "gl_compatibility"
		and SafeStart.held_step(path) == SafeStart.COMPATIBILITY and GraphicsSettings.land_detail_in(path) == "high",
		"step three writes Compatibility and only that")
	var at_bottom: String = text()
	var last: Dictionary = SafeStart.settle("auto", died(SafeStart.COMPATIBILITY, "gl_compatibility"), path)
	check(last["choice"] == "gl_compatibility" and text() == at_bottom and str(last["note"]).contains("safest"),
		"a death at Compatibility changes nothing: %s" % last["note"])
	RendererChoice.write("forward_plus", path)
	check(SafeStart.settle("auto", {}, path)["choice"] == "auto" and RendererChoice.configured_in(path) == "forward_plus",
		"a renderer the player set afterwards is not taken back")


func check_off_key() -> void:
	fresh()
	GraphicsSettings.store(SafeStart.KEY, SafeStart.OFF, path)
	var before: String = text()
	var off: Dictionary = SafeStart.settle("auto", died(SafeStart.NONE, "forward_plus"), path)
	check(off["choice"] == "auto" and text() == before and str(off["note"]).is_empty(),
		"safe_start = \"off\" under [indemma] turns the ladder off: nothing written, nothing said")
	GraphicsSettings.store(SafeStart.KEY, SafeStart.AUTO, path)
	check(SafeStart.mode_in(path) == SafeStart.AUTO and SafeStart.settle("auto", died(SafeStart.NONE, "forward_plus"), path)["step"] == SafeStart.MINIMUM,
		"and auto turns it on again")


func check_clean_start_writes_nothing() -> void:
	fresh()
	check(SafeStart.settle("auto", {}, path)["choice"] == "auto" and text().is_empty(), "a clean start on a fresh file writes nothing")
	GraphicsSettings.write_shadows(true, path)
	var before: String = text()
	SafeStart.settle("auto", {}, path)
	check(text() == before, "nor over a file the player edited")


func check_death_record() -> void:
	var pending: String = folder + "/warm_up.pending"
	var verdicts: String = folder + "/warm_up.json"
	check(ShaderWarmup.start_record(pending).is_empty(), "no file: no death")
	var key: String = ShaderWarmup.device_key("forward_plus", "AMD", "Radeon", "1.2 abc")
	var facts: Dictionary = {"method": "forward_plus", "vendor": "AMD", "adapter": "Radeon", "driver": "1.2 abc", "pass": false,
		"safe_step": SafeStart.MINIMUM}
	ShaderWarmup.write_pending(pending, key, facts, "warm-up=off", "t0")
	var record: Dictionary = ShaderWarmup.start_record(pending)
	check(record["step"] == SafeStart.MINIMUM and record["method"] == "forward_plus" and not record["pass"] and record["key"] == key,
		"the start's file is the death record: its step and renderer: %s" % [record])
	var found: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, key, "", "t1")
	check(not FileAccess.file_exists(pending) and not found["died"] and (ShaderWarmup.read_verdicts(verdicts)["failed"] as Dictionary).is_empty()
		and str(found["note"]).contains("outside the pass"),
		"a death outside the pass is not counted against the warm-up, and the file is folded away: %s" % found["note"])
	var old: Dictionary = facts.duplicate()
	old.erase("pass")
	old.erase("safe_step")
	ShaderWarmup.write_pending(pending, key, old, "warm-up=default", "t2")
	check(ShaderWarmup.start_record(pending)["step"] == SafeStart.NONE and ShaderWarmup.start_record(pending)["pass"],
		"a file written by the pass alone is a death at full settings")
	found = ShaderWarmup.sentinel_start(pending, verdicts, key, "", "t3")
	check(found["died"] and ShaderWarmup.deaths_of(ShaderWarmup.read_verdicts(verdicts)["failed"], key) == 1,
		"and it still counts against the warm-up")


func check_stable_mark() -> void:
	var most: int = ShaderWarmup.STABLE_MOST_MS
	var rows: Array = [[-1, 999999, true, false, "not settled yet: never clean"],
		[0, ShaderWarmup.STABLE_MS - 1, true, false, "settled, the land baked, but not long enough"],
		[0, ShaderWarmup.STABLE_MS, true, true, "settled long enough with the land baked (or none to bake)"],
		[0, ShaderWarmup.STABLE_MS, false, false, "long enough, but the land bake still has chunks queued"],
		[0, most - 1, false, false, "the land bake still busy before the ceiling"],
		[0, most, false, true, "the ceiling: a land bake that never goes idle does not keep the record forever"]]
	check(ShaderWarmup.STABLE_MS >= 30000 and most > ShaderWarmup.STABLE_MS, "stable means at least 30 s after loading finished")
	for row: Array in rows:
		check(ShaderWarmup.start_stable(row[0], row[1], row[2]) == row[3], str(row[4]))


func check_start_watch() -> void:
	var pending: String = folder + "/watch.pending"
	var verdicts: String = folder + "/watch.json"
	var key: String = ShaderWarmup.device_key("mobile", "AMD", "Radeon", "1.2 abc")
	ShaderWarmup.write_verdicts(verdicts, {"ok": [key], "failed": {}})
	var warmup: ShaderWarmup = watched(pending, verdicts, key)
	check(FileAccess.file_exists(pending) and not ShaderWarmup.start_record(pending)["pass"],
		"a start writes its record as it begins, outside the pass")
	warmup.start_settled(true, 1000)
	warmup.start_settled(true, 1000 + ShaderWarmup.STABLE_MS - 1)
	var left: Dictionary = ShaderWarmup.start_record(pending)
	check(FileAccess.file_exists(pending) and not left.is_empty()
		and int(SafeStart.next_step(left, SafeStart.NONE, SafeStart.AUTO)["step"]) == SafeStart.MINIMUM,
		"a death between loading finished and the stable mark is recorded: the file is still there for the next start")
	warmup.start_settled(false, 1000 + ShaderWarmup.STABLE_MS)
	check(FileAccess.file_exists(pending), "nor is the start clean while the land bake still draws its first chunks")
	warmup.start_settled(true, 1000 + ShaderWarmup.STABLE_MS)
	check(not FileAccess.file_exists(pending), "a start stable for its time with the land baked clears it")
	root.remove_child(warmup)
	warmup.free()
	warmup = watched(pending, verdicts, key)
	root.remove_child(warmup)
	check(not FileAccess.file_exists(pending), "a run that ends by itself before it settled clears it too")
	warmup.free()


func watched(pending: String, verdicts: String, key: String) -> ShaderWarmup:
	var warmup := ShaderWarmup.new()
	warmup.shipped_path = ""
	warmup.record_path = ""
	warmup.pending_path = pending
	warmup.verdicts_path = verdicts
	warmup.sentinel_key = key
	warmup.device_facts = {"method": "mobile", "vendor": "AMD", "adapter": "Radeon", "driver": "1.2 abc"}
	root.add_child(warmup)
	warmup.begin(true)
	return warmup
