# tier: fast
extends "res://tests/test_support.gd"

const JSON_TYPE: PackedStringArray = ["content-type: application/json"]
const MINE: String = "dwarf--warrior--male--01"

var share: FindsShare = null
var exchange: LookExchange = null
var looks: PlayerLooks = null
var time: Array[int] = [1000]
var played: Dictionary = {"name": "tester", "avatar": MINE}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	table_and_tell()
	jobs()
	await through_the_app()
	print("look exchange smoke done")
	end_test(0)

func table_and_tell() -> void:
	var known := PlayerLooks.new()
	var ids: Array[String] = []
	for item: Dictionary in known.avatars.entries:
		ids.append(str(item["id"]))
	var name_of: String = PlayerLooks.scrambled("Kwarín")
	check(name_of.length() == 32 and name_of.is_valid_hex_number() and name_of == PlayerLooks.scrambled("kwarín"), "one scrambled form for a name, however written")
	var changes: Array[Dictionary] = []
	known.shared_changed.connect(func(names: Dictionary) -> void: changes.append(names))
	known.take_shared({name_of: ids[0], "x": "no such avatar", "y": 7})
	check(known.shared.size() == 1 and changes.size() == 1 and changes[0].has(name_of), "only avatars this version has are taken")
	check_eq(known.avatar_of("Kwarín"), ids[0], "the server's look needs no tell")
	known.take_shared({name_of: ids[0]})
	check(changes.size() == 1, "the same list again redraws nobody")
	known.hear("Kwarín", known.greeting(ids[1]))
	check_eq(known.avatar_of("Kwarín"), ids[1], "a tell after it wins")
	known.take_shared({})
	check_eq(known.avatar_of("Kwarín"), ids[1], "a tell stays without the server")
	known.take_shared({name_of: ids[2]})
	check_eq(known.avatar_of("Kwarín"), ids[2], "a newer look on the server wins over an older tell")
	known.own_name = func() -> String: return "Kwarín"
	check(known.avatar_of("Kwarín").is_empty(), "nobody else decides how the player's own character looks to them")
	known.free()

func answer(code: int, fields: Dictionary) -> void:
	share.busy = "look"
	exchange.sending(exchange.next_job())
	share.took_answer(HTTPRequest.RESULT_SUCCESS, code, JSON_TYPE, JSON.stringify(fields).to_utf8_buffer())

func lost() -> void:
	exchange.sending(exchange.next_job())
	share.busy = "look"
	share.took_answer(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())
	time[0] += LookExchange.REFUSED_MS

func lost_answers() -> void:
	share.set_shares(DataProgramDialog.all_of(true))
	played = {"name": "tester", "avatar": MINE}
	answer(200, {"ok": true, "looks": {}})
	lost()
	share.set_shares(DataProgramDialog.all_of(false))
	check_eq(method(), HTTPClient.METHOD_DELETE, "a first avatar whose answer was lost may be on the server: unticking takes it back")
	lost()
	share.set_shares(DataProgramDialog.all_of(true))
	answer(200, {"ok": true, "looks": {}})
	check_eq(method(), HTTPClient.METHOD_PUT, "taken back, the answer lost, ticked again: the avatar is given again")
	answer(200, {"ok": true})
	played = {"name": "tester", "avatar": other_avatar()}
	lost()
	played = {"name": "tester", "avatar": MINE}
	check_eq(method(), HTTPClient.METHOD_PUT, "a change whose answer was lost, then changed back: the server is told")
	answer(200, {"ok": true})
	time[0] += LookExchange.FETCH_MS
	exchange.sending(exchange.next_job())
	share.set_shares(DataProgramDialog.all_of(false))
	share.busy = "look"
	share.took_answer(HTTPRequest.RESULT_SUCCESS, 200, JSON_TYPE,
		JSON.stringify({"ok": true, "looks": {PlayerLooks.scrambled("Mirel"): "elf--cleric--male--01"}}).to_utf8_buffer())
	check(looks.shared.is_empty(), "a list that arrives after unticking is not taken")
	answer(200, {"ok": true})
	check(method() == -1, "and nothing is left to take back")

