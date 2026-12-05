# tier: fast
extends "res://tests/test_support.gd"

# The way kit linked up (TODO FEAT.12; assets/props/meshy-ways/README.md): the opening a way up climbs through, where
# it goes over the side of its room to a raised room beside and that side is a wall of the cave kit, stands where the
# way does, with a piece of the kit in it. The user, 2026-10-07: "the opening, the stair and the arrows do not line
# up". No picture is taken: everything here is measured on boxes, positions and the pieces' own triangles.
#
#   ./run.sh --headless --script tests/way_kit_smoke.gd
#   ./run.sh --headless --script tests/way_kit_smoke.gd -- --map=/path/to/arda.xml
#
# - CaveKit.segments_about(): a wall with its one gap anywhere along the side covers the rest of the side, and with
#   the gap at the middle is CaveKit.segments()'s own.
# - WayOpenings.choose(): the piece by what the wall is built of, the rooms' words, the rise and the way's width.
# - The pieces' openings, measured on their meshes (every triangle cut at a height): as wide as WayOpenings.FACTS
#   says; the arch's slits lie behind its backing; a piece drawn in a colour comes out in it (Palette.as_colour()).
# - A made-up map of pairs of cave rooms side by side, the higher a way up from the lower, on all four sides:
#   hewn steps up half a storey (the catacombs' Wide Stairs: the narrow mouth), up a storey into a dug tunnel (the
#   orc mine: the timbered opening), a path laid along the face (the wide mouth), steps up a storey in natural rock
#   (the cleft), a plain way in dressed stone (the arch), a way one way only, and a hidden door in Discovery mode.
#   In each: both rooms build the same piece in the same place; it lies within its side; its clear opening holds the
#   tread where the way crosses the side, and a walker's box; the stair's rock comes up under it; walls stand
#   everywhere else, the side's middle included; a hidden way opens nothing until it is found.
# - With a map: the two places the user walked, under the shipped layers: the orc mine's ways up (the stair from
#   Hollow in the Mountain, mume:586765, and from the Collapsed Mineshaft, mume:15577975, into the dug tunnel) climb
#   through sides dressed in the cut-rock kit, whose gap takes a doorway in the same rock (gate_rock); the catacombs'
#   Wide Stairs (mume:5928717) up to the Raised Dais the narrow mouth, in worked stone, each where its way stands.
# - The rock-cut steps and the scree slope stand in for a built flight and a built ramp where the rooms' words ask.

const SpaceFixture = preload("res://tests/space_fixture.gd")
const MapSource = preload("res://tests/map_source.gd")
const XML: String = "way_kit.xml"
const OVERLAY: String = "way_kit_overlay.json"
const WALLS: Array[String] = ["wall", "wall_half", "wall_detail"]

var failed: bool = false
var _faces: Dictionary = {}

func run() -> void:
	if not CaveRule.available("natural") or CaveKit.way_mesh("way_mouth") == null:
		skip("the cave kit or the way kit is not installed")
		return
	check_segments()
	check_choice()
	check_pieces()
	# RETIRED PIECE (ways rewrite, 163de5b9c): check_built() and the two places' wall openings below. They measured the opening a way up
	# climbs through where it goes over the SIDE of its room to a raised room beside (ways on a side, WayOpenings.through() of a side
	# step's `way`): the pairs of cave rooms of the made-up map, the orc mine's ways up (586765, 15577975) and the catacombs' Wide Stairs
	# (5928717). A way to a room beside is now a piece over the ground between the two (GroundWays; the land is the way, no wall is
	# opened for it), so no side step carries a way and no opening is planned. The opening pieces themselves (check_pieces), the choice of
	# the piece (check_choice) and the segments (check_segments) are still held. check_pair() / check_doorway_pair() stay for the day a
	# wall-opening for a GroundWays piece is built.
	check_models()
	check_kits_hang_leaves()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		check_places(map_path)
	if failed:
		end_test(1)
		return
	print("PASS: the way kit's pieces stand where the ways climb through their walls")
	end_test(0)

# --- The wall round a gap ------------------------------------------------------------------------

func check_segments() -> void:
	var middle: Array[Dictionary] = CaveKit.segments_about(0.0, CaveKit.SEGMENT)
	var was: Array[Dictionary] = CaveKit.segments(true)
	var same: bool = middle.size() == was.size()
	for old: Dictionary in was:
		var found: bool = false
		for new: Dictionary in middle:
			found = found or (new["piece"] == old["piece"] and is_equal_approx(float(new["offset"]), float(old["offset"])) and is_equal_approx(float(new["scale"]), 1.0))
		same = same and found
	check(same, "A gap of 4 at the middle is the wall an opening always had: %s" % [middle])
	for gap: Vector2 in [Vector2(5.9, 4.0), Vector2(-5.8, 4.4), Vector2(-3.57, 4.0), Vector2(6.0, 4.0), Vector2(0.4, 4.4), Vector2(-1.8, 4.0)]:
		var spans: Array[Vector2] = []
		for piece: Dictionary in CaveKit.segments_about(gap.x, gap.y):
			var long: float = (CaveKit.SEGMENT if piece["piece"] == "wall" else CaveKit.SEGMENT * 0.5) * float(piece["scale"])
			spans.append(Vector2(float(piece["offset"]) - long * 0.5, float(piece["offset"]) + long * 0.5))
		spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		# Covered: all of the side but the gap and a sliver at a corner; nothing in the gap, nothing twice.
		var at: float = -8.0
		var open: float = 0.0
		var overlap: float = 0.0
		var in_gap: bool = false
		for span: Vector2 in spans:
			open += maxf(0.0, span.x - at)
			overlap += maxf(0.0, at - span.x)
			at = maxf(at, span.y)
			in_gap = in_gap or (span.y > gap.x - gap.y * 0.5 + 0.001 and span.x < gap.x + gap.y * 0.5 - 0.001)
		open += 8.0 - at
		check(not in_gap and overlap < 0.001 and open < gap.y + CaveKit.SLIVER and open > gap.y - 0.001,
			"A gap %.1f wide at %.2f: walls on all the rest of the side but a corner's sliver, none in it: open %.2f, overlapping %.2f, %s" % [gap.y, gap.x, open, overlap, spans])

# --- The choice ----------------------------------------------------------------------------------

