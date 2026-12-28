class_name LauncherGraphics
extends RefCounted

const AUTO_SKIP: String = GraphicsSettings.AUTO_SKIP
const PREVIEW_ENV: String = StartPick.PREVIEW_ENV
const PRESET_CHOICES: Array[String] = ["auto", "minimum", "laptop", "balanced", "full", "custom"]
const PRESET_WORDS: Dictionary[String, String] = {"auto": "Auto", "minimum": "Minimum", "laptop": "Laptop",
	"balanced": "Balanced", "full": "Full", "custom": "Custom"}
const DISPLAY_WORDS: Dictionary[String, String] = {"auto": "Auto", "wayland": "Native Wayland", "x11": "X11 (XWayland)"}
const ROW_KEYS: Array[String] = ["renderer", "warm_up", "land", "scale", "fps", "vsync", "model_textures", "character_textures",
	"full_textures"]
const ROW_LABELS: Dictionary[String, String] = {"display_driver": "Game display driver", "preset": "Preset", "renderer": "Renderer", "warm_up": "Shader warm-up",
	"land": "Land detail", "scale": "Render scale", "fps": "Frame rate cap", "vsync": "VSync", "model_textures": "Model textures",
	"character_textures": "Character textures", "full_textures": "Full-quality textures"}
const WARM_WORDS: Dictionary[String, String] = {"on": "On", "off": "Off"}
const LAND_WORDS: Dictionary[String, String] = {"off": "Off", "on": "On"}
const TEXTURE_WORDS: Dictionary[String, String] = {"minimum": "Minimum", "low": "Low", "medium": "Medium", "high": "High"}
const AUTO_SCALE: float = -1.0
const AUTO_FPS: int = -1
const SECTION: String = "graphics"
const SEEN_KEY: String = "seen_adapter"
const PREVIEW_SUFFIX: String = ".preview"
const MARK_KEYS: Array[String] = [StartPick.KEY, StartLadder.HELD_KEY]
const PICKED: String = "Picked for this computer: %s."
const UNFINISHED: String = "The last start did not finish."
const LATER: String = "You can change this later under Settings › Graphics."

var cfg_path: String = RendererChoice.CFG
var record_path: String = StartLadder.RECORD
var machine: Dictionary = {}
var settings_path: String = ""
var display_driver: String = "auto"
var adapter: String = ""
var pick: Dictionary = {}
var first_auto: String = ""
var selection: Dictionary = {}
var edited: Dictionary[String, bool] = {}
var performance: Dictionary[String, bool] = {}
var why: String = ""
var first_start: bool = false
var unclean: bool = false
var open: bool = false


static func load_state(settings: String, seen: Dictionary = StartPick.this_machine(), cfg: String = RendererChoice.CFG,
		record: String = StartLadder.RECORD, rules: Dictionary = StartPick.table()) -> LauncherGraphics:
	var state := LauncherGraphics.new()
	state.settings_path = settings
	var saved := ConfigFile.new()
	if not settings.is_empty() and saved.load(settings) == OK:
		state.choose("display_driver", saved.get_value(SECTION, "display_driver", "auto"))
	state.adapter = str(seen.get("adapter", ""))
	state.cfg_path = cfg
	state.record_path = record
	state.machine = seen
	state.unclean = StartLadder.unfinished(record)
	state.first_start = not StartLadder.clean_on(state.adapter, record)
	var limits := ConfigFile.new()
	if FileAccess.file_exists(cfg):
		limits.load(cfg)
	state.performance = GraphicsSettings.recommend_performance(TypedRead.int_of(seen, "available_mb", -1), read_performance(cfg), limits,
		str(seen.get("kind", "")) == "integrated")
	if not state.unclean and not state.first_start:
		state.selection = read_current(cfg)
		return state
	var preview: String = cfg + PREVIEW_SUFFIX
	remove(preview)
	if FileAccess.file_exists(cfg):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(cfg), ProjectSettings.globalize_path(preview))
	StartPick.settle("auto", seen, preview, rules, record)
	var safe: Dictionary = StartLadder.settle("auto", seen, preview, record, true)
	state.selection = read_current(preview)
	remove(preview)
	if state.unclean:
		var note: String = str(safe["note"]).trim_prefix("Indemma: ")
		state.why = note if not note.is_empty() else UNFINISHED
		state.open = true
		return state
	var marks: Dictionary = state.selection["marks"]
	var found: Dictionary = StartPick.pick(seen, rules)
	if str(marks.get(StartPick.KEY, "")) == str(found["row"]) and state.selection["preset"] == found["preset"] \
			and state.selection["renderer"] == found["renderer"]:
		state.pick = found
		if str(GraphicsSettings.stored(StartPick.KEY, "", cfg)).is_empty():
			state.first_auto = str(found["row"])
	state.why = LATER if state.pick.is_empty() else "%s %s" % [PICKED % StartPick.words(state.pick), LATER]
	state.open = state.seen_adapter() != state.adapter
	return state


