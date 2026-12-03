# tier: fast
extends "res://tests/test_support.gd"

# Every window fits the screen (FIX.739, the dialogs review of 2026-11-30; ADR 0194): at 1280x800 and 1920x1080, with
# the room panel at its standard share and at the widest a drag gives it, each window taken in by Hud.add_popup() and
# shown stands whole on the screen. At its small size (the default in the game online) it stands clear of the room
# panel; at its large size it may stand over it. The windows drawn before a character is in (the account menu, the
# offline profiles) are measured with no room panel up, as they stand; the account screen's read-only view during play
# (FIX.470) beside it. The size button switches a window between its sizes. Where a window's contents want more than
# the room there is, it reflows or scrolls; nothing runs off the screen. Synthetic, no map. The windows are those
# tests/window_region_smoke.gd finds by their ground. At 1920x1080 it runs at two UI scales (UiScale, ADR 0225): 100 %
# (the most logical room) and the 150 % step (held to the stretch: the least room, about the design size).
#
#   ./run.sh --headless --script tests/window_fit_smoke.gd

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
	var toggled: bool = false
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
					# Before a character is in: the room panel is held back, the window stands whole (large).
					hud.base.visible = false
					await measure(hud, window, "%s before login" % label, false)
					hud.base.visible = true
					await settle()
				if String(window.name) == "account_screen":
					window.set(&"viewing", true)
					window.call(&"update_visible")
					await measure(hud, window, "%s viewing, small" % label, true)
					window.set(&"viewing", false)
					window.call(&"update_visible")
				elif not String(window.name) in BEFORE_LOGIN:
					await measure(hud, window, "%s small" % label, true)
				if window.has_method(&"fit_room") and String(window.name) != "offline_screen":
					if String(window.name) == "account_screen":
						window.set(&"viewing", true)
						window.call(&"update_visible")
					window.set_meta(WindowPlace.LARGE, true)
					await measure(hud, window, "%s large" % label, false)
					if String(window.name) == "account_screen":
						window.set(&"viewing", false)
						window.call(&"update_visible")
				if window.name == &"shop_window" and screen == SIZES[0] and share == ROOM_SHARES[1]:
					toggled = await try_toggle(hud, window, room)
				window.get_parent().queue_free()
			hud.windows.taken.clear()
			hud.queue_free()
			await settle()
	UiScale.apply(root, UiScale.DEFAULT)
	check(toggled, "the size button was tried on the shop window")
	for line: String in over:
		print("OVER: " + line)
	check(two_primaries.is_empty(), "no window shows two primary actions at once: %s" % [two_primaries])
	check(over.is_empty(), "every window fits: small beside the room panel, large and before login on the screen: %d over" % over.size())
	if not failed:
		print("PASS: every window fits the screen at both sizes, small ones beside the room panel")
	end_test(1 if failed else 0)

## Shows `window`, checks it whole on the screen and, when `clear_of_room`, clear of the room panel, and hides it.
func measure(hud: Hud, window: Control, label: String, clear_of_room: bool) -> void:
	window.show()
	await settle(2)
	var rect: Rect2 = window.get_global_rect()
	var on_screen := Rect2(Vector2.ZERO, hud.screen)
	var room: Rect2 = hud.room_panel_rect()
	# One primary action at a time (FEAT.431, the dialogs review page 2).
	var primaries: Array[String] = []
	for found: Node in window.find_children("*", "Button", true, false):
		var button := found as Button
		if button.is_visible_in_tree() and button.get_meta(HudStyle.ROLE, &"") == &"primary":
			primaries.append(button.text)
	if primaries.size() > 1:
		two_primaries.append("%s at %s: %s" % [window.name, label, primaries])
	if not on_screen.encloses(rect) or (clear_of_room and rect.intersects(room)):
		over.append("%s at %s: %s wants %s, room panel ends at %.0f, past the edge by %s" % [window.name, label, rect,
			window.get_combined_minimum_size(), room.end.x, (rect.end - on_screen.end).max(Vector2.ZERO)])
	window.hide()
	await settle()

## The size button on a window that narrows beside the room panel: shown, it switches small to large (wider, its
## choice kept) and back; closing the window forgets the choice (ADR 0194).
func try_toggle(hud: Hud, window: Control, room: Rect2) -> bool:
	window.show()
	await settle(2)
	var button := window.find_child(String(WindowPlace.SIZE_BUTTON), true, false) as Button
	check(button != null and button.is_visible_in_tree(), "the shop window's head has the size button beside the room panel")
	if button == null:
		window.hide()
		return false
	var small_rect: Rect2 = window.get_global_rect()
	check(not hud.windows.is_large(window), "in the game online the shop window opens small")
	button.pressed.emit()
	await settle(2)
	var large_rect: Rect2 = window.get_global_rect()
	check(hud.windows.is_large(window), "the size button makes it large")
	check(large_rect.size.x > small_rect.size.x, "large is wider: %s, small %s" % [large_rect, small_rect])
	check(Rect2(Vector2.ZERO, hud.screen).encloses(large_rect), "large stays on the screen: %s" % large_rect)
	button.pressed.emit()
	await settle(2)
	check(not hud.windows.is_large(window) and not window.get_global_rect().intersects(room),
		"the size button makes it small again, clear of the room panel: %s" % window.get_global_rect())
	button.pressed.emit()
	window.hide()
	await settle()
	check(not window.has_meta(WindowPlace.LARGE), "closing the window forgets the size chosen")
	hud.gate.offline = true
	check(hud.windows.is_large(window), "offline a window opens large")
	hud.gate.offline = false
	return true

func collect(folder: String, into: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			into.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		collect(folder.path_join(sub), into)
