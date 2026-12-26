# tier: map timeout=900
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const Fill = preload("res://tests/side_fill_fixture.gd")

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	var map: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var pieces: SidePieces = SidePieces.of(BakedEdges.of(map))
	DiscoveryPolicy.of(map).configure(map, {}, true)
	var draw: SideDraw = Fill.filled(map, pieces)
	root.add_child(draw)
	draw.catalogue = map
	draw.follow_origin(Vector3i.ZERO)
	for probe: Array in [["1590", "south"], ["1691", "north"], ["1496", "east"], ["1583", "north"]]:
		var id: String = probe[0]
		var key: String = pieces.key_of(BakedEdges.of(map), id, Grid.SIDES.find(probe[1]))
		var row := TypedRead.dict(WayRecords.sides(map), key)
		print("PROBE room %s edge %s entrance %s inside %s course %s spans %s layout %d" % [id, key, str(pieces.entrances.get(key, [])), str(pieces.inside_rooms(map, key)), str(TypedRead.dict(BuildingIndex.resolved(map, "courses"), key).keys()), str(SideKitDraw.edge_spans(map, pieces, key).size()), pieces.wall_layout(key).size()])
		for face: Variant in TypedRead.dict(row, "faces").values():
			var room := TypedRead.text(face, "room")
			print("PROBE   face %s walled %s whole %s concealed %s" % [room, str(HouseDoor.walled_up(map, row, room)), str(HouseDoor.in_whole_wall(map, row, room)), str(map.discovery.side_concealed(row))])
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		for node: Node in view.find_children("*", "Node3D", true, false):
			if node is WayObject and str(node.row.get("key", "")) == key:
				var shown: Array = []
				for mesh: Node in node.find_children("*", "GeometryInstance3D", true, false):
					if (mesh as Node3D).is_visible_in_tree():
						shown.append(str(mesh.name))
				print("PROBE   way face %s state %s shown %s" % [node.face, str(node.shown), str(shown)])
		map.discovery.visit(id)
		draw.follow_inside(id)
		for tile: Vector4i in pieces.tiles_of_room(id):
			draw.upload(tile)
			var node: Node3D = draw.built.get(tile)
			if node == null:
				continue
			var holder: Node = node.get_node_or_null(NodePath(SideKitDraw.EDGE_PREFIX + key.replace(":", "_").replace("|", "__")))
			if holder == null:
				continue
			print("PROBE   holder tile %s visible %s meta %s" % [str(tile), str((holder as Node3D).visible), str(holder.get_meta_list())])
			var local: int = int(holder.get_meta(SideKitDraw.EDGE_META, -1))
			draw.remask([tile])
			print("PROBE   mask %d hidden %d closes %s" % [draw.masks[tile][local], SideKitDraw.hidden_ways(map, key).size(), str(SideKitDraw.closes_edge(map, key))])
			for layer: Node in node.find_children("*", "MultiMeshInstance3D", true, false):
				if layer.has_meta(SideDraw.META_ROW) and local in Array(layer.get_meta(SideDraw.META_ROW)[4]):
					print("PROBE   batch %s x%d visible %s" % [layer.name, Array(layer.get_meta(SideDraw.META_ROW)[4]).count(local), str(layer.is_visible_in_tree())])
			for child: Node in holder.find_children("*", "GeometryInstance3D", true, false):
				var mesh: Mesh = child.multimesh.mesh if child is MultiMeshInstance3D else (child.mesh if child is MeshInstance3D else null)
				var count: int = child.multimesh.instance_count if child is MultiMeshInstance3D else 1
				print("PROBE     %s %s x%d visible %s box %s %s" % [child.name, mesh.resource_path if mesh != null else "-", count, str(child.visible), str((child as GeometryInstance3D).get_aabb().size), str(child.get_meta_list())])
		view.free()
	draw.free()
	DiscoveryPolicy.of(map).configure(map, {}, false)
	end_test(0)
