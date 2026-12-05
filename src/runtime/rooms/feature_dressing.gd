class_name FeatureDressing
extends RefCounted

# The feature catalogue's dressing drawn on the land (docs/tasks/archive/height-field/features.md, "How a client drawer would use it";
# the user, 2026-10-20: the map enriched with what the words describe, more in the mountains): the boulders, boulder fields,
# scree, outcrops, spires, ruined walls, standing stones, thickets and lone trees a room's `layer: dressing` entries name, and
# where the room has a cliff face on that side, its overhang or arch (not cave mouths: KINDS). Read through MapOverlay.features() (the
# generated data/world/features.json.gz, FeatureLayer); nothing here reads words.
#
# The rules, each from the design note:
# - Never on a stand area or a walk: every piece goes through TerrainDressing's placing rules (add(), fits(): the active
#   area, its ways and the room's roads; RoomExits.in_stairwell()) and then TerrainDressing.lay_groups()' keep-outs (a miniature's
#   buildings, a cliff's cut floor), as the terrain's own scatter does.
# - `side` puts it in the band along that side (beyond the active area), `here` anywhere the room's border draw allows.
# - Stable per room: every random choice from the entry's `seed`.
# - Density by terrain class: the words say what, the class how many (COUNTS).
# - Skipped: doors and secret exits (other systems draw them), `trust: doubted`, `prop_drawn` (the props layer draws them),
#   a side the readings' side kinds draw as a band (SideKindBands, the sea cliffs) or a waterfall falls over, and `needs_face`
#   kinds where the room has no cliff face to set them against (they never float), and the boulders, boulder fields and scree of a
#   room in a hand's massif (OFF_MASSIFS: its land's cut faces are the rock).
# - Discovery: a room not drawn builds nothing (MapCatalogue.drawn()).
# On as shipped (wanted()); Game > Settings > Graphics > Land features turns it off, INDEMMA_FEATURE_DRESSING=1|0 for one run.

const ENV: String = "INDEMMA_FEATURE_DRESSING"
## The batches' names start so (TerrainDressing.lay_groups()), and the room keeps what was drawn under DRAWN.
const BATCH_PREFIX: String = "Feature_"
const DRAWN: StringName = &"feature_dressing"

## The kinds this drawer draws. Doors and secret exits are the doors' and the hidden exits'.
## Not cave mouths (2026-10-21): one an exit names is the cave's own entrance, which the doors and the cave rule draw (112045's
## Dry Cave), and one only the words name has no fitting model yet (docs/current/assets-and-models.md, "The things database"): the cave
## kit's brow alone floated over open ground.
const KINDS: Array[String] = ["boulder", "boulder_field", "scree", "outcrop", "spire", "ruined_wall", "standing_stones",
	"thicket", "lone_tree", "overhang", "arch"]
