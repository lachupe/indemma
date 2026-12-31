# tier: fast
extends "res://tests/test_support.gd"

# Free travel after leaving the game (FIX.34, the user's live test of 2026-10-03): once the character has rented,
# quit or MUME's link is down, the explorer goes room to room on its own again, as before connecting, with MMapper
# still attached. A movement key walks it and sends nothing to MUME (Alt only walks), so does the Exits menu's way,
# and a step typed on the command line walks while MUME is not there to hear it; at MUME's account menu a typed line
# is the menu's and goes to MUME. The figure the rent took away comes back with the first step, as a spirit. A
# character entering the game again ends it: the key is MUME's once more, and MMapper's position puts the body back.
#
#   ./run.sh --headless --script tests/free_travel_smoke.gd

const SmallWorld = preload("res://tests/small_world.gd")

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

class ShutDoors extends OfflineDoors:
	func blocks(_from: String, _direction: String) -> bool:
		return true

func state(game: String, upstream: String = "connected") -> void:
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": upstream, "game": game, "echo": true}]])

func question(open: bool) -> void:
	link.feed([["MMapper.Question.State", {"open": true, "id": 8, "text": "Are you sure?", "choices": ["yes", "no"]} if open else {"open": false, "id": 8}]])

## The moves among what was sent since `before`.
func moves_sent(before: int) -> Array[String]:
	return link.sent.slice(before).filter(func(text: String) -> bool:
		return text in ["north", "south", "east", "west", "up", "down", "n", "s", "e", "w", "u", "d"])

func three_away(map: MapCatalogue, from: String) -> String:
	var seen: Dictionary = {from: true}
	var level: Array[String] = [from]
	for depth: int in range(3):
		var next: Array[String] = []
		for at: String in level:
			for direction: String in KnownRoute.ORDER:
				for into: String in map.known_targets(at, direction):
					if not seen.has(into):
						seen[into] = true
						next.append(into)
		level = next
	for id: String in level:
		if KnownRoute.way(map, from, id).size() == 3:
			return id
	return ""

func travel(goal: String) -> int:
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()
	var before: int = link.sent.size()
	app.session_controller.submit_typed("#travel " + goal)
	await settle()
	return before

func travel_checks() -> void:
	var goal: String = three_away(app.catalogue, "1")
	check(not goal.is_empty(), "a room three steps from room 1")
	if goal.is_empty():
		return
	var walk: Array[PackedStringArray] = KnownRoute.walk(app.catalogue, "1", goal)
	var before: int = await travel(goal)
	check_eq(", ".join(moves_sent(before)), walk[0][0], "a travel sends its first step only")
	for room: String in walk[1]:
		app.session_controller.on_remote_position(position_at(app.catalogue, room))
		await settle()
	check_eq(", ".join(moves_sent(before)), ", ".join(walk[0]), "and each next step once the body arrives, three rooms")
	check(not app.navigator.route.active() and app.body_view.body_room == goal, "the walk ends where it was asked")
	before = await travel(goal)
	link.feed([["MMapper.Char.Refused", {"action": "", "reason": "door-closed", "text": "The door seems to be closed.", "dir": "e"}]])
	await settle()
	check(not app.navigator.route.active() and app.navigator.route.stopped == "The door seems to be closed.", "a refusal stops it")
	app.session_controller.on_remote_position(position_at(app.catalogue, walk[1][0]))
	await settle()
	check_eq(moves_sent(before).size(), 1, "and nothing more is sent")
	before = await travel(goal)
	app.input_controller.escape()
	check(not app.navigator.route.active() and app.navigator.route.stopped == Navigator.ESCAPE, "Escape stops it")
	before = await travel(goal)
	link.feed([["Char.Vitals", {"opponent": "an orc"}]])
	await settle()
	check(not app.navigator.route.active() and app.navigator.route.stopped == Navigator.FIGHT, "a fight stops it")
	link.feed([["Char.Vitals", {"opponent": null}]])
	await settle()
	before = await travel(goal)
	app.contexts.ui.tell("")
	question(true)
	await settle()
	check(not app.navigator.route.active() and app.navigator.route.stopped == "MUME asks a question", "a question stops it")
	check(app.contexts.ui.notice().contains("Walk stopped: MUME asks a question"), "and says why: %s" % app.contexts.ui.notice())
	app.session_controller.on_remote_position(position_at(app.catalogue, walk[1][0]))
	await settle()
	check_eq(moves_sent(before).size(), 1, "no next step answers the question")
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()
	before = link.sent.size()
	app.session_controller.submit_typed("#travel " + goal)
	await settle()
	check(moves_sent(before).is_empty() and not app.navigator.route.active(), "no walk starts while the question is open: %s" % [link.sent.slice(before)])
	app.session_controller.submit_typed("n")
	await settle()
	check(link.sent.slice(before).has("n"), "a typed step goes")
	question(false)
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()
	before = await travel(goal)
	check_eq(moves_sent(before).size(), 1, "the question closed, a walk starts again")
	app.navigator.stop_route(Navigator.ESCAPE)
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()
	before = await travel(goal)
	app.navigator.move_key("north", false)
	check(not app.navigator.route.active() and app.navigator.route.stopped == Navigator.BY_HAND, "a step by hand stops it")
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()
	await unplaced_checks(goal)
	spoiler_checks()
	await room_order_checks()
	await engaged_checks(goal)
	await replan_checks(goal)
	await protocol_checks(goal)

