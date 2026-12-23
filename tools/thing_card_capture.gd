extends SceneTree

# Pictures of the thing card (docs/current/hud-and-input.md, "Room card, thing card and examine dialog"), the small card beside a figure or a thing that
# was clicked, for the user to judge before it lands: the game's HUD in a street of Bree with a character in the
# game through a link that only pretends to be attached, fed the Room.Chars, Group and MMapper.Room.Contents a
# session gives, and clicked as the mouse clicks. Off screen only, in a virtual display, so nothing opens on the
# desktop:
#
#   env -u DISPLAY -u WAYLAND_DISPLAY XDG_DATA_HOME=<scratch> tools/xvfb.sh -s "-screen 0 1920x1080x24" \
#       ./run.sh --display-driver x11 --rendering-method forward_plus --log-file <scratch>/capture.log \
#       --script tools/thing_card_capture.gd -- --map=$(tools/store_paths.py map) --out=<folder> \
#       [--room=117089] [--limit=900] [--mode=keepers|selected]
#
# Each picture is saved whole and, at twice its size, cut to the card with its subject (NAME-crop2x.png):
#   01-creature-1920x1080   a creature's card beside the resting orc, calm, its row picked in the room card
#   01-creature-1366x768    the same on the small screen
#   02-creature-menu        the right-click menu on the same orc: the same verbs
#   03-player               the card of a player who is not in the group
#   04-member               the card of a member of the group
#   04-member-menu          the right-click menu on him, the longest there is
#   05-chest                a locked chest's card, from its row
#   06-thing                a plain thing's card, from its row
#   07-tell                 Tell pressed: the command line holds `tell Gandalf ` with the caret
#   08-observing            the member's card while this client only observes: its verbs off
#   09-fight-pick           in a fight, a click on a figure: picked, no card
#   09-fight-corpse         and a corpse's card, open in that fight
#   10-hints                the Alt hints on a creature's card
# With --mode=keepers, the keeper's card (docs/current/hud-and-input.md, "Room card, thing card and examine dialog"), in the same street with an innkeeper, a
# merchant and a ranger who teaches, and an MMapper that says it trades (the link still only pretends):
#   k1-inn-asking-1920x1080  the innkeeper's card just after the click on him: "asking the price…"
#   k1-inn-asking-1366x768   the same on the small screen
#   k2-inn-price             MMapper.Inn.Offer came: the price in MUME's words, and Rent
#   k3-inn-rent-now          Rent pressed: "Rent now?" beside it, with the inn's warning
#   k4-inn-observing         another visit, this client only observing: the reason, dim, and Price, off
#   k4-inn-unanswered        MMapper did not answer: the dim line says so, and Price asks again
#   k5-shop                  a shopkeeper's card: Trade
#   k6-guild                 a guildmaster's card: Practise
#   k7-inn-menu              the right-click menu on the innkeeper: the card's list
#   k8-selected              the scene after a click on the innkeeper, cut to him: no word over his head
#   k9-discovery             Discovery mode, his role not seen in play: a creature's card
# With --mode=fixtures (FEAT.187/189; --room= a room whose saved contents name a well or a fountain, e.g. 20), MUME's
# listing of that room is its saved contents plus a corpse and an open sack:
#   f1-fixture-card-N        a left click on each prop a contents line drew (a well, a board): its object's card
#   f2-fixture-menu-N        the right-click menu on that prop: the same verbs
#   f3-corpse-menu           the right-click menu on the corpse: Drag and Bury after a line
#   f4-corpse-card           the corpse's card: those on a row of their own
# With --mode=selected only k8-selected is taken, with nothing of this landing asked of the code: run on an
# export of main it is the picture from before, the word "Inn" over the keeper's head.
# It prints `CARD name ...` lines with the card's rectangle, its lines and its verbs. Nothing is written to the
# player's settings, nothing is sent anywhere, and the run quits by itself after --limit.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const BUTTERBUR: int = 15
const MERCHANT: int = 17
const RANGER: int = 18
## The street for the keepers' pictures.
const KEEPERS: Array = [
	{"id": 13, "name": "a Bree-lander", "type": "npc", "desc": "A Bree-lander walks down the street.", "position": "standing"},
	{"id": 14, "name": "Gandalf", "type": "ally", "desc": "Gandalf the Grey is standing here.", "position": "standing"},
	{"id": 15, "name": "Barliman Butterbur", "type": "npc", "desc": "Barliman Butterbur, the innkeeper, offers you a room in his inn.",
		"position": "standing"},
	{"id": 17, "name": "a Bree merchant", "type": "npc", "desc": "A Bree merchant is here, waiting to buy or sell some goods.", "position": "standing"},
	{"id": 18, "name": "an old ranger", "type": "npc", "desc": "An old ranger is here, willing to teach his art.", "position": "standing"},
]
## The user's innkeeper of 2026-10-02, as MMapper sends it.
const OFFER: Dictionary = {"keeper": "Barliman Butterbur", "perDayCopper": 26, "perDayText": "26 copper pennies",
	"lastsText": "You have enough money for seven months.", "said": "It will cost you 26 copper pennies per day."}

