class_name RegionRock
extends RefCounted
# The regions' rock (FEAT.91 package 14, "Mountains by region"; out of WorldTerrain, which hands the image to its land's rings).
# A region's `land` (data/overlays/regions.json, MapOverlay.land_of()) says how its rock looks: the Misty Mountains' grey granite,
# the Redhorn's red stone, Emyn-nu-Fuin's black mossy rock. The land shader reads it per cell (world_region_rock): the region's rock
# colour where the mountains' and hills' rooms of the world say one, carried out over the land round them and easing into the
# palette's rock with the distance, so no region's edge follows a cell's line (the shader wobbles the read as well).

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

## How far from a hill or mountain room of a region its rock is carried, in cells: whole within REGION_WHOLE, the palette's rock by
## REGION_REACH.
const REGION_WHOLE: float = 2.0
const REGION_REACH: int = 6
## The terrains whose rooms carry their region's rock out over the land.
const REGION_ROCK_TERRAINS: Array[String] = ["MOUNTAINS", "HILLS"]

## The regions' rock over `loaded`'s box, one texel a cell (RGBA8): rgb the rock's colour (sRGB) and a the strata's dip over 2
## (0.5 the dip everywhere else), the palette's rock (`rock`) and dip where no region says. A named range's mass (`ranges`, rock_ranges():
## the cells of its summits) is its area's `land` whole, whatever rooms stand on it; each hill or mountain room of the world elsewhere
## carries its region's `land` out over the cells round it; the nearest of them all wins (a breadth-first walk from all of them at
## once, REGION_REACH cells at most), eased into the palette's by the distance. The shader takes the region's paler rock as the
## palette's paler rock to its rock. Null where no region says anything (the shader then reads none). `ranges` null: the shipped ones.
static func region_rock_image(catalogue: MapCatalogue, overlay: MapOverlay, loaded: WorldSurfaceScript, rock: Color, ranges: Variant = null,
		on_layout: MapLayout = null) -> Image:
	if catalogue == null or overlay == null or loaded == null:
		return null
	if ranges == null:
		ranges = rock_ranges()
	var wide: int = loaded.width
	var deep: int = loaded.height
	var layout: MapLayout = on_layout if on_layout != null else catalogue.layout
	# Each land said, once: its rock and its dip.
	var lands: Array[Vector4] = [Vector4(rock.r, rock.g, rock.b, 0.5)]
	var land_index: Dictionary[String, int] = {}
	var owner := PackedInt32Array()
	owner.resize(wide * deep)
	owner.fill(-1)
	var distance := PackedByteArray()
	distance.resize(wide * deep)
	var queue := PackedInt32Array()
	var said: bool = false
	# A named range first (MAPEDIT.162/330, the user 2026-11-12: "One rock tone should cover the whole mountain"): every cell of its
	# summits is its area's land, so its mass is one rock to its edges, never the valley's under the rooms at its foot.
	for range_: Dictionary in ranges:
		var land: Dictionary = overlay.land_of_area(str(range_.get("area", "")))
		if not land.has("rock"):
			continue
		var key: String = "%s|%s" % [land.get("rock", ""), land.get("strata_dip", "")]
		if not land_index.has(key):
			var own: Color = Color.html(str(land["rock"]))
			land_index[key] = lands.size()
			lands.append(Vector4(own.r, own.g, own.b, clampf(float(land.get("strata_dip", 1.0)) * 0.5, 0.0, 1.0)))
		said = true
		for here: int in range_cells(range_.get("summits", []), loaded.west, loaded.north, wide, deep):
			if owner[here] < 0:
				owner[here] = land_index[key]
				queue.append(here)
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or not catalogue.field(id, "terrain", "") in REGION_ROCK_TERRAINS or layout.deathtrap(id):
			continue
		var cell: Vector3i = layout.cell_of(id)
		var at := Vector2i(cell.x - loaded.west, loaded.north - cell.y)
		if cell.z != 0 or at.x < 0 or at.y < 0 or at.x >= wide or at.y >= deep or owner[at.y * wide + at.x] >= 0:
			continue
		var land: Dictionary = overlay.land_of(catalogue, id)
		var key: String = "%s|%s" % [land.get("rock", ""), land.get("strata_dip", "")]
		if not land_index.has(key):
			var own: Color = Color.html(str(land["rock"])) if land.has("rock") else rock
			land_index[key] = lands.size()
			lands.append(Vector4(own.r, own.g, own.b, clampf(float(land.get("strata_dip", 1.0)) * 0.5, 0.0, 1.0)))
			said = said or land.has("rock") or land.has("strata_dip")
		owner[at.y * wide + at.x] = land_index[key]
		queue.append(at.y * wide + at.x)
	# The hand's spots of rock that reach the box.
	var spots: Array[Dictionary] = rock_spots().filter(func(spot: Dictionary) -> bool:
		var reach: float = float(spot["reach"])
		return float(spot["at"][0]) + reach >= loaded.west and float(spot["at"][0]) - reach <= loaded.west + wide \
			and float(spot["at"][1]) - reach <= loaded.north and float(spot["at"][1]) + reach >= loaded.north - deep)
	if not said and spots.is_empty():
		return null
	# Outward from every room at once: each cell the nearest room's land, at its distance (8 neighbours, REGION_REACH at most).
	var head: int = 0
	while head < queue.size():
		var here: int = queue[head]
		head += 1
		var step: int = distance[here]
		if step >= REGION_REACH:
			continue
		var x: int = here % wide
		var y: int = here / wide
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var nx: int = x + dx
				var ny: int = y + dy
				if (dx == 0 and dy == 0) or nx < 0 or ny < 0 or nx >= wide or ny >= deep:
					continue
				var there: int = ny * wide + nx
				if owner[there] >= 0:
					continue
				owner[there] = owner[here]
				distance[there] = step + 1
				queue.append(there)
	# The palette's rock everywhere, then the cells the walk reached (the only ones a region can colour).
	var neutral: Vector4 = lands[0]
	var image := Image.create(wide, deep, false, Image.FORMAT_RGBA8)
	image.fill(Color(neutral.x, neutral.y, neutral.z, neutral.w))
	for here: int in queue:
		if owner[here] <= 0:
			continue
		var weight: float = 1.0 - smoothstep(REGION_WHOLE, float(REGION_REACH), float(distance[here]))
		var value: Vector4 = neutral.lerp(lands[owner[here]], weight)
		image.set_pixel(here % wide, here / wide, Color(value.x, value.y, value.z, value.w))
	paint_spots(image, loaded.west, loaded.north, spots)
	return image

