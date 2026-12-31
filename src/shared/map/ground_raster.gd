class_name GroundRaster
extends RefCounted
const LapSpy_ground_raster = preload("res://tools/lap_spy.gd")


const MASK_TEXELS: int = 2
const COVER_ALL: int = 0xFFFF
const FOOT_BLEND: int = 1 << 16
const FOOTPRINT_MARK: int = 254
const ROOM_KIND_STEP: int = 28
const ROAD_STEP: float = 16.0
const OFFSET_ZERO: int = 128
const PATH_MARK: int = 6
const GROUNDS: int = 0
const ROADS: int = 1
const OFFSETS: int = 2
const MIP_TILE: int = 32
const INDEX_EPSILON: float = 0.001

class BaseInput:
	extends RefCounted
	var table: GroundTable = null
	var bare := PackedByteArray()
	var west: int = 0
	var north: int = 0
	var width: int = 0
	var height: int = 0
	var enabled: bool = false
	var visited: Dictionary = {}
	var secrets: Dictionary = {}
	var revision: int = 0
	var configured_at: int = 0
	var ground: GroundInput = null
	var asked: Callable = Callable()
	var mipmaps: bool = true
	var feet: Array[Dictionary] = []
	var paths_on: bool = false
	var paths: Array[GroundPath] = []
	var claims: Dictionary[StringName, Array] = {}
	var watch: Dictionary = {}
	var catalogue_id: int = 0
	var layout_id: int = 0
	var layout_version: int = -1

