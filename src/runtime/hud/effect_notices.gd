class_name EffectNotices
extends Control

# The change stream at the lower right (docs/specs/hud-v1.md §8, "upper right-hand change stream"; the mockup's
# "Shield lost", "Strength refreshed"): short right-aligned lines with the effect's picture at their right end, the
# newest at the bottom, each fading after LIFETIME seconds. A repeated notice of the same effect updates its line
# ("Strength refreshed ×2") rather than adding one; in a fight (the gate's fight_in_room()) any notice of an effect joins
# its line, which then says the newest ("Shield lost ×3"). At most MOST lines; an older one goes first.
#
# Where a moment is said is the place table's (MessagePlaces, data/ui/message_places.json; ADR 0184), never this
# view's: a moment whose place is `change` is a line here, one whose place is `alert` goes to the alert beside the
# player's frame (`alert`, HighlightNotice) and not here, `none` nowhere. A line whose phase the table calls critical
# is larger, in the warning colour, and stays CRITICAL_LIFETIME.
#
# Read from CharAffects' list at each `changed` (the one state model the effects strip and the watched slots read):
#   - a name new to the list with a `since` from a line: got, "<Effect> gained";
#   - a `refreshed` newer than the one seen: refreshed, "<Effect> refreshed";
#   - a name gone from the list: lost, "<Effect> lost";
#   - nothing for what the first list after a (re)connect holds, for what a `stat` adds (no `since`), and nothing when
#     the list is cleared (CharAffects.clear(): the session ended), so a snapshot is never a burst of news.
# A need (hunger, thirst) has one voice, MMapper.Char.Needs (CharNeeds, FIX.468): its moments come from CharNeeds'
# changed_need, never from the effects list.
# Display alone is no proof of anything; the lasting state stays in the watched slots and the chips.

const LIFETIME: float = 6.0
const CRITICAL_LIFETIME: float = 10.0
const FADE: float = 0.8
const DRIFT_SECONDS: float = 0.35
const MOST: int = 4
const ROW: float = 24.0
const CRITICAL_ROW: float = 30.0
const ICON: float = 20.0
const CRITICAL_ICON: float = 26.0
const VERBS: Dictionary[String, String] = {
	MessagePlaces.GOT: "gained", MessagePlaces.REFRESHED: "refreshed", MessagePlaces.LOST: "lost"}

signal alerted

var affects: CharAffects
var icons: HudIcons
var needs: CharNeeds
var moments: CharMoments
## For fight_in_room(); none (a test) is never in a fight.
var gate: SessionGate
## Says an alert's words beside the player's frame (HighlightNotice); none: the alert is a critical line here.
var alert: Callable = Callable()
## [{name, verb, critical, born, count}], oldest first.
var lines: Array[Dictionary] = []
## What the last list held: name -> refreshed time (or -1).
var _seen: Dictionary[String, float] = {}
var _primed: bool = false
var _from_package: bool = false
var _epoch: int = -1
var _clock: float = 0.0
var _drift: float = 0.0

func _init() -> void:
	HudStyle.on_theme(self, queue_redraw)
	name = "EffectNotices"
	# Round 4 (the user, 2026-10-11: "There should be tooltip on effect notifications"): a notice under the pointer
	# says what its effect is (_get_tooltip()); the pointer still passes through to the world.
	mouse_filter = Control.MOUSE_FILTER_PASS
	HudStyle.game_info(self, " ")
	set_process(false)

func bind(source: CharAffects, library: HudIcons, need_source: CharNeeds = null, session_gate: SessionGate = null,
		alert_to: Callable = Callable()) -> void:
	if affects != null and affects.changed.is_connected(on_changed):
		affects.changed.disconnect(on_changed)
	if needs != null and needs.changed_need.is_connected(on_need):
		needs.changed_need.disconnect(on_need)
	affects = source
	icons = library
	needs = need_source
	gate = session_gate
	alert = alert_to
	if needs != null:
		needs.changed_need.connect(on_need)
	_primed = false
	_seen.clear()
	if affects != null:
		affects.changed.connect(on_changed)
		on_changed()

