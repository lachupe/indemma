# tier: map
# world: readonly
extends "res://tests/test_support.gd"

var failed: bool = false

class MapHolder extends Node3D:
	var catalogue: MapCatalogue
	var overlay: MapOverlay

func the_homes(laid: BakedMapLoad.Loaded) -> void:
	var homes: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.PATH)), "homes")
	var wrong: Array[String] = []
	for room: String in homes:
		var place := LocalSpaceRoot.new()
		place.configure(laid.catalogue, laid.overlay, laid.catalogue.layout.frame_of(room), null, Vector3i.ZERO)
		var lids: Array = place.get_children().filter(func(child: Node) -> bool: return child is MapRoof)
		var bare := TypedRead.arr(TypedRead.dict(homes, room), "placements").is_empty()
		if lids.size() != (0 if bare else 1) or (not bare and HouseKitRoofs.over(lids[0] as MapRoof).size() != 1):
			wrong.append(room)
		place.free()
	check(not homes.is_empty() and wrong.is_empty(), "every player's home of an elven town wears its planned roof: %d of %d do not: %s" % [wrong.size(), homes.size(), wrong])

func the_place_wears_its_look(laid: BakedMapLoad.Loaded, plans: Dictionary) -> void:
	var places := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MapRoof.ELVEN_LOOKS_PATH)), "places")
	for room: String in plans:
		var place := TypedRead.dict(places, TypedRead.text(TypedRead.dict(plans, room), "frame"))
		var key := RoomKey.of(laid.catalogue, room, RoomKey.Purpose.PORTABLE)
		var own := TypedRead.dict(place, "own")
		for stated: String in OverlaySchema.ELVEN_ROOFS:
			var expected := str(own.get(key, TypedRead.dict(place, "wears").get(stated, stated)))
			check_eq(MapRoof.look_of_place(room, stated, laid.catalogue), expected, "A room's covering takes precedence over its town's")

func wears_courses(roof: MapRoof, kind: String) -> bool:
	var material := TypedRead.dict(TypedRead.dict(HouseScans.spec_doc(), "materials"), kind)
	var layer := HouseScans.material_layer(kind)
	var seen := false
	for piece: MeshInstance3D in roof.pieces:
		if roof.label_of(piece) != "Roof":
			continue
		var worn := piece.material_override as ShaderMaterial
		if worn == null or worn.get_shader_parameter("roof_courses") != true:
			return false
		if TypedRead.num_of(worn.get_shader_parameter("layer")) != float(layer) or TypedRead.num_of(worn.get_shader_parameter("metres")) != TypedRead.num(material, "metres"):
			return false
		seen = true
	return seen

func own_lids() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	var places := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MapRoof.ELVEN_LOOKS_PATH)), "places")
	for frame: String in places:
		var own := TypedRead.dict(TypedRead.dict(places, frame), "own")
		for room: String in own:
			var kind := str(own[room])
			found[room] = "slate" if kind.is_empty() else kind
	return found

func courtyard_roofline(map_data: MapCatalogue, index: BuildingIndex) -> void:
	var window := MapWindow.new()
	window.catalogue = map_data
	window.buildings = index
	var layout := map_data.layout
	for body: String in ["7998", "8035", "8036", "8007"]:
		window.current = body
		window.active_frame = layout.frame_of(body)
		window.horizon.level = window.shown_storey(body)
		window.lowest_storey = window.floor_storey(body)
		window.regime = ViewRegime.EYES
		window.hillside_top = window.hillside_above(body)
		var levels := window.levels_drawn(body)
		for upper: String in ["8047", "8058"]:
			var floor_level := layout.storey_of(upper)
			check(levels.has(floor_level) and window.storeys_drawn().has(floor_level), "Rooms and walls of %s stand together from %s" % [upper, body])
			var key := index.key_of(upper)
			var cluster := window.roofing.lid_cluster(key)
			check(TypedRead.arr(cluster, "rooms").has(upper) and not BuildingIndex.under_rooms(cluster), "The upper roof at %s stays visible from %s" % [upper, body])
		check(levels.min() == window.lowest_storey, "The hillside adds no lower floors from " + body)
		window.regime = ViewRegime.MAP
		window.hillside_top = window.hillside_above(body)
		check(window.house_top() == window.horizon.level and window.levels_drawn(body).max() == window.horizon.level, "The map still cuts at the player's floor from " + body)
	window.free()