const ORC: int = 11
const ORC2: int = 12
const GANDALF: int = 14
const BOROMIR: int = 16
const CHEST: int = 1
const CORPSE: int = 2
const SWORD: int = 3
## The street, calm.
const STREET: Array = [
	{"id": 11, "name": "a big orc", "type": "npc", "desc": "A big orc is standing here.", "position": "standing"},
	{"id": 12, "name": "a big orc", "type": "npc", "desc": "A big orc is resting here.", "position": "resting"},
	{"id": 13, "name": "a Bree-lander", "type": "npc", "desc": "A Bree-lander walks down the street.", "position": "standing"},
	{"id": 14, "name": "Gandalf", "type": "ally", "desc": "Gandalf the Grey is standing here.", "position": "standing"},
	{"id": 15, "name": "Barliman Butterbur", "type": "npc", "desc": "Barliman Butterbur, the innkeeper, offers you a room in his inn.",
		"position": "standing"},
	{"id": 16, "name": "Boromir", "type": "ally", "desc": "Boromir, son of Denethor, is standing here.", "position": "standing"},
]

var app: Node3D
var card: ThingCard
var out: String = "user://thing_card_capture"

func _initialize() -> void:
	call_deferred("run")

## An object as MMapper.Room.Contents lists it.
static func thing(index: int, line: String, name: Variant = null, count: int = 1, keyword: Variant = null, state: Dictionary = {}) -> Dictionary:
	var full: Dictionary = {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}
	full.merge(state, true)
	return {"index": index, "line": line, "name": name, "count": count, "container": keyword != null, "keyword": keyword,
		"target": keyword, "state": full}

func street() -> void:
	var link: MumeLink = app.link
	link.feed([[Protocol.GROUP_SET, [{"id": 2, "name": "Gandalf", "type": "ally"}, {"id": 1, "name": "Tester", "type": "you"}]]])
	link.feed([[Protocol.ROOM_CHARS_SET, STREET]])
	link.feed([[Protocol.CHAR_VITALS, {"opponent": "", "position": "standing"}]])
	var payload: Dictionary = {"seen": true, "entered": true, "objects": [
		thing(0, "A torch lies here.", null, 2),
		thing(CHEST, "A wooden chest stands in the corner.", null, 1, "chest", {"open": false, "locked": true, "known": 1790000000}),
		thing(CORPSE, "The corpse of a big orc is lying here.", null, 1, "corpse"),
		thing(SWORD, "A long sword has been left here.", "a long sword")]}
	var server: String = str(app.catalogue.rooms[app.body_view.body_room].get("server_id", ""))
	if server.is_valid_int():
		payload["serverId"] = int(server)
	link.feed([[Protocol.MMAPPER_ROOM_CONTENTS, payload]])

## Until the camera has stood still for `still` frames, at most `most` seconds.
func rest(still: int = 40, most: float = 8.0) -> void:
	var began: int = Time.get_ticks_msec()
	var same: int = 0
	var last := Transform3D()
	var size: float = -1.0
	while same < still and Time.get_ticks_msec() - began < most * 1000.0:
		await process_frame
		var eyes: Camera3D = app.get_viewport().get_camera_3d()
		if eyes != null and eyes.global_transform.is_equal_approx(last) and is_equal_approx(eyes.size, size):
			same += 1
		else:
			same = 0
			last = eyes.global_transform if eyes != null else Transform3D()
			size = eyes.size if eyes != null else -1.0

