extends SceneTree

# Pictures of the room card (docs/current/hud-and-input.md, "Room card, thing card and examine dialog"), the room panel in the bottom right corner, for the
# user to judge before it lands: the game's HUD in a street of Bree with a character in the game through a link
# that only pretends to be attached, fed the Room.Chars, Group and MMapper.Room.Contents a session gives. Off
# screen only, in a virtual display, so nothing opens on the desktop:
#
#   env -u DISPLAY -u WAYLAND_DISPLAY XDG_DATA_HOME=<scratch> tools/xvfb.sh -s "-screen 0 1920x1080x24" \
#       ./run.sh --display-driver x11 --rendering-method forward_plus --log-file <scratch>/capture.log \
#       --script tools/room_card_capture.gd -- --map=$(tools/store_paths.py map) --out=<folder> \
#       [--room=117089] [--limit=600] [--before]
#
# Each picture is saved whole, as the room card at full size (NAME-card.png) and at twice its size
# (NAME-card2x.png):
#   01-street           five people of different kinds (an orc fighting you, a second orc resting, a Bree-lander,
#                       a group member fighting the orc, an innkeeper) and three things (two torches, a locked chest)
#   02-busy-1920x1080   twelve people and six things
#   02-busy-1366x768    the same on the small screen
#   03-no-things        the street's people and nothing lying about: the people take the whole width
#   04-description      the description opened: it replaces the lists
#   05-hover-picked     the pointer over one row, another row the picked target
#   06-developer        the developer options on: the ids, the place column and the raw exit flags back
#   07-not-observed     "Nothing observed here", as while a ghost is out (the card's state set by hand)
# --before takes one picture only, 00-before-street, with whatever room panel the checkout has: run on the code
# before the card, it is the comparison. It prints `CARD key=value` lines with the card's rectangle and what its
# lists say. Nothing is written to the player's settings, nothing is sent anywhere, and the run quits by itself
# after --limit.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## The street's five.
const STREET: Array = [
	{"id": 11, "name": "a big orc", "type": "npc", "desc": "A big orc is here, fighting YOU.", "fighting": "you", "position": "fighting"},
	{"id": 12, "name": "a big orc", "type": "npc", "desc": "A big orc is resting here.", "position": "resting"},
	{"id": 13, "name": "a Bree-lander", "type": "npc", "desc": "A Bree-lander walks down the street.", "position": "standing"},
	{"id": 14, "name": "Gandalf", "type": "ally", "desc": "Gandalf the Grey is here, fighting a big orc.", "fighting": 11, "position": "fighting"},
	{"id": 15, "name": "Barliman Butterbur", "type": "npc", "desc": "Barliman Butterbur, the innkeeper, offers you a room in his inn.",
		"position": "standing"},
]
## A crowd: twelve.
const BUSY: Array = [
	{"id": 21, "name": "a big orc", "type": "npc", "desc": "A big orc is here, fighting YOU.", "fighting": "you", "position": "fighting"},
	{"id": 22, "name": "a big orc", "type": "npc", "desc": "A big orc is here, fighting Gandalf.", "fighting": 28, "position": "fighting"},
	{"id": 23, "name": "a big orc", "type": "npc", "desc": "A big orc is resting here.", "position": "resting"},
	{"id": 24, "name": "a snaga", "type": "npc", "desc": "A snaga is sleeping here.", "position": "sleeping"},
	{"id": 25, "name": "a hungry warg", "type": "npc", "desc": "A hungry warg is standing here, ridden by Stolb.", "position": "standing"},
	{"id": 26, "name": "*Stolb*", "type": "enemy", "desc": "*Stolb the Orc* is riding a hungry warg here.", "riding": 25, "position": "riding"},
	{"id": 27, "name": "a Bree-lander", "type": "npc", "desc": "A Bree-lander walks down the street.", "position": "standing"},
	{"id": 28, "name": "Gandalf", "type": "ally", "desc": "Gandalf the Grey is here, fighting a big orc.", "fighting": 22, "position": "fighting"},
	{"id": 29, "name": "Radagast", "type": "ally", "desc": "Radagast the Brown is sitting here.", "position": "sitting"},
	{"id": 30, "name": "Barliman Butterbur", "type": "npc", "desc": "Barliman Butterbur, the innkeeper, offers you a room in his inn.",
		"position": "standing"},
	{"id": 31, "name": "a watchman of the Bree guard", "type": "npc", "desc": "A watchman of the Bree guard stands here, keeping the peace.",
		"position": "standing"},
	{"id": 32, "name": "a stray dog", "type": "npc", "desc": "A stray dog sniffs about here.", "position": "standing"},
]

