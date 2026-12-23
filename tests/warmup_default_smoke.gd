# tier: fast
extends "res://tests/test_support.gd"

# Where the shader warm-up runs by default and how (ShaderWarmup.default_on(), default_hold(), default_chunk(),
# forced_by(); docs/current/world-streaming.md, "Start-up, renderers and the shader warm-up"): on Mobile and on Forward+ on every adapter; on an Intel one (since 2026-10-09)
# with the hidden hold and the pipeline cache's chunk at 64 MB; never on
# Compatibility; and the flags say otherwise. The pass is a stage of the start record (StartLadder; its rules are
# tests/start_ladder_smoke.gd's). The line's verdict (verdict_words()): a cold pass whose frames were mostly a second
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
	stage()
	verdict()
	print("warmup default smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

## The modes of the candidate (docs/current/world-streaming.md, "Start-up, renderers and the shader warm-up"; ShaderWarmup.modes_by()): nothing said is today's on every
## adapter, each flag sets its own, and a value that is none of a flag's leaves the default and says so.
func modes() -> void:
	for arguments: PackedStringArray in [PackedStringArray(), PackedStringArray(["--map=x", "--warm-up=on", "--warm-trace"])]:
		var plain: Dictionary = ShaderWarmup.modes_by(arguments)
		check(plain["hold"] == ShaderWarmup.Hold.BLIND and plain["pass"] == ShaderWarmup.Pass.BACKGROUND
			and not plain["free_early"] and plain["chunk_mb"] < 0.0 and (plain["said"] as PackedStringArray).is_empty(),
			"nothing said: the blind hold, the background pass, the view freed late, the project's chunk")
	var warmup := ShaderWarmup.new()
	check(warmup.modes_default() and warmup.hold == ShaderWarmup.Hold.BLIND and warmup.pass_mode == ShaderWarmup.Pass.BACKGROUND
		and warmup.graphics_extra().is_empty(), "a warm-up made with no flag has the defaults and adds nothing to the log's line")
	check(warmup.flags() == "warm-up=on hold=blind pass=background", "its modes in words: %s" % warmup.flags())
	GraphicsSettings.hold(GraphicsSettings.WARM_KEY, "off")
	check(warmup.flags() == "warm-up=off hold=blind pass=background", "flags reflects live warm_up=off: %s" % warmup.flags())
	check(ShaderWarmup.skip_line("") == "Shader warm-up: skipped (warm-up=off).", "skip line names warm-up=off: %s" % ShaderWarmup.skip_line(""))
	warmup.forced = "on"
	check(warmup.flags() == "warm-up=on hold=blind pass=background", "CLI forced overrides live warm_up: %s" % warmup.flags())
	warmup.forced = ""
	GraphicsSettings.hold(GraphicsSettings.WARM_KEY, "on")
	check(warmup.flags() == "warm-up=on hold=blind pass=background", "flags reflects live warm_up=on: %s" % warmup.flags())
	GraphicsSettings.release_hold(GraphicsSettings.WARM_KEY)
	check(ShaderWarmup.skip_line("off", "on") == "Shader warm-up: skipped (warm-up=off).", "skip line names forced off")
	var all: Dictionary = ShaderWarmup.modes_by(PackedStringArray(["--warm-hold=hidden", "--warm-free-view=early",
		"--pipeline-cache-chunk=64", "--warm-pass=background"]))
	check(all["hold"] == ShaderWarmup.Hold.HIDDEN and all["pass"] == ShaderWarmup.Pass.BACKGROUND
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
	var bad: Dictionary = ShaderWarmup.modes_by(PackedStringArray(["--warm-hold=dark", "--warm-pass=fast",
		"--warm-free-view=never", "--pipeline-cache-chunk=lots"]))
	check(bad["hold"] == ShaderWarmup.Hold.BLIND and bad["pass"] == ShaderWarmup.Pass.BACKGROUND
		and not bad["free_early"] and bad["chunk_mb"] < 0.0, "a value that is none of a flag's leaves its default")
	check((bad["said"] as PackedStringArray).size() == 4, "and each is said: %s" % [bad["said"]])
	check(ShaderWarmup.modes_by(PackedStringArray(["--pipeline-cache-chunk=-1"]))["chunk_mb"] < 0.0, "nor a chunk under 0")
	# The adapter's defaults under the flags (adopt(), which StartupWatch calls for this machine's): on Intel the
	# hidden hold and the chunk of 64 MB are the default, said by neither the log's line nor the summary; each flag
	# still overrides its own.
	var intel := ShaderWarmup.new()
	intel.adopt("mobile", "Intel", "Intel(R) Graphics (ARL)", PackedStringArray(["--map=x"]))
	check(intel.hold == ShaderWarmup.Hold.HIDDEN and is_equal_approx(intel.chunk_mb, 64.0) and intel.modes_default()
		and intel.graphics_extra().is_empty(), "on Intel with no flag: the hidden hold, the chunk 64 MB, and that is the default")
	check(intel.flags() == "warm-up=on hold=hidden pass=background chunk=64", "its modes in words: %s" % intel.flags())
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

func stage() -> void:
	var record: String = test_path("warmup-default-ladder.json")
	var cfg: String = test_path("warmup-default-ladder.cfg")
	var key: String = ShaderWarmup.device_key("mobile", "Intel", "Intel(R) Graphics (ARL)", "1.4.335 abc")
	var facts: Dictionary = {"method": "mobile", "vendor": "Intel", "adapter": "Intel(R) Graphics (ARL)", "driver": "1.4.335 abc"}
	StartLadder.watch({"adapter": facts["adapter"], "method": "mobile", "time": "t0"}, cfg, record)
	var warmup := ShaderWarmup.new()
	warmup.shipped_path = ""
	warmup.ladder_path = record
	warmup.sentinel_key = key
	warmup.device_facts = facts
	root.add_child(warmup)
	warmup.begin(true)
	var open: Dictionary = StartLadder.read(record)["open"]
	check(StartLadder.stage_stopped(open) == StartLadder.WARM_PASS and str(open.get("device", "")) == key
		and open["settings"]["warm"] == StartLadder.WARM_ON
		and warmup.graphics_extra() == {"cache_check": warmup.cache_evidence} and warmup.cache_evidence["background"],
		"a pass begun enters its stage with the warm-up on: %s" % [open])
	root.remove_child(warmup)
	check(not StartLadder.unfinished(record), "and a run that ends by itself closes the record")
	warmup.free()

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
	var cap: int = ShaderWarmup.SET_CAP_MS
	var held := true
	for step: int in 8:
		held = held and not warmup.stalled((step + 1) * (cap - 1), Vector2i(step, 0))
	check(held, "a pass that keeps moving is never cut off, however long it takes")
	check(not warmup.stalled(8 * (cap - 1) + cap, Vector2i(7, 0)) and warmup.stalled(8 * (cap - 1) + cap + 1, Vector2i(7, 0)),
		"one that stands still is let go after the cap")
	warmup.cold = false
	check(warmup.verdict_words() == "from the caches", "and a warm one is from the caches whatever its frames")
	warmup.free()
