# tier: fast
extends "res://tests/test_support.gd"

# Where the shader warm-up runs by default and how (ShaderWarmup.default_on(), default_hold(), default_chunk(),
# forced_by(); docs/current/world-streaming.md, "Start-up, renderers and the shader warm-up"): on Mobile and on Forward+ on every adapter; on an Intel one (since 2026-10-09)
# with the hidden hold and the pipeline cache's chunk at 64 MB; never on
# Compatibility; and the flags say otherwise. The sentinel
# (sentinel_start(), sentinel_passed()): a start that died in the pass is tried again, two in a row switch the pass
# off on that adapter and driver. The line's verdict (verdict_words()): a cold pass whose frames were mostly a second
# long (a window out of sight, FIX.190 follow-up) says so instead of "compiled". The adapter is given by hand: no
# renderer is needed.
#
#   ./run.sh --headless --script tests/warmup_default_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	# The ThinkPad's adapter, as Mesa names it, and the forms Intel's own drivers use.
	for adapter: Array in [["Intel", "Mesa Intel(R) Graphics (ARL)"], ["Intel Open Source Technology Center", "Mesa Intel(R) UHD Graphics 620 (KBL GT2)"],
			["Intel Corporation", "Intel(R) Arc(tm) A770 Graphics"], ["", "Intel(R) Iris(R) Xe Graphics"], ["INTEL", "unknown"]]:
		for method: String in ["mobile", "forward_plus"]:
			check(ShaderWarmup.default_on(method, adapter[0], adapter[1]),
				"on by default on Intel (%s / %s) on %s" % [adapter[0], adapter[1], method])
			check(ShaderWarmup.default_hold(method, adapter[0], adapter[1]) == ShaderWarmup.Hold.HIDDEN
				and is_equal_approx(ShaderWarmup.default_chunk(method, adapter[0], adapter[1]), 64.0),
				"on Intel (%s / %s) on %s the hold is hidden and the chunk 64 MB by default" % [adapter[0], adapter[1], method])
	# Everything else: on, on both RenderingDevice renderers.
	for adapter: Array in [["NVIDIA", "NVIDIA GeForce RTX 3060 Ti"], ["AMD", "AMD Radeon RX 6600 (RADV NAVI23)"],
			["Apple", "Apple M2"], ["", "llvmpipe (LLVM 17.0.6, 256 bits)"], ["", ""]]:
		for method: String in ["mobile", "forward_plus"]:
			check(ShaderWarmup.default_on(method, adapter[0], adapter[1]),
				"on by default on %s / %s on %s" % [adapter[0], adapter[1], method])
			check(ShaderWarmup.default_hold(method, adapter[0], adapter[1]) == ShaderWarmup.Hold.BLIND
				and ShaderWarmup.default_chunk(method, adapter[0], adapter[1]) < 0.0,
				"and there the hold is blind and the chunk the project's, as it was (%s / %s on %s)" % [adapter[0], adapter[1], method])
	# The Compatibility renderer has MapLighting's own pass, whatever the card.
	check(not ShaderWarmup.default_on("gl_compatibility", "NVIDIA", "NVIDIA GeForce RTX 3060 Ti"), "never on Compatibility")
	check(not ShaderWarmup.default_on("gl_compatibility", "Intel", "Mesa Intel(R) Graphics (ARL)")
		and ShaderWarmup.default_hold("gl_compatibility", "Intel", "Mesa Intel(R) Graphics (ARL)") == ShaderWarmup.Hold.BLIND
		and ShaderWarmup.default_chunk("gl_compatibility", "Intel", "Mesa Intel(R) Graphics (ARL)") < 0.0, "on Intel neither")
	check(not ShaderWarmup.default_on("", "NVIDIA", "x"), "nor with no renderer named")
	# The command line decides over the default, the first word of it that names the warm-up.
	check(ShaderWarmup.forced_by(PackedStringArray(["--map=x", "--warm-up=on"])) == "on", "--warm-up=on forces it on")
	check(ShaderWarmup.forced_by(PackedStringArray(["--warm-up=off", "--warm-up=on"])) == "off", "--warm-up=off forces it off, the first said")
	check(ShaderWarmup.forced_by(PackedStringArray(["--map=x"])).is_empty() and ShaderWarmup.forced_by(PackedStringArray()).is_empty(),
		"and nothing said leaves the default")
	# Headless nothing is drawn: wanted() is false whatever the adapter or the default.
	check(not ShaderWarmup.wanted(), "headless, the warm-up is not wanted")
	modes()
	sentinel()
	verdict()
	print("warmup default smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

## The modes of the candidate (docs/current/world-streaming.md, "Start-up, renderers and the shader warm-up"; ShaderWarmup.modes_by()): nothing said is today's on every
## adapter, each flag sets its own, and a value that is none of a flag's leaves the default and says so.
func modes() -> void:
	for arguments: PackedStringArray in [PackedStringArray(), PackedStringArray(["--map=x", "--warm-up=on", "--warm-trace"])]:
		var plain: Dictionary = ShaderWarmup.modes_by(arguments)
		check(plain["hold"] == ShaderWarmup.Hold.BLIND and plain["pass"] == ShaderWarmup.Pass.BACKGROUND and is_zero_approx(plain["scale"])
			and not plain["free_early"] and plain["chunk_mb"] < 0.0 and (plain["said"] as PackedStringArray).is_empty(),
			"nothing said: the blind hold, the background pass, no scale, the view freed late, the project's chunk")
	var warmup := ShaderWarmup.new()
	check(warmup.modes_default() and warmup.hold == ShaderWarmup.Hold.BLIND and warmup.pass_mode == ShaderWarmup.Pass.BACKGROUND
		and warmup.graphics_extra().is_empty(), "a warm-up made with no flag has the defaults and adds nothing to the log's line")
	check(warmup.flags() == "warm-up=default hold=blind pass=background", "its modes in words: %s" % warmup.flags())
	var all: Dictionary = ShaderWarmup.modes_by(PackedStringArray(["--warm-hold=hidden", "--warm-scale=0.25", "--warm-free-view=early",
		"--pipeline-cache-chunk=64", "--warm-pass=background"]))
	check(all["hold"] == ShaderWarmup.Hold.HIDDEN and all["pass"] == ShaderWarmup.Pass.BACKGROUND and is_equal_approx(all["scale"], 0.25)
		and all["free_early"] and is_equal_approx(all["chunk_mb"], 64.0) and (all["said"] as PackedStringArray).is_empty(),
		"each flag sets its mode")
	check(ShaderWarmup.modes_by(PackedStringArray(["--warm-hold=none"]))["hold"] == ShaderWarmup.Hold.NONE
		and ShaderWarmup.modes_by(PackedStringArray(["--warm-hold=blind"]))["hold"] == ShaderWarmup.Hold.BLIND
		and not ShaderWarmup.modes_by(PackedStringArray(["--warm-free-view=late"]))["free_early"]
		and is_equal_approx(ShaderWarmup.modes_by(PackedStringArray(["--pipeline-cache-chunk=0.25"]))["chunk_mb"], 0.25),
		"the other values of the flags")
	# The plain pass compiles nothing behind the view's back: no hold after it, said only where another was asked for.
	var plain_pass: Dictionary = ShaderWarmup.modes_by(PackedStringArray(["--warm-pass=plain"]))
	check(plain_pass["pass"] == ShaderWarmup.Pass.PLAIN and plain_pass["hold"] == ShaderWarmup.Hold.NONE
		and (plain_pass["said"] as PackedStringArray).is_empty(), "the plain pass has no hold")
	var both: Dictionary = ShaderWarmup.modes_by(PackedStringArray(["--warm-pass=plain", "--warm-hold=hidden"]))
	check(both["hold"] == ShaderWarmup.Hold.NONE and (both["said"] as PackedStringArray).size() == 1, "and says so where one was asked for")
	var bad: Dictionary = ShaderWarmup.modes_by(PackedStringArray(["--warm-hold=dark", "--warm-pass=fast", "--warm-scale=7",
		"--warm-free-view=never", "--pipeline-cache-chunk=lots"]))
	check(bad["hold"] == ShaderWarmup.Hold.BLIND and bad["pass"] == ShaderWarmup.Pass.BACKGROUND and is_zero_approx(bad["scale"])
		and not bad["free_early"] and bad["chunk_mb"] < 0.0, "a value that is none of a flag's leaves its default")
	check((bad["said"] as PackedStringArray).size() == 5, "and each is said: %s" % [bad["said"]])
	check(is_zero_approx(ShaderWarmup.modes_by(PackedStringArray(["--warm-scale=0"]))["scale"])
		and ShaderWarmup.modes_by(PackedStringArray(["--pipeline-cache-chunk=-1"]))["chunk_mb"] < 0.0, "nor a scale of 0 or a chunk under 0")
	# The adapter's defaults under the flags (adopt(), which StartupWatch calls for this machine's): on Intel the
	# hidden hold and the chunk of 64 MB are the default, said by neither the log's line nor the summary; each flag
	# still overrides its own.
	var intel := ShaderWarmup.new()
	intel.adopt("mobile", "Intel", "Intel(R) Graphics (ARL)", PackedStringArray(["--map=x"]))
	check(intel.hold == ShaderWarmup.Hold.HIDDEN and is_equal_approx(intel.chunk_mb, 64.0) and intel.modes_default()
		and intel.graphics_extra().is_empty(), "on Intel with no flag: the hidden hold, the chunk 64 MB, and that is the default")
	check(intel.flags() == "warm-up=default hold=hidden pass=background chunk=64", "its modes in words: %s" % intel.flags())
	intel.adopt("mobile", "Intel", "Intel(R) Graphics (ARL)", PackedStringArray(["--warm-hold=blind", "--pipeline-cache-chunk=0.25"]))
	check(intel.hold == ShaderWarmup.Hold.BLIND and is_equal_approx(intel.chunk_mb, 0.25) and not intel.modes_default()
		and str(intel.graphics_extra().get("warm_flags", "")).contains("hold=blind"), "the flags override the adapter's defaults, and the log's line says so")
	intel.adopt("mobile", "Intel", "Intel(R) Graphics (ARL)", PackedStringArray(["--warm-hold=none"]))
	check(intel.hold == ShaderWarmup.Hold.NONE and is_equal_approx(intel.chunk_mb, 64.0), "one flag leaves the other default")
	intel.adopt("mobile", "Intel", "Intel(R) Graphics (ARL)", PackedStringArray(["--warm-pass=plain"]))
	check(intel.pass_mode == ShaderWarmup.Pass.PLAIN and intel.hold == ShaderWarmup.Hold.NONE, "the plain pass has no hold there either")
	var bad_there: Dictionary = ShaderWarmup.modes_by(PackedStringArray(["--warm-hold=dark"]), ShaderWarmup.Hold.HIDDEN, 64.0)
	check(bad_there["hold"] == ShaderWarmup.Hold.HIDDEN and str(bad_there["said"][0]).contains("hidden, the default"),
		"a value that is none of the flag's leaves the adapter's default: %s" % [bad_there["said"]])
	intel.free()
	var other_card := ShaderWarmup.new()
	other_card.adopt("mobile", "NVIDIA", "NVIDIA GeForce RTX 3060 Ti", PackedStringArray())
	check(other_card.hold == ShaderWarmup.Hold.BLIND and other_card.chunk_mb < 0.0 and other_card.modes_default(),
		"on another card with no flag: the blind hold and the project's chunk, as it was")
	other_card.free()
	# The chunk: set for the start, the project's own back after it; nothing touched where the flag is not given.
	var own: Variant = ProjectSettings.get_setting(ShaderWarmup.CHUNK_SETTING)
	warmup.raise_chunk()
	check(ProjectSettings.get_setting(ShaderWarmup.CHUNK_SETTING) == own, "with no --pipeline-cache-chunk the project's chunk is left alone (%s)" % str(own))
	warmup.chunk_mb = 64.0
	warmup.raise_chunk()
	warmup.raise_chunk()
	check(is_equal_approx(float(ProjectSettings.get_setting(ShaderWarmup.CHUNK_SETTING)), 64.0), "with it the chunk is the flag's for the start")
	check(str(warmup.graphics_extra().get("warm_flags", "")).ends_with("chunk=64"), "and the log's line names it: %s" % [warmup.graphics_extra()])
	warmup.restore_chunk()
	warmup.restore_chunk()
	check(ProjectSettings.get_setting(ShaderWarmup.CHUNK_SETTING) == own, "and the project's own is put back")
	warmup.free()

## The sentinel (ShaderWarmup.sentinel_start(), sentinel_passed()), in a folder of its own.
func sentinel() -> void:
	var folder: String = "user://warmup_default_smoke-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var pending: String = folder + "/warm_up.pending"
	var verdicts: String = folder + "/warm_up.json"
	var key: String = ShaderWarmup.device_key("mobile", "Intel", "Intel(R) Graphics (ARL)", "1.4.335 abc")
	var newer: String = ShaderWarmup.device_key("mobile", "Intel", "Intel(R) Graphics (ARL)", "1.4.335 def")
	var facts: Dictionary = {"method": "mobile", "vendor": "Intel", "adapter": "Intel(R) Graphics (ARL)", "driver": "1.4.335 abc"}
	# A first start: allowed, and the pending file is to be written as the pass begins.
	var first: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, key, "", "t0")
	check(first["allowed"] and not first["died"] and not first["recorded"] and first["pending_wanted"] and str(first["note"]).is_empty(),
		"a first start: the pass may run, and the pending file is written as it begins")
	ShaderWarmup.write_pending(pending, key, facts, "warm-up=default hold=blind pass=background", "t0")
	var written: Variant = JSON.parse_string(FileAccess.get_file_as_string(pending))
	check(written is Dictionary and written["key"] == key and written["vendor"] == "Intel" and written["driver"] == "1.4.335 abc"
		and written["method"] == "mobile" and written["flags"] == "warm-up=default hold=blind pass=background" and written["time"] == "t0",
		"the pending file has the adapter, the driver, the renderer, the flags and the time")
	# It went through: the file goes, the device is known as gone through, and the next start writes none ahead.
	ShaderWarmup.sentinel_passed(pending, verdicts, key)
	var second: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, key, "", "t1")
	check(not FileAccess.file_exists(pending) and second["allowed"] and not second["pending_wanted"],
		"a pass gone through: the pending file is removed, and the next start writes one only if its pass is cold")
	# A start that died (or was killed, or crashed of something else): the file is still there. Once is tried again.
	check(ShaderWarmup.DEATHS_MOST == 2, "two deaths in a row switch the pass off (this test's steps are written for 2)")
	ShaderWarmup.write_pending(pending, key, facts, "warm-up=default hold=hidden pass=background chunk=64", "t1")
	var after_death: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, key, "", "t2")
	check(after_death["died"] and after_death["allowed"] and not after_death["recorded"] and after_death["pending_wanted"]
		and int(after_death["deaths"]) == 1 and str(after_death["note"]).contains("died") and str(after_death["note"]).contains("hold=hidden")
		and str(after_death["note"]).contains("tried again"),
		"pending found once: the pass is tried again, with the pending file, and the start says why: %s" % after_death["note"])
	var record: Dictionary = ShaderWarmup.read_verdicts(verdicts)
	check(not FileAccess.file_exists(pending) and (record["failed"] as Dictionary).has(key) and not key in (record["ok"] as Array)
		and str(record["failed"][key]["flags"]).contains("hold=hidden") and record["failed"][key]["started"] == "t1"
		and int(record["failed"][key]["deaths"]) == 1,
		"and it is counted with its flags, the pending file removed")
	# The retry goes through from the caches (what the dead start compiled is there): the file goes, the count stays,
	# since only cold starts ever hung; the next start writes the file as it begins.
	ShaderWarmup.write_pending(pending, key, facts, "warm-up=default hold=hidden pass=background chunk=64", "t2")
	ShaderWarmup.sentinel_passed(pending, verdicts, key, false)
	var after_warm: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, key, "", "t3")
	check(not FileAccess.file_exists(pending) and after_warm["allowed"] and not after_warm["died"] and int(after_warm["deaths"]) == 1
		and after_warm["pending_wanted"] and str(after_warm["note"]).is_empty(),
		"a pass from the caches gone through after a death leaves the count, and says nothing")
	# The retry goes through cold: the count is cleared, and a death after it is the first again.
	ShaderWarmup.write_pending(pending, key, facts, "warm-up=default hold=hidden pass=background chunk=64", "t3")
	ShaderWarmup.sentinel_passed(pending, verdicts, key, true)
	record = ShaderWarmup.read_verdicts(verdicts)
	check(not (record["failed"] as Dictionary).has(key) and key in (record["ok"] as Array), "a cold pass gone through clears the count")
	ShaderWarmup.write_pending(pending, key, facts, "warm-up=default hold=hidden pass=background chunk=64", "t4")
	var first_again: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, key, "", "t5")
	check(first_again["died"] and first_again["allowed"] and int(first_again["deaths"]) == 1, "so a death after it is the first again, and tried again")
	# The second in a row: off, and so are the starts after it with no pending file.
	ShaderWarmup.write_pending(pending, key, facts, "warm-up=default hold=hidden pass=background chunk=64", "t5")
	var second_death: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, key, "", "t6")
	check(second_death["died"] and not second_death["allowed"] and second_death["recorded"] and not second_death["pending_wanted"]
		and int(second_death["deaths"]) == 2 and str(second_death["note"]).contains("second in a row") and str(second_death["note"]).contains("--warm-up=on"),
		"the second death in a row: this start runs without the pass and says why: %s" % second_death["note"])
	check(not FileAccess.file_exists(pending) and int(ShaderWarmup.read_verdicts(verdicts)["failed"][key]["deaths"]) == 2
		and ShaderWarmup.read_verdicts(verdicts)["failed"][key]["started"] == "t5", "and it is recorded, the pending file removed")
	var later: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, key, "", "t7")
	check(not later["died"] and later["recorded"] and not later["allowed"] and str(later["note"]).contains("2 starts in a row"),
		"the same adapter and driver later: off, with no pending file needed: %s" % later["note"])
	check(not ShaderWarmup.sentinel_start(pending, verdicts, key, "off", "t7")["allowed"], "and with --warm-up=off")
	# A day later (FIX.581): one try, then off again (the entry's dates are real ones here, then put back).
	var kept: Dictionary = ShaderWarmup.read_verdicts(verdicts)
	var dated: Dictionary = ShaderWarmup.read_verdicts(verdicts)
	dated["failed"][key]["found"] = "2026-11-20T12:38:05"
	ShaderWarmup.write_verdicts(verdicts, dated)
	var soon: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, key, "", "2026-11-20T20:00:00")
	var day: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, key, "", "2026-11-21T13:00:00")
	check(not soon["allowed"] and day["allowed"] and day["recorded"] and str(day["note"]).contains("tried again, 24 h"),
		"off for %d h after the last death, then tried again: %s" % [ShaderWarmup.RETRY_HOURS, day["note"]])
	ShaderWarmup.write_verdicts(verdicts, kept)
	# A changed driver, or another renderer: tried again.
	var changed: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, newer, "", "t8")
	check(changed["allowed"] and not changed["recorded"] and changed["pending_wanted"] and str(changed["note"]).is_empty(),
		"a changed driver: on again, the pending file written as the pass begins")
	check(ShaderWarmup.sentinel_start(pending, verdicts, ShaderWarmup.device_key("forward_plus", "Intel", "Intel(R) Graphics (ARL)", "1.4.335 abc"), "", "t8")["allowed"],
		"and so on another renderer")
	# --warm-up=on overrides the record and still writes the pending file; gone through from the caches it leaves the
	# record, and the default stays off.
	var over: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, key, "on", "t9")
	check(over["allowed"] and over["recorded"] and over["pending_wanted"] and str(over["note"]).contains("--warm-up=on runs it"),
		"--warm-up=on overrides the record and still writes the pending file: %s" % over["note"])
	ShaderWarmup.write_pending(pending, key, facts, "warm-up=on hold=none pass=background", "t9")
	ShaderWarmup.sentinel_passed(pending, verdicts, key, false)
	check(not FileAccess.file_exists(pending) and not ShaderWarmup.sentinel_start(pending, verdicts, key, "", "t10")["allowed"],
		"a forced start gone through from the caches removes its file and leaves the default off")
	# Forced, and it dies again: found by the next start, forced or not, and counted on.
	ShaderWarmup.write_pending(pending, key, facts, "warm-up=on hold=blind pass=background", "t10")
	var forced_again: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, key, "on", "t11")
	check(forced_again["died"] and forced_again["allowed"] and forced_again["pending_wanted"] and int(forced_again["deaths"]) == 3
		and str(ShaderWarmup.read_verdicts(verdicts)["failed"][key]["flags"]).contains("hold=blind"),
		"a forced start that died is recorded with its own flags, and --warm-up=on still runs")
	# Forced, cold, and gone through: the very thing that died went through, so the row is over and the default is on.
	ShaderWarmup.write_pending(pending, key, facts, "warm-up=on hold=hidden pass=background", "t11")
	ShaderWarmup.sentinel_passed(pending, verdicts, key, true)
	var cleared: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, key, "", "t12")
	check(cleared["allowed"] and not cleared["recorded"] and int(cleared["deaths"]) == 0 and not cleared["pending_wanted"],
		"a forced cold pass gone through clears the record: the default is on again")
	# An entry of the candidate's (no count) is one death.
	ShaderWarmup.write_verdicts(verdicts, {"ok": [], "failed": {key: {"flags": "x", "started": "t0", "found": "t1"}}})
	check(int(ShaderWarmup.sentinel_start(pending, verdicts, key, "", "t13")["deaths"]) == 1
		and ShaderWarmup.sentinel_start(pending, verdicts, key, "", "t13")["allowed"], "an entry with no count is one death: tried again")
	# A death on a first start of a driver, found after the driver changed again: counted for that driver, and the
	# pass runs on this one.
	ShaderWarmup.write_pending(pending, newer, facts, "warm-up=default hold=hidden pass=background chunk=64", "t14")
	var other: String = ShaderWarmup.device_key("mobile", "Intel", "Intel(R) Graphics (ARL)", "1.4.335 ghi")
	var moved: Dictionary = ShaderWarmup.sentinel_start(pending, verdicts, other, "", "t15")
	check(moved["died"] and moved["allowed"] and not moved["recorded"] and int(moved["deaths"]) == 0
		and int(ShaderWarmup.read_verdicts(verdicts)["failed"][newer]["deaths"]) == 1 and str(moved["note"]).contains("another adapter or driver"),
		"pending left by another driver: counted for that driver, the pass runs on this one: %s" % moved["note"])
	# The warm-up itself, on a device given by hand: begun, it writes the file; gone from the tree by itself, it removes it.
	var warmup := ShaderWarmup.new()
	warmup.shipped_path = ""
	warmup.record_path = ""
	warmup.pending_path = pending
	warmup.verdicts_path = verdicts
	warmup.sentinel_key = other
	warmup.device_facts = facts
	root.add_child(warmup)
	warmup.begin(true)
	check(FileAccess.file_exists(pending) and warmup.graphics_extra().is_empty(), "a pass begun on a device not known as gone through writes the pending file")
	root.remove_child(warmup)
	check(not FileAccess.file_exists(pending), "and a run that ends by itself removes it")
	warmup.free()
	var found := ShaderWarmup.new()
	found.shipped_path = ""
	found.record_path = ""
	found.pending_path = pending
	found.verdicts_path = verdicts
	found.sentinel_key = key
	found.device_facts = facts
	ShaderWarmup.write_pending(pending, key, facts, "warm-up=default hold=hidden pass=background chunk=64", "t16")
	root.add_child(found)
	found.begin(true)
	check(str(found.graphics_extra().get("warm_sentinel", "")).contains("died") and found.begun and not bool(found.sentinel["allowed"]),
		"what the sentinel found (the second death here) is in the log's graphics line: %s" % [found.graphics_extra()])
	root.remove_child(found)
	found.free()
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(folder + "/" + name))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))

func verdict() -> void:
	var warmup := ShaderWarmup.new()
	check(warmup.verdict_words() == "from the caches", "a warm pass is from the caches")
	warmup.cold = true
	warmup.set_frames = 150
	warmup.out_of_sight_frames = 20
	check(warmup.verdict_words() == "compiled", "a cold pass with a few second-long frames compiled")
	warmup.out_of_sight_frames = 140
	check(warmup.verdict_words().contains("140 of 150 frames a second long: the window was out of sight"),
		"one held to a frame a second says the window was out of sight: %s" % warmup.verdict_words())
	warmup.cold = false
	check(warmup.verdict_words() == "from the caches", "and a warm one is from the caches whatever its frames")
	warmup.free()
