# tier: fast
extends "res://tests/test_support.gd"

# Every in-game window stands clear of the room info panel (FIX.451; the user, 2026-10-16 and 2026-11-12: only the
# large map (M) covers it), synthetic, no map:
#   - WindowPlace.window_rect() over a grid of window sizes, at 1280x800 and 1920x1080, with the room panel and the log shown
#     or hidden: never over the room panel or the minimap (Hud.clear_of_map()), never left of or above its region, inside
#     the screen where it fits;
#   - every window: a script that takes its ground from HudStyle.window_ground() (the mark of a window, FEAT.232), or
#     extends one, is made, taken in by Hud.add_popup() and shown at both sizes; its rect never meets the room
#     panel's, and stays on the screen;
#   - the regions windows that place themselves stand in (the sheet's and the loot dialog's dialog_region(), the
#     examine card's full_dialog_region(), Settings' settings_region()) never meet the room panel either;
#   - the windows that stand beside the card (WindowPlace.beside_rect(): the room details window, the Zone card) never
#     meet it, over a grid of card and window sizes and as the Details icon opens it (FIX.467);
#   - Godot's Window popups (the inventory's bulk and destination dialogs, the data program's question) pop up through
#     WindowPlace.popup() and never meet the room panel either (FEAT.256);
#   - the read-only Characters window (FIX.470) stands whole on the screen beside a room card of its default width;
#   - the window ground follows the palette: each preset's surface_window, and readable words on it.
#
#   ./run.sh --headless --script tests/window_region_smoke.gd

const SIZES: Array[Vector2i] = [Vector2i(1280, 800), Vector2i(1920, 1080)]
## Window scripts the test cannot make bare, with the reason. Empty: every window can be made with no arguments.
const CANNOT_MAKE: Dictionary[String, String] = {}

func window_scripts() -> Array[String]:
	var marked: Array[String] = []
	var all: Array[String] = []
	collect("res://src/runtime/hud", all)
	for path: String in all:
		if FileAccess.get_file_as_string(path).contains("HudStyle.window_ground(self"):
			marked.append(path)
	# A script that extends a window is a window too (the shop, guild, inn, trophies and skills windows).
	var grown: bool = true
	while grown:
		grown = false
		for path: String in all:
			if marked.has(path):
				continue
			var text: String = FileAccess.get_file_as_string(path)
			for parent: String in marked.duplicate():
				if text.contains("extends \"%s\"" % parent):
					marked.append(path)
					grown = true
					break
	marked.sort()
	return marked

