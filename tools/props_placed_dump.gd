extends SceneTree

# What the game places for each room's props (the New Followups session's room card, "Drawn": follow what is seen, not
# what props.json lists). Every room that has props is built alone, as tools/room_fingerprint.gd builds it
# (build_map_room(), RoomMaterials.dress(), MapProps.build()), and one row is written for each item of the room's list:
# how many of its pieces the game laid, the tallest one's top over the floor, the footprint, the scale applied, the slot,
# and where it stands nowhere (or fewer than asked) why. The placement is the game's own, MapProps.build(); this tool
# reads back what it laid (the "Props" node's holders) and why it left an item out (the room's meta PropFates.META,
# set at each place build() drops an item). No rule is copied here.
#
# Dev output, not shipped data: nothing in the game or the bake reads it, so it is written beside the checkout in
# <storage>/props-placed/props_placed.json.gz (a real gzip), not under data/world. A room's key is its overlay key
# (OverlayKeys.stable_key()); rooms with no props are left out. Built rooms are heavy: the full map takes a long run,
# so --shard=I/N cuts it (each shard its own --out) and --room=ID (repeatable) does the rooms named.
#
#   tools/godot_slot.sh ./run.sh --headless --script tools/props_placed_dump.gd -- --map=$(tools/store_paths.py map) \
#       [--out=PATH] [--room=ID ...] [--shard=I/N]
#
# File: {"schema": 1, "made": {"props": sha256 of data/overlays/props.json.gz, "code": sha256 over the placement's scripts and
# data/props/rules.json}, "room_ids": {key: MMapper id}, "rooms": {key: [{"id", "kind", "row", "asked", "placed", "top_m", "foot_m": [w, d], "scale",
# "slot", "why_not"}]}}. `row` is the evidence the item quotes (props.json's `evidence`). `slot` is the side
# (north|east|south|west), centre, corner, scatter (a copy among a scattered count), or none where nothing stood.
# Schema 2 (ADR 0210, step 3, the freeze of hand lines into exact ones): each row also has "prop" (the item's kind[:look]),
# "authored" and "drawn": one entry a laid copy, {"pieces": the catalogue keys it drew (NatureKit names; "built:<shape>" for
# a built one), "at": [east, north] metres in the room's frame, "up": metres over the room's floor, "bearing": degrees, 0
# north, clockwise, "height": metres from its lowest point to its top, "wall": {"side", "along": 0..1 from the wall's west
# end (north, south) or north end (east, west), "off": metres in from the cell's side line} for a copy on a wall (hung, or of
# a kind placed on a wall), else null}. "off" is from the side line, not the built face: a cave's face is a field and a kit's
# has depth (tools/props_freeze.py turns rows into exact lines).

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const SCHEMA: int = 2
const ROOMS_DIR: String = "res://src/runtime/rooms"
const PLACED_DATA: Array[String] = ["res://data/props/rules.json", "res://data/props/registry.json"]
const SIDE_NAMES: Array[String] = MapPresentation.SIDES   # the order of room.normals

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.require(), HeadlessWorld.layers())
	if loaded.has("error"):
		push_error("The map does not load: %s" % loaded["error"])
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	overlay.seeding = RoomSeeding.seeded_items
	var ids: Array[String] = []
	var named: PackedStringArray = HeadlessWorld.values("room")
	if named.is_empty():
		var every: Array = catalogue.rooms.keys()
		every.sort()
		for id: Variant in every:
			ids.append(str(id))
	else:
		ids.assign(named)
	var shard: PackedStringArray = HeadlessWorld.argument("shard", "0/1").split("/")
	var part: int = int(shard[0])
	var parts: int = maxi(int(shard[1]) if shard.size() > 1 else 1, 1)
	var buildings := MapBuildings.new()
	buildings.configure(catalogue, overlay)
	var rooms: Dictionary = {}
	var room_ids: Dictionary = {}   # key -> the MMapper id it was built from (the first of its look-alikes)
	var began: int = Time.get_ticks_msec()
	for index: int in range(ids.size()):
		if index % parts != part:
			continue
		var id: String = ids[index]
		if not catalogue.drawn(id) or not overlay.room_items(catalogue, id, false).size():
			continue
		var key: String = OverlayKeys.stable_key(catalogue, id)
		if rooms.has(key):
			continue
		var view := MapRoomView.new()
		view.miniature = catalogue.layout.realised(id)
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id, buildings)
		RoomMaterials.dress(view, catalogue, overlay)
		MapProps.build(view, catalogue, overlay)
		var rows: Array[Dictionary] = rows_of(view, overlay.room_items(catalogue, id, false))
		if not rows.is_empty():
			rooms[key] = rows
			room_ids[key] = id
		view.free()
	var table: Dictionary = {"schema": SCHEMA, "made": {"props": FileAccess.get_sha256("res://data/overlays/props.json.gz"), "code": code_hash()}, "room_ids": room_ids, "rooms": rooms}
	var out: String = HeadlessWorld.argument("out", default_out())
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s" % out)
		quit(1)
		return
	file.store_buffer(JSON.stringify(table, "", true).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	file.close()
	print("props_placed_dump: %d rooms in %d ms -> %s" % [rooms.size(), Time.get_ticks_msec() - began, out])
	quit(0)

## Where the file goes: the storage folder beside the checkout.
static func default_out() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../storage/props-placed/props_placed.json.gz").simplify_path()

## A hash of what places props: every script of the rooms folder and the props rules and registry.
static func code_hash() -> String:
	var names: PackedStringArray = []
	for file: String in DirAccess.get_files_at(ROOMS_DIR):
		if file.ends_with(".gd"):
			names.append(ROOMS_DIR.path_join(file))
	names.sort()
	names.append_array(PLACED_DATA)
	var text: String = ""
	for path: String in names:
		text += "%s %s\n" % [path, FileAccess.get_sha256(path)]
	return text.sha256_text()

## One row for each of `items` (the room's list without the seeded accents), from what `view`'s MapProps.build() laid and left out.
static func rows_of(view: MapRoomView, items: Array[Dictionary]) -> Array[Dictionary]:
	var fates: Dictionary = view.get_meta(PropFates.META, {})
	var group: Node = view.get_node_or_null("Props")
	var laid: Dictionary = {}
	if group != null:
		for holder: Node in group.get_children():
			var base: String = str(holder.get_meta("item", "")).split("~")[0]
			if not base.is_empty():
				(laid.get_or_add(base, []) as Array).append(holder)
	var rows: Array[Dictionary] = []
	for item: Dictionary in items:
		if str(item["origin"]) == "seeded":
			continue
		var id: String = str(item["id"])
		var holders: Array = laid.get(id, [])
		var asked: int = maxi(int(item.get("n", 1)), 1)
		var top: float = 0.0
		var foot: Vector2 = Vector2.ZERO
		var scale: float = 0.0
		for holder: Node3D in holders:
			var extent: AABB = holder.get_meta("extent", AABB())
			var size: float = holder.scale.x
			if extent.end.y * size >= top:
				top = extent.end.y * size
				scale = size
			foot = Vector2(maxf(foot.x, extent.size.x * size), maxf(foot.y, extent.size.z * size))
		var why: String = ""
		if holders.size() < asked or holders.is_empty():
			why = str(item.get("capped", ""))
			if why.is_empty():
				why = str(fates.get(id, ""))
			for copy: int in range(1, asked):
				if why.is_empty():
					why = str(fates.get("%s~%d" % [id, copy], ""))
			if why.is_empty() and holders.is_empty():
				why = "not laid, and build() gave no reason"
			elif why.is_empty():
				why = "fewer than asked: no free place for the others"
		rows.append({"id": id, "kind": RoomProps.kind_of(str(item["prop"])), "row": str(item.get("evidence", "")), "asked": asked,
			"placed": holders.size(), "top_m": snappedf(top, 0.01), "foot_m": [snappedf(foot.x, 0.01), snappedf(foot.y, 0.01)],
			"scale": snappedf(scale, 0.001), "slot": slot_of(holders, view), "why_not": why,
			"prop": str(item.get("prop", "")), "authored": bool(item.get("authored", false)), "drawn": drawn_of(holders)})
	return rows

## Where the item stands: `scatter` for a count, `centre` near the middle, else the side of the room it lies toward
## (the room's own normals), `corner` where two sides lie about as near.
static func slot_of(holders: Array, view: MapRoomView) -> String:
	if holders.is_empty():
		return "none"
	if holders.size() > 1:
		return "scatter"
	var at: Vector3 = (holders[0] as Node3D).position
	at.y = 0.0
	if at.length() < 1.0 or view.normals.size() < 4:
		return "centre"
	var near: Array[float] = []
	for side: int in range(4):
		near.append(at.normalized().dot(view.normals[side]))
	var best: int = near.find(near.max())
	var second: float = -2.0
	for side: int in range(4):
		if side != best:
			second = maxf(second, near[side])
	return "corner" if second > 0.6 * near[best] else SIDE_NAMES[best]

## Each laid copy of an item as the freeze reads it (schema 2): its pieces, place, bearing, height and wall.
static func drawn_of(holders: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for holder: Node3D in holders:
		var extent: AABB = holder.get_meta("extent", AABB())
		var size: float = holder.scale.x
		var kind: Dictionary = RoomProps.kinds().get(str(holder.get_meta("kind", "")), {})
		var on_wall: bool = str(kind.get("place", "")) == "wall" and not bool(holder.get_meta("standing", false)) or bool(holder.get_meta("hung", false))
		var at: Vector3 = holder.position
		out.append({"pieces": pieces_of(holder), "at": [snappedf(at.x, 0.01), snappedf(-at.z, 0.01)], "up": snappedf(at.y, 0.01),
			"bearing": snappedf(Compass.bearing_of(holder.rotation.y), 0.1), "height": snappedf(extent.size.y * size, 0.01),
			"wall": wall_of(at) if on_wall else null})
	return out

## The wall a copy stands against: the side its place lies nearest to, how far along it (0..1 from its west or north end),
## and how far in from the cell's side line (Grid.SIZE / 2 from the middle).
static func wall_of(at: Vector3) -> Dictionary:
	var half: float = Grid.SIZE * 0.5
	var north: float = -at.z
	var reach: Dictionary = {"north": north, "south": -north, "east": at.x, "west": -at.x}
	var side: String = "north"
	for name: String in reach:
		if float(reach[name]) > float(reach[side]):
			side = name
	var along: float = (at.x + half) / Grid.SIZE if side in ["north", "south"] else (half - north) / Grid.SIZE
	return {"side": side, "along": snappedf(clampf(along, 0.0, 1.0), 0.001), "off": snappedf(half - float(reach[side]), 0.01)}

## The catalogue keys a holder drew: each mesh found among NatureKit's loaded pieces by identity, a built shape by its kind.
static func pieces_of(holder: Node) -> Array[String]:
	var names: Dictionary = {}
	for name: String in NatureKit._cache:
		names[NatureKit._cache[name].get_instance_id()] = name
	var out: Array[String] = []
	for node: Node in holder.find_children("*", "", true, false):
		if node is RoomObjectView:
			out.append("built:%s" % str(node.get_meta("shape", holder.get_meta("kind", ""))))
		elif node is MeshInstance3D and (node as MeshInstance3D).mesh != null and names.has((node as MeshInstance3D).mesh.get_instance_id()):
			var key: String = names[(node as MeshInstance3D).mesh.get_instance_id()]
			if not key in out:
				out.append(key)
	return out
