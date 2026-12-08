class_name LauncherGraphics
extends RefCounted

const PRESET_CHOICES: Array[String] = ["auto", "minimum", "laptop", "balanced", "full", "custom"]
const PRESET_WORDS: Dictionary[String, String] = {"auto": "Auto", "minimum": "Minimum", "laptop": "Laptop",
	"balanced": "Balanced", "full": "Full", "custom": "Custom"}
const ROW_KEYS: Array[String] = ["renderer", "warm_up", "land", "scale", "fps", "model_textures", "character_textures",
	"full_textures"]
const ROW_LABELS: Dictionary[String, String] = {"preset": "Preset", "renderer": "Renderer", "warm_up": "Shader warm-up",
	"land": "Land detail", "scale": "Render scale", "fps": "Frame rate cap", "model_textures": "Model textures",
	"character_textures": "Character textures", "full_textures": "Full-quality textures"}
const WARM_WORDS: Dictionary[String, String] = {"auto": "Auto", "on": "On", "off": "Off"}
const LAND_WORDS: Dictionary[String, String] = {"off": "Off", "low": "Low", "medium": "Medium", "high": "High"}
const TEXTURE_WORDS: Dictionary[String, String] = {"low": "Low", "medium": "Medium", "high": "High"}
const AUTO_SCALE: float = -1.0
const AUTO_FPS: int = -1
const SECTION: String = "graphics"
const SEEN_KEY: String = "seen_adapter"
const PREVIEW_SUFFIX: String = ".preview"
const MARK_KEYS: Array[String] = [AdapterRule.KEY, SafeStart.STEP_KEY]
const NOT_NAMING: PackedStringArray = ["opengl", "engine", "vulkan", "metal", "graphics", "series", "ati", "amd",
	"technologies", "inc", "corporation", "tm", "r", "gpu"]
const KNOWN_CARD: String = "This graphics card is known to need light settings."
const UNFINISHED: String = "The last start did not finish."
const LATER: String = "You can change this later under Game > Graphics."

var cfg_path: String = RendererChoice.CFG
var settings_path: String = ""
var adapter: String = ""
var selection: Dictionary = {}
var why: String = ""
var first_start: bool = false
var unclean: bool = false
var open: bool = false


static func load_state(settings: String, adapter_name: String, os_name: String = OS.get_name(),
		cfg: String = RendererChoice.CFG, pending: String = SafeStart.PENDING,
		verdicts: String = SafeStart.VERDICTS, table: Array = []) -> LauncherGraphics:
	var state := LauncherGraphics.new()
	state.settings_path = settings
	state.adapter = adapter_name
	state.cfg_path = cfg
	var record: Dictionary = SafeStart.record(pending)
	state.unclean = not record.is_empty()
	state.first_start = not has_clean_start(verdicts, adapter_name)
	if not state.unclean and not state.first_start:
		state.selection = read_current(cfg)
		return state
	var preview: String = cfg + PREVIEW_SUFFIX
	remove(preview)
	if FileAccess.file_exists(cfg):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(cfg), ProjectSettings.globalize_path(preview))
	AdapterRule.settle("auto", adapter_name, os_name, "", preview, table)
	var safe: Dictionary = SafeStart.settle("auto", record, preview)
	state.selection = read_current(preview)
	remove(preview)
	if state.unclean:
		var note: String = str(safe["note"]).trim_prefix("Indemma: ")
		state.why = note if not note.is_empty() else UNFINISHED
		state.open = true
		return state
	var marks: Dictionary = state.selection["marks"]
	state.why = LATER if not marks.has(AdapterRule.KEY) else "%s %s" % [KNOWN_CARD, LATER]
	state.open = state.seen_adapter() != adapter_name
	return state


