# ticket: FIX.301
extends SceneTree

# A census of the closed sides that carry a line of rock although the land beside them already falls away (the user at 8175 A
# Steep Slope, 2026-10-26: "There may be a natural fall, natural rock drop. I very often see that we underutilize this terrain
# trick"). The rim rule (RoomBorders.rim_rule()) reads the land's step only RIM_INSIDE 5 in and RIM_ACROSS 8 across a side, over
# stretches STEEP_SLOPE steep; a fall that starts further off the line is missed and the side keeps its rocks.
#
# Every room of the world's frame the land holds is built alone (MapRoomView.build_map_room()); for every side of it that carries
# pieces of a rock, lip, cairns or wall run (RoomBorders.RIM_ACCENTS, the room's own batches), the land's profile across the side
# is read at CLIFF_ALONG's five points from IN in to OUT across (a full cell), every DX, and at each point:
#   step   the most the land rises or falls over the profile (its highest less its lowest);
#   start  where the fall begins: from the end nearer the line, the first point SHARE of the step off it (from the cell line;
#          negative inside the room);
#   slope  how steep: the step over the run its middle (SHARE to 1 - SHARE of it) takes;
#   peak   its steepest PEAK_RUN stretch (rise over run);
# and the steep part (CliffSide.steep_part()) under the rule's variants (VARIANTS: how far across, how steep). A side "falls"
# where the step is CliffSide.LAND_STEP or more at CLIFF_POINTS of the points; its numbers are those of the CLIFF_POINTS-th largest step.
# The room(s) across, by terrain, or none. Headless, writes nothing.
#
#   tools/godot_slot.sh ./run.sh --headless --script tools/rim_reach_census.gd -- --map=$(tools/store_paths.py map)
#       [--room=ID ...]  (only those rooms, each side printed)  [--list=N]  (the N largest falls, default 30)

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const IN: float = 5.0
const OUT: float = 16.0
const DX: float = 0.5
const SHARE: float = 0.15
const PEAK_RUN: float = 2.0
## The rule's variants: name -> [how far in, how far across, how steep, the least step it closes by (0: CliffSide.LAND_STEP)].
const VARIANTS: Dictionary = {"today 5/8 @1.0": [5.0, 8.0, 1.0, 0.0], "8 across @0.5": [5.0, 8.0, 0.5, 0.0],
	"12 across @1.0": [5.0, 12.0, 1.0, 0.0], "16 across @1.0": [5.0, 16.0, 1.0, 0.0], "16 across @0.5": [5.0, 16.0, 0.5, 0.0],
	"8 @0.5 a storey": [5.0, 8.0, 0.5, Grid.LEVEL_HEIGHT], "8 @0.6 a storey": [5.0, 8.0, 0.6, Grid.LEVEL_HEIGHT],
	"today or 8 @0.5 a storey": [], "today or 8 @0.6 a storey": []}
const START_BINS: Array[float] = [0.0, 2.0, 4.0, 6.0, 8.0, 12.0, 16.0]
const SLOPE_BINS: Array[float] = [0.25, 0.5, 1.0, 1.5, 2.5]

var app: Node3D
var only: Array[String] = []
var listing: int = 30
var sides: int = 0
var by_accent: Dictionary = {}
var falls: Array[Dictionary] = []
var partial: int = 0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for from_command_line: String in HeadlessWorld.values("room"):
		only.append(from_command_line)
	listing = int(HeadlessWorld.argument("list", str(listing)))
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	for i: int in range(3):
		await process_frame
	app.startup_watch.begin_load(HeadlessWorld.require(), HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	for i: int in range(3):
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var ids: Array = catalogue.rooms.keys() if only.is_empty() else only
	ids.sort()
	var built: int = 0
	for key: Variant in ids:
		var id: String = str(key)
		if layout.frame_of(id) != MapLayout.WORLD or not layout.ground.land_holds(id):
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, app.overlay, id)
		if view.surfaced:
			census_view(catalogue, view)
		view.free()
		built += 1
		if built % 2000 == 0:
			print("RX ... %d rooms built, %d falls so far" % [built, falls.size()])
	print("RX %d rooms built" % built)
	report()
	quit(0)

