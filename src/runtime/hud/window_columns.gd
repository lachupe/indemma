class_name WindowColumns
extends Container


var columns: int = 1:
	set(value):
		value = clampi(value, 1, maxi(most_columns, 1))
		if value != columns:
			columns = value
			update_minimum_size()
			queue_sort()
var most_columns: int = 4
var column_least: float = 0.0:
	set(value):
		if not is_equal_approx(value, column_least):
			column_least = value
			update_minimum_size()
			queue_sort()
var many_least: float = -1.0:
	set(value):
		if not is_equal_approx(value, many_least):
			many_least = value
			update_minimum_size()
			queue_sort()
var gap: float = float(HudStyle.GAP_COLUMN)
var gap_rows: float = float(HudStyle.GAP_GROUP)

static func spread(sets: Array[WindowColumns], room: Vector2, measure: Callable) -> void:
	var most: int = 1
	for sections: WindowColumns in sets:
		sections.columns = 1
		most = maxi(most, sections.columns_possible())
	for count: int in range(2, most + 1):
		var was: Vector2 = measure.call()
		if was.y <= room.y + 0.5:
			return
		for sections: WindowColumns in sets:
			sections.columns = count
		var now: Vector2 = measure.call()
		if now.x > room.x + 0.5 or now.y >= was.y - 0.5:
			for sections: WindowColumns in sets:
				sections.columns = count - 1
			return

func sections() -> Array[Control]:
	var found: Array[Control] = []
	for child: Node in get_children():
		var control := child as Control
		if control != null and control.visible and not control.top_level:
			found.append(control)
	return found

func columns_possible() -> int:
	return clampi(sections().size(), 1, maxi(most_columns, 1))

func width_for(count: int) -> float:
	var parts: Array[Array] = split(count)
	var wide: float = gap * maxi(parts.size() - 1, 0)
	for part: Array in parts:
		wide += part_width(part, parts.size())
	return wide

func part_width(part: Array, count: int) -> float:
	var widest: float = many_least if count > 1 and many_least >= 0.0 else column_least
	for section: Control in part:
		widest = maxf(widest, section.get_combined_minimum_size().x)
	return ceilf(widest)

func split(count: int) -> Array[Array]:
	var shown: Array[Control] = sections()
	var heights: Array[float] = []
	for section: Control in shown:
		heights.append(section.get_combined_minimum_size().y)
	var parts: int = clampi(count, 1, maxi(shown.size(), 1))
	var cuts: Array[int] = best_cuts(heights, parts, gap_rows)
	var out: Array[Array] = []
	var from: int = 0
	for cut: int in cuts + [shown.size()]:
		out.append(shown.slice(from, cut))
		from = cut
	return out

static func best_cuts(heights: Array[float], parts: int, between: float) -> Array[int]:
	var count: int = heights.size()
	if parts <= 1 or count <= 1:
		return []
	parts = mini(parts, count)
	var run := func(from: int, to: int) -> float:
		var tall: float = 0.0
		for i: int in range(from, to):
			tall += heights[i]
		return tall + between * maxi(to - from - 1, 0)
	var best: Array[Array] = []
	var cut_at: Array[Array] = []
	for k: int in range(parts + 1):
		var row: Array = []
		row.resize(count + 1)
		row.fill(INF)
		best.append(row)
		var at: Array = []
		at.resize(count + 1)
		at.fill(0)
		cut_at.append(at)
	best[0][0] = 0.0
	for k: int in range(1, parts + 1):
		for i: int in range(k, count + 1):
			for j: int in range(k - 1, i):
				var tallest: float = maxf(float(best[k - 1][j]), float(run.call(j, i)))
				if tallest < float(best[k][i]):
					best[k][i] = tallest
					cut_at[k][i] = j
	var cuts: Array[int] = []
	var end: int = count
	for k: int in range(parts, 1, -1):
		end = int(cut_at[k][end])
		cuts.push_front(end)
	return cuts

func column_height(part: Array) -> float:
	var tall: float = 0.0
	for section: Control in part:
		tall += section.get_combined_minimum_size().y
	return tall + gap_rows * maxi(part.size() - 1, 0)

func _get_minimum_size() -> Vector2:
	var count: int = mini(columns, columns_possible())
	var tallest: float = 0.0
	for part: Array in split(count):
		tallest = maxf(tallest, column_height(part))
	return Vector2(width_for(count), tallest)


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var parts: Array[Array] = split(mini(columns, columns_possible()))
	var count: int = parts.size()
	var extra: float = floorf(maxf(size.x - width_for(count), 0.0) / float(maxi(count, 1)))
	var x: float = 0.0
	for part: Array in parts:
		var width: float = part_width(part, count) + extra
		var y: float = 0.0
		for section: Control in part:
			var tall: float = section.get_combined_minimum_size().y
			fit_child_in_rect(section, Rect2(x, y, width, tall))
			y += tall + gap_rows
		x += width + gap
