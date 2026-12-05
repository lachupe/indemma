# tier: fast
extends "res://tests/test_support.gd"

# Every window fits (FIX.739, the dialogs review of 2026-11-30; ADR 0235): at 1280x800 and 1920x1080, with the room
# panel at its standard share and at the widest a drag gives it, each window taken in by Hud.add_popup() and shown
# stands whole on the screen and inside the window area (ADR 0235, the user 2026-12-03: "Allow all dialogs to take
# space up to avatars HP bars": right of the player's frame, under the menu's row, above the action bar and the lower
# right, clear of the minimap), never over the player's frame. The windows drawn before a character is in (the account
# menu, the offline profiles) are measured with no room panel up, as they stand; the account screen's read-only view
# during play (FIX.470) too. Where a window's contents want more than the room there is, it reflows or scrolls; nothing
# runs off the screen. Synthetic, no map. The windows are those tests/window_region_smoke.gd finds by their ground. At
# 1920x1080 it runs at two UI scales (UiScale, ADR 0225): 100 % (the most logical room) and the 150 % step (held to
# the stretch: the least room, about the design size). Then tests/window_room_rule.gd (FIX.918): every window, the profile
# form and a long Settings page at 1280x800, 1280x720, 1536x864 and 1920x1080 use the width before they scroll.
#
#   ./run.sh --headless --script tests/window_fit_smoke.gd

const WindowRoomRule = preload("res://tests/window_room_rule.gd")
const SIZES: Array[Vector2i] = [Vector2i(1280, 800), Vector2i(1920, 1080)]
## The room panel's width shares: the standard one, and the widest (Hud.window_width(): 45 % of the viewport).
const ROOM_SHARES: Array[float] = [Hud.ROOM_SHARE, 0.45]
## The UI scales tried on the larger screen (ADR 0225).
const SCALES: Array[StringName] = [&"100", &"150"]
## Windows drawn before a character is in the game (the user, 2026-11-30): no room panel stands beside them.
const BEFORE_LOGIN: Array[String] = ["account_screen", "offline_screen"]

var failed: bool = false
var over: Array[String] = []
## Windows shown with more than one primary action at once (FEAT.431).
var two_primaries: Array[String] = []

func run() -> void:
	var scripts: Array[String] = []
	var all: Array[String] = []
	collect("res://src/runtime/hud", all)
	for path: String in all:
		if FileAccess.get_file_as_string(path).contains("HudStyle.window_ground(self"):
			scripts.append(path)
	var grown: bool = true
	while grown:
		grown = false
		for path: String in all:
			if scripts.has(path):
				continue
			var text: String = FileAccess.get_file_as_string(path)
			for parent: String in scripts.duplicate():
				if text.contains("extends \"%s\"" % parent):
					scripts.append(path)
					grown = true
					break
	scripts.sort()
	var cases: Array[Array] = [[SIZES[0], &"100"]]
	for scale: StringName in SCALES:
		cases.append([SIZES[1], scale])
	for case: Array in cases:
		var screen: Vector2i = case[0]
		var scale: StringName = case[1]
		for share: float in ROOM_SHARES:
			root.size = screen
			UiScale.apply(root, scale)
			var hud := Hud.new()
			hud.room_width_share = share
			root.add_child(hud)
			var console := ConsolePanel.new()
			hud.attach(console, [] as Array[Control])
			await settle()
			var room: Rect2 = hud.room_panel_rect()
			check(room.has_area(), "the room panel stands at %s, %.0f %%" % [screen, share * 100.0])
			var label: String = "%s at %s %%, room %.0f %%" % [screen, scale, share * 100.0]
			# Fresh windows for each Hud, as tests/window_region_smoke.gd makes them.
			var made: Array[Control] = []
			for path: String in scripts:
				var script := load(path) as GDScript
				var window := script.new() as Control if script != null and script.can_instantiate() else null
				if window != null:
					window.name = path.get_file().get_basename()
					made.append(window)
			check(made.size() >= 18, "the windows are found by their ground: %d" % made.size())
			for window: Control in made:
				window.visible = false
				hud.add_popup(window)
				if String(window.name) in BEFORE_LOGIN:
					# Before a character is in: the room panel is held back, the window stands whole.
					hud.base.visible = false
					await measure(hud, window, "%s before login" % label)
					hud.base.visible = true
					await settle()
				if String(window.name) == "account_screen":
					window.set(&"viewing", true)
					window.call(&"update_visible")
					await measure(hud, window, "%s viewing" % label)
					window.set(&"viewing", false)
					window.call(&"update_visible")
				elif not String(window.name) in BEFORE_LOGIN:
					await measure(hud, window, label)
				window.get_parent().queue_free()
			hud.windows.taken.clear()
			hud.queue_free()
			await settle()
	# Windows use the width before they scroll, and nothing is cut off (FIX.918; tests/window_room_rule.gd).
	var room_problems: Array[String] = await WindowRoomRule.new().run(self)
	for line: String in room_problems:
		print("WINDOW: " + line)
	check(room_problems.is_empty(), "every window uses the width before it scrolls, and nothing is cut off: %d problems"
		% room_problems.size())
	UiScale.apply(root, UiScale.DEFAULT)
	for line: String in over:
		print("OVER: " + line)
	check(two_primaries.is_empty(), "no window shows two primary actions at once: %s" % [two_primaries])
	check(over.is_empty(), "every window fits the window area, clear of the player's frame: %d over" % over.size())
	if not failed:
		print("PASS: every window fits the window area, clear of the player's frame")
	end_test(1 if failed else 0)

## Shows `window`, checks it whole on the screen, inside the window area (Hud.window_area()'s bounds: right of the
## player's frame, under the menu's row, above Hud.window_floor()) and clear of the player's frame, and hides it.
func measure(hud: Hud, window: Control, label: String) -> void:
	window.show()
	await settle(2)
	var rect: Rect2 = window.get_global_rect()
	var on_screen := Rect2(Vector2.ZERO, hud.screen)
	var left: float = hud.window_left()
	var area := Rect2(left, 0.0, hud.screen.x - left, hud.window_floor())
	var hp: Rect2 = hud.frame.get_global_rect() if hud.frame.is_visible_in_tree() else Rect2()
	# One primary action at a time (FEAT.431, the dialogs review page 2).
	var primaries: Array[String] = []
	for found: Node in window.find_children("*", "Button", true, false):
		var button := found as Button
		if button.is_visible_in_tree() and button.get_meta(HudStyle.ROLE, &"") == &"primary":
			primaries.append(button.text)
	if primaries.size() > 1:
		two_primaries.append("%s at %s: %s" % [window.name, label, primaries])
	if not on_screen.encloses(rect) or not area.grow(1.0).encloses(rect) or rect.intersects(hp):
		over.append("%s at %s: %s wants %s, the window area %s, the frame %s" % [window.name, label, rect,
			window.get_combined_minimum_size(), area, hp])
	window.hide()
	await settle()

func collect(folder: String, into: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			into.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		collect(folder.path_join(sub), into)
