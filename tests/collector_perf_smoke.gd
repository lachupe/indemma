# tier: nightly idle
extends "res://tests/test_support.gd"


class PlainCollector extends Collector:
	func carried_keys(word: String) -> Dictionary[String, Dictionary]:
		var keys: Dictionary[String, Dictionary] = {}
		for item: Dictionary in carried:
			if classifier.answers(str(item["name"]), word):
				keys[ItemDatabase.item_key(str(item["name"]))] = item
		return keys

	func room_answers(word: String) -> bool:
		if not objects_seen:
			return false
		for object: Dictionary in objects:
			if object_answers(object, word):
				return true
		return false

	func object_answers(object: Dictionary, word: String) -> bool:
		var keyword: Variant = object.get("keyword")
		if keyword is String and (keyword as String).to_lower() == word:
			return true
		var subject: String = Collector.subject_of(Collector.object_text(object))
		return word in CreatureCatalogue.split_words(subject) or word in CreatureCatalogue.split_words(subject.replace("-", " "))

class FakeLink extends RefCounted:
	signal package_received(package: String, payload: Variant)
	func is_open() -> bool: return true
	func is_driving() -> bool: return true

class FakeApp extends Node:
	var link := FakeLink.new()
	var remote_echo: bool = true
	var vitals: CharVitals = null
	func send_to_mume(_text: String) -> bool:
		return true

const ADJECTIVES: PackedStringArray = ["small", "iron", "steel", "leather", "black", "old", "wooden", "silver", "long",
	"azure", "heavy", "rusty", "elven", "dwarven"]
const NOUNS: PackedStringArray = ["dagger", "sword", "flask of orkish draught", "pair of padded boots", "scroll", "cloak",
	"shield", "helmet", "ring", "torch", "bag", "coil of rope", "loaf of bread", "waterskin", "lantern", "pick-axe", "long bow"]
const LINES: PackedStringArray = ["A wooden chest stands in the corner.", "The corpse of a giant rat is lying here.",
	"A small fountain gurgles here.", "[ 3] Some (glowing) iron rings lie here.", "A long sword lies here, forgotten.",
	"There are two small stones here.", "A black cloak hangs on a peg.", "An old lantern rests on the floor."]
const ANNOTATIONS: PackedStringArray = ["occupant", "label"]
const REPEATS: int = 20

var failed: bool = false
var files: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for count: int in [40, 60]:
		measure(count)
	for file: String in files:
		for leftover: String in [file, file + ".tmp"]:
			if FileAccess.file_exists(leftover):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(leftover))
	print("PASS: the collector's word index gives the plain walk's targets and answers" if not failed else "FAIL: collector_perf")
	end_test(1 if failed else 0)

func items_of(count: int) -> Array:
	var listed: Array = []
	for i: int in count:
		var item_name: String = "%s %s %s" % ["an" if ADJECTIVES[i % ADJECTIVES.size()][0] in "aeiou" else "a",
			ADJECTIVES[i % ADJECTIVES.size()], NOUNS[(i * 7 + i / ADJECTIVES.size()) % NOUNS.size()]]
		listed.append({"name": item_name, "count": 1 + int(i % 9 == 0)})
	return listed

func make(plain: bool, count: int) -> Array:
	var chars := RoomChars.new()
	var db := MobDatabase.new()
	db.persist = false
	db.path = scratch("mobs-%d-%s" % [count, plain])
	db.listen(chars)
	var app := FakeApp.new()
	var collector: Collector = PlainCollector.new(SessionReaders.new().classifier()) if plain else Collector.new()
	collector.set_kinds({"items": true, "mobs": true, "objects": true})
	collector.exits.persist = false
	collector.items.persist = false
	collector.exits.path = scratch("exits-%d-%s" % [count, plain])
	collector.items.path = scratch("items-%d-%s" % [count, plain])
	collector.listen(chars, db, app.link)
	chars.apply_set([{"id": 1, "name": "a giant rat", "type": "npc"}, {"id": 2, "name": "an orc guard", "type": "npc"}])
	collector.on_package("Room.Info", {"id": 100, "exits": {"n": {"id": 101}, "e": {"id": 102, "name": "door"}}})
	var objects: Array = []
	for i: int in LINES.size():
		objects.append({"index": i, "line": LINES[i], "name": null, "count": 3 if LINES[i].begins_with("[") else 1,
			"keyword": "chest" if i == 0 else null})
	collector.on_package("MMapper.Room.Contents", {"serverId": 100, "objects": objects})
	var listed: Array = items_of(count)
	var worn: Array = []
	for i: int in 6:
		worn.append({"name": listed[i]["name"], "count": 1, "slot": ["head", "body", "legs", "feet", "hands", "about"][i]})
	collector.on_package("MMapper.Char.Equipment", {"items": worn})
	collector.on_package("MMapper.Char.Inventory", {"items": listed.slice(6)})
	return [collector, app, db, chars]

