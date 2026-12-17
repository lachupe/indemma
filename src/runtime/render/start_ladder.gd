class_name StartLadder
extends RefCounted

const RECORD: String = "user://start_record.json"
const VERSION: int = 1
const KEY: String = "safe_start"
const AUTO: String = "auto"
const OFF: String = "off"
const HELD_KEY: String = "safe_renderer"
const LAUNCH_ENV: String = "INDEMMA_START_ID"
const DIES_IN_ARGUMENT: String = "--start-dies-in="
const PRESET: String = "minimum"

const RENDERER: String = "renderer"
const WARM_PASS: String = "warm_pass"
const LAND_VARIANTS: String = "land_variants"
const LAND_DRAW: String = "land_draw"
const WORLD_FRAME: String = "world_frame"
const FIRST_MINUTE: String = "first_minute"
const STAGES: Array[String] = [RENDERER, WARM_PASS, LAND_VARIANTS, LAND_DRAW, WORLD_FRAME, FIRST_MINUTE]
const STAGE_WORDS: Dictionary[String, String] = {RENDERER: "while the renderer came up",
	WARM_PASS: "in the shader warm-up", LAND_VARIANTS: "while the land's shaders compiled",
	LAND_DRAW: "while the land was drawn into its textures", WORLD_FRAME: "before the world was shown",
	FIRST_MINUTE: "in its first minute"}

const BACK: String = "back"
const WARM_LIGHT: String = "warm_light"
const WARM_OFF: String = "warm_off"
const LAND_OFF: String = "land_off"
const MINIMUM: String = "minimum"
const MOBILE: String = "mobile"
const COMPATIBILITY: String = "compatibility"
const RUNGS: Array[String] = [BACK, WARM_LIGHT, WARM_OFF, LAND_OFF, MINIMUM, MOBILE, COMPATIBILITY]
const RUNG_WORDS: Dictionary[String, String] = {BACK: "the renderer that worked before", WARM_LIGHT: "the shader warm-up without its heavy shaders",
	WARM_OFF: "no shader warm-up", LAND_OFF: "Land detail off", MINIMUM: "the Minimum graphics preset",
	MOBILE: "the Mobile renderer", COMPATIBILITY: "the Compatibility renderer"}
const RUNG_METHODS: Dictionary[String, String] = {MOBILE: "mobile", COMPATIBILITY: "gl_compatibility"}
const FALLBACK: Array[String] = [MINIMUM, MOBILE, COMPATIBILITY]
const LADDERS: Dictionary[String, Array] = {
	RENDERER: [BACK, MOBILE, COMPATIBILITY],
	WARM_PASS: [WARM_LIGHT, WARM_OFF, MINIMUM, MOBILE, COMPATIBILITY],
	LAND_VARIANTS: [LAND_OFF, MINIMUM, MOBILE, COMPATIBILITY],
	LAND_DRAW: [LAND_OFF, MINIMUM, MOBILE, COMPATIBILITY],
	WORLD_FRAME: FALLBACK,
	FIRST_MINUTE: FALLBACK,
}

const WARM_FULL: String = "full"
const WARM_HELD_LIGHT: String = "light"
const WARM_NONE: String = "off"
const WARM_FORCED: String = "forced"
const WARM_WORDS: Array[String] = [WARM_FULL, WARM_HELD_LIGHT, WARM_NONE, WARM_FORCED]
const WARM_THROUGH: String = "through"
const WARM_DIED: String = "died"
const KEPT_MOST: int = 8
const STABLE_MS: int = 30000
const STABLE_MOST_MS: int = 180000
const LAND_TRIPS_MOST: int = 2
const BY_GAME: String = "game"
const BY_LAUNCHER: String = "launcher"
const BY_RESTART: String = "restart"
const NOT_NAMING: PackedStringArray = ["opengl", "engine", "vulkan", "metal", "graphics", "series", "ati", "amd",
	"technologies", "inc", "corporation", "tm", "r", "gpu"]