func distant_stair_gallery(map_data: MapCatalogue, index: BuildingIndex) -> void:
	var window := MapWindow.new()
	window.catalogue = map_data
	window.buildings = index
	window.regime = ViewRegime.EYES
	window.current = "7996"
	window.active_frame = map_data.layout.frame_of(window.current)
	window.horizon.level = window.shown_storey(window.current)
	window.hillside_top = window.hillside_above(window.current)
	window.look_far(10)
	var rooms := window.window_rooms(window.current, window.reach_for(window.current) * Grid.SIZE)
	for upper: String in ["8058", "8050", "8046"]:
		var lower := "8050" if upper == "8058" else ("8037" if upper == "8050" else "8007")
		check(not rooms.has(upper) and window.far_galleries.has(upper), "The distant house has supports without loading " + upper)
		if not window.far_galleries.has(upper):
			continue
		var stand := window.far_galleries[upper]
		var bounds := stand.transform * stand.get_aabb()
		var base := SpaceRead.floor_in_frame(map_data.layout, lower, window.active_frame)
		var deck := SpaceRead.floor_in_frame(map_data.layout, upper, window.active_frame)
		check(stand.visible and is_equal_approx(bounds.position.y, base) and is_equal_approx(bounds.end.y, deck), "The distant gallery joins both floors under " + upper)
		check(stand.mesh.get_surface_count() == 1, "The distant gallery uses one surface at " + upper)
		var view := MapRoomView.new()
		window.show_view(upper, view)
		check(not stand.visible, "The detailed supports replace the distant gallery at " + upper)
		window.erase_view(upper)
		view.free()
		check(stand.visible, "Backing away restores the distant gallery at " + upper)
	check(not window.far_galleries.has("8006"), "No distant deck is added over the fountain")
	window.current = ""
	window.set_view_regime(ViewRegime.MAP)
	check(window.far_galleries.is_empty(), "Leaving first person drops the galleries before any room refresh")
	window.free()

func private_stair(laid: BakedMapLoad.Loaded, index: BuildingIndex) -> void:
	for room: String in ["8060", "105225", "123230", "17892", "8015"]:
		var view := MapRoomView.new()
		view.begin_build(laid.catalogue, laid.overlay, room, index)
		var direction := "down" if room == "8015" else "up"
		var anchor := TypedRead.dict(view.anchors, "exit:" + direction)
		if not anchor.is_empty():
			view.build_vertical_exit(direction)
		var frame := view.stair_frames.get(direction) as Node3D
		var way: Node3D = frame.get_node_or_null("Way") as Node3D if frame != null else null
		var parts: MeshInstance3D = way.get_node_or_null("StairParts") as MeshInstance3D if way != null else null
		if room == "8015":
			check(way != null and way.has_node("Timber") and way.has_node("Well") and parts == null,
				"The temple keeps its timber kerb and lined opening without a flight rail piercing the shaft")
			view.free()
			continue
		var stone := room == "105225"
		check(parts != null and ((way.has_node("Stone") or way.has_node("Plain")) if stone else way.has_node("Timber")),
			"Openwork rails keep the original stair material at " + room)
		if parts != null and anchor.get("way") == "winding":
			check(parts.get_aabb().size.x > 2.6 and parts.get_aabb().size.z > 2.5, "Tracery turns around the tower or house at " + room)
		if parts != null and bool(anchor.get("way_door", false)):
			var lid := WayShape.hatch(anchor, direction)
			check(parts.get_aabb().end.y < (lid["center"] as Vector3).y - 0.1, "The closed temple hatch clears the rail at " + room)
		view.free()

func garden_bridge_stairs(laid: BakedMapLoad.Loaded, index: BuildingIndex) -> void:
	var knowledge := DiscoveryPolicy.of(laid.catalogue)
	for span: String in ["105228", "105229"]:
		var lower := KnownWays.far_end(laid.catalogue, span, "down", knowledge)
		check(not lower.is_empty(), "A stair descends from the high garden bridge at " + span)
		if lower.is_empty():
			continue
		var view := MapRoomView.new()
		view.begin_build(laid.catalogue, laid.overlay, lower, index)
		var linked := KnownWays.far_end(laid.catalogue, lower, "up", knowledge) == span
		check(linked and view.anchors.has("exit:up"), "The garden stair returns to " + span)
		if linked and view.anchors.has("exit:up"):
			view.build_vertical_exit("up")
			var frame := view.stair_frames.get("up") as Node3D
			var parts: MeshInstance3D = frame.get_node_or_null("Way/StairParts") as MeshInstance3D if frame != null else null
			var anchor := TypedRead.dict(view.anchors, "exit:up")
			check(parts != null and KitStair.people_of(view.stair_kit()) == "elven"
				and parts.get_aabb().end.y > WayShape.reach_of(anchor, "up") + 0.6,
				"Carved Elven stair rails rise above the landing at " + span)
		view.free()