## A press and release at a point of the canvas, as the mouse gives it.
func click_at(at: Vector2) -> void:
	var point: Vector2 = root.get_final_transform() * at
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	Input.parse_input_event(motion)
	await HeadlessWorld.frames(self, 2)
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.button_index = MOUSE_BUTTON_LEFT
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	Input.parse_input_event(down)
	await HeadlessWorld.frames(self, 1)
	var up: InputEventMouseButton = down.duplicate()
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await HeadlessWorld.frames(self, 2)

func figure_point(id: int) -> Vector2:
	var view: EntityView = app.occupants.view_of(id)
	return app.get_viewport().get_camera_3d().unproject_position(view.global_position + Vector3(0.0, 1.0, 0.0))

func row_point(list: RoomList, wanted: int) -> Vector2:
	for index: int in range(list.rows.size()):
		if list.rows[index]["key"] == wanted:
			return list.get_global_rect().position + list.row_rect(index).get_center()
	push_warning("thing card capture: no row for %d" % wanted)
	return Vector2.ZERO

## The card of the figure or thing whose row is `wanted` in `list`, up.
func open_row(list: RoomList, wanted: int) -> void:
	card.close()
	await click_at(row_point(list, wanted))
	await HeadlessWorld.frames(self, 4)

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "900"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("thing card capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	app = HeadlessWorld.open_world(self, "thing_card_capture")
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
	print("thing card capture: loading %s" % map_path)
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	if app.catalogue == null:
		push_error("The map did not load")
		quit(1)
		return
	app.navigator.confirm_room(HeadlessWorld.argument("room", "117089"), true)
	await HeadlessWorld.frames(self, 90)
	# Until the world has settled and the loading panel has gone: a fresh user:// compiles its shaders first.
	var panel: LoadingPanel = app.loading_panel
	var waited: int = 0
	while panel != null and not panel.gone() and waited < 6000:
		await process_frame
		waited += 1
	print("thing card capture: settled after %d more frames" % waited)
	(app.hud.frame as UnitFrame).set_profile("man", "Tester")
	var link: OfflineLink = app.link
	var hud: Hud = app.hud
	card = app.thing_card
	link.feed([[Protocol.CHAR_NAME, {"name": "Tester"}]])
	link.feed([[Protocol.CHAR_STATUS_VARS, {"name": "Tester", "level": 10, "next-level-xp": 250, "race": "Man"}]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44,
		"mood": "normal", "spell-effort": "normal", "alertness": "normal", "position": "standing"}]])
	link.feed([[Protocol.MMAPPER_CHAR_STAT, {"ob": 60, "db": 42, "pb": 55, "armour": 66, "wimpy": 30, "mood": "normal", "affects": [], "wounds": []}]])
	hud.info.set_description_shown(false)
	hud.menu.registry.set_developer(false)
	var mode: String = HeadlessWorld.argument("mode")
	if mode == "fixtures":
		await fixture_pictures()
		print("thing card capture: done, in %s" % out)
		quit(0)
		return
	if mode in ["keepers", "selected"]:
		await keepers_pictures(mode == "selected")
		print("thing card capture: done, in %s" % out)
		quit(0)
		return
	street()
	await HeadlessWorld.frames(self, 150)
	await rest()
	var people: RoomList = hud.info.people_list
	var things: RoomList = hud.info.things_list

	# 1. A creature's card, from a click on it in the scene.
	await click_at(figure_point(ORC2))
	await take("01-creature-1920x1080")
	card.close()
	root.size = Vector2i(1366, 768)
	await HeadlessWorld.frames(self, 20)
	await rest()
	await click_at(figure_point(ORC2))
	await take("01-creature-1366x768")
	card.close()
	root.size = Vector2i(1920, 1080)
	await HeadlessWorld.frames(self, 20)
	await rest()
	# 2. The right-click menu on the same orc.
	app.room_menu.show_room_context(figure_point(ORC2))
	await take_menu("02-creature-menu")
	app.room_context.hide()
	# 3, 4. A player who is not in the group, and one who is.
	await open_row(people, BOROMIR)
	await take("03-player")
	await open_row(people, GANDALF)
	await take("04-member")
	card.close()
	app.room_menu.show_room_context(figure_point(GANDALF))
	await take_menu("04-member-menu")
	app.room_context.hide()
	# 5, 6. A locked chest and a plain thing, from their rows.
	await open_row(things, CHEST)
	await take("05-chest")
	await open_row(things, SWORD)
	await take("06-thing")
	# 7. Tell.
	await open_row(people, GANDALF)
	card.button_of(&"tell").pressed.emit()
	await take("07-tell", app.console.get_global_rect())
	print("CARD 07-tell line=\"%s\" caret=%d typing=%s" % [app.console.input.text, app.console.input.caret_column, app.console.is_typing()])
	app.console.input.text = ""
	root.gui_release_focus()
	# 8. Observing.
	link.driving = false
	app.console.set_read_only(true)
	await open_row(people, GANDALF)
	await take("08-observing")
	link.driving = true
	app.console.set_read_only(false)
	card.close()
	# 9. A fight: the first orc fights the player.
	link.feed([[Protocol.ROOM_CHARS_UPDATE, {"id": ORC, "fighting": "you", "position": "fighting", "desc": "A big orc is here, fighting YOU."}]])
	link.feed([[Protocol.CHAR_VITALS, {"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting"}]])
	await HeadlessWorld.frames(self, 120)
	await rest(60, 12.0)
	app.combat.targets.select(-1)
	await click_at(figure_point(ORC2))
	print("CARD 09-fight-pick selected=%d card=%s" % [app.combat.targets.selected, card.up()])
	await take("09-fight-pick", ThingCard.figure_rect(app.occupants.view_of(ORC2), app.get_viewport().get_camera_3d()).grow(120.0))
	await click_at(row_point(things, CORPSE))
	await take("09-fight-corpse")
	card.close()
	link.feed([[Protocol.ROOM_CHARS_UPDATE, {"id": ORC, "fighting": null, "position": "standing", "desc": "A big orc is standing here."}]])
	link.feed([[Protocol.CHAR_VITALS, {"opponent": "", "position": "standing"}]])
	await HeadlessWorld.frames(self, 150)
	await rest(60, 12.0)
	# 10. The Alt hints.
	await click_at(figure_point(ORC2))
	hud.hints.hold_seconds = 0.0
	await take("10-hints")
	hud.hints.hold_seconds = KeyHints.DEFAULT_HOLD
	print("thing card capture: done, in %s" % out)
	quit(0)