## The texels (y * wide + x of a box whose first column is the cell `west`, its first row `north`) of a range's summits (`summits`:
## [{"at": [x, y] cells of the world's frame, "radius": cells}]): every cell whose middle lies within a summit's radius. Pure.
static func range_cells(summits: Array, west: int, north: int, wide: int, deep: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var seen: Dictionary[int, bool] = {}
	for summit: Variant in summits:
		if not summit is Dictionary or not (summit as Dictionary).get("at") is Array:
			continue
		var centre := Vector2(float(summit["at"][0]), float(summit["at"][1]))
		var radius: float = float((summit as Dictionary).get("radius", 0.0))
		for cy: int in range(floori(centre.y - radius), ceili(centre.y + radius) + 1):
			for cx: int in range(floori(centre.x - radius), ceili(centre.x + radius) + 1):
				var x: int = cx - west
				var y: int = north - cy
				if x < 0 or y < 0 or x >= wide or y >= deep or Vector2(cx, cy).distance_to(centre) > radius or seen.has(y * wide + x):
					continue
				seen[y * wide + x] = true
				out.append(y * wide + x)
	return out

## The named ranges' masses (ROCK_HAND `ranges`: {"area", "summits" (the hand's summit ids, data/overlays/land_hand.json), "reason",
## "author", "made"}): [{"area", "summits": [{"at", "radius"}]}], the summits as land_hand.json places them; a range with no reason,
## author or date, or no summit found, is left out. Read each time (once a land's load). The bake does not read `ranges`.
const LAND_HAND: String = "res://data/overlays/land_hand.json"

static func rock_ranges() -> Array[Dictionary]:
	var ranges: Array[Dictionary] = []
	var read: Variant = JsonFile.read_if_exists(ROCK_HAND)
	if not read is Dictionary or not (read as Dictionary).get("ranges") is Array:
		return ranges
	var land: Variant = JsonFile.read_if_exists(LAND_HAND)
	var summits: Dictionary[String, Dictionary] = {}
	if land is Dictionary and (land as Dictionary).get("summits") is Array:
		for summit: Variant in land["summits"]:
			if summit is Dictionary and (summit as Dictionary).get("at") is Array and (summit["at"] as Array).size() == 2:
				summits[str(summit.get("id", ""))] = {"at": summit["at"], "radius": float(summit.get("radius", 1.5))}
	for range_: Variant in read["ranges"]:
		if not range_ is Dictionary or str(range_.get("area", "")).is_empty() or not range_.get("summits") is Array \
				or str(range_.get("reason", "")).is_empty() or str(range_.get("author", "")).is_empty() or str(range_.get("made", "")).is_empty():
			continue
		var mass: Array[Dictionary] = []
		for id: Variant in range_["summits"]:
			if summits.has(str(id)):
				mass.append(summits[str(id)])
		if not mass.is_empty():
			ranges.append({"area": str(range_["area"]), "summits": mass})
	return ranges

## The hand's spots of rock (ROCK_HAND, `spots`): [{"id", "at" ([x, y] cells of the world's frame), "rock" (a colour), "whole" and
## "reach" (cells), "reason", "author", "made"}], those with a reason, an author and a date; read each time (once a land's load).
const ROCK_HAND: String = "res://data/overlays/rock_hand.json"

static func rock_spots() -> Array[Dictionary]:
	var spots: Array[Dictionary] = []
	var read: Variant = JsonFile.read_if_exists(ROCK_HAND)
	if read is Dictionary and (read as Dictionary).get("spots") is Array:
		for spot: Variant in read["spots"]:
			if valid_spot(spot):
				spots.append(spot)
	return spots

## Whether `spot` is a hand's spot of rock rock_spots() takes. Pure.
static func valid_spot(spot: Variant) -> bool:
	if not spot is Dictionary:
		return false
	var at: Variant = spot.get("at")
	return at is Array and (at as Array).size() == 2 and str(spot.get("rock", "")) != "" and Color.html_is_valid(str(spot["rock"])) \
		and float(spot.get("reach", 0.0)) > float(spot.get("whole", 0.0)) and float(spot.get("whole", -1.0)) >= 0.0 \
		and not str(spot.get("reason", "")).is_empty() and not str(spot.get("author", "")).is_empty() and not str(spot.get("made", "")).is_empty()

## Lays the hand's spots of rock over the regions' rock (`image`, one texel a cell, its first column the cell `west`, its first row
## `north`): each spot's rock whole within `whole` cells of its middle, easing into the rock there by `reach` (MAPEDIT.149: the
## mountain south of the Redhorn Pass greying toward Moria's West-gate, the gate's own granite round the gate). The dip stays. Pure.
static func paint_spots(image: Image, west: int, north: int, spots: Array[Dictionary]) -> void:
	for spot: Dictionary in spots:
		var centre := Vector2(float(spot["at"][0]), float(spot["at"][1]))
		var whole: float = float(spot["whole"])
		var reach: float = float(spot["reach"])
		var own: Color = Color.html(str(spot["rock"]))
		for y: int in range(maxi(0, north - ceili(centre.y + reach)), mini(image.get_height(), north - floori(centre.y - reach) + 1)):
			for x: int in range(maxi(0, floori(centre.x - reach) - west), mini(image.get_width(), ceili(centre.x + reach) - west + 1)):
				var weight: float = 1.0 - smoothstep(whole, reach, Vector2(float(west + x), float(north - y)).distance_to(centre))
				if weight <= 0.0:
					continue
				var was: Color = image.get_pixel(x, y)
				var now: Color = was.lerp(own, weight)
				now.a = was.a
				image.set_pixel(x, y, now)
