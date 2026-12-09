class_name StartPick
extends RefCounted

const TABLE: String = "res://data/render/adapter_rules.json"
const KEY: String = "adapter_rule"
const OFF: String = "off"
const TIERS: Array[String] = ["fragile", "careful", "strong"]
const KINDS: Dictionary[int, String] = {RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: "integrated",
	RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: "discrete", RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU: "virtual",
	RenderingDevice.DEVICE_TYPE_CPU: "cpu"}
const CONDITIONS: Array[String] = ["adapter", "os", "kind", "ram_below_mb", "ram_from_mb"]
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


static func machine(adapter: String, kind: String = "", ram_mb: int = 0, os_name: String = "") -> Dictionary:
	return {"adapter": adapter, "kind": kind, "ram_mb": ram_mb, "os": os_name}


static func this_machine() -> Dictionary:
	var memory: Dictionary = OS.get_memory_info()
	return machine(RenderingServer.get_video_adapter_name(), str(KINDS.get(RenderingServer.get_video_adapter_type(), "")),
		maxi(int(TypedRead.num(memory, "physical") / (1024.0 * 1024.0)), 0), OS.get_name())


static func names_settings(row: Dictionary) -> bool:
	return not str(row.get("id", "")).is_empty() and GraphicsSettings.PRESETS.has(str(row.get("preset", ""))) \
		and str(row.get("renderer", "")) in RendererChoice.METHODS


static func patterns(row: Dictionary) -> Array[RegEx]:
	var out: Array[RegEx] = []
	var listed: Variant = row.get("adapter", [])
	if not listed is Array:
		return out
	for each: Variant in (listed as Array):
		var pattern: RegEx = RegEx.create_from_string("(?i)" + str(each), false)
		if pattern != null and pattern.is_valid():
			out.append(pattern)
	return out


static func valid(row: Dictionary) -> bool:
	if not names_settings(row) or not str(row.get("tier", "")) in TIERS:
		return false
	if row.has("adapter") and (not row["adapter"] is Array or (row["adapter"] as Array).is_empty()
			or patterns(row).size() != (row["adapter"] as Array).size()):
		return false
	return CONDITIONS.any(func(condition: String) -> bool: return row.has(condition))


static func fits(row: Dictionary, seen: Dictionary) -> bool:
	if row.has("adapter"):
		var adapter: String = str(seen.get("adapter", ""))
		if not patterns(row).any(func(pattern: RegEx) -> bool: return pattern.search(adapter) != null):
			return false
	if row.has("os") and str(row["os"]) != str(seen.get("os", "")):
		return false
	if row.has("kind") and str(row["kind"]) != str(seen.get("kind", "")):
		return false
	var ram: int = TypedRead.int_val(seen.get("ram_mb", 0))
	if row.has("ram_below_mb") and (ram <= 0 or ram >= TypedRead.int_val(row["ram_below_mb"])):
		return false
	if row.has("ram_from_mb") and ram < TypedRead.int_val(row["ram_from_mb"]):
		return false
	return true


static func pick(seen: Dictionary, rules: Dictionary) -> Dictionary:
	var listed: Array = rules.get("rules", [])
	for tier: String in TIERS:
		for each: Variant in listed:
			if each is Dictionary and str((each as Dictionary).get("tier", "")) == tier and valid(each) and fits(each, seen):
				return picked(each)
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


static func settle(choice: String, seen: Dictionary, path: String = RendererChoice.CFG, rules: Dictionary = {},
		verdicts: String = SafeStart.VERDICTS) -> String:
	var mark: String = str(GraphicsSettings.stored(KEY, "", path))
	if choice != "auto" or mark == OFF:
		return choice
	if not mark.is_empty():
		var held: String = RendererChoice.configured_in(path)
		return held if held in RendererChoice.METHODS else choice
	var found: Dictionary = pick(seen, rules if not rules.is_empty() else table())
	var method: String = str(found["renderer"])
	if method.is_empty() or player_made(method, path) or SafeStart.clean_on(str(seen.get("adapter", "")), verdicts):
		return choice
	if not GraphicsSettings.store_preset(str(found["preset"]), path) or not RendererChoice.write(method, path) \
			or not GraphicsSettings.store(KEY, str(found["row"]), path):
		return choice
	return method
