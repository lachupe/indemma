class_name GroundRaster
extends RefCounted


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
	var touched := Rect2()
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
		touched = Rect2()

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
		touched = rect.abs() if not touched.has_area() else touched.merge(rect.abs())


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
	if rect.encloses(texel):
		return COVER_ALL
	var bits: int = 0
	for b: int in range(4):
		var y: float = texel.position.y + texel.size.y * (b + 0.5) / 4.0
		if y < rect.position.y or y >= rect.end.y:
			continue
		for a: int in range(4):
			var x: float = texel.position.x + texel.size.x * (a + 0.5) / 4.0
			if x >= rect.position.x and x < rect.end.x:
				bits |= 1 << (b * 4 + a)
	return bits

static func kind_byte(code: int) -> int:
	return ROOM_KIND_STEP * ((code & GroundTable.KIND_MASK) + 1) + (code >> GroundTable.KIND_BITS)

static func texel_value(room_bits: int, foot: int) -> int:
	if room_bits == COVER_ALL:
		return 255
	if (room_bits | (foot & COVER_ALL)) == COVER_ALL:
		return FOOTPRINT_MARK if foot & FOOT_BLEND else 255
	return 0

static func input_of(table: GroundTable, ground: GroundInput, rows: RoomRowsFile, sight: GroundSight, box: Rect2i,
		paths_on: bool) -> BaseInput:
	var input := BaseInput.new()
	input.table = table
	input.ground = ground
	input.west = box.position.x
	input.north = box.position.y
	input.width = box.size.x
	input.height = box.size.y
	input.enabled = sight.enabled
	input.visited = sight.visited
	input.secrets = sight.secrets
	input.paths_on = paths_on
	if paths_on:
		input.paths = GroundPath.rows(rows)
	var roads: Callable = GroundTable.table_roads(table, sight.enabled, sight.visited)
	for key: String in rows.feet:
		var space := StringName(key)
		var foot: Dictionary = rows.foot(space, not sight.enabled or bool(sight.space_drawn.call(space)))
		var cells: Array = foot["cells"]
		var beside: Array = foot["beside"]
		foot["roads"] = GroundTable.foot_roads(cells, beside, roads)
		input.feet.append(foot)
	return input

static func build(input: BaseInput) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var table: GroundTable = input.table
	var west: int = input.west
	var north: int = input.north
	var width: int = input.width
	var height: int = input.height
	var base := Base.new()
	base.setup(west, north, width, height, table.rank_count)
	base.ground = input.ground
	base.enabled = input.enabled
	base.secrets = input.secrets
	base.asked = input.asked
	var mask: PackedByteArray = base.mask
	var grounds: PackedByteArray = base.grounds
	var ground_owner: PackedInt32Array = base.ground_owner
	var partial: Dictionary = base.partial
	var drawn_rooms: Dictionary[String, bool] = base.drawn_rooms
	var ids: PackedStringArray = table.ids
	var rects: PackedVector2Array = table.rects
	var colours: PackedColorArray = table.colours
	var kinds: PackedByteArray = table.kinds
	var widths_of: PackedColorArray = table.roads
	var secret: PackedByteArray = table.secret
	var ranks: PackedInt32Array = table.ranks
	var bare: PackedByteArray = input.bare
	var some_bare: bool = not bare.is_empty()
	var enabled: bool = input.enabled
	var visited: Dictionary = input.visited
	var stride: int = width * MASK_TEXELS
	var none := Color(0, 0, 0, 0)
	var texels: int = 0
	for row: int in range(ids.size()):
		var id: String = ids[row]
		if id.is_empty() or (enabled and not visited.has(id)):
			continue
		var rect := Rect2(rects[row * 2], rects[row * 2 + 1])
		var x: float = rect.position.x + 0.5
		var y: float = rect.position.y + 0.5
		var i: int = int(x) - west
		var j: int = north - int(y)
		var painted: bool = not (some_bare and bare[row] != 0)
		if rect.size != Vector2.ONE or x != floorf(x) or y != floorf(y) or secret[row] != 0 \
				or i < 0 or j < 0 or i >= width or j >= height:
			base.texels = texels
			base.cut_room(id, rect)
			texels = base.texels
			if painted:
				var known: Color = widths_of[row]
				if secret[row] != 0:
					known = GroundTable.known_roads(known, id, table.secret_sides[row], enabled, input.secrets)
				base.paint_room(id, rect, colours[row], kinds[row], known, secret[row] != 0, ranks[row])
			continue
		drawn_rooms[id] = true
		for b: int in range(MASK_TEXELS):
			for a: int in range(MASK_TEXELS):
				var texel: int = (j * MASK_TEXELS + b) * stride + i * MASK_TEXELS + a
				if mask[texel] == 0:
					mask[texel] = 255
					texels += 1
					if not partial.is_empty():
						partial.erase(texel)
		if not painted:
			continue
		var at: int = j * width + i
		var tint: Color = colours[row]
		var priority: int = ranks[row] + 1
		if priority >= ground_owner[at]:
			ground_owner[at] = priority
			grounds[at * 4] = tint.r8
			grounds[at * 4 + 1] = tint.g8
			grounds[at * 4 + 2] = tint.b8
			grounds[at * 4 + 3] = kind_byte(kinds[row])
		var widths: Color = widths_of[row]
		if widths != none:
			base.paint_offsets(id, Vector2i(int(x), int(y)), widths, priority)
			base.paint(Vector2i(int(x), int(y)), priority, tint, kinds[row], widths)
	base.texels = texels
	var rooms_us: int = Time.get_ticks_usec() - started
	var spaces_started: int = Time.get_ticks_usec()
	for foot: Dictionary in input.feet:
		var foot_drawn: bool = foot["drawn"]
		if foot_drawn:
			base.add_foot(foot)
	var spaces_us: int = Time.get_ticks_usec() - spaces_started
	base.paths_on = input.paths_on
	if input.paths_on:
		base.paths = input.paths
		base.show_paths(input.enabled, visited, input.secrets)
	var mip_started: int = Time.get_ticks_usec()
	var chain := PackedByteArray()
	if input.mipmaps:
		chain = chain_of(base.mask, width * MASK_TEXELS, height * MASK_TEXELS)
	base.ground = null
	base.enabled = false
	base.secrets = {}
	return {"input": input, "base": base, "chain": chain, "rooms_us": rooms_us, "spaces_us": spaces_us,
		"mip_us": Time.get_ticks_usec() - mip_started, "us": Time.get_ticks_usec() - started}

