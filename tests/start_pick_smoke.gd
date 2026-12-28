# tier: fast
extends "res://tests/test_support.gd"

const MAC: String = "AMD Radeon Pro 5300M"
const MAC_OPENGL: String = "AMD Radeon Pro 5300M OpenGL Engine"
const GB: int = 1024

var failed: bool = false
var path: String = test_path("start-pick.cfg")
var verdicts: String = test_path("start-pick-verdicts.json")
var rules: Dictionary = StartPick.table()
var presets: Array = GraphicsSettings.PRESETS.keys()
var mac: Dictionary = StartPick.machine(MAC, "discrete", 16 * GB, "macOS")


func run() -> void:
	check_table()
	check_tiers()
	check_bar_mac()
	check_machines()
	check_capacity()
	check_first_start()
	check_players_choice()
	check_off_key()
	check_later_starts()
	check_clean_start()
	for file: String in [path, verdicts]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("start_pick_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func fresh() -> void:
	for file: String in [path, verdicts]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))


func text() -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func cost(preset: String) -> int:
	return presets.find(preset)


func sane(found: Dictionary) -> bool:
	return str(found["renderer"]) in RendererChoice.METHODS and cost(str(found["preset"])) >= 0 and not str(found["row"]).is_empty()


func check_table() -> void:
	var listed: Array = rules["rules"]
	check(not listed.is_empty(), "the shipped table is read")
	var ids: Array[String] = []
	for row: Dictionary in listed:
		var id: String = str(row.get("id", ""))
		check(StartPick.valid(row), "row %s names a tier, a renderer and a preset that exist, and at least one condition it can read" % id)
		check(not id in ids and id != StartPick.OFF, "row %s has an id of its own" % id)
		check(not str(row.get("why", "")).is_empty(), "row %s says why in words" % id)
		check(not row.has("warm_up"), "row %s leaves the shader warm-up on: only the launcher turns it off" % id)
		ids.append(id)
		if str(row.get("tier", "")) == "strong":
			check(cost(str(row["preset"])) == presets.size() - 1, "strong row %s gives the top preset" % id)
		else:
			check(cost(str(row["preset"])) < presets.size() - 1, "row %s of a cautious tier never gives the top preset" % id)
	var otherwise: Dictionary = rules["otherwise"]
	check(StartPick.names_settings(otherwise) and not str(otherwise["id"]) in ids, "the row for a machine nothing matches names real settings")
	check(str(otherwise["renderer"]) == "forward_plus", "a machine nothing matches starts on Forward+ (ADR 0298)")
	check(cost(str(otherwise["preset"])) > 0 and cost(str(otherwise["preset"])) < presets.size() - 1,
		"on a middle preset: neither the lowest nor the top one")
	check(not StartPick.valid({"id": "x", "tier": "strong", "preset": "full", "renderer": "forward_plus"}),
		"a row with no condition is not a row")
	check(not StartPick.valid({"id": "x", "tier": "strong", "preset": "ultra", "renderer": "forward_plus", "kind": "discrete"})
		and not StartPick.valid({"id": "x", "tier": "strong", "preset": "full", "renderer": "vulkan", "kind": "discrete"})
		and not StartPick.valid({"id": "x", "tier": "best", "preset": "full", "renderer": "forward_plus", "kind": "discrete"})
		and not StartPick.valid({"id": "x", "tier": "strong", "preset": "full", "renderer": "forward_plus", "adapter": []})
		and not StartPick.valid({"id": "x", "tier": "strong", "preset": "full", "renderer": "forward_plus", "adapter": "rtx"})
		and not StartPick.valid({"id": "x", "tier": "strong", "preset": "full", "renderer": "forward_plus", "adapter": ["rtx", ""]}),
		"nor one naming a preset, a renderer or a tier that is none, or adapter names that cannot be read")
	check(str(StartPick.pick(mac, {})["row"]).is_empty() and str(StartPick.pick(mac, {"rules": [{"id": "x"}]})["row"]).is_empty(),
		"a table that cannot be read picks nothing")


