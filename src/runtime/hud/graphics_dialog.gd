class_name GraphicsDialog
extends PanelContainer

signal said(words: String)
signal renderer_chosen(choice: String)
signal shadows_chosen(on: bool)
signal cascades_chosen(count: int)
signal lighting_chosen()

const NOTE_RENDERER: String = "Applies on restart"
const NOTE_AT_ONCE: String = ""
const NOTE_PRESET: String = "Resets lighting and shadows along with display quality and frame rate"
const NOTE_SCALE: String = "Lower is faster and softer"
const NOTE_TEXTURES: String = "Sharper buildings and things; applies on restart"
const NOTE_CHARACTERS: String = "Sharper player characters; applies on restart"
const NOTE_CHARACTERS_WEB: String = "This renderer always draws Low"
const NOTE_DYNAMIC_SCALE: String = "Lowers the render scale when the graphics card falls behind; the render scale is the most"
const NOTE_ANTI_ALIASING: String = "Smooths jagged edges. SMAA is sharper, FXAA is faster and softer"
const NOTE_ANTI_ALIASING_COMPATIBILITY: String = "Compatibility draws edges without smoothing"
const NOTE_FULL_TEXTURES: String = "Sharper textures everywhere, four times the memory; applies on restart"
const NOTE_WARM: String = "Fewer stutters the first time a place is seen; applies at the next start"
const NOTE_FOR_THIS_RUN: String = "Set for this run"
const CHANGED: String = "Changed: "
const NOTE_PROPS: String = "How far off small things are drawn; rooms drawn from now on"
const NOTE_TREES: String = "The full models of trees, greenery, rocks and fences; applies at once"
const NOTE_TREES_LIGHT: String = "Light low-poly models of trees, greenery, rocks and fences; applies at once"
const NOTE_TREE_SHADOWS: String = "Near limits tree shadows to save GPU time in forests"
const NOTE_FEATURES: String = "Boulders, scree, crags and ruins the room words name; applies at once"
const NOTE_BARRIER: String = "Thickets and hedges; Light draws fewer stems and no scrub; rooms drawn from now on"
const LIGHTING_NAMES: Dictionary[String, String] = {"ssao": "Contact shadows", "ssr": "Surface reflections",
	"ssil": "Screen bounce", "sdfgi": "World bounce", "sdfgi_occlusion": "Block light leaks",
	"sdfgi_sky": "Bounce skylight", "sdfgi_energy": "Bounce strength", "ambient_fill": "Ambient fill"}
const LIGHTING_NOTES: Dictionary[String, String] = {
	"ssao": "Darkens corners and object bases. Low GPU cost",
	"ssr": "Reflects visible scenery on wet surfaces. Moderate GPU cost",
	"ssil": "Nearby colours spill onto visible surfaces. High GPU cost",
	"sdfgi": "Bounces light beyond the screen. High GPU and memory cost",
	"sdfgi_occlusion": "Reduces light through walls. Can leave dark patches",
	"sdfgi_sky": "Adds sky colour to indirect light",
	"sdfgi_energy": "Higher values brighten reflected light",
	"ambient_fill": "Lower values deepen shaded areas"}
const LIGHTING_TAILS: Dictionary[String, String] = {"ssao": "SSAO", "ssr": "SSR", "ssil": "SSIL", "sdfgi": "SDFGI",
	"sdfgi_occlusion": "sdfgi_use_occlusion", "sdfgi_sky": "sdfgi_read_sky_light", "sdfgi_energy": "sdfgi_energy",
	"ambient_fill": "ambient_light_energy share"}
