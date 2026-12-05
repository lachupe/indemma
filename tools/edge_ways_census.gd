# ticket: FEAT.142
extends SceneTree

# The edge records against today's builders (FEAT.142 package 1, FEAT.141): every edge of the map's EdgeWay (EdgeWays.all()),
# and beside it what each room's builder decides for its own face today, asked of the same deciders the builders ask, face by
# face: the door's look and leaf (since package 2 the edge's door, EdgeWays.look_on() and DoorLook.made_of() of the face's
# side, as MapPresentation.local_boundary() and DoorLook.made_of() read them), the hidden cover
# (EdgeRules.hidden_cover() of that face), the opening in the barrier (BarrierOpening.opening_at() of that face, the land's
# border), the words' doorway (MapProps draws it unless MapOverlay.place_draws_doorway() drops it), the bands' gap
# (RoomBorders.ACCENT_GAP where the land does not hold the room). Where they disagree with each other or with the record, the
# edge is counted in a class: the bug list for FEAT.141's packages 2-11. Read-only; nothing is written but --out.
#
#   ./run.sh --headless --script tools/edge_ways_census.gd -- --map=$(tools/store_paths.py map) --out=<dir> [--overlay=PATH ...] [--door-look]
#
# --door-look (FEAT.217): adds the door-look census, tools/lib/door_look_census.gd: per door face the leaf x material x frame and a
# leaf_size histogram before (today's client rule) and after (the baked record; a face with no record `leaf` is counted unbaked),
# <dir>/door_look.json and <dir>/door_look_changes.jsonl (each baked face whose leaf is not the one it hangs today).
#
# Writes <dir>/edges.jsonl (one record a line, EdgeWay.to_dict()), <dir>/disagreements.jsonl (one line an edge and class,
# with both faces' answers), <dir>/door_changes.jsonl (package 2: each door face whose look, leaf or cover the edge's door
# gives otherwise than the face's own door_look() did before, the old rule asked here beside the new) and <dir>/summary.txt
# (the counts by class, way_kind, passage and class pair, and samples), and prints the summary. The classes:
#
#   door_look_faces     the two rooms ask door_look() and get two looks: each hangs a different door
#   leaf_faces          the leaf each face hangs (made_of(): the name's family in a wall, else the look) differs
#   leaf_not_record     a face hangs a leaf other than the record gives a face of its side's kind (DoorLook.made_of())
#   cover_faces         hidden_cover() differs by face, or from the record's cover; cover_one_face the same where the door is
#                       hidden from one face only (the other face builds no cover: package 6, beside secret_one_face)
#   opening_faces       the land's border opens the two faces differently (opening_at() per face's accent), or not as the record
#   bands_gap           a face the land does not hold, whose barrier the record opens as a gate/stile/cleft/ford/arch/hidden:
#                       the bands draw it as an ACCENT_GAP hole instead (O1)
#   closure_faces       the faces' boundary kinds differ (one face walled, the other open), a Portal's way in aside (its
#                       inside and its outside are different places)
#   loose_arch          a words' doorway drawn on an edge neither face closes, with no Portal (A1)
#   arch_and_door       a words' doorway drawn where the exit's door also draws one (A4)
#   arch_before_portal  a words' doorway drawn at a Portal whose look is not "model" (place_draws_doorway() keeps it)
#   secret_shown        a secret door of the open country (outdoor_edge()) with no cover, drawn as a leaf in plain sight: not
#                       growth (its screen) nor a fence (its own bay) (D2)
#   secret_one_face     DOOR+HIDDEN on one face's exit, not on the other's: one room draws a secret, the other a door
#   growth_in_wall      the record's look is growth but a face is a "stone" side: that face hangs the leaf in a wall, no growth
#                       doorway; growth_in_wall_portal the same where the faces are two places (a Portal's way in: its inside
#                       is a wall), not one side drawn twice
#   door_no_closure     a door whose two faces stand nothing round it (boundary "none" both)
#   door_one_face       (not a disagreement) a door edge one face of which builds no door at the side ("-": a Portal's inside
#                       with no way back, a way that leads elsewhere); the classes above compare the faces that build it

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const DoorLookCensus = preload("res://tools/lib/door_look_census.gd")

## DoorLook.made_of()'s looks that win over the name's family out of doors.
const LOOK_LEAVES: Array[String] = DoorLook.MADE_LOOKS
const OPENINGS: Array[String] = ["gate", "gateway", "stile", "cleft", "ford", "arch", "hidden"]
const SAMPLES: int = 12

var counts: Dictionary = {}
var samples: Dictionary = {}
var rows: PackedStringArray = []
var noted: Dictionary[String, bool] = {}
## door_changes.jsonl's lines, and their counts by what changed.
var changes: PackedStringArray = []
var changed: Dictionary = {}