## How many pieces a kind takes by the room's terrain class, [least, most]: the words say what, the class how many.
## Others take DEFAULT_COUNTS.
const COUNTS: Dictionary = {
	"boulder": {"MOUNTAINS": [3, 7], "HILLS": [2, 4], "": [1, 3]},
	"boulder_field": {"MOUNTAINS": [6, 10], "HILLS": [4, 7], "": [3, 5]},
	"scree": {"MOUNTAINS": [12, 18], "HILLS": [8, 12], "": [5, 8]},
	"outcrop": {"MOUNTAINS": [2, 3], "HILLS": [1, 2], "": [1, 1]},
	"standing_stones": {"": [3, 5]},
	"thicket": {"FOREST": [6, 9], "BRUSH": [6, 9], "": [4, 6]},
	"ruined_wall": {"": [3, 5]},
}
const DEFAULT_COUNTS: Array = [1, 1]
## Scree lies on slopes: drawn in these terrains, elsewhere only on a room whose ground is shaped (relief).
const SLOPES: Array[String] = ["MOUNTAINS", "HILLS"]
## Where a side's pieces stand: this far from the middle toward the side (units, the room -8..8).
const SIDE_BAND: Vector2 = Vector2(4.4, 7.3)
## How far out a piece against a cliff face stands.
const FACE_OUT: float = 6.6
## The kinds left off a hand's massif (GroundHeight.massif_style(), FEAT.71): its tops and faces are the land's own rock (the user at
## 8237 Trail over a Mountain Top: "There is no need to add boulders").
const OFF_MASSIFS: Array[String] = ["boulder", "boulder_field", "scree"]
## A face: the ground beyond a side this much higher (or lower, for an arch) than inside it, read from FACE_SAMPLE.x to
## FACE_SAMPLE.y out from the middle, at the middle of the side and FACE_ALONG either way along it.
const FACE_RISE: float = 2.0
const FACE_SAMPLE: Vector2 = Vector2(5.0, 10.5)
const FACE_ALONG: float = 4.0
## Draws for a place that fits before a piece is given up.
const TRIES: int = 6
## The compass sides as room-local directions (Grid.SIDES' order and the diagonals): north is -z, east +x.
const DIRECTIONS: Dictionary = {
	"west": Vector2(-1, 0), "north": Vector2(0, -1), "east": Vector2(1, 0), "south": Vector2(0, 1),
	"northwest": Vector2(-1, -1), "northeast": Vector2(1, -1), "southeast": Vector2(1, 1), "southwest": Vector2(-1, 1),
}

## Whether rooms built from now on draw the dressing: INDEMMA_FEATURE_DRESSING=1|0 wins, then the Graphics row.
static func wanted() -> bool:
	var asked: String = OS.get_environment(ENV)
	if asked == "1" or asked == "0":
		return asked == "1"
	return GraphicsSettings.live_land_features()