const NOTE_LAND_LIGHT: String = "Natural uses sun and sky. Map is faster and more even"
const NOTE_LAND_LIGHT_COMPATIBILITY: String = "Compatibility uses Map lighting"
const NOTE_ATMOSPHERE: String = "Enhanced adds glow, haze and softer shadows. Classic is faster"
const NOTE_ATMOSPHERE_COMPATIBILITY: String = "Compatibility uses Classic atmosphere"
const NOTE_LIGHTING_OTHER: String = "Requires Forward+"
const NOTE_LAND_MESH: String = "Ground shape near you: 4x4 keeps cliff edges sharp, Adaptive is sharp only at cliffs, 2x2 and 1x1 are coarser and faster"
const NOTE_FINE: String = "Adds grain and relief to nearby ground and streets. Turn off to reduce GPU work."
const NOTE_WATER: String = "Foam, light on shallow beds, reflections of banks and far shores; High reflects further and costs more"
const NOTE_WATER_COMPATIBILITY: String = "Foam and light on shallow beds; this renderer draws no reflections"
const NOTE_FINE_COMPATIBILITY: String = "This renderer draws the ground without pictures"
const NOTE_LAND: String = "Off draws the land from the shipped levels alone, without the near detail"
const NOTE_LAND_COMPATIBILITY: String = "This renderer draws the land from the shipped levels alone"
const NOTE_CLOUDS: String = "Volumetric clouds have depth and light; slower on weak graphics"
const NOTE_CLOUDS_COMPATIBILITY: String = "This renderer always draws flat clouds"
const DEV_TEXTURES: String = "Meshy models; preview always High"
const DEV_TREES: String = "kit trees everywhere, conifers and firs too (tuned: %s)"
const DEV_TREES_ENV: String = "INDEMMA_TREE_TRIAL holds for this run"
const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")

var developer: bool = false
var renderer_choice: String = "auto"
var path: String = RendererChoice.CFG

var title := HudStyle.label("Graphics", HudStyle.WINDOW_SIZE, &"title")
var row_box := VBoxContainer.new()
var close_button := Button.new()
var pickers: Dictionary[String, OptionButton] = {}
var notes: Dictionary[String, Label] = {}
var feature_notes: Callable
var _feature_timer := Timer.new()
var setting_rows: Dictionary[String, SettingsWindow.Row] = {}
const RESTART_ROWS: PackedStringArray = ["renderer", "textures", "characters", "full_textures", "warm"]
var running: Dictionary[String, Variant] = {}
var restart_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"partial")
var row_labels: Dictionary[String, Label] = {}
var values: Dictionary[String, Array] = {}
var _filling: bool = false
var on_close: Callable
var _head: HBoxContainer

func _init() -> void:
	_feature_timer.wait_time = 1.0
	_feature_timer.timeout.connect(show_feature_notes)
	add_child(_feature_timer)
	name = "GraphicsDialog"
	visible = false
	WindowPlace.fit(self, &"list")
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(column)
	close_button.name = "Close"
	_head = HudStyle.window_head(title, close, [], close_button)
	column.add_child(_head)
	row_box.name = "Rows"
	row_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	restart_line.name = "RestartLine"
	restart_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	restart_line.visible = false
	column.add_child(restart_line)
	column.add_child(HudStyle.scroll_body(row_box))
	add_heading("Display and Preset")
	add_row("preset", "Preset")
	add_row("renderer", "Renderer")
	add_row("window", "Window")
	add_row("size", "Window size")
	add_row("fps", "Frame rate cap")
	add_row("vsync", "VSync")
	add_row("dim", "Dim when unused")
	add_row("scale", "Render scale")
	add_row("dynamic_scale", "Dynamic resolution")
	add_row("anti_aliasing", "Anti-aliasing")
	add_heading("Textures & shaders")
	add_row("textures", "Model textures")
	add_row("characters", "Character textures")
	add_row("full_textures", "Full-quality textures")
	add_row("warm", "Shader warm-up")
	add_heading("Lighting & shadows")
	add_row("atmosphere", "Atmosphere")
	add_row("land_light", "Terrain lighting")
	add_row("shadows", "Sun shadows")
	add_row("cascades", "Shadow cascades")
	add_row("tree_shadows", "Tree shadows")
	for row: String in GraphicsSettings.LIGHTING_ROWS:
		add_row(row, LIGHTING_NAMES[row])
	add_heading("Scenery")
	add_row("props", "Small-prop detail")
	add_row("trees", "Trees")
	add_row("clouds", "Sky clouds")
	add_heading("Terrain & water")
	add_row("water", "Water")
	add_row("features", "Land features")
	add_row("barrier", "Barrier detail")
	add_row("land", "Land detail")
	add_row("land_mesh", "Land mesh")
	add_row("fine", "Fine ground")
	add_row("atlas", "Atlas")