func garden_crossing(laid: BakedMapLoad.Loaded) -> void:
	var map := laid.catalogue
	var layout := map.layout
	var over_rooms := 0
	var dry := 0
	var arches := 0
	for id: String in map.room_table.ids():
		var deck := layout.ground.deck_over(id)
		if not deck.is_empty() and BakedRooms.flag(map, deck, "bridge"):
			over_rooms += 1
			check(RoomFloor.bridge_bed(map, deck) != RoomFloor.Bed.DRY, "No dry bed is laid over the floor of %s" % id)
		if not BakedRooms.flag(map, id, "bridge"):
			continue
		if RoomFloor.bridge_bed(map, id) == RoomFloor.Bed.DRY:
			dry += 1
		var slot: Dictionary = {}
		if PropLooks.bridge_look(map, id, OverlayKeys.stable_key(map, id), "bridge", "", slot) != BridgeModel.LOOK + BridgeModel.GARDEN_ARCH:
			continue
		arches += 1
		var fit := TypedRead.dict(TypedRead.dict(slot, BridgeModel.FIT_SLOT), BridgeModel.CROSSING)
		var under := RoomFloor.room_under(layout, id)
		check(TypedRead.num(fit, GardenCrossing.DROP) > 3.0, "The arch %s knows how high it stands" % id)
		var foot := TypedRead.num(fit, GardenCrossing.FOOT)
		var metres: Vector3 = fit[GardenCrossing.METRES]
		var land := layout.rect_of(under)
		var centre := layout.rect_of(id).get_center()
		var past := maxf(maxf(land.end.x - centre.x, centre.x - land.position.x), maxf(land.end.y - centre.y, centre.y - land.position.y)) * Grid.SIZE
		check(foot > ObjectBridges.DECK_LENGTH * 0.5 * metres.x and foot < past, "and its far foot stands past the curve's joint, inside the room below: %.2f of %.2f m" % [foot, past])
		check(GardenCrossing.carries(map, under, "up", "stairs", "stone") and GardenCrossing.carries(map, id, "down", "stairs", "stone"), "Both ends of its stair are one flight")
	check(over_rooms > 0 and dry > 0 and arches > 0, "%d decks over rooms, %d over dry beds, %d garden arches were looked at" % [over_rooms, dry, arches])

func entrance_stairs(laid: BakedMapLoad.Loaded, index: BuildingIndex) -> void:
	var window := MapWindow.new()
	window.catalogue = laid.catalogue
	window.active_frame = laid.catalogue.layout.frame_of("8036")
	window.current = "8036"
	window.regime = ViewRegime.EYES
	window.horizon.level = window.shown_storey(window.current)
	window.hillside_top = window.hillside_above(window.current)
	for room: String in ["8037", "8050", "8058"]:
		var view := MapRoomView.new()
		view.begin_build(laid.catalogue, laid.overlay, room, index)
		for direction: String in view.vertical_exits:
			view.build_vertical_exit(direction)
		window.views[room] = view
		window.add_child(view)
	var middle := window.views["8050"]
	var down := WayShape.stairwell_rect("down", TypedRead.dict(middle.anchors, "exit:down"))
	var up := WayShape.stairwell_rect("up", TypedRead.dict(middle.anchors, "exit:up"))
	var scale := laid.catalogue.layout.rect_of(middle.id).size
	var down_run := Rect2(down.position * scale, down.size * scale)
	var up_run := Rect2(up.position * scale, up.size * scale)
	check(not down_run.grow(0.18).intersects(up_run), "The two flights have separate rails at the turn")
	window.sync_hillside_stairs()
	for upper: String in ["8050", "8058"]:
		var lower := "8037" if upper == "8050" else "8050"
		stair_gallery(laid, window.views[upper], lower)
		stacked_arcade(laid.catalogue.layout, window.views[lower], window.views[upper])
		var descent := window.views[upper].stair_frames["down"].get_node_or_null("Way") as Node3D
		var ascent := window.views[lower].stair_frames["up"].get_node_or_null("Way") as Node3D
		check(descent != null and ascent != null, "Both flights to %s have a way" % upper)
		if descent == null or ascent == null:
			continue
		for way: Node3D in [ascent, descent]:
			var rail := way.get_node_or_null("StairParts") as MeshInstance3D
			check(rail != null and rail.get_aabb().size.y > 5.2, "Rails rise above the landing at both ends of " + upper)
		check(descent.has_node("Well") and not descent.visible and ascent.visible, "The flight to %s stands clear of its descent liner" % upper)
		var below := window.views[lower]
		window.views.erase(lower)
		window.sync_hillside_stairs()
		check(descent.visible, "The descent in %s stands alone when its lower room leaves the window" % upper)
		window.views[lower] = below
		window.sync_hillside_stairs()
	window.horizon.level = laid.catalogue.layout.storey_of("8050")
	window.sync_hillside_stairs()
	var landing := window.views["8050"].stair_frames["down"].get_node_or_null("Way") as Node3D
	check(landing != null and landing.visible, "From the landing the descent is visible")
	window.free()

