# tier: fast
extends "res://tests/test_support.gd"

# The room's objects and its containers, as MMapper publishes them: MMapper.Room.Contents at the
# prompt that ends a room display, and MMapper.Room.Container for each reply to a container
# command. The frames are fed through a MumeLink exactly as MMapper writes them (the first two are
# the ones MMapper's TestFrontend checks byte for byte), because the payload shapes are the point:
# ids at the top level, null for what is unknown, and a state that only ever comes with the
# contents. What a looked-into container here holds is kept per object, from a look MMapper paired
# with it (MMapper.Room.Container) or from MMapper.Char.Container with where "here" and its target,
# and dropped by a new room display, a get or put at it, a closed reply and any MMapper.Char.Item
# that moved something. Also checks the explorer's add_feature() path -- the typed contexts given
# before _ready(), their link listened to, forget() on disconnect -- with a stand-in app, so no map
# is needed.
#
#   ./run.sh --headless --script tests/room_contents_smoke.gd

const RoomContents = preload("res://src/runtime/session/room_contents.gd")

const CONTENTS_FRAME: String = ('MMapper.Room.Contents {"entered":true,"externalId":1,"objects":['
	+ '{"container":true,"count":1,"index":0,"keyword":"chest",'
	+ '"line":"A wooden chest stands in the corner.","name":null,'
	+ '"state":{"empty":null,"known":1790000000,"locked":true,"open":false,'
	+ '"pickproof":null},"target":"chest"},'
	+ '{"container":false,"count":1,"index":1,"keyword":null,'
	+ '"line":"A large torch lies here among the dust.","name":null,'
	+ '"state":{"empty":null,"known":0,"locked":null,"open":null,"pickproof":null},'
	+ '"target":null}],"seen":true,"serverId":4321}')

const CONTAINER_FRAME: String = ('MMapper.Room.Container {"action":"look","index":0,"items":['
	+ '{"count":1,"name":"a gold ring","text":"a gold ring"},'
	+ '{"count":3,"name":"azure scrolls","text":"three azure scrolls"}],'
	+ '"result":"contents","target":"chest",'
	+ '"text":"chest (here) :\\na gold ring\\nthree azure scrolls"}')

## A link that never opens a socket.
## The stand-in explorer, which holds the link the contexts hand over.
class FakeApp extends Node:
	var link: MumeLink = null

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	protocol_checks()
	accessor_checks()
	looked_checks()
	resend_checks()
	await feature_checks()
	if failed:
		print("room contents smoke FAILED")
		end_test(1)
		return
	print("room contents smoke OK")
	end_test(0)