func add_heading(words: String) -> void:
	var group := VBoxContainer.new()
	group.name = "Group" + words.replace(" ", "")
	group.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	if row_box.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = float(HudStyle.GAP)
		row_box.add_child(gap)
	row_box.add_child(group)
	HudStyle.group_heading(group, words)

func add_row(key: String, words: String) -> void:
	var picker := OptionButton.new()
	picker.name = key.capitalize().replace(" ", "")
	picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	picker.fit_to_longest_item = false
	picker.clip_text = true
	HudStyle.keep_keys_away(picker)
	picker.item_selected.connect(func(index: int) -> void: picked(key, index))
	picker.item_selected.connect(func(_index: int) -> void: mark_restart.call_deferred())
	var made: SettingsWindow.Row = SettingsWindow.row(words, picker)
	made.name = "Row" + picker.name
	row_box.get_child(row_box.get_child_count() - 1).add_child(made)
	pickers[key] = picker
	notes[key] = made.note
	setting_rows[key] = made
	row_labels[key] = made.words

func open(choice: String) -> void:
	renderer_choice = choice
	refresh()
	visible = true

func close() -> void:
	if on_close.is_valid():
		on_close.call()
		return
	visible = false

func embed(closing: Callable) -> void:
	on_close = closing
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	title.visible = false
	_head.visible = false
	for body: Node in find_children("*", "ScrollContainer", true, false):
		(body as ScrollContainer).vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		body.remove_from_group(HudStyle.SCROLL_BODY_GROUP)
	custom_minimum_size.x = 0.0
	remove_meta(WindowPlace.SIZE_CLASS)
	add_to_group(SettingsWindow.ROWS_PAGE)

func set_developer(on: bool) -> void:
	developer = on
	if visible:
		refresh()

func noted(plain: String, tail: String) -> String:
	return plain + ("; " + tail if developer and not tail.is_empty() else "")