func collect(folder: String, into: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			into.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		collect(folder.path_join(sub), into)

func run() -> void:
	# -- The placing rule, pure --
	var bad: Array[String] = []
	for screen: Vector2i in SIZES:
		var size := Vector2(screen)
		var room := Rect2(0.0, 120.0, 260.0, 380.0)
		var map := Rect2(size.x - 220.0, 22.0, 220.0, 220.0)
		var log := Rect2(4.0, size.y - 220.0, size.x * 0.4, 200.0)
		for shown: Array in [[true, true], [true, false], [false, true], [false, false]]:
			var room_now: Rect2 = room if shown[0] else Rect2()
			var log_now: Rect2 = log if shown[1] else Rect2()
			for width: float in [200.0, 480.0, 760.0, 1000.0, 1400.0]:
				for height: float in [120.0, 400.0, 640.0, 900.0]:
					var wanted := Vector2(width, height)
					var region: Rect2 = Hud.sheet_region(size, room_now, 0.0, Hud.MARGIN, log_now, map, wanted)
					for lift: float in [0.0, MapGate.CHARACTER_LIFT]:
						var placed: Rect2 = WindowPlace.window_rect(region, wanted, lift)
						var fits: bool = wanted.x <= region.size.x and wanted.y <= region.size.y
						if room_now.has_area() and placed.intersects(room_now):
							bad.append("%s over the room panel at %s" % [wanted, screen])
						elif placed.position.x < region.position.x or placed.position.y < region.position.y:
							bad.append("%s left of or above its region at %s" % [wanted, screen])
						elif fits and not Rect2(Vector2.ZERO, size).encloses(placed):
							bad.append("%s off the screen at %s though it fits" % [wanted, screen])
						elif placed.intersects(map):
							bad.append("%s on the minimap at %s" % [wanted, screen])
	check(bad.is_empty(), "window_rect() keeps every size clear of the room panel and the minimap, in its region, on the screen: %s" % [bad.slice(0, 6)])
	# beside_rect(), for the windows that stand beside the card: never over it, whatever the card's width and place.
	var beside_bad: Array[String] = []
	for screen: Vector2i in SIZES:
		var size := Vector2(screen)
		for panel: Rect2 in [Rect2(0.0, 120.0, size.x * 0.31, 380.0), Rect2(0.0, 120.0, size.x * 0.6, 500.0),
				Rect2(size.x * 0.7, 40.0, size.x * 0.25, 500.0), Rect2()]:
			for width: float in [200.0, 480.0, 880.0, 1400.0]:
				for height: float in [160.0, 600.0, 1200.0]:
					for least: Vector2 in [Vector2.ZERO, Vector2(360.0, 160.0)]:
						var placed: Rect2 = WindowPlace.beside_rect(panel, size, Vector2(width, height), 6.0, least)
						if panel.has_area() and placed.intersects(panel):
							beside_bad.append("%s beside %s at %s" % [Vector2(width, height), panel, screen])
	check(beside_bad.is_empty(), "beside_rect() never stands over the card: %s" % [beside_bad.slice(0, 6)])

	# -- Every window, through add_popup() --
	var scripts: Array[String] = window_scripts()
	check(scripts.size() >= 18, "the windows are found by their ground: %d scripts" % scripts.size())
	var made: Array[Control] = []
	for path: String in scripts:
		if CANNOT_MAKE.has(path):
			continue
		var script := load(path) as GDScript
		var window := script.new() as Control if script != null and script.can_instantiate() else null
		check(window != null, "%s can be made bare (else name it in CANNOT_MAKE with its reason)" % path)
		if window != null:
			window.name = path.get_file().get_basename()
			made.append(window)
	for screen: Vector2i in SIZES:
		root.size = screen
		var hud := Hud.new()
		# The room panel at its standard share of the width, not as wide as an empty room's words make it.
		hud.room_width_share = Hud.ROOM_SHARE
		root.add_child(hud)
		var console := ConsolePanel.new()
		hud.attach(console, [] as Array[Control])
		await settle()
		var room: Rect2 = hud.room_panel_rect()
		check(room.has_area(), "the room panel shows at %s" % screen)
		var on_screen := Rect2(Vector2.ZERO, Vector2(screen))
		for window: Control in made:
			if window.get_parent() != null:
				window.get_parent().remove_child(window)
			window.visible = false
			hud.add_popup(window)
			window.show()
			await settle(2)
			var rect: Rect2 = window.get_global_rect()
			check(not rect.intersects(room), "%s at %s stands clear of the room panel: %s and %s" % [window.name, screen, rect, room])
			# FIX.739: whole on the screen, no exception for a window wider than the room: it fits itself (fit_room()).
			check(on_screen.encloses(rect),
				"%s at %s stands on the screen: %s (wants %s, region %s)" % [window.name, screen, rect,
				window.get_combined_minimum_size(), hud.windows.region(window.get_combined_minimum_size())])
			# FEAT.438 slice 5 (the review: a minimum size let the shop and account overflow the free region at 1280x800):
			# whole inside the free region beside the room panel, not only on the screen.
			var free: Rect2 = hud.windows.region(rect.size)
			check(free.grow(1.0).encloses(rect),
				"%s at %s stands inside the free region: %s (region %s)" % [window.name, screen, rect, free])
			window.hide()
			var host: Node = window.get_parent()
			host.remove_child(window)
			host.queue_free()
		# FIX.470: the crown's read-only Characters window (MUME's `account` in the game) stands whole on the screen beside
		# the room card at the card's default width (FEAT.27's prose width), as in the live re-check of 2026-11-12.
		hud.room_width_share = 0.0
		hud.layout()
		var account: Control = (load("res://src/runtime/hud/account_screen.gd") as GDScript).new()
		account.set("chars", {"account": "a", "chars": [{"name": "Idwar", "race": "bn", "class": "war", "area": "Fornost",
			"logon": "today", "rent": "0", "delete": "never"}]})
		hud.add_popup(account)
		account.set("viewing", true)
		account.call("update_visible")
		await settle(2)
		var account_rect: Rect2 = account.get_global_rect()
		check(account.visible and on_screen.encloses(account_rect) and not account_rect.intersects(hud.room_panel_rect()),
			"the read-only Characters window at %s stands whole on the screen beside the room card: %s, the card %s"
			% [screen, account_rect, hud.room_panel_rect()])
		account.get_parent().queue_free()
		hud.room_width_share = Hud.ROOM_SHARE
		hud.windows.taken.clear()
		# A window much larger than the free area still never runs over the room panel.
		var huge := PanelContainer.new()
		huge.custom_minimum_size = Vector2(screen) * 0.9
		huge.visible = false
		HudStyle.window_ground(huge, 8.0)
		hud.add_popup(huge)
		huge.show()
		await settle(2)
		check(not huge.get_global_rect().intersects(room), "an oversized window at %s runs right and down, not over the room panel" % screen)
		# FEAT.256: Godot's own Window popups stand in the same region, at the inventory's two dialog sizes and the data
		# program's question as it opens itself.
		for wanted: Vector2i in [Vector2i(440, 180), Vector2i(460, 380), Vector2i(620, 0), Vector2i(900, 700)]:
			var asking := ConfirmationDialog.new()
			asking.dialog_text = "A question"
			asking.min_size = Vector2i(0, 0)
			hud.add_child(asking)
			WindowPlace.popup(asking, wanted)
			await settle(2)
			var asked := Rect2(Vector2(asking.position), Vector2(asking.size))
			check(asking.visible and not asked.intersects(room), "a Window popup of %s at %s stands clear of the room panel: %s and %s"
				% [wanted, screen, asked, room])
			asking.hide()
			asking.queue_free()
		var program := DataProgramDialog.new()
		hud.add_child(program)
		program.open(false)
		await settle(2)
		var program_rect := Rect2(Vector2(program.position), Vector2(program.size))
		check(program.visible and not program_rect.intersects(room), "the data program's question at %s stands clear of the room panel: %s and %s"
			% [screen, program_rect, room])
		program.hide()
		program.queue_free()
		# The regions the self-placing windows use.
		for named: Array in [["dialog_region", hud.dialog_region(Vector2(600, 500))], ["full_dialog_region", hud.full_dialog_region()],
				["settings_region", hud.settings_region()]]:
			check(not (named[1] as Rect2).intersects(room), "%s at %s is clear of the room panel" % [named[0], screen])
		# The windows that stand beside the card (FIX.467: the room details window ran back over the card's lines where
		# the screen was narrower than its width): opened as the Details icon opens it, at the standard share and wider.
		for share: float in [Hud.ROOM_SHARE, 0.45]:
			hud.room_width_share = share
			hud.layout()
			await settle(2)
			var card: Rect2 = hud.room_panel_rect()
			hud.info.open_details()
			await settle(2)
			var details: Rect2 = hud.info.details.get_global_rect()
			check(not details.intersects(card), "the room details window at %s, room share %.2f, stands clear of the room panel: %s and %s"
				% [screen, share, details, card])
			hud.info.details.dismiss()
		hud.room_width_share = Hud.ROOM_SHARE
		hud.queue_free()
		await settle()
	for window: Control in made:
		if is_instance_valid(window) and window.get_parent() == null:
			window.free()

	# -- The window ground follows the palette --
	var palette := HudPalette.new()
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var dialog := LogOffDialog.new()
	layer.add_child(dialog)
	for preset: StringName in HudPalette.presets():
		palette.set_preset(preset)
		palette.apply(root)
		await settle(1)
		var box := dialog.get_theme_stylebox(&"panel") as StyleBoxFlat
		check(box != null and box.bg_color.is_equal_approx(palette.colour(&"surface_window")),
			"%s: a window's ground is the preset's surface_window: %s" % [preset, box.bg_color if box != null else null])
		var ground: Color = palette.colour(&"surface_window")
		check(contrast(palette.colour(&"text"), ground) >= 7.0 and contrast(palette.colour(&"text_dim"), ground) >= 4.5,
			"%s: words read on the window ground (text %.1f, dim %.1f)" % [preset, contrast(palette.colour(&"text"), ground),
			contrast(palette.colour(&"text_dim"), ground)])
	palette.reset()
	palette.apply(root)
	layer.queue_free()
	await settle()
	if not failed:
		print("PASS: every window stands clear of the room panel and takes the palette's ground")
	end_test(1 if failed else 0)

var failed: bool = false

## WCAG contrast of `fore` over `back` (the ground taken as opaque).
static func contrast(fore: Color, back: Color) -> float:
	var a: float = fore.srgb_to_linear().get_luminance()
	var b: float = Color(back, 1.0).srgb_to_linear().get_luminance()
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)
