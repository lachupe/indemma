extends SceneTree

# Pictures of the HUD with the player's frame (UnitFrame, TODO 8.1) in a few states MUME can put it
# in: figures with words, words only (the hatched estimate), nothing reported yet, and hit points
# at "bad" and at "dying"; then the group's column under it (GroupFrames) with two members and with
# five. Each is saved whole and as a crop of the frame, enlarged three times, to look at the
# type and the contrast. With --fight, instead, the bottom bars (TODO 11.7) with a character in the
# game through a link that only pretends to be attached: the mode letters, the stats block with two
# effect bubbles and the skill and spell buttons alone, then a fight with the fight line between them
# and a tell floating on the left, each saved whole and as the bottom band enlarged twice. Run inside a virtual
# display, so nothing opens on the desktop:
#
#   xvfb-run -a -s "-screen 0 1920x1080x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/hud_capture.gd -- \
#       --map=$(tools/store_paths.py map) --out=<scratch>/hud [--room=117089] [--race=man] [--limit=180] [--fight] [--sheet] [--account] [--console] [--menus] [--start [--mmapper=absent|present|both]]
#
# --console takes the whole window with no session attached (the transcript hidden, "Hide telnet
# window offline", 2026-09-30), then with the pretend link attached (console-offline, console-connected).
# --menus takes the corner game menu with each drop-down open (FEAT.59: no bar), and menus.png with all of them (take_menus()).
# --sheet takes the character sheet (P, TODO 10.4) instead: empty, then filled (take_sheet()).
# --windows takes the in-game windows over the HUD at --size (default 1280x800), each whole and cropped: the skills
# window, the shop, the trophies, the inn, the sheet's pages, room details, loot, Keys, login, the Log off dialog
# (asking, and elsewhere with Quit), Settings and the game menu (FIX.451: clear of the room panel;
# FEAT.232/233: the window ground and the themed controls; take_windows()).
# --settings takes the Settings window at --size (default 1280x800) on each of its tabs, the Keys and aliases tab on
# each of its own tabs (with the shipped keys laid and a few rules of the player's), a binding picked, and the mob panel
# (FEAT.367, FEAT.386: settings-*.png, each whole and cropped; take_settings()).
# --props-editor takes the room props editor's panel at --size (default 1280x800), over the room's first prop: top of the panel, the
# Add a prop search with "weapon rack" and with a name nothing matches, and the Keys and File sections open (FEAT.403;
# take_props_editor()). --room picks the room.
# --effects takes the lower right's effects as icons (FEAT.412): a few good spells, troubles with their words and a
# grievous wound, then the card a click opens (effects.png, effects-card.png, each whole and as the corner enlarged
# three times, and the player's frame with the row under its bars twice; take_effects()).
# --start takes the sign-in screens at --size (default 1280x800; FEAT.436): the start window with MMapper not running
# (start-no-mmapper) and running (start-mmapper), as --mmapper=absent|present|both (default both) asks; the login's name
# step (login-name) and its pass phrase step refused (login-pass-refused); and the Log off dialog away from an inn
# (log-off-elsewhere). Each whole and cropped (take_start()).
# --account takes the character select at MUME's account menu (TODO 11.9) instead: asking for the list,
# then the characters with a rent wait refused (take_account()).
#
# Nothing is written to the player's settings, and the run quits by itself after --limit seconds.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var app: Node3D
## The link the app runs on (an OfflineLink in every run), where the pictures feed their frames.
var link: OfflineLink
var out: String = "user://hud_capture"
## A long room description as MUME sends it, a line break every 70-odd letters (--windows, FIX.625).
const LONG_DESCRIPTION: String = """The road runs east and west through rolling farmland here, its surface packed
hard by countless wagons and the feet of travellers bound for Bree or the wild lands beyond. Low
stone walls, overgrown with bramble and nettle, mark the edges of fields where barley and oats
sway in the wind. To the north a line of old willows follows a sluggish brook, and further off
the dark shoulder of Bree-hill rises against the sky. Southwards the land falls away gently
towards the Greenway, and a narrow cart track leaves the road there between two leaning posts.
A weathered milestone stands at the roadside, its letters long since worn smooth by rain."""

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "180"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("HUD capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	if HeadlessWorld.flag("windows") or HeadlessWorld.flag("settings") or HeadlessWorld.flag("props-editor") or HeadlessWorld.flag("start"):
		var asked: PackedStringArray = HeadlessWorld.argument("size", "1280x800").split("x")
		root.size = Vector2i(int(asked[0]), int(asked[1]))
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var fight: bool = HeadlessWorld.flag("fight")
	var account: bool = HeadlessWorld.flag("account")
	var console: bool = HeadlessWorld.flag("console")
	# Attached and driving for the pictures that send; otherwise a link that is not up, as an unconnected MumeLink is.
	link = OfflineLink.new()
	var attached: bool = fight or account or console or HeadlessWorld.flag("hud-refresh") or HeadlessWorld.flag("effects")
	link.attached = attached
	link.driving = attached
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	app.readers.use_clock(link.clock)
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty(): quit(1); return
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading: await process_frame
	if app.catalogue == null:
		push_error("The map did not load")
		quit(1)
		return
	app.navigator.confirm_room(HeadlessWorld.argument("room", "117089"), true)
	for i: int in range(90): await process_frame
	var vitals: CharVitals = app.vitals
	var frame: UnitFrame = app.hud.frame
	frame.set_profile(HeadlessWorld.argument("race", "man"), "Tester")
	if HeadlessWorld.flag("hud-refresh"):
		link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10})])
		link.feed([ProtocolFrames.char_vitals({"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44})])
		link.feed([ProtocolFrames.char_stat({"affects": ["armour", "shield", "bless", "strength", "poison"], "condition": ["hungry"]}),
			listed(["armour", "shield", "bless", "strength", "poison"])])
		await take("hud-refresh", frame)
		app.hud.set_map_large(true)
		await take("hud-map-85", frame)
		quit(0)
		return
	if fight:
		await bottom_bars()
		quit(0)
		return
	if HeadlessWorld.flag("effects"):
		await take_effects()
		quit(0)
		return
	if account:
		await take_account()
		quit(0)
		return
	if console:
		await take_console()
		quit(0)
		return
	if HeadlessWorld.flag("sheet"):
		await take_sheet()
		quit(0)
		return
	if HeadlessWorld.flag("menus"):
		await take_menus()
		quit(0)
		return
	if HeadlessWorld.flag("windows"):
		await take_windows()
		quit(0)
		return
	if HeadlessWorld.flag("start"):
		await take_start()
		quit(0)
		return
	if HeadlessWorld.flag("settings"):
		await take_settings()
		quit(0)
		return
	if HeadlessWorld.flag("props-editor"):
		await take_props_editor()
		quit(0)
		return

	vitals.clear()
	await take("unitframe-unknown", frame)

	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10, "next-level-xp": 250})])
	link.feed([ProtocolFrames.char_vitals({"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44, "xp": 1500})])
	link.feed([ProtocolFrames.char_vitals({"xp": 1750})])
	await take("unitframe-figures", frame)

	link.feed([ProtocolFrames.char_vitals({"hp": 12, "hp-string": "bad"})])
	await take("unitframe-bad", frame)

	link.feed([ProtocolFrames.char_vitals({"hp": 0, "hp-string": "dying"})])
	await take("unitframe-dying", frame)

	vitals.clear()
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10})])
	link.feed([ProtocolFrames.char_vitals({"hp-string": "wounded", "mana-string": "warm", "mp-string": "tired"})])
	await take("unitframe-words", frame)

	# The group's column under the frame (GroupFrames, 8.1 phase 2): two members, full frames, one of
	# them out of the room and one known only by words; then five, compact frames.
	link.feed([ProtocolFrames.char_vitals({"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44})])
	var members: Array = [{"id": 1, "name": "Tester", "type": "you", "mapid": 100}]
	var names: PackedStringArray = ["Frodo", "Samwise", "Meriadoc", "Peregrin", "Bilbo"]
	for index: int in range(5):
		members.append({"id": 10 + index, "name": names[index], "type": "ally", "mapid": 200 if index == 1 else 100,
			"hp": 80 - index * 17, "maxhp": 100, "mana": 50, "maxmana": 80, "mp": 90 - index * 20, "maxmp": 100})
	(members[2] as Dictionary).erase("hp")
	members[2]["hp-string"] = "wounded"
	link.feed([ProtocolFrames.group_set(members.slice(0, 3))])
	await take("groupframes-2", frame, app.hud.group)
	link.feed([ProtocolFrames.group_set(members)])
	await take("groupframes-5", frame, app.hud.group)
	quit(0)

## The menu bar with each drop-down open (docs/current/hud-and-input.md, "Menus and the menu registry"): the five player menus, then the
## Developer menu ticked on with its submenus. Each picture is the top right of the window, where the
## menus are, and menus.png is all of them on one sheet.
func take_menus() -> void:
	var menu: EdgeMenu = app.hud.menu
	for i: int in range(4): await process_frame
	var shots: Array[Image] = []
	# FEAT.59: no bar; the corner button's Game menu, and the Developer submenu in it once Developer is on.
	shots.append(await take_menu(menu, "Game"))
	app.main_menu.set_developer(true)
	for i: int in range(4): await process_frame
	for path: String in ["Developer", "Developer/Overlay", "Developer/Sky", "Developer/Sky/Time of day", "Developer/Sky/Weather",
			"Developer/Sky/Ground"]:
		shots.append(await take_menu(menu, path))
	# One sheet: three across.
	var across: int = 3
	var cell: Vector2i = shots[0].get_size()
	var sheet := Image.create(cell.x * across, cell.y * ceili(shots.size() / float(across)), false, shots[0].get_format())
	for index: int in range(shots.size()):
		sheet.blit_rect(shots[index], Rect2i(Vector2i.ZERO, cell), Vector2i(index % across, index / across) * cell)
	sheet.save_png(out.path_join("menus.png"))
	print("HUD capture: %d menus in %s" % [shots.size(), out])

## One drop-down open under its button, with the menus it hangs from, as a click through them opens it.
func take_menu(menu: EdgeMenu, path: String) -> Image:
	menu.hide_popups()
	for i: int in range(2): await process_frame
	# The paths walked from the corner button: the Developer submenu hangs from the Game menu.
	var chain: Array[String] = []
	if MenuRegistry.is_developer_path(path):
		chain.append(EdgeMenu.GAME)
	var walked: String = ""
	for part: String in path.split("/"):
		walked = part if walked.is_empty() else walked + "/" + part
		chain.append(walked)
	menu.open_game_menu()
	var popup: PopupMenu = menu.popup_of(chain[0])
	for i: int in range(3): await process_frame
	for depth: int in range(1, chain.size()):
		var parent: PopupMenu = popup
		popup = menu.popup_of(chain[depth])
		var row: int = -1
		for index: int in range(parent.item_count):
			if parent.get_item_submenu_node(index) == popup:
				row = index
		var beside: Vector2i = parent.position + Vector2i(parent.size.x, 0)
		if row >= 0:
			beside.y += int(parent.size.y * float(row) / maxf(parent.item_count, 1.0))
		popup.about_to_popup.emit()
		popup.popup(Rect2i(beside, Vector2i.ZERO))
		for i: int in range(3): await process_frame
	for i: int in range(3): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var crop: Image = image.get_region(Rect2i(maxi(image.get_width() - 1100, 0), 0, mini(image.get_width(), 1100), mini(image.get_height(), 620)))
	crop.save_png(out.path_join("menu-%s.png" % path.replace("/", "-").replace(" ", "_").to_lower()))
	return crop

## The bottom bars: the stats bar alone with a character in the game, then a fight.
func bottom_bars() -> void:
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10, "next-level-xp": 250})])
	link.feed([ProtocolFrames.char_vitals({"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44,
		"mood": "prudent", "spell-effort": "normal", "sneak": "S", "swim": false, "climb": "c"})])
	link.feed([ProtocolFrames.char_stat({"ob": 60, "db": 42, "pb": 55, "armour": 66, "wimpy": 30, "mood": "prudent",
		"affects": [], "condition": ["thirsty"], "wounds": ["a light wound at the head (clean)", "a deep wound at the leg (clean)"]})])
	link.feed([ProtocolFrames.group_set([{"id": 1, "name": "Tester", "type": "you", "hungry": true}])])
	await take_band("bottom-bars-stats")
	link.feed([ProtocolFrames.xml_element("tell", "communication", "Gandalf tells you 'Fly, you fools!'")])
	link.feed([ProtocolFrames.room_chars_set([
		{"id": 7, "name": "a big orc", "type": "npc", "position": "resting"},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"},
	])])
	link.feed([ProtocolFrames.char_vitals({"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting",
		"ride": true, "mount-moves": "slow"})])
	await take_band("bottom-bars-fight")
	# The same with the hints shown, as after Alt has been held (KeyHints).
	app.hud.hints.hold_seconds = 0.0
	await take_band("bottom-bars-fight-hints")
	app.hud.hints.hold_seconds = KeyHints.DEFAULT_HOLD