func refresh() -> void:
	_filling = true
	var adapter: int = RenderingServer.get_video_adapter_type()
	var rows: Dictionary = GraphicsSettings.preset_rows(path)
	var preset: String = GraphicsSettings.preset_of(rows)
	var preset_keys: Array = GraphicsSettings.PRESETS.keys()
	preset_keys.append("custom")
	fill("preset", preset_keys, preset_keys.map(func(name: String) -> String: return GraphicsSettings.PRESET_NAMES[name]), preset)
	var custom: int = values["preset"].find("custom")
	pickers["preset"].set_item_disabled(custom, true)
	notes["preset"].text = NOTE_PRESET
	fill("renderer", RendererChoice.CHOICES, RendererChoice.CHOICES.map(func(choice: String) -> String: return RendererChoice.NAMES[choice]),
		renderer_choice)
	notes["renderer"].text = NOTE_RENDERER
	var window: Window = get_window() if is_inside_tree() else null
	var mode: String = GraphicsSettings.mode_word(window.mode) if window != null else GraphicsSettings.window_mode_in(path)
	fill("window", GraphicsSettings.WINDOW_CHOICES, ["Windowed", "Fullscreen", "Borderless fullscreen"], mode)
	notes["window"].text = NOTE_AT_ONCE
	var sizes: Array[Vector2i] = GraphicsSettings.window_sizes(screen_size())
	var size: Vector2i = GraphicsSettings.window_size_in(path)
	if size == Vector2i.ZERO and window != null:
		size = window.size
	if not size in sizes:
		sizes.append(size)
	fill("size", sizes, sizes.map(func(each: Vector2i) -> String: return GraphicsSettings.size_name(each)), size)
	pickers["size"].disabled = mode != "windowed"
	notes["size"].text = NOTE_AT_ONCE if mode == "windowed" else "For the windowed mode"
	var fps: int = Engine.max_fps if path == RendererChoice.CFG or RendererChoice.fps_in(path) < 0 else RendererChoice.fps_in(path)
	fill("fps", RendererChoice.FPS_CHOICES, RendererChoice.FPS_CHOICES.map(func(each: int) -> String: return RendererChoice.fps_name(each)), fps)
	notes["fps"].text = NOTE_AT_ONCE
	fill("vsync", [false, true], ["Off", "On"], RendererChoice.vsync_in(path))
	notes["vsync"].text = "Sync to display refresh. Off may cause tearing."
	var scale_values: Array = ["auto"]
	var scale_names: Array = ["Auto (%s)" % RendererChoice.scale_name(RendererChoice.default_scale(adapter))]
	for each: float in RendererChoice.SCALE_CHOICES:
		scale_values.append(each)
		scale_names.append(RendererChoice.scale_name(each))
	var held: float = RendererChoice.scale_in(path)
	var scale: Variant = "auto" if held <= 0.0 or RendererChoice.scale_automatic(path) else held
	fill("scale", scale_values, scale_names, scale)
	var flagged: float = RendererChoice.scale_from(OS.get_cmdline_user_args())
	var fsr: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	notes["scale"].text = noted(NOTE_SCALE, "FSR" if fsr else "bilinear, FSR is Forward+ only") if flagged <= 0.0 \
		else noted(NOTE_FOR_THIS_RUN, "%s on the command line" % RendererChoice.scale_name(flagged))
	fill("dynamic_scale", [false, true], ["Off", "On"], GraphicsSettings.dynamic_scale_in(path))
	var dynamic_flag: String = RenderScale.dynamic_from(OS.get_cmdline_user_args())
	notes["dynamic_scale"].text = NOTE_DYNAMIC_SCALE if dynamic_flag.is_empty() \
		else noted(NOTE_FOR_THIS_RUN, "%s on the command line" % dynamic_flag)
	fill_anti_aliasing()
	var default_on: bool = ShaderWarmup.default_on(RenderPath.method(), RenderingServer.get_video_adapter_vendor(),
		RenderingServer.get_video_adapter_name())
	fill("textures", GraphicsSettings.TEXTURE_CHOICES, ["High (up to 1024 px)", "Low (up to 256 px)"],
		GraphicsSettings.model_textures_in(path))
	notes["textures"].text = noted(NOTE_TEXTURES, DEV_TEXTURES)
	fill("characters", GraphicsSettings.CHARACTER_TEXTURE_CHOICES, ["Low (1024 px)", "Medium (2048 px)", "High (4096 px)"],
		GraphicsSettings.character_textures_in(path))
	notes["characters"].text = NOTE_CHARACTERS_WEB if RenderPath.method() == "gl_compatibility" else NOTE_CHARACTERS
	fill("full_textures", [false, true], ["Off (compressed)", "On (uncompressed, 4x memory)"], GraphicsSettings.full_textures_in(path))
	notes["full_textures"].text = NOTE_FULL_TEXTURES
	fill("warm", GraphicsSettings.WARM_CHOICES, ["Auto (%s)" % ("on" if default_on else "off"), "On", "Off"],
		GraphicsSettings.warm_up_in(path))
	var forced: String = ShaderWarmup.forced_by(OS.get_cmdline_user_args())
	notes["warm"].text = NOTE_WARM if forced.is_empty() else noted(NOTE_FOR_THIS_RUN, "--warm-up=%s on the command line wins" % forced)
	fill("shadows", [true, false], ["On", "Off"], GraphicsSettings.shadows_in(path))
	notes["shadows"].text = "Casts shadows from buildings, trees and figures. High GPU cost"
	var shadows: bool = rows["shadows"]
	for key: String in ["cascades", "tree_shadows"]:
		pickers[key].disabled = not shadows
		setting_rows[key].set_enabled(shadows)
	fill("dim", GraphicsSettings.DIM_CHOICES, ["Off", "30 fps", "10 fps"], GraphicsSettings.dim_fps_in(path))
	notes["dim"].text = NOTE_AT_ONCE
	fill("cascades", GraphicsSettings.CASCADE_CHOICES, ["2 (faster)", "4 (sharper near you)"], GraphicsSettings.cascades_in(path))
	notes["cascades"].text = NOTE_AT_ONCE if shadows else "Requires sun shadows"
	fill("props", GraphicsSettings.PROP_CHOICES, GraphicsSettings.PROP_CHOICES.map(func(word: String) -> String:
		return "%s (%d m)" % [word.capitalize(), roundi(DrawReach.reach_of(PropDetail.PIECE, word))]), GraphicsSettings.prop_detail_in(path))
	notes["props"].text = NOTE_PROPS
	var trees: String = GraphicsSettings.tree_kit_in(path)
	if trees.is_empty():
		trees = GraphicsSettings.TREES_DEFAULT
	fill("trees", GraphicsSettings.TREE_CHOICES, ["Light (low poly)", "Full"], trees)
	var woods: String = ", ".join(NatureKit.trial_wood_names())
	var forced_trees: String = OS.get_environment(NatureKit.TREE_TRIAL_ENV)
	if forced_trees == "0" or forced_trees == "1":
		notes["trees"].text = noted(NOTE_FOR_THIS_RUN, DEV_TREES_ENV + "; " + DEV_TREES % woods)
	else:
		notes["trees"].text = noted(NOTE_TREES_LIGHT if trees == "light" else NOTE_TREES, DEV_TREES % woods)
	fill("tree_shadows", GraphicsSettings.TREE_SHADOW_CHOICES, ["Off", "Near (%d m)" % roundi(DrawReach.TREE_SHADOW_NEAR), "All"],
		GraphicsSettings.tree_shadows_in(path))
	notes["tree_shadows"].text = NOTE_TREE_SHADOWS if shadows else "Requires sun shadows"
	fill("features", [true, false], ["On", "Off"], GraphicsSettings.land_features_in(path))
	notes["features"].text = NOTE_FEATURES
	fill("barrier", GraphicsSettings.BARRIER_DETAIL_CHOICES, ["Auto (Full on Forward+)", "Full", "Light"],
		GraphicsSettings.barrier_detail_in(path))
	notes["barrier"].text = NOTE_BARRIER
	fill("land", GraphicsSettings.LAND_DETAIL_CHOICES, ["Off (drawn live)", "Low", "Medium", "High"],
		GraphicsSettings.land_detail_in(path))
	fill("land_mesh", GraphicsSettings.LAND_MESH_CHOICES, ["4x4 (sharp cliffs)", "Adaptive (4x4 at cliffs)", "2x2", "1x1"],
		GraphicsSettings.land_mesh_in(path))
	notes["land_mesh"].text = NOTE_LAND_MESH
	fill("atlas", [false, true], ["Off", "Auto"], GraphicsSettings.atlas_in(path))
	notes["atlas"].text = "Auto adds terrain shading at distant world zooms. No extra render pass."
	fill("fine", [true, false], ["On", "Off"], GraphicsSettings.ground_fine_in(path))
	notes["fine"].text = NOTE_FINE if LandBakeScript.available() else NOTE_FINE_COMPATIBILITY
	notes["land"].text = NOTE_LAND if LandBakeScript.available() else NOTE_LAND_COMPATIBILITY
	fill("clouds", GraphicsSettings.SKY_CLOUDS_CHOICES, ["Flat", "Volumetric"], GraphicsSettings.sky_clouds_in(path))
	fill("water", GraphicsSettings.WATER_CHOICES, ["Plain", "Low", "High"], GraphicsSettings.water_in(path))
	fill_lighting()
	for key: String in notes:
		notes[key].visible = not notes[key].text.is_empty()
	_filling = false
	mark_restart()

