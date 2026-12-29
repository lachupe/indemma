# tier: fast
extends "res://tests/test_support.gd"

const SmallWorld = preload("res://tests/small_world.gd")
const InventoryScript = preload("res://src/runtime/hud/inventory.gd")
const ROOM_NAME: String = "A Made-up Parlour."
const EXITS: String = "Exits: north."
const OWN_ANSWER: String = "You see a made-up study."

var app: Node3D
var link: OfflineLink
var inventory: InventoryScript
var gate_seconds: float = 0.0
var listed: int = 0

func _initialize() -> void:
	call_deferred("run")

func main_text() -> String:
	return "\n".join(app.console.lines_of("main"))

func quiet_reads(text: String) -> Array:
	var found: Array = []
	for one: Array in link.packages:
		if one[0] == Protocol.MMAPPER_INPUT_QUIET and str(one[1]["text"]) == text:
			found.append(one[1])
	return found

func forget_sent() -> void:
	link.packages.clear()
	link.sent.clear()
	link.frames.clear()

func state(quiet: int, item_commands: int) -> void:
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "playing",
		"echo": true, "quiet": quiet, "hidden": 1, "itemCommands": item_commands}]])
	await settle(3)

func answer(lines: PackedStringArray, status: String = "done", reason: String = "") -> void:
	var quiet: QuietRead = app.session_controller.quiet
	if not quiet.out.is_empty():
		link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": str(quiet.out["id"]), "text": str(quiet.out["text"]),
			"status": status, "reason": reason, "lines": Array(lines), "complete": status == "done"}]])
	await settle(3)

func drain() -> void:
	for read: int in range(8):
		await answer([])

func listing(snapshot: String, objects: Array) -> void:
	link.feed([[Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": 701, "snapshotId": snapshot, "seen": true,
		"entered": true, "objects": objects}]])