## --effects: the effects strip at the lower right with good spells, troubles and a grievous wound, then its card.
func take_effects() -> void:
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10})])
	link.feed([ProtocolFrames.char_vitals({"hp": 70, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44})])
	var names: Array = ["armour", "shield", "sanctuary", "bless", "strength", "miruvor", "poison", "noquit", "tiredness"]
	link.feed([ProtocolFrames.char_stat({"ob": 60, "db": 42, "pb": 55, "affects": names, "condition": ["hungry"],
		"wounds": ["a grievous wound at the left leg (dirty)", "a light wound at the head (clean)"]})])
	var listed_now: Array = names.map(func(name: String) -> Dictionary: return {"name": name, "since": 1000.0, "source": "line"})
	listed_now.append({"name": "wound", "source": "stat", "severity": "grievous", "location": "left leg", "state": "dirty"})
	listed_now.append({"name": "wound", "source": "stat", "severity": "light", "location": "head", "state": "clean"})
	link.feed([ProtocolFrames.char_affects(listed_now)])
	link.feed([ProtocolFrames.group_set([{"id": 1, "name": "Tester", "type": "you", "hungry": true}])])
	await take_corner("effects")
	app.hud.effects.open_card("poison")
	await take_corner("effects-card")

## Saves the whole window, and the lower right corner (the troubles' column, the notices, a card over them) three times larger.
func take_corner(name: String) -> void:
	for i: int in range(30): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(out.path_join(name + ".png"))
	var scale: Vector2 = root.get_final_transform().get_scale()
	var strip: Rect2 = app.hud.effects.get_global_rect()
	# ADR 0191: the troubles' column's rows (from its foot up), the notices and a card over them.
	var rows_top: float = strip.end.y - app.hud.effects.column_height()
	var corner := Rect2i(Vector2i(Vector2(strip.position.x - 260.0, rows_top - 120.0) * scale),
		Vector2i(Vector2(strip.size.x + 276.0, strip.end.y - rows_top + 160.0) * scale)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var crop: Image = image.get_region(corner)
	crop.resize(corner.size.x * 3, corner.size.y * 3, Image.INTERPOLATE_NEAREST)
	crop.save_png(out.path_join(name + "-corner.png"))
	# The player's frame with its effects' row under the bars (CharacterEffects), twice larger.
	var frame_at: Rect2 = app.hud.frame.get_global_rect()
	var framed := Rect2i(Vector2i(frame_at.position * scale), Vector2i((frame_at.size + Vector2(8.0, 8.0)) * scale)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var frame_crop: Image = image.get_region(framed)
	frame_crop.resize(framed.size.x * 2, framed.size.y * 2, Image.INTERPOLATE_NEAREST)
	frame_crop.save_png(out.path_join(name + "-frame.png"))
	print("HUD capture: %s (strip %s)" % [name, strip])

## Saves the whole window, and the band from the bottom bars down to the transcript's top twice larger.
func take_band(name: String) -> void:
	for i: int in range(20): await process_frame
	for bar: Node in app.hud.find_children("*", "VitalBar", true, false):
		(bar as VitalBar).settle()
	for i: int in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = out.path_join(name + ".png")
	image.save_png(path)
	var scale: Vector2 = root.get_final_transform().get_scale()
	var bars: Rect2 = app.hud.bars.get_rect()
	var band := Rect2i(Vector2i(Vector2(0.0, bars.position.y - 34.0) * scale),
		Vector2i((Vector2(bars.end.x + 24.0, bars.size.y + 62.0)) * scale))
	band = band.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var crop: Image = image.get_region(band)
	crop.resize(band.size.x * 2, band.size.y * 2, Image.INTERPOLATE_NEAREST)
	crop.save_png(out.path_join(name + "-band.png"))
	print("HUD capture: %s (bars %s)" % [path, bars])

## --sheet: the character sheet (P, TODO 10.4) first as nothing has been said, then filled from
## synthetic MMapper.Char.Stat, .Score (info), .Burden and .Level packages with the figures of the
## logs, one part aged to yellow, one to red and one put in doubt by a piece of gear worn. Saved
## whole and as a crop of the window, enlarged twice.
func take_sheet() -> void:
	var feature: Node = null
	for node: Node in app.features:
		if node.name == "CharacterSheet":
			feature = node
	if feature == null:
		push_error("No character sheet feature")
		return
	app.profile = {"class": "warrior"}
	feature.call("open")
	await take_window("sheet-unknown", feature.get("window"))
	var sheet: CharSheet = app.char_sheet
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "race": "Dwarf", "level": 56})])
	link.feed([ProtocolFrames.char_vitals({"hp": 94, "maxhp": 120, "hp-string": "hurt", "mana": 30, "maxmana": 60,
		"mp": 44, "maxmp": 120, "mood": "wimpy", "alertness": "normal", "position": "standing"})])
	# The purse and the skills from an older info: yellow and red. One score reply in three parts on the link's own
	# clock, the skills 900 seconds before the figures, the purse 300 before them.
	link.clock.set_to(1000.0)
	link.feed([ProtocolFrames.char_score({"climb": "You will try to climb even under unsafe conditions.",
		"language": "Westron", "swim": "You will swim if necessary."})])
	link.clock.advance(600.0)
	link.feed([ProtocolFrames.char_score({"copper": 59, "gold": 262, "silver": 14})])
	link.clock.advance(300.0)
	link.feed([ProtocolFrames.char_score({"abilities": {"con": 14, "dex": 13, "int": 18, "per": 12, "str": 19,
		"wil": 14, "wis": 16}, "armour": 77, "db": 53, "effects": ["shield", "strength"],
		"mood": "wimpy", "ob": 93, "pb": 93, "renown": "You have gained some renown in battles against the minions of the Dark Lord.",
		"reply": "info", "wimpy": 315,
		"wounds": ["a light wound at the head (clean)"], "wp": 20})])
	# The head of the same info (FEAT.503): who, age, size, senses, alignment, where welcome, war.
	link.feed([ProtocolFrames.char_score({"reply": "info", "sex": "male", "race": "Dwarf", "age": {"years": 55,
		"months": 11, "days": 29}, "played": "21 days and 14 hours", "session": "4 mins", "name": "Tester",
		"title": "Ennor VI", "level": 56, "height": "four feet eight", "weight": "fourteen stone and three pounds",
		"perception": {"vision": 40, "hearing": 6, "smell": -21}, "alertness": "normal",
		"alignment": "You must have been sent to Arda to free it from the sorrows that weigh upon it.",
		"welcome": ["Bree", "Fornost", "the Grey Havens", "Rivendell", "the Blue Mountains"],
		"xp": 45370716, "tp": 271013})])
	link.feed([ProtocolFrames.char_stat({"affects": ["armour", "shield", "strength"], "alert": "normal", "armour": 77,
		"db": 53, "gold": 262, "mood": "wimpy", "neededTp": 0, "neededXp": 1029284, "ob": 93, "pb": 93, "wimpy": 315,
		"wounds": []}), listed(["armour", "shield", "strength"])])
	link.feed([ProtocolFrames.char_burden(114, "Heavy, but we will manage...")])
	# One frame reaches the vitals and the sheet both, as it does in the game.
	link.feed([ProtocolFrames.char_level(56, {"xp": 45370716, "neededXp": 1029284, "tp": 271013, "neededTp": 0})])
	link.feed([ProtocolFrames.char_vitals({"xp": 45370716})])
	# Something worn since: the abilities in doubt, red.
	sheet.mark_stale("", PackedStringArray(["abilities"]))
	# The practice sessions left, from a `prac` table (FEAT.503's practice row).
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 12, "complete": true, "paged": false,
		"rows": [{"name": "Bash", "knowledge": "Fair", "class": "Warrior"}]}]])
	feature.call("refresh")
	await take_window("sheet-filled", feature.get("window"))
	# The fold-out open (FEAT.503), where the window has one.
	var window: Control = feature.get("window")
	if window.has_method("open_more"):
		window.call("open_more")
		await take_window("sheet-more", window)