func scratch(stem: String) -> String:
	var file: String = "user://collector-perf-%s-%d.json" % [stem, OS.get_process_id()]
	files.append(file)
	return file

func collect_room(collector: Collector) -> void:
	collector.rebuild()
	for target: Dictionary in collector.queue:
		if str(target["kind"]) != "item":
			collector._tried[Collector.target_id(target)] = true
	collector.rebuild()

func dump(collector: Collector) -> String:
	var lines: PackedStringArray = []
	var words: Dictionary[String, bool] = {}
	for item: Dictionary in collector.carried:
		for word: String in collector.item_words(item):
			words[word] = true
		for word: String in CreatureCatalogue.split_words(str(item["name"])):
			words[word] = true
	for object: Dictionary in collector.objects:
		for word: String in collector.object_words(object):
			words[word] = true
		for word: String in CreatureCatalogue.split_words(Collector.subject_of(str(object["line"]))):
			words[word] = true
	var sorted: Array = words.keys()
	sorted.sort()
	for word: String in sorted:
		for index: int in [1, 2, 3]:
			var command: String = "examine " + ItemClassifier.target(word, index)
			lines.append("%s -> item %s / object %s" % [command, str(collector.resolve_item(command)), str(collector.resolve_object(command))])
	return "\n".join(lines)

func queue_text(collector: Collector) -> String:
	var lines: PackedStringArray = []
	for target: Dictionary in collector.queue:
		var asked: Dictionary = target.duplicate()
		for field: String in ANNOTATIONS:
			asked.erase(field)
		lines.append(str(asked))
	return "\n".join(lines)

func measure(count: int) -> void:
	var made: Array = make(false, count)
	var collector: Collector = made[0]
	var plain_made: Array = make(true, count)
	var plain: Collector = plain_made[0]
	collector.rebuild()
	plain.rebuild()
	var first: String = queue_text(collector)
	check(first == queue_text(plain), "%d items, the room not yet collected: the index gives the plain walk's queue\n%s\n--\n%s" % [
		count, first, queue_text(plain)])
	collect_room(collector)
	collect_room(plain)
	var second: String = queue_text(collector)
	check(second == queue_text(plain), "%d items, the room collected: the index gives the plain walk's queue\n%s\n--\n%s" % [
		count, second, queue_text(plain)])
	for target: Dictionary in collector.queue:
		check(str(target["kind"]) == "item", "%d items: only the carried items are left: %s" % [count, second])
	var answers: String = dump(collector)
	check(answers == dump(plain), "%d items: resolve_item and resolve_object answer as the plain walk does" % count)
	var indexed_ms: float = time_rebuilds(collector)
	var plain_ms: float = time_rebuilds(plain)
	print("collector rebuild, %d carried items, %d objects, room collected, %d targets: %.2f ms indexed, %.2f ms plain walk (median of %d)" % [
		count, collector.objects.size(), collector.queue.size(), indexed_ms, plain_ms, REPEATS])
	for group: Array in [made, plain_made]:
		for node: Object in group:
			node.free()

func time_rebuilds(collector: Collector) -> float:
	var times: Array[float] = []
	for i: int in REPEATS:
		collector._stale = true
		var start: int = Time.get_ticks_usec()
		collector.rebuild()
		times.append((Time.get_ticks_usec() - start) / 1000.0)
	times.sort()
	return times[times.size() / 2]
