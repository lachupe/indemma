# tier: fast
extends "res://tests/test_support.gd"

class RoomWarmer:
	extends KitWarmer

	var files := PackedStringArray()

	func room_files(_id: String) -> PackedStringArray:
		return files

class OrderReader:
	extends KitLoad.Reader

	var asked: Array[String] = []
	var done: bool = false

	func ask(resolved: String) -> bool:
		asked.append(resolved)
		return true

	func status(_resolved: String) -> ResourceLoader.ThreadLoadStatus:
		return ResourceLoader.THREAD_LOAD_LOADED if done else ResourceLoader.THREAD_LOAD_IN_PROGRESS

	func take(resolved: String) -> Resource:
		return ResourceLoader.load(resolved)

func run() -> void:
	var paths: Array[String] = kit_paths()
	if paths.size() < KitWarmer.IN_FLIGHT_MOST + 4:
		skip("too few NatureKit files installed")
		end_test(0)
		return
	var reader := OrderReader.new()
	var was: KitLoad.Reader = KitLoad.reader
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	queued_across_scans(paths, reader)
	KitLoad.settle(false)
	reader.done = false
	reader.asked.clear()
	rooms_before_the_kit(paths, reader)
	reader.done = true
	KitLoad.settle(false)
	reader.done = false
	reader.asked.clear()
	houses_before_rooms(paths, reader)
	reader.done = true
	KitLoad.settle(false)
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was
	end_test(0)

func kit_paths() -> Array[String]:
	var found: Array[String] = []
	for piece: String in NatureKit.PIECES:
		var path: String = NatureKit.path_of(piece)
		if not path.is_empty() and ResourceLoader.exists(path) and not path in found and not NatureMeshes.cached(piece):
			found.append(path)
	return found

func rooms_before_the_kit(paths: Array[String], reader: OrderReader) -> void:
	var warmer := KitWarmer.new()
	warmer.enabled = true
	var room_file: String = paths[paths.size() - 1]
	var swept: Array[String] = paths.slice(0, KitWarmer.IN_FLIGHT_MOST + 1)
	for path: String in swept:
		warmer.want(path)
	warmer.want(room_file, true)
	warmer.want(swept[KitWarmer.IN_FLIGHT_MOST], true)
	warmer.poll()
	var asked: Array[String] = []
	for resolved: String in reader.asked:
		asked.append(resolved)
	check(asked.size() == KitWarmer.IN_FLIGHT_MOST, "the warmer keeps at most %d reads in flight (%d)" % [KitWarmer.IN_FLIGHT_MOST, asked.size()])
	check(asked.size() >= 2 and asked[0] == ModelTextures.resolve(room_file) and asked[1] == ModelTextures.resolve(swept[KitWarmer.IN_FLIGHT_MOST]),
		"a room's files are read before the whole kit's sweep, a swept file a room wants moved up with them (%s)" % str(asked.slice(0, 2)))
	check(str(asked.slice(2)) == str(swept.slice(0, KitWarmer.IN_FLIGHT_MOST - 2).map(func(path: String) -> String: return ModelTextures.resolve(path))),
		"then the kit's sweep in its order")
	check(warmer.busy() == KitWarmer.IN_FLIGHT_MOST + 2, "what is left waits its turn (%d)" % warmer.busy())

func houses_before_rooms(paths: Array[String], reader: OrderReader) -> void:
	var warmer := RoomWarmer.new()
	warmer.enabled = true
	warmer.follow(MapCatalogue.new(), MapOverlay.new())
	var house_file: String = paths[KitWarmer.IN_FLIGHT_MOST + 1]
	var room_file: String = paths[KitWarmer.IN_FLIGHT_MOST + 2]
	warmer.space_files[&"house"] = PackedStringArray([house_file])
	warmer.want(paths[0])
	warmer.files = PackedStringArray([room_file])
	warmer.want(room_file, true)
	warmer.scan([&"house"], ["here"], -1)
	check(not warmer.space_read(&"house"), "a house whose model is not read yet waits")
	warmer.poll()
	check(reader.asked.size() >= 2 and reader.asked[0] == ModelTextures.resolve(house_file) and reader.asked[1] == ModelTextures.resolve(room_file),
		"a house's model is read before the rooms' files and the kit's sweep (%s)" % str(reader.asked.slice(0, 2)))
	reader.done = true
	KitLoad.poll()
	check(warmer.space_read(&"house"), "once its model is in, the house may be placed")

func queued_across_scans(paths: Array[String], reader: OrderReader) -> void:
	var warmer := RoomWarmer.new()
	warmer.enabled = true
	warmer.follow(MapCatalogue.new(), MapOverlay.new())
	var count: int = KitWarmer.IN_FLIGHT_MOST + 3
	var files := PackedStringArray(paths.slice(0, count))
	warmer.files = files
	warmer.arrive(["here"])
	warmer.scan([], ["here"], -1)
	warmer.scan([&"unseen"], ["here"], Time.get_ticks_usec())
	check(warmer.busy() == count, "a repeated or expired scan preserves outstanding arrival reads")
	reader.done = true
	KitLoad.poll()
	warmer.poll()
	check(reader.asked.size() == count, "the files beyond the first batch start when slots open")
	KitLoad.poll()
	warmer.scan([], ["here"], -1)
	check(warmer.busy() == 0, "a completed request stays out of the queue")