## --account: MUME at its account menu through a link that only pretends: the window as it asks for the
## list, then the characters of the powwow log's account (one playing) and a rent wait refused.
func take_account() -> void:
	link.feed([ProtocolFrames.session_state({"role": "driving", "upstream": "connected", "game": "menu", "echo": true})])
	var window: Control = app.get("account_screen")
	await take_window("account-asking", window)
	link.feed([ProtocolFrames.account_menu([{"name": "play", "usage": "Play <name>"}],
		["side", "race", "level", "alphabetic", "custom"])])
	link.feed([ProtocolFrames.account_chars("dmitry", [
		ProtocolFrames.account_char("Porien", "Mc", false, {"logon": "8 days", "area": "Valinor", "rent": "free", "delete": "never"}),
		ProtocolFrames.account_char("Azazello", "100", false, {"race": "orc", "level": 100, "logon": "7 mths",
			"area": "DolGldr", "rent": "free", "delete": "retired"}),
		ProtocolFrames.account_char("Gjurza", "W40", true, {"race": "orc", "class": "W", "level": 40, "rent": "9 mths",
			"delete": "never"}),
		ProtocolFrames.account_char("Abramovich", "34", false, {"race": "zau", "level": 34, "logon": "8 days",
			"area": "Misties", "rent": "11 yrs", "delete": "never"})])])
	link.feed([ProtocolFrames.account_reply("wait", "You must wait  6 mins before you can log in this character!", 360)])
	await take_window("account-chars", window)
	# The user's list of 2026-10-02: the Sub column, and MUME's pager after twenty rows, then the whole list.
	window.get("notice").visible = false
	link.feed([ProtocolFrames.account_chars("dmitry", long_account(20), true, 84)])
	await take_window("account-pager", window)
	link.feed([ProtocolFrames.account_chars("dmitry", long_account(24))])
	await take_window("account-long", window)