class Base:
	extends RefCounted
	var west: int = 0
	var north: int = 0
	var width: int = 0
	var height: int = 0
	var mask := PackedByteArray()
	var partial: Dictionary = {}
	var foot_cover: Dictionary = {}
	var texels: int = 0
	var grounds := PackedByteArray()
	var roads := PackedByteArray()
	var offsets := PackedByteArray()
	var ground_owner := PackedInt32Array()
	var road_owner: Dictionary = {}
	var offset_owner: Dictionary = {}
	var rank_count: int = 0
	var drawn_rooms: Dictionary[String, bool] = {}
	var drawn_spaces: Dictionary[StringName, bool] = {}
	var space_cells: Dictionary[StringName, Array] = {}
	var secret_painted: Dictionary[String, Color] = {}
	var tracking: bool = false
	var dirty: Array[Rect2i] = [Rect2i(), Rect2i(), Rect2i()]
	var tiles: Dictionary[Vector2i, bool] = {}
	var clipping: bool = false
	var clip: Dictionary[int, bool] = {}
	var ground: GroundInput = null
	var enabled: bool = false
	var secrets: Dictionary = {}
	var asked: Callable = Callable()
	var sensitive: Dictionary[String, PackedStringArray] = {}
	var left: Array = []
	var paths_on: bool = false
	var paths: Array[GroundPath] = []
	var paths_shown: Dictionary[int, bool] = {}

	func setup(box_west: int, box_north: int, across: int, down: int, rooms: int) -> void:
		west = box_west
		north = box_north
		width = across
		height = down
		rank_count = rooms
		var cells: int = across * down
		mask.resize(cells * MASK_TEXELS * MASK_TEXELS)
		grounds.resize(cells * 4)
		roads.resize(cells * 4)
		offsets.resize(cells * 4)
		offsets.fill(OFFSET_ZERO)
		ground_owner.resize(cells)

	func forget_changes() -> void:
		for which: int in range(dirty.size()):
			dirty[which] = Rect2i()
		tiles.clear()

	func foot_priority() -> int:
		return 2 * rank_count + 1

	func cut_room(id: String, rect: Rect2) -> void:
		drawn_rooms[id] = true
		touch(rect)
		texels += add_room_rect(rect)

	func paint_room(id: String, rect: Rect2, tint: Color, kind: int, widths: Color, secret: bool, rank: int) -> void:
		if secret:
			secret_painted[id] = widths
		var none := Color(0, 0, 0, 0)
		var centre: Vector2 = rect.get_center()
		var middle := Vector2i(roundi(centre.x), roundi(centre.y))
		var x: float = rect.position.x + 0.5
		var y: float = rect.position.y + 0.5
		var i: int = int(x) - west
		var j: int = north - int(y)
		var whole: bool = rect.size == Vector2.ONE and x == floorf(x) and y == floorf(y) and not secret \
			and i >= 0 and j >= 0 and i < width and j < height
		var priority: int = rank + 1 + (0 if whole else rank_count)
		if widths != none:
			paint_offsets(id, middle, widths, priority)
		if rect.size == Vector2.ONE and rect.position == Vector2(middle) - Vector2(0.5, 0.5):
			paint(middle, priority, tint, kind, widths)
			return
		var painted: bool = false
		for cell_y: int in range(ceili(rect.position.y), ceili(rect.end.y)):
			for cell_x: int in range(ceili(rect.position.x), ceili(rect.end.x)):
				painted = true
				paint(Vector2i(cell_x, cell_y), priority, tint, kind, widths if Vector2i(cell_x, cell_y) == middle else none)
		if not painted:
			paint(middle, priority, tint, kind, widths)

	func add_room_rect(rect: Rect2) -> int:
		var bytes: PackedByteArray = mask
		var per_cell: int = MASK_TEXELS
		var stride: int = width * per_cell
		var first_i: int = maxi(0, floori((rect.position.x - west + 0.5) * per_cell + 0.0001))
		var end_i: int = mini(stride, ceili((rect.end.x - west + 0.5) * per_cell - 0.0001))
		var first_j: int = maxi(0, floori((north + 0.5 - rect.end.y) * per_cell + 0.0001))
		var end_j: int = mini(height * per_cell, ceili((north + 0.5 - rect.position.y) * per_cell - 0.0001))
		var side: float = 1.0 / per_cell
		var footprints: bool = not foot_cover.is_empty()
		var added: int = 0
		for j: int in range(first_j, end_j):
			for i: int in range(first_i, end_i):
				var at: int = j * stride + i
				var was: int = bytes[at]
				var under: bool = footprints and foot_cover.has(at)
				if was == 255 and not under:
					continue
				var texel_west: float = west - 0.5 + float(i) / per_cell
				var texel_north: float = north + 0.5 - float(j) / per_cell
				var cover: int = GroundRaster.cover_bits(rect, Rect2(texel_west, texel_north - side, side, side))
				if cover == 0:
					continue
				var held_bits: int = partial.get(at, 0)
				var bits: int = held_bits | cover
				if under:
					partial[at] = bits
					var held_foot: int = foot_cover[at]
					var value: int = GroundRaster.texel_value(bits, held_foot)
					if value != was:
						bytes[at] = value
						added += 1 if was == 0 else 0
				elif bits == COVER_ALL:
					partial.erase(at)
					bytes[at] = 255
					added += 1
				else:
					partial[at] = bits
		return added

	func add_foot(foot: Dictionary) -> void:
		var space: StringName = foot["space"]
		drawn_spaces[space] = true
		for rect: Rect2 in foot["rects"]:
			var blend: bool = foot["blend"]
			add_footprint_rect(rect, blend)
		var claimed: Array = foot["cells"]
		space_cells[space] = claimed.duplicate()
		var paints: bool = foot["paint"]
		if not paints:
			return
		var priority: int = foot_priority()
		var none := Color(0, 0, 0, 0)
		var roads: Dictionary = foot.get("roads", {})
		var colour: Color = foot["colour"]
		var kind: int = foot["kind"]
		for cell: Vector3i in claimed:
			var cell_roads: Color = roads.get(cell, none)
			paint(Vector2i(cell.x, cell.y), priority, colour, kind, cell_roads)

	func add_footprint_rect(rect: Rect2, blend: bool) -> void:
		touch(rect)
		var bytes: PackedByteArray = mask
		var per_cell: int = MASK_TEXELS
		var stride: int = width * per_cell
		var first_i: int = maxi(0, floori((rect.position.x - west + 0.5) * per_cell + 0.0001))
		var end_i: int = mini(stride, ceili((rect.end.x - west + 0.5) * per_cell - 0.0001))
		var first_j: int = maxi(0, floori((north + 0.5 - rect.end.y) * per_cell + 0.0001))
		var end_j: int = mini(height * per_cell, ceili((north + 0.5 - rect.position.y) * per_cell - 0.0001))
		var side: float = 1.0 / per_cell
		var added: int = 0
		for j: int in range(first_j, end_j):
			for i: int in range(first_i, end_i):
				var at: int = j * stride + i
				var texel_west: float = west - 0.5 + float(i) / per_cell
				var texel_north: float = north + 0.5 - float(j) / per_cell
				var cover: int = GroundRaster.cover_bits(rect, Rect2(texel_west, texel_north - side, side, side))
				if cover == 0:
					continue
				var was: int = bytes[at]
				if was == 255 and not foot_cover.has(at) and not partial.has(at):
					partial[at] = COVER_ALL
				var held_foot: int = foot_cover.get(at, 0)
				var foot: int = held_foot | cover | (FOOT_BLEND if blend else 0)
				foot_cover[at] = foot
				var held_bits: int = partial.get(at, 0)
				var value: int = GroundRaster.texel_value(held_bits, foot)
				if value != was:
					bytes[at] = value
					added += 1 if was == 0 else 0
		texels += added

	func paint(cell: Vector2i, priority: int, tint: Color, kind: int, widths: Color) -> void:
		var i: int = cell.x - west
		var j: int = north - cell.y
		if i < 0 or j < 0 or i >= width or j >= height:
			return
		var at: int = j * width + i
		if clipping and not clip.has(at):
			return
		if priority >= ground_owner[at]:
			ground_owner[at] = priority
			grounds[at * 4] = tint.r8
			grounds[at * 4 + 1] = tint.g8
			grounds[at * 4 + 2] = tint.b8
			grounds[at * 4 + 3] = GroundRaster.kind_byte(kind)
			dirty_cell(GROUNDS, i, j)
		var road_rank: int = road_owner.get(at, 0)
		if widths != Color(0, 0, 0, 0) and priority >= road_rank:
			road_owner[at] = priority
			for side: int in range(4):
				var road_width: float = widths[side]
				roads[at * 4 + side] = clampi(roundi(road_width * ROAD_STEP), 0, 255)
			dirty_cell(ROADS, i, j)

	func paint_offsets(id: String, cell: Vector2i, widths: Color, priority: int) -> void:
		var i: int = cell.x - west
		var j: int = north - cell.y
		if i < 0 or j < 0 or i >= width or j >= height:
			return
		var at: int = j * width + i
		var offset_rank: int = offset_owner.get(at, 0)
		if priority < offset_rank or (clipping and not clip.has(at)):
			return
		offset_owner[at] = priority
		if not is_instance_valid(ground) and asked.is_valid():
			var values: PackedByteArray = asked.call(id, cell, widths)
			for side: int in range(4):
				offsets[at * 4 + side] = values[side]
			dirty_cell(OFFSETS, i, j)
			return
		dirty_cell(OFFSETS, i, j)
		var taken := PackedByteArray()
		if is_instance_valid(ground):
			taken = ground.offsets_at(id, cell, enabled, secrets)
		if taken.is_empty():
			for side: int in range(4):
				offsets[at * 4 + side] = OFFSET_ZERO
			left.append([id, cell, widths, priority])
			return
		for side: int in range(4):
			offsets[at * 4 + side] = taken[side] if widths[side] > 0.0 else OFFSET_ZERO
		if ground.sensitive.has(id) and not sensitive.has(id):
			sensitive[id] = ground.sensitive[id]["near"]

	func show_paths(on: bool, visited: Dictionary, found: Dictionary) -> int:
		var painted: int = 0
		for index: int in range(paths.size()):
			if paths_shown.has(index):
				continue
			var row: GroundPath = paths[index]
			if not GroundPath.shown(row, on, visited, found):
				continue
			paths_shown[index] = true
			painted += 1
			for k: int in range(row.cells.size()):
				paint_path_cell(row.cells[k], row.roads[k], row.offsets[k])
		return painted

	func paint_path_cell(cell: Vector2i, widths: Color, path_offsets: PackedByteArray) -> void:
		var i: int = cell.x - west
		var j: int = north - cell.y
		if i < 0 or j < 0 or i >= width or j >= height:
			return
		var at: int = j * width + i
		if (clipping and not clip.has(at)) or ground_owner[at] != 0:
			return
		grounds[at * 4 + 3] = PATH_MARK
		dirty_cell(GROUNDS, i, j)
		for side: int in range(4):
			if widths[side] <= 0.0:
				continue
			var path_width: float = widths[side]
			roads[at * 4 + side] = maxi(roads[at * 4 + side], clampi(roundi(path_width * ROAD_STEP), 0, 255))
			offsets[at * 4 + side] = path_offsets[side]
		dirty_cell(ROADS, i, j)
		dirty_cell(OFFSETS, i, j)

	func dirty_cell(which: int, i: int, j: int) -> void:
		if not tracking:
			return
		var rect: Rect2i = dirty[which]
		dirty[which] = Rect2i(i, j, 1, 1) if not rect.has_area() else rect.merge(Rect2i(i, j, 1, 1))

	func touch(rect: Rect2) -> void:
		if not tracking:
			return
		var per_cell: int = MASK_TEXELS
		var stride: int = width * per_cell
		var first_i: int = maxi(0, floori((rect.position.x - west + 0.5) * per_cell + 0.0001))
		var end_i: int = mini(stride, ceili((rect.end.x - west + 0.5) * per_cell - 0.0001))
		var first_j: int = maxi(0, floori((north + 0.5 - rect.end.y) * per_cell + 0.0001))
		var end_j: int = mini(height * per_cell, ceili((north + 0.5 - rect.position.y) * per_cell - 0.0001))
		if end_i <= first_i or end_j <= first_j:
			return
		for ty: int in range(first_j / MIP_TILE, (end_j - 1) / MIP_TILE + 1):
			for tx: int in range(first_i / MIP_TILE, (end_i - 1) / MIP_TILE + 1):
				tiles[Vector2i(tx, ty)] = true


	func clear_cells(touched: Dictionary[Vector2i, bool]) -> void:
		var cells: Dictionary[int, bool] = {}
		for cell: Vector2i in touched:
			var i: int = cell.x - west
			var j: int = north - cell.y
			if i < 0 or j < 0 or i >= width or j >= height:
				continue
			var at: int = j * width + i
			cells[at] = true
			ground_owner[at] = 0
			road_owner.erase(at)
			offset_owner.erase(at)
			for k: int in range(4):
				grounds[at * 4 + k] = 0
				roads[at * 4 + k] = 0
				offsets[at * 4 + k] = OFFSET_ZERO
			for which: int in [GROUNDS, ROADS, OFFSETS]:
				dirty_cell(which, i, j)
		clip = cells
		clipping = true

	func end_clip() -> void:
		clipping = false
		var none: Dictionary[int, bool] = {}
		clip = none

	func remark(touched: Dictionary[Vector2i, bool], cell_rooms: Dictionary[Vector2i, Array],
			room_rects: Dictionary[String, Rect2], foot_rects: Array) -> void:
		var feet: Dictionary[Vector2i, Array] = {}
		for k: int in range(foot_rects.size()):
			var foot_entry: Array = foot_rects[k]
			var foot_rect: Rect2 = foot_entry[0]
			for cell: Vector2i in GroundRaster.index_cells(foot_rect):
				if touched.has(cell):
					if feet.has(cell):
						feet[cell].append(k)
					else:
						feet[cell] = [k]
		var bytes: PackedByteArray = mask
		var per_cell: int = MASK_TEXELS
		var stride: int = width * per_cell
		var side: float = 1.0 / per_cell
		for cell: Vector2i in touched:
			var i: int = cell.x - west
			var j: int = north - cell.y
			if i < 0 or j < 0 or i >= width or j >= height:
				continue
			var rects: Array[Rect2] = []
			for id: Variant in cell_rooms.get(cell, []):
				if drawn_rooms.has(str(id)):
					rects.append(room_rects[str(id)])
			var here: Array = feet.get(cell, [])
			for b: int in range(per_cell):
				for a: int in range(per_cell):
					var ti: int = i * per_cell + a
					var tj: int = j * per_cell + b
					var at: int = tj * stride + ti
					var texel := Rect2(west - 0.5 + float(ti) / per_cell, north + 0.5 - float(tj) / per_cell - side,
						side, side)
					var bits: int = 0
					for rect: Rect2 in rects:
						bits |= GroundRaster.cover_bits(rect, texel)
					var foot: int = 0
					for k: Variant in here:
						var foot_entry: Array = foot_rects[k]
						var foot_rect: Rect2 = foot_entry[0]
						var foot_blends: bool = foot_entry[1]
						var cover: int = GroundRaster.cover_bits(foot_rect, texel)
						if cover != 0:
							foot |= cover | (FOOT_BLEND if foot_blends else 0)
					var value: int = GroundRaster.texel_value(bits, foot)
					var was: int = bytes[at]
					if value != was:
						bytes[at] = value
						texels += (1 if value != 0 else 0) - (1 if was != 0 else 0)
					if foot != 0:
						foot_cover[at] = foot
						if bits != 0:
							partial[at] = bits
						else:
							partial.erase(at)
					else:
						foot_cover.erase(at)
						if bits != 0 and bits != COVER_ALL:
							partial[at] = bits
						else:
							partial.erase(at)
			touch(RectIndex.cell_rect(Vector3i(cell.x, cell.y, 0)))