func stair_gallery(laid: BakedMapLoad.Loaded, view: MapRoomView, lower: String) -> void:
	var layout := laid.catalogue.layout
	RoomPlinths.build_terrace(view, laid.catalogue, laid.overlay)
	var columns := view.find_children("GalleryColumn*", "Node3D", true, false)
	var slabs := view.find_children("Terrace", "MeshInstance3D", true, false)
	check(columns.size() == 4 and slabs.size() == 1, "Each open stair bay carries the landing on four posts at " + lower)
	if slabs.size() != 1:
		return
	columns.append_array(view.find_children("GalleryPier*", "Node3D", true, false))
	var slab := slabs[0] as MeshInstance3D
	var box := slab.transform * slab.get_aabb()
	var frame := layout.frame_of(lower)
	var rise := SpaceRead.floor_in_frame(layout, view.id, frame) - SpaceRead.floor_in_frame(layout, lower, frame)
	var size := layout.rect_of(view.id).size
	var down := WayShape.stairwell_rect("down", TypedRead.dict(view.anchors, "exit:down"))
	var well := Rect2(down.position * size, down.size * size)
	for child: Node in columns:
		var post := child as Node3D
		var bounds := post.transform * MapProps.extent_of(post)
		check(absf(bounds.position.y + rise) < 0.01 and absf(bounds.end.y - box.position.y) < 0.01, "Stair post meets the paving and the underside at " + lower)
		check(not well.intersects(Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z))), "Post clears the stair at " + lower)
	gallery_braces(view, columns, Vector2(box.size.x, box.size.z) * size, -box.position.y, rise, well)
	var hole := RoomExits.stair_hole(view)
	landing_tracery(view, well.merge(Rect2(hole.position * size, hole.size * size)), box, rise, columns, size * Grid.SIZE)

func stacked_arcade(layout: MapLayout, lower: MapRoomView, upper: MapRoomView) -> void:
	var shift := (layout.rect_of(lower.id).get_center() - layout.rect_of(upper.id).get_center()) * Grid.SIZE
	var delta := Vector3(shift.x, 0.0, -shift.y)
	var size := layout.rect_of(lower.id).size
	var cut := RoomExits.stair_hole(lower)
	var opening := Rect2(cut.position * size, cut.size * size)
	for child: Node in upper.find_children("GalleryPier*", "Node3D", true, false):
		var pier := child as Node3D
		var feet := pier.transform * MapProps.extent_of(pier)
		var base := feet.position - delta
		check(not opening.intersects(Rect2(Vector2(base.x, base.z), Vector2(feet.size.x, feet.size.z))), "An intermediate pier has solid paving underfoot")
		var aligned := false
		for node: Node in lower.find_children("GalleryColumn*", "Node3D", true, false):
			var post := node as Node3D
			var offset := post.position + delta - pier.position
			if Vector2(offset.x, offset.z).length() < 0.01:
				aligned = true
		check(aligned, "An intermediate pier continues a column from below")