func unplaced_checks(goal: String) -> void:
	app.body_view.confirm_body(false)
	var before: int = link.sent.size()
	app.session_controller.submit_typed("#travel " + goal)
	await settle()
	check(moves_sent(before).is_empty() and not app.navigator.route.active(), "a spirit's travel sends nothing and arms nothing: %s" % [link.sent.slice(before)])
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()
	link.driving = false
	before = link.sent.size()
	app.session_controller.submit_typed("#travel " + goal)
	await settle()
	check(moves_sent(before).is_empty() and not app.navigator.route.active(), "observing, travel arms nothing")
	link.driving = true

func shut_door_checks(goal: String) -> void:
	var real: OfflineDoors = app.session_controller.offline_doors
	app.session_controller.offline_doors = ShutDoors.new(app.contexts, real.doors_of, real.say)
	app.navigator.doors_block = true
	check(app.navigator.request_room("1", true), "the body is put in room 1")
	await settle(5)
	app.session_controller.submit_typed("#travel " + goal)
	await settle(5)
	check(not app.navigator.route.active() and app.navigator.route.stopped == Navigator.BLOCKED and app.body_view.body_room == "1", "a shut door stops an offline walk where it stands")
	app.navigator.doors_block = false
	app.session_controller.offline_doors = real

func spoiler_checks() -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	policy.configure(app.catalogue, {"rooms": {"mume:" + app.catalogue.room_table.server_of("1"): {"src": "live", "last": 1}}}, true)
	var told: String = app.navigator.travel_command("5")
	var room_name: String = app.catalogue.room_table.name_of("5")
	check(not app.catalogue.mapped("5") and not room_name.is_empty() and not told.contains(room_name) and told.contains("not been discovered"), "travel to an undiscovered room does not name it: %s" % told)
	policy.configure(app.catalogue, {}, false)

func room_order_checks() -> void:
	var orcs: Array[Dictionary] = [{"id": 71, "name": "an orc", "type": "npc"}, {"id": 72, "name": "an orc", "type": "npc"}]
	link.feed([["Room.Chars.Set", orcs]])
	await settle()
	var held: ActionFacts = app.session_controller.actions.current_facts()
	await settle()
	check(app.session_controller.actions.current_facts() == held, "the facts stay while nothing is said")
	link.feed([["Room.Chars.Set", [orcs[1], orcs[0]]]])
	await settle()
	check(app.room_chars.order == [72, 71] and app.session_controller.actions.current_facts() != held,
		"a look that tells only another order has the facts gathered again: %s" % [app.room_chars.order])
	link.feed([["Room.Chars.Set", []]])
	await settle()

func engaged_checks(goal: String) -> void:
	var held: ActionFacts = app.session_controller.actions.current_facts()
	held.pinned = ActionFacts.YES
	var told: String = app.navigator.travel_command(goal)
	check(not told.is_empty() and not app.navigator.route.active(), "a character held by an attacker is not walked: %s" % told)
	held.pinned = ActionFacts.NO
	await travel(goal)
	var before: int = link.sent.size()
	app.session_controller.on_remote_position(position_at(app.catalogue, app.navigator.route.rooms[0]))
	link.feed([["Char.Vitals", {"opponent": "an orc"}]])
	await settle()
	check(moves_sent(before).is_empty() and app.navigator.route.stopped == Navigator.FIGHT, "a fight begun with the step ends the walk before the next move: %s" % [link.sent.slice(before)])
	link.feed([["Char.Vitals", {"opponent": null}]])
	await settle()
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()