func on_changed() -> void:
	if affects == null:
		return
	var now: Dictionary[String, float] = {}
	var started: Dictionary[String, bool] = {}
	for entry: Dictionary in affects.list():
		var key: String = str(entry.get("name", ""))
		# A need's moments come from CharNeeds (on_need()), whatever an effects list says of it (FIX.468).
		if CharNeeds.KEYS.has(str(affects.look_of(key).get("flag", ""))):
			continue
		now[key] = float(entry.get("refreshed", -1.0))
		started[key] = entry.has("since") and str(entry.get("source", "")) == "line"
	# A cleared list, a new session, the first list, or MMapper's own list taking over (its first package is the
	# whole list replayed, a snapshot): taken in silently.
	if affects.epoch != _epoch or not _primed or affects.from_package != _from_package:
		_epoch = affects.epoch
		_primed = true
		_from_package = affects.from_package
		_seen = now
		return
	for key: String in now:
		if not _seen.has(key):
			if started[key]:
				tell(key, MessagePlaces.GOT)
		elif now[key] > _seen[key]:
			tell(key, MessagePlaces.REFRESHED)
	for key: String in _seen:
		if not now.has(key):
			tell(key, MessagePlaces.LOST)
	_seen = now

## A need came on or went off (CharNeeds.changed_need: "hungry" -> hunger).
func on_need(key: String, on: bool) -> void:
	if affects == null:
		return
	for name_of: String in affects.table:
		if str((affects.table[name_of] as Dictionary).get("flag", "")) == key:
			tell(name_of, MessagePlaces.GOT if on else MessagePlaces.LOST)
			return

func follow_moments(source: CharMoments) -> void:
	if moments != null and moments.happened.is_connected(on_moment):
		moments.happened.disconnect(on_moment)
	moments = source
	if moments != null:
		moments.happened.connect(on_moment)

func on_moment(key: String, phase: String, words: String, at: float) -> void:
	tell(key, phase, words, at)

func tell(key: String, phase: String, words: String = "", at: float = -1.0) -> void:
	var places: MessagePlaces = affects.places if affects != null else null
	if places == null:
		return
	var place: String = places.place_of(key, phase)
	if place == MessagePlaces.ALERT and alert.is_valid():
		alert.call(words_of({"name": key, "verb": VERBS.get(phase, phase), "count": 1, "words": words}))
	elif place == MessagePlaces.CHANGE or place == MessagePlaces.ALERT:
		add(key, VERBS.get(phase, phase), places.critical(key, phase), words, at)

func in_fight() -> bool:
	return gate != null and gate.fight_in_room()

func add(key: String, verb: String, critical: bool = false, words: String = "", at: float = -1.0) -> void:
	if critical:
		alerted.emit()
	var fighting: bool = in_fight()
	for line: Dictionary in lines:
		if line["name"] == key and (line["verb"] == verb or fighting):
			line["count"] = int(line["count"]) + 1
			line["verb"] = verb
			line["critical"] = bool(line["critical"]) or critical
			line["born"] = _clock
			line["words"] = words
			line["at"] = at
			queue_redraw()
			set_process(true)
			return
	lines.append({"name": key, "verb": verb, "critical": critical, "born": _clock, "count": 1, "words": words, "at": at})
	_drift = CRITICAL_ROW if critical else ROW
	while lines.size() > MOST:
		lines.pop_front()
	queue_redraw()
	set_process(true)

static func words_of(line: Dictionary) -> String:
	var said: String = str(line.get("words", ""))
	var text: String = said if not said.is_empty() else "%s %s" % [str(line["name"]).capitalize(), line["verb"]]
	return text if int(line.get("count", 1)) <= 1 else "%s ×%d" % [text, int(line["count"])]