## The fixtures' pictures (--mode=fixtures): the room's saved contents listed as MUME would, and the props they drew clicked.
func fixture_pictures() -> void:
	var room: String = app.body_view.body_room
	var objects: Array = []
	for line: String in str(app.catalogue.field(room, "contents", "")).split("\n", false):
		objects.append(thing(objects.size(), line.strip_edges(), null))
	objects.append(thing(objects.size(), "The corpse of a big orc is lying here.", null, 1, "corpse"))
	objects.append(thing(objects.size(), "A leather sack lies here.", null, 1, "sack", {"open": true}))
	var payload: Dictionary = {"seen": true, "entered": true, "objects": objects}
	var server: String = str(app.catalogue.rooms[room].get("server_id", ""))
	if server.is_valid_int():
		payload["serverId"] = int(server)
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	app.link.feed([[Protocol.MMAPPER_ROOM_CONTENTS, payload]])
	await HeadlessWorld.frames(self, 150)
	await rest()
	# The shipped Right on item examines what has a word (FEAT.125); unbound here, the right click shows the room menu.
	app.commands.engine.core.bindings[InputBindings.PLAY + "|Right on item"] = ""
	for line: Variant in objects:
		print("CARD listed %s fixed=%s" % [(line as Dictionary)["line"], app.readers.room_objects.fixed.is_fixed(line)])
	var eyes: Camera3D = app.get_viewport().get_camera_3d()
	var tied: Array[int] = []
	var corpse: int = -1
	for record: Dictionary in card.containers.shown:
		print("CARD record index=%d fixture=%s line=%s" % [int(record["index"]), bool(record.get("fixture", false)), record["line"]])
		if bool(record.get("fixture", false)):
			tied.append(int(record["index"]))
		elif str(record["keyword"]) == "corpse":
			corpse = int(record["index"])
	if tied.is_empty():
		push_warning("thing card capture: no fixture prop tied in room %s" % room)
	for index: int in tied:
		var at: Vector2 = card.containers.screen_rect_of(index, eyes).get_center()
		await click_at(at)
		await take("f1-fixture-card-%d" % index)
		card.close()
		app.room_menu.show_room_context(at)
		await take_menu("f2-fixture-menu-%d" % index)
		app.room_context.hide()
	if corpse >= 0:
		var lies: Vector2 = card.containers.screen_rect_of(corpse, eyes).get_center()
		app.room_menu.show_room_context(lies)
		await take_menu("f3-corpse-menu")
		app.room_context.hide()
		await click_at(lies)
		await take("f4-corpse-card")

