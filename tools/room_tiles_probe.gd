extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const SHOWN_MOST: int = 12

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	var app: MapExplorer = await HeadlessWorld.boot(self, map_path)
	app.window.set_process(false)
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.window.overlay
	var store: TileStore = RoomTiles.of(catalogue)
	print("room_tiles_probe: store %s, %d rooms, fresh %s" % [store.path, store.rooms.size(), RoomTiles.fresh(catalogue)])
	var every: int = maxi(1, int(HeadlessWorld.argument("every", "1")))
	var knowledge: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var ids: Array = store.rooms.keys()
	ids.sort()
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
		var stamp: String = ground.stamp()
		var gathered: int = Time.get_ticks_usec()
		var sink: RoomSink = RoomTiles.sink_of(catalogue, id, stamp)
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
	quit(0)
