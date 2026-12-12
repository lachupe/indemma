extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const SHOWN_MOST: int = 12
const NEAR: float = 0.02

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	var app: MapExplorer = await HeadlessWorld.boot(self, map_path)
	app.window.set_process(false)
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.window.overlay
	var store: TileStore = RoomTiles.of(catalogue)
	print("room_tiles_probe: store %s, %d rooms, fresh %s" % [store.path, store.room_count(), RoomTiles.fresh(catalogue)])
	var every: int = maxi(1, int(HeadlessWorld.argument("every", "1")))
	var knowledge: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var ids: Array = []
	for row: int in range(store.room_count()):
		ids.append(str(store.room_rows.decode_u32(row * TileStore.ROOM_ROW)))
	var matched: int = 0
	var differ: Array[String] = []
	var gather_us: int = 0
	var produce_us: int = 0
	var read_us: int = 0
	var asked: int = 0
	for k: int in range(0, ids.size(), every):
		var id: String = str(ids[k])
		asked += 1
		var began: int = Time.get_ticks_usec()
		var ground: RoomFloor = RoomFloor.of(catalogue, overlay, id, knowledge)
		var gathered: int = Time.get_ticks_usec()
		var sink: RoomSink = RoomTiles.sink_of(catalogue, id, overlay, knowledge)
		var read: int = Time.get_ticks_usec()
		var made: RoomSink = ground.produce()
		for batch: Dictionary in made.batches:
			GroundProducer.complete(batch)
		var produced: int = Time.get_ticks_usec()
		gather_us += gathered - began
		read_us += read - gathered
		produce_us += produced - read
		if sink != null:
			matched += 1
		elif differ.size() < SHOWN_MOST:
			differ.append(id)
	print("room_tiles_probe: %d rooms asked, %d read from the store, %d produced (first: %s)" % [asked, matched, asked - matched, differ])
	print("room_tiles_probe: per room: gather %.3f ms, read %.3f ms, produce %.3f ms" % [gather_us / 1000.0 / asked,
		read_us / 1000.0 / asked, produce_us / 1000.0 / asked])
	for kit: String in DressingStore.TREE_KITS:
		dressing(catalogue, overlay, knowledge, ids, every, kit)
	quit(0)

func dressing(catalogue: MapCatalogue, overlay: MapOverlay, knowledge: DiscoveryPolicy, ids: Array, every: int, kit: String) -> void:
	ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, kit)
	var asked: int = 0
	var matched: int = 0
	var same: int = 0
	var compared: int = 0
	var differ: Array[String] = []
	var unlike: Array[String] = []
	var gather_us: int = 0
	var read_us: int = 0
	var place_us: int = 0
	for k: int in range(0, ids.size(), every):
		var id: String = str(ids[k])
		var ground: RoomFloor = RoomFloor.of(catalogue, overlay, id, knowledge)
		if not DressingStore.dressed(catalogue, id, ground.dressed):
			continue
		asked += 1
		var began: int = Time.get_ticks_usec()
		var site: DressingSite = DressingSite.of(catalogue, overlay, id, knowledge, ground.facts, ground.sides_known, GraphicsWords.light())
		var gathered: int = Time.get_ticks_usec()
		var stored: Dictionary = RoomTiles.dressing_of(catalogue, id, site.kit_word(), overlay, knowledge)
		var read: int = Time.get_ticks_usec()
		gather_us += gathered - began
		read_us += read - gathered
		if stored.is_empty():
			if differ.size() < SHOWN_MOST:
				differ.append(id)
			continue
		matched += 1
		if k % (every * 10) != 0:
			continue
		var placing: int = Time.get_ticks_usec()
		var placed: Dictionary = site.place()
		place_us += Time.get_ticks_usec() - placing
		compared += 1
		if alike(placed["own"], stored["own"]):
			same += 1
		elif unlike.size() < SHOWN_MOST:
			unlike.append(id)
	print("room_tiles_probe: dressing %s: %d dressed rooms asked, %d read from the store (first not: %s)" % [kit, asked, matched, differ])
	print("room_tiles_probe: dressing %s: %d of %d compared rooms place what the store holds (first not: %s)" % [kit, same, compared, unlike])
	print("room_tiles_probe: dressing %s per room: gather %.3f ms, read %.3f ms, place %.3f ms" % [kit, gather_us / 1000.0 / maxi(asked, 1),
		read_us / 1000.0 / maxi(asked, 1), place_us / 1000.0 / maxi(compared, 1)])

func alike(placed: DressingPlan, stored: DressingPlan) -> bool:
	var held: Dictionary = {}
	for rows: DressingRows in stored.rows:
		if rows.size() > 0:
			held[rows.kind] = rows
	var made: Array[DressingRows] = placed.rows.filter(func(rows: DressingRows) -> bool: return rows.size() > 0)
	if held.size() != made.size():
		return false
	for rows: DressingRows in made:
		var other: DressingRows = held.get(rows.kind)
		if other == null or other.own != rows.own or other.size() != rows.size():
			return false
		for i: int in range(rows.size()):
			if rows.where[i].distance_to(other.where[i]) > NEAR:
				return false
	return true