func arcade_edges(view: MapRoomView, columns: Array[Node], span: Vector2, vertices: PackedVector3Array) -> void:
	var arches := 0
	for side: int in range(Grid.SIDES.size()):
		var normal := RectIndex.side_normal(side)
		var along := normal.cross(Vector3.UP)
		var edge := span.dot(Vector2(normal.x, normal.z).abs()) * 0.5 - RoomPlinths.GALLERY_SETBACK
		var seats: Array[float] = []
		for child: Node in columns:
			var post := child as Node3D
			if is_equal_approx(post.position.dot(normal), edge):
				seats.append(post.position.dot(along))
		seats.sort()
		for i: int in range(1, seats.size()):
			var start := seats[i - 1]
			var finish := seats[i]
			check(finish - start <= Grid.SIZE + 0.01, "Long exposed galleries continue the supports below at " + view.id)
			var left := 0.0
			var right := 0.0
			var crown := 0.0
			var joins := false
			for point: Vector3 in vertices:
				if absf(point.dot(normal) - edge) > 1.0:
					continue
				var x := point.dot(along)
				if absf(x - start) < 0.01:
					left = maxf(left, -point.y)
				elif absf(x - finish) < 0.01:
					right = maxf(right, -point.y)
				elif absf(x - (start + finish) * 0.5) < 0.01:
					crown = maxf(crown, -point.y)
					joins = joins or is_zero_approx(point.y)
			check(joins and crown > 0.14 and crown < 0.5, "A thin stone crown joins the soffit over an open passage at " + view.id)
			check(minf(left, right) > crown + 0.75, "The arch springs from both column heads at " + view.id)
			arches += 1
	check(arches > 0, "Exposed stair galleries carry their landing on arches at " + view.id)

func landing_tracery(view: MapRoomView, opening: Rect2, slab: AABB, rise: float, columns: Array[Node], span: Vector2) -> void:
	var trims := view.find_children("GalleryTracery", "MeshInstance3D", true, false)
	check(trims.size() == 1, "A single carved lining under the stair landing at " + view.id)
	if trims.size() != 1:
		return
	var trim := trims[0] as MeshInstance3D
	var bounds := trim.transform * trim.get_aabb()
	check(bounds.position.y + rise > 2.49 and bounds.position.y < slab.position.y, "Ribs follow the soffit, above walking height at " + view.id)
	check(bounds.end.y > slab.position.y and bounds.end.y <= slab.end.y + 0.001, "Carving stays below the paving at " + view.id)
	var vertices: PackedVector3Array = GpuReadback.arrays(trim.mesh, 0)[Mesh.ARRAY_VERTEX]
	arcade_edges(view, columns, span, vertices)
	for index: int in range(0, vertices.size(), 3):
		var a := trim.transform * vertices[index]
		var rect := Rect2(Vector2(a.x, a.z), Vector2.ZERO)
		for j: int in [1, 2]:
			var point := trim.transform * vertices[index + j]
			rect = rect.expand(Vector2(point.x, point.z))
		if rect.grow(0.001).intersects(opening):
			check(false, "Carving crosses the stair or the cut through the landing at " + view.id)
			break

func bank_bay(laid: BakedMapLoad.Loaded, index: BuildingIndex, upper: String) -> void:
	var map_data := laid.catalogue
	var layout := map_data.layout
	var frame := layout.frame_of(upper)
	var centre := layout.rect_of(upper).get_center()
	var floor_y := SpaceRead.floor_in_frame(layout, upper, frame)
	var land := FrameLandFile.of(map_data)
	var view := MapRoomView.new()
	view.begin_build(map_data, laid.overlay, upper, index)
	RoomPlinths.build_terrace(view, map_data, laid.overlay)
	check(view.find_children("Terrace", "MeshInstance3D", true, false).size() == 1, "The gallery has one uninterrupted slab at " + upper)
	check(view.find_child("GalleryTracery", true, false) != null, "Arches join the supports under " + upper)
	var columns := view.find_children("GalleryColumn*", "Node3D", true, false)
	check(columns.size() == 4, "All four corners meet the bank at " + upper)
	columns.append_array(view.find_children("GalleryPier*", "Node3D", true, false))
	var dims := layout.dims_of(upper)
	check(columns.size() == (6 if dims.x > 1.0 or dims.y > 1.0 else 4), "Long gallery spans have intermediate supports at " + upper)
	for column: Node in columns:
		var post := column as Node3D
		var foot := centre + Vector2(post.position.x, -post.position.z) / Grid.SIZE
		var rise := floor_y - land.bed_at(frame, foot)
		var bounds := post.transform * MapProps.extent_of(post)
		check(absf(bounds.position.y + rise) < 0.01 and absf(bounds.end.y + RoomPlinths.BANK_SLAB_DEPTH) < 0.01, "The support joins the bank to the slab under " + upper)
	view.end_build()
	view.free()