func fill_anti_aliasing(method: String = RenderPath.method()) -> void:
	var smooths: bool = AntiAliasing.offered(method)
	fill("anti_aliasing", GraphicsSettings.ANTI_ALIASING_CHOICES, GraphicsSettings.ANTI_ALIASING_CHOICES.map(func(word: String) -> String:
		return "Auto (%s)" % AntiAliasing.NAMES[AntiAliasing.drawn(word, method)] if word == "auto" else AntiAliasing.NAMES[word]),
		GraphicsSettings.anti_aliasing_in(path))
	pickers["anti_aliasing"].disabled = not smooths
	setting_rows["anti_aliasing"].set_enabled(smooths)
	var flag: String = AntiAliasing.flagged(OS.get_cmdline_user_args())
	if not smooths:
		notes["anti_aliasing"].text = NOTE_ANTI_ALIASING_COMPATIBILITY
	else:
		notes["anti_aliasing"].text = NOTE_ANTI_ALIASING if flag.is_empty() \
			else noted(NOTE_FOR_THIS_RUN, "%s on the command line" % flag)

func fill_lighting(method: String = RenderPath.method()) -> void:
	var lighting: Dictionary = GraphicsSettings.lighting_in(path, method)
	var forward: bool = method == "forward_plus"
	var compatible: bool = method == "gl_compatibility"
	fill("atmosphere", GraphicsSettings.ATMOSPHERE_CHOICES, ["Classic", "Enhanced"], lighting["atmosphere"])
	fill("land_light", GraphicsSettings.LAND_LIGHT_CHOICES, ["Map", "Natural"], lighting["land_light"])
	notes["atmosphere"].text = NOTE_ATMOSPHERE_COMPATIBILITY if compatible else NOTE_ATMOSPHERE
	notes["land_light"].text = NOTE_LAND_LIGHT_COMPATIBILITY if compatible else NOTE_LAND_LIGHT
	notes["clouds"].text = NOTE_CLOUDS_COMPATIBILITY if compatible else NOTE_CLOUDS
	notes["water"].text = NOTE_WATER_COMPATIBILITY if compatible else NOTE_WATER
	for key: String in ["atmosphere", "land_light"]:
		pickers[key].disabled = compatible
		setting_rows[key].set_enabled(not compatible)
	for row: String in GraphicsSettings.LIGHTING_ROWS:
		match row:
			"sdfgi_energy":
				fill(row, GraphicsSettings.SDFGI_ENERGY_CHOICES, GraphicsSettings.SDFGI_ENERGY_CHOICES.map(func(each: float) -> String:
					return "%.1f%s" % [each, " (default)" if is_equal_approx(each, 0.8) else ""]), lighting[row])
			"ambient_fill":
				fill(row, GraphicsSettings.AMBIENT_FILL_CHOICES, GraphicsSettings.AMBIENT_FILL_CHOICES.map(func(each: float) -> String:
					return "%d %%" % roundi(each * 100.0)), lighting[row])
			_:
				fill(row, [false, true], ["Off", "On"], lighting[row])
		var world_row: bool = row.begins_with("sdfgi_") or row == "ambient_fill"
		var active: bool = forward and (not world_row or bool(lighting["sdfgi"]))
		setting_rows[row].visible = not world_row or active
		setting_rows[row].set_enabled(active)
		pickers[row].disabled = not active
		notes[row].text = noted(LIGHTING_NOTES[row], LIGHTING_TAILS[row]) if forward else NOTE_LIGHTING_OTHER
	show_feature_notes()

