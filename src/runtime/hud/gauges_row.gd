class_name GaugesRow
extends HFlowContainer

signal changed
signal told(label: String, value: String, colour: String)

const MAX_GAUGES: int = 8
const MAX_NAME: int = 24
const MAX_VALUE: int = 48

var entries: Array[Dictionary] = []
var pills: Dictionary = {}
var _next_id: int = 0
var _timer := Timer.new()
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0

func _init() -> void:
	name = "GaugesRow"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = FlowContainer.ALIGNMENT_END
	add_theme_constant_override("h_separation", HudStyle.GAP)
	add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	_timer.name = "ExpiryTimer"
	_timer.one_shot = true
	_timer.timeout.connect(advance)
	add_child(_timer)
	HudStyle.on_theme(self, repaint)
	visible = false

func _enter_tree() -> void:
	sync_timer()

func now() -> float:
	return float(clock.call())

func set_gauge(label: String, value: String, colour: String = "", duration: float = 0.0, bold: bool = false) -> String:
	advance()
	var clean_label: String = label.strip_edges()
	var clean_value: String = value.strip_edges()
	if clean_label.is_empty():
		return "wants a name before ="
	if clean_label.length() > MAX_NAME:
		return "name is longer than %d characters" % MAX_NAME
	for forbidden: String in ["=", "{", "}", ";"]:
		if forbidden in clean_label:
			return "name cannot contain %s" % forbidden
	if clean_value.is_empty():
		remove(clean_label)
		return ""
	if clean_value.length() > MAX_VALUE:
		return "value is longer than %d characters" % MAX_VALUE
	var until: float = INF if duration <= 0.0 else now() + duration
	var found: int = index_of(clean_label)
	var entry: Dictionary = {
		"name": clean_label,
		"value": clean_value,
		"colour": colour,
		"bold": bold,
		"until": until,
	}
	if found >= 0:
		entries[found] = entry
	else:
		if entries.size() >= MAX_GAUGES:
			return "at most %d gauges" % MAX_GAUGES
		var pill := Button.new()
		pill.name = "Gauge%d" % _next_id
		_next_id += 1
		HudStyle.variable_pill(pill, "")
		HudStyle.shadowed(pill)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.focus_mode = Control.FOCUS_NONE
		pill.clip_text = true
		pill.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		pill.custom_minimum_size.y = HudStyle.HIT
		add_child(pill)
		pills[clean_label] = pill
		entries.append(entry)
	apply_style(pills[clean_label] as Button, entry)
	visible = true
	sync_timer()
	told.emit(clean_label, clean_value, colour)
	changed.emit()
	return ""

func remove(label: String) -> bool:
	var clean_label: String = label.strip_edges()
	var found: int = index_of(clean_label)
	if found < 0:
		return false
	entries.remove_at(found)
	var pill: Button = pills.get(clean_label) as Button
	pills.erase(clean_label)
	if pill != null:
		remove_child(pill)
		pill.queue_free()
	visible = not entries.is_empty()
	sync_timer()
	changed.emit()
	return true

func clear() -> void:
	if entries.is_empty() and pills.is_empty():
		visible = false
		_timer.stop()
		return
	for pill: Button in pills.values():
		if pill != null:
			remove_child(pill)
			pill.queue_free()
	pills.clear()
	entries.clear()
	visible = false
	_timer.stop()
	changed.emit()

func value_of(label: String) -> String:
	advance()
	var found: int = index_of(label.strip_edges())
	return str(entries[found]["value"]) if found >= 0 else ""

func entry_of(label: String) -> Dictionary:
	advance()
	var found: int = index_of(label.strip_edges())
	return (entries[found] as Dictionary).duplicate() if found >= 0 else {}

func listing() -> String:
	advance()
	if entries.is_empty():
		return "No gauges set."
	var parts: PackedStringArray = []
	for entry: Dictionary in entries:
		parts.append("%s=%s" % [entry["name"], entry["value"]])
	return "Gauges: " + ", ".join(parts)

func pill_width(pill: Button) -> float:
	var font: Font = pill.get_theme_font("font")
	var font_size: int = pill.get_theme_font_size("font_size")
	var box: StyleBox = pill.get_theme_stylebox("normal")
	var pad: float = ceilf(box.content_margin_left + box.content_margin_right) + 4.0 if box != null else 20.0
	return ceilf(font.get_string_size(pill.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x) + pad

func fit_size(most: float) -> Vector2:
	var limit: float = floorf(most)
	if entries.is_empty() or limit <= 0.0:
		return Vector2.ZERO
	var row_w: float = 0.0
	var row_h: float = 0.0
	var total_h: float = 0.0
	var rows: int = 0
	for entry: Dictionary in entries:
		var pill: Button = pills.get(str(entry["name"])) as Button
		if pill == null:
			continue
		var item_w: float = minf(limit, pill_width(pill))
		pill.custom_minimum_size.x = item_w
		var item_h: float = maxf(HudStyle.HIT, ceilf(pill.get_combined_minimum_size().y))
		if rows == 0:
			rows = 1
			row_w = item_w
			row_h = item_h
		elif row_w + float(HudStyle.GAP) + item_w <= limit:
			row_w += float(HudStyle.GAP) + item_w
			row_h = maxf(row_h, item_h)
		else:
			total_h += row_h + float(HudStyle.GAP_ROW)
			rows += 1
			row_w = item_w
			row_h = item_h
	total_h += row_h
	return Vector2(limit, maxf(HudStyle.HIT, total_h))

func repaint() -> void:
	for entry: Dictionary in entries:
		var pill: Button = pills.get(str(entry["name"])) as Button
		if pill != null:
			apply_style(pill, entry)

func apply_style(pill: Button, entry: Dictionary) -> void:
	pill.text = "%s: %s" % [entry["name"], entry["value"]]
	var colour: String = str(entry["colour"])
	var tint: Color = HudStyle.told(colour, HudStyle.ink(pill, &"title")) if not colour.is_empty() else HudStyle.ink(pill, &"title")
	pill.add_theme_color_override("font_color", tint)
	if bool(entry["bold"]):
		pill.remove_theme_font_override("font")
		HudStyle.embolden(pill)
	else:
		pill.remove_theme_font_override("font")

func index_of(clean_label: String) -> int:
	for index: int in range(entries.size()):
		if str(entries[index]["name"]) == clean_label:
			return index
	return -1

func sync_timer() -> void:
	var soonest: float = INF
	for entry: Dictionary in entries:
		var until: float = float(entry["until"])
		if not is_inf(until) and until < soonest:
			soonest = until
	if is_inf(soonest):
		_timer.stop()
		return
	if is_inside_tree():
		_timer.start(maxf(soonest - now(), 0.01))

func advance() -> void:
	if entries.is_empty():
		_timer.stop()
		return
	var at: float = now()
	var expired: PackedStringArray = []
	for entry: Dictionary in entries:
		var until: float = float(entry["until"])
		if not is_inf(until) and at >= until:
			expired.append(str(entry["name"]))
	if expired.is_empty():
		sync_timer()
		return
	for label: String in expired:
		var found: int = index_of(label)
		if found >= 0:
			entries.remove_at(found)
		var pill: Button = pills.get(label) as Button
		pills.erase(label)
		if pill != null:
			remove_child(pill)
			pill.queue_free()
	visible = not entries.is_empty()
	sync_timer()
	changed.emit()