func replan_checks(goal: String) -> void:
	var before: int = await travel(goal)
	var rooms: PackedStringArray = app.navigator.route.rooms.duplicate()
	var told: String = app.navigator.travel_command(goal)
	check(not told.is_empty() and moves_sent(before).size() == 1 and app.navigator.route.rooms == rooms, "a second travel while a step is in flight sends nothing and keeps the walk: %s" % told)
	check(not app.navigator.route.plan(app.catalogue, "1", "no-such-room") and app.navigator.route.rooms == rooms, "a plan that finds no way leaves the walk standing")
	app.navigator.stop_route(Navigator.ESCAPE)

func protocol_checks(goal: String) -> void:
	check_eq(app.commands.mouse_binding("Double Left on room"), [true, "#travel $room"], "a double click on a room is bound to #travel")
	var before: int = await travel(goal)
	link.feed([["MMapper.Char.Refused", {"action": "", "reason": "queued", "text": "You are busy.", "dir": ""}]])
	await settle()
	check(app.navigator.route.active() and moves_sent(before).size() == 1, "a queued command does not stop the walk")
	var away: String = "5" if app.navigator.route.rooms[0] != "5" else "3"
	app.session_controller.on_remote_position(position_at(app.catalogue, away))
	await settle()
	check(not app.navigator.route.active() and app.navigator.route.stopped == RouteWalk.AWAY, "arriving in another room ends it as having gone another way")
	await travel(goal)
	app.session_controller.submit_typed("w")
	await settle()
	check(not app.navigator.route.active() and app.navigator.route.stopped == Navigator.BY_HAND, "a step typed on the command line ends it")
	link.feed([["Char.Vitals", {"opponent": "an orc"}]])
	await settle()
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()
	before = link.sent.size()
	app.session_controller.submit_typed("#travel " + goal)
	await settle()
	check(moves_sent(before).is_empty() and not app.navigator.route.active(), "travel is refused while fighting")
	link.feed([["Char.Vitals", {"opponent": null}]])
	await settle()

func offline_checks(goal: String) -> void:
	check(app.navigator.request_room("1", true), "the body is put in room 1")
	await settle(5)
	var before: int = link.sent.size()
	app.session_controller.submit_typed("#travel " + goal)
	await settle(30)
	check(app.body_view.body_room == goal and not app.navigator.route.active() and moves_sent(before).is_empty(), "offline, travel walks the whole way and sends nothing: %s" % app.body_view.body_room)

