# tier: fast
extends "res://tests/test_support.gd"

signal swung(direction: String, opened: bool)
signal lock_turned(direction: String)
signal thundered(far: bool)
signal observed(event: Dictionary)

const DoorStateScript = preload("res://src/runtime/features/door_state.gd")

var PATH: String = test_path("thing-sounds-smoke.cfg")
var engine: SoundEngine

func run() -> void:
	event_checks()
	shipped_checks()
	played_checks()
	end_test(0)

func event_checks() -> void:
	check(ThingSounds.item_event("get", "an engraved broadsword", "weapon") == "item.take.metal", "a sword picked up is metal taken")
	check(ThingSounds.item_event("drop", "an engraved broadsword", "weapon") == "item.drop.metal", "dropping it is another act")
	check(ThingSounds.item_event("remove", "an engraved broadsword", "weapon") == "item.sheathe", "a weapon no longer used is sheathed")
	check(ThingSounds.item_event("remove", "a forest green cloak", "armour") == "item.wear.cloth", "a cloak taken off is not")
	check(ThingSounds.item_event("wear", "a forest green cloak", "armour") == "item.wear.cloth", "a cloak put on is cloth")
	check(ThingSounds.item_event("wear", "a sturdy chain mail hauberk", "armour") == "item.wear.metal", "a hauberk put on is metal")
	check(ThingSounds.item_event("wield", "an oak staff", "weapon").begins_with("item.wield"), "wielding is its own act")
	check(ThingSounds.item_event("refused", "a sword", "weapon").is_empty() and ThingSounds.item_event("get", "", "misc").is_empty(),
		"a refusal and a nameless thing are silent")
	check(ThingSounds.door_event({}, true) == "door.wood.open", "a door nothing is known of is wood")
	check(ThingSounds.door_event({"leaf": "portcullis", "material": "iron"}, false) == "door.portcullis.close", "the leaf goes before what it is made of")
	check(ThingSounds.door_event({"leaf": "kit", "material": "stone"}, true) == "door.stone.open", "a leaf of stone grinds")
	check(DoorStateScript.turned_lock("closed", "locked", "Stolb") and DoorStateScript.turned_lock("open", "locked", "other side")
		and DoorStateScript.turned_lock("locked", "closed", ""), "a lock turns both ways when somebody said who turned it")
	check(not DoorStateScript.turned_lock("closed", "locked", "") and not DoorStateScript.turned_lock("open", "locked", ""),
		"a door found locked, with no one named, turns no lock")
	check(not DoorStateScript.turned_lock("", "locked", "Stolb") and not DoorStateScript.turned_lock("locked", "locked", "Stolb")
		and not DoorStateScript.turned_lock("locked", "broken", "Stolb"), "a door first seen locked, one told again and one broken turn no lock")
	var north: Vector3 = PointSounds.at_side(Transform3D.IDENTITY, "north", 2.0, 1.0)
	check(is_equal_approx(north.z, -Grid.SIZE * 0.5) and is_zero_approx(north.x) and north.y > 2.0, "a door sounds from its side: %s" % north)
	check(PointSounds.at_side(Transform3D.IDENTITY, "up", 0.0, 1.0).y > PointSounds.at_side(Transform3D.IDENTITY, "down", 0.0, 1.0).y,
		"a hatch above sounds over one below")

func shipped_checks() -> void:
	var sounds: SoundCatalogue = SoundCatalogue.shipped()
	for act: String in ThingSounds.ACTS.values():
		for matter: String in ["metal", "cloth", "light", "coins"]:
			var event: String = SoundCatalogue.PART.join(["item", act, matter])
			check(not sounds.playable(sounds.heard_on(event)).is_empty(), "%s has a sound" % event)
	for stuff: String in ThingSounds.LEAVES.values() + ThingSounds.STUFF.values():
		for way: String in ["open", "close"]:
			var id: String = sounds.heard_on(SoundCatalogue.PART.join(["door", stuff, way]))
			check(id.is_empty() or id.begins_with("door." + stuff), "a door of %s never sounds as another: %s" % [stuff, id])
	for swing: Array in [["gate", true, "door.gate.open"], ["gate", false, "door.gate.close"], ["portcullis", true, "door.portcullis"],
			["portcullis", false, "door.portcullis"]]:
		var door: Dictionary = {"leaf": "portcullis"} if swing[0] == "portcullis" else {"leaf": "kit", "material": "iron"}
		var heard: String = sounds.heard_on(ThingSounds.door_event(door, swing[1]))
		check(heard == swing[2] and not sounds.playable(heard).is_empty(), "a %s, opening %s, is %s: '%s'" % [swing[0], swing[1], swing[2], heard])
	for event: String in [ThingSounds.LOCK, ThingSounds.THUNDER, "moment.level.got"]:
		check(not sounds.playable(sounds.heard_on(event)).is_empty(), "%s has a sound" % event)
	check(not sounds.playable(sounds.heard_on(FightSounds.FALL)).is_empty(), "a body falling sounds")

func played_checks() -> void:
	engine = SoundEngine.new(SoundSettings.new(PATH, false), true)
	root.add_child(engine)
	engine.shots = ShotVoices.new(engine)
	engine.add_child(engine.shots)
	engine.shots.set_process(false)
	var contexts := Contexts.new()
	contexts.map.bind_ports(func() -> MapCatalogue: return null, func() -> MapOverlay: return null, func() -> MapWindow: return null)
	var things := ThingSounds.new(engine.shots, contexts)
	engine.add_child(things)
	things.on_item({"action": "get", "item": "an engraved broadsword"})
	check(playing() == "item.metal", "a sword picked up")
	things.on_deal({"kind": "sell"})
	check(playing() == "note.coins", "a sale counts coins")
	things.on_deal({"kind": "value"})
	check(playing().is_empty(), "a price asked is silent")
	things.bind_commands(observed)
	observed.emit({"action": "eat", "status": "observed"})
	check(playing() == "note.eat", "food eaten")
	observed.emit({"action": "drink", "status": "observed"})
	check(playing() == "note.drink", "a drink drunk")
	for status: String in ["pending", "refused", "partial", "ambiguous", "unknown"]:
		observed.emit({"action": "eat", "status": status})
		check(playing().is_empty(), "an eating that is %s is silent" % status)
	observed.emit({"action": "taste", "status": "observed"})
	check(playing().is_empty(), "another action is silent")
	things.bind_sky(thundered)
	thundered.emit(false)
	check(playing() == "weather.thunder", "a flash in the sky thunders")
	things.bind_doors(swung, lock_turned, func() -> String: return "")
	swung.emit("north", true)
	check(playing() == "door.wood.open", "a door opening")
	lock_turned.emit("north")
	check(playing() == "door.lock", "a lock turned")
	engine.settings.set_value(SoundSettings.DOORS_ON, false, false)
	swung.emit("north", false)
	lock_turned.emit("north")
	check(playing().is_empty(), "the Doors switch silences doors")
	engine.settings.set_value(SoundSettings.ITEMS_ON, false, false)
	things.on_item({"action": "drop", "item": "a cloak"})
	check(playing().is_empty(), "the Items switch silences items")
	observed.emit({"action": "drink", "status": "observed"})
	check(playing().is_empty(), "the Items switch silences drinking")
	engine.queue_free()

func playing() -> String:
	var found: String = ""
	for voice: ShotVoices.Voice in engine.shots.voices():
		if voice.shot != null:
			found = voice.shot.id
	engine.shots.stop_all()
	engine.shots.clock += 5.0
	return found
