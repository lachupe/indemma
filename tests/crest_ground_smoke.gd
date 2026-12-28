# tier: map
extends "res://tests/test_support.gd"

const START: String = "117616"
const STREET: Array[String] = ["117664", "117712", "119834"]
const TUNNEL: String = "38093"
const TUNNEL_SIDE: int = 1
const NATURAL: Array[String] = ["FIELD", "FOREST", "HILLS", "MOUNTAINS"]
const NATURAL_TRIED: int = 400

func run() -> void:
	var loaded: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	var map: MapCatalogue = loaded.catalogue
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, loaded.overlay, START)
	window.settle_now()
	var paved: int = 0
	var bare: int = 0
	for id: String in STREET:
		var view: MapRoomView = window.ladder.build_now(id, map.layout.frame_of(id))
		var worn: int = 0
		for side: int in range(view.side_steps.size()):
			if float(view.side_steps[side].get("rise", 0.0)) >= 0.0:
				continue
			for face: Node in faces(view, side):
				var rock := face.get_node_or_null("Rock") as MeshInstance3D
				var crest := face.get_node_or_null("Crest") as MeshInstance3D
				if rock == null:
					continue
				if str(face.get_meta(&"face_look", "")).is_empty():
					check(crest == null, "%s side %d: a plain face with no crest stays rock" % [id, side])
					continue
				worn += 1
				check(crest != null, "%s side %d: its crest is drawn as ground" % [id, side])
				if crest == null:
					continue
				check(crest.material_override != rock.material_override, "%s side %d: the face below is not the ground" % [id, side])
				var runs: Array = StreetDressing.pavement_runs(id, map)[side]
				if StreetDressing.is_street(map, id) and not runs.is_empty():
					paved += 1
					check_eq(finish_of(crest.material_override), finish_of(StreetDressing.edge_material(StreetDressing.paving_of(view), false)),
						"%s side %d: the crest wears the side's pavement" % [id, side])
				else:
					bare += 1
					check(crest.material_override != null and crest.material_override == RoomAttach.floor_material(view),
						"%s side %d: with no pavement the crest wears the room's floor" % [id, side])
		check(worn > 0, "%s has a face on a drop side" % id)
		window.retire(view)
	check(paved > 0, "a side with pavement was checked")
	check(bare > 0, "a side with no pavement was checked")
	floor_owner_needs_no_node(map, loaded.overlay, window)
	natural_face_stays_rock(map, window)
	window.queue_free()
	await process_frame
	end_test(0)

func floor_owner_needs_no_node(map: MapCatalogue, overlay: MapOverlay, window: MapWindow) -> void:
	var view: MapRoomView = window.make_view(TUNNEL, map.layout.frame_of(TUNNEL))
	view.begin_build(map, overlay, TUNNEL, window.buildings)
	while not view.floor_laid and view.build_next_piece():
		pass
	check(view.floor_laid and view.catalogue_of() != null, "%s is asked while its faces are being built" % TUNNEL)
	check(RoomAttach.floor_material(view) == null, "%s draws no floor of its own" % TUNNEL)
	check(StreetDressing.side_ground(view, TUNNEL_SIDE) != null, "%s: the floor's owner still says what the ground is" % TUNNEL)
	while view.build_next_piece():
		pass
	window.finish_shell(view)
	for side: int in range(view.side_steps.size()):
		for face: Node in faces(view, side):
			check(face.get_node_or_null("Crest") == null, "%s side %d: a tunnel's face stays rock" % [TUNNEL, side])
	window.retire(view)

func natural_face_stays_rock(map: MapCatalogue, window: MapWindow) -> void:
	var tried: int = 0
	for id: String in map.room_table.ids():
		if tried >= NATURAL_TRIED:
			break
		if not map.drawn(id) or map.layout.ground.surfaced(id) or not map.layout.terrain_of(id) in NATURAL:
			continue
		tried += 1
		var view: MapRoomView = window.ladder.build_now(id, map.layout.frame_of(id))
		var seen: int = 0
		for side: int in range(view.side_steps.size()):
			if float(view.side_steps[side].get("rise", 0.0)) >= 0.0:
				continue
			for face: Node in faces(view, side):
				if face.get_node_or_null("Rock") == null:
					continue
				seen += 1
				check(face.get_node_or_null("Crest") == null, "%s side %d: a natural room's face stays rock" % [id, side])
		window.retire(view)
		if seen > 0:
			return
	check(false, "no natural room with a face on a drop side among %d" % tried)

static func finish_of(material: Material) -> Array:
	var shaded := material as ShaderMaterial
	if shaded == null:
		return []
	return [shaded.shader, shaded.get_shader_parameter("layer"), shaded.get_shader_parameter("tint")]

static func faces(view: MapRoomView, side: int) -> Array[Node]:
	var found: Array[Node] = []
	for child: Node in RoomGroundFrame.ground_pieces(view, side):
		if str(child.name).begins_with("Face"):
			found.append(child)
	return found