func protocol_checks() -> void:
	var link := detached_link()
	var contents: Node = RoomContents.new()
	contents.listen(link)

	var changes: Array = []
	var events: Array[Dictionary] = []
	contents.contents_changed.connect(func(server_id: int, objects: Array) -> void:
		changes.append([server_id, objects.size()]))
	contents.container_event.connect(func(event: Dictionary) -> void: events.append(event))

	link.receive(CONTENTS_FRAME)
	check(changes == [[4321, 2]], "contents arrive with the room's MUME id and every object")
	check(contents.server_id == 4321, "MUME's room id is kept")
	check(contents.seen and contents.entered, "a room display that showed the room")
	check(contents.objects.size() == 2, "two objects")
	var chest: Dictionary = contents.objects[0]
	check(str(chest["line"]) == "A wooden chest stands in the corner.", "the line as MUME wrote it")
	check(chest["name"] == null, "no <object> name is null, not an empty string")
	check(bool(chest["container"]) and str(chest["keyword"]) == "chest", "the chest is a container")
	check(int(chest["count"]) == 1, "one of it")

	link.receive(CONTAINER_FRAME)
	check(events.size() == 1, "a reply to a container command is passed on")
	var event: Dictionary = events[0]
	check(str(event["action"]) == "look" and str(event["result"]) == "contents", "a look that listed things")
	check(int(event["index"]) == 0, "at the first object")
	check((event["items"] as Array).size() == 2, "with both items")
	check(int((event["items"] as Array)[1]["count"]) == 3, "three azure scrolls are three")
	check(str(event["text"]).contains("\n"), "the reply keeps its lines")
	check(contents.last_event == event, "the last event is kept")
	# The state a reply implies is MMapper's to say, in the contents that follow it.
	check(contents.is_state(0, "locked"), "the state stays what the contents said")

	# The same room again after the reply: `entered` false, and the state MMapper now knows.
	link.receive('MMapper.Room.Contents {"entered":false,"externalId":1,"objects":[' +
		'{"container":true,"count":1,"index":0,"keyword":"chest",' +
		'"line":"A wooden chest stands in the corner.","name":null,' +
		'"state":{"empty":false,"known":1790000060,"locked":false,"open":true,' +
		'"pickproof":null},"target":"chest"}],"seen":true,"serverId":4321}')
	check(not contents.entered, "a change of state is not a room display")
	check(contents.is_state(0, "open") and not contents.is_state(0, "locked"), "the new state replaces the old")
	check(contents.state_of(0).get("pickproof") == null, "what is unknown stays null")

	# A room MUME gave no id for, seen in the dark.
	link.receive('MMapper.Room.Contents {"entered":true,"objects":[],"seen":false}')
	check(contents.server_id == -1, "a missing MUME id is -1")
	check(not contents.seen and contents.objects.is_empty(), "an unseen room has no objects to show")
	check(contents.is_for_room(-1) and not contents.is_for_room(4321), "objects without an id belong to a room without one, never to a room with one")

	# Somebody else's packages, and nonsense, change nothing.
	link.receive('MMapper.Weather.Ground {"snow":"none","frost":"none","ice":"none","entered":true}')
	link.receive("MMapper.Room.Contents")
	check(contents.contents_received == 3, "only well-formed MMapper.Room.Contents are read")
	check(contents.events_received == 1, "and only MMapper.Room.Container are events")
	contents.free()
	link.free()

func accessor_checks() -> void:
	var contents: Node = RoomContents.new()
	contents.on_contents({
		"serverId": 12345, "seen": true, "entered": true,
		"objects": [
			{"index": 0, "line": "A wooden chest stands in the corner.", "name": null, "count": 1,
				"container": true, "keyword": "chest", "target": "chest",
				"state": {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}},
			{"index": 1, "line": "A large torch lies here among the dust.", "name": null, "count": 1,
				"container": false, "keyword": null, "target": null,
				"state": {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}},
			{"index": 2, "line": "A wooden chest stands in the corner.", "name": null, "count": 1,
				"container": true, "keyword": "chest", "target": "2.chest",
				"state": {"open": null, "locked": true, "pickproof": true, "empty": null, "known": 1790000000}},
		],
	})
	check(contents.containers().size() == 2, "two of the three are containers")
	check(contents.target_for(2) == "2.chest", "the second chest is 2.chest")
	check(contents.target_for(1) == "", "a torch has no target")
	check(contents.target_for(9) == "", "nor does an object that is not there")
	check(contents.is_state(2, "pickproof"), "known pickproof")
	check(not contents.is_state(0, "locked"), "unknown is not locked")
	check(contents.indices_of_line("A wooden chest stands in the corner.") == PackedInt32Array([0, 2]),
		"identical lines are told apart by their order")
	check(contents.is_for_room(12345) and not contents.is_for_room(54321) and not contents.is_for_room(-1), "MUME's id names the room")
	contents.forget()
	check(contents.objects.is_empty() and contents.server_id == -1, "forget() leaves nothing behind")
	contents.free()