func courtyard_galleries(laid: BakedMapLoad.Loaded, index: BuildingIndex) -> void:
	var map_data := laid.catalogue
	var layout := map_data.layout
	var places := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MapRoof.ELVEN_LOOKS_PATH)), "places")
	var covered := 0
	for frame: String in places:
		var gallery := TypedRead.dict(TypedRead.dict(places, frame), "gallery")
		for bay_key: String in TypedRead.arr(gallery, "bank_bays"):
			bank_bay(laid, index, map_data.room_of_key(bay_key))
		for key: String in TypedRead.arr(gallery, "courts"):
			var court := map_data.room_of_key(key)
			var posts := 0
			for upper: String in layout.taken_by(layout.rect_of(court), StringName(frame), layout.storey_of(court) + 1):
				if not RoomPlinths.walled_storey(map_data, upper):
					continue
				var under: Array[String] = []
				var depth := RoomPlinths.terrace_gap(map_data, upper, under)
				check(under == [court] and depth > 0.0, "The upper room %s stands on the gallery at %s" % [upper, court])
				var view := MapRoomView.new()
				view.begin_build(map_data, laid.overlay, upper, index)
				RoomPlinths.build_terrace(view, map_data, laid.overlay)
				var slabs := view.find_children("Terrace", "MeshInstance3D", true, false)
				check(slabs.size() == 1, "The gallery at %s has a slab" % upper)
				if slabs.size() == 1:
					var slab := slabs[0] as MeshInstance3D
					var box := slab.transform * slab.get_aabb()
					check(is_equal_approx(box.end.y, RoomPlinths.TERRACE_TOP) and is_equal_approx(box.position.y, -depth), "The slab meets the gallery floor at " + upper)
				var rise := SpaceRead.floor_in_frame(layout, upper, StringName(frame)) - SpaceRead.floor_in_frame(layout, court, StringName(frame))
				var columns := view.find_children("GalleryColumn*", "Node3D", true, false)
				for column: Node in columns:
					var post := column as Node3D
					var bounds := post.transform * MapProps.extent_of(post)
					check(absf(bounds.position.y + rise) < 0.01 and absf(bounds.end.y + depth) < 0.01, "The support joins the paving and the slab under " + upper)
					posts += 1
				if gallery.has("brace") and not columns.is_empty():
					gallery_braces(view, columns, layout.rect_of(upper).size * Grid.SIZE, depth, rise)
				view.end_build()
				view.free()
			check(posts == 4, "One post per corner of %s, including split galleries, got %d" % [court, posts])
			covered += 1
	check(covered > 0, "Covered courts have upper rooms")
	check(RoomPlinths.gallery_at(map_data, "8047", "8006").is_empty(), "The fountain remains open to the sky")

func gallery_braces(view: MapRoomView, columns: Array[Node], span: Vector2, depth: float, rise: float, well := Rect2()) -> void:
	var batches := view.find_children("GalleryBraces", "MultiMeshInstance3D", true, false)
	check(batches.size() == 1, "The gallery at %s has one batch of carved brackets" % view.id)
	if batches.size() != 1:
		return
	var node := batches[0] as MultiMeshInstance3D
	var poses := BatchPoses.of(node)
	check(poses.size() == node.multimesh.instance_count, "All gallery branches are drawn at " + view.id)
	if not well.has_area():
		check(poses.size() == columns.size() * Grid.SIDES.size(), "Four branches per capital at " + view.id)
	var slab := Rect2(-span * 0.5, span)
	for child: Node in columns:
		var column := child as Node3D
		var capital := column.transform * MapProps.extent_of(column)
		var joined := 0
		for pose: Transform3D in poses:
			if capital.intersects(pose * node.multimesh.mesh.get_aabb()):
				joined += 1
		if well.has_area():
			check(joined >= Grid.SIDES.size() - 1, "The stair capital branches on at least three sides at " + view.id)
		else:
			check(joined == Grid.SIDES.size(), "Four branches meet each courtyard capital at " + view.id)
	for pose: Transform3D in poses:
		var box := pose * node.multimesh.mesh.get_aabb()
		var footprint := Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))
		check(not well.has_area() or not well.intersects(footprint), "Branches leave the stair clear at " + view.id)
		check(slab.encloses(footprint), "Branches stay inside the slab at " + view.id)
		check(is_equal_approx(box.end.y, -depth) and box.position.y + rise > 2.49, "Branches meet the slab and leave headroom at " + view.id)

func open_railings(laid: BakedMapLoad.Loaded, index: BuildingIndex, room: String) -> int:
	var kinds := TypedRead.dict(laid.overlay.resolve(laid.catalogue, room), "side_kinds")
	var checked := 0
	for side: int in Grid.SIDES.size():
		if TypedRead.text(TypedRead.dict(kinds, Grid.SIDES[side]), "kind") != "railing":
			continue
		var view := MapRoomView.new()
		view.begin_build(laid.catalogue, laid.overlay, room, index)
		var plan := MapRoomView.CeilingScript.plan_for(view, laid.catalogue, laid.overlay)
		check(RoomSides.side_top(view, side, true) == -INF, "A rail cannot pull the fascia down at %s %s" % [room, Grid.SIDES[side]])
		check(float(plan["skirts"][side]) < 0.0, "The ceiling leaves the rail open at %s %s" % [room, Grid.SIDES[side]])
		view.end_build()
		view.free()
		checked += 1
	return checked