## The first `count` rows of a long account, as MMapper gives them: [name, race, sub, lvl, logon, area, rent, delete].
func long_account(count: int) -> Array:
	var table: Array = [["Porien", "", "", "Mc", "11 days", "Valinor", "free", "never"],
		["Agronom", "man", "dún", "29", "2 yrs", "Valinor", "free", "retired"], ["Broga", "man", "roh", "C34", "3 yrs", "Valinor", "free", "retired"],
		["Druin", "dwa", "", "41", "3 yrs", "Valinor", "free", "retired"], ["Duj", "man", "eri", "W30", "3 yrs", "Rivendl", "free", "retired"],
		["Ennor", "dwa", "fir", "71", "11 mths", "Valinor", "free", "retired"], ["Finadriel", "elf", "nol", "T31", "3 yrs", "Valinor", "free", "retired"],
		["Idwar", "man", "eri", "02", "3 days", "Fornost", "8 mths", "13 days"], ["Lator", "h-e", "", "43", "2 yrs", "Valinor", "free", "retired"],
		["Rumata", "dwa", "", "W68", "2 yrs", "Rivendl", "free", "retired"], ["Tauriel", "elf", "sil", "28", "1 yrs", "Valinor", "free", "retired"],
		["Vasilisa", "elf", "sil", "44", "3 yrs", "Rivendl", "free", "retired"], ["Azazello", "orc", "tar", "100", "1 yrs", "DolGldr", "free", "retired"],
		["Baba", "orc", "tar", "50", "3 yrs", "DolGldr", "free", "retired"], ["Bimba", "tro", "cav", "W31", "3 yrs", "DolGldr", "free", "retired"],
		["Burunduk", "tro", "cav", "W34", "3 yrs", "DolGldr", "free", "retired"], ["Gjurza", "orc", "tar", "56", "3 yrs", "DolGldr", "free", "retired"],
		["Kochurma", "orc", "tar", "W55", "3 yrs", "DolGldr", "free", "retired"], ["Kolbasjenish", "bn", "", "57", "1 yrs", "DolGldr", "free", "retired"],
		["Sardar", "orc", "tar", "50", "3 yrs", "DolGldr", "free", "retired"], ["Shaihulut", "tro", "cav", "26", "4 yrs", "Warrens", "forever", "retired"],
		["Vsevolod", "orc", "tar", "40", "3 yrs", "GoblinT", "forever", "retired"], ["Woland", "bn", "", "100", "9 mths", "DolGldr", "free", "retired"],
		["Abramovich", "zau", "", "37", "11 yrs", "Misties", "free", "retired"]]
	var listed: Array = []
	for row: Array in table.slice(0, count):
		var extra: Dictionary = {"logon": row[4], "area": row[5], "rent": row[6], "delete": row[7], "race": row[1], "sub": row[2]}
		var level: String = str(row[3]).lstrip("WMCTR")
		if level.is_valid_int():
			extra["level"] = int(level)
			if level != str(row[3]):
				extra["class"] = str(row[3]).left(1)
		var entry: Dictionary = ProtocolFrames.account_char(row[0], row[3], false, extra)
		listed.append(entry)
	return listed

