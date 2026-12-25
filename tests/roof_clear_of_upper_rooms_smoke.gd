# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

var app: Node
var failed: bool = false

func _initialize() -> void: call_deferred("run")

func strip_of(rect: Rect2, side: int, depth: float) -> Rect2:
	return RectIndex.reach_strip(rect, side, depth)

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(MapSource.require(), MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	var catalogue: MapCatalogue = app.catalogue
	check(catalogue != null, "The explorer loaded the map")
	if catalogue == null:
		end_test(1)
		return
	var layout: MapLayout = catalogue.layout
	var clusters: Dictionary = TypedRead.dict(layout.buildings, "clusters")
	var roof := MapRoof.new()
	roof.map_catalogue = catalogue
	roof.map_overlay = app.overlay
	var asked: int = 0
	var closed: int = 0
	var inside: Array[String] = []
	for key: String in clusters:
		var cluster: Dictionary = TypedRead.dict(clusters, key)
		var members: Array = TypedRead.arr(cluster, "rooms")
		if members.is_empty() or not catalogue.room_table.has(str(members[0])):
			continue
		roof.framed = layout.frame_of(str(members[0])) != MapLayout.WORLD
		var reach: Dictionary[Vector3i, Array] = roof.settled_reach(cluster, catalogue, app.overlay)
		var cells: Array = TypedRead.arr(cluster, "cells")
		for i: int in range(mini(cells.size(), members.size())):
			var id: String = str(members[i])
			if not catalogue.room_table.has(id):
				continue
			var cell: Vector3i = cells[i]
			var scale: float = layout.scale_of(id)
			var depth: float = MapRoof.EAVE * scale / Grid.SIZE
			var index: Dictionary = layout.index_of(layout.frame_of(id))
			for side: int in range(4):
				asked += 1
				if not bool(reach[cell][side]) or cells.has(cell + Grid.OFFSETS[side]):
					closed += 1
					continue
				var strip: Rect2 = strip_of(layout.rect_of(id), side, depth)
				for up: int in range(3):
					for at: Vector3i in RectIndex.rect_cells(strip, layout.storey_of(id) + up):
						for other: String in index.get(at, MapLayout.NOBODY):
							var gap: float = layout.floor_height(other) - layout.floor_height(id)
							if other != id and not members.has(other) and RectIndex.rects_overlap(strip, layout.rect_of(other)) \
									and gap >= Grid.LEVEL_HEIGHT * 0.5 * scale and gap < Grid.LEVEL_HEIGHT * 2.5 * scale:
								var line: String = "%s side %d under %s" % [id, side, other]
								if not inside.has(line):
									inside.append(line)
	roof.free()
	print("Roof clear of upper rooms: %d sides asked, %d shut or joined, %d reaching a room above" % [asked, closed, inside.size()])
	check(asked > 0, "The map has roofs: %d sides asked" % asked)
	check(closed > 0, "Some side of a roof is shut by a room standing over it: %d" % closed)
	check(inside.is_empty(), "No roof overhang reaches a room standing over the ground beside its house (%d): %s" % [inside.size(), inside])
	end_test(1 if failed else 0)