func show_feature_notes() -> void:
	var said: Dictionary = feature_notes.call() if feature_notes.is_valid() else {}
	for row: String in said:
		if notes.has(row):
			notes[row].text = str(said[row])
	var compiling: bool = said.values().any(func(each: Variant) -> bool: return str(each).begins_with("Compiling"))
	if compiling and _feature_timer.is_stopped() and _feature_timer.is_inside_tree():
		_feature_timer.start()
	elif not compiling and not _feature_timer.is_stopped():
		_feature_timer.stop()
		fill_lighting()

func fill(key: String, items: Array, names: Array, chosen: Variant) -> void:
	var picker: OptionButton = pickers[key]
	picker.clear()
	for name: Variant in names:
		picker.add_item(str(name))
	values[key] = items
	var at: int = -1
	for index: int in range(items.size()):
		if typeof(items[index]) == typeof(chosen) and (is_equal_approx(float(items[index]), float(chosen))
				if (chosen is float) else items[index] == chosen):
			at = index
	picker.select(at)

func screen_size() -> Vector2i:
	if DisplayServer.get_name() == "headless":
		return Vector2i.ZERO
	var window: Window = get_window() if is_inside_tree() else null
	return DisplayServer.screen_get_usable_rect(window.current_screen if window != null else -1).size