static func tokens(adapter_name: String) -> PackedStringArray:
	var out := PackedStringArray()
	var word: String = ""
	for character: String in adapter_name.to_lower() + " ":
		if character.unicode_at(0) < 128 and (character >= "a" and character <= "z" or character >= "0" and character <= "9"):
			word += character
			continue
		if not word.is_empty() and not word in NOT_NAMING and not word in out:
			out.append(word)
		word = ""
	return out


static func same_adapter(first: String, second: String) -> bool:
	var one: PackedStringArray = tokens(first)
	var two: PackedStringArray = tokens(second)
	if one.is_empty() or two.is_empty():
		return false
	var shorter: PackedStringArray = one if one.size() <= two.size() else two
	var longer: PackedStringArray = two if one.size() <= two.size() else one
	for word: String in shorter:
		if not word in longer:
			return false
	return true


static func normal(parsed: Variant) -> Dictionary:
	var found: Dictionary = {"version": VERSION, "watch": {}, "open": {}, "last": {}, "warm": {}, "clean": [], "land": {}}
	if not parsed is Dictionary:
		return found
	for key: String in ["watch", "open", "last", "warm", "land"]:
		if (parsed as Dictionary).get(key) is Dictionary:
			found[key] = ((parsed as Dictionary)[key] as Dictionary).duplicate(true)
	if (parsed as Dictionary).get("clean") is Array:
		found["clean"] = ((parsed as Dictionary)["clean"] as Array).duplicate()
	if not found["open"].is_empty() and stages_of(found["open"]).is_empty():
		found["open"] = {}
	return found


