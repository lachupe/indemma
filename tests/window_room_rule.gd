extends RefCounted

# Windows use the width before they scroll (FIX.918; the user, 2026-12-05: "Profile editor still has some strange lower
# sections you have to scroll into", "I'd like to fix dialogs sizes. There is enough horizontal space, but somehow we
# scroll down"): every HUD window (found by its ground, tests/hud_windows.gd), the profile editor's creation form bound
# to the real races, and a Settings page of many groups, opened at the game's least logical room and at 1280x720,
# 1536x864 (1920x1080 at 125 %) and 1920x1080 under the UI scale "auto". A window fails when something in it scrolls
# vertically while the room beside it still holds another column (WindowColumns, WindowPlace.spread()), or when it or
# anything in it outside a scroll stands cut off (beyond the window or the screen). Synthetic, no map.
#
# The least room: the game sets no least window size; under the project's stretch (canvas_items, aspect expand) and
# UiScale (ADR 0225) the interface never has less logical room than the design size, UiScale.DESIGN (1280x800).
#
# What scrolls: a window's scrolling body (HudStyle.scroll_body(), shrinkable()) shortened below its full height, or a
# ScrollContainer that takes the room it is given (no height of its own) with content taller than it. "Another column":
# what the window's WindowColumns grow by with one more; a window with none fails on any scroll with COLUMN_SPARE left. A list or
# gallery the window gives a fixed height (the portraits' strip) is a list, not the window scrolling.
#
# Run by tests/window_fit_smoke.gd (the same bare windows, so the leak allowance of those is shared): run() gives the
# problems found, empty where every window keeps the rule.

const HudWindows = preload("res://tests/hud_windows.gd")
const Store = preload("res://src/runtime/profile/profile_store.gd")
const Races = preload("res://src/runtime/profile/profile_races.gd")

const SIZES: Array[Vector2i] = [Vector2i(UiScale.DESIGN), Vector2i(1280, 720), Vector2i(1536, 864), Vector2i(1920, 1080)]
## Windows kept to one column by the user's word, with it: checked for nothing cut off, not for their scroll.
const ONE_COLUMN: Dictionary[String, String] = {
	"graphics_dialog": "the user, 2026-12-05: \"Windows - graphics shouldstay as it was - one column\"",
}
## The width a further column needs where the window has no WindowColumns of its own to say.
const COLUMN_SPARE: float = 320.0

var problems: Array[String] = []
var base: String = ""
var tree: SceneTree
var root: Window

## Opens every window at every size in `on` (the test's tree) and gives what breaks the rule.
func run(on: SceneTree) -> Array[String]:
	tree = on
	root = on.root
	base = "user://window-room-rule-%d" % OS.get_process_id()
	for screen: Vector2i in SIZES:
		root.size = screen
		UiScale.apply(root, UiScale.DEFAULT)
		var hud := Hud.new()
		root.add_child(hud)
		var console := ConsolePanel.new()
		hud.attach(console, [] as Array[Control])
		await wait_frames()
		var label: String = "%dx%d" % [screen.x, screen.y]
		for window: Control in HudWindows.made():
			hud.add_popup(window)
			await measure(hud, window, label, hud.windows.room())
			window.get_parent().queue_free()
		await profile_form(hud, label)
		await settings_page(hud, label)
		hud.windows.taken.clear()
		hud.queue_free()
		await wait_frames()
	UiScale.apply(root, UiScale.DEFAULT)
	return problems

func wait_frames(frames: int = 3) -> void:
	for i: int in range(frames):
		await tree.process_frame

## The profile editor's creation form, as the start shows it: bound to a store and the shipped races.
func profile_form(hud: Hud, label: String) -> void:
	var store := Store.new(base.path_join("profiles"), true)
	var screen := ProfileScreen.new()
	screen.visible = false
	hud.add_popup(screen, true)
	screen.bind(store, Races.new())
	screen.visible = true
	screen.show_creation()
	await measure(hud, screen, label + " creation", hud.windows.room())
	# FIX.918's acceptance: the profile editor shows every section with no scroll at every size tried.
	screen.show()
	await wait_frames(4)
	var scrolling: String = scrolls(screen)
	if not scrolling.is_empty():
		problems.append("ProfileScreen at %s creation: %s scrolls; the form must stand whole" % [label, scrolling])
	screen.get_parent().queue_free()