func check_seat(roof: MapRoof, building: Dictionary) -> void:
	var room := roof.anchor_id
	var layout := roof.map_catalogue.layout
	var place := LidPlacement.of_house(roof.map_catalogue, building, layout.frame_of(room), Vector3i.ZERO)
	var eave := roof.base * place.basis.get_scale().y
	var walls := RoomBuild.new(roof.map_catalogue, roof.map_overlay).bake_sides(room)
	var highest := 0.0
	for side: int in walls.size():
		var wall := RoomBuild.raised_top(walls[side], RectIndex.side_normal(side), layout.ground.relief(room))
		highest = maxf(highest, wall)
	check(roof.fits_wall_top and highest > 0.0 and absf(highest - eave) < 0.01, "Placed eaves at %s meet the walls, %.3f vs %.3f" % [room, eave, highest])

func square_pavilion_seat() -> void:
	var entry := TypedRead.dict(TypedRead.dict(MapRoof.LID_KITS, MapRoof.PAVILION_LOOK), "single")
	var mesh := NatureMeshes.mesh(TypedRead.text(entry, "piece"))
	check(mesh != null, "A square pavilion has a roof")
	if mesh == null:
		return
	var frame := MapRoof.kit_frame(entry, mesh)
	var fix: Transform3D = frame["fix"]
	var size: Vector3 = frame["size"]
	var vertices: PackedVector3Array = GpuReadback.arrays(mesh, 0)[Mesh.ARRAY_VERTEX]
	for side: int in Grid.SIDES.size():
		var normal := RectIndex.side_normal(side)
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var edge := INF
		for point: Vector3 in vertices:
			var at := fix * point
			if normal.dot(at) >= 0.42 * absf(normal.dot(size)) and absf(tangent.dot(at)) < 0.2 * absf(tangent.dot(size)):
				edge = minf(edge, at.y)
		check(absf(edge) < size.y * 0.01, "The central run of the %s eave rests on the wall" % Grid.SIDES[side])

func legend_thresholds(map: MapCatalogue) -> void:
	for pair: Array in [["8047", "south", "8007"], ["8047", "up", "17943"], ["8015", "down", "17892"]]:
		var leaf := Node3D.new()
		InsideOnly.face_exit(leaf, map, pair[0], pair[1])
		check(leaf.has_meta(InsideOnly.FACING) and InsideOnly.shows(leaf, pair[0]), "The real exit is visible from %s %s" % [pair[0], pair[1]])
		check(not InsideOnly.shows(leaf, pair[0], pair[2]), "The back of the door is hidden from %s" % pair[2])
		leaf.free()

func wall_covering(catalogue: MapCatalogue, building: Dictionary) -> String:
	var looks: Array = (building["rooms"] as Array).map(
		func(room: Variant) -> String: return BakedRooms.word(catalogue, str(room), "wall_look"))
	if looks.all(func(look: String) -> bool: return look in [BakedRooms.CANVAS, BakedRooms.LEATHER]):
		return "cloth"
	if looks.all(func(look: String) -> bool: return look == BakedRooms.LOGS) \
			and str((building.get("roof", {}) as Dictionary).get("elven_roof", "")).is_empty():
		return "thatch"
	return ""