## Each side of `view` carrying its own rock, lip, cairns or wall pieces: its land's profile out to a cell.
func census_view(catalogue: MapCatalogue, view: MapRoomView) -> void:
	var runs: Dictionary = {}
	for piece: Dictionary in BarrierBatch.pieces_under(view):
		var side: int = int(piece["side"])
		var accent: String = str(piece["accent"])
		if not bool(piece["own"]) or side < 0 or side > 3 or not accent in RoomBorders.RIM_ACCENTS:
			continue
		var run: Dictionary = runs.get(side, {})
		run[accent] = int(run.get(accent, 0)) + 1
		runs[side] = run
	var ground: Callable = Placement.view_ground(view)
	# why the rim rule did not read a side (RoomBorders.build_land_border()): a way leaves by it, the words' scree, a named wall
	if view.room_build == null:
		view.room_build = RoomBuild.new(catalogue, app.overlay)
	var ways: Array = TerrainPlacing.open_sides_of(catalogue, view.id, DiscoveryPolicy.of(catalogue))
	for side: int in runs:
		sides += 1
		var run: Dictionary = runs[side]
		var accent: String = main_accent(run)
		by_accent[accent] = int(by_accent.get(accent, 0)) + 1
		var normal: Vector3 = view.normals[side]
		var line: Vector3 = normal * Grid.SIZE * 0.5
		var least: float = CliffSide.LAND_STEP * CliffSide.land_scale(catalogue, view.id)
		var rim: Dictionary = RoomBorders.rim_rule(ground, line, normal, least)
		var points: Array[Dictionary] = []
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		for along: float in CliffSide.CLIFF_ALONG:
			points.append(read_point(ground, line + tangent * along, normal))
		points.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["step"]) > float(b["step"]))
		var held: Dictionary = points[CliffSide.CLIFF_POINTS - 1]
		var skipped: String = "opening" if side < ways.size() and bool(ways[side]) else "scree" if RoomBorders.boulder_slope(view, side,
			"rock") else "named wall" if RoomBorders.named_wall(view, side, "rock") else ""
		var stepped: int = points.filter(func(p: Dictionary) -> bool: return float(p["step"]) >= least).size()
		if not only.is_empty():
			print("RX %s %s %s %s close %.1f rim %s steps %s skipped %s" % [view.id, Grid.SIDES[side], view.terrain, str(run), least,
				str(rim["closed"]), str(rim["steps"]), skipped])
			for p: Dictionary in points:
				print("RX    step %5.1f %s start %5.1f slope %4.2f peak %4.2f %s" % [float(p["step"]), "fall" if bool(p["fall"]) else "rise",
					float(p["start"]), float(p["slope"]), float(p["peak"]), str(p["variants"])])
				print("RX      profile from %.0f in, every 2: %s" % [IN, str(p["profile"])])
		if stepped < CliffSide.CLIFF_POINTS:
			if stepped > 0:
				partial += 1
			continue
		var closes: Dictionary = {}
		for name: String in VARIANTS:
			if (VARIANTS[name] as Array).is_empty():
				continue
			var count: int = 0
			for p: Dictionary in points:
				if float((p["variants"] as Dictionary)[name]) > maxf(least, float(VARIANTS[name][3])):
					count += 1
			closes[name] = count >= CliffSide.CLIFF_POINTS
		# a point closed by either reading: today's, or the gentler one over a storey at least
		for slope: String in ["0.5", "0.6"]:
			var either: int = 0
			for p: Dictionary in points:
				var read: Dictionary = p["variants"]
				if float(read["today 5/8 @1.0"]) > least or float(read["8 @%s a storey" % slope]) > maxf(least, Grid.LEVEL_HEIGHT):
					either += 1
			closes["today or 8 @%s a storey" % slope] = either >= CliffSide.CLIFF_POINTS
		falls.append({"id": view.id, "side": side, "terrain": view.terrain, "accent": accent, "pieces": run, "least": least,
			"step": float(held["step"]), "fall": bool(held["fall"]), "start": median(points, "start", least),
			"slope": median(points, "slope", least), "peak": median(points, "peak", least), "closes": closes, "rim_open": (rim["open"] as Array).size(),
			"skipped": skipped, "across": ",".join(RoomBorders.rooms_across(view, side, catalogue).map(func(o: Variant) -> String:
				return PlaceFloor.terrain_of(catalogue, str(o)))) if not RoomBorders.rooms_across(view, side, catalogue).is_empty() else "none"})