static func index_work(layout: MapLayout, ids: PackedStringArray) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var cells: Dictionary[Vector2i, Array] = {}
	var rects: Dictionary[String, Rect2] = {}
	for id: String in ids:
		var rect: Rect2 = layout.rect_of(id)
		rects[id] = rect
		for cell: Vector2i in index_cells(rect):
			if cells.has(cell):
				cells[cell].append(id)
			else:
				cells[cell] = [id]
	return {"cells": cells, "rects": rects, "us": Time.get_ticks_usec() - started}

static func index_cells(rect: Rect2) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var middle := Vector2i(roundi(rect.get_center().x), roundi(rect.get_center().y))
	if rect.size == Vector2.ONE and Vector2(middle) - Vector2(0.5, 0.5) == rect.position:
		cells.append(middle)
		return cells
	for y: int in range(floori(rect.position.y + 0.5 + INDEX_EPSILON), ceili(rect.end.y + 0.5 - INDEX_EPSILON)):
		for x: int in range(floori(rect.position.x + 0.5 + INDEX_EPSILON), ceili(rect.end.x + 0.5 - INDEX_EPSILON)):
			cells.append(Vector2i(x, y))
	if not cells.has(middle):
		cells.append(middle)
	return cells


static func seen_marks(base: Base, west: int, north: int, width: int, height: int, rects: Array[Rect2]) -> Dictionary[int, int]:
	var marks: Dictionary[int, int] = {}
	if rects.is_empty():
		return marks
	var drawn: bool = base != null
	var bytes: PackedByteArray = base.mask if drawn else PackedByteArray()
	var covers: Dictionary = base.foot_cover if drawn else {}
	var prior: Dictionary = base.partial if drawn else {}
	var partial: Dictionary = {}
	var per_cell: int = MASK_TEXELS
	var stride: int = width * per_cell
	var side: float = 1.0 / per_cell
	for rect: Rect2 in rects:
		var first_i: int = maxi(0, floori((rect.position.x - west + 0.5) * per_cell + 0.0001))
		var end_i: int = mini(stride, ceili((rect.end.x - west + 0.5) * per_cell - 0.0001))
		var first_j: int = maxi(0, floori((north + 0.5 - rect.end.y) * per_cell + 0.0001))
		var end_j: int = mini(height * per_cell, ceili((north + 0.5 - rect.position.y) * per_cell - 0.0001))
		for j: int in range(first_j, end_j):
			for i: int in range(first_i, end_i):
				var at: int = j * stride + i
				var was: int = marks.get(at, bytes[at] if drawn else 0)
				var under: bool = covers.has(at)
				if was == 255 and not under:
					continue
				var texel_west: float = west - 0.5 + float(i) / per_cell
				var texel_north: float = north + 0.5 - float(j) / per_cell
				var cover: int = cover_bits(rect, Rect2(texel_west, texel_north - side, side, side))
				if cover == 0:
					continue
				var held_bits: int = partial.get(at, prior.get(at, 0))
				var bits: int = held_bits | cover
				partial[at] = bits
				if under:
					var held_cover: int = covers[at]
					var value: int = texel_value(bits, held_cover)
					if value != was:
						marks[at] = value
				elif bits == COVER_ALL:
					marks[at] = 255
	return marks