func check_choice() -> void:
	var storey: float = Grid.LEVEL_HEIGHT
	for row: Array in [
			# family, mined, rise, on the face, width -> piece
			["natural", false, 2.3, false, 1.5, "way_mouth"],           # the catacombs' Wide Stairs
			["natural", true, storey, false, 1.5, "way_timber"],        # the orc mine's stair into the dug tunnel
			["natural", true, storey, true, 1.8, "way_timber"],         # its path along the face
			["natural", false, storey, false, 1.5, "way_cleft"],        # a storey of steps in natural rock
			["natural", false, storey, true, 1.5, "way_mouth"],         # not where the way comes to its head sideways
			["natural", false, storey, false, 1.6, "way_cleft"],        # a flight's steps
			["natural", false, storey, false, 2.4, "way_mouth_wide"],   # too wide for the cleft's top
			["natural", false, 9.2, false, 1.5, "way_mouth"],           # two storeys: the mouth on the higher floor
			["natural", false, 2.3, false, 1.8, "way_mouth_wide"],      # a path's tread
			["natural", false, 2.3, false, 3.2, "way_lintel"],          # a winding stair: a bare gap and the lintel
			["natural", false, 2.3, false, 3.9, ""],
			["worked", false, 2.3, false, 2.4, "way_arch"],
			["worked", true, storey, false, 1.5, "way_arch"],
			["worked", false, 2.3, false, 3.2, ""],
			["", false, 2.3, false, 1.5, ""]]:
		var got: String = WayOpenings.choose(str(row[0]), bool(row[1]), float(row[2]), bool(row[3]), float(row[4]))
		check(got == str(row[5]), "A way %.1f wide up %.1f through %s%s%s takes %s: %s" % [float(row[4]), float(row[2]),
			str(row[0]) if not str(row[0]).is_empty() else "no family", ", a mine" if bool(row[1]) else "", ", along the face" if bool(row[3]) else "",
			str(row[5]) if not str(row[5]).is_empty() else "the bare gap", got])

# --- The pieces, measured ------------------------------------------------------------------------

func faces_of(mesh: Mesh) -> PackedVector3Array:
	if not _faces.has(mesh):
		_faces[mesh] = mesh.get_faces()
	return _faces[mesh]

## What of the mesh's width nothing covers at height `y`, seen along its depth: every triangle cut at that height
## shadows a stretch of x, and the runs left are free. In the mesh's own frame, each (from, to).
func free_runs(mesh: Mesh, y: float) -> Array[Vector2]:
	var faces: PackedVector3Array = faces_of(mesh)
	var box: AABB = mesh.get_aabb()
	var spans: Array[Vector2] = []
	for i: int in range(0, faces.size(), 3):
		var low: float = minf(faces[i].y, minf(faces[i + 1].y, faces[i + 2].y))
		var high: float = maxf(faces[i].y, maxf(faces[i + 1].y, faces[i + 2].y))
		if low > y or high < y:
			continue
		var from: float = INF
		var to: float = -INF
		for k: int in range(3):
			var p: Vector3 = faces[i + k]
			var q: Vector3 = faces[i + (k + 1) % 3]
			if (p.y - y) * (q.y - y) <= 0.0 and not is_equal_approx(p.y, q.y):
				var x: float = lerpf(p.x, q.x, (y - p.y) / (q.y - p.y))
				from = minf(from, x)
				to = maxf(to, x)
		if to >= from:
			spans.append(Vector2(from, to))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var free: Array[Vector2] = []
	var at: float = box.position.x
	for span: Vector2 in spans:
		if span.x > at + 0.001:
			free.append(Vector2(at, span.x))
		at = maxf(at, span.y)
	if at < box.end.x - 0.001:
		free.append(Vector2(at, box.end.x))
	return free

## The free run at height `y` that holds `x`, or Vector2.ZERO.
func opening_at(mesh: Mesh, y: float, x: float) -> Vector2:
	for run: Vector2 in free_runs(mesh, y):
		if run.x <= x and run.y >= x:
			return run
	return Vector2.ZERO

## The opening of a piece from `from` to `to` over its foot, about `x`: the stretch free at every height sampled.
func clear_between(mesh: Mesh, from: float, to: float, x: float) -> Vector2:
	var clear := Vector2(-INF, INF)
	var y: float = from
	while y <= to + 0.001:
		var run: Vector2 = opening_at(mesh, y, x)
		clear = Vector2(maxf(clear.x, run.x), minf(clear.y, run.y)) if run != Vector2.ZERO else Vector2.ZERO
		if clear == Vector2.ZERO or clear.y <= clear.x:
			return Vector2.ZERO
		y += 0.1
	return clear

## What a palette material makes of a mesh's texture on the mean (Palette.drawn() of Palette.mean_colour()): the colour
## the piece comes out in before the light, read from the material the node is drawn with.
static func drawn_of(mesh: Mesh, material: Material) -> Color:
	var shader := material as ShaderMaterial
	if shader == null or mesh == null:
		return Color(-1.0, -1.0, -1.0)
	var texel: Color = Palette.mean_colour(mesh) if bool(shader.get_shader_parameter("use_texture")) else Color.WHITE
	return Palette.drawn(texel, shader.get_shader_parameter("tint"), float(shader.get_shader_parameter("saturation")))

static func brightness(colour: Color) -> float:
	return colour.r * 0.2126 + colour.g * 0.7152 + colour.b * 0.0722

## How far two colours are apart, the most of the three channels.
static func apart(a: Color, b: Color) -> float:
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))

## The colour the walls of `side` of `view` come out in, the mean of its wall pieces' (each one of SHADES off the room's).
func walls_colour(view: MapRoomView, side: int) -> Color:
	var sum := Vector3.ZERO
	var count: int = 0
	for child: Node in view.wall_groups[side].get_children():
		var wall := child as MeshInstance3D
		if wall == null or not (CaveKit.piece_of(wall.mesh) in WALLS):
			continue
		var colour: Color = drawn_of(wall.mesh, wall.material_override)
		sum += Vector3(colour.r, colour.g, colour.b)
		count += 1
	return Color(sum.x / count, sum.y / count, sum.z / count) if count > 0 else Color(-1.0, -1.0, -1.0)