func other_avatar() -> String:
	for item: Dictionary in looks.avatars.entries:
		if item["race"] == "dwarf" and item["id"] != MINE:
			return str(item["id"])
	return ""

func method() -> int:
	return int(exchange.next_job().get("method", -1))

func jobs() -> void:
	share = FindsShare.new()
	share.root = OS.get_user_data_dir().path_join("look_exchange_smoke_%d" % Time.get_ticks_usec())
	looks = PlayerLooks.new()
	exchange = LookExchange.new()
	exchange.share = share
	exchange.looks = looks
	exchange.own_look = func() -> Dictionary: return played
	exchange.clock = func() -> int: return time[0]
	share.exchange = exchange
	share.consent_changed.connect(func() -> void: exchange.consent(share.shares[FindsShare.LOOK]))
	share.install_id = "e".repeat(32)
	share.token = "t"
	check(not exchange.active and method() == -1, "a headless or scripted run never asks the server")
	exchange.active = true
	check(method() == -1, "without consent nothing is asked and nothing is told")
	share.set_shares(DataProgramDialog.all_of(true))
	check_eq(method(), HTTPClient.METHOD_GET, "in the program the list is fetched first")
	var stranger: String = PlayerLooks.scrambled("Mirel")
	answer(200, {"ok": true, "looks": {stranger: "elf--cleric--male--01"}})
	check_eq(looks.avatar_of("Mirel"), "elf--cleric--male--01", "the list is taken")
	var job: Dictionary = exchange.next_job()
	check(job["method"] == HTTPClient.METHOD_PUT and job["body"] == {"name": PlayerLooks.scrambled("Tester"), "avatar": MINE},
		"then the own avatar is told, with the name scrambled: %s" % [job])
	answer(200, {"ok": true})
	check(method() == -1 and share.looks_given == {PlayerLooks.scrambled("Tester"): MINE}, "told once")
	time[0] += LookExchange.FETCH_MS
	answer(200, {"ok": true, "looks": {PlayerLooks.scrambled("Tester"): "elf--cleric--male--01"}})
	check(method() == -1, "somebody else's claim to the own name is never answered: that would show who is playing")
	played = {"name": "tester", "avatar": other_avatar()}
	check_eq(method(), HTTPClient.METHOD_PUT, "another avatar is told again")
	answer(429, {"ok": false, "error": "too many looks today"})
	check(method() == -1, "refused: quiet")
	time[0] += LookExchange.REFUSED_MS
	check_eq(method(), HTTPClient.METHOD_PUT, "and tried later")
	answer(200, {"ok": true})
	time[0] += LookExchange.FETCH_MS
	check_eq(method(), HTTPClient.METHOD_GET, "the list is fetched again after an hour")
	played = {}
	check(method() == -1, "out of the game nothing is asked")
	played = {"name": "tester", "avatar": MINE}
	share.busy = "look"
	exchange.sending(exchange.next_job())
	share.took_answer(HTTPRequest.RESULT_SUCCESS, 502, PackedStringArray(["content-type: text/html"]), "<html>".to_utf8_buffer())
	check(method() == -1, "an answer nobody can read quiets the looks, so the finds go on")
	time[0] += LookExchange.REFUSED_MS
	answer(404, {"ok": false, "error": "not found"})
	check(method() == -1 and share.registered(), "a server without the route is left alone for a while")
	time[0] += LookExchange.REFUSED_MS
	answer(200, {"ok": true, "looks": {}})
	share.busy = "look"
	exchange.sending(exchange.next_job())
	share.set_shares(DataProgramDialog.all_of(false))
	share.took_answer(HTTPRequest.RESULT_SUCCESS, 200, JSON_TYPE, '{"ok":true}'.to_utf8_buffer())
	check_eq(method(), HTTPClient.METHOD_DELETE, "Unticking while the avatar is on its way still takes it back")
	exchange.sending(exchange.next_job())
	share.busy = "look"
	share.set_shares(DataProgramDialog.all_of(true))
	share.took_answer(HTTPRequest.RESULT_SUCCESS, 200, JSON_TYPE, '{"ok":true}'.to_utf8_buffer())
	answer(200, {"ok": true, "looks": {}})
	check_eq(method(), HTTPClient.METHOD_PUT, "Join while it is taken back gives it again")
	answer(200, {"ok": true})
	played = {}
	var again := FindsShare.new()
	again.root = share.root
	again.load_config()
	check(not again.looks_given.is_empty(), "a restart remembers that there is a look to take back")
	again.free()
	share.set_shares(DataProgramDialog.all_of(false))
	check(looks.shared.is_empty() and method() == HTTPClient.METHOD_DELETE, "Unticking forgets the list and takes the own avatar off the server")
	answer(503, {"ok": false})
	check(not share.looks_given.is_empty() and method() == -1, "a server in trouble: kept for later")
	time[0] += LookExchange.REFUSED_MS
	answer(200, {"ok": true, "deleted": 1})
	check(share.looks_given.is_empty() and method() == -1, "taken back once")
	lost_answers()
	share.set_shares(DataProgramDialog.all_of(true))
	played = {"name": "tester", "avatar": MINE}
	answer(401, {"ok": false, "error": "unknown install"})
	check(not share.registered(), "a token the server no longer knows registers anew")
	var file: String = share.root.path_join("install.cfg")
	IoQueue.flush_shared()
	DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(share.root)
	exchange.free()
	share.free()
	looks.free()