func cancel_checks() -> void:
	var goal: String = three_away(app.catalogue, "1")
	await travel(goal)
	check(app.navigator.route.active(), "a walk is armed")
	app.session_controller.on_you_died()
	check(not app.navigator.route.active() and app.navigator.route.stopped == Navigator.DIED, "a death ends it")
	await travel(goal)
	var next: String = app.navigator.route.rooms[0]
	check(app.navigator.request_room(next, true), "the walk's next room is chosen by hand")
	await settle()
	check(not app.navigator.route.active() and app.navigator.route.stopped == Navigator.RELOCATED, "a room chosen by hand ends it, though it is the walk's next room")
	await travel(goal)
	state("rented")
	await settle()
	check(not app.navigator.route.active() and app.navigator.route.stopped == Navigator.LEFT_GAME, "leaving the game ends it")
	state("playing")
	link.feed([["Char.Name", {"name": "Idwar", "fullname": "Idwar"}]])
	await settle()
	await travel(goal)
	if not await SmallWorld.load_into(self, app):
		return
	await settle(5)
	check(not app.navigator.route.active() and app.navigator.route.stopped == Navigator.RELOADED, "a map loaded again ends it")
	await travel(goal)
	app.session_controller.on_link_state("disconnected")
	check(not app.navigator.route.active() and app.navigator.route.stopped == Navigator.LINK_DOWN, "a link that goes down ends it")

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle()
	if not await SmallWorld.load_into(self, app):
		return
	await settle(5)

	state("playing")
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()
	app.session_controller.step_cautions._ahead.clear()
	app.catalogue.room_table.set_field("5", "sundeath", ["SUNDEATH"])
	app.vitals.status["race"] = "Orc"
	app.world_clock.on_time({"hour": 14, "minute": 0, "dawnHour": 5, "duskHour": 21, "precision": "hour"})
	app.contexts.ui.tell("")
	app.session_controller.submit_typed("e")
	check(app.contexts.ui.notice().contains("lies in the sun; night in 7 ticks"), "an orc is warned of the sun ahead: %s" % app.contexts.ui.notice())
	app.session_controller.step_cautions._ahead.clear()
	app.vitals.status["race"] = "Man"
	app.contexts.ui.tell("")
	app.session_controller.submit_typed("e")
	check(not app.contexts.ui.notice().contains("sun"), "a man is not: %s" % app.contexts.ui.notice())
	app.session_controller.step_cautions._ahead.clear()
	app.vitals.status.erase("race")
	app.session_controller.on_you_died()
	app.session_controller.on_remote_position(position_at(app.catalogue, "5"))
	check(app.contexts.ui.notice().begins_with("Your corpse: ") and app.contexts.ui.notice().ends_with("1 step: w"), "the corpse's room and the way back: %s" % app.contexts.ui.notice())
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	check(app.contexts.ui.notice() == "Your corpse is here." and app.session_controller._corpse_room.is_empty(), "and at the corpse: %s" % app.contexts.ui.notice())
	check(KnownRoute.short(PackedStringArray(["east", "east", "east", "north", "west", "west"])) == "3e n 2w", "a walk written short")
	app.session_controller.step_cautions._ahead.clear()
	var ridable_before: Array = app.catalogue.room_table.values("5", "ridable")
	app.catalogue.room_table.set_field("5", "ridable", ["NOT_RIDABLE"])
	app.vitals.vitals["ride"] = true
	app.contexts.ui.tell("")
	app.session_controller.submit_typed("e")
	check(app.contexts.ui.notice().contains("cannot be ridden into"), "riding into a no-ride room is warned of: %s" % app.contexts.ui.notice())
	app.session_controller.step_cautions._ahead.clear()
	app.vitals.vitals.erase("ride")
	app.contexts.ui.tell("")
	app.session_controller.submit_typed("e")
	check(not app.contexts.ui.notice().contains("ridden"), "on foot it is not: %s" % app.contexts.ui.notice())
	app.session_controller.step_cautions._ahead.clear()
	app.catalogue.room_table.set_field("5", "ridable", ridable_before)
	var flags_before: Array = app.catalogue.room_table.exit_of("1", "east")["flags"]
	app.catalogue.room_table.change_exit("1", "east", {"flags": flags_before + ["CLIMB"]})
	var terrain_before: Array = app.catalogue.room_table.values("5", "terrain")
	app.catalogue.room_table.set_field("5", "terrain", ["WATER"])
	app.vitals.vitals["mp"] = 5
	app.vitals.vitals["maxmp"] = 100
	app.contexts.ui.tell("")
	app.session_controller.submit_typed("e")
	check(app.contexts.ui.notice().contains("a climb") and app.contexts.ui.notice().contains("deep water (swim)") and app.contexts.ui.notice().contains("only 5 moves left"),
		"a climb into deep water with few moves is warned of: %s" % app.contexts.ui.notice())
	app.session_controller.step_cautions._ahead.clear()
	app.catalogue.room_table.change_exit("1", "east", {"flags": flags_before})
	app.catalogue.room_table.set_field("5", "terrain", terrain_before)
	app.catalogue.room_table.drop_field("5", "sundeath")
	app.vitals.vitals.erase("mp")
	app.vitals.vitals.erase("maxmp")
	check(app.body_view.body_room == "1" and app.body_view.body_confirmed and not app.navigator.free_travel(),
		"playing, the body stands in room 1 and there is no free travel")
	var before: int = link.sent.size()
	app.navigator.move_key("east", false)
	await settle()
	check(moves_sent(before) == ["east"] and app.body_view.current == "1", "a movement key is sent to MUME: %s" % [link.sent.slice(before)])
	app.contexts.ui.tell("")
	app.session_controller.submit_typed("e")
	check(not app.contexts.ui.notice().contains("no way"), "a step the map has is not warned of: %s" % app.contexts.ui.notice())
	app.session_controller.submit_typed("u")
	check(app.contexts.ui.notice().begins_with("Step 2, up: no way from") and link.sent.has("u"), "the second step up from room 5 is warned of, and sent: %s" % app.contexts.ui.notice())
	app.session_controller.on_remote_position(position_at(app.catalogue, "5"))
	app.session_controller.on_remote_position(position_at(app.catalogue, "5"))
	check(app.session_controller.step_cautions._ahead.size() == 1, "a new room answers one step, its repeat none: %s" % [app.session_controller.step_cautions._ahead])
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()
	await travel_checks()

	state("rented")
	await settle()
	check(app.game_away == "rented" and app.navigator.free_travel(), "after a rent the explorer travels freely")
	check(not app.actor.visible, "the figure is not drawn where the character rented (FIX.4)")
	before = link.sent.size()
	app.navigator.move_key("east", false)
	await settle(5)
	check(moves_sent(before).is_empty(), "a movement key sends nothing to MUME: %s" % [link.sent.slice(before)])
	check(app.body_view.current == "5" and app.body_view.body_room == "5", "and walks the explorer east, to room 5: %s" % app.body_view.current)
	check(app.actor.visible and app.actor.spirit, "drawn again with the step, as a spirit")
	check(not app.hud.info.title.text.begins_with("Rented"), "the room panel shows the room walked into: '%s'" % app.hud.info.title.text)
	app.navigator.move_key("west", true)
	await settle(5)
	check(app.body_view.current == "1" and not app.body_view.peeking and moves_sent(before).is_empty(), "Alt only walks, back to room 1: %s" % app.body_view.current)
	var north: String = app.navigator.step_target("1", "north")
	check(not north.is_empty(), "room 1 has a way north")
	app.navigator.follow_exit("north", north)
	await settle(5)
	check(app.body_view.current == north and moves_sent(before).is_empty(), "the Exits menu's way is walked, not sent: %s" % app.body_view.current)
	check(app.navigator.request_room("1", true) and app.body_view.current == "1" and moves_sent(before).is_empty(),
		"and a room chosen is gone to: %s" % app.body_view.current)
	await settle(5)

	await offline_checks(three_away(app.catalogue, "1"))
	await shut_door_checks(three_away(app.catalogue, "1"))

	before = link.sent.size()
	app.session_controller.submit_typed("e")
	await settle(5)
	check(link.sent.slice(before).has("e") and app.body_view.current == "1", "at the account menu a typed `e` is the menu's: %s" % [link.sent.slice(before)])
	state("unknown", "disconnected")
	await settle()
	check(app.game_away == "gone" and app.navigator.free_travel(), "MUME gone: free travel")
	app.session_controller.on_remote_position(position_at(app.catalogue, "3"))
	await settle()
	check(app.body_view.body_room == "1", "a position MMapper replays while MUME is not connected is not taken (FIX.42): %s" % app.body_view.body_room)
	before = link.sent.size()
	app.session_controller.submit_typed("e")
	await settle(5)
	check(moves_sent(before).is_empty() and app.body_view.current == "5", "and a typed `e` walks east: %s, %s" % [app.body_view.current, link.sent.slice(before)])
	app.navigator.move_key("west", false)
	await settle(5)
	check(app.body_view.current == "1" and moves_sent(before).is_empty(), "as a key does: %s" % app.body_view.current)

	state("menu")
	await settle()
	check(app.navigator.free_travel(), "MUME back at its menu: still free travel")
	state("playing")
	link.feed([["Char.Name", {"name": "Idwar", "fullname": "Idwar"}]])
	app.session_controller.on_remote_position(position_at(app.catalogue, "3"))
	await settle(5)
	check(not app.navigator.free_travel() and app.game_away.is_empty(), "a character in the game ends free travel")
	check(app.body_view.body_confirmed and not app.actor.spirit, "and MMapper's position puts the body back, solid")
	before = link.sent.size()
	app.navigator.move_key("south", false)
	await settle()
	check(moves_sent(before) == ["south"], "the key is MUME's again: %s" % [link.sent.slice(before)])
	await cancel_checks()
	end_test(0)