static func remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func default_selection(preset: String, renderer: String = "auto") -> Dictionary:
	var rows: Dictionary = {"preset": preset, "base": preset if GraphicsSettings.PRESETS.has(preset) else "",
		"renderer": renderer, "warm_up": GraphicsSettings.WARM_DEFAULT, "land": GraphicsSettings.LAND_DETAIL_DEFAULT,
		"scale": AUTO_SCALE, "fps": AUTO_FPS, "vsync": true, "model_textures": GraphicsSettings.TEXTURES_DEFAULT,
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
	rows["vsync"] = RendererChoice.vsync_in(path)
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
	if same_rows(rows, auto, ["warm_up"]):
		rows["preset"] = "auto"
	elif named != "custom" and same_rows(rows, default_selection(named, renderer), free_rows(named)):
		rows["preset"] = named
	if named != "custom":
		rows["base"] = named
	return rows


static func same_rows(first: Dictionary, second: Dictionary, free: Array[String] = []) -> bool:
	for key: String in ROW_KEYS:
		if key == "vsync" or key in free:
			continue
		var one: Variant = first.get(key)
		var two: Variant = second.get(key)
		if one is float or two is float:
			if not is_equal_approx(TypedRead.num_of(one), TypedRead.num_of(two)):
				return false
		elif one != two:
			return false
	return true


static func free_rows(preset: String) -> Array[String]:
	var wanted: Dictionary = GraphicsSettings.PRESETS.get(preset, {})
	var free: Array[String] = []
	for key: String in GraphicsSettings.PRESET_START_ROWS:
		if not wanted.has(key):
			free.append(key)
	return free


static func name_of_rows(rows: Dictionary) -> String:
	var renderer: String = str(rows["renderer"])
	if same_rows(rows, default_selection("auto", renderer), ["warm_up"]):
		return "auto"
	for name: String in GraphicsSettings.PRESETS:
		if same_rows(rows, default_selection(name, renderer), free_rows(name)):
			return name
	return "custom"


static func with_preset(current: Dictionary, preset: String) -> Dictionary:
	if not GraphicsSettings.PRESETS.has(preset) and preset != "auto":
		return current.duplicate(true)
	var out: Dictionary = default_selection(preset, str(current.get("renderer", "auto")))
	if preset != "auto":
		for key: String in free_rows(preset):
			if current.has(key) and out.has(key):
				out[key] = current[key]
	out["vsync"] = current.get("vsync", true)
	out["warm_up"] = current.get("warm_up", GraphicsSettings.WARM_DEFAULT)
	var held: Dictionary = current.get("marks", {})
	out["marks"] = held.duplicate()
	return out


static func with_row(current: Dictionary, key: String, value: Variant) -> Dictionary:
	var out: Dictionary = current.duplicate(true)
	out[key] = value
	out["preset"] = name_of_rows(out)
	return out


func seen_adapter() -> String:
	if settings_path.is_empty():
		return ""
	var file := ConfigFile.new()
	if file.load(settings_path) != OK:
		return ""
	return str(file.get_value(SECTION, SEEN_KEY, ""))


func choose_preset(preset: String) -> void:
	first_auto = ""
	selection = with_preset(selection, preset)


func choose(key: String, value: Variant) -> void:
	if key == "display_driver":
		display_driver = str(value) if DISPLAY_WORDS.has(str(value)) else "auto"
		return
	first_auto = ""
	selection = with_row(selection, key, value)


static func performance_rows() -> Array[Dictionary]:
	return GraphicsSettings.performance_switches()


static func read_performance(path: String = RendererChoice.CFG) -> Dictionary[String, bool]:
	var values: Dictionary[String, bool] = {}
	for entry: Dictionary in GraphicsSettings.performance_switches():
		var key: String = str(entry["key"])
		values[key] = GraphicsSettings.performance_stored(key, path)
	return values


func choose_performance(key: String, on: bool) -> void:
	for entry: Dictionary in GraphicsSettings.performance_switches():
		if str(entry["key"]) == key:
			performance[key] = on
			edited[key] = on
			return


func skipped() -> String:
	var keys := PackedStringArray()
	for key: String in performance:
		if not performance[key]:
			keys.append(key)
	return ",".join(keys)


static func write_performance(values: Dictionary[String, bool], path: String = RendererChoice.CFG, adaptive: bool = false) -> PackedStringArray:
	var problems := PackedStringArray()
	for entry: Dictionary in GraphicsSettings.performance_switches():
		var key: String = str(entry["key"])
		if not values.has(key):
			continue
		var fallback: bool = GraphicsSettings.performance_default(key)
		var on: bool = values.get(key, fallback)
		if on == fallback and not adaptive:
			GraphicsSettings.performance_forget(key, path)
		elif not GraphicsSettings.performance_write(key, on, path):
			problems.append(str(entry["name"]))
	return problems


func apply() -> PackedStringArray:
	var problems: PackedStringArray = write(selection, cfg_path)
	problems.append_array(write_performance(edited, cfg_path, TypedRead.int_of(machine, "available_mb", -1) >= 0))
	StartLadder.launch(machine, cfg_path, record_path)
	if note_started() != OK:
		problems.append("launcher graphics preferences")
	return problems


static func write(rows: Dictionary, path: String = RendererChoice.CFG) -> PackedStringArray:
	var problems := PackedStringArray()
	if not RendererChoice.write_vsync(TypedRead.flag_of(rows.get("vsync", true)), path):
		problems.append("VSync")
	if str(rows["warm_up"]) == GraphicsSettings.WARM_DEFAULT:
		GraphicsSettings.forget(GraphicsSettings.WARM_KEY, path)
	elif not GraphicsSettings.write_warm_up(str(rows["warm_up"]), path):
		problems.append("the shader warm-up")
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


func note_started() -> Error:
	if settings_path.is_empty():
		return OK
	var file := ConfigFile.new()
	file.load(settings_path)
	file.set_value(SECTION, SEEN_KEY, adapter)
	file.set_value(SECTION, "display_driver", display_driver)
	DirAccess.make_dir_recursive_absolute(settings_path.get_base_dir())
	return AtomicFile.write_text(settings_path, file.encode_to_text())


static func choices_of(key: String) -> Array:
	match key:
		"preset":
			return PRESET_CHOICES.duplicate()
		"display_driver":
			return DISPLAY_WORDS.keys()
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
		"vsync", "full_textures":
			return [false, true]
	return []


static func word_of(key: String, value: Variant) -> String:
	match key:
		"preset":
			return PRESET_WORDS.get(str(value), str(value))
		"display_driver":
			return DISPLAY_WORDS.get(str(value), "Auto")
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
		"vsync", "full_textures":
			return "On" if TypedRead.flag_of(value) else "Off"
	return str(value)