## --windows: each in-game window open alone over the HUD, with a character in the game.
## The sign-in screens (FEAT.436): the start window without and with MMapper, the login's two steps, Log off elsewhere.
func take_start() -> void:
	await wait_for_loading()
	var which: String = HeadlessWorld.argument("mmapper", "both")
	var start := StartScreen.new()
	app.hud.add_popup(start)
	start.show_link("websocket", "")
	start.open()
	if which in ["absent", "both"]:
		start.show_mmapper("absent")
		await take_window("start-no-mmapper", start)
	if which in ["present", "both"]:
		start.show_mmapper("ready")
		await take_window("start-mmapper", start)
	start.close()
	var login := LoginDialog.new()
	app.hud.add_popup(login)
	login.note_remember({})
	login.show_prompt({"kind": LoginDialog.KIND_NAME, "serial": 1, "text": "By what name do you wish to be known?"}, true)
	await take_window("login-name", login)
	login.show_prompt({"kind": LoginDialog.KIND_PASSWORD, "serial": 2, "text": "Account pass phrase:",
		"refused": {"text": "Wrong password."}}, false)
	await take_window("login-pass-refused", login)
	login.end()
	var log_off := LogOffDialog.new()
	app.hud.add_popup(log_off)
	log_off.show_elsewhere()
	await take_window("log-off-elsewhere", log_off)
	log_off.hide()

