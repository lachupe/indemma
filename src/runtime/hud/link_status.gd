class_name LinkStatus
extends Control

signal pressed

const ROLE_WORDS: Dictionary[String, String] = {"driving": "Connected", "shared": "Shared", "observing": "Watching"}
const PROBE_WORDS: Dictionary[String, Array] = {"probing": ["Looking for MMapper…", &"text_dim"],
	"ready": ["MMapper ready", &"text_dim"], "absent": ["MMapper not running", &"warning"],
	"core": ["MMapper core built in", &"text_dim"], "core-missing": ["MMapper core missing", &"warning"]}
const CLICK_WORDS: String = "Click to connect"
const CANCEL_WORDS: String = "Click to cancel"
const OFFER_WORDS: String = "Click for Disconnect"
const DISCONNECT_WORDS: String = "Disconnect"

var link_state: String = "disconnected"
var upstream: String = ""
var role: String = ""
var away: String = ""
var probe: String = ""
var side: String = "MMapper":
	set(value):
		side = value
		refresh()
var quality := LinkQuality.new()
var waiting: Callable = Callable()
var menu := PopupMenu.new()
var hovered: bool = false

func _init() -> void:
	name = "LinkStatus"
	HudStyle.on_theme(self, refresh)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(HudStyle.HIT, HudStyle.HIT)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	set_meta(HudStyle.GAME_INFO, true)
	mouse_entered.connect(hover.bind(true))
	mouse_exited.connect(hover.bind(false))
	menu.name = "DisconnectMenu"
	menu.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
	menu.add_item(DISCONNECT_WORDS, 0)
	menu.id_pressed.connect(func(_id: int) -> void: pressed.emit())
	add_child(menu)
	add_child(quality)
	quality.changed.connect(refresh)
	refresh()

func use(transport: LinkTransport) -> void:
	quality.aim(transport)
	side = side_of(transport)

func embedded() -> bool:
	return side != "MMapper"

func show_state(link: String, mume: String = "", window_role: String = "", away_word: String = "", error: String = "") -> void:
	if link != "disconnected":
		probe = ""
	link_state = link
	upstream = mume
	role = window_role
	away = away_word
	KeyHints.set_hint(self, error)
	quality.live = link == "connected" and mume == "connected"
	refresh()

func show_probe(state: String) -> void:
	probe = state
	refresh()

static func side_of(transport: LinkTransport) -> String:
	return "Built-in core" if transport is CoreTransport else "MMapper"

func reading() -> Array:
	if link_state == "disconnected" and PROBE_WORDS.has(probe):
		return PROBE_WORDS[probe]
	if link_state != "connected":
		return [("MUME" if embedded() else side) + " " + (link_state if not link_state.is_empty() else "disconnected"),
			&"danger" if link_state != "connecting" else &"text_dim"]
	if not upstream.is_empty() and upstream != "connected":
		return ["MUME " + upstream, &"warning" if not embedded() or upstream != "connecting" else &"text_dim"]
	if quality.silent():
		return ["MUME does not answer", &"danger"]
	if role.is_empty():
		return ["MUME connecting", &"text_dim"] if embedded() else [side + " connected", &"text_dim"]
	var said: String = str(ROLE_WORDS.get(role, role.capitalize()))
	var ink: StringName = &"good" if role in ["driving", "shared"] else &"warning"
	if embedded():
		if quality.blocked():
			said += " · ping blocked"
		elif quality.measured():
			said += " " + quality.short()
			if role in ["driving", "shared"]:
				ink = quality.band()
	if not away.is_empty():
		said += " · " + away
	return [said, ink]

func words() -> String:
	return str(reading()[0])

func is_waiting() -> bool:
	return waiting.is_valid() and bool(waiting.call())

func offers_disconnect() -> bool:
	return link_state != "disconnected" and not is_waiting()

func click_words() -> String:
	if is_waiting():
		return CANCEL_WORDS
	return OFFER_WORDS if offers_disconnect() else CLICK_WORDS

func colour() -> Color:
	return HudStyle.ink(self, reading()[1])

func refresh() -> void:
	var lines: PackedStringArray = [words()]
	var measured: String = quality.line()
	if not measured.is_empty():
		lines.append(measured)
	lines.append(click_words())
	tooltip_text = "\n".join(lines)
	if menu.visible and not offers_disconnect():
		menu.hide()
	queue_redraw()

func press() -> void:
	if offers_disconnect():
		menu.reset_size()
		var corner: Rect2 = get_global_rect()
		var wanted := Vector2i(menu.get_contents_minimum_size().ceil())
		menu.popup(Rect2i(Vector2i(int(corner.end.x) - wanted.x, int(corner.end.y) + 2), Vector2i.ZERO))
		return
	pressed.emit()
	refresh()

func broken() -> bool:
	return link_state != "connected" or upstream == "disconnected" or quality.silent()

func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		press()

func hover(on: bool) -> void:
	hovered = on
	if on:
		refresh()
	queue_redraw()

func _draw() -> void:
	var ink: Color = colour()
	var centre: Vector2 = size * 0.5
	if hovered:
		draw_rect(Rect2(Vector2.ZERO, size), Color(HudStyle.ink(self, &"accent"), 0.16))
	var apart: float = 4.6 if broken() else 2.0
	var along := Vector2(1.0, -1.0).normalized()
	for sign_of: float in [-1.0, 1.0]:
		draw_polyline(link_outline(centre + along * apart * sign_of, along), ink, 1.6, true)

static func link_outline(centre: Vector2, along: Vector2) -> PackedVector2Array:
	var across := Vector2(-along.y, along.x)
	var reach: float = 2.3
	var radius: float = 1.9
	var points := PackedVector2Array()
	for end: float in [1.0, -1.0]:
		for step: int in range(13):
			var angle: float = PI * float(step) / 12.0 - PI * 0.5
			if end < 0.0:
				angle += PI
			var local := Vector2(end * reach + cos(angle) * radius, sin(angle) * radius)
			points.append(centre + along * local.x + across * local.y)
	points.append(points[0])
	return points