func looked_checks() -> void:
	var link := detached_link()
	var contents: Node = RoomContents.new()
	contents.listen(link)
	link.receive(CONTENTS_FRAME)
	check(contents.looked.is_empty(), "nothing is known inside before a look")
	link.receive(CONTAINER_FRAME)
	var chest: Dictionary = contents.looked_into(0)
	check((chest.get("items", []) as Array).size() == 2 and str(chest["items"][1]["text"]) == "three azure scrolls"
		and int(chest["items"][1]["count"]) == 3, "a look MMapper paired with the chest lists what it holds")
	link.receive('MMapper.Char.Container {"keyword":"chest","where":"here","closed":false,"target":"chest",'
		+ '"listingMode":"separate","items":[{"name":"a gold ring","count":1,"text":"a gold ring"},'
		+ '{"name":"azure scrolls","count":3,"text":"three azure scrolls"}]}')
	check(str(contents.looked_into(0).get("listingMode")) == "separate", "the listing's own package says how it was laid out")
	link.receive(CONTAINER_FRAME)
	check(str(contents.looked_into(0).get("listingMode")) == "separate", "and the same look paired again keeps that")
	var rings: String = 'MMapper.Char.Container {"keyword":"chest","where":"here","closed":false,"target":"chest","listingMode":"separate","items":[{"name":"a gold ring","count":1},{"name":"a silver ring","count":1},{"name":"a gold ring","count":1}]}'
	link.receive(rings)
	link.receive('MMapper.Char.Item {"action":"get","item":"a gold ring","container":"a wooden chest","text":"You get a gold ring from a wooden chest."}')
	var sorter := ItemClassifier.new()
	check((contents.looked_into(0)["items"] as Array).size() == 2 and SubjectVerbs.item_target(contents.looked_into(0), 0, sorter).is_empty()
		and SubjectVerbs.item_target(contents.looked_into(0), 1, sorter).is_empty(), "one of two gold rings taken from around a silver one: no ring has a word")
	link.receive(rings)
	check(SubjectVerbs.item_target(contents.looked_into(0), 1, sorter) == "2.ring", "until the chest is looked into again")
	link.receive(CONTAINER_FRAME)
	link.receive('MMapper.Char.Container {"keyword":"backpack","where":"used","closed":false,"items":[]}')
	check(contents.looked.size() == 1, "the player's own backpack is not the room's")
	link.receive('MMapper.Char.Container {"complete":false,"keyword":"chest","where":"here","closed":false,"target":"chest",'
		+ '"items":[{"name":"a gold ring","count":1,"text":"a gold ring"}]}')
	link.receive('MMapper.Room.Container {"complete":false,"action":"look","index":0,"result":"contents","target":"chest",'
		+ '"items":[{"name":"a gold ring","count":1,"text":"a gold ring"}],"text":"chest (here) :"}')
	check((contents.looked_into(0)["items"] as Array).size() == 2 and contents.looked_into(0).get("complete") == false
		and SubjectVerbs.item_target(contents.looked_into(0), 0, sorter).is_empty(), "a cut look retains the chest rows without actionable positions")
	link.receive('MMapper.Char.Container {"keyword":"chest","where":null,"closed":true,"target":"chest","contentsKnown":false,"items":[]}')
	check(contents.looked.is_empty(), "a closed reply forgets what was inside")
	link.receive('MMapper.Char.Container {"keyword":"chest","where":"here","closed":false,"items":[]}')
	check(contents.looked_into(0).has("items") and (contents.looked_into(0)["items"] as Array).is_empty(),
		"with no target, the only chest here is the one; seen empty")
	link.receive('MMapper.Char.Item {"action":"refused","reason":"too-heavy","text":"You cannot carry that."}')
	check(contents.looked.size() == 1, "a refusal moved nothing")
	link.receive('MMapper.Char.Item {"action":"get","item":"a gold ring","text":"You get a gold ring from a wooden chest."}')
	check(contents.looked.is_empty(), "a get MUME answered forgets it")
	link.receive(CONTAINER_FRAME)
	link.receive('MMapper.Room.Container {"action":"get","index":0,"result":"contents","target":"chest","text":"You get a gold ring from a wooden chest."}')
	check(contents.looked.is_empty(), "so does a get paired with the chest")
	link.receive(CONTAINER_FRAME)
	link.receive(CONTENTS_FRAME)
	check(contents.looked.is_empty(), "and a new room display")
	link.receive('MMapper.Room.Container {"complete":false,"action":"look","index":0,"result":"empty","target":"chest","items":[]}')
	check(contents.looked_into(0).get("complete") == false, "a cut first look does not prove a chest empty")
	contents.on_contents({"serverId": 4321, "entered": false, "objects": [
		{"index": 0, "name": "an iron chest", "container": true, "keyword": "chest", "target": "chest"}]})
	check(contents.looked.is_empty(), "a different chest at the old index starts unknown")
	var identical := {"index": 0, "name": "an iron chest", "container": true, "keyword": "chest", "target": "chest"}
	contents.on_contents({"serverId": 4321, "objects": [identical, identical.merged({"index": 1, "target": "2.chest"}, true)]})
	contents.record_look(0, {"items": []})
	contents.on_contents({"serverId": 4321, "entered": false, "objects": [identical]})
	check(contents.looked.is_empty(), "a surviving identical chest cannot inherit the first listing")
	link.receive('MMapper.Room.Contents {"serverId":123251,"seen":true,"entered":true,"objects":['
		+ '{"index":0,"line":"The throne of Mandos can be seen in the largest cavern.","name":"throne of Mandos","count":1,'
		+ '"container":true,"keyword":"throne","target":"throne","holds":[{"name":"piece of cheese","count":1,"text":"piece of cheese"},'
		+ '{"name":"torch","count":1,"text":"torch"}]}]}')
	var throne: Dictionary = contents.looked_into(0)
	check((throne.get("items", []) as Array).size() == 2 and str(throne.get("target", "")) == "throne",
		"what a room display shows on a fixture is that container's listing")
	link.receive('MMapper.Char.Item {"action":"get","item":"a torch","container":"the throne of Mandos","text":"You get a torch from the throne of Mandos."}')
	throne = contents.looked_into(0)
	check((throne.get("items", []) as Array).size() == 1 and str(throne["items"][0]["name"]) == "piece of cheese",
		"a get off it takes that thing off its listing: %s" % [throne])
	link.receive('MMapper.Room.Contents {"serverId":123251,"seen":true,"entered":false,"objects":['
		+ '{"index":0,"line":"The throne of Mandos can be seen in the largest cavern.","name":"throne of Mandos","count":1,'
		+ '"container":true,"keyword":"throne","target":"throne","holds":[{"name":"piece of cheese","count":1,"text":"piece of cheese"},'
		+ '{"name":"torch","count":1,"text":"torch"}]}]}')
	check((contents.looked_into(0).get("items", []) as Array).size() == 1,
		"a state change that is no new display does not bring back what was taken")
	contents.free()
	link.free()