## The loading panel along the bottom (shader warm-up) stands over the windows: waits till it has gone.
func wait_for_loading() -> void:
	var waited: float = 0.0
	while app.loading_panel.visible and waited < 180.0:
		await create_timer(1.0).timeout
		waited += 1.0
	for i: int in range(10): await process_frame

func take_windows() -> void:
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10})])
	link.feed([ProtocolFrames.char_vitals({"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44})])
	# The loading panel along the bottom (shader warm-up) stands over the windows: wait till it has gone.
	var waited: float = 0.0
	while app.loading_panel.visible and waited < 180.0:
		await create_timer(1.0).timeout
		waited += 1.0
	for i: int in range(10): await process_frame
	var trade: Node = null
	var skills: Node = null
	for node: Node in app.features:
		if node.name == "TradeWindows":
			trade = node
		elif node.name == "SkillsList":
			skills = node
	if skills != null:
		skills.call("open")
		await take_window("window-skills", skills.get("window"))
		skills.call("close")
	if trade != null:
		var shop: Control = trade.get("shop")
		shop.show()
		await take_window("window-shop", shop)
		shop.hide()
		var trophies: Control = trade.get("trophies")
		trophies.show()
		await take_window("window-trophies", trophies)
		trophies.hide()
	# UI package 2 (FEAT.234, FIX.452, FEAT.239): the inn, the sheet's two pages, room details, the loot dialog, Keys
	# and the login dialog, for the window head, the targets and the button order.
	if trade != null:
		var inn: Control = trade.get("inn")
		inn.call("open_for", "Barliman Butterbur")
		await take_window("window-inn", inn)
		inn.hide()
	for feature_name: String in ["CharacterSheet", "Inventory"]:
		for node: Node in app.features:
			if node.name == feature_name:
				node.call("open")
				await take_window("window-sheet-%s" % feature_name.to_lower(), node.get("window"))
				node.call("close")
	# FIX.454: room details as a player reads it (Developer off), then with the Developer menu on.
	var info: InfoBar = app.hud.info
	app.main_menu.set_developer(false)
	# FIX.625: a long description in the flow, MUME's own line breaks in it, at the card's default width.
	info.set_description_shown(true)
	info.show_room("Old East Road", LONG_DESCRIPTION, "117089")
	for i: int in range(30): await process_frame
	await take_window("window-room-description", info)
	info.open_details()
	await take_window("window-room-details", info.details)
	app.main_menu.set_developer(true)
	await take_window("window-room-details-developer", info.details)
	app.main_menu.set_developer(false)
	info.details.dismiss()
	for node: Node in app.features:
		if node.name == "GroundLoot":
			var loot: LootDialog = node.get("dialog")
			var rows: Array[Dictionary] = [{"name": "a long sword", "count": 1}, {"name": "a loaf of bread", "count": 3}]
			loot.show_rows("On the ground", rows)
			loot.visible = true
			await take_window("window-loot", loot)
			loot.visible = false
	# Keys and aliases where the menu's entry opens it (FIX.458: the Settings window's tab).
	app.commands.open_dialog()
	var keys_shown: Control = app.main_menu.settings if app.main_menu.settings.visible else app.commands.dialog
	await take_window("window-keys", keys_shown)
	keys_shown.hide()
	var login := LoginDialog.new()
	app.hud.add_popup(login)
	login.show()
	await take_window("window-login", login)
	login.hide()
	var log_off := LogOffDialog.new()
	app.hud.add_popup(log_off)
	log_off.show_asking()
	log_off.show()
	await take_window("window-log-off", log_off)
	log_off.show_elsewhere()
	await take_window("window-log-off-elsewhere", log_off)
	log_off.hide()
	var settings: SettingsWindow = app.main_menu.settings
	settings.open()
	await take_window("window-settings", settings)
	# The Graphics and Keys tabs (FIX.458: the notes in plain words; no tab of one button).
	for tab: String in [SettingsWindow.GRAPHICS, SettingsWindow.KEYS]:
		settings.open(tab)
		await take_window("window-settings-%s" % tab.to_lower().replace(" ", "-"), settings)
	settings.hide()
	var menu: EdgeMenu = app.hud.menu
	var menu_shot: Image = await take_menu(menu, "Game")
	menu_shot.save_png(out.path_join("window-game-menu.png"))
	menu.hide_popups()
	print("HUD capture: windows in %s" % out)

## --props-editor: the room props editor's panel (FEAT.403), in the states the guide and the tooltips describe.
func take_props_editor() -> void:
	app.loading_panel.monitor = null
	app.loading_panel.visible = false
	var waited: int = Time.get_ticks_msec()
	while (not app.window.pending.is_empty() or app.window.views.size() < app.window.desired.size()) and Time.get_ticks_msec() - waited < 60000:
		await process_frame
	var editor: OverlayEditor = app.editor
	editor.set_enabled(true)
	for i: int in range(10): await process_frame
	var panel: OverlayEditorPanel = editor.panel
	if panel.contents.item_count > 0:
		panel.contents.item_selected.emit(0)
	var scroll: ScrollContainer = panel.find_children("*", "ScrollContainer", true, false)[0]
	await take_window("props-editor-top", panel)
	panel.filter.text = "weapon rack"
	panel.fill_kinds()
	await process_frame
	scroll.scroll_vertical = 100000
	await take_window("props-editor-search-found", panel)
	panel.filter.text = "zzqx nothing"
	panel.fill_kinds()
	await take_window("props-editor-search-empty", panel)
	for toggle: Button in panel.find_children("*", "Button", true, false):
		if toggle.toggle_mode and not toggle.button_pressed and (toggle.text.contains("Keys") or toggle.text.contains("File")):
			toggle.button_pressed = true
	await process_frame
	scroll.scroll_vertical = 100000
	await take_window("props-editor-bottom", panel)
	# The tooltips as the player sees them, drawn by hand (a hover cannot be made off-screen).
	for button: Button in [panel.reset_button, panel.release_button]:
		print("HUD capture: tooltip of %s: %s" % [button.text, button.tooltip_text])

## --settings: every Settings tab, every Keys and aliases tab, and the mob panel.
func take_settings() -> void:
	# The start's settling panel stands over the window's lower half until the shaders are in: hidden for the pictures.
	app.loading_panel.monitor = null
	app.loading_panel.visible = false
	app.main_menu.load_key_layers()
	var engine: CommandEngine = app.commands.engine
	for line: String in ["#alias -core kk=kill $1;bash $1", "#var -core door=gate", "#bind -core F5=open $door",
			"#action -core >hunger You are hungry.=eat bread", "#gag -core ^The sun rises", "#action -core >tells ^&1 tells you &2={#show comms $0}"]:
		engine.run(line)
	var settings: SettingsWindow = app.main_menu.settings
	for tab: String in SettingsWindow.TABS:
		settings.open(tab)
		await take_window("settings-%s" % tab.to_lower().replace(" ", "-"), settings)
	var keys: KeysDialog = app.commands.keys_page()
	settings.open(SettingsWindow.KEYS)
	for index: int in range(KeysDialog.TABS.size()):
		keys.tabs.current_tab = index
		await take_window("settings-keys-%s" % KeysDialog.TABS[index], settings)
	keys.tabs.current_tab = 0
	keys.pick(keys.entries().map(func(row: Array) -> String: return str(row[0])).find("F5"))
	await take_window("settings-keys-picked", settings)
	keys.foot.set_open(false)
	await take_window("settings-keys-foot-closed", settings)
	keys.foot.set_open(true)
	settings.close()
	app.main_menu.set_developer(true)
	app.mob_panel.toggle()
	# Its buttons (Save database among them) at the foot of its scroll.
	for scroll: Node in app.mob_panel.find_children("*", "ScrollContainer", false, false):
		(scroll as ScrollContainer).scroll_vertical = 10000
	await take_window("mob-panel", app.mob_panel)
	app.mob_panel.toggle()
	# The thing card's details dialog (ExaminePopup, FIX.693: its close x).
	app.examine_popup.show_examined({"id": 1, "name": "Melrandir", "short": "A tall elf stands here.", "condition": "in an excellent condition",
		"description": "A tall elf with grey eyes.", "owner": "", "items": []})
	await take_window("examine-popup", app.examine_popup)
	print("HUD capture: settings in %s" % out)

func take_window(name: String, window: Control) -> void:
	for i: int in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(out.path_join(name + ".png"))
	var scale: Vector2 = root.get_final_transform().get_scale()
	var box := Rect2i(Vector2i(window.get_global_rect().position * scale), Vector2i(window.get_global_rect().size * scale))
	box = box.grow(8).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var crop: Image = image.get_region(box)
	crop.resize(box.size.x * 2, box.size.y * 2, Image.INTERPOLATE_NEAREST)
	crop.save_png(out.path_join(name + "-crop.png"))
	print("HUD capture: %s (%s)" % [out.path_join(name + ".png"), window.get_global_rect()])

## Lets the bars settle, then saves the whole window and the frame's corner three times larger.
func take(name: String, frame: UnitFrame, column: Control = null) -> void:
	for bar: VitalBar in [frame.hp, frame.mana, frame.moves]:
		bar.settle()
	if column != null:
		for bar: Node in column.find_children("*", "VitalBar", true, false):
			(bar as VitalBar).settle()
	for i: int in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = out.path_join(name + ".png")
	image.save_png(path)
	# The HUD is laid out on the stretched canvas, so the frame's corner is scaled to the picture.
	var scale: Vector2 = root.get_final_transform().get_scale()
	var end: Vector2 = frame.get_rect().end
	if column != null:
		end = end.max(column.get_rect().end)
	var corner := Rect2i(Vector2i.ZERO, Vector2i((end + Vector2(18, 18)) * scale))
	var crop: Image = image.get_region(corner)
	crop.resize(corner.size.x * 3, corner.size.y * 3, Image.INTERPOLATE_NEAREST)
	crop.save_png(out.path_join(name + "-crop.png"))
	print("HUD capture: %s (%s)" % [path, frame.get_rect()])

## --console: the window with no session attached, then attached.
func take_console() -> void:
	link.attached = false
	app.hud.notice_left = 0.0
	for i: int in range(10): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("console-offline.png"))
	link.attached = true
	app.console.write("You are standing in the capture's room.\n")
	for i: int in range(10): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("console-connected.png"))

## MMapper.Char.Affects as MMapper tells it after a `stat` that lists these (the effects strip reads that list, ARCH.8).
func listed(names: Array) -> Array:
	var rows: Array = []
	for name: Variant in names:
		rows.append({"name": str(name), "source": "stat"})
	return ProtocolFrames.char_affects(rows)