static func cover_bits(rect: Rect2, texel: Rect2) -> int:
	LapSpy_ground_raster.lap("ground_raster:423")
	if rect.encloses(texel):
		LapSpy_ground_raster.lap("ground_raster:424")
		return COVER_ALL
	LapSpy_ground_raster.lap("ground_raster:425")
	var bits: int = 0
	LapSpy_ground_raster.lap("ground_raster:426")
	for b: int in range(4):
		LapSpy_ground_raster.lap("ground_raster:427")
		var y: float = texel.position.y + texel.size.y * (b + 0.5) / 4.0
		LapSpy_ground_raster.lap("ground_raster:428")
		if y < rect.position.y or y >= rect.end.y:
			LapSpy_ground_raster.lap("ground_raster:429")
			continue
		LapSpy_ground_raster.lap("ground_raster:430")
		for a: int in range(4):
			LapSpy_ground_raster.lap("ground_raster:431")
			var x: float = texel.position.x + texel.size.x * (a + 0.5) / 4.0
			LapSpy_ground_raster.lap("ground_raster:432")
			if x >= rect.position.x and x < rect.end.x:
				LapSpy_ground_raster.lap("ground_raster:433")
				bits |= 1 << (b * 4 + a)
	LapSpy_ground_raster.lap("ground_raster:434")
	return bits

