class_name UiScale
extends RefCounted

# The one owner of the interface's scale (docs/current/ui-style.md 1.2; ADR 0225, decided by Fable 2026-12-03 while the
# user was away): the root window's content_scale_factor, from Settings › Interface › UI scale. The project keeps its
# stretch (canvas_items over the 1280 x 800 design size, aspect expand), which alone would draw the interface at
# min(width / 1280, height / 800): 130 % in a 1040 px high window. UiScale sets the factor on top of it so that the
# interface is drawn at total(): "auto" grows half as fast as the window past the design size (1 + 0.5 * (stretch - 1),
# rounded down to 5 %), a step is that share; neither goes past the stretch itself, so the interface never has less room
# than the design size (a 150 % step in a 1040 px window is held at 130 %). Below the design size the stretch shrinks
# it as before. Nothing else sets a scale on the interface.

## The design size (project.godot's viewport size).
const DESIGN := Vector2(1280.0, 800.0)
## The settings' choices, in the order a menu shows them.
const SETTINGS: Array[StringName] = [&"auto", &"85", &"100", &"115", &"130", &"150"]
const DEFAULT: StringName = &"auto"
## The window's meta naming its setting, so a resize applies it again.
const SETTING_META: StringName = &"ui_scale_setting"

## The project's stretch for a window `window_size` large: what canvas_items / expand draws at with no factor.
static func stretch(window_size: Vector2) -> float:
	if window_size.x <= 0.0 or window_size.y <= 0.0:
		return 1.0
	return minf(window_size.x / DESIGN.x, window_size.y / DESIGN.y)

## The scale the interface is drawn at for `setting` in a window `window_size` large.
static func total(setting: StringName, window_size: Vector2) -> float:
	var most: float = stretch(window_size)
	if most <= 1.0:
		return most
	var wanted: float
	if setting != &"auto" and String(setting).is_valid_int():
		wanted = float(String(setting)) / 100.0
	else:
		wanted = floorf((1.0 + 0.5 * (most - 1.0)) * 20.0 + 0.001) / 20.0
	return clampf(wanted, 0.5, most)

## The setting `root` is drawn at (DEFAULT before any apply()).
static func setting_of(root: Window) -> StringName:
	return StringName(root.get_meta(SETTING_META, DEFAULT)) if root != null else DEFAULT

## A setting's words in a menu.
static func setting_name(setting: StringName) -> String:
	return "Auto" if setting == &"auto" else "%s %%" % setting

## Gives `root` the scale `setting` asks for, now and at every resize of the window.
static func apply(root: Window, setting: StringName) -> void:
	if root == null:
		return
	if not setting in SETTINGS:
		setting = DEFAULT
	var first: bool = not root.has_meta(SETTING_META)
	root.set_meta(SETTING_META, setting)
	refresh(root)
	if first:
		root.size_changed.connect(func() -> void: refresh(root))

## Sets `root`'s factor for its setting and its size now.
static func refresh(root: Window) -> void:
	var setting: StringName = StringName(root.get_meta(SETTING_META, DEFAULT))
	var window_size := Vector2(root.size)
	var wanted: float = total(setting, window_size) / stretch(window_size)
	if not is_equal_approx(root.content_scale_factor, wanted):
		root.content_scale_factor = wanted
