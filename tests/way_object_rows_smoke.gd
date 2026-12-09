# tier: map
extends "res://tests/test_support.gd"

# WayObject (FIX.794 step 2) on the bake's real "sides" rows (data/world/ways.json.gz, WayRecords.sides()). The user (2026-12-02): "The cover
# of the secret should go away as soon as its discovered." On a sample of the secret ways the map has: unknown and shut, each secret face
# shows its cover; once found from either room, no cover is left on either face, and the window holds the leaf (the hinge face of a
# closed door with a leaf) or nothing. A rule any correct map satisfies; no room list, no count.
#
#   ./run.sh --headless --script tests/way_object_rows_smoke.gd

## How many secret ways are looked at, spread over the rows.
const SAMPLE: int = 200

class FakeDoors extends Node:
	signal changed
	func key_of(_catalogue: MapCatalogue, id: String) -> String:
		return id
	func is_open(_key: String, _direction: String) -> bool:
		return false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var records: WayRecords = WayRecords.read(BakeFolder.folder().path_join(BakeFolder.WAYS))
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
	for key: String in records.side_rows:
		var row: Dictionary = records.side_rows[key]
		if str(row.get("drawer", "")) != WayObject.DRAWER or not WayRecords.shuts(row) or str(TypedRead.dict(row, "leaf").get("kind", "none")) in ["none", ""]:
			continue
		var seated: Array[String] = WayObject.seats(row)
		for f: String in (row.get("faces", {}) as Dictionary):
			var frame: String = str(row["faces"][f].get("frame", ""))
			if not seated.any(func(s: String) -> bool: return str(row["faces"][s].get("frame", "")) == frame):
				unseen.append("%s %s" % [key, f])
	check(unseen.is_empty(), "every frame a door is drawn in shows its leaf: %d faces see none, e.g. %s" % [unseen.size(), unseen.slice(0, 5)])
	var step: int = maxi(1, floori(float(secrets.size()) / SAMPLE))
	var holder := Node3D.new()
	root.add_child(holder)
	var doors := FakeDoors.new()
	holder.add_child(doors)
	var looked: int = 0
	for i: int in range(0, secrets.size(), step):
		var key: String = secrets[i]
		var row: Dictionary = records.side_rows[key]
		var catalogue := MapCatalogue.new()
		DiscoveryPolicy.of(catalogue).configure(catalogue, {}, true)
		var ways: Array[WayObject] = []
		for f: String in (row["faces"] as Dictionary):
			var way: WayObject = WayObject.make(row, f)
			check(way != null, "%s %s: a WayObject" % [key, f])
			if way == null:
				continue
			holder.add_child(way)
			way.follow(catalogue, doors, DiscoveryPolicy.of(catalogue))
			ways.append(way)
			var shut: bool = "closed" in (row.get("states", []) as Array)
			if bool(row["faces"][f]["secret"]) and shut:
				check(way.shown == WayObject.COVER and way.find_child(WayObject.COVER_NODE, true, false) != null,
						"%s %s: unknown and shut, the cover stands (%s)" % [key, f, way.shown])
		# Found from one room (the last face's): at once, on both faces, no cover.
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
	end_test(0)