static func remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func default_selection(preset: String, renderer: String = "auto") -> Dictionary:
	var rows: Dictionary = {"preset": preset, "base": preset if GraphicsSettings.PRESETS.has(preset) else "",
		"renderer": renderer, "warm_up": GraphicsSettings.WARM_DEFAULT, "land": GraphicsSettings.LAND_DETAIL_DEFAULT,
		"scale": AUTO_SCALE, "fps": AUTO_FPS, "model_textures": GraphicsSettings.TEXTURES_DEFAULT,
		"character_textures": GraphicsSettings.CHARACTER_TEXTURES_DEFAULT,
		"full_textures": GraphicsSettings.FULL_TEXTURES_DEFAULT, "marks": {}}
	if not GraphicsSettings.PRESETS.has(preset):
		return rows
	var wanted: Dictionary = GraphicsSettings.PRESETS[preset]
	rows["scale"] = TypedRead.num_of(wanted["scale"])
	rows["fps"] = TypedRead.int_val(wanted["fps"])
	rows["land"] = str(wanted["land"])
	for key: String in GraphicsSettings.PRESET_START_ROWS:
		if wanted.has(key) and rows.has(key):
			rows[key] = wanted[key]
	return rows


static func read_current(path: String = RendererChoice.CFG) -> Dictionary:
	var method: String = RendererChoice.configured_in(path)
	var renderer: String = method if method in RendererChoice.METHODS else "auto"
	var auto: Dictionary = default_selection("auto", renderer)
	if not FileAccess.file_exists(path):
		return auto
	var rows: Dictionary = default_selection("custom", renderer)
	if not RendererChoice.scale_automatic(path) and RendererChoice.scale_in(path) > 0.0:
		rows["scale"] = RendererChoice.scale_in(path)
	if not RendererChoice.fps_automatic(path) and RendererChoice.fps_in(path) >= 0:
		rows["fps"] = RendererChoice.fps_in(path)
	rows["warm_up"] = GraphicsSettings.warm_up_in(path)
	rows["land"] = GraphicsSettings.land_detail_in(path)
	rows["model_textures"] = GraphicsSettings.model_textures_in(path)
	rows["character_textures"] = GraphicsSettings.character_textures_in(path)
	rows["full_textures"] = GraphicsSettings.full_textures_in(path)
	for key: String in MARK_KEYS:
		var mark: Variant = GraphicsSettings.stored(key, "", path)
		if str(mark) != "":
			rows["marks"][key] = mark
	var named: String = GraphicsSettings.preset_of(GraphicsSettings.preset_rows(path))
	if same_rows(rows, auto):
		rows["preset"] = "auto"
	elif named != "custom" and same_rows(rows, default_selection(named, renderer)):
		rows["preset"] = named
	if named != "custom":
		rows["base"] = named
	return rows


static func same_rows(first: Dictionary, second: Dictionary) -> bool:
	for key: String in ROW_KEYS:
		var one: Variant = first.get(key)
		var two: Variant = second.get(key)
		if one is float or two is float:
			if not is_equal_approx(TypedRead.num_of(one), TypedRead.num_of(two)):
				return false
		elif one != two:
			return false
	return true


static func name_of_rows(rows: Dictionary) -> String:
	var renderer: String = str(rows["renderer"])
	if same_rows(rows, default_selection("auto", renderer)):
		return "auto"
	for name: String in GraphicsSettings.PRESETS:
		if same_rows(rows, default_selection(name, renderer)):
			return name
	return "custom"


static func with_preset(current: Dictionary, preset: String) -> Dictionary:
	if not GraphicsSettings.PRESETS.has(preset) and preset != "auto":
		return current.duplicate(true)
	var out: Dictionary = default_selection(preset, str(current.get("renderer", "auto")))
	var held: Dictionary = current.get("marks", {})
	out["marks"] = held.duplicate()
	return out


static func with_row(current: Dictionary, key: String, value: Variant) -> Dictionary:
	var out: Dictionary = current.duplicate(true)
	out[key] = value
	out["preset"] = name_of_rows(out)
	return out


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


static func has_clean_start(verdicts: String, adapter_name: String) -> bool:
	if adapter_name.is_empty():
		return false
	for key: Variant in SafeStart.verdicts(verdicts)["ok"]:
		var parts: PackedStringArray = str(key).split("|")
		if parts.size() >= 3 and same_adapter(parts[2], adapter_name):
			return true
	return false


func seen_adapter() -> String:
	if settings_path.is_empty():
		return ""
	var file := ConfigFile.new()
	if file.load(settings_path) != OK:
		return ""
	return str(file.get_value(SECTION, SEEN_KEY, ""))


func choose_preset(preset: String) -> void:
	selection = with_preset(selection, preset)


func choose(key: String, value: Variant) -> void:
	selection = with_row(selection, key, value)


