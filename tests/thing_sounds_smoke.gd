# tier: fast
extends "res://tests/test_support.gd"

class Doors extends Node:
	signal swung(direction: String, opened: bool)
	var room: String = ""

	func local_of(_catalogue: MapCatalogue, key: String) -> String:
		return key

var PATH: String = test_path("thing-sounds-smoke.cfg")
var engine: SoundEngine

func run() -> void:
	event_checks()
	shipped_checks()
	played_checks()
	end_test(0)

func event_checks() -> void:
	check(ThingSounds.item_event("get", "an engraved broadsword", "weapon") == "item.move.metal", "a sword picked up is metal moved")
	check(ThingSounds.item_event("wear", "a forest green cloak", "armour") == "item.wear.cloth", "a cloak put on is cloth")
	check(ThingSounds.item_event("wear", "a sturdy chain mail hauberk", "armour") == "item.wear.metal", "a hauberk put on is metal")
	check(ThingSounds.item_event("wield", "an oak staff", "weapon").begins_with("item.wield"), "wielding is its own act")
	check(ThingSounds.item_event("refused", "a sword", "weapon").is_empty() and ThingSounds.item_event("get", "", "misc").is_empty(),
		"a refusal and a nameless thing are silent")
	check(ThingSounds.door_event({}, true) == "door.wood.open", "a door nothing is known of is wood")
	check(ThingSounds.door_event({"leaf": "portcullis", "material": "iron"}, false) == "door.portcullis.close", "the leaf goes before what it is made of")
	check(ThingSounds.door_event({"leaf": "kit", "material": "stone"}, true) == "door.stone.open", "a leaf of stone grinds")
	var north: Vector3 = ThingSounds.at_side(Transform3D.IDENTITY, "north", 2.0, 1.0)
	check(is_equal_approx(north.z, -Grid.SIZE * 0.5) and is_zero_approx(north.x) and north.y > 2.0, "a door sounds from its side: %s" % north)
	check(ThingSounds.at_side(Transform3D.IDENTITY, "up", 0.0, 1.0).y > ThingSounds.at_side(Transform3D.IDENTITY, "down", 0.0, 1.0).y,
		"a hatch above sounds over one below")

func shipped_checks() -> void:
	var sounds: SoundCatalogue = SoundCatalogue.shipped()
	for act: String in ThingSounds.ACTS.values():
		for matter: String in ["metal", "cloth", "light", "coins"]:
			var event: String = SoundCatalogue.PART.join(["item", act, matter])
			check(not sounds.playable(sounds.heard_on(event)).is_empty(), "%s has a sound" % event)
	for stuff: String in ThingSounds.LEAVES.values() + ThingSounds.STUFF.values():
		for way: String in ["open", "close"]:
			var event: String = SoundCatalogue.PART.join(["door", stuff, way])
			check(not sounds.playable(sounds.heard_on(event)).is_empty(), "%s has a sound" % event)
	check(sounds.heard_on(ThingSounds.moment_event(CharMoments.LEVEL, MessagePlaces.GOT)) == "note.level_up", "a level gained sounds")
	check(sounds.heard_on(ThingSounds.moment_event(CharMoments.LEVEL, MessagePlaces.LOST)).is_empty(), "one lost does not")
	check(not sounds.playable(sounds.heard_on(FightSounds.FALL)).is_empty(), "a body falling sounds")

func played_checks() -> void:
	engine = SoundEngine.new(SoundSettings.new(PATH, false), true)
	root.add_child(engine)
	engine.shots = ShotVoices.new(engine)
	engine.add_child(engine.shots)
	engine.shots.set_process(false)
	var contexts := Contexts.new()
	var things := ThingSounds.new(engine.shots, contexts)
	engine.add_child(things)
	things.on_item({"action": "get", "item": "an engraved broadsword"})
	check(playing() == "item.metal", "a sword picked up: %s" % playing())
	things.on_deal({"kind": "sell"})
	check(playing() == "note.coins", "a sale counts coins: %s" % playing())
	things.on_deal({"kind": "value"})
	check(playing().is_empty(), "a price asked is silent")
	things.on_moment(CharMoments.DEATH, MessagePlaces.GOT, "", 0.0)
	check(playing() == "fight.death_you", "your death: %s" % playing())
	var doors := Doors.new()
	things.bind_doors(doors)
	doors.swung.emit("north", true)
	check(playing() == "door.wood.open", "a door opening: %s" % playing())
	engine.settings.set_value(SoundSettings.DOORS_ON, false, false)
	doors.swung.emit("north", false)
	check(playing().is_empty(), "the Doors switch silences doors")
	engine.settings.set_value(SoundSettings.ITEMS_ON, false, false)
	things.on_item({"action": "drop", "item": "a cloak"})
	check(playing().is_empty(), "the Items switch silences items")
	doors.free()
	engine.queue_free()

func playing() -> String:
	var found: String = ""
	for voice: ShotVoices.Voice in engine.shots.voices():
		if voice.shot != null:
			found = voice.shot.id
	engine.shots.stop_all()
	engine.shots.clock += 5.0
	return found