func check_pieces() -> void:
	# Palette.as_colour(): a piece of another pack drawn in a colour comes out in it on the mean, with none of its own
	# hue (saturation 0), whatever its texture's own colour and brightness; the natural wall itself is not grey.
	var wanted := Color(0.31, 0.29, 0.26)
	for piece: String in CaveKit.WAY_PIECES:
		var whole: Mesh = CaveKit.way_mesh(piece)
		if whole == null:
			continue
		var material: ShaderMaterial = Palette.as_colour(whole, 0, wanted)
		check(apart(drawn_of(whole, material), wanted) < 0.004 and is_zero_approx(float(material.get_shader_parameter("saturation"))),
			"%s drawn in %s comes out in it on the mean: %s (its own texture's mean %s)" % [piece, wanted, drawn_of(whole, material), Palette.mean_colour(whole)])
	var wall_mean: Color = Palette.mean_colour(CaveKit.mesh("wall", "natural"))
	check(wall_mean.r > wall_mean.b * 1.2, "The natural wall's texture is a warm rock, read where its faces show it: %s" % wall_mean)
	for piece: String in CaveKit.WAY_PIECES:
		var mesh: Mesh = CaveKit.way_mesh(piece)
		check(mesh != null, "%s is installed" % piece)
		if mesh == null:
			continue
		var facts: Dictionary = WayOpenings.FACTS[piece]
		var box: AABB = mesh.get_aabb()
		check(absf(box.size.x - float(facts["width"])) < 0.02 and absf(box.size.z - float(facts["depth"])) < 0.02 and absf(box.position.y) < 0.02,
			"%s is %.1f along the wall and %.1f through it, its foot at 0: %s" % [piece, float(facts["width"]), float(facts["depth"]), box])
		check(CaveKit.piece_of(mesh) == piece and CaveKit.kit_of(mesh).is_empty() and not piece in RoomMaterials.SWAPPED,
			"and is no wall kit's piece, nor one the walls' dressing swaps")
		if piece == "way_lintel":
			check(free_runs(mesh, 0.6).is_empty() and free_runs(mesh, 1.0).is_empty(), "the lintel is one block with no hole")
			continue
		# Where a walker crosses: on the piece's own foot, or, the cleft, a storey up it.
		var floor: float = Grid.LEVEL_HEIGHT if bool(facts.get("lower", false)) else 0.0
		var shift: float = float(facts.get("shift", 0.0))
		var clear: float = float(facts["clear"])
		var tread: Vector2 = clear_between(mesh, floor + 0.05, floor + 0.3, shift)
		check(tread.x <= shift - clear * 0.5 and tread.y >= shift + clear * 0.5,
			"%s is clear %.2f wide about %.2f at the walker's feet: %.2f to %.2f" % [piece, clear, shift, tread.x, tread.y])
		if bool(facts.get("lower", false)):
			# The cleft closes over the higher floor: measured and said, a figure's shoulders pass and no more.
			var shoulders: Vector2 = opening_at(mesh, floor + 1.4, 0.0)
			var head: Vector2 = opening_at(mesh, floor + 1.8, 0.0)
			print("The cleft a storey up: %.2f wide at the feet, %.2f at 1.4 over them, %.2f at 1.8" % [tread.y - tread.x, shoulders.y - shoulders.x, head.y - head.x])
			check(shoulders.y - shoulders.x >= 0.6 and head.y - head.x >= 0.3, "the cleft lets shoulders 0.6 wide and a head through a storey up, and no more: %.2f, %.2f" % [
				shoulders.y - shoulders.x, head.y - head.x])
			var below: Vector2 = clear_between(mesh, 0.05, 3.3, 0.0)
			check(below.y - below.x >= 2.2, "and is 2.2 wide to 3.3 up from the lower floor, where the stair climbs in it: %.2f" % (below.y - below.x))
			continue
		var walker: Vector2 = clear_between(mesh, 0.05, 2.0, shift)
		check(walker.x <= shift - 0.3 and walker.y >= shift + 0.3 and walker.y - walker.x >= minf(clear, 2.3),
			"%s lets a walker 0.6 wide and 2 high through, and its way to head height: %.2f to %.2f" % [piece, walker.x, walker.y])
	# The arch's flaw: every slit one sees through, outside its opening, has the backing behind it.
	var arch: Mesh = CaveKit.way_mesh("way_arch")
	if arch == null:
		return
	var slits: int = 0
	var bare: Array[String] = []
	var y: float = 0.05
	while y < 4.15:
		var opening: Vector2 = opening_at(arch, y, 0.0)
		for run: Vector2 in free_runs(arch, y):
			if run.y - run.x < 0.012 or run == opening or run.x <= -2.19 or run.y >= 2.19:
				continue
			slits += 1
			# What of the run no backing block stands behind: under 3 cm, the rows' step off the opening's edge.
			var open: float = run.y - run.x
			for entry: Array in WayOpenings.FACTS["way_arch"]["backing"]:
				var at: Vector3 = entry[0]
				var size: Vector3 = entry[1]
				if y >= at.y - size.y * 0.5 and y <= at.y + size.y * 0.5:
					open -= maxf(0.0, minf(run.y, at.x + size.x * 0.5) - maxf(run.x, at.x - size.x * 0.5))
			if open > 0.03:
				bare.append("%.2f..%.2f at %.2f (%.2f bare)" % [run.x, run.y, y, open])
		y += 0.02
	check(slits > 0 and bare.is_empty(), "The arch's %d cuts through its slits all have the backing behind them: bare %s" % [slits, bare])
	var inside: Array[String] = []
	for entry: Array in WayOpenings.FACTS["way_arch"]["backing"]:
		var at: Vector3 = entry[0]
		var size: Vector3 = entry[1]
		var shows: bool = at.y + size.y * 0.5 > 4.2 or absf(at.z) + size.z * 0.5 > 0.5 or absf(at.x) + size.x * 0.5 > 2.2
		var height: float = at.y - size.y * 0.5 + 0.001
		# Up to the opening's crown (3.35): over it a free run at the middle is a slit, which the backing is for.
		while height < minf(at.y + size.y * 0.5, 3.38):
			var opening: Vector2 = opening_at(arch, height, 0.0)
			shows = shows or (opening != Vector2.ZERO and opening.x < at.x + size.x * 0.5 and opening.y > at.x - size.x * 0.5)
			height += 0.01
		if shows:
			inside.append(str(at))
	check(inside.is_empty(), "and no block of the backing shows in the opening or stands out of the wall: %s" % [inside])

# --- Built ---------------------------------------------------------------------------------------

static func room_xml(id: String, name: String, cell: Vector3i, terrain: String, description: String, exits: Dictionary, hidden: Array = []) -> String:
	var text: String = '<room id="%s" name="%s"><coord x="%d" y="%d" z="%d"/><terrain>%s</terrain><description>%s</description>' % [
		id, name, cell.x, cell.y, cell.z, terrain, description]
	for direction: String in exits:
		if direction in hidden:
			text += '<exit dir="%s" doorname="rocks"><to>%s</to><exitflag>EXIT</exitflag><exitflag>DOOR</exitflag><doorflag>HIDDEN</doorflag></exit>' % [direction, exits[direction]]
		else:
			text += '<exit dir="%s"><to>%s</to></exit>' % [direction, exits[direction]]
	return text + "</room>"

