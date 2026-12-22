# tier: map
# world: readonly
extends "res://tests/test_support.gd"


## How many secret ways are looked at, spread over the rows.
const SAMPLE: int = 200

class FakeDoors extends Node:
	func key_of(_catalogue: MapCatalogue, id: String) -> String:
		return id
	func is_open(_key: String, _direction: String) -> bool:
		return false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var opened: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not opened.error.is_empty():
		end_test(1)
		return
	var catalogue: MapCatalogue = opened.catalogue
	var records: WayRecords = WayRecords.of(catalogue)
	if records.side_rows.is_empty():
		skip("data/world/ways.json.gz has no \"sides\" rows (a bake before FIX.794)")
		return
	var secrets: Array[String] = []
	for key: String in records.side_rows:
		var row: Dictionary = records.side_rows[key]
		if str(row.get("drawer", "")) != WayObject.DRAWER:
			continue
		for f: String in (row.get("faces", {}) as Dictionary):
			if bool(row["faces"][f].get("secret", false)):
				secrets.append(key)
				break
	check(not secrets.is_empty(), "the map has secret ways drawn by WayObject")
	var unseen: Array[String] = []
	var portal_unseen: Array[String] = []
	for key: String in records.side_rows:
		var row: Dictionary = records.side_rows[key]
		if not WayRecords.shuts(row) or str(TypedRead.dict(row, "leaf").get("kind", "none")) in ["none", ""]:
			continue
		var drawer: String = str(row.get("drawer", ""))
		if drawer == WayObject.DRAWER:
			var seated: Array[String] = WayObject.seats(row)
			for f: String in (row.get("faces", {}) as Dictionary):
				var frame: String = str(row["faces"][f].get("frame", ""))
				if WayObject.leafless(row, f):
					continue
				if not seated.any(func(s: String) -> bool: return str(row["faces"][s].get("frame", "")) == frame):
					unseen.append("%s %s" % [key, f])
		else:
			var space: String = WayObject.model_space(row)
			var faces: Dictionary = row.get("faces", {}) as Dictionary
			if not space.is_empty():
				for f: String in faces:
					var frame: String = str(faces[f].get("frame", ""))
					var cross: bool = faces.keys().any(func(o: String) -> bool: return o != f and str(faces[o].get("frame", "")) != frame)
					if cross and frame == space:
						if not WayObject.leafless(row, f) and (not WayObject.hangs_leaf(row, f) or WayObject.make(row, f) == null):
							portal_unseen.append("%s %s" % [key, f])
	check(unseen.is_empty(), "every frame a door is drawn in shows its leaf: %d faces see none, e.g. %s" % [unseen.size(), unseen.slice(0, 5)])
	check(portal_unseen.is_empty(), "every cross-frame portal door shows its leaf inside: %d faces see none, e.g. %s" % [portal_unseen.size(), portal_unseen.slice(0, 5)])
	var guardroom: Dictionary = records.side_rows.get("103154:east|103155:west", {})
	if not guardroom.is_empty():
		check(WayObject.make(guardroom, "a") == null, "103154:east outside portal model gets no WayObject")
		var guardroom_way: WayObject = WayObject.make(guardroom, "b")
		check(guardroom_way != null and WayObject.hangs_leaf(guardroom, "b"), "103155:west inside the Guardroom hangs its door leaf")
		if guardroom_way != null:
			guardroom_way.free()
	var step: int = maxi(1, floori(float(secrets.size()) / SAMPLE))
	var holder := Node3D.new()
	root.add_child(holder)
	var doors := FakeDoors.new()
	holder.add_child(doors)
	var looked: int = 0
	for i: int in range(0, secrets.size(), step):
		var key: String = secrets[i]
		var row: Dictionary = records.side_rows[key]
		DiscoveryPolicy.of(catalogue).configure(catalogue, {}, true)
		var ways: Array[WayObject] = []
		for f: String in (row["faces"] as Dictionary):
			if bool(row["faces"][f].get("falls", false)):
				check(WayObject.make(row, f) == null, "%s %s: no WayObject behind a waterfall" % [key, f])
				continue
			var way: WayObject = WayObject.make(row, f)
			check(way != null, "%s %s: a WayObject" % [key, f])
			if way == null:
				continue
			holder.add_child(way)
			way.follow(catalogue, doors, DiscoveryPolicy.of(catalogue))
			ways.append(way)
			var shut: bool = "closed" in (row.get("states", []) as Array)
			if bool(row["faces"][f]["secret"]) and shut and row["faces"][f].get("cover") is Dictionary:
				check(way.shown == WayObject.COVER and way.find_child(WayObject.COVER_NODE, true, false) != null,
						"%s %s: unknown and shut, the cover stands (%s)" % [key, f, way.shown])
			elif bool(row["faces"][f]["secret"]) and shut:
				check(way.shown != WayObject.COVER and way.find_child(WayObject.COVER_NODE, true, false) == null,
						"%s %s: a secret door its room's words describe has no cover (%s)" % [key, f, way.shown])
		var finder: Dictionary = row["faces"][(row["faces"] as Dictionary).keys().back()]
		DiscoveryPolicy.of(catalogue).learn(str(finder["room"]), str(finder["dir"]))
		for way: WayObject in ways:
			var said: String = "%s %s found" % [key, way.face]
			check(way.shown != WayObject.COVER and way.find_child(WayObject.COVER_NODE, true, false) == null, "%s: no cover left" % said)
			var leaf: String = str((row.get("leaf", {}) as Dictionary).get("kind", "none")) if row.get("leaf") is Dictionary else "none"
			var leafed: bool = "closed" in (row.get("states", []) as Array) and not leaf in ["none", ""] and WayObject.seats(row).has(way.face)
			check(way.shown == (WayObject.LEAF if leafed else WayObject.NOTHING), "%s: %s (%s)" % [said, "the leaf" if leafed else "nothing", way.shown])
			way.queue_free()
		looked += 1
	print("way_object_rows_smoke: %d secret ways looked at of %d" % [looked, secrets.size()])
	holder.queue_free()
	DiscoveryPolicy.of(catalogue).configure(catalogue, {}, false)
	end_test(0)