func check_tiers() -> void:
	var strong: Dictionary = {"id": "strong-one", "tier": "strong", "adapter": ["card"], "preset": presets.back(), "renderer": "forward_plus"}
	var careful: Dictionary = {"id": "careful-one", "tier": "careful", "adapter": ["card"], "preset": presets[1], "renderer": "mobile"}
	var fragile: Dictionary = {"id": "fragile-one", "tier": "fragile", "adapter": ["card"], "preset": presets[0], "renderer": "mobile"}
	var seen: Dictionary = StartPick.machine("Some Card", "discrete", 64 * GB, "Linux")
	for order: Array in [[strong, careful, fragile], [fragile, strong, careful], [careful, fragile, strong]]:
		check(StartPick.pick(seen, {"rules": order})["row"] == "fragile-one", "a fragile row wins wherever it stands in the file")
	for order: Array in [[strong, careful], [careful, strong]]:
		check(StartPick.pick(seen, {"rules": order})["row"] == "careful-one", "a careful row wins over a strong one")
	check(StartPick.pick(seen, {"rules": [strong]})["row"] == "strong-one", "a strong row alone gives its preset")
	var twin: Dictionary = careful.duplicate()
	twin["id"] = "careful-two"
	check(StartPick.pick(seen, {"rules": [twin, careful]})["row"] == "careful-two", "inside a tier the first row in the file wins")
	var shipped: Array = (rules["rules"] as Array).duplicate()
	shipped.reverse()
	for name: String in [MAC, MAC_OPENGL]:
		var first: Dictionary = StartPick.pick(StartPick.machine(name + " RTX 4090", "discrete", 64 * GB, "macOS"), rules)
		var turned: Dictionary = StartPick.pick(StartPick.machine(name + " RTX 4090", "discrete", 64 * GB, "macOS"),
			{"rules": shipped, "otherwise": rules["otherwise"]})
		check(first["row"] == turned["row"] and cost(str(first["preset"])) == 0,
			"the shipped fragile row wins over a strong name on the same machine, in either file order")


func check_bar_mac() -> void:
	for name: String in [MAC, MAC_OPENGL]:
		for kind: String in ["", "discrete"]:
			for ram: int in [0, 16 * GB, 64 * GB]:
				var found: Dictionary = StartPick.pick(StartPick.machine(name, kind, ram, "macOS"), rules)
				check(found["preset"] == presets[0] and found["renderer"] == "mobile",
					"the bar Mac (%s, kind '%s', %d MB) comes up on the lowest preset and Mobile (ADR 0292): %s" % [name, kind, ram, found])


func check_machines() -> void:
	var top: int = presets.size() - 1
	for seen: Dictionary in [StartPick.machine("Intel(R) UHD Graphics 630", "integrated", 16 * GB, "Windows"),
			StartPick.machine("Intel(R) UHD Graphics 630", "", 16 * GB, "Windows"),
			StartPick.machine("Mesa Intel(R) Xe Graphics (TGL GT2)", "", 16 * GB, "Linux"),
			StartPick.machine("AMD Radeon(TM) Vega 8 Graphics", "", 16 * GB, "Windows"),
			StartPick.machine("A Chip Nobody Listed", "integrated", 32 * GB, "Linux")]:
		var found: Dictionary = StartPick.pick(seen, rules)
		check(sane(found) and found["renderer"] == "mobile" and cost(str(found["preset"])) < top,
			"an integrated chip, by its kind or by its name alone, gets Mobile and never the top preset: %s -> %s" % [seen, found])
	for name: String in ["NVIDIA GeForce RTX 4070", "NVIDIA GeForce RTX 3060 Laptop GPU", "AMD Radeon RX 7800 XT"]:
		for kind: String in ["", "discrete"]:
			var found: Dictionary = StartPick.pick(StartPick.machine(name, kind, 32 * GB, "Linux"), rules)
			check(sane(found) and found["renderer"] == "forward_plus" and cost(str(found["preset"])) == top,
				"a recent discrete card with plenty of memory gets the top preset on Forward+: %s -> %s" % [name, found])
		var tight: Dictionary = StartPick.pick(StartPick.machine(name, "discrete", 8 * GB - 300, "Linux"), rules)
		check(sane(tight) and cost(str(tight["preset"])) < top and cost(str(tight["preset"])) > 0,
			"the same card beside 8 GB of memory gets a middle preset: %s" % [tight])
		var blind: Dictionary = StartPick.pick(StartPick.machine(name, "discrete", 0, "Linux"), rules)
		check(cost(str(blind["preset"])) < top, "and with its memory unknown never the top one")
		var starved: Dictionary = StartPick.pick(StartPick.machine(name, "discrete", 4 * GB - 200, "Linux"), rules)
		check(sane(starved) and cost(str(starved["preset"])) <= cost(str(tight["preset"])),
			"with 4 GB of memory nothing above what 8 GB gets: %s" % [starved])
	var otherwise: Dictionary = rules["otherwise"]
	for seen: Dictionary in [StartPick.machine("Some Card Of 2031", "discrete", 16 * GB, "Linux"),
			StartPick.machine("Some Card Of 2031", "", 0, "Windows"), StartPick.machine("", "virtual", 8 * GB, "Linux")]:
		var found: Dictionary = StartPick.pick(seen, rules)
		check(found["row"] == otherwise["id"] and found["renderer"] == otherwise["renderer"] and found["preset"] == otherwise["preset"],
			"a machine no row matches gets the row for the unknown: %s -> %s" % [seen, found])
	var arc: Dictionary = StartPick.pick(StartPick.machine("Intel(R) Arc(TM) A770 Graphics", "", 32 * GB, "Windows"), rules)
	check(arc["row"] == otherwise["id"], "a card a row names as not its own (an Intel Arc is no built-in chip) is left to the other rows")
	check(str(StartPick.automatic(StartPick.machine("Some Card Of 2031", "", 16 * GB, "Linux"), rules)["renderer"]).is_empty(),
		"the game's own Auto decides nothing where it cannot see the adapter's kind")
	check(not StartPick.words(StartPick.pick(mac, rules)).is_empty() and StartPick.words(StartPick.NONE).is_empty(),
		"a pick has its one line of words, no pick has none")