## A row's height in the card's lists (RoomList.ROW).
const ROW: float = 16.0

var app: Node3D
var out: String = "user://room_card_capture"

func _initialize() -> void:
	call_deferred("run")

## An object as MMapper.Room.Contents lists it: its line, MUME's name for it where MMapper knows one, how many,
## and for a container its keyword and what is known of it.
static func thing(index: int, line: String, name: Variant = null, count: int = 1, keyword: Variant = null, state: Dictionary = {},
		target: Variant = null) -> Dictionary:
	var full: Dictionary = {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}
	full.merge(state, true)
	return {"index": index, "line": line, "name": name, "count": count, "container": keyword != null, "keyword": keyword,
		"target": target if target != null else keyword, "state": full}

## The room's objects, as MMapper sends them at the prompt after a room display.
func contents(objects: Array) -> void:
	var payload: Dictionary = {"seen": true, "entered": true, "objects": objects}
	var server: String = str(app.catalogue.rooms[app.body_view.body_room].get("server_id", ""))
	if server.is_valid_int():
		payload["serverId"] = int(server)
	(app.link as OfflineLink).feed([[Protocol.MMAPPER_ROOM_CONTENTS, payload]])

func street() -> void:
	var link: MumeLink = app.link
	link.feed([[Protocol.GROUP_SET, [{"id": 2, "name": "Gandalf", "type": "ally"}, {"id": 1, "name": "Tester", "type": "you"}]]])
	link.feed([[Protocol.ROOM_CHARS_SET, STREET]])
	link.feed([[Protocol.CHAR_VITALS, {"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting"}]])
	contents([thing(0, "A torch lies here.", null, 2), thing(1, "A wooden chest stands in the corner.", null, 1, "chest",
		{"open": false, "locked": true, "known": 1790000000})])

