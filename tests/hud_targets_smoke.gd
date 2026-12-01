# tier: fast
extends "res://tests/test_support.gd"

# Click targets in play (FIX.452; docs/current/ui-style.md, its targets), synthetic, no map: the HUD laid out at 1280x800
# and 1920x1080 with the log attached, a room shown with figures in it, effects up and the room details window open;
# every visible pressable control (a BaseButton taking the pointer) has a hit area of at least HudStyle.HIT x HIT,
# unless it carries HudStyle.UNDER_FLOOR with one of HudStyle.TARGET_EXCEPTIONS' reasons; the room list's rows are
# HudStyle.ROW high.
#
#   ./run.sh --headless --script tests/hud_targets_smoke.gd

const SIZES: Array[Vector2i] = [Vector2i(1280, 800), Vector2i(1920, 1080)]

var failed: bool = false

func run() -> void:
	check(RoomList.ROW >= HudStyle.ROW, "the room list's rows are %d high: %d" % [HudStyle.ROW, RoomList.ROW])
	var close: Button = HudStyle.close_button()
	check(close.get_theme_font_size("font_size") >= HudStyle.WINDOW_SIZE and close.custom_minimum_size.x >= 28.0
		and close.custom_minimum_size.y >= 28.0, "the close x is at least %d px in a 28 px hit area (FIX.693)" % HudStyle.WINDOW_SIZE)
	close.free()
	for screen: Vector2i in SIZES:
		root.size = screen
		var hud := Hud.new()
		root.add_child(hud)
		var console := ConsolePanel.new()
		hud.attach(console, [] as Array[Control])
		await settle()
		hud.info.show_room("The Prancing Pony", "A warm room.", "117089", "117089")
		var people: Array[Dictionary] = [{"id": 1, "name": "Barliman Butterbur", "type": "npc", "position": "standing"},
			{"id": 2, "name": "a hobbit", "type": "npc", "position": "sitting"}]
		hud.info.show_present_entries(people, [] as Array[Dictionary])
		hud.layout()
		await settle(3)
		var under: Array[String] = []
		for node: Node in hud.find_children("*", "Button", true, false):
			var x := node as Button
			if x.text == "×" and x.is_visible_in_tree():
				check(x.get_theme_font_size("font_size") >= HudStyle.CLOSE_SIZE and x.size.x >= HudStyle.CLOSE_HIT - 0.5
					and x.size.y >= HudStyle.CLOSE_HIT - 0.5, "at %s the close x %s is under the close size" % [screen, hud.get_path_to(x)])
		for node: Node in hud.find_children("*", "BaseButton", true, false):
			var button := node as BaseButton
			if not button.is_visible_in_tree() or button.mouse_filter != Control.MOUSE_FILTER_STOP:
				continue
			var reason: StringName = button.get_meta(HudStyle.UNDER_FLOOR, &"")
			if reason != &"":
				check(HudStyle.TARGET_EXCEPTIONS.has(reason), "%s names a known reason: %s" % [button.name, reason])
				continue
			var hit: Vector2 = button.size
			if hit.x < HudStyle.HIT - 0.5 or hit.y < HudStyle.HIT - 0.5:
				under.append("%s %s (%s)" % [hud.get_path_to(button), hit, (button as Button).text if button is Button else ""])
		check(under.is_empty(), "at %s every pressable control is at least %d x %d: %d under: %s" % [screen, HudStyle.HIT,
			HudStyle.HIT, under.size(), under])
		hud.queue_free()
		await settle()
	if not failed:
		print("PASS: every pressable control in play meets the 24 px floor")
	end_test(1 if failed else 0)
