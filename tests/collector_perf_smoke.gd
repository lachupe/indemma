# tier: nightly
extends "res://tests/test_support.gd"

# Times the collector's rebuild (src/runtime/features/collector.gd) while it stands in a room it has
# collected, with 40 and then 60 carried items, and checks that the word index gives the targets and
# answers the plain walk over the carried items gives: the same queue in the same order, and the
# same resolve_item and resolve_object answers for every word the items and objects have. Also
# checks the result against a digest recorded from the collector before the index. At 60 items
# every word of the items still wanted is one some other thing answers to too, so nothing is
# asked, and every rebuild pays for all of them again.
#
#   ./run.sh --headless --script tests/collector_perf_smoke.gd
#
# Synthetic: no map, no MMapper, no MUME. The times are printed, not asserted, since a loaded
# machine can take several times as long.

## The collector as it was before the index: every question about a word walks the carried items
## and the room's objects again, asking the classifier each time.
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
## What the collector before the index gave for 40 and 60 items: the md5 of dump()'s text, the targets' ANNOTATIONS
## left out.
const RECORDED: Dictionary = {40: "815b3ec7c110997a008ffffdcdaa9ba4", 60: "79b67da80e2c01e56292b5d541725fb5"}
## What a target carries besides what is asked, for those who show or follow it: the Room.Chars id (`occupant`,
## d9cef50e) and its name for the Log's line (`label`, FIX.213 1b049f283). Each, when added, changed the digest
## without changing a look (re-recorded 2026-10-04 for `occupant`): queue_text() leaves them out, so the digest is
## the one recorded before the index again.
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

## The room's creatures, exits and objects asked: only the carried items are left to rebuild.
func collect_room(collector: Collector) -> void:
	collector.rebuild()
	for target: Dictionary in collector.queue:
		if str(target["kind"]) != "item":
			collector._tried[Collector.target_id(target)] = true
	collector.rebuild()

## What the collector does with these items and objects, as text: the queue before the room was
## collected and after, and what each word of the items and objects resolves to.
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
	var digest: String = (first + "\n==\n" + second + "\n==\n" + answers).md5_text()
	if not str(RECORDED[count]).is_empty():
		check(digest == RECORDED[count], "%d items: the same as recorded before the index (%s, recorded %s)" % [count, digest, RECORDED[count]])
	var indexed_ms: float = time_rebuilds(collector)
	var plain_ms: float = time_rebuilds(plain)
	print("collector rebuild, %d carried items, %d objects, room collected, %d targets: %.2f ms indexed, %.2f ms plain walk (median of %d); digest %s" % [
		count, collector.objects.size(), collector.queue.size(), indexed_ms, plain_ms, REPEATS, digest])
	for group: Array in [made, plain_made]:
		for node: Object in group:
			node.free()

## The median time of a rebuild, in milliseconds.
func time_rebuilds(collector: Collector) -> float:
	var times: Array[float] = []
	for i: int in REPEATS:
		collector._stale = true
		var start: int = Time.get_ticks_usec()
		collector.rebuild()
		times.append((Time.get_ticks_usec() - start) / 1000.0)
	times.sort()
	return times[times.size() / 2]