func busy() -> void:
	var link: MumeLink = app.link
	link.feed([[Protocol.GROUP_SET, [{"id": 2, "name": "Gandalf", "type": "ally"}, {"id": 3, "name": "Radagast", "type": "ally"},
		{"id": 1, "name": "Tester", "type": "you"}]]])
	link.feed([[Protocol.ROOM_CHARS_SET, BUSY]])
	link.feed([[Protocol.CHAR_VITALS, {"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting"}]])
	contents([thing(0, "A torch lies here.", null, 3), thing(1, "A wooden chest stands in the corner.", null, 1, "chest",
		{"open": false, "locked": true, "known": 1790000000}), thing(2, "The corpse of a big orc is lying here.", null, 1, "corpse"),
		thing(3, "A long sword has been left here.", "a long sword"), thing(4, "A large stone chest is here.", null, 1, "chest",
		{"open": true, "empty": true, "known": 1790000000}, "2.chest"), thing(5, "A pile of copper coins glitters here.", "a pile of coins"),
		thing(6, "A leather water skin lies here.", "a water skin", 2)])

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "600"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("room card capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	app = HeadlessWorld.open_world(self, "room_card_capture")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = OfflineLink.new()
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	print("room card capture: loading %s" % map_path)
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	if app.catalogue == null:
		push_error("The map did not load")
		quit(1)
		return
	app.navigator.confirm_room(HeadlessWorld.argument("room", "117089"), true)
	for i: int in range(90):
		await process_frame
	# Until the world has settled and the loading panel has gone: a fresh user:// compiles its shaders first.
	var panel: LoadingPanel = app.loading_panel
	var waited: int = 0
	while panel != null and not panel.gone() and waited < 6000:
		await process_frame
		waited += 1
	print("room card capture: settled after %d more frames" % waited)
	(app.hud.frame as UnitFrame).set_profile("man", "Tester")
	var link: MumeLink = app.link
	var hud: Hud = app.hud
	link.feed([[Protocol.CHAR_STATUS_VARS, {"name": "Tester", "level": 10, "next-level-xp": 250, "race": "Man"}]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44,
		"mood": "normal", "spell-effort": "normal", "alertness": "normal", "position": "standing"}]])
	link.feed([[Protocol.MMAPPER_CHAR_STAT, {"ob": 60, "db": 42, "pb": 55, "armour": 66, "wimpy": 30, "mood": "normal", "affects": [], "wounds": []}]])
	# The player's own settings are not read (persist_settings is off): the card is taken as a new player has it,
	# the description shut and the developer options off.
	hud.info.set_description_shown(false)
	hud.menu.registry.set_developer(false)
	street()
	if HeadlessWorld.flag("before"):
		# The panel as it was: its ids and the place column were always shown.
		await take("00-before-street")
		print("room card capture: done, in %s" % out)
		quit(0)
		return
	await take("01-street")
	busy()
	await take("02-busy-1920x1080")
	await resize(Vector2i(1366, 768))
	await take("02-busy-1366x768")
	await resize(Vector2i(1920, 1080))
	street()
	contents([])
	await take("03-no-things")
	street()
	hud.info.set_description_shown(true)
	await take("04-description")
	hud.info.set_description_shown(false)
	# The second orc picked, as a click on it or on its row picks it, and the pointer over the Bree-lander's row.
	app.combat.targets.select(12)
	await HeadlessWorld.frames(self, 12)
	var info: InfoBar = hud.info
	# Read by name, so that the tool still parses on the code before the card (--before).
	var rows: Control = info.get("people_list")
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * (rows.get_global_rect().position + Vector2(40.0, ROW * 2.5))
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await take("05-hover-picked")
	motion = motion.duplicate()
	motion.position = Vector2(200.0, 200.0)
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	app.combat.targets.select(-1)
	hud.menu.registry.set_developer(true)
	await take("06-developer")
	hud.menu.registry.set_developer(false)
	info.show_present(PackedStringArray(), PackedStringArray(), false)
	await take("07-not-observed")
	print("room card capture: done, in %s" % out)
	quit(0)

## Another window size, as the screen it stands for.
func resize(size: Vector2i) -> void:
	root.size = size
	await HeadlessWorld.frames(self, 12)

## Lets the HUD settle, then saves the whole window, the room card at full size and the card at twice its size.
func take(name: String, frames: int = 30) -> void:
	await HeadlessWorld.frames(self, frames)
	for bar: Node in app.hud.find_children("*", "VitalBar", true, false):
		(bar as VitalBar).settle()
	await HeadlessWorld.frames(self, 6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(out.path_join(name + ".png"))
	var hud: Hud = app.hud
	var scale: float = root.get_final_transform().get_scale().x
	var rect: Rect2 = hud.info.get_global_rect()
	var region := Rect2i(Vector2i((rect.position * scale).floor()), Vector2i((rect.size * scale).ceil()))
	region = region.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var card: Image = image.get_region(region)
	card.save_png(out.path_join(name + "-card.png"))
	card.resize(card.get_width() * 2, card.get_height() * 2, Image.INTERPOLATE_LANCZOS)
	card.save_png(out.path_join(name + "-card2x.png"))
	print("CARD %s picture=%s canvas=%s scale=%.3f card=%s lowest=%.1f" % [name, image.get_size(), hud.screen, scale, rect,
		hud.info.get_combined_minimum_size().y])
	if hud.info.has_method("rows_shown"):
		print("CARD %s rows=%s text=%s" % [name, hud.info.call("rows_shown"), hud.info.call("present_text").replace("\n", " | ")])
