# tier: fast
extends "res://tests/test_support.gd"

# Checks the client's reading of MMapper.Xml.Element: routing by category, and the
# accessors the ground pile and the figures' comings and goings read.

func _initialize() -> void:
	call_deferred("run")

var failed: bool = false

## A failed check is reported and the test runs on to its end, which gives the verdict (as creatures_smoke): ending
## it here left awaited checks running on in the shared runner after the verdict, on nodes the runner had freed.
func run() -> void:
	routing_checks()
	accessor_checks()
	print("xml stream smoke OK")
	end_test(1 if failed else 0)

func routing_checks() -> void:
	var link := MumeLink.new()
	var stream := XmlStream.new()
	stream.listen(link)

	var combat: Array = []
	var entities: Array = []
	var speech: Array = []
	var all: Array = []
	stream.combat_event.connect(func(element: Dictionary) -> void: combat.append(element))
	stream.entity_seen.connect(func(element: Dictionary) -> void: entities.append(element))
	stream.speech_heard.connect(func(element: Dictionary) -> void: speech.append(element))
	stream.element_received.connect(func(element: Dictionary) -> void: all.append(element))

	link.receive('MMapper.Xml.Element {"tag":"hit","category":"combat",' +
		'"text":"A dirty uruk barely slashes your body and tickles it.",' +
		'"children":[{"tag":"character","category":"entity","text":"A dirty uruk"}]}')
	check(combat.size() == 1, "a blow reaches the combat handler")
	check(entities.is_empty(), "a participant nested in a blow is not announced separately")
	check(all.size() == 1, "and reaches the catch-all once")

	link.receive('MMapper.Xml.Element {"tag":"object","category":"entity",' +
		'"text":"a rusty sword"}')
	check(entities.size() == 1, "an object lying in the room reaches the entity handler")

	link.receive('MMapper.Xml.Element {"tag":"tell","category":"communication",' +
		'"text":"Gandalf tells you \'Fly, you fools!\'"}')
	check(speech.size() == 1, "speech is routed by category, not by tag")

	# Magic has a signal of its own, which the map explorer's stub listens to.
	var magic: Array = []
	stream.magic_seen.connect(func(element: Dictionary) -> void: magic.append(element))
	link.receive('MMapper.Xml.Element {"tag":"magic","category":"magic","text":"You feel protected."}')
	check(magic.size() == 1 and int(stream.seen.get("magic", 0)) == 1, "a spell's markup reaches its own signal and is counted")

	# The room is already described by MMapper.Map.Position, which is better evidence than
	# re-reading the markup, so it has no handler of its own.
	link.receive('MMapper.Xml.Element {"tag":"name","category":"room","text":"Bag End"}')
	check(all.size() == 5, "a room element still reaches the catch-all")
	check(combat.size() == 1 and entities.size() == 1 and speech.size() == 1,
		"but no categorised handler")

	# MUME's documentation says outright that more tags are coming; one this build has never
	# heard of must not be dropped or throw.
	link.receive('MMapper.Xml.Element {"tag":"somethingnew","category":"unknown","text":"x"}')
	check(all.size() == 6, "an unrecognised tag still arrives")
	check(int(stream.seen.get("unknown", 0)) == 1, "and is counted so it can be noticed")
	check(int(stream.seen.get("combat", 0)) == 1, "the per-category counters add up")

	link.receive('MMapper.Terminal.Output {"text":"hello\\n","source":"mud"}')
	check(all.size() == 6, "other packages are left alone")

	stream.free()
	link.free()

func accessor_checks() -> void:
	var blow: Dictionary = {
		"tag": "hit",
		"category": "combat",
		"text": "A dirty uruk barely slashes your body and tickles it.",
		"attributes": {"dir": "north"},
		"children": [
			{"tag": "character", "category": "entity", "text": "A dirty uruk"},
			{"tag": "damage", "category": "combat", "text": "tickles it",
				"children": [{"tag": "player", "category": "entity", "text": "you"}]},
		],
	}

	check(XmlStream.tag(blow) == "hit", "the tag is MUME's own spelling")
	check(XmlStream.category(blow) == "combat", "the category classifies it")
	check(XmlStream.text(blow).begins_with("A dirty uruk"), "the text includes the children")
	check(XmlStream.attribute(blow, "dir") == "north", "attributes are readable")
	check(XmlStream.attribute(blow, "absent", "fallback") == "fallback", "and have a fallback")
	check(XmlStream.children(blow).size() == 2, "children are the elements one level down")
	check(not XmlStream.is_truncated(blow), "a complete element says so by omission")

	# Nested, so the search has to descend rather than only look at the top level.
	check(XmlStream.tag(XmlStream.find_tag(blow, "player")) == "player", "a nested tag is found")
	check(XmlStream.find_tag(blow, "familiar").is_empty(), "and a missing one is empty")

	# Everyone named in the element, in order: what RoomOccupants reads out of an arrival, and
	# for a blow the attacker and the target.
	var named: Array[Dictionary] = XmlStream.participants(blow)
	check(named.size() == 2, "both participants are collected")
	check(XmlStream.text(named[0]) == "A dirty uruk", "the attacker comes first")
	check(XmlStream.text(named[1]) == "you", "and a participant nested deeper is still found")

	check(XmlStream.participants({"tag": "miss", "text": "You miss."}).is_empty(),
		"an element with no children names nobody")
	check(XmlStream.is_truncated({"tag": "description", "truncated": true}),
		"a cut-short element is flagged")