## Pairs of cave rooms side by side, each far from the next. The lower room first; the cell of the higher says the side.
static func made_up_map() -> String:
	var cave: String = "A damp cave."
	# Since step 2b nothing of the world is raised (the solver skips the world frame: no border ways, no climbs), so the
	# caves stand in a space of their own, "caves", an instance entered east of this road (laid_out() places them there).
	var rooms: PackedStringArray = [
		room_xml("1", "The Road", Vector3i(-5, 0, 0), "ROAD", "A road.", {"east": "300"}),
		room_xml("300", "Wide Stairs", Vector3i(0, 0, 0), "TUNNEL", "A set of wide, shallow stairs leads up to an open room.", {"up": "301"}),
		room_xml("301", "Raised Dais", Vector3i(1, 0, 0), "CAVERN", cave, {"down": "300"}),
		room_xml("310", "Hollow in the Mountain", Vector3i(10, 0, 0), "CAVERN", "A stone stair has been carved out from the mountain to a tunnel entrance in the north.", {"up": "311"}),
		room_xml("311", "Sloping Tunnel", Vector3i(10, 1, 0), "TUNNEL", "A long tunnel has been dug through the rock here. Beams of dried, cracking wood support it.", {"down": "310"}),
		room_xml("320", "Low Cave", Vector3i(20, 0, 0), "CAVERN", cave, {"up": "321"}),
		room_xml("321", "High Cave", Vector3i(19, 0, 0), "CAVERN", cave, {"down": "320"}),
		room_xml("330", "Deep Cave", Vector3i(30, 0, 0), "CAVERN", cave, {"up": "331"}),
		room_xml("331", "Cave over the Deep", Vector3i(30, -1, 0), "CAVERN", cave, {"down": "330"}),
		room_xml("340", "Lower Hall", Vector3i(40, 0, 0), "CAVERN", "A hall of dressed stone.", {"up": "341"}),
		room_xml("341", "Upper Hall", Vector3i(41, 0, 0), "CAVERN", "A hall of dressed stone.", {"down": "340"}),
		room_xml("350", "Collapsed Cave", Vector3i(50, 0, 0), "CAVERN", cave, {"up": "351"}, ["up"]),
		room_xml("351", "Hidden Cave", Vector3i(51, 0, 0), "CAVERN", cave, {"down": "350"}, ["down"]),
		room_xml("360", "Pit", Vector3i(60, 0, 0), "CAVERN", cave, {"up": "361"}),
		room_xml("361", "Rim of the Pit", Vector3i(61, 0, 0), "CAVERN", cave, {}),
		# One over the other: the ways the models stand in for.
		room_xml("370", "Rough Stair", Vector3i(70, 0, 0), "CAVERN", "Rough steps hewn in the rock lead up.", {"up": "371"}),
		room_xml("371", "Over the Stair", Vector3i(70, 0, 1), "CAVERN", cave, {"down": "370"}),
		room_xml("380", "Rubble Slope", Vector3i(80, 0, 0), "CAVERN", "A slope of rubble and fallen rock leads up.", {"up": "381"}),
		room_xml("381", "Over the Rubble", Vector3i(80, 0, 1), "CAVERN", cave, {"down": "380"}),
		room_xml("390", "Smooth Slope", Vector3i(90, 0, 0), "CAVERN", "A smooth slope leads up.", {"up": "391"}),
		room_xml("391", "Over the Slope", Vector3i(90, 0, 1), "CAVERN", cave, {"down": "390"}),
	]
	return '<map type="mmapper2xml" version="1.0.0">' + "".join(rooms) + "</map>"

static func climb(rise: float, kind: String, lay: String) -> Dictionary:
	return {"climb": {"rise": rise, "kind": kind, "lay": lay, "origin": "hand", "evidence": "tests/way_kit_smoke.gd"}}

func laid_out() -> Array:
	var xml_path: String = test_path(XML)
	var file := FileAccess.open(xml_path, FileAccess.WRITE)
	file.store_string(made_up_map())
	file.close()
	var storey: float = Grid.LEVEL_HEIGHT
	var rooms: Dictionary = {
		"300": climb(2.3, "stairs", "flank"), "310": climb(storey, "stairs", "flank"), "320": climb(storey, "path", "face"),
		"330": climb(storey, "stairs", "flank"), "340": climb(2.3, "stairs", "flank"), "350": climb(2.3, "stairs", "flank"),
		"360": climb(2.3, "stairs", "flank")}
	rooms["340"]["masonry"] = "worked"
	rooms["341"] = {"masonry": "worked"}
	var patch: Dictionary = OverlaySchema.empty()
	patch["rooms"] = rooms
	var overlay_path: String = test_path(OVERLAY)
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(patch)) == OK, "The made-up overlay is written")
	var map := MapCatalogue.new()
	check(map.load_xml(xml_path), map.error)
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, OverlayIO.stack(overlay_path), map), "The overlay loads: " + overlay.error)
	# Every cave room says where it stands in its space, at the cell the map gives it (CAVE_ROOMS' cells).
	var positions: Dictionary = {}
	var ids: Array = []
	for id: String in map.rooms:
		if id == "1":
			continue
		ids.append(id)
		var cell: Vector3i = map.layout.cell_of(id)
		positions[id] = {"local": {"space": "caves", "at": [cell.x, cell.y, cell.z], "origin": "hand"}}
	map.layout.apply_spaces(SpaceFixture.section({"caves": {"rooms": ids, "front": "1 east",
		"origin": "hand", "display": "instance", "name": "The Caves"}}), null, positions)
	LayoutLand.apply_elevation(map.layout, SpaceElevation.solve(map, overlay))
	return [map, overlay]

func build_window(map: MapCatalogue, overlay: MapOverlay, first: String) -> MapWindow:
	var window := MapWindow.new()
	window.radius = 2
	root.add_child(window)
	window.configure(map, overlay, first)
	window.build_all_pending()
	window.update_boundaries()
	return window

## How far along the map (east or north positive) from the middle of `side` of `view` a point of the world lies.
static func along_of(view: MapRoomView, side: int, point: Vector3) -> float:
	var local: Vector3 = view.global_transform.affine_inverse() * point
	return -local.z if side % 2 == 0 else local.x

## How far out of the room past `side`'s line a point of the world lies.
static func beyond_of(view: MapRoomView, side: int, point: Vector3) -> float:
	var local: Vector3 = view.global_transform.affine_inverse() * point
	return local.dot(view.normals[side]) - Grid.SIZE * 0.5

## The stretch along the map a mesh of `view`'s wall takes on `side`: (from, to).
static func stretch_of(view: MapRoomView, side: int, node: MeshInstance3D) -> Vector2:
	var box: AABB = node.global_transform * node.mesh.get_aabb()
	var a: float = along_of(view, side, box.position)
	var b: float = along_of(view, side, box.end)
	return Vector2(minf(a, b), maxf(a, b))

