# tier: fast
extends "res://tests/test_support.gd"

# ARCH.5: the session's readers as one registry. SessionState reads MMapper.Session.State once and the router has it
# applied before a handler of that package runs; every reader of SessionReaders reports empty for forget(reason) and
# the game's clock goes only with the link; one SessionClock drives every reader's timing; and every session-layer file
# that registers on the router is a member of the registry (or one of the files kept out of it, named below).
# Synthetic: no map, no MMapper.
#
#   ./run.sh --headless --script tests/session_readers_smoke.gd

## Files of src/runtime/session/ that register on PackageRouter and are not a field of SessionReaders yet, each with who holds
## them instead. A new file that registers must join the registry, never this list.
const OUTSIDE: Dictionary[String, String] = {
	"char_affects.gd": "CharSheet.affects, under char_sheet",
	"command_states.gd": "one for each link (CommandStates.of()): it names the lines CommandSink sends",
	"mume_link.gd": "the link itself",
	"session_gate.gd": "the session context's gate (ARCH.20, FIX.714): its quiet clock resets on the link's and the session's state",
	"session_lifecycle.gd": "the explorer's own member",
	"social_feed.gd": "the session controller's",
	"xml_stream.gd": "the explorer's own member",
	"zone_scout.gd": "a feature",
}

class CountingClock extends WorldClock:
	var cleared: int = 0
	func clear() -> void:
		cleared += 1
		super()

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	state_checks()
	router_checks()
	forget_checks()
	clock_checks()
	membership_checks()
	if failed:
		print("session readers smoke FAILED")
		end_test(1)
		return
	print("session readers smoke OK")
	end_test(0)

func state_checks() -> void:
	var playing: SessionState = SessionState.of({"game": "playing", "upstream": "connected", "role": "driving",
		"quiet": 1, "hidden": 2.0, "log": "x", "trade": "3"})
	check(playing.playing and playing.up() and not playing.gone() and not playing.away() and playing.role == "driving",
		"a character in the game with MUME up is playing")
	check(playing.capability("quiet") == 1 and playing.capability("hidden") == 2 and playing.capability("log") == 0
		and playing.capability("trade") == 3 and playing.capability("nothing") == 0,
		"the capabilities come as whole numbers, 0 for none")
	var gone: SessionState = SessionState.of({"game": "playing", "upstream": "disconnected"})
	check(gone.gone() and not gone.playing and not gone.up(), "MUME gone is not playing, whatever game says")
	check(SessionState.of({"game": "menu", "upstream": "connected"}).away() and SessionState.of({"game": "rented"}).away()
		and not SessionState.of({"game": "unknown"}).away(), "menu, rented and quit are away")
	var bare: SessionState = SessionState.of({})
	check(bare.upstream.is_empty() and not bare.has_upstream and bare.up() and not bare.playing and bare.role == "observing",
		"an empty payload says nothing, and counts as MUME there")
	check(SessionState.of(null).game.is_empty(), "no payload is an empty state")

func router_checks() -> void:
	var link := detached_link()
	var router: PackageRouter = PackageRouter.of(link)
	check(not router.session.playing, "no state before one has come")
	var seen: Array[String] = []
	var package_seen := func(_package: String, _payload: Variant) -> void:
		seen.append("package %s %s" % [router.session.game, router.session.capability("quiet")])
	var state_seen := func(payload: Dictionary) -> void:
		seen.append("state %s" % SessionState.of(payload).game)
	router.on(Protocol.MMAPPER_SESSION_STATE, package_seen)
	router.on_session_state(state_seen)
	link.receive('MMapper.Session.State {"game":"playing","upstream":"connected","role":"driving","quiet":1}')
	check(seen == ["package playing 1", "state playing"],
		"a package's handlers find the state it announces applied: %s" % [seen])
	link.receive('MMapper.Session.State {"game":"menu","upstream":"connected","role":"driving"}')
	check(router.session.game == "menu" and router.session.away(), "the next state replaces it")
	router.off(package_seen)
	router.off(state_seen)
	seen.clear()
	link.receive('MMapper.Session.State {"game":"playing","upstream":"connected","role":"driving"}')
	check(seen.is_empty() and router.session.playing, "detaching both callbacks leaves the session running without another delivery")
	link.free()

