# tier: fast
extends "res://tests/test_support.gd"

# FEAT.219, synthetic: no map and no UI until a character is in ("until char loads, do not show any UI elements"). One
# state, StartController.in_game, drives MapGate.set_in_game(): the veil over the 3D view and the one rule MapGate.refresh()
# (status panel, action bar, room, avatar, minimap, compass, clock, log held back; settings, profile windows and the
# loading status untouched); no network (a link that only records being opened, fed MMapper.Session.State by hand).
#
#   - the start window asked for: no map drawn, and the transcript not forced up;
#   - offline: still not drawn at the list of profiles; drawn once a profile is played;
#   - online: connecting and a login prompt (`game` "menu") keep it hidden (the log too);
#     `game` "playing" draws it; MUME gone brings the start window and the veil back;
#   - FIX.862: logged in with no map yet, the card leaves "At the menu" once the character is in; its line once;
#   - FEAT.195: `game` "void" keeps the world and the HUD, the room panel and the pill say the void, tells keep floating;
#     the next "playing" is back; a drop to the menu veils it and clears the stale tells;
#   - FEAT.237: a real run with no start window (--no-profile) is logged in once MMapper speaks, and gated the same;
#   - a run with no start window (a test, --profile=) is in from the start;
#   - FIX.1515, with the loading line showing in play (1920x1080, 1280x720): at most 560 wide, at the top centre under the
#     status strip, no band at the bottom, its foot reported at the top, over no panel, button or log line; every window (and a 24-row Characters window) clear of it (the minimap they may cover),
#     inside the window area (ADR 0235: right of the HP bars, under the line, above the action bar) and off the player's frame; the
#     inventory fills most of the area.
#
#   ./run.sh --headless --script tests/startup_in_game_smoke.gd

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const AccountScreenScript = preload("res://src/runtime/hud/account_screen.gd")
const WindowFrameSmoke = preload("res://tests/window_frame_smoke.gd")

var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func drawn(hud: Hud) -> bool:
	return not hud.gate.veil.is_visible_in_tree() and hud.minimap.visible and hud.game_clock.visible

## Every in-game panel the rule holds back, and the ones it must leave alone.
func held_back(hud: Hud) -> Array[CanvasItem]:
	return [hud.frame, hud.info, hud.stats, hud.system, hud.fight_row, hud.bars, hud.minimap, hud.compass, hud.game_clock, hud.console]

func hidden(hud: Hud) -> bool:
	for panel: CanvasItem in held_back(hud):
		if panel.is_visible_in_tree():
			return false
	return hud.gate.veil.is_visible_in_tree()

