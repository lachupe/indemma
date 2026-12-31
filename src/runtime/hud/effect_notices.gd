class_name EffectNotices
extends Control

const LIFETIME: float = 6.0
const CRITICAL_LIFETIME: float = 10.0
const FADE: float = 0.8
const DRIFT_SECONDS: float = 0.35
const MOST: int = 4
const ROW: float = 24.0
const CRITICAL_ROW: float = 30.0
const ICON: float = 20.0
const CRITICAL_ICON: float = 26.0
const FRESH_FIRST_SECONDS: float = 2.0
const VERBS: Dictionary[String, String] = {
	MessagePlaces.GOT: "gained", MessagePlaces.REFRESHED: "refreshed", MessagePlaces.LOST: "lost"}
const COMBAT_NAMES: Dictionary[String, String] = {"poisoned": "poison", "blind": "blindness"}

var affects: CharAffects
var icons: HudIcons
var needs: CharNeeds
var moments: CharMoments
var timer_of: Callable = func(_effect: String) -> Dictionary: return {}
var combat: CombatFeed
var gate: SessionGate
var elsewhere: Callable = Callable()
var reactions: Reactions = ReactionRules.shipped()
var lines: Array[Dictionary] = []
var _seen: Dictionary[String, Dictionary] = {}
var _live_effects: Dictionary[String, bool] = {}
var _primed: bool = false
var _from_package: bool = false
var _epoch: int = -1
var _clock: float = 0.0
var _drift: float = 0.0

func _init() -> void:
	HudStyle.on_theme(self, queue_redraw)
	name = "EffectNotices"
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	HudStyle.game_info(self, " ")
	set_process(false)

func bind(source: CharAffects, library: HudIcons, need_source: CharNeeds = null, session_gate: SessionGate = null,
		shown_elsewhere: Callable = Callable()) -> void:
	if affects != null and affects.changed.is_connected(on_changed):
		affects.changed.disconnect(on_changed)
	if needs != null and needs.changed_need.is_connected(on_need):
		needs.changed_need.disconnect(on_need)
	clear_notices()
	affects = source
	icons = library
	needs = need_source
	gate = session_gate
	elsewhere = shown_elsewhere
	if needs != null:
		needs.changed_need.connect(on_need)
	_primed = false
	_seen.clear()
	if affects != null:
		affects.changed.connect(on_changed)
		on_changed()

func clear_notices() -> void:
	lines.clear()
	_live_effects.clear()
	_drift = 0.0
	set_process(false)
	queue_redraw()

func on_changed() -> void:
	if affects == null:
		return
	var epoch_changed: bool = affects.epoch != _epoch
	if epoch_changed:
		clear_notices()
	var now: Dictionary[String, Dictionary] = {}
	for entry: Dictionary in affects.list():
		var key: String = str(entry.get("name", ""))
		if CharNeeds.KEYS.has(str(affects.look_of(key).get("flag", ""))):
			continue
		now[key] = {
			"since": float(entry.get("since", -1.0)),
			"refreshed": float(entry.get("refreshed", -1.0)),
			"from_line": str(entry.get("source", "")) == "line",
		}
	if epoch_changed or not _primed:
		_epoch = affects.epoch
		_primed = true
		_from_package = affects.from_package
		_seen = now
		_live_effects.clear()
		return
	var first_package: bool = affects.from_package and not _from_package
	_from_package = affects.from_package
	if first_package:
		var clock_now: float = affects.now()
		for key: String in now:
			var item: Dictionary = now[key]
			if not bool(item["from_line"]):
				continue
			var since: float = float(item["since"])
			var refreshed: float = float(item["refreshed"])
			var told: float = refreshed if refreshed >= 0.0 else since
			var fresh: bool = _live_effects.has(key) or (told >= 0.0 and absf(clock_now - told) <= FRESH_FIRST_SECONDS)
			if not fresh:
				continue
			if since >= 0.0 and (refreshed < 0.0 or since >= refreshed):
				tell(key, MessagePlaces.GOT)
			elif refreshed >= 0.0:
				tell(key, MessagePlaces.REFRESHED)
		_seen = now
		_live_effects.clear()
		return
	for key: String in now:
		var item: Dictionary = now[key]
		var from_line: bool = bool(item["from_line"])
		var since: float = float(item["since"])
		var refreshed: float = float(item["refreshed"])
		if not _seen.has(key):
			if from_line:
				if since >= 0.0 and (refreshed < 0.0 or since >= refreshed):
					tell(key, MessagePlaces.GOT)
				elif refreshed >= 0.0:
					tell(key, MessagePlaces.REFRESHED)
		elif from_line:
			var prev: Dictionary = _seen[key]
			if refreshed >= 0.0 and refreshed > float(prev["refreshed"]):
				tell(key, MessagePlaces.REFRESHED)
			elif since >= 0.0 and since > float(prev["since"]):
				tell(key, MessagePlaces.GOT)
	for key: String in _seen:
		if not now.has(key):
			tell(key, MessagePlaces.LOST)
	_seen = now
	_live_effects.clear()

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

func follow_combat(source: CombatFeed) -> void:
	if combat != null:
		if combat.affect.is_connected(on_combat_affect):
			combat.affect.disconnect(on_combat_affect)
		if combat.afflicted.is_connected(on_combat_afflicted):
			combat.afflicted.disconnect(on_combat_afflicted)
	combat = source
	if combat != null:
		combat.affect.connect(on_combat_affect)
		combat.afflicted.connect(on_combat_afflicted)