func check_first_start() -> void:
	fresh()
	var found: Dictionary = StartPick.pick(mac, rules)
	check(StartPick.settle("auto", mac, path, rules, verdicts) == found["renderer"], "a first start holds the picked renderer")
	check(RendererChoice.configured_in(path) == found["renderer"]
		and GraphicsSettings.preset_of(GraphicsSettings.preset_rows(path)) == found["preset"]
		and GraphicsSettings.stored(StartPick.KEY, "", path) == found["row"],
		"the renderer and every row of the preset are written through their owners, and the row that matched is marked")
	var minimum: Dictionary = GraphicsSettings.PRESETS[presets[0]]
	check(GraphicsSettings.warm_up_in(path) == "on" and GraphicsSettings.land_detail_in(path) == minimum["land"]
		and GraphicsSettings.shadows_in(path) == minimum["shadows"] and is_equal_approx(RendererChoice.scale_in(path), float(minimum["scale"]))
		and RendererChoice.fps_in(path) == int(minimum["fps"]), "the bar Mac's file holds the lowest preset's rows, and the warm-up stays on")
	for seen: Dictionary in [StartPick.machine("Some Card Of 2031", "discrete", 16 * GB, "Linux"),
			StartPick.machine("Some Card Of 2031", "", 16 * GB, "Linux"),
			StartPick.machine("Intel(R) UHD Graphics 630", "", 8 * GB, "Windows")]:
		fresh()
		found = StartPick.pick(seen, rules)
		check(StartPick.settle("auto", seen, path, rules, verdicts) == found["renderer"]
			and GraphicsSettings.preset_of(GraphicsSettings.preset_rows(path)) == found["preset"],
			"any machine's first start gets its pick written: %s -> %s" % [seen, found])
	fresh()
	check(StartPick.settle("auto", mac, path, {}, verdicts) == RendererChoice.configured_in(path) and not text().is_empty(),
		"with no table handed in, the shipped one is read")
	fresh()
	check(StartPick.settle("auto", mac, path, {"rules": [{"id": "broken"}]}, verdicts) == "auto" and text().is_empty(),
		"a table that picks nothing writes nothing")


func check_players_choice() -> void:
	var picked: String = str(StartPick.pick(mac, rules)["renderer"])
	var other: String = "forward_plus" if picked != "forward_plus" else "mobile"
	fresh()
	check(StartPick.settle(other, mac, path, rules, verdicts) == other and text().is_empty(),
		"a renderer chosen under Game > Renderer is kept")
	fresh()
	RendererChoice.write(other, path)
	var before: String = text()
	check(StartPick.settle("auto", mac, path, rules, verdicts) == "auto" and text() == before,
		"a renderer set in the file that is not the pick's is the player's: kept, the file untouched")
	for write: Callable in [func() -> void: GraphicsSettings.write_land_detail("off", path), func() -> void: RendererChoice.write_fps(60, path),
			func() -> void: RendererChoice.write_scale(0.85, path), func() -> void: GraphicsSettings.write_shadows(false, path),
			func() -> void: GraphicsSettings.write_full_textures(false, path)]:
		fresh()
		write.call()
		before = text()
		check(StartPick.settle("auto", mac, path, rules, verdicts) == "auto" and text() == before,
			"a row the player wrote is kept and the file untouched")
	fresh()
	GraphicsSettings.write_warm_up("off", path)
	check(StartPick.settle("auto", mac, path, rules, verdicts) == picked and GraphicsSettings.warm_up_in(path) == "off",
		"the launcher's warm-up Off alone keeps no pick away, and the pick leaves it off")
	fresh()
	RendererChoice.write(picked, path)
	RendererChoice.write_fps(0, path, true)
	RendererChoice.write_scale(1.0, path, true)
	check(StartPick.settle("auto", mac, path, rules, verdicts) == picked and GraphicsSettings.stored(StartPick.KEY, "", path) != "",
		"what the game wrote by itself (its own renderer, cap and scale) is not a choice")