func _initialize() -> void:
	var out: String = ""
	out = HeadlessWorld.argument("out", out)
	if out.is_empty():
		push_error("edge_ways_census.gd needs --out=<dir> (beside the checkouts: tools/store_paths.py storage, or SCRATCH)")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var started: int = Time.get_ticks_msec()
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.require(), HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var owner: EdgeWays = EdgeWays.owner_for(catalogue, overlay)
	var edges: Array[EdgeWay] = owner.all()
	# T5 on the whole map: what the owner asked making every record, before this tool asks the old rule of each face.
	var looks_asked: int = owner.door_looks
	var held: Vector2i = owner.door_counts()
	var door_edges: int = 0
	for edge: EdgeWay in edges:
		if not edge.door.is_empty() and edge.passage != "vertical":
			door_edges += 1
	var by_kind: Dictionary = {}
	var by_passage: Dictionary = {}
	var by_pair: Dictionary = {}
	var lines: PackedStringArray = []
	var door_look: DoorLookCensus = DoorLookCensus.new() if HeadlessWorld.flag("door-look") else null
	for edge: EdgeWay in edges:
		lines.append(JSON.stringify(edge.to_dict()))
		by_kind[edge.way_kind] = int(by_kind.get(edge.way_kind, 0)) + 1
		by_passage[edge.passage] = int(by_passage.get(edge.passage, 0)) + 1
		by_pair[edge.class_pair] = int(by_pair.get(edge.class_pair, 0)) + 1
		if edge.passage != "vertical":
			compare(catalogue, overlay, edge)
			if door_look != null and not edge.door.is_empty():
				door_look.face(edge, edge.a, MapPresentation.SIDES.find(edge.dir_a), str(edge.closure_a.get("kind", "none")), owner.look_of_face(edge.a, edge.dir_a))
				if edge.exit_b:
					door_look.face(edge, edge.b, MapPresentation.SIDES.find(edge.dir_b), str(edge.closure_b.get("kind", "none")), owner.look_of_face(edge.b, edge.dir_b))
	write(out.path_join("edges.jsonl"), "\n".join(lines) + "\n")
	write(out.path_join("disagreements.jsonl"), "\n".join(rows) + ("\n" if not rows.is_empty() else ""))
	write(out.path_join("door_changes.jsonl"), "\n".join(changes) + ("\n" if not changes.is_empty() else ""))
	var summary: PackedStringArray = []
	summary.append("edge_ways_census: %d edges (%d door looks asked by the owner, once an edge), %d s" % [edges.size(),
		looks_asked, (Time.get_ticks_msec() - started) / 1000])
	summary.append("T5: door_look() asked %d times by the load and the records (only EdgeWays asks it) for %d doors the owner holds (%d edges at a side) and %d faces no edge holds; the rest were asked before the load's last change of the layout, which drops them" % [
		looks_asked, held.x, door_edges, held.y])
	summary.append("door faces drawn otherwise than by their own door_look() before (package 2), by what changed: %s" % JSON.stringify(sorted(changed)))
	summary.append("disagreements by class (edges):")
	var classes: Array = counts.keys()
	classes.sort_custom(func(x: Variant, y: Variant) -> bool: return int(counts[x]) > int(counts[y]))
	for name: Variant in classes:
		summary.append("  %-20s %6d   e.g. %s" % [name, counts[name], ", ".join(samples[name] as Array)])
	summary.append("way_kind: %s" % JSON.stringify(sorted(by_kind)))
	summary.append("passage: %s" % JSON.stringify(sorted(by_passage)))
	var pairs: Array = by_pair.keys()
	pairs.sort_custom(func(x: Variant, y: Variant) -> bool: return int(by_pair[x]) > int(by_pair[y]))
	var top: PackedStringArray = []
	for i: int in range(mini(30, pairs.size())):
		top.append("%s %d" % [pairs[i], by_pair[pairs[i]]])
	summary.append("class pairs (top 30): " + ", ".join(top))
	if door_look != null:
		summary.append_array(door_look.finish(out))
	var text: String = "\n".join(summary) + "\n"
	write(out.path_join("summary.txt"), text)
	print(text)
	quit(0)

func sorted(table: Dictionary) -> Dictionary:
	var keys: Array = table.keys()
	keys.sort_custom(func(x: Variant, y: Variant) -> bool: return int(table[x]) > int(table[y]))
	var result: Dictionary = {}
	for key: Variant in keys:
		result[key] = table[key]
	return result