## The room's entries this drawer draws, in the catalogue's order, the rules above applied (not yet the placing rules).
static func entries_for(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Array[Dictionary]:
	var chosen: Array[Dictionary] = []
	if overlay == null or catalogue == null or not catalogue.rooms.has(room.id) or not catalogue.drawn(room.id):
		return chosen
	var layer: FeatureLayer = overlay.features()
	if not layer.loaded:
		return chosen
	var entries: Array = layer.entries_of(OverlayKeys.stable_key(catalogue, room.id))
	if entries.is_empty():
		return chosen
	var patch: Dictionary = overlay.resolve(catalogue, room.id)
	var banded: Dictionary = patch.get("side_kinds", {}) if patch.get("side_kinds") is Dictionary else {}
	var fall: Variant = patch.get("waterfall")
	var fall_side: String = str((fall as Dictionary).get("side", "")) if fall is Dictionary else "-"
	var massif: bool = catalogue.layout != null and catalogue.layout.ground != null and not catalogue.layout.ground.massif_style(room.id).is_empty()
	for value: Variant in entries:
		if not value is Dictionary:
			continue
		var entry: Dictionary = value
		if str(entry.get("layer", "")) != "dressing" or not str(entry.get("kind", "")) in KINDS:
			continue
		if str(entry.get("trust", "")) == "doubted" or drawn_by_props(entry):
			continue
		if str(entry["kind"]) == "arch" and bridge_is_the_arch(catalogue, overlay, room.id):
			continue
		if massif and str(entry["kind"]) in OFF_MASSIFS:
			continue
		var side: String = str(entry.get("side", "here"))
		if banded.has(side) or (fall is Dictionary and (fall_side == side or (fall_side.is_empty() and DIRECTIONS.has(side)))):
			continue
		if str(entry["kind"]) == "scree" and not room.terrain in SLOPES and room.ground_facts.relief.is_empty():
			continue
		if str(entry["kind"]) == "thicket" and room.terrain == "ROAD":
			continue
		chosen.append(entry)
	return chosen

## Whether the room's own bridge is the arch its words name (MAPEDIT.26, the user, 2026-10-25, of the Natural Bridge over a
## Fissure, 17898: "remove the archway from the room though. The bridge is the archway"): a room with a bridge prop
## (a reading or the words') takes no separate arch of the dressing, a rock arch beside the bridge that is the arch; nor does
## a room under a deck (LayoutLand.deck_over(): 13812 in the same cell, "natural bridge several dozen feet"), whose arch is
## that deck.
static func bridge_is_the_arch(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if catalogue.layout != null and not LayoutLand.deck_over(catalogue.layout, id).is_empty():
		return true
	for item: Dictionary in overlay.room_items(catalogue, id, false):
		if PropNames.kind_of(str(item["prop"])) == "bridge":
			return true
	return false

## Whether the props layer draws the entry already (`prop_drawn`: the props' kinds, or true).
static func drawn_by_props(entry: Dictionary) -> bool:
	var value: Variant = entry.get("prop_drawn")
	if value is Array:
		return not (value as Array).is_empty()
	return value != null and value != false and str(value) != ""

## Plants the room's entries into `groups` (piece -> placements, as TerrainDressing's own draws), through the placing rules,
## and keeps on the room what each drew (DRAWN: kind, side, seed, trust, source, quote, pieces). Called inside
## TerrainDressing.build_details(), whose roads fits() keeps off. Returns how many pieces were planted.
static func dress(groups: Dictionary[String, Array], room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> int:
	var drawn: Array[Dictionary] = []
	var total: int = 0
	# What stands against a face stays off the distance dial (DialRanks.FIXED).
	var fixed: Array = []
	var faces: Vector4 = Vector4.ZERO
	var faces_read: bool = false
	for entry: Dictionary in entries_for(room, catalogue, overlay):
		var kind: String = str(entry["kind"])
		var side: String = str(entry.get("side", "here"))
		if bool(entry.get("needs_face", false)) or kind in ["overhang", "arch"]:
			if not faces_read:
				faces = face_rises(room, catalogue)
				faces_read = true
			side = face_side(faces, side, kind)
			if side.is_empty():
				continue
		var rng := RandomNumberGenerator.new()
		rng.seed = int(entry.get("seed", 0))
		var before: Dictionary = sizes_of(groups)
		draw_entry(groups, room, rng, entry, kind, side)
		keep_clear(groups, room, before)
		if kind in ["overhang", "arch"]:
			for piece: String in groups:
				fixed.append_array((groups[piece] as Array).slice(int(before.get(piece, 0))))
		var planted: int = count_of(groups) - count_of_sizes(before)
		total += planted
		drawn.append({"kind": kind, "side": side, "seed": int(entry.get("seed", 0)), "trust": str(entry.get("trust", "")),
			"source": str(entry.get("source", "")), "quote": str(entry.get("quote", "")), "pieces": planted})
	if drawn.is_empty():
		room.remove_meta(DRAWN)
	else:
		room.set_meta(DRAWN, drawn)
	room.set_meta(DialRanks.FIXED, fixed)
	return total

## How far a face rises beyond each of the room's sides (west, north, east, south; negative where the ground falls away), from
## the land itself: the ground just beyond the side against the ground inside the side's band, at three places along it. The
## land is the release bake's height field, whose cliffs are its own steep slopes rather than marked sides (planes and faces);
## a room the land does not hold reads its marked cliff sides (MapRoomView.cliff_facts()) as faces both ways.
static func face_rises(room: MapRoomView, catalogue: MapCatalogue) -> Vector4:
	var rises := Vector4.ZERO
	if room.miniature:
		return rises
	var layout: MapLayout = catalogue.layout
	var ground: Callable
	if room.has_meta(Placement.LAND):
		ground = Placement.view_ground(room)
	elif layout != null and layout.ground != null and layout.ground.has_land() and layout.frame_of(room.id) == MapLayout.WORLD:
		# A view no window placed yet (a test, a report): the land through the room's own transform, as the window's would be.
		ground = Placement.ground_through(layout, Vector3i.ZERO, RectIndex.room_transform(layout, room.id))
	else:
		var cliffs: Vector4 = RoomFaces.cliff_facts(room, catalogue)[0]
		for side: int in range(4):
			rises[side] = FACE_RISE * 2.0 if cliffs[side] != 0.0 else 0.0
		return rises
	for side: int in range(4):
		var toward: Vector2 = DIRECTIONS[Grid.SIDES[side]]
		var inside: float = 0.0
		var beyond: float = 0.0
		for along: float in [-FACE_ALONG, 0.0, FACE_ALONG]:
			var across := Vector2(-toward.y, toward.x) * along
			inside += float(ground.call(Vector3(toward.x * FACE_SAMPLE.x + across.x, 0.0, toward.y * FACE_SAMPLE.x + across.y)))
			beyond += float(ground.call(Vector3(toward.x * FACE_SAMPLE.y + across.x, 0.0, toward.y * FACE_SAMPLE.y + across.y)))
		rises[side] = (beyond - inside) / 3.0
	return rises

## The side a face kind stands against: the entry's own where a face fits it there, for `here` (and `up`) the side whose face
## rises most; "" where there is none (it never floats). An overhang and a cave mouth need rock rising beyond the side (a brow
## over the room, a mouth into the hill); an arch a face either way.
static func face_side(rises: Vector4, side: String, kind: String) -> String:
	var at: int = Grid.SIDES.find(side)
	if at >= 0:
		return side if face_fits(rises[at], kind) else ""
	if side == "here" or side == "up":
		var best: int = -1
		for index: int in range(4):
			if face_fits(rises[index], kind) and (best < 0 or absf(rises[index]) > absf(rises[best])):
				best = index
		return Grid.SIDES[best] if best >= 0 else ""
	return ""

static func face_fits(rise: float, kind: String) -> bool:
	return absf(rise) >= FACE_RISE if kind == "arch" else rise >= FACE_RISE

## How many placements each group holds now, for keep_clear() and the count of what an entry planted.
static func sizes_of(groups: Dictionary[String, Array]) -> Dictionary:
	var sizes: Dictionary = {}
	for group: String in groups:
		sizes[group] = (groups[group] as Array).size()
	return sizes

static func count_of_sizes(sizes: Dictionary) -> int:
	var count: int = 0
	for group: Variant in sizes:
		count += int(sizes[group])
	return count

## Takes off what an entry just planted (past `before`) where it would stand, by its own reach, on a way up or down (its stair,
## ladder or climb and the floor before it), a space's footprint in the room (RoomExits.in_stairwell()), or past the room's edge:
## the placing rules test a cluster's or a ring's middle, this every piece.
static func keep_clear(groups: Dictionary[String, Array], room: MapRoomView, before: Dictionary) -> void:
	for group: String in groups:
		var placed: Array = groups[group]
		var first: int = int(before.get(group, 0))
		var reach_of: float = NatureKit.radius_of(group) if NatureKit.has(group) else 1.0
		var kept: Array = placed.slice(0, first)
		for index: int in range(first, placed.size()):
			var pose: Transform3D = placed[index]
			var reach: float = minf(reach_of * pose.basis.get_scale().x, TerrainDressing.MAX_FOOTPRINT)
			if group.begins_with("tree"):
				reach *= TerrainDressing.TRUNK_SHARE
			if RoomExits.in_stairwell(room, pose.origin, reach) or absf(pose.origin.x) > 7.8 or absf(pose.origin.z) > 7.8:
				continue
			kept.append(pose)
		groups[group] = kept

static func count_of(groups: Dictionary[String, Array]) -> int:
	var count: int = 0
	for group: String in groups:
		count += (groups[group] as Array).size()
	return count

## How many pieces `kind` takes in this room: the entry's `count` "one" one, else drawn between the terrain class's bounds.
static func pieces_of(kind: String, terrain: String, entry: Dictionary, rng: RandomNumberGenerator) -> int:
	var bounds: Array = DEFAULT_COUNTS
	var by_class: Dictionary = COUNTS.get(kind, {})
	if not by_class.is_empty():
		bounds = by_class.get(terrain, by_class.get("", DEFAULT_COUNTS))
	if str(entry.get("count", "")) == "one":
		return 1 if kind in ["boulder", "outcrop", "lone_tree", "spire"] else int(bounds[0])
	var most: int = int(bounds[1]) + (1 if str(entry.get("count", "")) == "many" else 0)
	return rng.randi_range(int(bounds[0]), most)

## A place for a piece: in `side`'s band, or anywhere the room's border draw puts it for `here` (and up, down).
static func point_for(room: MapRoomView, rng: RandomNumberGenerator, side: String) -> Vector3:
	if DIRECTIONS.has(side):
		var toward: Vector2 = DIRECTIONS[side]
		var out: float = rng.randf_range(SIDE_BAND.x, SIDE_BAND.y)
		var along: float = rng.randf_range(-SIDE_BAND.y, SIDE_BAND.y)
		if toward.x != 0.0 and toward.y != 0.0:
			return Vector3(toward.x * out, 0.0, toward.y * rng.randf_range(SIDE_BAND.x, SIDE_BAND.y))
		return Vector3(toward.x * out + toward.y * along, 0.0, toward.y * out + toward.x * along)
	return TerrainDressing.lean_point(room.get_meta(TerrainDressing.BORDER_OPEN, []), rng, 7.2)

## A place `radius` round off the room's active area and its ways (RoomArea) and no stairwell, or Vector3.INF after TRIES draws.
static func free_point(room: MapRoomView, rng: RandomNumberGenerator, side: String, radius: float) -> Vector3:
	for draw: int in range(TRIES):
		var point: Vector3 = point_for(room, rng, side)
		if TerrainDressing.fits(RoomArea.dressing_of(room), point, radius) and not RoomExits.in_stairwell(room, point, radius):
			return point
	return Vector3.INF

## `count` stones from `pool` gathered round `centre`, thickest and biggest in the middle and thinning out to `spread`, each
## drawn again (up to TRIES) where it would stand on the active area or a way, a stairwell or past the room's edge.
static func cluster(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator, centre: Vector3,
		spread: float, count: int, pool: Array[String], height: float) -> void:
	for i: int in range(count):
		for draw: int in range(TRIES):
			var angle: float = rng.randf_range(0.0, TAU)
			var reach: float = spread * sqrt(rng.randf())
			var point: Vector3 = centre + Vector3(cos(angle) * reach, 0.0, sin(angle) * reach)
			var width: float = 2.0 * height * rng.randf_range(0.7, 1.3) * (1.0 - 0.4 * reach / maxf(spread, 0.01))
			if absf(point.x) > 7.6 or absf(point.z) > 7.6 or not TerrainDressing.fits(RoomArea.dressing_of(room), point, width * 0.5) \
					or RoomExits.in_stairwell(room, point, width * 0.5):
				continue
			TerrainDressing.strew(groups, pool[rng.randi() % pool.size()], point, width, rng.randf_range(0.0, TAU))
			break

## A size from the entry's `size` (units) where it gives one, clamped to what a room holds.
static func size_of(entry: Dictionary, field: String, otherwise: float, least: float, most: float) -> float:
	var size: Variant = entry.get("size", {})
	var value: Variant = (size as Dictionary).get(field) if size is Dictionary else null
	return clampf(float(value) if OverlaySchema.finite_number(value) else otherwise, least, most)

## The first of `pieces` whose mesh is here, else `otherwise`.
static func present(pieces: Array[String], otherwise: String) -> Array[String]:
	var found: Array[String] = NatureKit.present(pieces)
	return found if not found.is_empty() else ([otherwise] as Array[String])

## The pieces draw_entry() names of its own: a spire's stones, a ruined wall's fragments, the standing stones.
const SPIRE_PIECES: Array[String] = ["towers_rock_spire_narrow", "towers_rock_spire_slender", "towers_rock_spire_tall_single",
	"towers_rock_spire_needle"]
const RUINED_WALL_PIECES: Array[String] = ["mossy_wall_fragment_low", "mossy_wall_fragment_stepped", "mossy_wall_fragment_high"]
const STANDING_STONE_PIECES: Array[String] = ["menhir"]
## The rock pools draw_entry() picks from (NatureKit.pick()).
const POOLS: Array[String] = ["boulders", "scree", "crags"]

## Every piece the dressing may stand of any entry (draw_entry()), its rock pools whole: what KitWarmer asks for ahead of a
## room the feature catalogue dresses (dresses()), so that its first crag is not read on the main thread.
static func warm_pieces() -> Array[String]:
	var found: Array[String] = []
	found.append_array(SPIRE_PIECES)
	found.append_array(RUINED_WALL_PIECES)
	found.append_array(STANDING_STONE_PIECES)
	for name: String in POOLS:
		found.append_array(NatureKit.pool(name))
	return found

## Whether the feature catalogue has a dressing entry for room `id` (entries_for()'s first reads, without a view).
static func dresses(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if overlay == null or catalogue == null or not catalogue.rooms.has(id) or not wanted():
		return false
	var layer: FeatureLayer = overlay.features()
	if not layer.loaded:
		return false
	for value: Variant in layer.entries_of(OverlayKeys.stable_key(catalogue, id)):
		if value is Dictionary and str((value as Dictionary).get("layer", "")) == "dressing":
			return true
	return false

static func draw_entry(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator, entry: Dictionary,
		kind: String, side: String) -> void:
	var terrain: String = room.terrain
	var count: int = pieces_of(kind, terrain, entry, rng)
	match kind:
		"boulder":
			var pool: Array[String] = TerrainDressing.pool_or(NatureKit.pick("boulders", rng, 3), ["boulder", "rock"])
			var width: float = size_of(entry, "w", size_of(entry, "h", 1.2, 0.5, 2.0) * 1.3, 0.6, 2.4)
			for i: int in range(count):
				var size: float = width * rng.randf_range(0.7, 1.15)
				var at: Vector3 = free_point(room, rng, side, size * 0.5)
				if at != Vector3.INF:
					TerrainDressing.strew(groups, pool[rng.randi() % pool.size()], at, size, rng.randf_range(0.0, TAU))
		"boulder_field", "scree":
			# Gathered round a centre, thickest in the middle and thinning out (TerrainDressing.thicket(), lying), a second
			# patch where there are many: a field, not stones spaced like planted rows.
			var field: bool = kind == "boulder_field"
			var pool: Array[String] = TerrainDressing.pool_or(NatureKit.pick("boulders" if field else "scree", rng, 3),
				["boulder", "rock"] if field else NatureKit.UNDERGROWTH["stones"])
			var height: float = size_of(entry, "h", 1.2, 0.5, 1.6) * 0.5 if field else 0.36
			var patches: int = 2 if count >= 8 else 1
			for patch: int in range(patches):
				var spread: float = 3.2 if field else 2.6
				var centre: Vector3 = free_point(room, rng, side, spread * 0.5)
				if centre == Vector3.INF:
					continue
				cluster(groups, room, rng, centre, spread, ceili(float(count) / float(patches)), pool, height)
		"outcrop", "spire":
			# A crag is a group of rock, a tall piece with lower ones leaning on it (TerrainDressing.dress_high_country());
			# a spire one tall narrow stone.
			var spire: bool = kind == "spire"
			var tall: float = size_of(entry, "h", 6.0 if spire else 3.0, 2.0, TerrainDressing.MAX_TREE_HEIGHT)
			var width: float = size_of(entry, "w", tall * (0.35 if spire else 0.7), 1.0, 3.0)
			var crags: Array[String] = present(SPIRE_PIECES, "outcrop") if spire \
				else TerrainDressing.pool_or(NatureKit.pick("crags", rng, 3), ["outcrop", "outcrop_b", "outcrop_c"])
			for i: int in range(count):
				var at: Vector3 = free_point(room, rng, side, width * 0.5)
				if at == Vector3.INF:
					continue
				var yaw: float = rng.randf_range(0.0, TAU)
				for piece: int in range(1 if spire else 3):
					var lean := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * width * 0.45 * float(piece)
					TerrainDressing.crag(groups, crags[rng.randi() % crags.size()], at + lean, width * rng.randf_range(0.7, 1.1),
						tall * (1.0 - 0.3 * piece) * rng.randf_range(0.85, 1.15), yaw + piece * 1.9)
		"ruined_wall":
			# Broken masonry along a short wandering line: a built thing, so it runs straight-ish, but stepped, with gaps.
			var pieces: Array[String] = present(RUINED_WALL_PIECES, "rock_flat")
			var start: Vector3 = free_point(room, rng, side, 0.6)
			if start == Vector3.INF:
				return
			# Along the nearer edge of the room, away from the middle (the active area keeps the rest clear), from near the
			# cross so the run has the corner's length.
			var by_x_edge: bool = absf(start.x) > absf(start.z)
			var run: Vector2 = Vector2(0.0, signf(start.z)) if by_x_edge else Vector2(signf(start.x), 0.0)
			var near: float = rng.randf_range(3.2, 4.2)
			if by_x_edge:
				start.z = signf(start.z) * minf(absf(start.z), near)
			else:
				start.x = signf(start.x) * minf(absf(start.x), near)
			var heading: float = atan2(run.x, run.y) + rng.randf_range(-0.2, 0.2)
			var height: float = size_of(entry, "h", 1.9, 0.9, 2.8)
			var at: Vector3 = start
			for i: int in range(count):
				if absf(at.x) > 7.4 or absf(at.z) > 7.4:
					break
				if rng.randf() > 0.2:
					# Stood up by its height, its footprint the wall's thickness rather than its length (a wall runs past the
					# reach a boulder may have).
					var piece: String = pieces[rng.randi() % pieces.size()]
					var scale: float = NatureKit.scale_for(piece, height * rng.randf_range(0.55, 1.0))
					TerrainDressing.add(groups, piece, at, Vector3.ONE * scale, heading - PI * 0.5 + rng.randf_range(-0.12, 0.12),
						minf(NatureKit.radius_of(piece) * scale * 0.5, 1.2))
				heading += rng.randf_range(-0.15, 0.15)
				at += Vector3(sin(heading), 0.0, cos(heading)) * rng.randf_range(1.4, 1.9)
		"standing_stones":
			# A loose ring or a short row of tall stones, each leaning a little its own way.
			var stones: Array[String] = present(STANDING_STONE_PIECES, "outcrop")
			var centre: Vector3 = free_point(room, rng, side, 1.8)
			if centre == Vector3.INF:
				return
			var height: float = size_of(entry, "h", 2.2, 1.2, 3.5)
			var ring: float = rng.randf_range(1.2, 1.8) if count > 1 else 0.0
			var turn: float = rng.randf_range(0.0, TAU)
			for i: int in range(count):
				var angle: float = turn + TAU * float(i) / float(count) + rng.randf_range(-0.25, 0.25)
				var at: Vector3 = centre + Vector3(cos(angle), 0.0, sin(angle)) * ring
				var tall: float = height * rng.randf_range(0.7, 1.1)
				TerrainDressing.crag(groups, stones[0], at, tall * 0.45, tall, rng.randf_range(0.0, TAU))
		"thicket":
			var centre: Vector3 = free_point(room, rng, side, 1.0)
			if centre != Vector3.INF:
				TerrainDressing.thicket(groups, room, rng, centre, 2.2, count, ["bush", "bush_small", "fern", "plant"],
					size_of(entry, "h", 0.9, 0.4, 1.8))
		"lone_tree":
			var trees: Array[String] = ["tree_broadleaf", "tree_broadleaf_d"]
			if terrain in SLOPES:
				trees = ["tree_conifer", "tree_conifer_b"]
			var height: float = size_of(entry, "h", 6.0, 3.0, TerrainDressing.MAX_TREE_HEIGHT)
			var piece: String = NatureKit.trial_swap(NatureKit.trial_looks(), trees[rng.randi() % trees.size()], rng.randi())
			var at: Vector3 = free_point(room, rng, side, NatureKit.radius_of(piece) * NatureKit.scale_for(piece, height) * TerrainDressing.TRUNK_SHARE)
			if at != Vector3.INF:
				TerrainDressing.plant(groups, piece, at, height, rng.randf_range(0.0, TAU))
		"overhang":
			# Rock jutting out over the room from the face on `side`: a tall crag against the face, a second one leaning on it
			# and a third laid across the two, standing out toward the room. Every piece stands on the one under it or on the
			# ground (nothing floats: the cave kit's brow, made to sit on a cave wall 3.25 up, hung in the air on open ground).
			var toward: Vector2 = DIRECTIONS[side]
			var crags: Array[String] = TerrainDressing.pool_or(NatureKit.pick("crags", rng, 2), ["outcrop", "outcrop_b"])
			var tall: float = size_of(entry, "h", 3.4, 2.4, 5.0)
			var width: float = size_of(entry, "w", 2.6, 1.8, 3.4)
			var along: float = rng.randf_range(ActiveArea.WAY_HALF + width * 0.6, SIDE_BAND.y - width * 0.5) \
				* (1.0 if rng.randf() < 0.5 else -1.0)
			var at := Vector3(toward.x * FACE_OUT + toward.y * along, 0.0, toward.y * FACE_OUT + toward.x * along)
			var inward := Vector3(-toward.x, 0.0, -toward.y)
			var yaw: float = atan2(-toward.x, -toward.y)
			TerrainDressing.crag(groups, crags[0], at, width, tall, yaw)
			TerrainDressing.crag(groups, crags[crags.size() - 1], at + inward * width * 0.35, width * 0.8, tall * 0.7, yaw + 1.9)
			# The jutting top: a flat slab of the same rock set on the two, its far edge out over the room.
			var slab: String = "rock_flat" if NatureKit.has("rock_flat") else crags[0]
			var across: float = width / maxf(NatureKit.radius_of(slab) * 2.0, 0.01)
			TerrainDressing.add(groups, slab, at + inward * width * 0.55 + Vector3.UP * tall * 0.62,
				Vector3(across, 0.6 / maxf(NatureKit.height_of(slab), 0.01), across), yaw, minf(width * 0.5, TerrainDressing.MAX_FOOTPRINT))
		"arch":
			# The cave kit's arch of rock, standing on the ground against the face on `side`, turned to face the room.
			if not NatureKit.has("arch"):
				return
			var toward: Vector2 = DIRECTIONS[side]
			var width: float = size_of(entry, "w", 3.0, 2.0, 4.0)
			var along: float = rng.randf_range(ActiveArea.WAY_HALF + width * 0.5, SIDE_BAND.y - width * 0.5) \
				* (1.0 if rng.randf() < 0.5 else -1.0)
			var at := Vector3(toward.x * FACE_OUT + toward.y * along, 0.0, toward.y * FACE_OUT + toward.x * along)
			var scale: float = width / maxf(NatureKit.radius_of("arch") * 2.0, 0.001)
			# Its footprint is its depth against the face, not its width along it.
			TerrainDressing.add(groups, "arch", at, Vector3.ONE * scale, atan2(-toward.x, -toward.y),
				minf(width * 0.25, TerrainDressing.MAX_FOOTPRINT))