func picked(key: String, index: int) -> void:
	if _filling or index < 0 or index >= (values.get(key, []) as Array).size():
		return
	var value: Variant = values[key][index]
	if key in GraphicsSettings.LIGHTING_ROWS:
		GraphicsSettings.write_lighting(key, value, path)
		lighting_chosen.emit()
		show_feature_notes()
		said.emit("%s: %s" % [LIGHTING_NAMES[key], pickers[key].get_item_text(index)])
		refresh()
		return
	match key:
		"preset":
			if value == "custom":
				return
			choose_preset(str(value))
		"renderer":
			renderer_choice = str(value)
			renderer_chosen.emit(renderer_choice)
			said.emit(RendererChoice.choose(renderer_choice))
		"window":
			var size: Vector2i = GraphicsSettings.window_size_in(path)
			GraphicsSettings.write_window(str(value), Vector2i.ZERO, path)
			GraphicsSettings.apply_window(get_window(), str(value), size)
			said.emit("Window: %s" % pickers[key].get_item_text(index))
		"size":
			var size: Vector2i = value
			GraphicsSettings.write_window("windowed", size, path)
			GraphicsSettings.apply_window(get_window(), "windowed", size)
			said.emit("Window size: %s" % GraphicsSettings.size_name(size))
		"vsync":
			if RendererChoice.write_vsync(bool(value), path):
				if path == RendererChoice.CFG:
					RendererChoice.apply_vsync(bool(value))
				said.emit("VSync: %s" % ("On" if value else "Off"))
			else:
				said.emit("Could not save VSync")
				refresh()
		"fps":
			Engine.max_fps = int(value)
			RendererChoice.write_fps(int(value), path)
			said.emit("Frame rate cap: %s" % RendererChoice.fps_name(int(value)))
		"scale":
			var scale: float = RendererChoice.default_scale(RenderingServer.get_video_adapter_type()) if value is String \
				else float(value)
			RendererChoice.write_scale(scale, path, value is String)
			RenderScale.choose(get_viewport(), scale)
			said.emit("Render scale: %s" % pickers[key].get_item_text(index))
		"dynamic_scale":
			GraphicsSettings.write_dynamic_scale(bool(value), path)
			var owner: RenderScale = RenderScale.owner_of(get_viewport())
			if path == GraphicsSettings.CFG and owner != null:
				owner.set_dynamic(bool(value))
			said.emit("Dynamic resolution: %s" % pickers[key].get_item_text(index))
		"anti_aliasing":
			GraphicsSettings.write_anti_aliasing(str(value), path)
			if AntiAliasing.flagged(OS.get_cmdline_user_args()).is_empty():
				AntiAliasing.lay(get_viewport(), str(value))
			said.emit("Anti-aliasing: %s" % pickers[key].get_item_text(index))
		"warm":
			GraphicsSettings.write_warm_up(str(value), path)
			said.emit("Shader warm-up: %s. %s" % [pickers[key].get_item_text(index), NOTE_WARM])
		"textures":
			GraphicsSettings.write_model_textures(str(value), path)
			said.emit("Model textures: %s. %s" % [pickers[key].get_item_text(index), NOTE_RENDERER])
		"characters":
			GraphicsSettings.write_character_textures(str(value), path)
			said.emit("Character textures: %s. %s" % [pickers[key].get_item_text(index), NOTE_RENDERER])
		"full_textures":
			GraphicsSettings.write_full_textures(bool(value), path)
			said.emit("Full-quality textures: %s. %s" % [pickers[key].get_item_text(index), NOTE_RENDERER])
		"shadows":
			GraphicsSettings.write_shadows(bool(value), path)
			shadows_chosen.emit(bool(value))
			said.emit("Sun shadows: %s" % pickers[key].get_item_text(index))
		"dim":
			GraphicsSettings.write_dim_fps(int(value), path)
			said.emit("Dim when unused: %s" % pickers[key].get_item_text(index))
		"cascades":
			GraphicsSettings.write_cascades(int(value), path)
			cascades_chosen.emit(int(value))
			said.emit("Shadow cascades: %s" % pickers[key].get_item_text(index))
		"props":
			GraphicsSettings.write_prop_detail(str(value), path)
			said.emit("Small-prop detail: %s. %s" % [pickers[key].get_item_text(index), NOTE_PROPS])
		"trees":
			GraphicsSettings.write_tree_kit(str(value), path)
			said.emit("Trees: %s. %s" % [pickers[key].get_item_text(index), notes[key].text])
		"tree_shadows":
			GraphicsSettings.write_tree_shadows(str(value), path)
			said.emit("Tree shadows: %s. %s" % [pickers[key].get_item_text(index), NOTE_TREE_SHADOWS])
		"features":
			GraphicsSettings.write_land_features(bool(value), path)
			said.emit("Land features: %s. %s" % [pickers[key].get_item_text(index), NOTE_FEATURES])
		"barrier":
			GraphicsSettings.write_barrier_detail(str(value), path)
			said.emit("Barrier detail: %s. %s" % [pickers[key].get_item_text(index), NOTE_BARRIER])
		"land":
			GraphicsSettings.write_land_detail(str(value), path)
			said.emit("Land detail: %s. %s" % [pickers[key].get_item_text(index), notes[key].text])
		"land_mesh":
			GraphicsSettings.write_land_mesh(str(value), path)
			said.emit("Land mesh: %s" % pickers[key].get_item_text(index))
		"atlas":
			if not GraphicsSettings.write_atlas(bool(value), path):
				said.emit("Could not save the atlas setting.")
		"fine":
			GraphicsSettings.write_ground_fine(bool(value), path)
			said.emit("Fine ground: %s. %s" % [pickers[key].get_item_text(index), notes[key].text])
		"atmosphere":
			GraphicsSettings.write_atmosphere(str(value), path)
			said.emit("Atmosphere: %s. %s" % [pickers[key].get_item_text(index), notes[key].text])
			lighting_chosen.emit()
			show_feature_notes()
		"clouds":
			GraphicsSettings.write_sky_clouds(str(value), path)
			said.emit("Sky clouds: %s. %s" % [pickers[key].get_item_text(index), notes[key].text])
			lighting_chosen.emit()
			show_feature_notes()
		"land_light":
			GraphicsSettings.write_land_light(str(value), path)
			said.emit("Terrain lighting: %s. %s" % [pickers[key].get_item_text(index), notes[key].text])
			lighting_chosen.emit()
			show_feature_notes()
		"water":
			GraphicsSettings.write_water(str(value), path)
			said.emit("Water: %s" % pickers[key].get_item_text(index))
			lighting_chosen.emit()
			show_feature_notes()
	refresh()