static func kind_byte(code: int) -> int:
	LapSpy_ground_raster.lap("ground_raster:437")
	return ROOM_KIND_STEP * ((code & GroundTable.KIND_MASK) + 1) + (code >> GroundTable.KIND_BITS)

static func texel_value(room_bits: int, foot: int) -> int:
	LapSpy_ground_raster.lap("ground_raster:440")
	if room_bits == COVER_ALL:
		LapSpy_ground_raster.lap("ground_raster:441")
		return 255
	LapSpy_ground_raster.lap("ground_raster:442")
	if (room_bits | (foot & COVER_ALL)) == COVER_ALL:
		LapSpy_ground_raster.lap("ground_raster:443")
		return FOOTPRINT_MARK if foot & FOOT_BLEND else 255
	LapSpy_ground_raster.lap("ground_raster:444")
	return 0

static func input_of(table: GroundTable, ground: GroundInput, rows: RoomRowsFile, sight: GroundSight, box: Rect2i,
		paths_on: bool) -> BaseInput:
	LapSpy_ground_raster.lap("ground_raster:448")
	var input := BaseInput.new()
	LapSpy_ground_raster.lap("ground_raster:449")
	input.table = table
	LapSpy_ground_raster.lap("ground_raster:450")
	input.ground = ground
	LapSpy_ground_raster.lap("ground_raster:451")
	input.west = box.position.x
	LapSpy_ground_raster.lap("ground_raster:452")
	input.north = box.position.y
	LapSpy_ground_raster.lap("ground_raster:453")
	input.width = box.size.x
	LapSpy_ground_raster.lap("ground_raster:454")
	input.height = box.size.y
	LapSpy_ground_raster.lap("ground_raster:455")
	input.enabled = sight.enabled
	LapSpy_ground_raster.lap("ground_raster:456")
	input.visited = sight.visited
	LapSpy_ground_raster.lap("ground_raster:457")
	input.secrets = sight.secrets
	LapSpy_ground_raster.lap("ground_raster:458")
	input.paths_on = paths_on
	LapSpy_ground_raster.lap("ground_raster:459")
	if paths_on:
		LapSpy_ground_raster.lap("ground_raster:460")
		input.paths = GroundPath.rows(rows)
	LapSpy_ground_raster.lap("ground_raster:461")
	var roads: Callable = GroundTable.table_roads(table, sight.enabled, sight.visited)
	LapSpy_ground_raster.lap("ground_raster:462")
	for key: String in rows.feet:
		LapSpy_ground_raster.lap("ground_raster:463")
		var space := StringName(key)
		LapSpy_ground_raster.lap("ground_raster:464")
		var foot: Dictionary = rows.foot(space, not sight.enabled or bool(sight.space_drawn.call(space)))
		LapSpy_ground_raster.lap("ground_raster:465")
		var cells: Array = foot["cells"]
		LapSpy_ground_raster.lap("ground_raster:466")
		var beside: Array = foot["beside"]
		LapSpy_ground_raster.lap("ground_raster:467")
		foot["roads"] = GroundTable.foot_roads(cells, beside, roads)
		LapSpy_ground_raster.lap("ground_raster:468")
		input.feet.append(foot)
	LapSpy_ground_raster.lap("ground_raster:469")
	return input

