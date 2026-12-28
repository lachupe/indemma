extends RefCounted

const PlaceParticles = preload("res://src/runtime/world/place_particles.gd")
const PlaceCover = preload("res://src/runtime/world/place_cover.gd")
const Waterfalls = preload("res://src/runtime/world/waterfalls.gd")
const MazeMist = preload("res://src/runtime/world/maze_mist.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const MARGIN: float = 0.5
const HEIGHT_STEPS: float = 50.0
const TILES_KEPT: int = 8

var catalogue: MapCatalogue
var overlay: MapOverlay
var surface: WorldSurfaceScript
var place: LandPlaceFile = null
var faces: Image = null
var drawn: Dictionary[String, Dictionary] = {}
var _tiles: Dictionary[String, Array] = {}
var _place_tiles: Dictionary[Vector2i, Array] = {}
var _frame_covers: Dictionary[StringName, PackedByteArray] = {}


func _init(map: MapCatalogue, laid: MapOverlay, land: WorldSurfaceScript = null) -> void:
	catalogue = map
	overlay = laid
	surface = land if land != null and land.loaded else null
	drawn = {
		"particles": PlaceParticles.entries_of(map, laid),
		"cover": PlaceCover.entries_of(map, laid),
		"waterfall": Waterfalls.entries_of(map, laid),
		"envelope": PlaceEnvelope.entries_of(map, laid),
	}
	if surface == null:
		return
	if not surface.bake_dir.is_empty() and LandPlaceFile.exists(surface.bake_dir):
		place = LandPlaceFile.open(surface.bake_dir)
	var spec: Dictionary = TypedRead.dict(surface.surface_info, "faces")
	if not spec.is_empty():
		faces = BakedFile.read(surface.bake_dir, spec, BakedFile.RG8, WorldSurfaceScript.DEFAULT_FACES)["image"]


func rows_of(id: String) -> Dictionary[String, Variant]:
	var rows: Dictionary[String, Variant] = {}
	for part: String in drawn:
		if drawn[part].has(id):
			rows[part] = drawn[part][id]
	rows.merge(mist_rows(id))
	rows["light"] = light_of(id)
	rows.merge(house_rows(id))
	if catalogue.layout.frame_of(id) != MapLayout.WORLD:
		rows.merge(frame_rows(id))
	elif surface != null and BakedRooms.look_sky(catalogue, id) != BakedRooms.UNDERGROUND:
		rows.merge(land_rows(id))
	rows.merge(rock_rows(id))
	return rows


func mist_rows(id: String) -> Dictionary[String, Variant]:
	var rows: Dictionary[String, Variant] = {}
	var mist: Dictionary = MazeMist.mist_of(catalogue, overlay, id)
	if not mist.is_empty():
		rows["mist"] = [mist, MazeMist.mist_sides(catalogue, id, mist.get("sides", "all"))]
	if BakedRooms.maze(catalogue, id):
		rows["maze mist"] = MazeMist.random_sides(catalogue, id)
	return rows


func light_of(id: String) -> Dictionary:
	return {
		"sky": BuildingIndex.sky_over(catalogue, id),
		"look_sky": BakedRooms.look_sky(catalogue, id),
		"gloom": MapLighting.gloom_of(catalogue, overlay, id),
		"mouths": MapLighting.mouth_share(catalogue, id),
		"looks_out": overlay.resolve(catalogue, id).get("looks_out"),
	}


func house_rows(id: String) -> Dictionary[String, Variant]:
	var rows: Dictionary[String, Variant] = {}
	var house: String = TypedRead.text(BuildingIndex.resolved(catalogue, "owners"), id)
	if not house.is_empty():
		rows["house"] = [house, TypedRead.dict(BuildingIndex.resolved(catalogue, "crowns"), house)]
	return rows


func area_of(id: String) -> Rect2:
	return catalogue.layout.rect_of(id).grow(MARGIN)


func texels_of(id: String, per: int, west: float, north: float) -> Rect2i:
	var area: Rect2 = area_of(id)
	var first := Vector2i(floori((area.position.x + 0.5 - west) * per), floori((north + 0.5 - area.end.y) * per))
	var end := Vector2i(ceili((area.end.x + 0.5 - west) * per), ceili((north + 0.5 - area.position.y) * per))
	return Rect2i(first, end - first)


func land_rows(id: String) -> Dictionary[String, Variant]:
	var rows: Dictionary[String, Variant] = {}
	var pictures: Dictionary[String, Image] = {"land classes": surface.classes, "land sea": surface.sea_mask,
		"land cuts": surface.cuts, "land faces": faces}
	for index: int in range(surface.cover_cells.size()):
		pictures["land cover %d" % index] = surface.cover_cells[index]
	for part: String in pictures:
		var picture: Image = pictures[part]
		if picture != null:
			rows[part] = part_of(picture, texels_of(id, picture.get_width() / surface.width, surface.west, surface.north))
	var points: Rect2i = texels_of(id, WorldSurfaceScript.FINE_PER_CELL, surface.west, surface.north)
	if surface.fine != null:
		rows["land heights"] = heights_in(surface.fine, points)
	if place != null:
		rows["land place"] = place_of(id)
	rows.merge(water_rows(id, points))
	return rows


func place_of(id: String) -> String:
	var area: Rect2 = area_of(id)
	var units: float = float(LandPlaceRooms.CELL_UNITS)
	var field := Rect2(Vector2(area.position.x, -area.end.y) * units, area.size * units)
	var bytes := PackedByteArray()
	var first: Vector2i = LandPlace.tile_of(field.position)
	var last: Vector2i = LandPlace.tile_of(field.end)
	for tile_y: int in range(first.y, last.y + 1):
		for tile_x: int in range(first.x, last.x + 1):
			var tile := Vector2i(tile_x, tile_y)
			if not place.has_at(tile):
				continue
			var local := Rect2(field.position - Vector2(tile * LandPlaceFile.TILE_UNITS) + Vector2.ONE * place.apron, field.size)
			var texels: Rect2i = Rect2i(Vector2i(local.position.floor()), Vector2i(local.end.ceil() - local.position.floor())) \
				.intersection(Rect2i(0, 0, place.side, place.side))
			var images: Array = place_images(tile)
			for layer: int in range(images.size()):
				for part: Rect2i in parts_of(layer, texels):
					bytes.append_array((images[layer] as Image).get_region(part).get_data())
	return digest(bytes)


func place_images(tile: Vector2i) -> Array:
	if not _place_tiles.has(tile):
		if _place_tiles.size() >= TILES_KEPT:
			_place_tiles.erase(_place_tiles.keys()[0])
		var laid := PackedInt32Array(range(place.patches_of(tile).size()))
		var lit := PackedByteArray()
		lit.resize(LandPlaceRooms.LIT_SIDE * LandPlaceRooms.LIT_SIDE)
		lit.fill(1)
		_place_tiles[tile] = place.composed(tile, laid, lit)
	return _place_tiles[tile]


static func parts_of(layer: int, texels: Rect2i) -> Array[Rect2i]:
	var parts: Array[Rect2i] = []
	if layer >= LandPlaceTile.NEAR and layer < LandPlaceTile.NEAR + LandPlaceTile.SQUARES:
		var corner: Vector2i = LandPlaceTile.square_corner(layer - LandPlaceTile.NEAR)
		var held: Rect2i = Rect2i(texels.position * 2, texels.size * 2).intersection(Rect2i(corner, Vector2i.ONE * LandPlaceTile.SIDE))
		if held.has_area():
			parts.append(Rect2i(held.position - corner, held.size))
	elif layer == LandPlaceTile.SPOTS or layer == LandPlaceTile.WAYS:
		var points := Rect2i(texels.position / 2, (texels.end + Vector2i.ONE) / 2 - texels.position / 2)
		for quarter: int in range(4):
			parts.append(Rect2i(points.position + Vector2i(quarter & 1, quarter >> 1) * LandPlaceTile.POINTS, points.size))
	elif texels.has_area():
		parts.append(texels)
	return parts


func water_rows(id: String, points: Rect2i) -> Dictionary[String, Variant]:
	var rows: Dictionary[String, Variant] = {}
	var level: float = surface.water_level_of(id)
	if not is_nan(level):
		rows["water level"] = level
	var sheet := PackedInt32Array()
	for j: int in range(points.position.y, points.end.y):
		for i: int in range(points.position.x, points.end.x):
			var reach: int = surface.reach_at(i, j)
			if reach <= 0 or reach >= surface.water_flows.size():
				continue
			var stands: float = surface.sheet_height_at(i, j)
			var flow: Vector2 = surface.water_flows[reach]
			sheet.append_array(PackedInt32Array([i - points.position.x, j - points.position.y,
				0 if is_nan(stands) else roundi(stands * HEIGHT_STEPS), roundi(flow.x * HEIGHT_STEPS), roundi(flow.y * HEIGHT_STEPS),
				surface.water_marsh[reach], surface.water_sea[reach]]))
	if not sheet.is_empty():
		rows["water sheet"] = digest(sheet.to_byte_array())
	return rows


func frame_rows(id: String) -> Dictionary[String, Variant]:
	var rows: Dictionary[String, Variant] = {}
	var land: FrameLandFile = FrameLandFile.of(catalogue)
	var frame: StringName = catalogue.layout.frame_of(id)
	if not land.has_frame(frame):
		return rows
	if not _frame_covers.has(frame):
		_frame_covers[frame] = land.cover_plane(frame)
	var covers: PackedByteArray = _frame_covers[frame]
	var area: Rect2 = area_of(id)
	var step: float = 1.0 / TypedRead.int_of(land.header, "per", WorldSurfaceScript.FINE_PER_CELL)
	var told := PackedInt32Array()
	for row: int in range(roundi(area.size.y / step)):
		for column: int in range(roundi(area.size.x / step)):
			var index: int = land.index_of(frame, area.position + Vector2(column + 0.5, row + 0.5) * step + Vector2(0.5, 0.5))
			if index < 0:
				continue
			told.append(roundi(land.height_at_index(frame, index) * HEIGHT_STEPS))
			for plane: int in range(1, FrameLandFile.STOREY_PLANE + 1):
				told.append(land.plane_at_index(frame, plane, index))
			if index < covers.size():
				told.append(covers[index])
	rows["frame land"] = digest(told.to_byte_array())
	var body: Dictionary = land.body_at(frame, catalogue.layout.rect_of(id).get_center())
	if not body.is_empty():
		var told_body: Dictionary = body.duplicate()
		told_body.erase("id")
		rows["frame water"] = told_body
	return rows


func rock_rows(id: String) -> Dictionary[String, Variant]:
	var rows: Dictionary[String, Variant] = {}
	var shell: TileStore = TileStore.of(catalogue)
	var frame: String = str(catalogue.layout.frame_of(id))
	var held: Dictionary = TypedRead.dict(shell.frames, frame)
	if held.is_empty():
		return rows
	var storey: String = str(catalogue.layout.storey_of(id))
	var area: Rect2 = area_of(id)
	var ground := Rect2(Vector2(area.position.x, -area.end.y) * Grid.SIZE, area.size * Grid.SIZE)
	var points := PackedInt64Array()
	for batch: Array in tiles_over(shell, ground, TypedRead.dict(TypedRead.dict(held, "storeys"), storey), CaveShellMeshes.batches_of):
		points.append_array(points_in(batch, ground))
	if not points.is_empty():
		points.sort()
		rows["cave rock"] = [points.size(), digest(points.to_byte_array())]
	for room: Array in tiles_over(shell, ground, TypedRead.dict(TypedRead.dict(held, "formations"), storey), CaveFormationDraw.read_tile):
		if str(room[0]) == id:
			rows["cave formations"] = [room[1], room[2], room[3], digest(room[4])]
	var secrets: Dictionary = TypedRead.dict(held, "secrets")
	for side: String in Vocab.directions():
		var way: Dictionary = TypedRead.dict(secrets, "%s:%s" % [id, side])
		if not way.is_empty():
			rows["hidden way " + side] = [way["other"], way["storey"], way["rect"], digest(shell.section(TypedRead.arr(way, "block")))]
	return rows


func tiles_over(shell: TileStore, ground: Rect2, cells: Dictionary, read: Callable) -> Array[Array]:
	var found: Array[Array] = []
	for column: int in range(floori(ground.position.x / shell.tile), floori(ground.end.x / shell.tile) + 1):
		for row: int in range(floori(ground.position.y / shell.tile), floori(ground.end.y / shell.tile) + 1):
			var section: Array = TypedRead.arr(cells, "%d,%d" % [column, row])
			if section.is_empty():
				continue
			var key: String = str(section)
			if not _tiles.has(key):
				if _tiles.size() >= TILES_KEPT:
					_tiles.erase(_tiles.keys()[0])
				_tiles[key] = read.call(shell, section)
			for part: Array in _tiles[key]:
				found.append(part)
	return found


static func points_in(batch: Array, ground: Rect2) -> PackedInt64Array:
	var found := PackedInt64Array()
	var arrays: Array = batch[1]
	var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var faced: Variant = arrays[Mesh.ARRAY_NORMAL]
	for index: int in range(places.size()):
		var place: Vector3 = places[index]
		if not ground.has_point(Vector2(place.x, place.z)):
			continue
		var words: Array = [batch[0], place, colours[index]]
		if faced is PackedVector3Array:
			words.append((faced as PackedVector3Array)[index])
		for part: int in CaveShellMeshes.CUSTOM_PARTS:
			var layers: Variant = arrays[Mesh.ARRAY_CUSTOM0 + part]
			if layers is PackedByteArray:
				words.append((layers as PackedByteArray).decode_u32(index * 4))
		found.append(hash(words))
	return found


static func part_of(picture: Image, texels: Rect2i) -> String:
	var held: Rect2i = texels.intersection(Rect2i(Vector2i.ZERO, picture.get_size()))
	return digest(picture.get_region(held).get_data()) if held.has_area() else "outside"


static func heights_in(picture: Image, points: Rect2i) -> String:
	var held: Rect2i = points.intersection(Rect2i(Vector2i.ZERO, picture.get_size()))
	var steps := PackedInt32Array()
	for j: int in range(held.position.y, held.end.y):
		for i: int in range(held.position.x, held.end.x):
			steps.append(roundi(picture.get_pixel(i, j).r * HEIGHT_STEPS))
	return digest(steps.to_byte_array())


static func digest(bytes: PackedByteArray) -> String:
	if bytes.is_empty():
		return "none"
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	return hashing.finish().hex_encode().left(16)