func write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func note(edge: EdgeWay, name: String, faces: Dictionary) -> void:
	# An edge once a class, whichever face said it.
	if noted.has(edge.key + "#" + name):
		return
	noted[edge.key + "#" + name] = true
	counts[name] = int(counts.get(name, 0)) + 1
	if not samples.has(name):
		samples[name] = []
	if (samples[name] as Array).size() < SAMPLES:
		(samples[name] as Array).append(edge.key)
	rows.append(JSON.stringify({"class": name, "key": edge.key, "faces": faces, "record": {"way_kind": edge.way_kind,
		"passage": edge.passage, "door": edge.door, "doorway_prop": edge.doorway_prop, "portal": edge.portal,
		"closure_a": edge.closure_a, "closure_b": edge.closure_b}}))

## What each face's builder decides today, beside the record.
func compare(catalogue: MapCatalogue, overlay: MapOverlay, edge: EdgeWay) -> void:
	var side_a: int = MapPresentation.SIDES.find(edge.dir_a)
	var side_b: int = MapPresentation.SIDES.find(edge.dir_b)
	var faces: Array = [[edge.a, side_a, edge.closure_a], [edge.b, side_b, edge.closure_b]]
	var kind_a: String = str(edge.closure_a.get("kind", "none"))
	var kind_b: String = str(edge.closure_b.get("kind", "none"))
	if edge.exit_a and edge.exit_b and kind_a != kind_b and edge.passage != "into-space":
		note(edge, "closure_faces", {"a": kind_a, "b": kind_b})
	if not edge.door.is_empty():
		var looks: Array[String] = []
		var leaves: Array[String] = []
		var covers: Array[String] = []
		var secrets: Array[bool] = []
		var hidden_faces: Array[bool] = []
		for face: Array in faces:
			var id: String = str(face[0])
			var side: int = int(face[1])
			var entry: Dictionary = MapPresentation.door_entry(catalogue, id, side, overlay)
			hidden_faces.append("HIDDEN" in entry.get("flags_both", entry.get("door_flags", [])))
			if entry.is_empty():
				# This face builds no door at the side (a Portal's inside with no way back, a way that leads elsewhere): it
				# hangs nothing to compare. "-" in both faces' answers.
				looks.append("-")
				leaves.append("-")
				covers.append("-")
				secrets.append(false)
				continue
			# What the face's builders read since package 2: the edge's door.
			var look: String = EdgeWays.look_on(catalogue, overlay, id, side, catalogue.layout)
			looks.append(look)
			var kind: String = str((face[2] as Dictionary).get("kind", "none"))
			var door: Dictionary = EdgeWays.door_on(catalogue, overlay, id, side, catalogue.layout)
			var leaf: String = DoorLook.made_of({"door": door, "side_kind": kind})
			leaves.append(leaf)
			var cover_now: String = EdgeWays.hidden_cover(catalogue, overlay, id, side, entry) if not entry.is_empty() else ""
			covers.append(cover_now)
			if not entry.is_empty():
				old_rule(catalogue, overlay, edge, id, side, entry, kind, look, leaf, cover_now)
			var own: Dictionary = catalogue.exits_of(id).get(edge.dir_a if id == edge.a else edge.dir_b, {})
			secrets.append(MapPresentation.secret_door(own) if not own.is_empty() else false)
		var look_of_record: String = str(edge.door["look"])
		var leaf_of_record: String = DoorLook.made_of({"door": edge.door, "side_kind": "none"})
		var both: bool = not "-" in looks
		if both and looks[0] != looks[1]:
			note(edge, "door_look_faces", {"a": looks[0], "b": looks[1]})
		if both and leaves[0] != leaves[1]:
			note(edge, "leaf_faces", {"a": leaves[0], "b": leaves[1]})
		# Each face's leaf as the record gives it to a face of its side's kind (DoorLook.made_of()): a face hanging another
		# reads something besides the edge's door.
		var record_a: String = DoorLook.made_of({"door": edge.door, "side_kind": kind_a})
		var record_b: String = DoorLook.made_of({"door": edge.door, "side_kind": kind_b})
		if (leaves[0] != "-" and leaves[0] != record_a) or (leaves[1] != "-" and leaves[1] != record_b):
			note(edge, "leaf_not_record", {"a": leaves[0], "b": leaves[1], "record": leaf_of_record, "record_a": record_a,
				"record_b": record_b})
		var cover: String = str(edge.door.get("cover", ""))
		var drawn: Array = covers.filter(func(face_cover: String) -> bool: return face_cover != "-")
		if drawn.any(func(face_cover: String) -> bool: return face_cover != cover):
			# Where the faces' doors are hidden from one face only, the other builds no cover: the secret's (package 6).
			note(edge, "cover_one_face" if hidden_faces[0] != hidden_faces[1] else "cover_faces",
				{"a": covers[0], "b": covers[1], "record": cover})
		if not both:
			note(edge, "door_one_face", {"a": looks[0], "b": looks[1]})
		if bool(edge.door.get("secret", false)) and cover.is_empty() and not look_of_record in ["growth", "fence"] \
				and not MapPresentation.outdoor_edge(catalogue, overlay, edge.a, side_a, catalogue.layout).is_empty():
			note(edge, "secret_shown", {"look": look_of_record, "called": str(edge.door["called"])})
		if edge.exit_a and edge.exit_b and secrets[0] != secrets[1]:
			note(edge, "secret_one_face", {"a": secrets[0], "b": secrets[1]})
		if look_of_record == "growth" and (kind_a == "stone" or kind_b == "stone"):
			note(edge, "growth_in_wall_portal" if edge.passage == "into-space" else "growth_in_wall", {"a": kind_a, "b": kind_b})
		if kind_a == "none" and kind_b == "none" and edge.passage != "into-space":
			note(edge, "door_no_closure", {"look": look_of_record})
	# The land's border opening, per face that has an accent.
	var openings: Dictionary = {}
	for face: Array in faces:
		var closure: Dictionary = face[2]
		if not closure.has("accent"):
			continue
		var id: String = str(face[0])
		var opening: String = BorderFacts.opening(catalogue, overlay, id, int(face[1]), str(closure["accent"]),
			EdgeWays.owner_for(catalogue, overlay).door_class_of(id, int(face[1])))
		openings[id] = opening if not opening.is_empty() else "open"
		if RoomDossier.land_path(catalogue.layout, id) == "bands" and edge.way_kind in OPENINGS:
			note(edge, "bands_gap", {"face": id, "accent": str(closure["accent"]), "record": edge.way_kind})
	var answered: Array = openings.values()
	if (answered.size() == 2 and answered[0] != answered[1]) or (answered.size() > 0 and not edge.way_kind in answered):
		note(edge, "opening_faces", {"faces": openings, "record": edge.way_kind})
	# The words' doorway, where MapProps still draws it.
	if not edge.doorway_prop.is_empty() and not bool(edge.doorway_prop.get("dropped", false)):
		if bool(edge.doorway_prop.get("loose_arch", false)):
			note(edge, "loose_arch", {"kind": str(edge.doorway_prop["kind"]), "room": str(edge.doorway_prop["room"]), "a": kind_a, "b": kind_b})
		if bool(edge.doorway_prop.get("with_door", false)):
			note(edge, "arch_and_door", {"kind": str(edge.doorway_prop["kind"]), "door": str(edge.door.get("called", ""))})
		if not edge.portal.is_empty():
			note(edge, "arch_before_portal", {"look": str(edge.portal["look"]), "icon": str(edge.portal["icon"])})