static func build(input: BaseInput) -> Dictionary:
	LapSpy_ground_raster.lap("ground_raster:472")
	var started: int = Time.get_ticks_usec()
	LapSpy_ground_raster.lap("ground_raster:473")
	var table: GroundTable = input.table
	LapSpy_ground_raster.lap("ground_raster:474")
	var west: int = input.west
	LapSpy_ground_raster.lap("ground_raster:475")
	var north: int = input.north
	LapSpy_ground_raster.lap("ground_raster:476")
	var width: int = input.width
	LapSpy_ground_raster.lap("ground_raster:477")
	var height: int = input.height
	LapSpy_ground_raster.lap("ground_raster:478")
	var base := Base.new()
	LapSpy_ground_raster.lap("ground_raster:479")
	base.setup(west, north, width, height, table.rank_count)
	LapSpy_ground_raster.lap("ground_raster:480")
	base.ground = input.ground
	LapSpy_ground_raster.lap("ground_raster:481")
	base.enabled = input.enabled
	LapSpy_ground_raster.lap("ground_raster:482")
	base.secrets = input.secrets
	LapSpy_ground_raster.lap("ground_raster:483")
	base.asked = input.asked
	LapSpy_ground_raster.lap("ground_raster:484")
	var mask: PackedByteArray = base.mask
	LapSpy_ground_raster.lap("ground_raster:485")
	var grounds: PackedByteArray = base.grounds
	LapSpy_ground_raster.lap("ground_raster:486")
	var ground_owner: PackedInt32Array = base.ground_owner
	LapSpy_ground_raster.lap("ground_raster:487")
	var partial: Dictionary = base.partial
	LapSpy_ground_raster.lap("ground_raster:488")
	var drawn_rooms: Dictionary[String, bool] = base.drawn_rooms
	LapSpy_ground_raster.lap("ground_raster:489")
	var ids: PackedStringArray = table.ids
	LapSpy_ground_raster.lap("ground_raster:490")
	var rects: PackedVector2Array = table.rects
	LapSpy_ground_raster.lap("ground_raster:491")
	var colours: PackedColorArray = table.colours
	LapSpy_ground_raster.lap("ground_raster:492")
	var kinds: PackedByteArray = table.kinds
	LapSpy_ground_raster.lap("ground_raster:493")
	var widths_of: PackedColorArray = table.roads
	LapSpy_ground_raster.lap("ground_raster:494")
	var secret: PackedByteArray = table.secret
	LapSpy_ground_raster.lap("ground_raster:495")
	var ranks: PackedInt32Array = table.ranks
	LapSpy_ground_raster.lap("ground_raster:496")
	var bare: PackedByteArray = input.bare
	LapSpy_ground_raster.lap("ground_raster:497")
	var some_bare: bool = not bare.is_empty()
	LapSpy_ground_raster.lap("ground_raster:498")
	var enabled: bool = input.enabled
	LapSpy_ground_raster.lap("ground_raster:499")
	var visited: Dictionary = input.visited
	LapSpy_ground_raster.lap("ground_raster:500")
	var stride: int = width * MASK_TEXELS
	LapSpy_ground_raster.lap("ground_raster:501")
	var none := Color(0, 0, 0, 0)
	LapSpy_ground_raster.lap("ground_raster:502")
	var texels: int = 0
	LapSpy_ground_raster.lap("ground_raster:503")
	for row: int in range(ids.size()):
		LapSpy_ground_raster.lap("ground_raster:504")
		var id: String = ids[row]
		LapSpy_ground_raster.lap("ground_raster:505")
		if id.is_empty() or (enabled and not visited.has(id)):
			LapSpy_ground_raster.lap("ground_raster:506")
			continue
		LapSpy_ground_raster.lap("ground_raster:507")
		var rect := Rect2(rects[row * 2], rects[row * 2 + 1])
		LapSpy_ground_raster.lap("ground_raster:508")
		var x: float = rect.position.x + 0.5
		LapSpy_ground_raster.lap("ground_raster:509")
		var y: float = rect.position.y + 0.5
		LapSpy_ground_raster.lap("ground_raster:510")
		var i: int = int(x) - west
		LapSpy_ground_raster.lap("ground_raster:511")
		var j: int = north - int(y)
		LapSpy_ground_raster.lap("ground_raster:512")
		var painted: bool = not (some_bare and bare[row] != 0)
		LapSpy_ground_raster.lap("ground_raster:513")
		if rect.size != Vector2.ONE or x != floorf(x) or y != floorf(y) or secret[row] != 0 \
				or i < 0 or j < 0 or i >= width or j >= height:
			LapSpy_ground_raster.lap("ground_raster:515")
			base.texels = texels
			LapSpy_ground_raster.lap("ground_raster:516")
			base.cut_room(id, rect)
			LapSpy_ground_raster.lap("ground_raster:517")
			texels = base.texels
			LapSpy_ground_raster.lap("ground_raster:518")
			if painted:
				LapSpy_ground_raster.lap("ground_raster:519")
				var known: Color = widths_of[row]
				LapSpy_ground_raster.lap("ground_raster:520")
				if secret[row] != 0:
					LapSpy_ground_raster.lap("ground_raster:521")
					known = GroundTable.known_roads(known, id, table.secret_sides[row], enabled, input.secrets)
				LapSpy_ground_raster.lap("ground_raster:522")
				base.paint_room(id, rect, colours[row], kinds[row], known, secret[row] != 0, ranks[row])
			LapSpy_ground_raster.lap("ground_raster:523")
			continue
		LapSpy_ground_raster.lap("ground_raster:524")
		drawn_rooms[id] = true
		LapSpy_ground_raster.lap("ground_raster:525")
		for b: int in range(MASK_TEXELS):
			LapSpy_ground_raster.lap("ground_raster:526")
			for a: int in range(MASK_TEXELS):
				LapSpy_ground_raster.lap("ground_raster:527")
				var texel: int = (j * MASK_TEXELS + b) * stride + i * MASK_TEXELS + a
				LapSpy_ground_raster.lap("ground_raster:528")
				if mask[texel] == 0:
					LapSpy_ground_raster.lap("ground_raster:529")
					mask[texel] = 255
					LapSpy_ground_raster.lap("ground_raster:530")
					texels += 1
					LapSpy_ground_raster.lap("ground_raster:531")
					if not partial.is_empty():
						LapSpy_ground_raster.lap("ground_raster:532")
						partial.erase(texel)
		LapSpy_ground_raster.lap("ground_raster:533")
		if not painted:
			LapSpy_ground_raster.lap("ground_raster:534")
			continue
		LapSpy_ground_raster.lap("ground_raster:535")
		var at: int = j * width + i
		LapSpy_ground_raster.lap("ground_raster:536")
		var tint: Color = colours[row]
		LapSpy_ground_raster.lap("ground_raster:537")
		var priority: int = ranks[row] + 1
		LapSpy_ground_raster.lap("ground_raster:538")
		if priority >= ground_owner[at]:
			LapSpy_ground_raster.lap("ground_raster:539")
			ground_owner[at] = priority
			LapSpy_ground_raster.lap("ground_raster:540")
			grounds[at * 4] = tint.r8
			LapSpy_ground_raster.lap("ground_raster:541")
			grounds[at * 4 + 1] = tint.g8
			LapSpy_ground_raster.lap("ground_raster:542")
			grounds[at * 4 + 2] = tint.b8
			LapSpy_ground_raster.lap("ground_raster:543")
			grounds[at * 4 + 3] = kind_byte(kinds[row])
		LapSpy_ground_raster.lap("ground_raster:544")
		var widths: Color = widths_of[row]
		LapSpy_ground_raster.lap("ground_raster:545")
		if widths != none:
			LapSpy_ground_raster.lap("ground_raster:546")
			base.paint_offsets(id, Vector2i(int(x), int(y)), widths, priority)
			LapSpy_ground_raster.lap("ground_raster:547")
			base.paint(Vector2i(int(x), int(y)), priority, tint, kinds[row], widths)
	LapSpy_ground_raster.lap("ground_raster:548")
	base.texels = texels
	LapSpy_ground_raster.lap("ground_raster:549")
	var rooms_us: int = Time.get_ticks_usec() - started
	LapSpy_ground_raster.lap("ground_raster:550")
	var spaces_started: int = Time.get_ticks_usec()
	LapSpy_ground_raster.lap("ground_raster:551")
	for foot: Dictionary in input.feet:
		LapSpy_ground_raster.lap("ground_raster:552")
		var foot_drawn: bool = foot["drawn"]
		LapSpy_ground_raster.lap("ground_raster:553")
		if foot_drawn:
			LapSpy_ground_raster.lap("ground_raster:554")
			base.add_foot(foot)
	LapSpy_ground_raster.lap("ground_raster:555")
	var spaces_us: int = Time.get_ticks_usec() - spaces_started
	LapSpy_ground_raster.lap("ground_raster:556")
	base.paths_on = input.paths_on
	LapSpy_ground_raster.lap("ground_raster:557")
	if input.paths_on:
		LapSpy_ground_raster.lap("ground_raster:558")
		base.paths = input.paths
		LapSpy_ground_raster.lap("ground_raster:559")
		base.show_paths(input.enabled, visited, input.secrets)
	LapSpy_ground_raster.lap("ground_raster:560")
	var mip_started: int = Time.get_ticks_usec()
	LapSpy_ground_raster.lap("ground_raster:561")
	var chain := PackedByteArray()
	LapSpy_ground_raster.lap("ground_raster:562")
	if input.mipmaps:
		LapSpy_ground_raster.lap("ground_raster:563")
		chain = chain_of(base.mask, width * MASK_TEXELS, height * MASK_TEXELS)
	LapSpy_ground_raster.lap("ground_raster:564")
	base.ground = null
	LapSpy_ground_raster.lap("ground_raster:565")
	base.enabled = false
	LapSpy_ground_raster.lap("ground_raster:566")
	base.secrets = {}
	LapSpy_ground_raster.lap("ground_raster:567")
	return {"input": input, "base": base, "chain": chain, "rooms_us": rooms_us, "spaces_us": spaces_us,
		"mip_us": Time.get_ticks_usec() - mip_started, "us": Time.get_ticks_usec() - started}