func run() -> void:
	var probe := MapRoof.new()
	var glass := HouseScans.material_for("clear_glass") as BaseMaterial3D
	check(glass != null and glass.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and glass.albedo_color.a < PieceSurfaces.PLAIN_FADE_OPACITY,
		"The observatory panes are clearer than a faded roof")
	check(probe.seen_through(glass, SightCone.NO_PLATE) == glass, "Fading the roof keeps the view through clear glass")
	probe.free()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not laid.error.is_empty():
		end_test(1)
		return
	legend_thresholds(laid.catalogue)
	square_pavilion_seat()
	var index := BuildingIndex.new()
	index.configure(laid.catalogue)
	courtyard_roofline(laid.catalogue, index)
	distant_stair_gallery(laid.catalogue, index)
	var railings := 0
	private_stair(laid, index)
	garden_bridge_stairs(laid, index)
	garden_crossing(laid)
	entrance_stairs(laid, index)
	courtyard_galleries(laid, index)
	var holder := MapHolder.new()
	holder.catalogue = laid.catalogue
	holder.overlay = laid.overlay
	root.add_child(holder)
	var seen: Dictionary = {}
	var elven_buildings: int = 0
	var plans: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.PATH)), "roofs")
	var drawn: Dictionary[String, bool] = {}
	var wrong: Array[String] = []
	var parted: Array[String] = []
	var old_lids := 0
	var specific := own_lids()
	var unlike: Array[String] = []
	for id: String in laid.catalogue.room_table.ids():
		var key: String = index.key_of(id)
		if key.is_empty() or seen.has(key):
			continue
		seen[key] = true
		var building: Dictionary = index.building(key)
		var in_elven_place: bool = false
		for member: Variant in building["rooms"]:
			if MapRoof.is_elven(laid.catalogue, laid.overlay, str(member)):
				in_elven_place = true
				break
		in_elven_place = in_elven_place or str((building.get("roof", {}) as Dictionary).get("culture_around", "")) in MapRoof.ELVEN_CULTURES
		if not in_elven_place:
			continue
		elven_buildings += 1
		for member: Variant in building["rooms"]:
			railings += open_railings(laid, index, str(member))
		var roof := MapRoof.new()
		roof.map_catalogue = holder.catalogue
		roof.map_overlay = holder.overlay
		holder.add_child(roof)
		roof.build(building, {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY})
		if roof.keeps_inside:
			for piece: MeshInstance3D in roof.pieces:
				check(not GpuReadback.is_shown(piece.mesh), "Roof visibility needs CPU geometry for %s at %s" % [roof.label_of(piece), roof.anchor_id])
		if roof.anchor_id in ["8047", "8058", "105252"]:
			check_seat(roof, building)
		var walled := wall_covering(laid.catalogue, building)
		var slated: bool = roof.covering == "elven" and not walled.is_empty() and not roof.covered_cells.is_empty() \
				and HouseKitRoofs.over(roof).is_empty() and HouseKitCrown.crowns_on(roof, roof.anchor_id).is_empty()
		if slated or roof.covering not in ["elven", "turf", walled]:
			wrong.append("%s (anchor %s %s, area %s): %s" % [key, building["anchor"],
				laid.catalogue.room_table.name_of(str(building["anchor"])), laid.catalogue.field(str(building["anchor"]), "area", ""), roof.covering])
		var stable := RoomKey.of(laid.catalogue, MapRoof.place_of(building, laid.catalogue), RoomKey.Purpose.PORTABLE)
		if specific.has(stable) and roof.covering != walled and not roof.covered_cells.is_empty() and not plans.has(roof.anchor_id):
			check_eq(roof.kit, specific[stable], "An unplanned roof keeps its room's own kit at " + stable)
		if roof.elven_look in ["weathered_shingle", "slate"] and not roof.kit.is_empty():
			old_lids += 1
			if not wears_courses(roof, roof.elven_look):
				unlike.append(key)
		for target: Dictionary in HouseKitRoofs.over(roof):
			var crown := TypedRead.dict(target, "crown")
			for room: String in roof.rooms:
				if TypedRead.arr(HouseKitRoofs.known_plan(roof.map_catalogue, room), "placements") != TypedRead.arr(crown, "placements"):
					continue
				drawn[room] = true
				var share := TypedRead.dict(TypedRead.dict(plans, room), "joined")
				if share.keys().any(func(field: String) -> bool: return crown[field] != share[field]):
					parted.append(room)
		roof.queue_free()
	print("elven buildings: %d; not elven: %d" % [elven_buildings, wrong.size()])
	for line: String in wrong:
		print("  " + line)
	check(railings > 0, "Elven buildings have open railings")
	check(elven_buildings > 0, "the map has buildings in elven places")
	check(wrong.is_empty(), "every lid over a building in an elven place is elven: %d are not" % wrong.size())
	var missed: Array = plans.keys().filter(func(room: String) -> bool: return not drawn.has(room))
	check(not plans.is_empty() and missed.is_empty(), "every room with a planned roof draws it: %d of %d do not: %s" % [missed.size(), plans.size(), missed])
	check(old_lids > 0 and unlike.is_empty(), "an older lid wears its own slate or shingle courses: %d of %d do not: %s" % [unlike.size(), old_lids, unlike])
	check(parted.is_empty(), "with everything known, every room of a joined house draws its share of the one roof: %s" % [parted])
	the_homes(laid)
	the_place_wears_its_look(laid, plans)
	holder.queue_free()
	end_test(1 if failed else 0)
