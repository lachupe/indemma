class_name SafeStart
extends RefCounted

const PENDING: String = "user://warm_up.pending"
const VERDICTS: String = "user://warm_up.json"
const KEY: String = "safe_start"
const AUTO: String = "auto"
const OFF: String = "off"
const STEP_KEY: String = "safe_start_step"
const NONE: int = 0
const MINIMUM: int = 1
const MOBILE: int = 2
const COMPATIBILITY: int = 3
const PRESET: String = "minimum"
const STEP_METHODS: Dictionary[int, String] = {MOBILE: "mobile", COMPATIBILITY: "gl_compatibility"}
const STEP_WORDS: Dictionary[int, String] = {MINIMUM: "the Minimum graphics preset", MOBILE: "the Mobile renderer",
	COMPATIBILITY: "the Compatibility renderer"}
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


static func clean_on(adapter_name: String, path: String = VERDICTS) -> bool:
	if adapter_name.is_empty():
		return false
	for key: Variant in verdicts(path)["ok"]:
		var parts: PackedStringArray = str(key).split("|")
		if parts.size() >= 3 and same_adapter(parts[2], adapter_name):
			return true
	return false


static func verdicts(path: String = VERDICTS) -> Dictionary:
	var found: Dictionary = {"ok": [], "failed": {}}
	if not FileAccess.file_exists(path):
		return found
	var parsed: Variant = JsonFile.read(path)
	if parsed is Dictionary:
		if (parsed as Dictionary).get("ok") is Array:
			found["ok"] = (parsed as Dictionary)["ok"]
		if (parsed as Dictionary).get("failed") is Dictionary:
			found["failed"] = (parsed as Dictionary)["failed"]
	return found


static func record(path: String = PENDING) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JsonFile.read(path)
	var left: Dictionary = parsed if parsed is Dictionary else {}
	var key: String = str(left.get("key", ""))
	return {"key": key, "method": str(left.get("method", key.get_slice("|", 0))), "step": int(left.get("safe_step", NONE)),
		"pass": bool(left.get("pass", true))}


static func mode_in(path: String = RendererChoice.CFG) -> String:
	return OFF if str(GraphicsSettings.stored(KEY, AUTO, path)).to_lower() == OFF else AUTO


static func held_step(path: String = RendererChoice.CFG) -> int:
	var value: Variant = GraphicsSettings.stored(STEP_KEY, NONE, path)
	return clampi(int(value), NONE, COMPATIBILITY) if (value is int or value is float) else NONE


static func next_step(record: Dictionary, held: int, mode: String) -> Dictionary:
	var result: Dictionary = {"step": held, "taken": false, "final": false, "preset": "", "method": "", "rows": {}}
	if mode == OFF or record.is_empty():
		return result
	var died_at: int = clampi(int(record.get("step", NONE)), NONE, COMPATIBILITY)
	var method: String = str(record.get("method", ""))
	var step: int = died_at
	if died_at == NONE:
		step = MINIMUM
	elif died_at == MINIMUM and method == "forward_plus":
		step = MOBILE
	elif died_at < COMPATIBILITY and method != "gl_compatibility":
		step = COMPATIBILITY
	result["final"] = step == died_at
	if step <= held:
		return result
	result["step"] = step
	result["taken"] = true
	result["preset"] = PRESET if step == MINIMUM else ""
	result["method"] = STEP_METHODS.get(step, "")
	result["rows"] = {STEP_KEY: step}
	return result


static func method_held(step: int) -> String:
	return STEP_METHODS.get(step, "")


static func settle(choice: String, record: Dictionary, path: String = RendererChoice.CFG) -> Dictionary:
	var mode: String = mode_in(path)
	var next: Dictionary = next_step(record, held_step(path), mode)
	if bool(next["taken"]):
		var held: bool = true
		if not str(next["preset"]).is_empty():
			held = GraphicsSettings.store_preset(str(next["preset"]), path)
		if not str(next["method"]).is_empty():
			held = RendererChoice.write(str(next["method"]), path) and held
		for key: String in (next["rows"] as Dictionary):
			held = GraphicsSettings.store(key, next["rows"][key], path) and held
		if not held:
			return {"choice": choice, "step": held_step(path), "note": ""}
	var step: int = int(next["step"])
	var method: String = method_held(step)
	if mode != OFF and not method.is_empty() and RendererChoice.configured_in(path) == method:
		choice = method
	return {"choice": choice, "step": step, "note": notice(next) if mode != OFF and not record.is_empty() else ""}


static func notice(next: Dictionary) -> String:
	var step: int = int(next["step"])
	if bool(next["final"]) or not STEP_WORDS.has(step):
		return "Indemma: the last start did not finish; the game is already on its safest settings."
	return "Indemma: the last start did not finish, so this one uses %s to be safe; Game > Graphics can raise it again." % STEP_WORDS[step]
