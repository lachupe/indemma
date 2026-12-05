extends SceneTree

# Measures only SideDraw.follow_discovery() while Discovery sight follows repeated steps between two rooms on the
# shipped map. It gives the drawer every world tile as an already-built empty holder, modelling a long session whose
# tile cache has grown without paying mesh construction in the setup or timing the rest of a game frame.
#
#   ./run.sh --headless --script tools/side_draw_step_probe.gd -- --map=$(tools/store_paths.py map) --steps=10

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const ROOM_A: String = "3856"
const ROOM_B: String = "116181"

func _initialize() -> void:
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.require(), HeadlessWorld.stack([]))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	if not catalogue.rooms.has(ROOM_A) or not catalogue.rooms.has(ROOM_B):
		push_error("The shipped map does not hold probe rooms %s and %s" % [ROOM_A, ROOM_B])
		quit(1)
		return
	var ways: EdgeWays = EdgeWays.owner_for(catalogue, overlay)
	var pieces: SidePieces = SidePieces.of(ways)
	if pieces == null:
		push_error("The shipped side pieces did not load")
		quit(1)
		return

	var policy: DiscoveryPolicy = catalogue.discovery
	policy.enabled = true
	policy.visit(ROOM_A)
	policy.visit(ROOM_B)
	policy.look(catalogue, ROOM_A, true, func(_room: String, _direction: String) -> bool: return true)
	var draw := SideDraw.new()
	root.add_child(draw)
	draw.take_pieces(pieces)
	draw.catalogue = catalogue
	draw.follow_discovery()
	for tile: Vector2i in pieces.tiles:
		var key: Vector4i = SideDraw.key_of(tile)
		var holder := Node3D.new()
		draw.add_child(holder)
		draw.built[key] = holder

	# Warm both sight transitions; any changed tile becomes a real built tile before the measured rounds.
	step(policy, catalogue, draw, ROOM_B)
	step(policy, catalogue, draw, ROOM_A)
	var count: int = maxi(1, HeadlessWorld.argument("steps", "10").to_int())
	var times: Array[float] = []
	var body: String = ROOM_A
	for _round: int in range(count):
		body = ROOM_B if body == ROOM_A else ROOM_A
		times.append(step(policy, catalogue, draw, body))
	var total: float = 0.0
	var worst: float = 0.0
	for elapsed: float in times:
		total += elapsed
		worst = maxf(worst, elapsed)
	print("side_draw step rooms %s <-> %s: %s ms; mean %.3f ms; max %.3f ms; %d built world tiles" % [
		ROOM_A, ROOM_B, times, total / times.size(), worst, draw.built.size()])
	draw.free()
	quit(0)

func step(policy: DiscoveryPolicy, catalogue: MapCatalogue, draw: SideDraw, body: String) -> float:
	policy.look(catalogue, body, true, func(_room: String, _direction: String) -> bool: return true)
	var began: int = Time.get_ticks_usec()
	draw.follow_discovery()
	return (Time.get_ticks_usec() - began) / 1000.0