## The clear opening of a piece standing in `view`'s wall, along the map, over the heights `from` to `to` above the
## higher floor.
func clear_of(view: MapRoomView, side: int, node: MeshInstance3D, from: float, to: float) -> Vector2:
	var piece: String = str(node.get_meta("way_piece", ""))
	var facts: Dictionary = WayOpenings.FACTS[piece]
	var foot: float = (Grid.LEVEL_HEIGHT if bool(facts.get("lower", false)) else 0.0) - float(facts.get("raised", 0.0))
	var shift: float = float(facts.get("shift", 0.0))
	var run: Vector2 = clear_between(node.mesh, maxf(0.05, foot + from), foot + to, shift) if piece != "way_lintel" \
		else Vector2(node.mesh.get_aabb().position.x, node.mesh.get_aabb().end.x)
	var a: float = along_of(view, side, node.global_transform * Vector3(run.x, 0.0, 0.0))
	var b: float = along_of(view, side, node.global_transform * Vector3(run.y, 0.0, 0.0))
	return Vector2(minf(a, b), maxf(a, b))

## The walls of the cave kit standing on `side` of `view`: each one's stretch along the map.
func walls_of(view: MapRoomView, side: int) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for child: Node in view.wall_groups[side].get_children():
		var wall := child as MeshInstance3D
		if wall != null and CaveKit.piece_of(wall.mesh) in WALLS:
			found.append(stretch_of(view, side, wall))
	return found

func opening_in(view: MapRoomView, side: int) -> MeshInstance3D:
	return view.wall_groups[side].get_node_or_null(WayOpenings.NODE) as MeshInstance3D