## The land's profile across the side at `at` (on the cell line), `normal` outward: see the head.
func read_point(ground: Callable, at: Vector3, normal: Vector3) -> Dictionary:
	var count: int = int(round((IN + OUT) / DX))
	var heights := PackedFloat32Array()
	for i: int in range(count + 1):
		heights.append(float(ground.call(at + normal * (-IN + i * DX))))
	var low: int = 0
	var high: int = 0
	for i: int in range(heights.size()):
		if heights[i] < heights[low]:
			low = i
		if heights[i] > heights[high]:
			high = i
	var step: float = heights[high] - heights[low]
	# the fall runs from the end nearer the line (the higher end where the across is lower: a fall; else a rise)
	var near: int = mini(low, high)
	var far: int = maxi(low, high)
	var fall: bool = high < low
	var from: float = heights[near]
	var start: int = near
	var finish: int = far
	for i: int in range(near, far + 1):
		if absf(heights[i] - from) >= SHARE * step:
			start = i
			break
	for i: int in range(near, far + 1):
		if absf(heights[i] - from) >= (1.0 - SHARE) * step:
			finish = i
			break
	var middle: float = maxf(DX, (finish - start) * DX)
	var span: int = int(round(PEAK_RUN / DX))
	var peak: float = 0.0
	for i: int in range(near, maxi(near, far - span) + 1):
		peak = maxf(peak, absf(heights[mini(i + span, heights.size() - 1)] - heights[i]) / PEAK_RUN)
	var shown: Array[String] = []
	for i: int in range(0, heights.size(), 4):
		shown.append("%.1f" % (heights[i] - heights[int(IN / DX)]))
	var variants: Dictionary = {}
	for name: String in VARIANTS:
		var spec: Array = VARIANTS[name]
		if spec.is_empty():
			continue
		variants[name] = steep(ground, at - normal * float(spec[0]), at + normal * float(spec[1]), float(spec[2]))
	return {"step": step, "fall": fall, "start": -IN + start * DX, "slope": (1.0 - 2.0 * SHARE) * step / middle, "peak": peak,
		"variants": variants, "profile": " ".join(shown)}

## CliffSide.steep_part() at a steepness of `slope`.
static func steep(ground: Callable, from: Vector3, to: Vector3, slope: float) -> float:
	var length: float = from.distance_to(to)
	var count: int = maxi(1, ceili(length / CliffSide.STEEP_DX))
	var dx: float = length / count
	var rise: float = 0.0
	var fall: float = 0.0
	var last: float = float(ground.call(from))
	for i: int in range(1, count + 1):
		var h: float = float(ground.call(from.lerp(to, float(i) / count)))
		var dh: float = h - last
		if absf(dh) >= slope * dx:
			if dh > 0.0:
				rise += dh
			else:
				fall -= dh
		last = h
	return maxf(rise, fall)

static func main_accent(run: Dictionary) -> String:
	var best: String = ""
	for accent: String in run:
		if best.is_empty() or int(run[accent]) > int(run[best]):
			best = accent
	return best

## The median of `key` over the points that step by `least` at least.
static func median(points: Array[Dictionary], key: String, least: float) -> float:
	var values: Array[float] = []
	for p: Dictionary in points:
		if float(p["step"]) >= least:
			values.append(float(p[key]))
	values.sort()
	return values[values.size() / 2] if not values.is_empty() else NAN

static func bin_of(value: float, bins: Array[float]) -> String:
	if value < bins[0]:
		return "< %.2f" % bins[0]
	for i: int in range(1, bins.size()):
		if value < bins[i]:
			return "%.2f-%.2f" % [bins[i - 1], bins[i]]
	return ">= %.2f" % bins[bins.size() - 1]

func tally(key: String, bins: Array[float]) -> void:
	var table: Dictionary = {}
	for f: Dictionary in falls:
		var bin: String = bin_of(float(f[key]), bins)
		table[bin] = int(table.get(bin, 0)) + 1
	var order: Array[String] = ["< %.2f" % bins[0]]
	for i: int in range(1, bins.size()):
		order.append("%.2f-%.2f" % [bins[i - 1], bins[i]])
	order.append(">= %.2f" % bins[bins.size() - 1])
	for bin: String in order:
		if table.has(bin):
			print("RX   %-10s %5d" % [bin, int(table[bin])])