## The door a face drew before package 2, by the old rule (its own door_look(), its own name's family, its own cover), beside
## what the edge's door gives it now: a line of door_changes.jsonl where they differ (the list the user looks at).
func old_rule(catalogue: MapCatalogue, overlay: MapOverlay, edge: EdgeWay, id: String, side: int, entry: Dictionary, kind: String,
		look: String, leaf: String, cover: String) -> void:
	var old_look: String = MapPresentation.door_look(catalogue, overlay, id, side, catalogue.layout)
	var family: String = MapPresentation.door_family(MapPresentation.leaf_name(catalogue, overlay, id, side, entry))
	var old_leaf: String = family if kind == "stone" else (old_look if old_look in LOOK_LEAVES else family)
	var old_cover: String = EdgeRules.cover_of(old_look, EdgeRules.door_called(catalogue, overlay, id, side, entry)) \
		if "HIDDEN" in entry.get("flags_both", entry.get("door_flags", [])) else ""
	var what: PackedStringArray = []
	if old_look != look:
		what.append("look")
	if old_leaf != leaf:
		what.append("leaf")
	if old_cover != cover:
		what.append("cover")
	if what.is_empty():
		return
	var label: String = "+".join(what)
	changed[label] = int(changed.get(label, 0)) + 1
	changes.append(JSON.stringify({"room": id, "name": str(catalogue.rooms[id].get("name", "")), "side": MapPresentation.SIDES[side],
		"key": edge.key, "changed": label, "look": [old_look, look], "leaf": [old_leaf, leaf], "cover": [old_cover, cover],
		"names": edge.door.get("names", []), "named": str(edge.door.get("named", "")), "kind": kind, "class_pair": edge.class_pair,
		"secret": bool(edge.door.get("secret", false))}))