## One pair, built: `lower` with its way up to `upper` across `side` of the lower room, to take `piece`.
func check_pair(map: MapCatalogue, overlay: MapOverlay, lower: String, upper: String, side: int, piece: String, rise: float, one_way: bool = false) -> void:
	var window: MapWindow = build_window(map, overlay, lower)
	var low: MapRoomView = window.views.get(lower)
	var high: MapRoomView = window.views.get(upper)
	check(low != null and high != null, "%s and %s are built" % [lower, upper])
	if low == null or high == null:
		window.free()
		return
	var said: String = "%s up to %s (%s)" % [lower, upper, Grid.SIDES[side]]
	var back: int = (side + 2) % 4
	check(is_equal_approx(high.position.y - low.position.y, rise), "%s: the higher room stands %.2f over the lower: %.2f" % [said, rise, high.position.y - low.position.y])
	var way: Dictionary = WayOpenings.way_between(map, lower, low.side_steps[side])
	var same: Dictionary = WayOpenings.way_between(map, upper, high.side_steps[back])
	check(way.has("along") and way == same, "%s: both rooms read one way through the wall: %s | %s" % [said, way, same])
	var mine: MeshInstance3D = opening_in(low, side)
	var theirs: MeshInstance3D = opening_in(high, back)
	check(mine != null and theirs != null and str(mine.get_meta("way_piece", "")) == piece and str(theirs.get_meta("way_piece", "")) == piece,
		"%s: both rooms stand %s in the wall: %s, %s" % [said, piece, mine.get_meta("way_piece", "") if mine != null else "nothing", theirs.get_meta("way_piece", "") if theirs != null else "nothing"])
	if mine == null or theirs == null or not way.has("along"):
		window.free()
		return
	var mine_box: AABB = mine.global_transform * mine.mesh.get_aabb()
	var their_box: AABB = theirs.global_transform * theirs.mesh.get_aabb()
	check(mine_box.position.distance_to(their_box.position) < 0.01 and mine_box.end.distance_to(their_box.end) < 0.01
		and (mine.global_transform * Vector3(1.0, 1.0, 0.25)).distance_to(theirs.global_transform * Vector3(1.0, 1.0, 0.25)) < 0.01,
		"%s: the two copies are one piece, the same way round: %s | %s" % [said, mine_box, their_box])
	# Within its side, and standing where it should: on the higher floor behind the line, or from the lower astride it.
	var facts: Dictionary = WayOpenings.FACTS[piece]
	var took: Vector2 = stretch_of(low, side, mine)
	check(took.x >= -8.001 and took.y <= 8.001, "%s: the piece lies within its side: %.2f to %.2f" % [said, took.x, took.y])
	var out_a: float = beyond_of(low, side, mine_box.position)
	var out_b: float = beyond_of(low, side, mine_box.end)
	var deep := Vector2(minf(out_a, out_b), maxf(out_a, out_b))
	var foot: float = mine_box.position.y - low.global_position.y
	if bool(facts.get("lower", false)):
		check(absf(foot) < 0.02 and absf(deep.x + deep.y) < 0.02, "%s: it stands on the lower floor, astride the side's line: foot %.2f, %.2f to %.2f across" % [said, foot, deep.x, deep.y])
	else:
		check(absf(foot - rise - float(facts.get("raised", 0.0))) < 0.02 and deep.x > -0.02 and deep.y <= WayOpenings.DEEPEST + 0.02,
			"%s: it stands on the higher floor, behind the side's line and no deeper than the walls: foot %.2f, %.2f to %.2f across" % [said, foot, deep.x, deep.y])
	# The same rock as the walls beside it (the off-screen pictures of 2026-10-08: grey-blue pieces and stairs in brown
	# caves): the piece comes out in the colour the room's walls do (MapRoomView.wall_rock()), which is the built
	# walls' own, a shade apart; the timber keeps its own colours.
	var family: String = WayOpenings.family_of(piece)
	var wall_rock: Color = low.wall_rock(family)
	var beside: Color = walls_colour(low, side)
	check(apart(wall_rock, beside) < 0.03, "%s: the room's wall rock, %s, is the colour its built walls come out in: %s" % [said, wall_rock, beside])
	if bool(facts.get("own", false)):
		check(is_equal_approx(float((mine.material_override as ShaderMaterial).get_shader_parameter("saturation")), 1.0), "%s: the timber keeps its own colours" % said)
	else:
		check(apart(drawn_of(mine.mesh, mine.material_override), wall_rock) < 0.004 and apart(drawn_of(mine.mesh, mine.material_override), beside) < 0.03,
			"%s: the piece comes out in the walls' rock %s (the walls beside it %s): %s" % [said, wall_rock, beside, drawn_of(mine.mesh, mine.material_override)])
	# The side is the way's: nothing that stands at a wall stands at it (PropSlots.way_through()), and no prop stands
	# before the opening, where the body steps on or off the way (RoomExits.in_stairwell(), WAY_APPROACH).
	check(PropSlots.way_through(low, side) and PropSlots.way_through(high, back) and not PropSlots.way_through(low, (side + 1) % 4),
		"%s: both rooms know the side as the one the way climbs through" % said)
	for copy: Array in [[low, mine], [high, theirs]]:
		var room: MapRoomView = copy[0]
		var opening: Vector3 = room.global_transform.affine_inverse() * ((copy[1] as MeshInstance3D).global_transform * (copy[1] as MeshInstance3D).mesh.get_aabb().get_center())
		var near: Array[String] = []
		var props: Node = room.get_node_or_null("Props")
		for node: Node in (props.find_children("*", "MeshInstance3D", true, false) if props != null else []):
			var shape := node as MeshInstance3D
			var at: Vector3 = room.global_transform.affine_inverse() * (shape.global_transform * shape.get_aabb().get_center())
			if Vector2(at.x - opening.x, at.z - opening.z).length() < 1.8:
				near.append(str(props.get_path_to(node)).get_slice("/", 0))
		check(near.is_empty(), "%s: no prop stands in or before the opening (%s's copy): %s" % [said, room.id, near])
	# Where the way crosses the side, by the way itself: the head the higher room placed, the rock the lower built.
	var head: float = float(way["along"])
	var down: Dictionary = high.anchors.get("exit:down", {})
	if not one_way:
		var at: Array = down.get("at", [NAN, NAN])
		var placed: float = float(at[1]) if side % 2 == 0 else float(at[0])
		check(absf(placed - head) < 0.02, "%s: the higher room's way down stands where the way crosses, %.2f along the side: %.2f" % [said, head, placed])
	var tread: float = float(way["width"])
	var feet: Vector2 = clear_of(low, side, mine, 0.05, 0.3)
	var body: Vector2 = clear_of(low, side, mine, 0.05, 2.0) if not bool(facts.get("lower", false)) else clear_of(low, side, mine, 0.05, 1.4)
	var walker: float = 0.3
	check(feet.x <= head - tread * 0.5 + 0.001 and feet.y >= head + tread * 0.5 - 0.001,
		"%s: the opening holds the tread, %.2f wide at %.2f: clear %.2f to %.2f" % [said, tread, head, feet.x, feet.y])
	check(body.x <= head - walker + 0.001 and body.y >= head + walker - 0.001,
		"%s: and a walker 0.6 wide at %.2f: clear %.2f to %.2f" % [said, head, body.x, body.y])
	print("%s: %s, way at %.2f (tread %.2f), piece %.2f to %.2f, clear at the feet %.2f to %.2f, to head height %.2f to %.2f" % [said, piece, head,
		tread, took.x, took.y, feet.x, feet.y, body.x, body.y])
	# The rock the lower room built for the way, where it meets the side: within the wall's gap (not laid along the
	# face, where it runs the whole face).
	if not bool(way["on_face"]):
		var rock := AABB()
		var first: bool = true
		var built: Node = low.get_node_or_null("Ground/Ascent/Pieces/Way")
		if built != null:
			for node: Node in built.find_children("Rock*", "MeshInstance3D", true, false):
				var shape := node as MeshInstance3D
				var here: AABB = shape.global_transform * shape.get_aabb()
				rock = here if first else rock.merge(here)
				first = false
		check(not first, "%s: the lower room built the way's rock" % said)
		# In the walls' rock, and lit as they are: by its faces' own normals, some of them upright (under the sky they
		# all lean up to the sun, which under rock turned them from the lantern and left the rock near black).
		var ledge := built.get_node_or_null("Rock") as MeshInstance3D if built != null else null
		if ledge != null:
			var upright: int = 0
			for normal: Vector3 in (ledge.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL] as PackedVector3Array):
				upright += 1 if absf(normal.y) < 0.3 else 0
			check(apart(drawn_of(ledge.mesh, ledge.material_override), low.wall_rock(family)) < 0.004 and upright > 0,
				"%s: the stair's rock is the walls' rock %s, lit by its own normals (%d upright): %s" % [said, low.wall_rock(family), upright, drawn_of(ledge.mesh, ledge.material_override)])
		if not first:
			var a: float = along_of(low, side, rock.position)
			var b: float = along_of(low, side, rock.end)
			# Its talus spreads towards the room's middle; the steps themselves come up under the opening.
			check(minf(a, b) <= head - tread * 0.5 and maxf(a, b) >= head + tread * 0.5 and maxf(absf(a), absf(b)) <= 8.0,
				"%s: the stair's rock, %.2f to %.2f along the side, comes up under the opening's tread at %.2f" % [said, minf(a, b), maxf(a, b), head])
	# The walls: none in the opening, in either copy; one at the side's middle where the gap has left it.
	for copy: Array in [[low, side], [high, back]]:
		var blocked: Array[Vector2] = []
		var middle: bool = false
		var walls: Array[Vector2] = walls_of(copy[0], int(copy[1]))
		for wall: Vector2 in walls:
			if wall.y > feet.x + 0.05 and wall.x < feet.y - 0.05:
				blocked.append(wall)
			middle = middle or (wall.x < 0.0 and wall.y > 0.0)
		check(blocked.is_empty() and not walls.is_empty(), "%s: no wall stands in the opening (%s's copy): %s" % [said, (copy[0] as MapRoomView).id, blocked])
		if absf(head) > 3.0:
			check(middle, "%s: a wall stands at the side's middle, where the gap was (%s's copy)" % [said, (copy[0] as MapRoomView).id])
	window.free()

