# tier: map
extends "res://tests/test_support.gd"

# Ways up and down lead toward the room they connect to, in the land's own look (FIX.292; the user, 2026-10-25, at 5706 Forest
# under the Ridge: "Why use this stair model here? And then, even if use this model - why not connect it to the up room, right
# next to it? I think up exits should always try to lead to the room they are connected to."). On the real map:
#
#   ./run.sh --headless --script tests/ways_toward_smoke.gd -- --map=/path/to/adra.xml
#
#   - a hand's bare point toward the far room (5706's way up, moved south-west by hand on 2026-10-07) yields to the way over the
#     ground: 5706's way up to 5705 Among the Ruins is one piece over the ground, from 5706's west edge to 5705;
#   - a slope between natural land with ruins on its far end is no stone flight (RoomWays.worked()): 5706 up is not worked, its
#     material not stone;
#   - every stairwell in a room to a room beside it runs toward that room (RoomLayout.run_toward() > 0), over the rooms of the
#     census's three away ways (5706, 60828, 60837).

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var app: MapExplorer = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var cat: MapCatalogue = app.catalogue
	var lay: MapLayout = cat.layout
	var up: Dictionary = RoomLayout.resolve(cat, app.overlay, "5706", ["up"])["exit:up"]
	check(str(up.get("placed_by", "")) == "ground" and up.has("ground_way"),
		"5706's way up to 5705, right beside it, goes over the ground to it: %s" % up.get("placed_by", ""))
	check(not RoomWays.worked(cat, "5706", "up") and str(RoomWays.way_of(cat, app.overlay, "5706", "up")["material"]) != "stone",
		"5706's slope up a wooded hill to the ruins is no stone flight: %s" % RoomWays.way_of(cat, app.overlay, "5706", "up")["material"])
	var hand: Dictionary = {"exit:up": {"at": [-6.2, -5.0]}}
	check(RoomLayout.hand_toward(hand, "up", lay, "5706", "5705"), "A hand's bare point on the side toward the far room yields to the ground way")
	check(not RoomLayout.hand_toward({"exit:up": {"at": [6.2, -5.0]}}, "up", lay, "5706", "5705")
		and not RoomLayout.hand_toward({"exit:up": {"at": [-6.2, -5.0], "facing": 90.0}}, "up", lay, "5706", "5705"),
		"A point on the far side, or with a facing of the hand's, keeps the hand's stairwell")
	var away: Array[String] = []
	for pair: Array in [["60828", "down"], ["60837", "down"]]:
		var id: String = pair[0]
		var direction: String = pair[1]
		if not cat.rooms.has(id):
			continue
		var far: String = RoomWays.far_end(cat, id, direction)
		var anchor: Dictionary = RoomLayout.resolve(cat, app.overlay, id, [direction])["exit:" + direction]
		if anchor.has("ground_way") or far.is_empty():
			continue
		if RoomLayout.run_toward(anchor, direction, lay, id, far) <= 0.0:
			away.append("%s %s" % [id, direction])
	check(away.is_empty(), "The stairwells to a room beside run toward it: away %s" % [away])
	end_test(1 if failed else 0)