func report() -> void:
	print("RX closed sides with a rock/lip/cairns/wall run: %d %s" % [sides, str(by_accent)])
	print("RX of them the land steps by CliffSide.LAND_STEP within %.0f in and %.0f across at %d of 5 points: %d (at 1-%d points: %d)" % [IN,
		OUT, CliffSide.CLIFF_POINTS, falls.size(), CliffSide.CLIFF_POINTS - 1, partial])
	var skips: Dictionary = {}
	for f: Dictionary in falls:
		var why: String = str(f["skipped"]) if not str(f["skipped"]).is_empty() else "read by the rim rule"
		var row: Array = skips.get(why, [0, 0])
		row[0] += 1
		if bool((f["closes"] as Dictionary)["today 5/8 @1.0"]):
			row[1] += 1
		skips[why] = row
	print("RX   by whether the rim rule read the side: [sides, of them today's reading would close] %s" % str(skips))
	for f: Dictionary in falls:
		if not str(f["skipped"]).is_empty():
			print("RXSKIP %s %s %s %s %.1f %s" % [f["id"], Grid.SIDES[int(f["side"])], f["terrain"], f["accent"], float(f["step"]), f["skipped"]])
	falls = falls.filter(func(f: Dictionary) -> bool: return str(f["skipped"]).is_empty())
	print("RX the rest are the rule's own: %d sides" % falls.size())
	var falling: int = falls.filter(func(f: Dictionary) -> bool: return bool(f["fall"])).size()
	print("RX   falling away across %d, rising across %d" % [falling, falls.size() - falling])
	print("RX by where the fall starts (from the cell line, across; median of the stepping points)")
	tally("start", START_BINS)
	print("RX by how steep (rise over run of its middle %.0f%%)" % (100.0 - 200.0 * SHARE))
	tally("slope", SLOPE_BINS)
	print("RX by its steepest %.0f-unit stretch" % PEAK_RUN)
	tally("peak", SLOPE_BINS)
	print("RX by terrain")
	var terrains: Dictionary = {}
	for f: Dictionary in falls:
		terrains[f["terrain"]] = int(terrains.get(f["terrain"], 0)) + 1
	var names: Array = terrains.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return int(terrains[a]) > int(terrains[b]))
	for t: String in names:
		print("RX   %-12s %5d" % [t, int(terrains[t])])
	print("RX by accent")
	var accents: Dictionary = {}
	for f: Dictionary in falls:
		accents[f["accent"]] = int(accents.get(f["accent"], 0)) + 1
	print("RX   %s" % str(accents))
	print("RX start x slope (rows start, columns slope)")
	var head: String = "RX   %-10s" % ""
	var slope_order: Array[String] = ["< %.2f" % SLOPE_BINS[0]]
	for i: int in range(1, SLOPE_BINS.size()):
		slope_order.append("%.2f-%.2f" % [SLOPE_BINS[i - 1], SLOPE_BINS[i]])
	slope_order.append(">= %.2f" % SLOPE_BINS[SLOPE_BINS.size() - 1])
	for s: String in slope_order:
		head += " %11s" % s
	print(head)
	var start_order: Array[String] = ["< %.2f" % START_BINS[0]]
	for i: int in range(1, START_BINS.size()):
		start_order.append("%.2f-%.2f" % [START_BINS[i - 1], START_BINS[i]])
	start_order.append(">= %.2f" % START_BINS[START_BINS.size() - 1])
	for r: String in start_order:
		var line: String = "RX   %-10s" % r
		for s: String in slope_order:
			line += " %11d" % falls.filter(func(f: Dictionary) -> bool:
				return bin_of(float(f["start"]), START_BINS) == r and bin_of(float(f["slope"]), SLOPE_BINS) == s).size()
		print(line)
	print("RX the rule's variants: of these falls, sides each would close (and of them with a middle slope under 1.0: walkable-looking)")
	for name: String in VARIANTS:
		var closed: Array = falls.filter(func(f: Dictionary) -> bool: return bool((f["closes"] as Dictionary)[name]))
		var soft: int = closed.filter(func(f: Dictionary) -> bool: return float(f["slope"]) < 1.0).size()
		print("RX   %-16s %5d  (soft %d)" % [name, closed.size(), soft])
	falls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["step"]) > float(b["step"]))
	print("RX the %d largest: room side terrain accent step way start slope peak closes-at-16@1.0 closes-at-16@0.5 pieces" % listing)
	for i: int in range(mini(listing, falls.size())):
		var f: Dictionary = falls[i]
		print("RX   %7s %-5s %-10s %-6s %5.1f %s %5.1f %4.2f %4.2f %-5s %-5s %s" % [f["id"], Grid.SIDES[int(f["side"])], f["terrain"],
			f["accent"], float(f["step"]), "fall" if bool(f["fall"]) else "rise", float(f["start"]), float(f["slope"]), float(f["peak"]),
			str((f["closes"] as Dictionary)["16 across @1.0"]), str((f["closes"] as Dictionary)["16 across @0.5"]), str(f["pieces"])])
	print("RX all falls (id side terrain accent step way start slope peak closes per variant)")
	for f: Dictionary in falls:
		var closes: Array[String] = []
		for name: String in VARIANTS:
			closes.append("1" if bool((f["closes"] as Dictionary)[name]) else "0")
		print("RXALL %s %s %s %s %.1f %s %.1f %.2f %.2f %s %s" % [f["id"], Grid.SIDES[int(f["side"])], f["terrain"], f["accent"],
			float(f["step"]), "fall" if bool(f["fall"]) else "rise", float(f["start"]), float(f["slope"]), float(f["peak"]), "".join(closes),
			f["across"]])
	print("RX done")