static func mark_in(bytes: PackedByteArray, rect: Rect2, partial: Dictionary, box_west: int, box_north: int, width: int, height: int,
		value: int = 255) -> int:
	var per_cell: int = MASK_TEXELS
	var stride: int = width * per_cell
	var first_i: int = maxi(0, floori((rect.position.x - box_west + 0.5) * per_cell + 0.0001))
	var end_i: int = mini(stride, ceili((rect.end.x - box_west + 0.5) * per_cell - 0.0001))
	var first_j: int = maxi(0, floori((box_north + 0.5 - rect.end.y) * per_cell + 0.0001))
	var end_j: int = mini(height * per_cell, ceili((box_north + 0.5 - rect.position.y) * per_cell - 0.0001))
	var added: int = 0
	for j: int in range(first_j, end_j):
		for i: int in range(first_i, end_i):
			var at: int = j * stride + i
			if bytes[at] != 0:
				continue
			var west: float = box_west - 0.5 + float(i) / per_cell
			var north: float = box_north + 0.5 - float(j) / per_cell
			var held_bits: int = partial.get(at, 0)
			var bits: int = held_bits | cover_bits(rect, Rect2(west, north - 1.0 / per_cell, 1.0 / per_cell, 1.0 / per_cell))
			if bits == COVER_ALL:
				bytes[at] = value
				partial.erase(at)
				added += 1
			elif bits != 0:
				partial[at] = bits
	return added


static func mip_sizes(width: int, height: int) -> Array[Vector2i]:
	var sizes: Array[Vector2i] = [Vector2i(width, height)]
	while width > 1 or height > 1:
		width = maxi(width >> 1, 1)
		height = maxi(height >> 1, 1)
		sizes.append(Vector2i(width, height))
	return sizes

static func chain_of(level0: PackedByteArray, width: int, height: int) -> PackedByteArray:
	var image := Image.create_from_data(width, height, false, Image.FORMAT_R8, level0)
	image.generate_mipmaps()
	return image.get_data()

static func mipmap_work(level0: PackedByteArray, previous: PackedByteArray, width: int, height: int,
		tiles: Array[Vector2i]) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var sizes: Array[Vector2i] = mip_sizes(width, height)
	var chain: PackedByteArray = level0
	if tiles.is_empty():
		chain = chain_of(level0, width, height)
	else:
		chain.append_array(previous.slice(width * height))
		var below: int = 0
		var offset: int = width * height
		for level: int in range(1, sizes.size()):
			var under: Vector2i = sizes[level - 1]
			var size: Vector2i = sizes[level]
			var right: int = 0 if under.x == 1 else 1
			var down: int = 0 if under.y == 1 else under.x
			var blocks: Dictionary[Rect2i, bool] = {}
			for tile: Vector2i in tiles:
				var first := Vector2i((tile.x * MIP_TILE) >> level, (tile.y * MIP_TILE) >> level)
				var end := Vector2i(mini(((tile.x * MIP_TILE + MIP_TILE - 1) >> level) + 1, size.x),
					mini(((tile.y * MIP_TILE + MIP_TILE - 1) >> level) + 1, size.y))
				if end.x > first.x and end.y > first.y:
					blocks[Rect2i(first, end - first)] = true
			for block: Rect2i in blocks:
				for y: int in range(block.position.y, block.end.y):
					var up: int = below + y * 2 * down
					var row: int = offset + y * size.x
					for x: int in range(block.position.x, block.end.x):
						var at: int = up + x * 2 * right
						chain[row + x] = (chain[at] + chain[at + right] + chain[at + down] + chain[at + down + right] + 2) >> 2
			below = offset
			offset += size.x * size.y
	return {"chain": chain, "width": width, "height": height, "whole": tiles.is_empty(),
		"us": Time.get_ticks_usec() - started}