static func index_work(layout: MapLayout, ids: PackedStringArray) -> Dictionary:
	LapSpy_ground_raster.lap("ground_raster:571")
	var started: int = Time.get_ticks_usec()
	LapSpy_ground_raster.lap("ground_raster:572")
	var cells: Dictionary[Vector2i, Array] = {}
	LapSpy_ground_raster.lap("ground_raster:573")
	var rects: Dictionary[String, Rect2] = {}
	LapSpy_ground_raster.lap("ground_raster:574")
	for id: String in ids:
		LapSpy_ground_raster.lap("ground_raster:575")
		var rect: Rect2 = layout.rect_of(id)
		LapSpy_ground_raster.lap("ground_raster:576")
		rects[id] = rect
		LapSpy_ground_raster.lap("ground_raster:577")
		for cell: Vector2i in index_cells(rect):
			LapSpy_ground_raster.lap("ground_raster:578")
			if cells.has(cell):
				LapSpy_ground_raster.lap("ground_raster:579")
				cells[cell].append(id)
			else:
				LapSpy_ground_raster.lap("ground_raster:581")
				cells[cell] = [id]
	LapSpy_ground_raster.lap("ground_raster:582")
	return {"cells": cells, "rects": rects, "us": Time.get_ticks_usec() - started}

static func index_cells(rect: Rect2) -> Array[Vector2i]:
	LapSpy_ground_raster.lap("ground_raster:585")
	var cells: Array[Vector2i] = []
	LapSpy_ground_raster.lap("ground_raster:586")
	var middle := Vector2i(roundi(rect.get_center().x), roundi(rect.get_center().y))
	LapSpy_ground_raster.lap("ground_raster:587")
	if rect.size == Vector2.ONE and Vector2(middle) - Vector2(0.5, 0.5) == rect.position:
		LapSpy_ground_raster.lap("ground_raster:588")
		cells.append(middle)
		LapSpy_ground_raster.lap("ground_raster:589")
		return cells
	LapSpy_ground_raster.lap("ground_raster:590")
	for y: int in range(floori(rect.position.y + 0.5 + INDEX_EPSILON), ceili(rect.end.y + 0.5 - INDEX_EPSILON)):
		LapSpy_ground_raster.lap("ground_raster:591")
		for x: int in range(floori(rect.position.x + 0.5 + INDEX_EPSILON), ceili(rect.end.x + 0.5 - INDEX_EPSILON)):
			LapSpy_ground_raster.lap("ground_raster:592")
			cells.append(Vector2i(x, y))
	LapSpy_ground_raster.lap("ground_raster:593")
	if not cells.has(middle):
		LapSpy_ground_raster.lap("ground_raster:594")
		cells.append(middle)
	LapSpy_ground_raster.lap("ground_raster:595")
	return cells