## A Settings page of many groups (the Interface tab as it grows), in the region the game gives it.
func settings_page(hud: Hud, label: String) -> void:
	var menu := EdgeMenu.new()
	menu.bindings = InputBindings.as_shipped()
	hud.add_child(menu)
	var registry: MenuRegistry = menu.registry
	var path: String = SettingsWindow.PATH + "/" + SettingsWindow.INTERFACE
	var order: int = 0
	for group: int in range(7):
		registry.add_separator(path, order, "Group %d" % group)
		order += 1
		for row: int in range(6):
			registry.add_check(StringName("test.g%d_r%d" % [group, row]), path, "A setting %d of group %d" % [row, group],
				func() -> void: pass, func() -> bool: return false, order)
			order += 1
	var window := SettingsWindow.new()
	window.registry = registry
	window.words_of = menu.text_of
	window.region = hud.settings_region
	hud.add_overlay(window)
	window.open(SettingsWindow.INTERFACE)
	await wait_frames(6)
	await measure(hud, window, label + " settings", hud.settings_region().size)
	window.queue_free()
	menu.queue_free()

## Shows `window`, checks it as the header says, hides it.
func measure(hud: Hud, window: Control, label: String, room: Vector2) -> void:
	window.show()
	await wait_frames(4)
	var rect: Rect2 = window.get_global_rect()
	var name_at: String = "%s at %s" % [window.name, label]
	if not Rect2(Vector2.ZERO, hud.screen).grow(1.0).encloses(rect):
		problems.append("%s: cut off by the screen: %s on %s" % [name_at, rect, hud.screen])
	var cut: String = cut_part(window, rect)
	if not cut.is_empty():
		problems.append("%s: %s" % [name_at, cut])
	var scrolling: String = "" if ONE_COLUMN.has(String(window.name)) else scrolls(window)
	if not scrolling.is_empty() and rect.size.x + spare(window) <= room.x:
		problems.append("%s: %s scrolls while %.0f px of the room's %.0f are left beside the window" % [name_at, scrolling,
			room.x - rect.size.x, room.x])
	window.hide()
	await wait_frames()

## What in `window` scrolls vertically, or "".
static func scrolls(window: Control) -> String:
	for body: Control in WindowPlace.bodies_of(window):
		var full: float = float(body.get_meta(HudStyle.BODY_FULL)) if body.has_meta(HudStyle.BODY_FULL) \
			else (body.get_child(0) as Control).get_combined_minimum_size().y
		if body.size.y + 1.0 < full:
			return "its body %s (%.0f of %.0f)" % [body.name, body.size.y, full]
	for found: Node in window.find_children("*", "ScrollContainer", true, false):
		var scroll := found as ScrollContainer
		if not scroll.is_visible_in_tree() or scroll.is_in_group(HudStyle.SCROLL_BODY_GROUP) or scroll.custom_minimum_size.y > 0.0:
			continue
		var content := scroll.get_child(0) as Control if scroll.get_child_count() > 0 else null
		if content != null and content.get_combined_minimum_size().y > scroll.size.y + 1.0:
			return "%s (%.0f of %.0f)" % [scroll.name, scroll.size.y, content.get_combined_minimum_size().y]
	return ""

## The width one more column of `window` needs: what its WindowColumns grow by with one more (INF where they stand in
## all they can), else COLUMN_SPARE for a window with none.
static func spare(window: Control) -> float:
	var least: float = INF
	var any: bool = false
	for found: Node in window.find_children("*", "Container", true, false):
		var sections := found as WindowColumns
		if sections == null or not sections.is_visible_in_tree():
			continue
		any = true
		if sections.columns < sections.columns_possible():
			least = minf(least, sections.width_for(sections.columns + 1) - sections.width_for(sections.columns))
	return least if any else COLUMN_SPARE

## A shown part of `window`, outside any scroll, that stands beyond the window's rect, or "".
static func cut_part(window: Control, rect: Rect2) -> String:
	var bounds: Rect2 = rect.grow(1.5)
	for found: Node in window.find_children("*", "Control", true, false):
		var part := found as Control
		if not part.is_visible_in_tree() or part.top_level or part.size == Vector2.ZERO or in_scroll(part, window):
			continue
		if not bounds.encloses(part.get_global_rect()):
			return "%s stands cut off: %s, the window %s" % [window.get_path_to(part), part.get_global_rect(), rect]
	return ""

static func in_scroll(part: Control, window: Control) -> bool:
	var up: Node = part.get_parent()
	while up != null and up != window:
		if up is ScrollContainer:
			return true
		up = up.get_parent()
	return false
