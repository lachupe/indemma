class_name StartPick
extends RefCounted

const PREVIEW_ENV: String = "INDEMMA_FIRST_AUTO_ROW"
const TABLE: String = "res://data/render/adapter_rules.json"
const KEY: String = "adapter_rule"
const OFF: String = "off"
const TIERS: Array[String] = ["fragile", "careful", "strong"]
const KINDS: Dictionary[int, String] = {RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: "integrated",
	RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: "discrete", RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU: "virtual",
	RenderingDevice.DEVICE_TYPE_CPU: "cpu"}
const CONDITIONS: Array[String] = ["adapter", "os", "kind", "ram_below_mb", "ram_from_mb", "vram_below_mb", "threads_below"]
const NAME_LISTS: Array[String] = ["adapter", "adapter_not"]
const NONE: Dictionary = {"renderer": "", "preset": "", "row": "", "why": ""}


static func table(path: String = TABLE) -> Dictionary:
	var parsed: Variant = JsonFile.read(path)
	var found: Dictionary = {"rules": [], "otherwise": {}}
	if not parsed is Dictionary:
		return found
	if (parsed as Dictionary).get("rules") is Array:
		found["rules"] = (parsed as Dictionary)["rules"]
	if (parsed as Dictionary).get("otherwise") is Dictionary:
		found["otherwise"] = (parsed as Dictionary)["otherwise"]
	return found


static func machine(adapter: String, kind: String = "", ram_mb: int = 0, os_name: String = "", vram_mb: int = 0, threads: int = 0) -> Dictionary:
	return {"adapter": adapter, "kind": kind, "ram_mb": ram_mb, "os": os_name, "vram_mb": vram_mb, "threads": threads}


static func this_machine() -> Dictionary:
	var memory: Dictionary = OS.get_memory_info()
	var report: Dictionary = machine(RenderingServer.get_video_adapter_name(), str(KINDS.get(RenderingServer.get_video_adapter_type(), "")),
		maxi(int(TypedRead.num(memory, "physical") / (1024.0 * 1024.0)), 0), OS.get_name(), 0, OS.get_processor_count())
	var available: int = TypedRead.int_of(MachineMemory.available_bytes(), "bytes", -1)
	report["available_mb"] = available >> 20 if available >= 0 else -1
	return report


static func for_device(heap: RefCounted) -> Dictionary:
	var seen: Dictionary = this_machine()
	if heap != null and seen["kind"] == "discrete":
		var reading: PackedInt64Array = heap.call(&"sample")
		if reading.size() == 3:
			seen["vram_mb"] = reading[0] >> 20
	return seen


static func names_settings(row: Dictionary) -> bool:
	return not str(row.get("id", "")).is_empty() and GraphicsSettings.PRESETS.has(str(row.get("preset", ""))) \
		and str(row.get("renderer", "")) in RendererChoice.METHODS


static func names(row: Dictionary, key: String) -> PackedStringArray:
	var out := PackedStringArray()
	var listed: Variant = row.get(key, [])
	if listed is Array:
		for each: Variant in (listed as Array):
			if each is String and not (each as String).is_empty():
				out.append((each as String).to_lower())
	return out


static func valid(row: Dictionary) -> bool:
	if not names_settings(row) or not str(row.get("tier", "")) in TIERS:
		return false
	for key: String in NAME_LISTS:
		if row.has(key) and (not row[key] is Array or (row[key] as Array).is_empty()
				or names(row, key).size() != (row[key] as Array).size()):
			return false
	return CONDITIONS.any(func(condition: String) -> bool: return row.has(condition))


static func names_any(listed: PackedStringArray, adapter: String) -> bool:
	for each: String in listed:
		if adapter.contains(each):
			return true
	return false


static func fits(row: Dictionary, seen: Dictionary) -> bool:
	var adapter: String = str(seen.get("adapter", "")).to_lower()
	if row.has("adapter") and not names_any(names(row, "adapter"), adapter):
		return false
	if row.has("adapter_not") and names_any(names(row, "adapter_not"), adapter):
		return false
	if row.has("os") and str(row["os"]) != str(seen.get("os", "")):
		return false
	if row.has("kind") and str(row["kind"]) != str(seen.get("kind", "")):
		return false
	var memory: int = TypedRead.int_of(seen, "vram_mb")
	if row.has("vram_below_mb") and (memory <= 0 or memory >= TypedRead.int_val(row["vram_below_mb"])):
		return false
	var threads: int = TypedRead.int_of(seen, "threads")
	if row.has("threads_below") and (threads <= 0 or threads >= TypedRead.int_val(row["threads_below"])):
		return false
	var ram: int = TypedRead.int_val(seen.get("ram_mb", 0))
	if row.has("ram_below_mb") and (ram <= 0 or ram >= TypedRead.int_val(row["ram_below_mb"])):
		return false
	if row.has("ram_from_mb") and ram < TypedRead.int_val(row["ram_from_mb"]):
		return false
	return true