static func seen_marks(base: Base, west: int, north: int, width: int, height: int, rects: Array[Rect2]) -> Dictionary[int, int]:
	LapSpy_ground_raster.lap("ground_raster:599")
	var marks: Dictionary[int, int] = {}
	LapSpy_ground_raster.lap("ground_raster:600")
	if rects.is_empty():
		LapSpy_ground_raster.lap("ground_raster:601")
		return marks
	LapSpy_ground_raster.lap("ground_raster:602")
	var drawn: bool = base != null
	LapSpy_ground_raster.lap("ground_raster:603")
	var bytes: PackedByteArray = base.mask if drawn else PackedByteArray()
	LapSpy_ground_raster.lap("ground_raster:604")
	var covers: Dictionary = base.foot_cover if drawn else {}
	LapSpy_ground_raster.lap("ground_raster:605")
	var prior: Dictionary = base.partial if drawn else {}
	LapSpy_ground_raster.lap("ground_raster:606")
	var partial: Dictionary = {}
	LapSpy_ground_raster.lap("ground_raster:607")
	var per_cell: int = MASK_TEXELS
	LapSpy_ground_raster.lap("ground_raster:608")
	var stride: int = width * per_cell
	LapSpy_ground_raster.lap("ground_raster:609")
	var side: float = 1.0 / per_cell
	LapSpy_ground_raster.lap("ground_raster:610")
	for rect: Rect2 in rects:
		LapSpy_ground_raster.lap("ground_raster:611")
		var first_i: int = maxi(0, floori((rect.position.x - west + 0.5) * per_cell + 0.0001))
		LapSpy_ground_raster.lap("ground_raster:612")
		var end_i: int = mini(stride, ceili((rect.end.x - west + 0.5) * per_cell - 0.0001))
		LapSpy_ground_raster.lap("ground_raster:613")
		var first_j: int = maxi(0, floori((north + 0.5 - rect.end.y) * per_cell + 0.0001))
		LapSpy_ground_raster.lap("ground_raster:614")
		var end_j: int = mini(height * per_cell, ceili((north + 0.5 - rect.position.y) * per_cell - 0.0001))
		LapSpy_ground_raster.lap("ground_raster:615")
		for j: int in range(first_j, end_j):
			LapSpy_ground_raster.lap("ground_raster:616")
			for i: int in range(first_i, end_i):
				LapSpy_ground_raster.lap("ground_raster:617")
				var at: int = j * stride + i
				LapSpy_ground_raster.lap("ground_raster:618")
				var was: int = marks.get(at, bytes[at] if drawn else 0)
				LapSpy_ground_raster.lap("ground_raster:619")
				var under: bool = covers.has(at)
				LapSpy_ground_raster.lap("ground_raster:620")
				if was == 255 and not under:
					LapSpy_ground_raster.lap("ground_raster:621")
					continue
				LapSpy_ground_raster.lap("ground_raster:622")
				var texel_west: float = west - 0.5 + float(i) / per_cell
				LapSpy_ground_raster.lap("ground_raster:623")
				var texel_north: float = north + 0.5 - float(j) / per_cell
				LapSpy_ground_raster.lap("ground_raster:624")
				var cover: int = cover_bits(rect, Rect2(texel_west, texel_north - side, side, side))
				LapSpy_ground_raster.lap("ground_raster:625")
				if cover == 0:
					LapSpy_ground_raster.lap("ground_raster:626")
					continue
				LapSpy_ground_raster.lap("ground_raster:627")
				var held_bits: int = partial.get(at, prior.get(at, 0))
				LapSpy_ground_raster.lap("ground_raster:628")
				var bits: int = held_bits | cover
				LapSpy_ground_raster.lap("ground_raster:629")
				partial[at] = bits
				LapSpy_ground_raster.lap("ground_raster:630")
				if under:
					LapSpy_ground_raster.lap("ground_raster:631")
					var held_cover: int = covers[at]
					LapSpy_ground_raster.lap("ground_raster:632")
					var value: int = texel_value(bits, held_cover)
					LapSpy_ground_raster.lap("ground_raster:633")
					if value != was:
						LapSpy_ground_raster.lap("ground_raster:634")
						marks[at] = value
				elif bits == COVER_ALL:
					LapSpy_ground_raster.lap("ground_raster:636")
					marks[at] = 255
	LapSpy_ground_raster.lap("ground_raster:637")
	return marks

static func mark_in(bytes: PackedByteArray, rect: Rect2, partial: Dictionary, box_west: int, box_north: int, width: int, height: int,
		value: int = 255) -> int:
	LapSpy_ground_raster.lap("ground_raster:641")
	var per_cell: int = MASK_TEXELS
	LapSpy_ground_raster.lap("ground_raster:642")
	var stride: int = width * per_cell
	LapSpy_ground_raster.lap("ground_raster:643")
	var first_i: int = maxi(0, floori((rect.position.x - box_west + 0.5) * per_cell + 0.0001))
	LapSpy_ground_raster.lap("ground_raster:644")
	var end_i: int = mini(stride, ceili((rect.end.x - box_west + 0.5) * per_cell - 0.0001))
	LapSpy_ground_raster.lap("ground_raster:645")
	var first_j: int = maxi(0, floori((box_north + 0.5 - rect.end.y) * per_cell + 0.0001))
	LapSpy_ground_raster.lap("ground_raster:646")
	var end_j: int = mini(height * per_cell, ceili((box_north + 0.5 - rect.position.y) * per_cell - 0.0001))
	LapSpy_ground_raster.lap("ground_raster:647")
	var added: int = 0
	LapSpy_ground_raster.lap("ground_raster:648")
	for j: int in range(first_j, end_j):
		LapSpy_ground_raster.lap("ground_raster:649")
		for i: int in range(first_i, end_i):
			LapSpy_ground_raster.lap("ground_raster:650")
			var at: int = j * stride + i
			LapSpy_ground_raster.lap("ground_raster:651")
			if bytes[at] != 0:
				LapSpy_ground_raster.lap("ground_raster:652")
				continue
			LapSpy_ground_raster.lap("ground_raster:653")
			var west: float = box_west - 0.5 + float(i) / per_cell
			LapSpy_ground_raster.lap("ground_raster:654")
			var north: float = box_north + 0.5 - float(j) / per_cell
			LapSpy_ground_raster.lap("ground_raster:655")
			var held_bits: int = partial.get(at, 0)
			LapSpy_ground_raster.lap("ground_raster:656")
			var bits: int = held_bits | cover_bits(rect, Rect2(west, north - 1.0 / per_cell, 1.0 / per_cell, 1.0 / per_cell))
			LapSpy_ground_raster.lap("ground_raster:657")
			if bits == COVER_ALL:
				LapSpy_ground_raster.lap("ground_raster:658")
				bytes[at] = value
				LapSpy_ground_raster.lap("ground_raster:659")
				partial.erase(at)
				LapSpy_ground_raster.lap("ground_raster:660")
				added += 1
			elif bits != 0:
				LapSpy_ground_raster.lap("ground_raster:662")
				partial[at] = bits
	LapSpy_ground_raster.lap("ground_raster:663")
	return added