func through_the_app() -> void:
	var app: MapExplorer = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	link.feed([["Char.Name", {"name": "Tester"}]])
	link.feed([["Group.Set", [{"id": 1, "name": "Tester", "type": "you"}, {"id": 11, "name": "Kwarín", "type": "ally"}]]])
	link.feed([["Room.Chars.Add", {"id": 21, "name": "Kwarín", "desc": "Kwarín the Dwarf is standing here.", "type": "player",
		"flags": [], "labels": [], "position": "standing"}]])
	await settle(3)
	var controller: SessionController = app.session_controller
	var known: PlayerLooks = controller.occupants.looks
	var model := func() -> String: return str(RoomOccupantsBodies.appearance_for(controller.occupants, controller.room_chars.occupants[21]).get("model", ""))
	var before: String = model.call()
	var chosen: Dictionary = {}
	for item: Dictionary in known.avatars.entries:
		if item["race"] == "dwarf" and item["body"] != before and ResourceLoader.exists(str(item["body"])):
			chosen = item
	known.take_shared({PlayerLooks.scrambled("Kwarín"): chosen["id"]})
	await settle(3)
	var card: GroupFrames.CoreCard = app.hud.group.item_of(11)
	check(card != null and card.portrait.avatar_id == str(chosen["id"]), "the portrait is the one on the server, without a tell")
	check_eq(model.call(), str(chosen["body"]), "the body too")
	var exchanged: LookExchange = app.find_children("*", "LookExchange", true, false)[0]
	check(exchanged.looks == known and exchanged.share.exchange == exchanged and not exchanged.active, "the game's exchange is wired, and rests in a test")
	app.profile = {"name": "Tester", "race": "dwarf", "sex": "male", "avatar_id": MINE}
	check(controller.own_look() == {"name": "tester", "avatar": MINE}, "the own look is the played character's: %s" % [controller.own_look()])
	app.profile = {"name": "Another", "race": "dwarf", "sex": "male", "avatar_id": MINE}
	check(controller.own_look().is_empty(), "never another profile's avatar under this name")
	app.queue_free()
	await settle(3)