func check_off_key() -> void:
	fresh()
	GraphicsSettings.store(StartPick.KEY, StartPick.OFF, path)
	var before: String = text()
	check(StartPick.settle("auto", mac, path, rules, verdicts) == "auto" and text() == before,
		"adapter_rule = \"off\" under [indemma] turns the pick off")


func check_later_starts() -> void:
	fresh()
	var picked: String = StartPick.settle("auto", mac, path, rules, verdicts)
	var after: String = text()
	check(StartPick.settle("auto", mac, path, rules, verdicts) == picked and text() == after,
		"the next start holds the renderer and writes nothing")
	GraphicsSettings.write_land_detail("off", path)
	after = text()
	check(StartPick.settle("auto", mac, path, rules, verdicts) == picked and text() == after,
		"a row the player raised afterwards stays raised")
	var other: String = "forward_plus" if picked != "forward_plus" else "mobile"
	RendererChoice.write(other, path)
	after = text()
	check(StartPick.settle("auto", mac, path, rules, verdicts) == other and text() == after,
		"a renderer set afterwards, in the launcher or by hand, is held and not taken back")
	check(StartPick.settle("auto", StartPick.machine("Some Card Of 2031", "discrete", 64 * GB, "Linux"), path, rules, verdicts) == other
		and text() == after, "and a machine that changed does not get a second pick over it")


func check_clean_start() -> void:
	fresh()
	var found: Dictionary = StartLadder.read(verdicts)
	found["clean"] = [MAC]
	StartLadder.write(verdicts, found)
	check(StartLadder.clean_on(MAC_OPENGL, verdicts) and not StartLadder.clean_on("Some Card Of 2031", verdicts)
		and not StartLadder.clean_on("", verdicts), "a clean start is on record for that card under either of its names, for no other")
	check(StartPick.settle("auto", mac, path, rules, verdicts) == "auto" and text().is_empty(),
		"a machine that already started cleanly gets no pick: the pick is the first start's")

func check_capacity() -> void:
	var fast: Dictionary = StartPick.machine("RTX 3060", "discrete", 32 * GB, "Linux", 4 * GB, 12)
	var slow: Dictionary = StartPick.machine("Radeon HD 7800", "discrete", 32 * GB, "Linux", 4 * GB, 12)
	check(StartPick.pick(fast, rules)["preset"] == "balanced" and StartPick.pick(slow, rules)["preset"] == "laptop", "same capacity, different GPU generation")
	for key: String in ["threads", "ram_mb"]:
		var weak: Dictionary = fast.duplicate()
		weak[key] = 4 if key == "threads" else 8 * GB
		check(StartPick.pick(weak, rules)["preset"] == "laptop", "limited %s lowers the 4 GiB pick" % key)
	fresh()
	var launch: Dictionary = StartPick.machine("RTX 3060", "", 32 * GB, "Linux", 0, 12)
	StartPick.settle("auto", launch, path, rules, verdicts)
	var mark: String = str(GraphicsSettings.stored(StartPick.KEY, "", path))
	check(GraphicsSettings.preset_of(GraphicsSettings.preset_rows(path)) == "full", "the launcher only knows the card family")
	StartPick.refine_preview(fast, mark, path, rules)
	check(GraphicsSettings.preset_of(GraphicsSettings.preset_rows(path)) == "balanced" and RendererChoice.configured_in(path) == "mobile", "the actual heap can lower an untouched first pick")
	fresh()
	StartPick.settle("auto", launch, path, rules, verdicts)
	GraphicsSettings.write_shadows(false, path)
	var manual: String = text()
	StartPick.refine_preview(fast, mark, path, rules)
	check(text() == manual, "a manual change survives an updated heap reading")

	fresh()
	StartPick.settle("auto", launch, path, rules, verdicts)
	var integrated: Dictionary = StartPick.machine("Intel UHD", "integrated", 16 * GB, "Linux", 0, 8)
	StartPick.refine_preview(integrated, mark, path, rules)
	check(GraphicsSettings.preset_of(GraphicsSettings.preset_rows(path)) == "laptop", "a different integrated GPU in the game can lower the launcher's untouched pick")
