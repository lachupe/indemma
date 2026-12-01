# tier: map
extends "res://tests/test_support.gd"

# A door hidden from one face only (FIX.434): the bake lays the doorway and names each face in the entrance row's `secret_faces`
# (side_pieces.bin); the game draws the hidden face's cover until that face's room has found the door (FaceCover). On the real map, for a
# few real such sides of each kind of cover:
#   (a) before found, the hidden room's copy and the seeing room's copy of the side both hold a cover, standing wholly on the hidden face's
#       side of the line (the seeing face is never covered) and as wide as the doorway's gap, and no words name the door;
#   (b) found (the hidden room's secret learnt), no cover stands on either face and the doorway hangs the found leaf where the bake
#       names one, drawn by whichever of the two rooms owns the doorway;
#   (c) a way-in model's side hidden from its room (SpaceNesting.outer_portal()): a cover stands in front of the model's door on the
#       room's face until found, none after, while Discovery mode hides the door; none with the mode off (FIX.483).
# The header's faces with a cover are counted by cover word (printed, not asserted: a count of today's map).
#
#   ./run.sh --headless --script tests/face_cover_smoke.gd -- --map=$(tools/store_paths.py map)

## How many sides of each cover word are built and checked.
const MapSource = preload("res://tests/map_source.gd")
const PER_COVER: int = 2
const MOST: int = 12
## Set to build every such side (a census, printed): FACE_COVER_ALL=1.
const ALL_ENV: String = "FACE_COVER_ALL"

var catalogue: MapCatalogue
var overlay: MapOverlay

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var path: String = MapSource.require()
	if path.is_empty():
		end_test(1)
		return
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(path, MapSource.layers())
	if laid.catalogue == null or laid.overlay == null:
		check(false, "The map lays out: " + laid.error)
		end_test(1)
		return
	LayoutPipeline.commit(laid)
	catalogue = laid.catalogue
	overlay = laid.overlay
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	if pieces == null:
		skip("no baked edges or side pieces")
		return
	var by_cover: Dictionary = {}
	var picked: Array[Dictionary] = []
	var per: Dictionary = {}
	for key: String in pieces.entrances:
		var row: Array = pieces.entrances[key]
		if row.size() < 5 or not row[4] is Dictionary or not (row[4] as Dictionary).has("secret_faces"):
			continue
		var faces: Dictionary = FaceCover.faces_of_look(row[4])
		if faces.is_empty():
			continue
		var cover: String = str(faces["hidden"]["cover"])
		by_cover[cover] = int(by_cover.get(cover, 0)) + 1
		var all: bool = not OS.get_environment(ALL_ENV).is_empty()
		if (all or int(per.get(cover, 0)) < PER_COVER and picked.size() < MOST) and catalogue.rooms.has(str(faces["seen"]["room"])) \
				and catalogue.rooms.has(str(faces["hidden"]["room"])):
			per[cover] = int(per.get(cover, 0)) + 1
			faces["gap"] = float(row[1])
			picked.append(faces)
	print("Face covers in the header, by cover word: %s" % JSON.stringify(by_cover))
	check(not picked.is_empty(), "the map has sides hidden from one face only")
	var covered: int = 0
	var bare: Dictionary = {}
	for faces: Dictionary in picked:
		var stood: int = check_side(faces)
		covered += stood
		if stood == 0:
			var cover: String = str(faces["hidden"]["cover"])
			bare[cover] = (bare.get(cover, []) as Array) + ["%s:%s" % [faces["hidden"]["room"], faces["hidden"]["dir"]]]
	if not bare.is_empty():
		print("Face cover smoke: sides with no cover built, by cover word: %s" % JSON.stringify(bare))
	check(covered > 0, "at least one real side stands a cover (%d of %d)" % [covered, picked.size()])
	check_model("11594", 3)
	print("Face cover smoke: %d sides checked, %d with a cover" % [picked.size(), covered])
	end_test(0)