func session(game: String, upstream: String = "connected") -> Array:
	return [[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": upstream, "game": game}]]

func run() -> void:
	# The rule, line to state (MMapper reads the line, FEAT.195): `game` "void" is in the game, not playing; gone wins.
	var void_state: SessionState = SessionState.of({"upstream": "connected", "game": "void"})
	check(void_state.in_game and void_state.in_void and not void_state.playing and not void_state.away(), "`game` void: in the game, in the void")
	check(not SessionState.of({"upstream": "disconnected", "game": "void"}).in_game, "MUME gone: not in the game, void or not")
	check(not SessionState.of({"upstream": "connected", "game": "menu"}).in_game, "`game` menu: not in the game")
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	link.attached = false
	link.driving = false
	link.open_state = ""
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	var hud: Hud = app.hud
	var start: StartController = app.start_controller
	check(start.in_game and drawn(hud), "no start window asked for: the map is drawn")

	app.profiles = ProfileStoreScript.new("user://startup_in_game_smoke_nowhere", false)
	app.profiles.create({"name": "Idwar", "side": "free", "race": "man", "class": "warrior", "mode": "explorer"})
	app.profiles.create_offline({"name": "Idwar", "race": "man", "class": "warrior"})

	# -- Offline --
	start.open_start()
	await settle()
	check(not start.in_game and hidden(hud), "the start window: no map drawn")
	check(not hud.gate.terminal_login, "and the transcript is not forced up offline")
	check(app.loading_panel.get_parent() == hud.popup_layer and start.screen.is_visible_in_tree() and hud.popup_layer.visible,
		"the start window, and the layer of the profile windows and the loading status, are untouched")
	check(hud.menu_layer.visible, "the settings layer is untouched")
	start.screen.offline_button.pressed.emit()
	await settle()
	check(start.phase == "offline_list" and not start.in_game and hidden(hud), "the list of profiles: still no map")
	start.offline_screen.play_button.pressed.emit()
	await settle()
	check(start.phase == "offline" and start.in_game and drawn(hud), "a profile played: the map is drawn")
	check(link.opened == 0, "no link was opened")

	# -- The rule: a panel's own toggle still holds once the character is in --
	check(start.in_game and hud.frame.is_visible_in_tree() and hud.info.is_visible_in_tree() and hud.console.is_visible_in_tree(),
		"in the game: the avatar, the room and the log show")
	hud.gate.apply_minimap_option(false)
	await settle()
	check(not hud.minimap.visible, "the user's minimap option off: hidden in the game")
	hud.gate.set_in_game(false)
	hud.gate.set_in_game(true)
	await settle()
	check(not hud.minimap.visible, "and still hidden after the gate lets go")
	hud.gate.apply_minimap_option(true)
	await settle()
	check(hud.minimap.visible, "the option back on: shown")

	# -- Online --
	start.open_start()
	await settle()
	check(hidden(hud), "the start window again: no map")
	start.phase = "choose"
	start.connect_now()
	await settle()
	check(start.phase == "connecting" and hidden(hud), "connecting: no map, no UI")
	link.feed(session("menu"))
	await settle()
	check(start.phase == "in" and hidden(hud) and not hud.console.is_visible_in_tree(), "MUME's login or menu: no map, no UI, no log")
	# FIX.862: logged in while the map still loads (no room to show yet): the card says the menu, its line once, and
	# leaves the menu as soon as MUME says the character is in.
	var menu_line: String = str(AwayWords.of("menu")[1])
	check(app.catalogue == null and hud.info.title.text == AwayWords.of("menu")[0], "at the menu with no map yet: the card says so: '%s'" % hud.info.title.text)
	var card_text: String = hud.info.description.get_parsed_text() + "|" + hud.info.exits.get_parsed_text() + "|" + hud.info.title.tooltip_text
	check(card_text.count(menu_line) == 1, "the away card's line shows once: %s" % card_text)
	link.feed([[Protocol.CHAR_NAME, {"name": "Idwar"}]])
	await settle()
	check(app.game_away.is_empty() and hud.info.title.text != AwayWords.of("menu")[0] and not menu_line in hud.info.exits.get_parsed_text(),
		"the character in during the load: the card leaves the menu: '%s' / '%s'" % [hud.info.title.text, hud.info.exits.get_parsed_text()])
	link.feed(session("playing"))
	await settle()
	check(start.in_game and drawn(hud), "`game` playing: the map is drawn")
	# -- FEAT.195: the void is in the game: the world and the HUD stay, the room panel says so, tells keep floating --
	hud.messages.add("Someone tells you 'hello'")
	link.feed([[Protocol.CHAR_VITALS, {"hp": 80, "maxhp": 100}]])
	link.feed(session("void"))
	await settle()
	link.attached = true
	check(not app.vitals.vitals.is_empty(), "in the void the vitals stay: %s" % app.vitals.vitals)
	check(app.contexts.session.gate.playing(), "and the bottom bars with them")
	link.attached = false
	check(hud.info.exits.get_parsed_text() == AwayWords.of("void")[1], "the room panel's line says how to come back: %s" % hud.info.exits.get_parsed_text())
	link.feed([[Protocol.ROOM_INFO, {"id": 1, "name": "The Void", "exits": {}}]])
	await settle()
	check(app.game_away == "void", "a Room.Info in the void does not bring the character back")
	check(start.in_game and drawn(hud) and app.game_away == "void", "`game` void: still drawn, the character away in the void")
	check(hud.info.title.text == AwayWords.of("void")[0] and hud.link.away == AwayWords.pill("void"),
		"the room panel and the status pill say the void: %s, %s" % [hud.info.title.text, hud.link.away])
	check(hud.messages.lines().size() == 1, "in the void a tell keeps floating")
	link.feed(session("playing"))
	await settle()
	check(start.in_game and app.game_away.is_empty(), "the next command: back in the game")
	link.feed(session("void"))
	link.feed(session("menu"))
	await settle()
	check(not start.in_game and hidden(hud) and hud.messages.lines().is_empty(), "idled out to the menu: no map, and no stale tell")
	link.feed(session("playing"))
	await settle()
	link.feed(session("playing", "disconnected"))
	await settle()
	check(not start.in_game and hidden(hud) and start.screen.visible, "MUME gone: the start window and no map")

	# -- FEAT.237: a real run with no start window (the live driver's --no-profile) is gated as soon as MMapper speaks --
	start.screen.close()
	start.phase = "idle"
	start.set_in_game(true)
	link.attached = true
	app.contexts.host_persist = func() -> bool: return true
	link.feed(session("menu"))
	await settle()
	check(start.phase == "in" and not start.in_game and hidden(hud), "an online run with no start window: no map, no UI at MUME's login")
	link.feed(session("playing"))
	await settle()
	check(start.in_game and drawn(hud), "and drawn once the character is in")
	link.feed(session("playing", "disconnected"))
	await settle()
	check(hidden(hud) and start.screen.visible, "MUME gone: the start window, as in any online run")
	app.contexts.host_persist = func() -> bool: return false
	link.attached = false

	# -- FEAT.220: the loading panel at the bottom above the action bar, the character screens above it, at the usual sizes --
	for window: Vector2i in [Vector2i(1280, 800), Vector2i(1920, 1080)]:
		root.size = window
		await settle(4)
		var panel: LoadingPanel = app.loading_panel
		panel.visible = true
		start.open_start()
		start.screen.offline_button.pressed.emit()
		await settle(4)
		panel.place()
		var list_rect: Rect2 = start.offline_screen.get_global_rect()
		var screen_height: float = root.get_visible_rect().size.y
		# The user, 2026-12-04: "On login the window is not in the middle": before a character is in, the hidden
		# player's frame leaves no room on the left (Hud.window_left()).
		var screen_width: float = root.get_visible_rect().size.x
		check(app.hud.window_left() == 0.0 and absf(list_rect.get_center().x - screen_width * 0.5) <= 2.0,
			"%s: before login the window stands in the middle across: %s on %.0f" % [window, list_rect, screen_width])
		check(panel.position.y > screen_height * 0.5, "%s: the loading panel is in the lower half: %s" % [window, panel.get_global_rect()])
		var bar: Control = app.hud.fight_row
		check(not bar.is_visible_in_tree(), "%s: no action bar before the character is in" % window)
		app.hud.gate.set_in_game(true)
		await settle(4)
		panel.place()
		check(bar.is_visible_in_tree() and not panel.get_global_rect().intersects(bar.get_global_rect()),
			"%s: in the game the loading panel stands above the action bar: %s against %s" % [window, panel.get_global_rect(), bar.get_global_rect()])
		app.hud.gate.set_in_game(false)
		await settle(4)
		panel.place()
		check(not panel.get_global_rect().intersects(list_rect) and list_rect.get_center().y < screen_height * 0.5, "%s: the profile list is above the middle and clear of it: %s" % [window, list_rect])
		start.offline_screen.new_button.pressed.emit()
		await settle(4)
		panel.place()
		var creation: Rect2 = app.profile_screen.get_global_rect()
		check(not panel.get_global_rect().intersects(creation) and creation.position.y >= 0.0, "%s: character creation is clear of the loading panel and the top: %s" % [window, creation])
		app.profile_screen.back_button.pressed.emit()
		await settle(2)
		panel.visible = false
		start.phase = "offline"
		start.offline_screen.close()

	# -- 2026-12-03 (the verdict on the UI package: the in-play line lay over the Characters window's rows and over the
	# action bar): with the line showing in play, it covers no window, no part of the action block or the lower right;
	# windows may cover the minimap (the user, 2026-12-03: "Dialogs may cover minimap") --
	start.open_start()
	start.screen.offline_button.pressed.emit()
	await settle()
	start.offline_screen.play_button.pressed.emit()
	await settle(4)
	check(start.in_game and drawn(hud), "in play again for the loading line's rule")
	var line_panel: LoadingPanel = app.loading_panel
	var settling := StartupMonitor.new()
	settling.log_path = ""
	settling.start_run("x.xml")
	settling.begin("map")
	settling.end("map")
	check(not settling.may_open_view() and settling.may_open_view(), "the view asked for and opened")
	settling.end("view")
	settling.note_frame(16.0)
	line_panel.bind(settling)
	for window: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		root.size = window
		await settle(4)
		check(line_panel.visible and line_panel.in_play() and line_panel.title.text.begins_with("Settling"),
			"%s: the line shows, in play: %s" % [window, line_panel.title.text])
		var line: Rect2 = line_panel.get_global_rect()
		check(line.size.x <= LoadingPanel.IN_PLAY_WIDTH + 1.0, "%s: in play the line is at most %d wide: %s"
			% [window, LoadingPanel.IN_PLAY_WIDTH, line])
		check(WindowPlace.bottom_band() == 0.0 and is_equal_approx(WindowPlace.top_band(), line.end.y),
			"%s: in play the line takes no band at the bottom and reports its foot at the top: %s, %s" % [window, WindowPlace.bottom_band(), WindowPlace.top_band()])
		var slot: Rect2 = hud.loading_slot()
		var centred: float = clampf((hud.screen.x - line.size.x) * 0.5, slot.position.x, slot.end.x - line.size.x)
		check(absf(line.position.x - centred) <= 1.0, "%s: the line is centred in its slot: %s, slot %s" % [window, line, slot])
		check(line.position.y >= hud.top_strip.get_rect().end.y and line.position.y <= hud.top_strip.get_rect().end.y + 2.0 * Hud.MARGIN,
			"%s: the line stands right under the status strip: %s, strip %s" % [window, line, hud.top_strip.get_rect()])
		for part: Control in [hud.fight_row, hud.bars, hud.system, hud.stats, hud.console, hud.minimap, hud.frame, hud.info, hud.menu_back]:
			check(not part.is_visible_in_tree() or not line.intersects(part.get_global_rect()),
				"%s: in play the line covers no panel, button or log line: %s over %s %s"
				% [window, line, part.name, part.get_global_rect()])
		check(not hud.group_rect().has_area() or not line.intersects(hud.group_rect()), "%s: the line covers no roster: %s over %s" % [window, line, hud.group_rect()])
		if is_instance_valid(hud.unread_banner):
			var banner: Control = hud.unread_banner
			var banner_was: bool = banner.visible
			banner.show()
			hud.queue_layout()
			await settle(2)
			check(banner.get_global_rect().position.y >= line.end.y or not banner.get_global_rect().intersects(line),
				"%s: the banner stands under the line while it shows: %s, %s" % [window, banner.get_global_rect(), line])
			banner.visible = banner_was
		hud.gate.apply_minimap_option(false)
		await settle(2)
		var open_slot: Rect2 = hud.loading_slot()
		var open_line: Rect2 = line_panel.get_global_rect()
		var open_centre: float = clampf((hud.screen.x - open_line.size.x) * 0.5, open_slot.position.x, open_slot.end.x - open_line.size.x)
		check(absf(open_line.position.x - open_centre) <= 1.0, "%s: with the minimap hidden the line is centred in its slot: %s, slot %s" % [window, open_line, open_slot])
		check(not hud.menu_back.is_visible_in_tree() or not open_line.intersects(hud.menu_back.get_global_rect()),
			"%s: with the minimap hidden the line covers no part of the menu's backing: %s over %s" % [window, open_line, hud.menu_back.get_global_rect()])
		hud.gate.apply_minimap_option(true)
		await settle(2)
		hud.set_panels_shown(false)
		await settle(3)
		var bare_line: Rect2 = line_panel.get_global_rect()
		check(line_panel.in_play() and WindowPlace.bottom_band() == 0.0 and bare_line.position.y < hud.screen.y * 0.25,
			"%s: with the HUD panels off the line stays at the top: %s" % [window, bare_line])
		check(not hud.menu_back.is_visible_in_tree() or not bare_line.intersects(hud.menu_back.get_global_rect()),
			"%s: with the HUD panels off the line covers no part of the menu's backing: %s over %s" % [window, bare_line, hud.menu_back.get_global_rect()])
		hud.set_panels_shown(true)
		await settle(3)
		var view_was: String = hud.view_mode
		hud.set_full_transcript(true)
		hud.set_view_mode("transcript", false)
		await settle(3)
		check(hud.console.get_global_rect().position.y >= line_panel.get_global_rect().end.y,
			"%s: in transcript mode the log starts under the line: %s, line %s" % [window, hud.console.get_global_rect(), line_panel.get_global_rect()])
		hud.set_view_mode(view_was, false)
		hud.set_full_transcript(false)
		await settle(2)
		check(line.position.x >= 0.0 and line.end.x <= root.get_visible_rect().size.x, "%s: the line fits the width: %s" % [window, line])
		var map: Rect2 = hud.shown_map()
		check(map.has_area(), "%s: the minimap shows" % window)
		# ADR 0235 (the user, 2026-12-03: "Let inventory dialog take more space. Allow all dialogs to take space up to
		# avatars HP bars."): the window area, right of the player's frame, under the menu's row, above the action bar,
		# the lower right and the line; the inventory fills most of it.
		var hp: Rect2 = hud.frame.get_global_rect()
		check(hud.frame.is_visible_in_tree() and hp.has_area(), "%s: the player's frame shows" % window)
		var left: float = hud.window_left()
		var area := Rect2(left, 0.0, hud.screen.x - left, hud.window_floor())
		check(left >= hp.end.x and hud.window_top() >= line.end.y,
			"%s: the window area starts right of the HP bars and under the loading line: %s" % [window, area])
		var inv_feature: Node = null
		var sheet_feature: Node = null
		for feat_node: Node in app.features:
			if feat_node.name == "Inventory":
				inv_feature = feat_node
			elif feat_node.name == "CharacterSheet":
				sheet_feature = feat_node
		check(inv_feature != null and sheet_feature != null, "%s: Inventory and CharacterSheet features exist" % window)
		if inv_feature != null:
			inv_feature.call("open")
			await settle(4)
			var inv_win := inv_feature.get("window") as Control
			var held: Rect2 = inv_win.get_global_rect()
			var free: float = area.get_area()
			check(inv_win.visible and area.grow(1.0).encloses(held) and not held.intersects(hp)
				and not held.intersects(line), "%s: the inventory stands in the window area, off the HP bars and the line: %s"
				% [window, held])
			check(held.get_area() >= 0.6 * free, "%s: the inventory takes most of the window area: %.0f of %.0f px²"
				% [window, held.get_area(), free])
			var calm_bars: float = hud.bars.get_global_rect().size.y
			await fight(true)
			check(hud.bars.get_global_rect().size.y > calm_bars, "%s: a fight grows the action block: %.0f to %.0f"
				% [window, calm_bars, hud.bars.get_global_rect().size.y])
			check(inv_win.get_global_rect() == held, "%s: the inventory's rect does not change when a fight starts: %s to %s"
				% [window, held, inv_win.get_global_rect()])
			await fight(false)
			check(inv_win.get_global_rect() == held, "%s: nor when it ends: %s" % [window, inv_win.get_global_rect()])
			inv_feature.call("close")
			await settle(2)
		for made: Control in made_windows():
			made.visible = false
			hud.add_popup(made)
			made.show()
			if made.name == "account_long":
				made.set("viewing", true)
				made.call("update_visible")
			await settle(2)
			var rect: Rect2 = made.get_global_rect()
			check(not rect.intersects(line), "%s: %s stands clear of the loading line in play: %s, line %s" % [window, made.name, rect, line])
			check(area.grow(1.0).encloses(rect) and not rect.intersects(hp),
				"%s: %s stands in the window area, off the HP bars: %s, area %s, frame %s" % [window, made.name, rect, area, hp])
			if made.name == "account_long":
				await fight(true)
				check(made.get_global_rect() == rect, "%s: %s's rect does not change when a fight starts: %s to %s"
					% [window, made.name, rect, made.get_global_rect()])
				await fight(false)
			made.hide()
			hud.windows.taken.erase(made)
			made.get_parent().queue_free()
		# The review of 2026-12-03 (A4): with a group (5, 12) its roster runs across the top and the windows stand under
		# it. Every window and the sheet stays in the area, off the HP bars, the line and the action block;
		# off the roster too, or, where it cannot stand whole under it, over the roster's lower rows only, never over the
		# menu's row (the review's recommendation for U4, pending the user's answer).
		for count: int in [5, 12]:
			await group_of(count)
			line = line_panel.get_global_rect()
			var roster: Rect2 = hud.group_rect()
			check(not line.intersects(roster), "%s, group of %d: the line stands clear of the roster: %s over %s" % [window, count, line, roster])
			check(hud.group.view.across() and roster.has_area(), "%s: a group of %d across the top: %s" % [window, count, roster])
			var floor_y: float = hud.window_floor()
			var menu_foot: float = hud.menu.get_global_rect().end.y
			check(hud.window_top(true) >= line.end.y, "%s, group of %d: the windows start under the loading line" % [window, count])
			var under: float = floor_y - Hud.MARGIN - (roster.end.y + Hud.MARGIN)
			var marks: Dictionary = {"hp": hp, "line": line, "roster": roster, "floor": floor_y,
				"menu_foot": menu_foot, "under": under}
			var shown: Array[Control] = []
			for feature_entry: Array in [["Inventory", inv_feature], ["Character", sheet_feature]]:
				var feat: Node = feature_entry[1]
				if feat == null:
					continue
				feat.call("open")
				await settle(4)
				var feat_win := feat.get("window") as Control
				shown.append(feat_win)
				in_group_area("%s, group of %d: %s" % [window, count, feature_entry[0]], feat_win.get_global_rect(), marks)
				feat.call("close")
				await settle(2)
			check(shown.size() == 2, "%s, group of %d: both standalone windows were seen" % [window, count])
			for made: Control in made_windows():
				made.visible = false
				hud.add_popup(made)
				made.show()
				if made.name == "account_long":
					made.set("viewing", true)
					made.call("update_visible")
				await settle(2)
				in_group_area("%s, group of %d: %s" % [window, count, made.name], made.get_global_rect(), marks)
				made.hide()
				hud.windows.taken.erase(made)
				made.get_parent().queue_free()
		await group_of(0)
	line_panel.bind(app.startup)
	end_test(0)

## A fight starts (`on`) or ends, as MUME's Char.Vitals says it: an opponent and its condition, the player fighting.
## The fight line shows only while MUME plays (the offline run here does not): the gate is told so for the fight.
var _playing_before: Callable
func fight(on: bool) -> void:
	var gate: SessionGate = app.hud.target.gate
	if on:
		_playing_before = gate.playing_source
		gate.playing_source = func() -> bool: return true
	else:
		gate.playing_source = _playing_before
	app.vitals.receive(Protocol.CHAR_VITALS, {"opponent": "an orc" if on else "", "opponent-hits": "hurt" if on else "",
		"position": "fighting" if on else "standing"})
	await settle(4)

## The group: the player and `count` others (0: alone), laid out again.
func group_of(count: int) -> void:
	var members: Array = [{"id": 1, "name": "Idwar", "type": "you", "mapid": 100, "hp": 50, "maxhp": 100}]
	for index: int in count:
		members.append({"id": 10 + index, "name": "Member%d" % index, "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100,
			"position": "standing", "race": "elf"})
	app.hud.group.state.receive(Protocol.GROUP_SET, members if count > 0 else [])
	await settle(2)
	app.hud.layout()
	await settle(4)

## The rule for a window `rect` with a group's roster across the top (A4; U4 pending, the review's recommendation): in
## the area right of the HP bars, under the menu's row, above the floor; off the HP bars and the line; off
## the roster, or over its lower rows only where it is taller than the room under the roster. `marks`: hp, line,
## roster (rects), floor, menu_foot, under (heights).
func in_group_area(what: String, rect: Rect2, marks: Dictionary) -> void:
	var hp: Rect2 = marks["hp"]
	var line: Rect2 = marks["line"]
	var roster: Rect2 = marks["roster"]
	var floor_y: float = marks["floor"]
	var menu_foot: float = marks["menu_foot"]
	var under: float = marks["under"]
	var at: String = "%s %s" % [what, rect]
	check(rect.has_area() and rect.position.x >= hp.end.x - 0.5 and not rect.intersects(hp), "%s stands right of the HP bars, off them" % at)
	check(rect.end.y <= floor_y + 0.5, "%s ends above the floor %.0f (the action block, the lower right)" % [at, floor_y])
	check(rect.position.y >= menu_foot - 0.5, "%s stands under the menu's row %.0f" % [at, menu_foot])
	check(not rect.intersects(line), "%s keeps off the line %s (the minimap it may cover: the user, 2026-12-03)" % [at, line])
	check(not rect.intersects(roster) or rect.size.y > under + 0.5,
		"%s covers the roster %s only where it cannot stand under it (%.0f px there)" % [at, roster, under])

func made_windows() -> Array[Control]:
	var windows: Array[Control] = []
	for path: String in WindowFrameSmoke.window_scripts():
		var script := load(path) as GDScript
		var made := WindowFrameSmoke.bare_window(script)
		if made != null:
			made.name = path.get_file().get_basename()
			windows.append(made)
	var account: Control = AccountScreenScript.new()
	account.name = "account_long"
	var long_list: Array = []
	for index: int in range(24):
		long_list.append({"name": "Character%d" % index, "lvl": "W%d" % (20 + index), "logon": "%d days" % index,
			"area": "Valinor", "rent": "free", "delete": "never" if index % 3 else "retired"})
	account.set("chars", {"account": "a", "chars": long_list})
	windows.append(account)
	return windows
