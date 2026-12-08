# tier: map
extends "res://tests/test_support.gd"

# Every piece of a shared edge's barrier shows exactly once (FEAT.132, ARCH.15). A closed natural edge between two rooms is a band, a
# run of rock or growth, a hedgerow, a fence; the window shows one copy of a shared side (EdgeLayer.owns_side()). A piece only one of
# the two rooms laid, in its own copy of the side, was never seen where the window showed the other room's copy: Woodhall 2840's town
# fence along the Stockbrook (its cell shared with Josie's Smial 114940 drawn small in it), the fields of Frogmorton along the wide
# path, the woods round Staddle. The pieces are the edge's (EdgeLayer.adopt(), RoomBorders.shared_edges()), not the side copy's.
#
# Edges between two rooms drawn at full size, and between a full-size room and one drawn smaller than its cell across it (the farm of
# 110445 the orchard and 110450 the court, two rooms in halves of one cell: the full rooms' runs stood in the edge layer beside the small
# rooms' own, two hedges, a wall and a fence, the user 2026-11-06). A side the bake draws (SidePieces.drawn_in()) is the bake's.
#
# Around each place the window is built with the copies the window does not show kept (MapWindow.free_unowned off, so it is known what
# each room built), and for every two rooms with a side between them: the barrier's holders (each room's copy of the side holding
# barrier pieces, and the layer's node of the edge either room built or claimed) number one shown where any is built. A room's own
# pieces along the edge (its rim stones, its half of a soft face's dressing: EdgeLayer.own_key()) are its own, not counted here.
#
#   ./run.sh --headless --script tests/edge_pieces_once_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")
## Woodhall (the fence of FEAT.132) and the woods and fields round Staddle (nine edges whose piece was in the copy not shown).
const PLACES: Array[String] = ["2840", "117864", "110445"]

var app: Node

func _initialize() -> void: call_deferred("run")

## How many barrier pieces room `view`'s copy of side `side` holds: geometry under its barrier groups (RoomBorders.BARRIER), in the
## side's shell and what it put on the ground.
func copy_pieces(view: MapRoomView, side: int) -> int:
	if side >= view.wall_shells.size():
		return 0
	var roots: Array[Node3D] = [view.wall_shells[side]]
	if side < view.wall_groups.size():
		var twin: Node3D = view.ground_twins.get(view.wall_groups[side].get_instance_id())
		if twin != null and is_instance_valid(twin):
			roots.append(twin)
	var count: int = 0
	for holder: Node3D in roots:
		var groups: Array[Node] = holder.find_children("*", "Node3D", true, false)
		groups.append(holder)
		for group: Node in groups:
			if group.is_in_group(RoomBorders.BARRIER):
				for piece: Node in group.find_children("*", "GeometryInstance3D", true, false):
					if not door_piece(piece, group):
						count += 1
	return count

## Whether `piece` belongs to a door in the side (a growth door's flanks, GrowthDoorway): the door's, shown with the side's copy as
## its leaf is, not the edge's barrier.
func door_piece(piece: Node, top: Node) -> bool:
	var up: Node = piece
	while up != null and up != top:
		if str(up.name).begins_with("GrowthDoor"):
			return true
		up = up.get_parent()
	return false

## Why a room's sides are or are not the edge layer's (RoomBorders.edge_held(), read from the map: the room's build is gone).
func held(id: String) -> String:
	var layout: MapLayout = app.catalogue.layout
	if layout.frame_of(id) != MapLayout.WORLD:
		return "frame"
	if layout.scale_of(id) < 1.0 - MapLayout.RECT_EPSILON:
		return "small"
	var cell: Vector3i = layout.cell_of(id)
	var full: Array = layout.rooms_at(MapLayout.WORLD, cell).filter(func(o: Variant) -> bool: return layout.scale_of(str(o)) >= 1.0 - MapLayout.RECT_EPSILON)
	return "held" if full.size() == 1 else "shared %s" % [full]

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var map: MapCatalogue = app.catalogue
	DiscoveryPolicy.of(map).configure(map, {}, false)
	for id: String in PLACES:
		if not map.rooms.has(id):
			skip("the map has no room %s" % id)
			return
	var window: MapWindow = app.window
	window.free_unowned = false
	var built: int = 0
	var unseen: Array[String] = []
	var twice: Array[String] = []
	for place: String in PLACES:
		app.navigator.confirm_room(place, true)
		window.reload_visuals(true)
		await await_until(func() -> bool: return window.drawn_whole(), 120.0, "the window round %s" % place)
		window.settle_now()
		for frame: int in range(10):
			await process_frame
		var seen: Dictionary = {}
		for id: String in window.views:
			var view: MapRoomView = window.views[id]
			for side: int in range(4):
				if not (view.long_sides[side] as Array).is_empty():
					continue
				for other: String in map.layout.beside(id, side):
					if not window.views.has(other) or seen.has(other + "/" + id + "/" + str((side + 2) % 4)):
						continue
					seen[id + "/" + other + "/" + str(side)] = true
					# Two rooms drawn smaller than their cells each lay their own run at their own scale along their part of the line
					# (RoomBorders.shared_edges()); a full room against a small one keeps its copy, and the window shows one of the two.
					if map.layout.scale_of(id) < 1.0 - MapLayout.RECT_EPSILON and map.layout.scale_of(other) < 1.0 - MapLayout.RECT_EPSILON:
						continue
					if SidePieces.drawn_in(map, window.overlay, id, side) or SidePieces.drawn_in(map, window.overlay, other, (side + 2) % 4):
						continue
					var across: MapRoomView = window.views[other]
					var back: int = (side + 2) % 4
					var holders: Array[Node3D] = []
					if copy_pieces(view, side) > 0:
						holders.append(view.wall_shells[side])
					if copy_pieces(across, back) > 0:
						holders.append(across.wall_shells[back])
					for pair: Array in [[view, side], [across, back]]:
						var room: MapRoomView = pair[0]
						if room.edge_layer == null:
							continue
						for claim: Array in room.edge_layer.claimed_by(room):
							if int(claim[1]) == int(pair[1]) and not str(claim[3]).contains(EdgeLayer.OWN) and not claim[0] in holders \
									and not (claim[0] as Node).find_children("*", "GeometryInstance3D", true, false).is_empty():
								holders.append(claim[0])
					if holders.is_empty():
						continue
					built += 1
					var shown: int = holders.filter(func(node: Node3D) -> bool: return node.is_visible_in_tree()).size()
					var label: String = "%s %s (%s) | %s (%s): %d of %d holders shown" % [view.edge_key(side), id, map.rooms[id].get("name", ""),
						other, map.rooms[other].get("name", ""), shown, holders.size()]
					if shown != 1:
						label += " [%s | %s]" % [held(id), held(other)]
						for node: Node3D in holders:
							label += "\n      %s shown=%s pieces=%s" % [node.get_path(), node.is_visible_in_tree(),
								node.find_children("*", "GeometryInstance3D", true, false).map(func(g: Node) -> String: return str(g.name)).slice(0, 4)]
					if shown == 0:
						unseen.append(label)
					elif shown > 1:
						twice.append(label)
	print("Edge pieces: %d shared edges with a barrier, %d not shown, %d shown twice" % [built, unseen.size(), twice.size()])
	for label: String in unseen + twice:
		print("  " + label)
	check(unseen.is_empty(), "Every shared edge's barrier shows (%d do not): %s" % [unseen.size(), unseen.slice(0, 6)])
	check(twice.is_empty(), "No shared edge's barrier shows twice (%d do): %s" % [twice.size(), twice.slice(0, 6)])
	end_test(0)