func lifetime_of(line: Dictionary) -> float:
	return CRITICAL_LIFETIME if bool(line["critical"]) else LIFETIME

## How far below its place the older lines stand while they rise to make room for a new one.
func drift() -> float:
	return _drift

## Steps the lines' clock by `delta` seconds, letting the old ones go.
func advance(delta: float) -> void:
	_clock += delta
	_drift = maxf(_drift - delta * maxf(ROW, _drift) / DRIFT_SECONDS, 0.0)
	var kept: Array[Dictionary] = []
	for line: Dictionary in lines:
		if _clock - float(line["born"]) < lifetime_of(line):
			kept.append(line)
	lines = kept
	queue_redraw()
	if lines.is_empty():
		set_process(false)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.effect_notices")
	process_frame_work(delta)
	FrameBudget.end(&"hud.effect_notices")

func process_frame_work(delta: float) -> void:
	advance(delta)

func _draw() -> void:
	var font: Font = get_theme_default_font()
	var y: float = size.y
	for index: int in range(lines.size() - 1, -1, -1):
		var line: Dictionary = lines[index]
		var lower: float = _drift if index < lines.size() - 1 else 0.0
		var critical: bool = line["critical"]
		var row: float = CRITICAL_ROW if critical else ROW
		var icon: float = CRITICAL_ICON if critical else ICON
		var age: float = _clock - float(line["born"])
		var alpha: float = clampf((lifetime_of(line) - age) / FADE, 0.0, 1.0)
		var top: float = y - row + lower
		var token: StringName = &"effect_lost" if line["verb"] == "lost" else (&"effect_gained" if line["verb"] == "gained" else &"text")
		var colour: Color = HudStyle.ink(self, token)
		if critical:
			colour = HudStyle.ink(self, &"warning").lightened(0.1)
		colour.a *= alpha
		var picture: Texture2D = icons.texture(str(line["name"]), "spell") if icons != null else null
		var icon_box := Rect2(size.x - icon, top + (row - icon) * 0.5, icon, icon)
		if critical:
			draw_circle(icon_box.get_center(), icon * 0.5 + 1.0, Color(colour, 0.9 * alpha), false, 1.5, true)
		if picture != null:
			draw_texture_rect(picture, icon_box.grow(-2.0 if critical else 0.0), false, HudStyle.fade(alpha))
		var type: int = HudStyle.TITLE_SIZE if critical else HudStyle.BODY_SIZE
		var baseline: float = top + (row + font.get_ascent(type) - font.get_descent(type)) * 0.5
		var room: float = size.x - icon - 8.0
		var text: String = words_of(line)
		draw_string_outline(font, Vector2(0.0, baseline), text, HORIZONTAL_ALIGNMENT_RIGHT, room, type, 4,
			Color(HudStyle.ink(self, &"shadow"), 0.55 * alpha))
		draw_string(font, Vector2(0.0, baseline), text, HORIZONTAL_ALIGNMENT_RIGHT, room, type, colour)
		y = top - lower

## The notice line under `point`, its index in `lines`, or -1.
func line_at(point: Vector2) -> int:
	var y: float = size.y
	for index: int in range(lines.size() - 1, -1, -1):
		var row: float = CRITICAL_ROW if bool(lines[index]["critical"]) else ROW
		if point.y >= y - row and point.y < y:
			return index
		y -= row
	return -1

func _get_tooltip(at_position: Vector2) -> String:
	var index: int = line_at(at_position)
	if index < 0:
		return ""
	if float(lines[index].get("at", -1.0)) >= 0.0:
		return "%s\n%s" % [words_of(lines[index]), ConsolePanel.clock_text(float(lines[index]["at"]))]
	if affects == null:
		return ""
	var name_of: String = str(lines[index]["name"])
	var entry: Dictionary = {}
	for each: Dictionary in affects.list():
		if str(each["name"]) == name_of:
			entry = each
	return affects.tooltip_of(name_of, entry)
