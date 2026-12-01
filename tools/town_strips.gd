extends SceneTree
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

# The cells of a town left partly unclaimed (TODO FIX.66), headless: the cells of a frame on storey 0 that rooms and
# footprints cover only in part -- a strip of a cell left unclaimed between them -- sampled 16 x 16 a cell. Rooms on a lifted band (upper storeys of miniatures)
# are left out.
#   ./run.sh --headless --no-header --script tools/town_strips.gd -- --map=$(tools/store_paths.py map) patch:mume:1685212 199 -20 234 10
# Prints PARTIAL lines and OVERLAP lines with their rectangles, then the two counts; exit 0 always (read the counts).
# Fornost (patch:mume:1685212) and Bree (patch:mume:15286448) gave 0 partial cells on 2026-10-04 after the 2.1b redo.
func _initialize() -> void:
	call_deferred("go")
func go() -> void:
	var args: Array = []
	var map_path: String = OS.get_environment("MUME_MAP")   # run.sh passes --map= from map.conf, which wins
	map_path = HeadlessWorld.argument("map", map_path)
	args.assign(HeadlessWorld.positional())
	var frame := StringName(str(args[0]))
	var x0 := int(args[1]); var y0 := int(args[2]); var x1 := int(args[3]); var y1 := int(args[4])
	var opts := LayoutPipeline.Options.new()
	opts.parallel = false
	var r: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, [] as Array[String], opts)
	LayoutPipeline.commit(r)
	var L: MapLayout = r.layout
	var rects: Array = []
	for id: String in L._rooms:
		if L.frame_of(id) != frame or L.storey_of(id) != 0 or absf(L.ground.band_lift(id)) > 0.01:
			continue
		var rect: Rect2 = L.rect_of(id)
		if rect.end.x < x0 - 1 or rect.position.x > x1 + 1 or rect.end.y < y0 - 1 or rect.position.y > y1 + 1:
			continue
		rects.append({"who": id, "rect": rect})
	for claim: Dictionary in SpaceNesting.claim_rects(L, frame):
		if int(claim["level"]) == 0:
			rects.append({"who": "space " + str(claim["space"]), "rect": claim["rect"]})
	var partial := 0
	for y in range(y1, y0 - 1, -1):
		for x in range(x0, x1 + 1):
			var cell := Rect2(Vector2(x - 0.5, y - 0.5), Vector2.ONE)
			var near: Array = []
			for entry: Dictionary in rects:
				if (entry["rect"] as Rect2).intersects(cell):
					near.append(entry)
			if near.is_empty():
				continue
			var hits := 0
			for sy in 16:
				for sx in 16:
					var p := Vector2(x - 0.5 + (sx + 0.5) / 16.0, y - 0.5 + (sy + 0.5) / 16.0)
					for entry: Dictionary in near:
						if (entry["rect"] as Rect2).has_point(p):
							hits += 1
							break
			if hits > 0 and hits < 256:
				partial += 1
				var who: Array = []
				for entry: Dictionary in near:
					var shared: Rect2 = (entry["rect"] as Rect2).intersection(cell)
					if shared.get_area() > 0.001:
						who.append("%s %s" % [entry["who"], shared])
				print("PARTIAL %d,%d covered %.2f by %s" % [x, y, hits / 256.0, ", ".join(PackedStringArray(who))])
	print("partial cells: ", partial)
	# Rectangles that overlap (not just touch): two rooms, a room and a footprint, two footprints. A footprint's own
	# rooms stand on it, so a room of a space is not counted against that space's footprint.
	var overlaps := 0
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			var a: Dictionary = rects[i]
			var b: Dictionary = rects[j]
			var shared: Rect2 = (a["rect"] as Rect2).intersection(b["rect"])
			if shared.get_area() <= 0.002:
				continue
			var wa := str(a["who"])
			var wb := str(b["who"])
			if wa.begins_with("space ") != wb.begins_with("space "):
				var room := wb if wa.begins_with("space ") else wa
				var space := StringName((wa if wa.begins_with("space ") else wb).substr(6))
				if SpaceNesting.within(L, L.space_of(room), space):
					continue
			if not wa.begins_with("space ") and not wb.begins_with("space ") and L.space_of(wa) == L.space_of(wb) \
					and str(L.space_of(wa)) != str(frame):
				# Two rooms of one miniature on different storeys share their rectangle.
				if L.storey_in_space(wa) != L.storey_in_space(wb):
					continue
			overlaps += 1
			print("OVERLAP %s and %s: %s" % [wa, wb, shared])
	print("overlaps: ", overlaps)
	quit(0)