func run() -> void:
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle()
	if not await SmallWorld.load_into(self, app):
		return
	app.navigator.confirm_room("1", true)
	for feature: Node in app.features:
		if feature is InventoryScript:
			inventory = feature
	inventory.set_process(false)
	settle_reads_at_once(app.contexts.session.quiet)
	var gate: SessionGate = app.contexts.session.gate
	gate.clock = func() -> float:
		gate_seconds += 10.0
		return gate_seconds
	gate.answered_source = func() -> bool: return true
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([ProtocolFrames.char_vitals({"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90, "position": "standing"})])
	await state(6, 3)
	link.feed([[Protocol.ROOM_INFO, {"num": 701, "name": "A Lane of Elms", "exits": {}}]])
	link.feed([ProtocolFrames.room_chars_set([])])
	await settle(3)
	await drain()
	check(app.contexts.session.gate.auto_wait().is_empty(), "the gate lets the client ask: %s" % app.contexts.session.gate.auto_wait())
	inventory.window.visible = true

	await hidden_read()
	await recovery()
	await refusals_and_failures()
	await the_players_own()
	await actions_ending_during_a_read()
	await older_mmapper()
	await coins()
	end_test(0)

func hidden_read() -> void:
	app.console.auto_filter.set_transcript_shown(false)
	forget_sent()
	check(inventory.read("examine"), "the window's room read goes")
	var reads: Array = quiet_reads("examine")
	check(reads.size() == 1 and reads[0].get("room") == true and reads[0].get("auto") == true,
		"as a quiet read that asks for the room's display to be hidden: %s" % [link.packages])
	check(not link.sent.has("examine"), "not as a plain command: %s" % [link.sent])
	listing("one", [{"index": 0, "name": "a made-up lamp", "line": "A made-up lamp lies here.", "count": 1}])
	await answer([ROOM_NAME, EXITS])
	check(inventory.window.ground_items.size() == 1, "the hidden display's contents still fill Ground")
	var shown: String = main_text()
	check(not shown.contains(ROOM_NAME) and not shown.contains(EXITS) and not shown.contains("(auto: inventory window)"),
		"hidden, neither the command nor its answer is in the Transcript: %s" % shown)
	app.console.auto_filter.set_transcript_shown(true)
	await settle(3)
	shown = main_text()
	check(shown.contains("(auto: inventory window)") and shown.contains(ROOM_NAME) and shown.contains(EXITS),
		"shown, both are: %s" % shown)
	app.console.auto_filter.set_transcript_shown(false)
	await settle(3)

func recovery() -> void:
	forget_sent()
	inventory.schedule_recovery("Refreshed.", true)
	check(inventory.request_recovery() and quiet_reads("examine").size() == 1, "a recovery's room read is quiet too")
	check(not inventory.request_recovery() and quiet_reads("examine").size() == 1, "the next frame waits for that read")
	listing("two", [])
	await answer([])
	forget_sent()
	check(inventory.request_recovery() and quiet_reads("examine").is_empty() and quiet_reads("equipment").size() == 1,
		"once answered the recovery goes on to the next read: %s" % [link.packages])
	await drain()

func refusals_and_failures() -> void:
	inventory.schedule_recovery("", false)
	for turn: int in range(3):
		check(inventory.read("examine"), "a room read goes before a refusal")
		await answer([], "refused", "not idle")
	check(not inventory.window.status.text.contains("paused") and not inventory.window.status.text.contains("Refresh waits"),
		"a refusal for a busy moment is not counted as a failure: %s" % inventory.window.status.text)
	for turn: int in range(3):
		check(inventory.read("examine"), "a room read goes before a failure")
		listing("answered %d" % turn, [])
		await answer([], "failed", "no reply")
	check(not inventory.window.status.text.contains("Refresh"), "a read whose listing came is not a failure: %s" % inventory.window.status.text)
	for turn: int in range(3):
		await create_timer(0.02).timeout
		check(inventory.read("examine"), "a room read goes before a lost answer")
		await answer([], "failed", "no reply")
	check(inventory.window.status.text.contains("paused"), "three unread rooms pause the refresh: %s" % inventory.window.status.text)

func the_players_own() -> void:
	forget_sent()
	app.session_controller.run_line("examine")
	link.feed([ProtocolFrames.terminal_output(OWN_ANSWER + "\r\n", "mud", false)])
	await settle(3)
	check(link.sent == ["examine"] and quiet_reads("examine").is_empty(), "the player's own examine goes plainly: %s" % [link.packages])
	check(main_text().contains(OWN_ANSWER), "and its answer shows: %s" % main_text())

func pack() -> void:
	var carried: Array = []
	for name: String in ["a ruby ring", "a brass lantern", "a dark coloured flask", "a loaf of bread"]:
		carried.append({"name": name, "count": 1, "condition": null, "flags": [], "text": name})
	link.feed([["MMapper.Char.Inventory", {"owner": "you", "peek": false, "items": carried}]])

func worn_nothing() -> void:
	link.feed([["MMapper.Char.Equipment", {"owner": "you", "items": []}]])

func held(index: int) -> Dictionary:
	var source: Dictionary = {"role": "inventory", "index": index}
	source["observed_item"] = inventory.model.item_at(source).duplicate(true)
	return source

func refresh_begins(step: String) -> void:
	worn_nothing()
	pack()
	listing("before %s %d" % [step, listed], [{"index": 0, "name": "a made-up loaf", "line": "A made-up loaf lies here.", "count": 1}])
	listed += 1
	await drain()
	forget_sent()
	inventory._equipment_dirty = step == "equipment"
	inventory.schedule_recovery("", step == "examine")
	inventory._recovery_retry_ms = 0
	check(inventory.request_recovery() and quiet_reads(step).size() == 1, "the refresh's %s read is out: %s" % [step, link.packages])

func old_answer(step: String) -> void:
	if step == "equipment":
		worn_nothing()
	else:
		listing("old %d" % listed, [])
		listed += 1
	await answer([])

func refresh_runs() -> void:
	for turn: int in range(6):
		if not quiet_reads("inventory").is_empty():
			break
		inventory._recovery_retry_ms = 0
		inventory.request_recovery()
		await settle(3)
		var out: String = str(app.session_controller.quiet.out.get("text", ""))
		if out == "equipment" or out == "examine":
			await old_answer(out)

func actions_ending_during_a_read() -> void:
	await state(6, 7)
	await drain()
	for step: String in ["examine", "equipment"]:
		for action: String in ["wear", "fill", "eat", "eat from the ground"]:
			await refresh_begins(step)
			var named: String = "%s during the %s read" % [action, step]
			var went: bool = false
			match action:
				"wear":
					went = inventory.perform("wear ring", held(0), {"role": "equipment", "slot": "finger"})
				"fill":
					went = inventory.fill_lantern(held(2), held(1))
				"eat":
					went = inventory.item_action("eat", held(3))
				"eat from the ground":
					went = inventory.item_action("eat", {"role": "ground", "index": 0, "name": "a made-up loaf"})
			check(went and inventory.operations.active, "%s goes: %s" % [named, inventory.window.status.text])
			var command: String = inventory.operations.command
			listed += 1
			var id: String = "action %d" % listed
			inventory.on_command_observed({"id": id, "status": "pending", "command": command})
			inventory.on_command_observed({"id": id, "status": "observed", "replies": [{"item": "a ruby ring"}]})
			check(not inventory.operations.active, "%s ends: %s" % [named, command])
			forget_sent()
			await old_answer(step)
			await refresh_runs()
			check(quiet_reads("inventory").size() == 1, "%s: the carried list is asked again: %s" % [named, link.packages])
			if step == "equipment":
				check(quiet_reads("equipment").size() == 1, "%s: the answer asked before it does not count: %s" % [named, link.packages])
			elif action == "eat from the ground":
				check(quiet_reads("examine").size() == 1, "%s: the answer asked before it does not count: %s" % [named, link.packages])
			pack()
			await drain()
		await refresh_begins(step)
		check(not inventory.use_item(held(3)) and link.sent.is_empty(),
			"use waits for the refresh whose %s read is out: %s" % [step, link.sent])
		await old_answer(step)
		await refresh_runs()
		pack()
		await drain()

func older_mmapper() -> void:
	await state(5, 0)
	await drain()
	forget_sent()
	check(inventory.read("look"), "an older MMapper's room read goes")
	await settle(3)
	check(quiet_reads("look").size() == 1 and not quiet_reads("look")[0].has("room") and not link.sent.has("look"),
		"quietly, without asking for the room to be hidden: %s, %s" % [link.sent, link.packages])
	await state(6, 0)
	await drain()
	forget_sent()
	check(inventory.read("look") and quiet_reads("look").size() == 1 and quiet_reads("look")[0].get("room") == true
		and not link.sent.has("look"), "a look is hidden the same way: %s, %s" % [link.sent, link.packages])
	await drain()

func kill(coin_loot: CoinLoot) -> void:
	coin_loot.receive(Protocol.ROOM_INFO, {"id": 701})
	listed += 1
	listing("before %d" % listed, [])
	coin_loot.configure("on")
	coin_loot.combat({"kind": Protocol.COMBAT_KIND_EXPERIENCE})
	coin_loot.removed(7, {"name": "rooster", "type": "npc"})
	coin_loot.combat({"kind": Protocol.COMBAT_KIND_DEATH, "actor": "A rooster"})

func coins() -> void:
	inventory.window.visible = false
	var coin_loot: CoinLoot = app.ground_loot.coins
	await state(5, 0)
	await drain()
	forget_sent()
	kill(coin_loot)
	await settle(3)
	check(link.sent.has("examine") and quiet_reads("examine").is_empty(), "an older MMapper's coin look is plain: %s, %s" % [link.sent, link.packages])
	coin_loot.cancel()
	await state(6, 0)
	await drain()
	forget_sent()
	kill(coin_loot)
	await settle(3)
	check(quiet_reads("examine").size() == 1 and quiet_reads("examine")[0].get("room") == true and not link.sent.has("examine"),
		"the coin look is quiet and hides the room: %s, %s" % [link.sent, link.packages])
	await answer([], "refused", "not idle")
	await settle(3)
	check(quiet_reads("examine").size() == 2, "a refused coin look goes again: %s" % [link.packages])
	listing("after", [{"index": 0, "name": "the corpse of a rooster", "line": "The corpse of a rooster is lying here.",
		"count": 1, "keyword": "corpse", "target": "corpse", "container": true}])
	await answer([])
	await settle(3)
	check(link.sent.has("get coins corpse"), "and the corpse's coins are taken: %s" % [link.sent])