static func stages_of(open: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var listed: Variant = open.get("stages", [])
	if listed is Array:
		for each: Variant in (listed as Array):
			if each is String and each in STAGES and not each in out:
				out.append(each)
	return out


static func stage_stopped(open: Dictionary) -> String:
	var stages: Array[String] = stages_of(open)
	return stages[stages.size() - 1] if not stages.is_empty() else ""


static func settings_of(given: Variant) -> Dictionary:
	var from: Dictionary = given if given is Dictionary else {}
	var warm: String = str(from.get("warm", WARM_HELD_LIGHT))
	var method: String = str(from.get("method", ""))
	var came_from: String = str(from.get("from", ""))
	return {"method": method if method in RendererChoice.METHODS else "forward_plus",
		"from": came_from if came_from in RendererChoice.METHODS else "", "minimum": bool(from.get("minimum", false)),
		"warm": warm if warm in WARM_WORDS else WARM_HELD_LIGHT, "land": str(from.get("land", GraphicsSettings.LAND_DETAIL_DEFAULT))}


static func moves(rung: String, settings: Dictionary) -> bool:
	match rung:
		BACK:
			return not str(settings["from"]).is_empty() and settings["from"] != settings["method"]
		WARM_LIGHT:
			return settings["warm"] == WARM_FULL
		WARM_OFF:
			return settings["warm"] in [WARM_FULL, WARM_HELD_LIGHT]
		LAND_OFF:
			return settings["land"] != "off"
		MINIMUM:
			return not bool(settings["minimum"])
		MOBILE:
			return settings["method"] == "forward_plus"
		COMPATIBILITY:
			return settings["method"] != "gl_compatibility"
	return false


static func after(rung: String, settings: Dictionary) -> Dictionary:
	var out: Dictionary = settings.duplicate()
	match rung:
		BACK:
			out["method"] = settings["from"]
			out["from"] = ""
		WARM_LIGHT:
			out["warm"] = WARM_HELD_LIGHT
		WARM_OFF:
			out["warm"] = WARM_NONE
		LAND_OFF:
			out["land"] = "off"
		MINIMUM:
			out["minimum"] = true
			out["land"] = "off"
			if out["warm"] != WARM_FORCED:
				out["warm"] = WARM_NONE
		MOBILE, COMPATIBILITY:
			out["method"] = RUNG_METHODS[rung]
	return out


static func next_rung(stage: String, settings: Dictionary) -> String:
	for rung: String in LADDERS.get(stage, FALLBACK):
		if moves(rung, settings):
			return rung
	return ""


static func own(open: Dictionary, seen: Dictionary) -> bool:
	if stages_of(open) != [RENDERER]:
		return false
	var by: String = str(open.get("by", ""))
	if by == BY_RESTART:
		return bool(seen.get("restarted", false))
	var id: String = str(open.get("id", ""))
	return by == BY_LAUNCHER and not id.is_empty() and id == str(seen.get("launch", ""))


static func decide(record: Dictionary, seen: Dictionary, mode: String) -> Dictionary:
	var found: Dictionary = {"record": record, "died": false, "taken": false, "final": false, "elsewhere": false,
		"stage": "", "rung": "", "preset": "", "method": "", "rows": {}, "sentence": ""}
	var open: Dictionary = record.get("open", {})
	if open.is_empty() or own(open, seen):
		return found
	var stage: String = stage_stopped(open)
	var settings: Dictionary = settings_of(open.get("settings"))
	var next: Dictionary = record.duplicate(true)
	next["open"] = {}
	var device: String = str(open.get("device", ""))
	if stage == WARM_PASS and not device.is_empty():
		next["warm"] = kept(marked(next.get("warm", {}), device, WARM_DIED))
	found["record"] = next
	found["died"] = true
	found["stage"] = stage
	var adapter: String = str(open.get("adapter", ""))
	var adapter_now: String = str(seen.get("adapter", ""))
	found["elsewhere"] = not adapter.is_empty() and not adapter_now.is_empty() and not same_adapter(adapter, adapter_now)
	var rung: String = "" if mode == OFF or bool(found["elsewhere"]) else next_rung(stage, settings)
	next["last"] = {"stage": stage, "started": str(open.get("time", "")), "found": str(seen.get("time", "")),
		"adapter": adapter, "settings": settings, "rung": rung, "flags": str(open.get("flags", ""))}
	if mode == OFF or bool(found["elsewhere"]):
		return found
	if rung.is_empty():
		found["final"] = true
		found["sentence"] = "Indemma: the last start stopped %s; the game is already on its safest settings." % STAGE_WORDS[stage]
		return found
	found["taken"] = true
	found["rung"] = rung
	found["preset"] = PRESET if rung == MINIMUM else ""
	found["method"] = str(after(rung, settings)["method"]) if rung in [BACK, MOBILE, COMPATIBILITY] else ""
	match rung:
		BACK:
			found["rows"] = {HELD_KEY: found["method"]}
		WARM_OFF:
			found["rows"] = {GraphicsSettings.WARM_KEY: "off"}
		LAND_OFF:
			found["rows"] = {GraphicsSettings.LAND_DETAIL_KEY: "off"}
		MINIMUM:
			if after(rung, settings)["warm"] == WARM_NONE:
				found["rows"] = {GraphicsSettings.WARM_KEY: "off"}
		MOBILE, COMPATIBILITY:
			found["rows"] = {HELD_KEY: RUNG_METHODS[rung]}
	found["sentence"] = "Indemma: the last start stopped %s, so this one uses %s; Game > Graphics can change it back." % [
		STAGE_WORDS[stage], RUNG_WORDS[rung]]
	return found


static func marked(warm: Variant, device: String, word: String) -> Dictionary:
	var out: Dictionary = (warm as Dictionary).duplicate() if warm is Dictionary else {}
	out.erase(device)
	out[device] = word
	return out


static func kept(warm: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var keys: Array = warm.keys()
	for key: Variant in keys.slice(maxi(0, keys.size() - KEPT_MOST)):
		out[key] = warm[key]
	return out


static func warm_after(warm: Variant, device: String, cold: bool) -> Dictionary:
	var out: Dictionary = (warm as Dictionary).duplicate() if warm is Dictionary else {}
	if device.is_empty() or (str(out.get(device, "")) == WARM_DIED and not cold):
		return out
	if str(out.get(device, "")) == WARM_THROUGH:
		return out
	return kept(marked(out, device, WARM_THROUGH))


static func cleaned(clean: Variant, adapter: String) -> Array:
	var out: Array = (clean as Array).duplicate() if clean is Array else []
	if adapter.is_empty():
		return out
	out.erase(adapter)
	out.append(adapter)
	return out.slice(maxi(0, out.size() - KEPT_MOST))


static func entered(open: Dictionary, stage: String, facts: Dictionary = {}) -> Dictionary:
	var out: Dictionary = open.duplicate(true)
	var stages: Array[String] = stages_of(out)
	if not stage in STAGES or stage in stages:
		return out
	stages.append(stage)
	out["stages"] = stages
	var settings: Dictionary = settings_of(out.get("settings"))
	for key: String in facts:
		if settings.has(key):
			settings[key] = facts[key]
		else:
			out[key] = facts[key]
	out["settings"] = settings_of(settings)
	return out


static func left(open: Dictionary, stage: String) -> Dictionary:
	var out: Dictionary = open.duplicate(true)
	var stages: Array[String] = stages_of(out)
	stages.erase(stage)
	if stages.is_empty():
		return {}
	out["stages"] = stages
	return out


static func moved_on(open: Dictionary, from: String, to: String) -> Dictionary:
	var out: Dictionary = open.duplicate(true)
	var stages: Array[String] = stages_of(out)
	var at: int = stages.find(from)
	if at < 0 or to in stages:
		return out
	stages[at] = to
	out["stages"] = stages
	return out


static func stable(settled_at_ms: int, now_ms: int, land_idle: bool) -> bool:
	return settled_at_ms >= 0 and now_ms - settled_at_ms >= STABLE_MS and (land_idle or now_ms - settled_at_ms >= STABLE_MOST_MS)


static func land_verdict(land: Variant, adapter: String, method: String, detail: String) -> Dictionary:
	var from: Dictionary = land if land is Dictionary else {}
	var same: bool = str(from.get("detail", "")) == detail and str(from.get("method", "")) == method \
		and (str(from.get("adapter", "")) == adapter or same_adapter(str(from.get("adapter", "")), adapter))
	var trips: int = maxi(TypedRead.int_val(from.get("trips", 0)), 0) if same else 0
	var kept_land: Dictionary = {"adapter": adapter, "method": method, "detail": detail, "trips": trips}
	if same and from.has("start"):
		kept_land["start"] = str(from["start"])
	return {"allowed": detail == "off" or trips < LAND_TRIPS_MOST, "changed": not same, "land": kept_land}


static func land_after(land: Dictionary, tripped: bool, start: String = "") -> Dictionary:
	var out: Dictionary = land.duplicate()
	if not tripped:
		out["trips"] = 0
		out.erase("start")
	elif start.is_empty() or str(out.get("start", "")) != start:
		out["trips"] = TypedRead.int_val(out.get("trips", 0)) + 1
		out["start"] = start
	return out


static func land_words(land: Dictionary) -> String:
	return "LandBake: off: its passes went over the ceiling on %d starts in a row on this adapter and renderer at Land detail %s; the land draws live. Choose another Graphics > Land detail to try the bake again." % [
		TypedRead.int_val(land.get("trips", 0)), str(land.get("detail", ""))]


static func read(path: String = RECORD) -> Dictionary:
	if not IoQueue.has_file(path):
		return normal(null)
	return normal(IoQueue.read_json(path))


static func write(path: String, record: Dictionary) -> bool:
	IoQueue.replace(path, JsonFile.text(record, JsonFile.Style.TAB_KEPT))
	return true


static func mode_in(path: String = RendererChoice.CFG) -> String:
	return OFF if str(GraphicsSettings.stored(KEY, AUTO, path)).to_lower() == OFF else AUTO


static func clean_on(adapter_name: String, path: String = RECORD) -> bool:
	if adapter_name.is_empty():
		return false
	for each: Variant in read(path)["clean"]:
		if same_adapter(str(each), adapter_name):
			return true
	return false


static func proven(device: String, path: String = RECORD) -> bool:
	return not device.is_empty() and str((read(path)["warm"] as Dictionary).get(device, "")) == WARM_THROUGH


static func unfinished(path: String = RECORD) -> bool:
	return not (read(path)["open"] as Dictionary).is_empty()


static func settings_in(cfg: String, method: String) -> Dictionary:
	return settings_of({"method": method, "minimum": GraphicsSettings.preset_of(GraphicsSettings.preset_rows(cfg)) == PRESET,
		"warm": WARM_NONE if GraphicsSettings.warm_up_in(cfg) == "off" else WARM_HELD_LIGHT,
		"land": GraphicsSettings.land_detail_in(cfg)})


static func here() -> Dictionary:
	return {"adapter": RenderingServer.get_video_adapter_name(), "method": RenderingServer.get_current_rendering_method(),
		"restarted": RendererChoice.restarted(), "launch": OS.get_environment(LAUNCH_ENV),
		"time": Time.get_datetime_string_from_system()}


static func apply(found: Dictionary, cfg: String) -> bool:
	var written: bool = true
	if not str(found["preset"]).is_empty():
		written = GraphicsSettings.store_preset(str(found["preset"]), cfg)
	if not str(found["method"]).is_empty():
		written = RendererChoice.write(str(found["method"]), cfg) and written
	for key: String in (found["rows"] as Dictionary):
		written = GraphicsSettings.store(key, found["rows"][key], cfg) and written
	return written


static func settle(choice: String, seen: Dictionary, cfg: String = RendererChoice.CFG, path: String = RECORD,
		keep: bool = false) -> Dictionary:
	var mode: String = mode_in(cfg)
	var found: Dictionary = decide(read(path), seen, mode)
	var note: String = str(found["sentence"])
	if bool(found["taken"]) and not apply(found, cfg):
		note = ""
	elif bool(found["died"]) and not keep:
		write(path, found["record"])
	var method: String = str(GraphicsSettings.stored(HELD_KEY, "", cfg))
	if mode != OFF and method in RendererChoice.METHODS and RendererChoice.configured_in(cfg) == method:
		choice = method
	return {"choice": choice, "note": note, "died": bool(found["died"]), "stage": str(found["stage"]),
		"rung": str(found["rung"])}


static func entry(stage: String, by: String, seen: Dictionary, settings: Dictionary, id: String = "") -> Dictionary:
	return {"stages": [stage], "by": by, "id": id, "adapter": str(seen.get("adapter", "")), "time": str(seen.get("time", "")),
		"settings": settings_of(settings)}


static func watched(record: Dictionary) -> bool:
	return TypedRead.int_val((record.get("watch", {}) as Dictionary).get("pid", 0)) == OS.get_process_id()


static func watching(path: String = RECORD) -> bool:
	return watched(read(path))


static func watched_by(record: Dictionary, seen: Dictionary, cfg: String) -> Dictionary:
	var out: Dictionary = record.duplicate(true)
	out["watch"] = {"pid": OS.get_process_id(), "start": "%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()],
		"adapter": str(seen.get("adapter", "")), "method": str(seen.get("method", "")), "cfg": cfg}
	out["open"] = {}
	return out


static func watch(seen: Dictionary, cfg: String = RendererChoice.CFG, path: String = RECORD) -> void:
	write(path, watched_by(read(path), seen, cfg))


static func begin(stage: String, by: String, seen: Dictionary, cfg: String = RendererChoice.CFG, path: String = RECORD,
		method: String = "") -> void:
	var record: Dictionary = watched_by(read(path), seen, cfg)
	record["open"] = entry(stage, by, seen, settings_in(cfg, method if not method.is_empty() else str(seen.get("method", ""))))
	if by == BY_RESTART:
		record["open"]["settings"]["from"] = str(seen.get("method", ""))
	write(path, record)


static func launch(machine: Dictionary, cfg: String = RendererChoice.CFG, path: String = RECORD) -> void:
	var seen: Dictionary = {"adapter": str(machine.get("adapter", "")), "time": Time.get_datetime_string_from_system()}
	var record: Dictionary = decide(read(path), seen, mode_in(cfg))["record"]
	var id: String = "%d-%d" % [int(Time.get_unix_time_from_system()), randi()]
	record["open"] = entry(RENDERER, BY_LAUNCHER, seen, settings_in(cfg, RendererChoice.configured_in(cfg)), id)
	if write(path, record):
		OS.set_environment(LAUNCH_ENV, id)


static func dies_in(stage: String) -> void:
	if DIES_IN_ARGUMENT + stage in OS.get_cmdline_user_args():
		IoQueue.flush_shared()
		OS.kill(OS.get_process_id())


static func enter(stage: String, facts: Dictionary = {}, path: String = RECORD) -> void:
	var record: Dictionary = read(path)
	var open: Dictionary = record["open"]
	if not watched(record) or stage in stages_of(open):
		return
	if open.is_empty():
		var watch: Dictionary = record["watch"]
		open = entry(stage, BY_GAME, {"adapter": str(watch.get("adapter", "")), "time": Time.get_datetime_string_from_system()},
			settings_in(str(watch.get("cfg", RendererChoice.CFG)), str(watch.get("method", ""))))
		open["stages"] = []
	record["open"] = entered(open, stage, facts)
	write(path, record)
	dies_in(stage)


static func leave(stage: String, path: String = RECORD) -> void:
	var record: Dictionary = read(path)
	if not watched(record) or not stage in stages_of(record["open"]):
		return
	record["open"] = left(record["open"], stage)
	write(path, record)


static func warm_through(device: String, cold: bool, path: String = RECORD) -> void:
	var record: Dictionary = read(path)
	if not watched(record):
		return
	record["warm"] = warm_after(record["warm"], device, cold)
	record["open"] = left(record["open"], WARM_PASS)
	write(path, record)


static func move(from: String, to: String, path: String = RECORD) -> void:
	var record: Dictionary = read(path)
	if not watched(record) or not from in stages_of(record["open"]):
		return
	record["open"] = moved_on(record["open"], from, to)
	write(path, record)
	dies_in(to)


static func clean(path: String = RECORD) -> void:
	var record: Dictionary = read(path)
	if not watched(record):
		return
	record["open"] = left(left(record["open"], FIRST_MINUTE), WORLD_FRAME)
	record["clean"] = cleaned(record["clean"], str((record["watch"] as Dictionary).get("adapter", "")))
	write(path, record)


static func closed(path: String = RECORD) -> void:
	var record: Dictionary = read(path)
	if not watched(record):
		return
	if str((record["open"] as Dictionary).get("by", "")) == BY_GAME:
		record["open"] = {}
	record["watch"] = {}
	write(path, record)


static func land_here(record: Dictionary, detail: String) -> Dictionary:
	var watch: Dictionary = record["watch"]
	return land_verdict(record["land"], str(watch.get("adapter", "")), str(watch.get("method", "")), detail)


static func land_allowed(detail: String, path: String = RECORD) -> bool:
	var record: Dictionary = read(path)
	if not watched(record):
		return true
	var verdict: Dictionary = land_here(record, detail)
	if bool(verdict["changed"]) and TypedRead.int_val((record["land"] as Dictionary).get("trips", 0)) > 0:
		record["land"] = verdict["land"]
		write(path, record)
	if not bool(verdict["allowed"]):
		print(land_words(verdict["land"]))
	return bool(verdict["allowed"])


static func land_tripped(detail: String, path: String = RECORD) -> void:
	var record: Dictionary = read(path)
	if not watched(record):
		return
	var before: Dictionary = land_here(record, detail)["land"]
	var after_trip: Dictionary = land_after(before, true, str((record["watch"] as Dictionary).get("start", "")))
	if after_trip != before or before != record["land"]:
		record["land"] = after_trip
		write(path, record)


static func land_filled(path: String = RECORD) -> void:
	var record: Dictionary = read(path)
	if not watched(record) or TypedRead.int_val((record["land"] as Dictionary).get("trips", 0)) == 0:
		return
	if str((record["land"] as Dictionary).get("start", "")) == str((record["watch"] as Dictionary).get("start", "")):
		return
	record["land"] = land_after(record["land"], false)
	write(path, record)