static func mip_sizes(width: int, height: int) -> Array[Vector2i]:
	LapSpy_ground_raster.lap("ground_raster:667")
	var sizes: Array[Vector2i] = [Vector2i(width, height)]
	LapSpy_ground_raster.lap("ground_raster:668")
	while width > 1 or height > 1:
		LapSpy_ground_raster.lap("ground_raster:669")
		width = maxi(width >> 1, 1)
		LapSpy_ground_raster.lap("ground_raster:670")
		height = maxi(height >> 1, 1)
		LapSpy_ground_raster.lap("ground_raster:671")
		sizes.append(Vector2i(width, height))
	LapSpy_ground_raster.lap("ground_raster:672")
	return sizes

static func chain_of(level0: PackedByteArray, width: int, height: int) -> PackedByteArray:
	LapSpy_ground_raster.lap("ground_raster:675")
	var image := Image.create_from_data(width, height, false, Image.FORMAT_R8, level0)
	LapSpy_ground_raster.lap("ground_raster:676")
	image.generate_mipmaps()
	LapSpy_ground_raster.lap("ground_raster:677")
	return image.get_data()

static func mipmap_work(level0: PackedByteArray, previous: PackedByteArray, width: int, height: int,
		tiles: Array[Vector2i]) -> Dictionary:
	LapSpy_ground_raster.lap("ground_raster:681")
	var started: int = Time.get_ticks_usec()
	LapSpy_ground_raster.lap("ground_raster:682")
	var sizes: Array[Vector2i] = mip_sizes(width, height)
	LapSpy_ground_raster.lap("ground_raster:683")
	var chain: PackedByteArray = level0
	LapSpy_ground_raster.lap("ground_raster:684")
	if tiles.is_empty():
		LapSpy_ground_raster.lap("ground_raster:685")
		chain = chain_of(level0, width, height)
	else:
		LapSpy_ground_raster.lap("ground_raster:687")
		chain.append_array(previous.slice(width * height))
		LapSpy_ground_raster.lap("ground_raster:688")
		var below: int = 0
		LapSpy_ground_raster.lap("ground_raster:689")
		var offset: int = width * height
		LapSpy_ground_raster.lap("ground_raster:690")
		for level: int in range(1, sizes.size()):
			LapSpy_ground_raster.lap("ground_raster:691")
			var under: Vector2i = sizes[level - 1]
			LapSpy_ground_raster.lap("ground_raster:692")
			var size: Vector2i = sizes[level]
			LapSpy_ground_raster.lap("ground_raster:693")
			var right: int = 0 if under.x == 1 else 1
			LapSpy_ground_raster.lap("ground_raster:694")
			var down: int = 0 if under.y == 1 else under.x
			LapSpy_ground_raster.lap("ground_raster:695")
			var blocks: Dictionary[Rect2i, bool] = {}
			LapSpy_ground_raster.lap("ground_raster:696")
			for tile: Vector2i in tiles:
				LapSpy_ground_raster.lap("ground_raster:697")
				var first := Vector2i((tile.x * MIP_TILE) >> level, (tile.y * MIP_TILE) >> level)
				LapSpy_ground_raster.lap("ground_raster:698")
				var end := Vector2i(mini(((tile.x * MIP_TILE + MIP_TILE - 1) >> level) + 1, size.x),
					mini(((tile.y * MIP_TILE + MIP_TILE - 1) >> level) + 1, size.y))
				LapSpy_ground_raster.lap("ground_raster:700")
				if end.x > first.x and end.y > first.y:
					LapSpy_ground_raster.lap("ground_raster:701")
					blocks[Rect2i(first, end - first)] = true
			LapSpy_ground_raster.lap("ground_raster:702")
			for block: Rect2i in blocks:
				LapSpy_ground_raster.lap("ground_raster:703")
				for y: int in range(block.position.y, block.end.y):
					LapSpy_ground_raster.lap("ground_raster:704")
					var up: int = below + y * 2 * down
					LapSpy_ground_raster.lap("ground_raster:705")
					var row: int = offset + y * size.x
					LapSpy_ground_raster.lap("ground_raster:706")
					for x: int in range(block.position.x, block.end.x):
						LapSpy_ground_raster.lap("ground_raster:707")
						var at: int = up + x * 2 * right
						LapSpy_ground_raster.lap("ground_raster:708")
						chain[row + x] = (chain[at] + chain[at + right] + chain[at + down] + chain[at + down + right] + 2) >> 2
			LapSpy_ground_raster.lap("ground_raster:709")
			below = offset
			LapSpy_ground_raster.lap("ground_raster:710")
			offset += size.x * size.y
	LapSpy_ground_raster.lap("ground_raster:711")
	return {"chain": chain, "width": width, "height": height, "whole": tiles.is_empty(),
		"us": Time.get_ticks_usec() - started}