func on_combat_affect(who: String, effect: String, phase: String, event: Dictionary) -> void:
	if not CombatFeed.is_you(who):
		return
	var norm: String = CharAffects.normalise(effect)
	var key: String = str(COMBAT_NAMES.get(norm, norm))
	if key == "heal":
		if phase == "up":
			tell("heal", MessagePlaces.PARTLY_CURED, heal_words(str(event.get("effect", ""))))
		return
	if key == "entangled":
		if phase == "down":
			tell("entangled", MessagePlaces.LOST)
		return
	if phase in ["up", "refresh"] and not key.is_empty():
		_live_effects[key] = true

func on_combat_afflicted(who: String, detail: String, _event: Dictionary) -> void:
	if not CombatFeed.is_you(who):
		return
	var norm: String = CharAffects.normalise(detail)
	var key: String = str(COMBAT_NAMES.get(norm, norm))
	if key == "entangled":
		tell("entangled", MessagePlaces.GOT)
		return
	if not key.is_empty():
		_live_effects[key] = true

static func heal_words(strength: String) -> String:
	var clean: String = strength.strip_edges().to_lower()
	if clean.is_empty() or clean == "heal":
		return "Healed"
	if clean == "stone":
		return "Healing stone"
	return clean.capitalize()

func on_moment(key: String, phase: String, words: String, at: float) -> void:
	tell(key, phase, words, at)

func tell(key: String, phase: String, words: String = "", at: float = -1.0) -> void:
	var places: MessagePlaces = affects.places if affects != null else null
	if places == null:
		return
	var answer: Reactions.Answer = reactions.answer(places.reaction_id(key, phase))
	reactions.ring(answer)
	if answer.zone == Reactions.NONE:
		return
	var verb: String = VERBS.get(phase, phase)
	if answer.zone == Reactions.CHANGE or not elsewhere.is_valid():
		add(key, verb, places.critical(key, phase), words, at, answer.colour)
	else:
		elsewhere.call(answer.zone, words_of({"name": key, "verb": verb, "count": 1, "words": words}), answer.colour)

signal told(words: String, colour: String)

func add_words(words: String, colour: String = "") -> void:
	told.emit(words, colour)
	add(words, "", false, words, -1.0, colour)

func in_fight() -> bool:
	return gate != null and gate.fight_in_room()

func add(key: String, verb: String, critical: bool = false, words: String = "", at: float = -1.0,
		colour: String = "") -> void:
	var fighting: bool = in_fight()
	for index: int in lines.size():
		var line: Dictionary = lines[index]
		if line["name"] == key and (line["verb"] == verb or fighting):
			line["count"] = int(line["count"]) + 1
			line["verb"] = verb
			line["critical"] = bool(line["critical"]) or critical
			line["born"] = _clock
			line["words"] = words
			line["at"] = at
			line["colour"] = colour
			if index < lines.size() - 1:
				lines.remove_at(index)
				lines.append(line)
			queue_redraw()
			set_process(true)
			return
	lines.append({"name": key, "verb": verb, "critical": critical, "born": _clock, "count": 1, "words": words, "at": at,
		"colour": colour})
	if lines.size() == 1:
		_drift = 0.0
	elif _drift <= 0.0:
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

func drift() -> float:
	return _drift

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

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.effect_notices")
	process_frame_work(delta)
	FrameBudget.end(&"hud.effect_notices")

func process_frame_work(delta: float) -> void:
	advance(delta)

func line_rect(index: int) -> Rect2:
	var bottom: float = size.y + _drift
	for at: int in range(lines.size() - 1, index - 1, -1):
		var height: float = CRITICAL_ROW if bool(lines[at]["critical"]) else ROW
		bottom -= height
		if at == index:
			return Rect2(0.0, bottom, size.x, height)
	return Rect2()

func kept_clear() -> Array[Rect2]:
	var rows: Array[Rect2] = []
	for index: int in range(lines.size()):
		rows.append(get_global_transform() * line_rect(index))
	return rows

func _draw() -> void:
	var font: Font = get_theme_default_font()
	for index: int in range(lines.size() - 1, -1, -1):
		var line: Dictionary = lines[index]
		var rect: Rect2 = line_rect(index)
		var critical: bool = line["critical"]
		var row: float = rect.size.y
		var icon: float = CRITICAL_ICON if critical else ICON
		var age: float = _clock - float(line["born"])
		var alpha: float = clampf((lifetime_of(line) - age) / FADE, 0.0, 1.0)
		var top: float = rect.position.y
		var token: StringName = &"effect_lost" if line["verb"] == "lost" else (&"effect_gained" if line["verb"] == "gained" else &"text")
		var colour: Color = HudStyle.ink(self, token)
		if critical:
			colour = HudStyle.ink(self, &"warning").lightened(0.1)
		colour = HudStyle.told(str(line["colour"]), colour)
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

func line_at(point: Vector2) -> int:
	if Rect2(Vector2.ZERO, size).has_point(point):
		for index: int in lines.size():
			if line_rect(index).has_point(point):
				return index
	return -1

func _has_point(point: Vector2) -> bool:
	return line_at(point) >= 0

func _get_tooltip(at_position: Vector2) -> String:
	var index: int = line_at(at_position)
	if index < 0:
		return ""
	if float(lines[index].get("at", -1.0)) >= 0.0:
		return "%s\n%s" % [words_of(lines[index]), ConsolePanel.clock_text(float(lines[index]["at"]))]
	if affects == null:
		return ""
	var name_of: String = str(lines[index]["name"])
	if name_of == str(lines[index]["words"]):
		return name_of
	var entry: Dictionary = {}
	for each: Dictionary in affects.list():
		if str(each["name"]) == name_of:
			entry = each
	return affects.tooltip_of(name_of, entry, timer_of.call(name_of))
