extends ScrollContainer

## Virtual list/grid: visual ordering is an index map, never a mutation of source items.
const Slot = preload("res://src/runtime/hud/item_slot.gd")
var owner_window: Object
var role: String = "inventory"
var tab: String = ""
var entries: Array = []
var order: Array[int] = []
var stack_mode: bool = true
var stack_counts: Dictionary = {}
var representatives: Dictionary = {}
var query: String = ""
var category: String = ""
var sort_mode: int = 0
var grid_mode: bool = false
var canvas := Control.new()
var pool: Array[Control] = []
var revision: int = 0
var _rebuilding: bool = false

func _init() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	vertical_scroll_mode = SCROLL_MODE_AUTO
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(180, 80)
	mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(canvas)
	get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: render_visible())
	resized.connect(render_visible)
	set_drag_forwarding(Callable(), _accept_background, _drop_background)
	canvas.set_drag_forwarding(Callable(), _accept_background, _drop_background)

func set_items(items: Array, location: String, container: String = "") -> void:
	entries = items
	role = location
	tab = container
	revision += 1
	rebuild()

func rebuild() -> void:
	order.clear()
	stack_counts.clear()
	representatives.clear()
	var groups: Dictionary = {}
	for i: int in range(entries.size()):
		var item: Dictionary = entries[i]
		if not query.is_empty() and not query.to_lower() in str(item.get("name", "")).to_lower():
			continue
		if not category.is_empty() and owner_window != null:
			if owner_window.classifier.classify(str(item.get("name", ""))).category != category:
				continue
		var key: String = stack_key(item) if stack_mode and role != "recipient" else ""
		if not key.is_empty() and groups.has(key):
			var first: int = int(groups[key])
			stack_counts[first] += maxi(1, int(item.get("count", 1)))
			representatives[i] = first
			continue
		if not key.is_empty():
			groups[key] = i
		representatives[i] = i
		stack_counts[i] = maxi(1, int(item.get("count", 1)))
		order.append(i)
	if sort_mode != 0:
		order.sort_custom(func(a: int, b: int) -> bool:
			var left: String = str(entries[a].get("name", "")).to_lower()
			var right: String = str(entries[b].get("name", "")).to_lower()
			if sort_mode == 2 and owner_window != null:
				left = str(owner_window.classifier.classify(left).category) + left
				right = str(owner_window.classifier.classify(right).category) + right
			return a < b if left == right else left.naturalnocasecmp_to(right) < 0)
	render_visible()

## Stacks are a view only: keep raw server ordering and individual container identities. A corpse, and anything
## MMapper calls a container, keeps its own row too: two of them alike in name can differ (one already butchered,
## one looted), and each row's verbs name its own (FIX.29: the second corpse could not be reached).
func stack_key(item: Dictionary) -> String:
	if owner_window == null or owner_window.classifier.classify(str(item.get("name", ""))).container:
		return ""
	if item.get("container") == true or "corpse" in str(item.get("name", "")).to_lower():
		return ""
	var flags: Array = Array(item.get("flags", []))
	flags.sort()
	return JSON.stringify([item.get("name", ""), item.get("condition"), flags,
		item.get("guessed", false), item.get("pickup_keyword", "")])

func visible_quantity() -> int:
	var total: int = 0
	for index: int in order:
		total += int(stack_counts.get(index, 1))
	return total

func columns() -> int:
	return maxi(1, int((size.x - 16) / 52.0)) if grid_mode else 1

func row_height() -> float:
	return 52.0 if grid_mode else 36.0

func render_visible() -> void:
	if _rebuilding or owner_window == null:
		return
	_rebuilding = true
	var cols: int = columns()
	var step: float = row_height()
	canvas.custom_minimum_size = Vector2(0, maxf(1, ceil(order.size() / float(cols)) * step))
	# Synchronize immediately: a tab switch can be followed by navigation before layout runs.
	get_v_scroll_bar().max_value = maxf(size.y, canvas.custom_minimum_size.y)
	get_v_scroll_bar().page = size.y
	var first: int = maxi(0, int(scroll_vertical / step) - 1) * cols
	var count: int = mini(maxi(0, order.size() - first), (int(size.y / step) + 3) * cols)
	while pool.size() < count:
		var cell := Slot.new(0)
		cell.window = owner_window
		canvas.add_child(cell)
		pool.append(cell)
	for i: int in range(pool.size()):
		var cell: Control = pool[i]
		cell.visible = i < count
		if i >= count:
			continue
		var visual: int = first + i
		var original: int = order[visual]
		cell.role = role
		cell.tab = str(entries[original].get("recipient_id", tab))
		cell.position = Vector2((visual % cols) * 52, int(visual / cols) * step)
		cell.size = Vector2(48, 48) if grid_mode else Vector2(maxf(100, size.x - 16), 34)
		cell.set_list_mode(not grid_mode)
		var displayed: Dictionary = entries[original].duplicate(true)
		displayed["count"] = int(stack_counts.get(original, displayed.get("count", 1)))
		owner_window.put(cell, displayed, original)
		cell.observed_item = entries[original]
	_rebuilding = false

## Used by keyboard/fixture navigation as well as tests; scrolling does not change identity.
func cell_for(original: int) -> Control:
	original = int(representatives.get(original, original))
	for cell: Control in pool:
		if cell.visible and cell.index == original:
			var rect := Rect2(cell.position, cell.size)
			if rect.position.y >= scroll_vertical and rect.end.y <= scroll_vertical + size.y:
				return cell
	var visual: int = order.find(original)
	if visual < 0:
		return null
	scroll_vertical = int(int(visual / columns()) * row_height())
	render_visible()
	for cell: Control in pool:
		if cell.visible and cell.index == original:
			return cell
	return null

func target() -> Dictionary:
	return {"role": role, "tab": tab, "index": -1}

func _accept_background(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and owner_window != null and owner_window.can_transfer(data, target())

func _drop_background(_at: Vector2, data: Variant) -> void:
	if data is Dictionary and owner_window != null:
		owner_window.transfer(data, target())