static func pick(seen: Dictionary, rules: Dictionary) -> Dictionary:
	var listed: Array = rules.get("rules", [])
	var best: Dictionary = {}
	var ceilings: Array = GraphicsSettings.PRESETS.keys()
	var ceiling: int = ceilings.find("full")
	for tier: String in TIERS:
		for each: Variant in listed:
			if each is not Dictionary:
				continue
			var row: Dictionary = each
			if row.get("tier", "") != tier or not valid(row) or not fits(row, seen):
				continue
			var rank: int = ceilings.find(row["preset"])
			if best.is_empty() or rank < ceiling:
				best = row
				ceiling = rank
		if tier == "fragile" and not best.is_empty():
			break
	if not best.is_empty():
		return picked(best)
	var otherwise: Dictionary = rules.get("otherwise", {})
	return picked(otherwise) if names_settings(otherwise) else NONE.duplicate()


static func picked(row: Dictionary) -> Dictionary:
	return {"renderer": str(row["renderer"]), "preset": str(row["preset"]), "row": str(row["id"]), "why": str(row.get("why", ""))}


static func words(found: Dictionary) -> String:
	if str(found.get("row", "")).is_empty():
		return ""
	return "%s on %s: %s (row %s)" % [GraphicsSettings.PRESET_NAMES.get(str(found["preset"]), str(found["preset"])),
		RendererChoice.name_of(str(found["renderer"])), str(found["why"]), str(found["row"])]


static func automatic(seen: Dictionary, rules: Dictionary = {}) -> Dictionary:
	if str(seen.get("kind", "")).is_empty():
		return NONE.duplicate()
	return pick(seen, rules if not rules.is_empty() else table())


static func player_made(method_picked: String, path: String = RendererChoice.CFG) -> bool:
	var method: String = RendererChoice.configured_in(path)
	if not method.is_empty() and method != method_picked:
		return true
	if RendererChoice.fps_in(path) >= 0 and not RendererChoice.fps_automatic(path):
		return true
	if RendererChoice.scale_in(path) > 0.0 and not RendererChoice.scale_automatic(path):
		return true
	for key: String in GraphicsSettings.START_KEYS:
		if not str(GraphicsSettings.stored(key, "", path)).is_empty():
			return true
	return false


static func refine_preview(seen: Dictionary, preview: String, path: String, rules: Dictionary) -> void:
	if preview.is_empty() or str(seen.get("kind", "")).is_empty() or str(GraphicsSettings.stored(KEY, "", path)) != preview:
		return
	var old: Dictionary = rules.get("otherwise", {})
	var listed: Array = rules.get("rules", [])
	for candidate: Variant in listed:
		if candidate is Dictionary and (candidate as Dictionary).get("id", "") == preview:
			old = candidate
			break
	var found: Dictionary = pick(seen, rules)
	if not names_settings(old) or old["id"] != preview or found["row"] == preview or found["preset"] == "":
		return
	var presets: Array = GraphicsSettings.PRESETS.keys()
	if presets.find(found["preset"]) > presets.find(old["preset"]):
		return
	if found["preset"] == old["preset"] and old["renderer"] == "mobile" and found["renderer"] != "mobile":
		return
	if RendererChoice.configured_in(path) != old["renderer"] or GraphicsSettings.preset_of(GraphicsSettings.preset_rows(path)) != old["preset"]:
		return
	if GraphicsSettings.initial_preset(str(found["preset"]), path) and RendererChoice.write(str(found["renderer"]), path):
		GraphicsSettings.store(KEY, found["row"], path)


static func settle(choice: String, seen: Dictionary, path: String = RendererChoice.CFG, rules: Dictionary = {},
		record: String = StartLadder.RECORD) -> String:
	var mark: String = str(GraphicsSettings.stored(KEY, "", path))
	if choice != "auto" or mark == OFF:
		return choice
	if not mark.is_empty():
		var held: String = RendererChoice.configured_in(path)
		return held if held in RendererChoice.METHODS else choice
	var found: Dictionary = pick(seen, rules if not rules.is_empty() else table())
	var method: String = str(found["renderer"])
	if method.is_empty() or player_made(method, path) or StartLadder.clean_on(str(seen.get("adapter", "")), record):
		return choice
	if not GraphicsSettings.initial_preset(str(found["preset"]), path) or not RendererChoice.write(method, path) \
			or not GraphicsSettings.store(KEY, str(found["row"]), path):
		return choice
	return method