func choose_preset(name: String) -> void:
	var preset: Dictionary = GraphicsSettings.PRESETS[name]
	GraphicsSettings.store_preset(name, path)
	Engine.max_fps = int(preset["fps"])
	RenderScale.choose(get_viewport(), float(preset["scale"]))
	var owner: RenderScale = RenderScale.owner_of(get_viewport())
	if owner != null and RenderScale.dynamic_from(OS.get_cmdline_user_args()).is_empty():
		owner.set_dynamic(bool(preset.get("dynamic_scale", GraphicsSettings.DYNAMIC_SCALE_DEFAULT)))
	if AntiAliasing.flagged(OS.get_cmdline_user_args()).is_empty():
		AntiAliasing.lay(get_viewport(), str(preset["anti_aliasing"]))
	shadows_chosen.emit(bool(preset["shadows"]))
	cascades_chosen.emit(int(preset["cascades"]))
	lighting_chosen.emit()
	show_feature_notes()
	said.emit("Graphics: %s" % GraphicsSettings.PRESET_NAMES[name])

func mark_restart() -> void:
	var waiting: PackedStringArray = []
	for key: String in RESTART_ROWS:
		if not pickers.has(key):
			continue
		var now: Variant = selected(key)
		if not running.has(key):
			running[key] = now
		var note: Label = notes[key]
		var changed: bool = now != running[key]
		if changed:
			waiting.append(row_words(key))
			if not note.text.begins_with(CHANGED):
				note.text = CHANGED + note.text
		elif note.text.begins_with(CHANGED):
			note.text = note.text.trim_prefix(CHANGED)
		HudStyle.tint(note, &"partial" if changed else &"text_dim")
	restart_line.text = "" if waiting.is_empty() else "%s waiting for a restart: %s." % [
		"1 change" if waiting.size() == 1 else "%d changes" % waiting.size(), ", ".join(waiting)]
	restart_line.visible = not waiting.is_empty()

func row_words(key: String) -> String:
	return row_labels[key].text if row_labels.has(key) else key

func selected(key: String) -> Variant:
	var at: int = pickers[key].selected
	return values[key][at] if at >= 0 and at < (values[key] as Array).size() else null