func apply() -> PackedStringArray:
	var problems: PackedStringArray = write(selection, cfg_path)
	note_started()
	return problems


static func write(rows: Dictionary, path: String = RendererChoice.CFG) -> PackedStringArray:
	var problems := PackedStringArray()
	if str(rows["preset"]) == "auto":
		GraphicsSettings.forget_start_rows(path)
		RendererChoice.forget(path)
		for key: String in MARK_KEYS:
			GraphicsSettings.forget(key, path)
		return problems
	if GraphicsSettings.PRESETS.has(str(rows["base"])) and not GraphicsSettings.store_preset(str(rows["base"]), path):
		problems.append("the %s preset" % rows["base"])
	var renderer: String = str(rows["renderer"])
	if renderer in RendererChoice.METHODS:
		if not RendererChoice.write(renderer, path):
			problems.append("the renderer")
	else:
		RendererChoice.forget(path)
	if TypedRead.num_of(rows["scale"]) > 0.0:
		if not RendererChoice.write_scale(TypedRead.num_of(rows["scale"]), path):
			problems.append("the render scale")
	else:
		RendererChoice.forget_scale(path)
	if TypedRead.int_val(rows["fps"]) >= 0:
		if not RendererChoice.write_fps(TypedRead.int_val(rows["fps"]), path):
			problems.append("the frame rate cap")
	else:
		RendererChoice.forget_fps(path)
	var checks: Dictionary[String, bool] = {
		"the shader warm-up": GraphicsSettings.write_warm_up(str(rows["warm_up"]), path),
		"land detail": GraphicsSettings.write_land_detail(str(rows["land"]), path),
		"the model textures": GraphicsSettings.write_model_textures(str(rows["model_textures"]), path),
		"the character textures": GraphicsSettings.write_character_textures(str(rows["character_textures"]), path),
		"the full-quality textures": GraphicsSettings.write_full_textures(TypedRead.flag_of(rows["full_textures"]), path)}
	for name: String in checks:
		if not checks[name]:
			problems.append(name)
	var marks: Dictionary = rows["marks"]
	for key: String in marks:
		if not GraphicsSettings.store(key, marks[key], path):
			problems.append("the %s mark" % key)
	return problems


func note_started() -> void:
	if settings_path.is_empty():
		return
	var file := ConfigFile.new()
	file.load(settings_path)
	file.set_value(SECTION, SEEN_KEY, adapter)
	DirAccess.make_dir_recursive_absolute(settings_path.get_base_dir())
	AtomicFile.write_text(settings_path, file.encode_to_text())


static func choices_of(key: String) -> Array:
	match key:
		"preset":
			return PRESET_CHOICES.duplicate()
		"renderer":
			return RendererChoice.CHOICES.duplicate()
		"warm_up":
			return GraphicsSettings.WARM_CHOICES.duplicate()
		"land":
			return GraphicsSettings.LAND_DETAIL_CHOICES.duplicate()
		"scale":
			var scales: Array = [AUTO_SCALE]
			scales.append_array(RendererChoice.SCALE_CHOICES)
			return scales
		"fps":
			var caps: Array = [AUTO_FPS]
			caps.append_array(RendererChoice.FPS_CHOICES)
			return caps
		"model_textures":
			return GraphicsSettings.TEXTURE_CHOICES.duplicate()
		"character_textures":
			return GraphicsSettings.CHARACTER_TEXTURE_CHOICES.duplicate()
		"full_textures":
			return [false, true]
	return []


static func word_of(key: String, value: Variant) -> String:
	match key:
		"preset":
			return PRESET_WORDS.get(str(value), str(value))
		"renderer":
			return RendererChoice.NAMES.get(str(value), str(value))
		"warm_up":
			return WARM_WORDS.get(str(value), str(value))
		"land":
			return LAND_WORDS.get(str(value), str(value))
		"scale":
			return "Auto" if TypedRead.num_of(value) <= 0.0 else RendererChoice.scale_name(TypedRead.num_of(value))
		"fps":
			return "Auto" if TypedRead.int_val(value) < 0 else RendererChoice.fps_name(TypedRead.int_val(value))
		"model_textures", "character_textures":
			return TEXTURE_WORDS.get(str(value), str(value))
		"full_textures":
			return "On" if TypedRead.flag_of(value) else "Off"
	return str(value)