## The keeper's card (--mode=keepers), or with `only_selected` the one picture of a picked keeper's head.
func keepers_pictures(only_selected: bool) -> void:
	var link: OfflineLink = app.link
	var hud: Hud = app.hud
	var trade: TradeState = app.trade_windows.state
	link.feed([[Protocol.GROUP_SET, [{"id": 2, "name": "Gandalf", "type": "ally"}, {"id": 1, "name": "Tester", "type": "you"}]]])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "trade": 1, "echo": true}]])
	link.feed([[Protocol.ROOM_CHARS_SET, KEEPERS]])
	link.feed([[Protocol.CHAR_VITALS, {"opponent": "", "position": "standing"}]])
	await HeadlessWorld.frames(self, 150)
	await rest()
	var people: RoomList = hud.info.people_list
	if only_selected:
		await click_at(figure_point(BUTTERBUR))
		await take("k8-selected", head_rect(BUTTERBUR))
		return
	# 9. Discovery mode, first: the innkeeper's role, known from the notables' table alone, was not seen in play
	# yet (an offer of his, below, is seeing it). The mode as the profile's choice makes it, with what follows it
	# on the card: nothing players wrote down.
	app.profile = {"mode": "explorer"}
	app.mob_panel.discovery_mode = true
	app.refresh_present()
	await HeadlessWorld.frames(self, 4)
	print("CARD k9 discovery=%s" % app.discovery.discovery_enabled())
	await click_at(figure_point(BUTTERBUR))
	await take("k9-discovery")
	card.close()
	app.profile = {}
	app.mob_panel.discovery_mode = false
	app.refresh_present()
	await HeadlessWorld.frames(self, 4)
	# 1. A click on the innkeeper: the price is asked.
	await click_at(figure_point(BUTTERBUR))
	await take("k1-inn-asking-1920x1080")
	await take("k8-selected", head_rect(BUTTERBUR))
	card.close()
	root.size = Vector2i(1366, 768)
	await HeadlessWorld.frames(self, 20)
	await rest()
	await click_at(figure_point(BUTTERBUR))
	await take("k1-inn-asking-1366x768")
	card.close()
	root.size = Vector2i(1920, 1080)
	await HeadlessWorld.frames(self, 20)
	await rest()
	# 2. The price.
	await click_at(figure_point(BUTTERBUR))
	link.feed([[Protocol.MMAPPER_INN_OFFER, OFFER]])
	link.feed([[Protocol.MMAPPER_TRADE_OPERATION, {"id": trade.current, "action": "inn.offer", "status": "done"}]])
	await take("k2-inn-price")
	# 3. Rent pressed.
	var rent: Button = card.button_of(&"rent")
	if rent != null:
		print("CARD k3 rent before=%s" % rent.get_global_rect())
		await click_at(rent.get_global_rect().get_center())
		print("CARD k3 rent after=%s rent_now=%s" % [card.button_of(&"rent").get_global_rect(),
			card.button_of(&"rent_now").get_global_rect() if card.button_of(&"rent_now") != null else Rect2()])
	await take("k3-inn-rent-now")
	card.close()
	# 7. The menu on him, the price known.
	app.room_menu.show_room_context(figure_point(BUTTERBUR))
	await take_menu("k7-inn-menu")
	app.room_context.hide()
	# 4. Another visit of the room: observing, then unanswered.
	var here: String = trade.get("room")
	trade.call("entered", "elsewhere")
	trade.call("entered", here)
	link.driving = false
	app.console.set_read_only(true)
	await click_at(figure_point(BUTTERBUR))
	await take("k4-inn-observing")
	link.driving = true
	app.console.set_read_only(false)
	card.close()
	await HeadlessWorld.frames(self, 4)
	await click_at(figure_point(BUTTERBUR))
	if card.button_of(&"price") != null and not card.button_of(&"price").disabled:
		card.button_of(&"price").pressed.emit()
	if trade.busy():
		trade.operations[trade.current]["heard_at"] = trade.now() - TradeState.FIRST_ANSWER_S - 1.0
		trade.expire()
	await take("k4-inn-unanswered")
	# 5, 6. A shopkeeper and a guildmaster, from their rows.
	await open_row(people, MERCHANT)
	await take("k5-shop")
	await open_row(people, RANGER)
	await take("k6-guild")
	card.close()

