class_name LinkStatus
extends HBoxContainer

# MMapper's link and who drives, compact, beside capture at the top of the screen (HUD v1
# round 3; the user, 2026-10-10: "MMapper connection status ("disconnected" and in general connection state) and who
# is driving, compacted, in the upper right corner"). It was the log's header line ("MMapper: connected · MUME
# connected · driving"), which the log no longer has.
#
#     ● MMapper disconnected        brick: no link to MMapper, and no look at its port since the link went
#     ● Looking for MMapper…        dim: no link; the start window looks at MMapper's port (MmapperProbe)
#     ● MMapper ready               dim: no link; MMapper's port answers (after a rent, a quit, a log off)
#     ● MMapper not running         warm: no link; nothing answers on MMapper's port
#     ● MMapper connecting          dim
#     ● MUME disconnected           warm: MMapper is up, MUME is not
#     ● Connected                   moss: this window drives (sends to MUME)
#     ● Watching                    warm: another window drives; this one only watches
#     ● Connected · rented          the away word (MMapper's `game`) after it
#
# With the built-in core (FEAT.465; the user, 2026-12-02: "In case of internal mmapper, may be we should add link to
# mume quality instead ... i'd add packetloss always to the text. Connected 28ms and 3%") the mark speaks of MUME:
#
#     ● MUME connecting             dim
#     ● MUME disconnected           brick
#     ● Connected 28ms and 3%       MUME's answer to Core.Ping and the ICMP loss over the last minute (LinkQuality,
#                                   FEAT.466); moss under 150 ms and 2 %, warm up to 300 ms or 10 %, brick beyond;
#                                   before the first sample just "Connected"
#     ● Connected 28ms              loss n/a: the system does not allow ping (the tooltip says so)
#
# The tooltip has the quality line ("MUME 28 ms ±3 (min 25, max 32) · network 26 ms · loss 3% · mume.org (TLS)") with
# either side; with a
# separate MMapper the words stay MMapper's and the quality is only in the tooltip. The quality is LinkQuality's (the
# fact link.quality); this mark only shows it, and tells it when the link to MUME is up (show_state()).
#
# "Connected" and "Watching" are the roles in the player's words (FIX.454, decided by Fable 2026-11-12, user asleep):
# MMapper's "driving" and "observing" are its own.
#
# The session controller feeds it (SessionController.on_link_state(), on_session_state()): show_state(). A link error
# is the hint (KeyHints, Alt), not a tooltip. A click on it links to MMapper, or unlinks (FEAT.59: the menu bar's
# Game › MMapper link): `pressed`, which MainMenu connects to the registry's game.link.
#
# FIX.471 (decided by Fable, 2026-11-12): one reading of the link for the whole client. With no link open, what the
# start window's look at MMapper's port found (show_probe()) is part of it, and the start window's status line shows
# PROBE_WORDS too; the line here is hidden while the start window stands (StartController), so the two never disagree.

## A left click on the mark.
signal pressed

## MMapper's role words as the player reads them.
const ROLE_WORDS: Dictionary[String, String] = {"driving": "Connected", "observing": "Watching"}
## With no link open, the port look's words and their colour token, by MmapperProbe's state.
const PROBE_WORDS: Dictionary[String, Array] = {"probing": ["Looking for MMapper…", &"text_dim"],
	"ready": ["MMapper ready", &"text_dim"], "absent": ["MMapper not running", &"warning"],
	# The embedded transport (CoreTransport, ADR 0170): no program to look for, only the library.
	"core": ["MMapper core built in", &"text_dim"], "core-missing": ["MMapper core missing", &"warning"]}

var dot := Label.new()
var words := Label.new()
var link_state: String = "disconnected"
var upstream: String = ""
var role: String = ""
var away: String = ""
## MmapperProbe's state since the link last went ("" none): read only while no link is open.
var probe: String = ""
## Which side the link is to (FEAT.415): "MMapper" (a separate MMapper) or "Built-in core"; side_of().
var side: String = "MMapper":
	set(value):
		side = value
		refresh()
## The link to MUME's quality (FEAT.465, FEAT.466): its one owner, which measures only while the link to MUME is up.
var quality := LinkQuality.new()

func _init() -> void:
	name = "LinkStatus"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_constant_override("separation", 4)
	for label: Label in [dot, words]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		HudStyle.shadowed(label)
		add_child(label)
	dot.text = "●"
	words.clip_text = true
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(quality)
	quality.changed.connect(refresh)
	refresh()

## The transport the link uses: its side's name, and the host the quality is measured to.
func use(transport: LinkTransport) -> void:
	quality.aim(transport)
	side = side_of(transport)

## Whether the link is to the built-in core, whose mark speaks of MUME.
func embedded() -> bool:
	return side != "MMapper"

## The link's state (MumeLink: disconnected, connecting, connected), MUME's state as MMapper reports it, this window's
## role (driving, observing) and the away word ("rented", "" while playing); an error goes to the hint.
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

## What the start window's look at MMapper's port found: "probing", "ready" or "absent".
func show_probe(state: String) -> void:
	probe = state
	refresh()

## The side's name for a transport: the built-in core (CoreTransport) or a separate MMapper.
static func side_of(transport: LinkTransport) -> String:
	return "Built-in core" if transport is CoreTransport else "MMapper"

## The words as they read now, and the token of their colour.
func reading() -> Array:
	if link_state == "disconnected" and PROBE_WORDS.has(probe):
		return PROBE_WORDS[probe]
	if link_state != "connected":
		return [("MUME" if embedded() else side) + " " + (link_state if not link_state.is_empty() else "disconnected"),
			&"danger" if link_state != "connecting" else &"text_dim"]
	if not upstream.is_empty() and upstream != "connected":
		return ["MUME " + upstream, &"warning" if not embedded() or upstream != "connecting" else &"text_dim"]
	if role.is_empty():
		return ["MUME connecting", &"text_dim"] if embedded() else [side + " connected", &"text_dim"]
	var said: String = str(ROLE_WORDS.get(role, role.capitalize()))
	var ink: StringName = &"good" if role == "driving" else &"warning"
	var measured: String = quality.short()
	if embedded() and not measured.is_empty():
		said += " " + measured
		if role == "driving":
			ink = quality.band()
	if not away.is_empty():
		said += " · " + away
	return [said, ink]

func refresh() -> void:
	var now: Array = reading()
	words.text = str(now[0])
	tooltip_text = quality.line()
	# Give the top status row the full reading's width despite the label's clipping policy.
	var font: Font = words.get_theme_font("font")
	var font_size: int = words.get_theme_font_size("font_size")
	custom_minimum_size.x = ceilf(font.get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x \
		+ dot.get_theme_font("font").get_string_size(dot.text, HORIZONTAL_ALIGNMENT_LEFT, -1, dot.get_theme_font_size("font_size")).x + 4.0)
	dot.add_theme_color_override("font_color", HudStyle.ink(self, now[1]))
	words.add_theme_color_override("font_color", HudStyle.ink(self, &"text_dim"))

func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		refresh()

func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()