func forget_checks() -> void:
	var link := detached_link()
	var readers := SessionReaders.new()
	readers.room_chars = RoomChars.new()
	readers.room_objects = GroundItems.new()
	readers.vitals = CharVitals.new()
	readers.char_sheet = CharSheet.new()
	readers.char_modes = CharModes.new()
	readers.skills = KnownSkills.new()
	readers.group = GroupState.new()
	readers.actions = ActionModel.new()
	readers.combat_feed = CombatFeed.new()
	var clock := CountingClock.new()
	readers.world_clock = clock
	readers.weather = WeatherState.new()
	HeldNodes.own(readers)
	readers.room_chars.listen(link)
	readers.vitals.listen(link)
	readers.char_sheet.listen(link)
	readers.char_modes.listen(link)
	readers.group.listen(link)
	for reason: String in [SessionReaders.LINK_DOWN, SessionReaders.LEFT_GAME]:
		link.receive('Room.Chars.Set [{"id":5,"name":"a hobbit","type":"npc"}]')
		link.receive('Char.Vitals {"hp":30,"maxhp":40,"sneak":true}')
		link.receive('MMapper.Char.Burden {"pounds":14,"word":"Light"}')
		link.receive('Group.Set [{"id":9,"name":"Frodo","type":"ally"}]')
		readers.skills.rows = {"bash": {"knowledge": "good"}}
		readers.skills.known = true
		readers.char_items.inventory = [{"name": "a lantern"}]
		readers.char_items.inventory_known = true
		check(not readers.room_chars.occupants.is_empty(), "room_chars holds what it was fed (%s)" % reason)
		check(readers.vitals.hit_points() == 30.0, "vitals hold what they were fed (%s)" % reason)
		check(not readers.char_sheet.received_at.is_empty(), "the sheet holds what it was fed (%s)" % reason)
		check(not readers.group.members.is_empty(), "the group holds what it was fed (%s)" % reason)
		check(not readers.char_modes.values.is_empty(), "the modes hold what they were fed (%s): %s" % [reason, readers.char_modes.values])
		check(readers.skills.known, "the skills hold what they were fed (%s)" % reason)
		var cleared: int = clock.cleared
		readers.actions.learn_noride("hall", "east", "no riding")
		readers.combat_feed.thrown = true
		readers.coin_loot.configure("on")
		readers.forget(reason)
		check(not readers.coin_loot.enabled, "forget(%s) clears session-only coin collection" % reason)
		check(not readers.actions.noride_learnt("hall", "east") and not readers.combat_feed.thrown,
			"forget(%s) clears session-only movement and combat facts" % reason)
		check(readers.room_chars.occupants.is_empty() and readers.vitals.hit_points() < 0.0
			and readers.char_sheet.received_at.is_empty() and readers.group.members.is_empty()
			and readers.char_modes.values.is_empty() and not readers.skills.known and readers.skills.rows.is_empty()
			and readers.char_items.inventory.is_empty() and not readers.char_items.inventory_known,
			"forget(%s) leaves every reader empty" % reason)
		check(clock.cleared == cleared + (1 if reason == SessionReaders.LINK_DOWN else 0),
			"the game's clock goes with the link only (%s)" % reason)
	check(readers.owns(readers.group) and not readers.owns(link) and not readers.owns(null), "owns() names the members")
	link.free()

func clock_checks() -> void:
	var readers := SessionReaders.new()
	readers.room_chars = RoomChars.new()
	readers.char_sheet = CharSheet.new()
	readers.char_modes = CharModes.new()
	readers.skills = KnownSkills.new()
	readers.group = GroupState.new()
	readers.doors = preload("res://src/runtime/features/door_state.gd").new()
	readers.trade = TradeState.new()
	readers.quiet = QuietRead.new()
	readers.important_log = ImportantLog.new()
	readers.actions = ActionModel.new()
	HeldNodes.own(readers)
	var clock := SessionClock.frozen_at(100.0, 1760000000.0)
	readers.use_clock(clock)
	check(readers.coin_loot.clock == clock, "coin checks use the shared clock")
	check(readers.room_chars.clock.call() == 100.0 and readers.group.following.now() == 100.0
		and readers.char_sheet.now() == 100.0 and readers.char_modes.now() == 100.0
		and readers.char_sheet.needs.clock.call() == 100.0 and float(readers.skills.clock.call()) == 100.0,
		"one clock gives every reader the same seconds")
	check(readers.char_sheet.affects.clock.call() == 1760000000.0 and clock.msec() == 100000,
		"and the same wall time and milliseconds")
	clock.advance(5.0)
	check(readers.room_chars.clock.call() == 105.0 and readers.group.following.now() == 105.0
		and readers.char_modes.now() == 105.0 and readers.char_sheet.affects.clock.call() == 1760000005.0,
		"moving it moves them all")
	check(readers.doors.call("now_ms") == 105000 and readers.trade.now() == 105.0, "the doors' gaps and the trade's waits as well")
	check(readers.quiet.now() == 105.0 and readers.actions.now() == 105.0 and float(readers.important_log.clock.call()) == 1760000005.0,
		"the quiet reads, the action model and the Log's stamps as well")
	check(readers.stats() == readers.stats() and not readers.stats().items.is_empty(), "the item stats are read once and shared")
	check(SessionClock.new().seconds() >= 0.0, "an unset clock reads the engine's")

## Every file of src/runtime/session/ that registers on the router is a field of the registry or named in OUTSIDE.
func membership_checks() -> void:
	var fields: PackedStringArray = []
	var files: PackedStringArray = []
	var registry := SessionReaders.build(ReactionRules.shipped())
	for property: Dictionary in registry.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0 and property["class_name"] != &"" \
				and property["name"] != "clock":
			fields.append(str(property["class_name"]))
		# A reader with no class_name (a Node) is a field by its script's file.
		var held: Variant = registry.get(property["name"])
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0 and held is Object and held.get_script() != null:
			files.append((held.get_script() as Script).resource_path.get_file())
	var dir := DirAccess.open("res://src/runtime/session")
	var unknown: PackedStringArray = []
	var stale: PackedStringArray = []
	var registered: PackedStringArray = []
	for file: String in dir.get_files():
		if not file.ends_with(".gd"):
			continue
		var source: String = FileAccess.get_file_as_string("res://src/runtime/session/" + file)
		if source.find("PackageRouter.of(") < 0:
			continue
		registered.append(file)
		var declared: String = source.get_slice("class_name ", 1).get_slice("\n", 0).strip_edges()
		if declared in fields or file in files or OUTSIDE.has(file):
			continue
		unknown.append(file)
	for file: String in OUTSIDE:
		if not file in registered:
			stale.append(file)
	for property: Dictionary in registry.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0 and property["name"] in ["doors", "trade", "item_stats"]:
			continue
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0 and property["class_name"] != &"" or property["name"] in ["char_items", "room_contents"]:
			check(registry.get(property["name"]) != null, "build() makes %s" % property["name"])
	check(unknown.is_empty(), "every router reader of src/runtime/session is a SessionReaders field (add these): %s" % [unknown])
	check(stale.is_empty(), "OUTSIDE names only files that register (remove these): %s" % [stale])
	check(fields.size() >= 9, "the registry has its typed fields: %s" % [fields])