func room_row(line: String, keyword: Variant, index: int, state: Dictionary = {}, name: Variant = null) -> Dictionary:
	return {"index": index, "line": line, "name": name, "count": 1, "container": keyword != null, "keyword": keyword, "target": keyword, "state": state}

func lines_in(contents: Node) -> Array[String]:
	var result: Array[String] = []
	for object: Dictionary in contents.objects:
		result.append(str(object["name"]) if str(object["line"]).is_empty() else str(object["line"]))
	return result

func resend_checks() -> void:
	const CHEST := "A wooden chest stands in the corner."
	const TORCH := "A large torch lies here."
	const WOLF := "The corpse of a wild wolf is lying here."
	const BALL := "A bright ball of light is floating here."
	var link := detached_link()
	var contents: Node = RoomContents.new()
	contents.classifier = ItemClassifier.new()
	contents.listen(link)
	var events: Array[Dictionary] = []
	contents.container_event.connect(func(event: Dictionary) -> void: events.append(event))
	var chest: Dictionary = room_row(CHEST, "chest", 0)
	var torch: Dictionary = room_row(TORCH, null, 1, {}, "a large torch")
	var opened: Dictionary = room_row(CHEST, "chest", 0, {"open": true})
	contents.on_contents({"serverId": 7, "entered": true, "objects": [chest, torch]})
	var body: Dictionary = contents.leave_corpse(WOLF, 7)
	contents.on_container({"action": "look", "index": 0, "target": "chest", "result": "contents", "items": [{"name": "a gold ring", "count": 1}]})
	check(events[-1].get("index") == 1 and contents.last_event.get("index") == 1, "a reply about the chest names the chest's place under the corpse: %s" % [events[-1]])
	check(contents.looked_into(0).is_empty() and (contents.looked_into(1).get("items", []) as Array).size() == 1, "its contents are the chest's: %s" % [contents.looked])
	contents.on_contents({"serverId": 7, "entered": false, "objects": [opened, torch]})
	check(lines_in(contents) == [WOLF, CHEST, TORCH], "a state sent again takes no corpse away: %s" % [lines_in(contents)])
	check(is_same(contents.objects[0], body) and contents.is_state(1, "open") and not contents.is_state(0, "open"), "the chest is the open one, not the corpse")
	check((contents.looked_into(1).get("items", []) as Array).size() == 1, "and what it holds is still known")
	contents.on_container({"action": "close", "index": 0, "target": null, "result": "ok"})
	check(events[-1].get("index") == 1, "with no word, MMapper's row says which: %s" % [events[-1]])
	contents.on_container({"action": "look", "index": null, "target": "corpse", "result": "contents", "items": [{"name": "a pelt", "count": 1}]})
	check(events[-1].get("index") == 0 and str(contents.looked_into(0).get("items", [{}])[0].get("name")) == "a pelt", "a corpse MMapper has no row for is found by its word: %s" % [contents.looked])

	contents.on_contents({"serverId": 7, "entered": true, "objects": [chest, torch]})
	contents.apply_item_event({"action": "get", "item": "a large torch"})
	contents.apply_item_event({"action": "drop", "item": "a silver ring"})
	contents.on_contents({"serverId": 7, "entered": false, "objects": [opened, torch, room_row(BALL, null, 2)]})
	check(lines_in(contents) == ["a silver ring", CHEST, BALL], "a dropped thing stays, a got one stays away, a new one comes: %s" % [lines_in(contents)])
	check(contents.objects.size() == 3 and int(contents.objects[2]["index"]) == 2, "each at its own place")
	contents.on_contents({"serverId": 7, "entered": false, "objects": [opened, torch, room_row(BALL, null, 2)]})
	check(lines_in(contents) == ["a silver ring", CHEST, BALL], "and the same again changes nothing: %s" % [lines_in(contents)])
	contents.on_container({"action": "look", "index": 1, "target": null, "result": "empty", "items": []})
	check(events[-1].get("index") == null and contents.looked.is_empty(), "a row that is gone has no place: %s" % [events[-1]])

	contents.on_contents({"serverId": 7, "entered": true, "objects": [room_row(WOLF, "corpse", 0)]})
	contents.leave_corpse(WOLF, 7)
	contents.on_container({"action": "look", "index": 0, "target": "corpse", "result": "empty", "items": []})
	check(contents.looked.has(0) and not contents.looked.has(1), "of two of a kind the word names the one that just died: %s" % [contents.looked])
	contents.on_contents({"serverId": 7, "entered": false, "objects": [room_row(WOLF, "corpse", 0, {"empty": true})]})
	check(contents.objects.size() == 2 and contents.is_state(0, "empty") and not contents.is_state(1, "empty"), "and the state that follows is its own: %s" % [contents.objects])
	contents.on_container({"action": "look", "index": -1, "target": "2.corpse", "result": "contents", "items": [{"name": "a pelt", "count": 1}]})
	check(contents.looked.has(1), "the older one is the second: %s" % [contents.looked])

	contents.on_contents({"serverId": 7, "entered": true, "objects": [chest]})
	check(lines_in(contents) == [CHEST] and contents.looked.is_empty(), "a room display replaces everything: %s" % [lines_in(contents)])
	contents.leave_corpse(WOLF, 7)
	contents.on_contents({"serverId": 7, "entered": false, "objects": [torch]})
	check(lines_in(contents) == [TORCH], "so do rows that are not the known ones: %s" % [lines_in(contents)])
	contents.leave_corpse(WOLF, 7)
	contents.on_contents({"serverId": 8, "entered": false, "objects": [torch]})
	check(lines_in(contents) == [TORCH], "and another room's: %s" % [lines_in(contents)])
	contents.free()
	link.free()

func feature_checks() -> void:
	var app := FakeApp.new()
	app.link = detached_link()
	app.add_child(app.link)
	root.add_child(app)
	var contents: Node = RoomContents.new()
	# What the composition root does: the registry's reader listens to the explorer's link.
	contents.listen(app.link)
	app.add_child(contents)
	await process_frame
	app.link.receive(CONTENTS_FRAME)
	check(contents.objects.size() == 2, "a feature listens to the app's link by itself")
	contents.forget()
	check(contents.objects.is_empty(), "and forgets on disconnect")
	app.queue_free()
	await process_frame