## A figure's head and what stands over it, on the canvas.
func head_rect(id: int) -> Rect2:
	var body: Rect2 = ThingCard.figure_rect(app.occupants.view_of(id), app.get_viewport().get_camera_3d())
	return Rect2(body.position.x - 110.0, body.position.y - 120.0, body.size.x + 220.0, body.size.y + 150.0)

## Lets the HUD settle, then saves the whole window and, at twice its size, the card with its subject, or
## `region` of the canvas where one is given.
func take(name: String, region: Rect2 = Rect2()) -> void:
	await HeadlessWorld.frames(self, 10)
	for bar: Node in app.hud.find_children("*", "VitalBar", true, false):
		(bar as VitalBar).settle()
	await HeadlessWorld.frames(self, 6)
	app.hud.hints.settle()
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(out.path_join(name + ".png"))
	var cut: Rect2 = region
	if not cut.has_area() and card.up():
		cut = card.card.get_global_rect()
		if card.subject_rect().has_area():
			cut = cut.merge(card.subject_rect())
		if card.player_rect().has_area():
			cut = cut.merge(card.player_rect())
		cut = cut.grow(40.0)
	save_cut(image, cut, name)
	print("CARD %s picture=%s canvas=%s up=%s kind=%s key=%d card=%s subject=%s player=%s world=%s" % [name, image.get_size(), app.hud.screen,
		card.up(), card.kind, card.key, card.card.get_global_rect(), card.subject_rect() if card.up() else Rect2(), card.player_rect(), card.world_rect()])
	if card.up():
		print("CARD %s text=%s verbs=%s" % [name, card.text().replace("\n", " | "), SubjectVerbs.read(card.verbs)])

## The room menu as it is open: the whole window, and the menu at twice its size.
func take_menu(name: String) -> void:
	await HeadlessWorld.frames(self, 10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(out.path_join(name + ".png"))
	var menu: PopupMenu = app.room_context
	var words: PackedStringArray = []
	for index: int in range(menu.item_count):
		words.append("-- %s --" % menu.get_item_text(index) if menu.is_item_separator(index)
			else ("(%s)" % menu.get_item_text(index) if menu.is_item_disabled(index) else menu.get_item_text(index)))
	print("CARD %s embedded=%s lines=%d menu=%s" % [name, menu.is_embedded(), menu.item_count, words])
	if menu.is_embedded():
		save_cut(image, Rect2(Vector2(menu.position), Vector2(menu.size)).grow(60.0), name)

## Saves `cut` of the canvas out of the whole picture, at twice its size.
func save_cut(image: Image, cut: Rect2, name: String) -> void:
	if not cut.has_area():
		return
	var scale: float = root.get_final_transform().get_scale().x
	var region := Rect2i(Vector2i((cut.position * scale).floor()), Vector2i((cut.size * scale).ceil()))
	region = region.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if region.size.x <= 0 or region.size.y <= 0:
		return
	var part: Image = image.get_region(region)
	part.resize(part.get_width() * 2, part.get_height() * 2, Image.INTERPOLATE_LANCZOS)
	part.save_png(out.path_join(name + "-crop2x.png"))