func build(id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	return view

func covers_of(view: MapRoomView, side: int) -> Array[Node]:
	return view.wall_shells[side].find_children(FaceCover.NODE, "Node3D", true, false) if side < view.wall_shells.size() else []

func labels_of(view: MapRoomView, side: int) -> int:
	return view.wall_shells[side].find_children("*", "Label3D", true, false).size() if side < view.wall_shells.size() else 0

## Checks one side; 1 where a cover stood before found.
func check_side(faces: Dictionary) -> int:
	var hidden: Dictionary = faces["hidden"]
	var seen: Dictionary = faces["seen"]
	var name: String = "%s:%s (cover %s)" % [hidden["room"], hidden["dir"], hidden["cover"]]
	catalogue.discovery.secrets.erase(str(hidden["room"]))
	var stood: int = 0
	for face: Dictionary in [hidden, seen]:
		var view: MapRoomView = build(str(face["room"]))
		var side: int = int(face["side"])
		var covers: Array[Node] = covers_of(view, side)
		if not covers.is_empty():
			stood = 1
			var cover := covers[0] as Node3D
			var box: AABB = bounds_in_side(view, side, cover)
			# The side's frame: +Z out of `view`'s room. The hidden face is -Z from the hidden room's view, +Z from the seeing room's.
			var hidden_here: bool = face == hidden
			var on_hidden: bool = box.end.z <= 0.05 if hidden_here else box.position.z >= -0.05
			check(on_hidden, "%s: the cover stands on the hidden face only, from %s (z %.2f..%.2f)" % [name, face["room"], box.position.z, box.end.z])
			check(box.size.x >= float(faces["gap"]) - 0.01, "%s: the cover spans the gap (%.2f >= %.2f)" % [name, box.size.x, float(faces["gap"])])
			check(labels_of(view, side) == 0, "%s: no words name the door before found" % name)
		view.free()
	# Found: the cover gives way to the found leaf.
	catalogue.discovery.secrets[str(hidden["room"])] = {str(hidden["dir"]): true}
	var counts: Dictionary = EdgeWays.of(catalogue, overlay).hung
	var leaf: String = str(DoorLeafDispatch.FOUND_AS.get(str(hidden["found_leaf"]), ""))
	var before: int = int(counts.get(leaf, 0))
	# The doorway is drawn by the room that owns it on the shared stretch, which need not be the hidden face's room (a long side's
	# piece): build both faces' rooms and count the leaf once from either.
	for face: Dictionary in [hidden, seen]:
		var after: MapRoomView = build(str(face["room"]))
		check(covers_of(after, int(face["side"])).is_empty(), "%s: found, no cover stands from %s" % [name, face["room"]])
		after.free()
	if stood == 1 and not leaf.is_empty():
		check(int(counts.get(leaf, 0)) > before, "%s: found, the doorway hangs the found leaf %s" % [name, leaf])
	catalogue.discovery.secrets.erase(str(hidden["room"]))
	return stood

## `node`'s meshes' bounds in the frame of `view`'s side `side` where the cover stands (+Z out of the room, origin on the side's line at the
## cover's middle), in the units of the side's own holder (a room drawn smaller than its cell scales its sides, and the cover with them).
func bounds_in_side(view: MapRoomView, side: int, node: Node3D) -> AABB:
	var holder := node.get_parent() as Node3D
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[side])), node.transform.origin)
	var to_side: Transform3D = (holder.global_transform * turn).affine_inverse()
	var box := AABB()
	var first: bool = true
	for mesh: Node in node.find_children("*", "MeshInstance3D", true, false):
		var instance := mesh as MeshInstance3D
		var local: AABB = to_side * instance.global_transform * instance.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box

## A way-in model's side (11594 south: the Warehouse's way in from the river, hidden from the river).
func check_model(id: String, side: int) -> void:
	if not catalogue.rooms.has(id) or SpaceNesting.outer_portal(catalogue.layout, id, side).is_empty():
		print("Face cover smoke: %s %s is no way-in model's side on this map; not checked" % [id, MapPresentation.SIDES[side]])
		return
	# The cover stands only while Discovery mode hides the door (FIX.483, FaceCover.model_cover(): with the whole map shown the model's
	# own door is the way in): checked with the mode on, as a character sees it (FIX.597).
	var was_on: bool = catalogue.discovery.enabled
	catalogue.discovery.enabled = true
	catalogue.discovery.secrets.erase(id)
	var view: MapRoomView = build(id)
	check(not covers_of(view, side).is_empty(), "%s %s: a cover stands in front of the model's door before found" % [id, MapPresentation.SIDES[side]])
	view.free()
	catalogue.discovery.secrets[id] = {MapPresentation.SIDES[side]: true}
	view = build(id)
	check(covers_of(view, side).is_empty(), "%s %s: found, no cover before the model's door" % [id, MapPresentation.SIDES[side]])
	view.free()
	catalogue.discovery.secrets.erase(id)
	catalogue.discovery.enabled = false
	catalogue.discovery.secrets.erase(id)
	view = build(id)
	check(covers_of(view, side).is_empty(), "%s %s: with Discovery mode off, no cover before the model's door (FIX.483)" % [id, MapPresentation.SIDES[side]])
	view.free()
	catalogue.discovery.enabled = was_on