## One pair whose side wears a wall kit of its own: the gap holds a doorway in the same rock, not the way kit's piece
## (WayOpenings.doorway_piece()). The doorway stands where the way crosses, the same from both rooms, and no wall
## stands in its gap; the rock wall and the way's stairs are the rest of the side's checks (RoomSides.build_side()).
func check_doorway_pair(map: MapCatalogue, overlay: MapOverlay, lower: String, upper: String, side: int, piece: String, has_door: bool) -> void:
	var window: MapWindow = build_window(map, overlay, lower)
	var low: MapRoomView = window.views.get(lower)
	var high: MapRoomView = window.views.get(upper)
	check(low != null and high != null, "%s and %s are built" % [lower, upper])
	if low == null or high == null:
		window.free()
		return
	var said: String = "%s up to %s (%s)" % [lower, upper, Grid.SIDES[side]]
	var back: int = (side + 2) % 4
	var way: Dictionary = WayOpenings.way_between(map, lower, low.side_steps[side])
	var mine: MeshInstance3D = opening_in(low, side)
	var theirs: MeshInstance3D = opening_in(high, back)
	check(mine != null and theirs != null and str(mine.get_meta("way_piece", "")) == piece and str(theirs.get_meta("way_piece", "")) == piece,
		"%s: both rooms stand %s in the wall: %s, %s" % [said, piece, mine.get_meta("way_piece", "") if mine != null else "nothing",
			theirs.get_meta("way_piece", "") if theirs != null else "nothing"])
	if mine == null or theirs == null:
		window.free()
		return
	var mine_box: AABB = mine.global_transform * mine.mesh.get_aabb()
	var their_box: AABB = theirs.global_transform * theirs.mesh.get_aabb()
	check(mine_box.position.distance_to(their_box.position) < 0.01 and mine_box.end.distance_to(their_box.end) < 0.01,
		"%s: the two copies are one piece: %s | %s" % [said, mine_box, their_box])
	# Standing where the way does along the side, within it.
	var took: Vector2 = stretch_of(low, side, mine)
	var at: float = (took.x + took.y) * 0.5
	check(absf(at - float(way.get("along", 0.0))) < 0.1 and took.x >= -8.001 and took.y <= 8.001,
		"%s: the doorway stands where the way crosses, %.2f against %.2f (%.2f to %.2f)" % [said, at, float(way.get("along", 0.0)), took.x, took.y])
	# No wall stands in the doorway's clear opening (its box's edges may be overlapped by the wall's own overhang).
	var clear: float = float(CaveKit.opening(mine.mesh).get("half", 0.0))       # the piece's own opening, measured on it
	var blocked: Array[Vector2] = []
	for wall: Vector2 in walls_of(low, side):
		if wall.y > at - clear + 0.05 and wall.x < at + clear - 0.05:
			blocked.append(wall)
	check(blocked.is_empty(), "%s: no wall stands in the doorway's opening, %.2f wide at %.2f: %s" % [said, clear * 2.0, at, blocked])
	# A door the way's own exit names hangs in the doorway (the rocks over the Collapsed Mineshaft); a way with none
	# has no leaf. It is found by the way's own direction -- the one door state swings it by -- and by no side's, which
	# places where figures walk out by that side (Walker.walk_out_local()).
	var way_leaves: Array[MeshInstance3D] = WayLid.door_leaves(low, "up")
	var side_leaves: Array[MeshInstance3D] = WayLid.door_leaves(low, Grid.SIDES[side])
	check(way_leaves.size() == (1 if has_door else 0) and side_leaves.is_empty(),
		"%s: the doorway %s a door, found by the way's own direction and no side's: %d, %d" % [said,
			"hangs" if has_door else "has no", way_leaves.size(), side_leaves.size()])
	if has_door:
		var door := Door.of(way_leaves[0])
		check(door != null and not door.open and is_zero_approx(door.angle),
			"%s: it hangs shut, as a door does" % said)
		check(WayLid.set_door_open(low, "up", true, false), "%s: door state can swing it open" % said)
		check(door != null and door.open and absf(door.angle) > 0.5, "%s: swung open: %.2f" % [said, door.angle if door != null else 0.0])
		WayLid.set_door_open(low, "up", false, false)
		var their_leaves: Array[MeshInstance3D] = WayLid.door_leaves(high, "down")
		check(their_leaves.size() == 1 and Door.of(their_leaves[0]) != null,
			"%s: and the room beyond has the same door by its own direction" % said)
	window.free()

## Every wall kit hangs a leaf in its doorway (WallKitRule.hangs_leaf()): a way's door has no doorway of its own to
## swap for an open one (RoomDoors.door_arch() is a side's), so a kit whose doorway carried its own doors would leave
## a way's door that never opens. The elven kits did until 2026-10-08; they hang their own pair now.
func check_kits_hang_leaves() -> void:
	var none: Array[String] = []
	for kit: String in WallKitRule.KITS:
		if not WallKitRule.hangs_leaf(kit):
			none.append(kit)
	check(none.is_empty(), "every wall kit hangs a leaf a way's door can swing: %s" % [none])

func check_built() -> void:
	var laid: Array = laid_out()
	var map: MapCatalogue = laid[0]
	var overlay: MapOverlay = laid[1]
	var storey: float = Grid.LEVEL_HEIGHT
	check_pair(map, overlay, "300", "301", 2, "way_mouth", 2.3)
	check_pair(map, overlay, "310", "311", 1, "way_timber", storey)
	check_pair(map, overlay, "320", "321", 0, "way_mouth_wide", storey)
	check_pair(map, overlay, "330", "331", 3, "way_cleft", storey)
	check_pair(map, overlay, "340", "341", 2, "way_arch", 2.3)
	check_pair(map, overlay, "360", "361", 2, "way_mouth", 2.3, true)
	# The arch's backing is in the wall group itself, so that it fades with the wall.
	var hall: MapWindow = build_window(map, overlay, "340")
	var backing: MeshInstance3D = (hall.views["340"] as MapRoomView).wall_groups[2].get_node_or_null("WayBacking") as MeshInstance3D
	var arch: MeshInstance3D = opening_in(hall.views["340"], 2)
	check(backing != null and arch != null and backing.has_meta("opaque_material") and arch.has_meta("opaque_material") and backing.transform == arch.transform,
		"The arch and its backing are pieces of the wall group, and fade with it")
	hall.free()
	# A hidden door, Discovery mode on: the wall whole, no piece; found, the opening.
	map.discovery.enabled = true
	for id: String in ["350", "351"]:
		map.discovery.visited[id] = true
	var hidden: MapWindow = build_window(map, overlay, "350")
	var cave: MapRoomView = hidden.views.get("350")
	check(cave != null, "The cave with the hidden way is built")
	if cave != null:
		check(bool(WayOpenings.way_between(map, "350", cave.side_steps[2]).get("hidden", false)), "A way through a secret door not found is hidden")
		var covered: float = 0.0
		for wall: Vector2 in walls_of(cave, 2):
			covered += minf(wall.y, 8.0) - maxf(wall.x, -8.0)
		check(opening_in(cave, 2) == null and covered >= 15.9, "and its wall stands whole, with no piece in it: %.2f of 16 walled" % covered)
	hidden.free()
	map.discovery.secrets["350"] = {"up": true}
	var found: MapWindow = build_window(map, overlay, "350")
	cave = found.views.get("350")
	check(cave != null and opening_in(cave, 2) != null and str(opening_in(cave, 2).get_meta("way_piece", "")) == "way_mouth",
		"Found, the wall is opened where the way stands, the mouth in it")
	found.free()
	map.discovery.enabled = false
	map.discovery.secrets.clear()

# --- The user's two places -----------------------------------------------------------------------

func check_places(map_path: String) -> void:
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.layers())
	check(result.error.is_empty(), "The map loads: %s" % result.error)
	if not result.error.is_empty():
		return
	LayoutPipeline.commit(result)
	var map: MapCatalogue = result.catalogue
	# A column under rock is of the hall's own stone (the prop kind's `of_walls`, MapProps): Moria's White Colonnade
	# (37275), whose pillars stood near black between the pale ashlar (the off-screen pictures of 2026-10-08).
	if map.rooms.has("37275"):
		var hall: MapWindow = build_window(map, result.overlay, "37275")
		var colonnade: MapRoomView = hall.views.get("37275")
		var pillars: Array[Node] = colonnade.get_node("Props").find_children("*", "MeshInstance3D", true, false) if colonnade != null and colonnade.get_node_or_null("Props") != null else []
		check(not pillars.is_empty(), "The White Colonnade has its columns")
		for node: Node in pillars:
			var pillar := node as MeshInstance3D
			var stone: Color = colonnade.wall_rock(colonnade.masonry)
			# Since FIX.119 a column the words set out is the hall's own wall kit's pillar where the kit has one
			# (MapProps.own_pillar()), drawn by the kit's own material as its walls are: that is the hall's stone by
			# what it is. Any other model is held to the walls' colour, as before.
			var of_kit: bool = not colonnade.wall_kit.is_empty() and not CaveKit.kit_of(pillar.mesh).is_empty()
			var worn: Material = pillar.material_override if pillar.material_override != null else pillar.get_surface_override_material(0)
			var drawn: Color = drawn_of(pillar.mesh, worn)
			check((of_kit and brightness(drawn) > 0.3 and apart(drawn, stone) < 0.12) or (apart(drawn, stone) < 0.004 and brightness(stone) > 0.3),
				"A column of the White Colonnade comes out in the hall's stone %s: %s (the hall's own kit's pillar: %s)" % [stone, drawn, of_kit])
		hall.free()

# --- The way models ------------------------------------------------------------------------------

func check_models() -> void:
	var steps: Dictionary = NatureKit.entry_of("way_rock_cut_steps")
	var slope: Dictionary = NatureKit.entry_of("way_scree_slope")
	check(NatureKit.mesh("way_rock_cut_steps") != null and NatureKit.mesh("way_scree_slope") != null, "The steps and the slope are installed")
	for piece: String in ["way_rock_cut_steps", "way_scree_slope"]:
		var mesh: Mesh = NatureKit.mesh(piece)
		if mesh == null:
			continue
		var box: AABB = mesh.get_aabb()
		var entry: Dictionary = NatureKit.entry_of(piece)
		check(absf(box.size.x - float(entry["width"])) < 0.03 and absf(box.size.y - float(entry["height"])) < 0.03 and absf(box.size.z - float(entry["depth"])) < 0.03
			and absf(box.get_center().x) < 0.03 and absf(box.get_center().z) < 0.03 and absf(box.position.y) < 0.03,
			"%s is the size its entry says, centred, its foot at 0: %s" % [piece, box])
		# Rising towards -Z, as its entry says: the top of its far half over the top of its near half.
		var far: float = -INF
		var near: float = -INF
		var faces: PackedVector3Array = mesh.get_faces()
		for point: Vector3 in faces:
			if absf(point.x) < 0.4 and point.z < -1.5:
				far = maxf(far, point.y)
			if absf(point.x) < 0.4 and point.z > 1.5:
				near = maxf(near, point.y)
		check(far > near + 1.0, "%s rises towards -Z: %.2f at the far end, %.2f at the near" % [piece, far, near])
	check("way_rock_cut_steps" in NatureKit.way_pieces("stairs", "stone") and "way_scree_slope" in NatureKit.way_pieces("slope", "rock")
		and (steps.get("way", {}) as Dictionary).get("terrains", []) == ["TUNNEL", "CAVERN", "MOUNTAINS", "HILLS"],
		"The steps are a stone stair's model for caves and hills, the slope a rock slope's")
	# By the words first (a tagged ramp over an untagged one), but a natural slope never falls to the bare wedge: with no words of
	# loose rock the ramp stands all the same (FIX.290, the user at 3991: "Why are we using this brick, if we have better stairs?").
	var size := Vector2(2.4, 5.0)
	check(RoomWaysBuilder.pick_model(["way_scree_slope"], "slope", 4.6, size, "a slope of rubble leads up", "1|up") == "way_scree_slope"
		and RoomWaysBuilder.pick_model(["way_scree_slope"], "slope", 4.6, size, "a smooth slope leads up", "1|up") == "way_scree_slope",
		"The scree slope stands for a natural slope, by the words or not (no bare wedge)")
	var laid: Array = laid_out()
	var map: MapCatalogue = laid[0]
	var overlay: MapOverlay = laid[1]
	for row: Array in [["370", "way_rock_cut_steps", "stairs"], ["380", "way_scree_slope", "slope"], ["390", "way_scree_slope", "slope"]]:
		var window: MapWindow = build_window(map, overlay, str(row[0]))
		var view: MapRoomView = window.views.get(str(row[0]))
		check(view != null, "%s is built" % [row[0]])
		if view == null:
			window.free()
			continue
		var anchor: Dictionary = view.anchors.get("exit:up", {})
		check(str(anchor.get("way", "")) == str(row[2]) and not anchor.has("border"), "%s's way up is a %s inside the room: %s" % [row[0], row[2], anchor.get("way", "")])
		var models: Array[Node] = view.find_children("StairModel", "MeshInstance3D", true, false)
		if str(row[1]).is_empty():
			check(models.is_empty(), "%s keeps its built ramp: its words name no loose rock" % [row[0]])
			window.free()
			continue
		check(models.size() == 1 and (models[0] as MeshInstance3D).mesh == NatureKit.mesh(str(row[1])), "%s's way up is drawn by %s: %d models" % [row[0], row[1], models.size()])
		if models.size() == 1:
			var model := models[0] as MeshInstance3D
			# A model of stone or rock among a cave's walls is cut from their rock, as the built steps are.
			var family: String = "natural" if view.masonry == "natural" else "worked"
			var drawn: Material = model.get_surface_override_material(0)
			check(view.in_rock() and drawn != null and apart(drawn_of(model.mesh, drawn), view.wall_rock(family)) < 0.004,
				"%s: the model comes out in the walls' rock %s: %s" % [row[0], view.wall_rock(family), drawn_of(model.mesh, drawn) if drawn != null else Color.BLACK])
			var box: AABB = view.global_transform.affine_inverse() * (model.global_transform * model.mesh.get_aabb())
			var rect: Rect2 = RoomLayout.stairwell_rect("up", anchor)
			var reach: float = RoomWays.reach_of(anchor, "up")
			check(rect.grow(0.05).encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)) and absf(box.position.y) < 0.05 and absf(box.size.y - reach) < 0.05,
				"%s: the model fills the way's floor, %s, from the floor to its reach %.2f: %s" % [row[0], rect, reach, box])
		window.free()
