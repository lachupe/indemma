class_name EffectsStrip
extends Control


const BRIGHT_SECONDS: float = 2.0
const FADED_SECONDS: float = 15.0
const BUBBLE_SECONDS: float = 2.0
const PHRASE_HOLD_SECONDS: float = 3.0
const PHRASE_FADE_SECONDS: float = 2.0
const REFRESH_SECONDS: float = 0.25
const CRITICAL_PHRASES: Dictionary[String, String] = {
	"paralysis": "You are paralyzed!",
	"blindness": "You have been blinded!",
	"poison": "You are poisoned!",
	"sleep": "You feel very sleepy!",
	"entangled": "You are entangled!",
	"bleeding": "You bleed from open wounds!",
}
const BRIGHT := Color(0.97, 1.0, 0.95)
const BUBBLE := Color(1.0, 0.96, 0.88)
const PART_GAP: float = 16.0
const ROW_GAP: float = 4.0
const SLIDE_SECONDS: float = 0.18
const RANK: Dictionary = {"hungry": 0, "thirsty": 1, "No quit": 100, "Panic": 101, "snared": 110, "slept": 111,
	"blind": 112, "poison": 113, "wound": 114, "wounds": 115}
const AFTER: int = 90
const FLAG_EFFECTS: Dictionary[String, String] = {"poison": "poison", "blind": "blindness", "slept": "sleep",
	"hungry": "hunger", "thirsty": "thirst", "wound": "bleeding", "snared": "entangled"}
const DURATIONS_FIELD: String = "durations"
const DURATIONS_KEPT: int = 6

class Mark extends Control:
	const ICON: float = 18.0
	const RING_OUT: float = 4.0
	const WORD_GAP: float = RING_OUT + HudStyle.GAP
	var picture: Texture2D = null
	var letters: String = ""
	var word: String = ""
	var phrase: String = ""
	var phrase_alpha: float = 0.0
	var dim: bool = false
	var struck: bool = false
	var waiting: bool = false
	var ringed: bool = false
	var count: int = 0
	var left: float = -1.0
	var measured: bool = false
	var overrun: bool = false
	var mirrored: bool = false

	func _init() -> void:
		name = "Mark"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func box() -> Rect2:
		var x: float = size.x - HudStyle.STATUS_PAD - ICON if mirrored else HudStyle.STATUS_PAD
		return Rect2(x, (size.y - ICON) * 0.5, ICON, ICON)

	func _draw() -> void:
		var button := get_parent() as Button
		if button == null:
			return
		var ink: Color = button.get_theme_color("font_color")
		var font: Font = button.get_theme_font("font")
		var font_size: int = button.get_theme_font_size("font_size")
		var at: Rect2 = box()
		var shade: Color = HudStyle.fade(0.45 if dim else 1.0)
		if picture != null:
			draw_texture_rect(picture, at, false, shade)
		else:
			draw_circle(at.get_center(), ICON * 0.5, Color(ink, 0.28 if dim else 0.45), true, -1.0, true)
			var small: int = maxi(font_size - 3, 8)
			var wide: float = font.get_string_size(letters, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
			draw_string(font, Vector2(at.get_center().x - wide * 0.5, at.get_center().y + font.get_ascent(small) * 0.38), letters,
				HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(ink, 0.6 if dim else 1.0))
		if ringed:
			draw_arc(at.get_center(), ICON * 0.5 + 1.5, 0.0, TAU, 24, ink, 1.5, true)
		if left >= 0.0 and not overrun:
			var reach: float = TAU * clampf(left, 0.0, 1.0)
			var start: float = -PI * 0.5
			if measured:
				draw_arc(at.get_center(), ICON * 0.5 + 3.0, start, start + reach, 32, ink, 2.0, true)
			else:
				var dashes: int = int(ceilf(reach / (TAU / 16.0)))
				for dash: int in range(dashes):
					var from: float = start + dash * TAU / 16.0
					draw_arc(at.get_center(), ICON * 0.5 + 3.0, from, minf(from + TAU / 32.0, start + reach), 4, Color(ink, 0.55), 1.5, true)
		if overrun:
			var bang_size: int = maxi(font_size - 2, 8)
			draw_string(font, Vector2(at.end.x - 3.0, at.position.y + font.get_ascent(bang_size) - 2.0), "!", HORIZONTAL_ALIGNMENT_LEFT,
				-1, bang_size, ink)
		if struck:
			draw_line(at.position + Vector2(1.0, ICON - 1.0), at.position + Vector2(ICON - 1.0, 1.0), ink, 1.5, true)
		if waiting:
			for step: int in range(3):
				draw_rect(Rect2(at.position.x + 3.0 + step * 5.0, at.end.y + 1.0, 2.0, 1.5), ink)
		if count > 1 and word.is_empty():
			var digits: String = str(count)
			var tiny: int = maxi(font_size - 4, 7)
			var wide_digits: float = font.get_string_size(digits, HORIZONTAL_ALIGNMENT_LEFT, -1, tiny).x
			var foot: Vector2 = Vector2(minf(at.end.x + 1.0 - wide_digits, size.x - wide_digits - 1.0),
				minf(at.end.y + 1.0, size.y - font.get_descent(tiny) - 1.0))
			draw_string_outline(font, foot, digits, HORIZONTAL_ALIGNMENT_LEFT, -1, tiny, 3, Color(HudStyle.ink(self, &"shadow"), 0.8))
			draw_string(font, foot, digits, HORIZONTAL_ALIGNMENT_LEFT, -1, tiny, ink)
		var drawn_word: String = phrase if (not phrase.is_empty() and phrase_alpha > 0.0) else word
		var drawn_alpha: float = phrase_alpha if (not phrase.is_empty() and phrase_alpha > 0.0) else 1.0
		if not drawn_word.is_empty():
			var baseline: float = (size.y - font.get_height(font_size)) * 0.5 + font.get_ascent(font_size)
			var word_x: float = at.end.x + WORD_GAP
			if mirrored:
				word_x = at.position.x - WORD_GAP - font.get_string_size(drawn_word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			draw_string_outline(font, Vector2(word_x, baseline), drawn_word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(HudStyle.ink(self, &"shadow"), 0.8 * drawn_alpha))
			draw_string(font, Vector2(word_x, baseline), drawn_word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(ink, ink.a * drawn_alpha))

	static func width_for(button: Button, word_of: String) -> float:
		if word_of.is_empty():
			return HudStyle.HIT
		var font: Font = button.get_theme_font("font")
		var font_size: int = button.get_theme_font_size("font_size")
		return ceilf(HudStyle.STATUS_PAD * 2.0 + WORD_GAP + ICON + font.get_string_size(word_of, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)

	static func letters_of(word_of: String) -> String:
		var parts: PackedStringArray = word_of.split(" ", false)
		if parts.size() >= 2:
			return (parts[0].left(1) + parts[1].left(1)).to_upper()
		return word_of.left(2).capitalize()

var affects: CharAffects
var flags := EffectBubbles.new()
var spells: ActionButtons
var send: Callable
var gate: SessionGate
var held_back: bool = false
var model: ActionModel
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
var store: ProfileStore = null
var profile: Dictionary = {}

var places: Dictionary = {}
var cells: Dictionary = {}
var marks: Dictionary = {}
var trouble_marks: Dictionary = {}
var icons: HudIcons = null
var card := PanelContainer.new()
var card_text := Label.new()
var card_of: String = ""
var _card_opened: int = -1
var terse: bool = false
var pending: Dictionary = {}
var shown: PackedStringArray = []
var folded: PackedStringArray = []
var troubles: Array[Dictionary] = []
var max_rows: int = 12
var rows_used: int = 0
var folded_troubles: PackedStringArray = []
var _slides: Dictionary = {}
var _targets: Dictionary = {}
var trouble_cells: Dictionary = {}
var began: Dictionary = {}
var phrases: Dictionary = {}
var phrase_started: Dictionary = {}
var more: Button
var unknown: Button
var _dots: Array[Label] = []
var _since: float = 0.0
var _epoch: int = -1
var _package: bool = false
var _fresh: bool = true
var _was_shown: bool = false
var _arranged: String = ""

func _init() -> void:
	name = "EffectsStrip"
	HudStyle.on_theme(self, remeasure)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	more = make_cell("More", "+1", false, true)
	unknown = make_cell("Unknown", StatsBar.UNKNOWN_WORD, false)
	paint(more, ModeLetters.colour(self, "off"))
	paint(unknown, ModeLetters.colour(self, ""))
	card.name = "Card"
	card_text.name = "Words"
	card_text.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	card.add_child(card_text)
	card.top_level = true
	card.visible = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	visible = false

func bind(character_affects: CharAffects, spell_row: ActionButtons, sender: Callable, session_gate: SessionGate) -> void:
	if affects != null and affects.changed.is_connected(refresh):
		affects.changed.disconnect(refresh)
	affects = character_affects
	spells = spell_row
	send = sender
	gate = session_gate
	if affects != null:
		affects.changed.connect(refresh)
	_fresh = true
	refresh()

func bind_actions(source: ActionModel) -> void:
	if model != null and model.refusal_heard.is_connected(on_refusal):
		model.refusal_heard.disconnect(on_refusal)
	model = source
	if model != null:
		model.refusal_heard.connect(on_refusal)

func open_profile(with: ProfileStore, chosen: Dictionary) -> void:
	store = with
	profile = chosen

func playing() -> bool:
	return gate != null and gate.playing()

func now() -> float:
	return float(clock.call())

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		arrange(true)

func remeasure() -> void:
	_arranged = ""
	arrange()
	queue_redraw()

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.effects_strip")
	process_frame_work(delta)
	FrameBudget.end(&"hud.effects_strip")

func process_frame_work(delta: float) -> void:
	_since += delta
	if _since >= REFRESH_SECONDS or (playing() and not held_back) != visible or settling():
		refresh()

func settling() -> bool:
	var at: float = now()
	for key: String in began:
		if at - float(began[key]) < BUBBLE_SECONDS:
			return true
	for key: String in phrase_started:
		if at - float(phrase_started[key]) < PHRASE_HOLD_SECONDS + PHRASE_FADE_SECONDS:
			return true
	return false

func announce_condition(effect: String, text: String) -> void:
	var key: String = CharAffects.normalise(effect)
	if key.is_empty() or text.strip_edges().is_empty():
		return
	phrases[key] = text.strip_edges()
	phrase_started[key] = now()
	_arranged = ""
	refresh()

func announce_line(text: String) -> void:
	var clean: String = text.strip_edges()
	if clean.is_empty():
		return
	var lower: String = clean.to_lower()
	if "paralyz" in lower or "paralys" in lower:
		announce_condition("paralysis", clean)
	elif "blind" in lower:
		announce_condition("blindness", clean)
	elif "poison" in lower or "venom" in lower:
		announce_condition("poison", clean)
	elif "sleep" in lower:
		announce_condition("sleep", clean)
	elif "web" in lower or "entangl" in lower or "root" in lower:
		announce_condition("entangled", clean)
	elif "bleed" in lower:
		announce_condition("bleeding", clean)

func active_phrase(trouble: Dictionary) -> String:
	var effect: String = CharAffects.normalise(str(trouble.get("effect", "")))
	if phrases.has(effect):
		return str(phrases[effect])
	if CRITICAL_PHRASES.has(effect):
		return CRITICAL_PHRASES[effect]
	return ""

func phrase_alpha_of(trouble: Dictionary, at: float) -> float:
	var effect: String = CharAffects.normalise(str(trouble.get("effect", "")))
	var key: String = str(trouble.get("key", ""))
	var started: float = float(phrase_started.get(effect, began.get(key, -INF)))
	if started < 0.0 or active_phrase(trouble).is_empty():
		return 0.0
	var age: float = at - started
	if age < 0.0:
		return 0.0
	if age <= PHRASE_HOLD_SECONDS:
		return 1.0
	return clampf(1.0 - (age - PHRASE_HOLD_SECONDS) / PHRASE_FADE_SECONDS, 0.0, 1.0)


func word_of(effect: String) -> String:
	var short: String = str(affects.look_of(effect).get("short", "")) if affects != null else ""
	return short if not short.is_empty() else ActionButtons.short_of({"name": effect})

func order_of(effect: String) -> int:
	var at: int = 0
	for key: String in affects.table:
		if effect == key or (bool((affects.table[key] as Dictionary).get("prefix", false)) and effect.begins_with(key)):
			return at
		at += 1
	return at

func spell_entry(effect: String) -> Dictionary:
	if spells == null or affects == null or affects.kind_of(effect) != "good":
		return {}
	var told: bool = str((spells.table.get(effect, {}) as Dictionary).get("kind", "")) == "spell"
	if not told and not (spells.known != null and spells.known.knows(effect) == ActionFacts.YES):
		return {}
	var entry: Dictionary = spells.entry_of(effect)
	entry["target"] = false
	return entry

func can_cast(effect: String) -> bool:
	var entry: Dictionary = spell_entry(effect)
	return not entry.is_empty() and not spells.lacking(entry)

func castable(effect: String) -> bool:
	return can_cast(effect) and not waiting(effect)

func waiting(effect: String) -> bool:
	return pending.has(effect)

func state_of(effect: String) -> String:
	if not places.has(effect):
		return ""
	var place: Dictionary = places[effect]
	if bool(place["on"]):
		return "bright" if now() < float(place["bright_until"]) else "on"
	return "faded" if now() - float(place["faded_at"]) < FADED_SECONDS else "off"

func press(effect: String) -> void:
	if waiting(effect) or not send.is_valid() or not playing() or not can_cast(effect):
		return
	var entry: Dictionary = spell_entry(effect)
	if model != null and not model.press(spells.action_of(entry), spells.about(entry)):
		ActionNotice.flash(cells.get(effect) as Button)
		return
	var went: Variant = send.call(spells.command_for(entry, ""))
	if went == null or bool(went):
		pending[effect] = now()
		refresh()

func on_refusal(event: Dictionary) -> void:
	if str(event.get("action", "")) == "cast" and not pending.is_empty():
		pending.clear()
		refresh()

func take_list(at: float) -> void:
	if affects == null:
		return
	if affects.epoch != _epoch:
		_epoch = affects.epoch
		forget()
	var replay: bool = _fresh or (affects.from_package and not _package)
	_package = affects.from_package
	_fresh = false
	var on: Dictionary = {}
	for entry: Dictionary in affects.list():
		if str(entry["kind"]) in ["good", "neutral"] and bool(affects.look_of(str(entry["name"])).get("strip", true)):
			on[str(entry["name"])] = entry
	for effect: String in on:
		var entry: Dictionary = on[effect]
		var place: Dictionary = places.get(effect, {"on": false, "told": -1.0, "bright_until": -INF, "faded_at": -INF})
		var told: float = CharAffects.last_told(entry)
		if told > float(place["told"]) and not replay:
			place["bright_until"] = at + BRIGHT_SECONDS
		if told > float(place["told"]) or not bool(place["on"]):
			pending.erase(effect)
		place["on"] = true
		place["told"] = told
		place["since"] = float(entry.get("since", -1.0))
		place["source"] = str(entry.get("source", ""))
		places[effect] = place
	for effect: String in places.keys():
		var place: Dictionary = places[effect]
		if bool(place["on"]) and not on.has(effect):
			if float(place["told"]) >= 0.0:
				record(effect, affects.now() - float(place["told"]))
			place["on"] = false
			place["told"] = -1.0
			place["faded_at"] = at
		if not bool(place["on"]) and at - float(place["faded_at"]) >= FADED_SECONDS and not can_cast(effect):
			drop(effect)
	for effect: String in pending.keys():
		if at - float(pending[effect]) > ModeLetters.AWAIT_SECONDS or not places.has(effect):
			pending.erase(effect)

func forget() -> void:
	for effect: String in places.keys():
		drop(effect)
	pending.clear()
	began.clear()
	phrases.clear()
	phrase_started.clear()

func drop(effect: String) -> void:
	places.erase(effect)
	if cells.has(effect):
		(cells[effect] as Button).queue_free()
		cells.erase(effect)
		marks.erase(effect)

func hint_of(effect: String) -> String:
	var place: Dictionary = places[effect]
	match state_of(effect):
		"faded": return KeyHints.worded(effect, "faded")
		"off": return KeyHints.worded(effect, "off")
	if str(place["source"]) == "stat" and float(place["told"]) < 0.0:
		return KeyHints.worded(effect, "from stat")
	if float(place["since"]) >= 0.0:
		return KeyHints.worded(effect, "on %s" % StatsBar.span(maxf(affects.now() - float(place["since"]), 0.0)))
	return KeyHints.worded(effect, "on")

func record(effect: String, seconds: float) -> void:
	var who: String = ProfileStore.tidy_name(flags.vitals.character) if flags.vitals != null else ""
	if who.is_empty() or store == null or not profile.has("slug") or seconds < 0.0:
		return
	var all: Dictionary = profile.get(DURATIONS_FIELD) if profile.get(DURATIONS_FIELD) is Dictionary else {}
	var mine: Dictionary = all.get(who) if all.get(who) is Dictionary else {}
	var kept: Array = mine.get(effect) if mine.get(effect) is Array else []
	kept.append(roundi(seconds))
	mine[effect] = kept.slice(-DURATIONS_KEPT)
	all[who] = mine
	store.set_field_now(profile, DURATIONS_FIELD, all)

func learned(effect: String) -> float:
	var who: String = ProfileStore.tidy_name(flags.vitals.character) if flags.vitals != null else ""
	var all: Dictionary = TypedRead.dict_of(profile.get(DURATIONS_FIELD))
	var kept: Array = TypedRead.arr(TypedRead.dict_of(all.get(who)), effect)
	if who.is_empty() or kept.is_empty():
		return -1.0
	var sum: float = 0.0
	for seconds: Variant in kept:
		sum += TypedRead.num_of(seconds)
	return sum / kept.size()

func countdown(effect: String) -> Dictionary:
	if affects == null:
		return {}
	var told: float = -1.0
	for entry: Dictionary in affects.list():
		if str(entry["name"]) == effect:
			told = CharAffects.last_told(entry)
	if told < 0.0:
		return {}
	var mine: float = learned(effect)
	var length: float = mine if mine > 0.0 else affects.places.seconds_of(effect)
	if length <= 0.0:
		return {}
	var gone: float = maxf(affects.now() - told, 0.0)
	return {"left": 1.0 - gone / length, "seconds_left": length - gone, "measured": mine > 0.0}

func time(mark: Mark, effect: String) -> void:
	var timer: Dictionary = countdown(effect)
	var left: float = float(timer.get("left", -1.0)) if not timer.is_empty() else -1.0
	var measured: bool = bool(timer.get("measured", false))
	var overrun: bool = not timer.is_empty() and left < 0.0
	if mark.left != left or mark.measured != measured or mark.overrun != overrun:
		mark.left = left
		mark.measured = measured
		mark.overrun = overrun
		mark.queue_redraw()

func countdown_words(effect: String) -> String:
	var timer: Dictionary = countdown(effect)
	if timer.is_empty():
		return ""
	var left: float = float(timer["seconds_left"])
	if left < 0.0:
		return "over its usual time"
	return "about %s left (%s)" % [StatsBar.span(left), "measured" if bool(timer["measured"]) else "~ community-observed"]


func find_troubles() -> Array[Dictionary]:
	var found: Dictionary = {}
	if not playing():
		return []
	var told_now: Dictionary = flags.current()
	for key: String in told_now:
		found[key] = {"key": key, "word": flags.word_of(key), "hint": "", "rank": int(RANK.get(key, AFTER)),
			"tooltip": str(told_now[key]) if not str(told_now[key]).is_empty() else flags.word_of(key),
			"picture": key, "effect": FLAG_EFFECTS.get(key, key)}
		if key == EffectBubbles.WOUNDS:
			found[key]["effect"] = "wound"
			found[key]["count"] = flags.wound_list().size()
			for listed: Variant in flags.wound_list():
				var said: String = str((listed as Dictionary).get("severity", "")) if listed is Dictionary else str(listed).get_slice(" ", 1)
				found[key]["severity"] = worse(str(found[key].get("severity", "")), said.to_lower())
	if affects != null:
		for entry: Dictionary in affects.list():
			var effect: String = entry["name"]
			var look: Dictionary = affects.look_of(effect)
			if not str(entry["kind"]) in ["bad", "lock"] or not bool(look.get("strip", true)):
				continue
			if effect == "wound" and found.has(EffectBubbles.WOUNDS):
				continue
			var flag: String = str(look.get("flag", ""))
			if EffectBubbles.EFFECTS.has(flag):
				if int(flags.live(flag)[0]) != 0 and not found.has(flag):
					found[flag] = {"key": flag, "word": flags.word_of(flag), "hint": "", "rank": int(RANK.get(flag, AFTER)),
						"tooltip": affects.tooltip_of(effect, entry), "picture": flag, "effect": effect}
				continue
			var word: String = word_of(effect)
			var told: String = affects.tooltip_of(effect, entry)
			if found.has(word):
				found[word]["hint"] = "%s · %s" % [found[word]["hint"], effect]
				found[word]["tooltip"] = "%s\n%s" % [found[word].get("tooltip", ""), told.get_slice("\n", 0)] if effect == "wound" \
					else str(found[word].get("tooltip", told))
				if effect == "wound":
					found[word]["count"] = int(found[word].get("count", 1)) + 1
					found[word]["word"] = "Wounds %d" % int(found[word]["count"])
					found[word]["severity"] = worse(str(found[word].get("severity", "")), str(entry.get("severity", "")))
			else:
				found[word] = {"key": word, "word": word, "hint": effect if effect != word.to_lower() else "",
					"rank": int(RANK.get(word, AFTER - order_of(effect))), "tooltip": told, "picture": "wounds" if effect == "wound" else effect,
					"effect": effect, "severity": str(entry.get("severity", ""))}
	var list: Array[Dictionary] = []
	list.assign(found.values())
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["rank"]) < int(b["rank"]) if a["rank"] != b["rank"] else str(a["word"]) < str(b["word"]))
	return list

static func worse(a: String, b: String) -> String:
	var order: PackedStringArray = ["", "light", "deep", "serious", "critical", "grievous"]
	return a if order.find(a) >= order.find(b) else b

func shown_word(trouble: Dictionary) -> String:
	if affects == null or not affects.places.word(str(trouble.get("effect", "")), str(trouble.get("severity", ""))):
		return ""
	return str(trouble["word"])

func icon_cell(effect: String) -> Button:
	var button := Button.new()
	HudStyle.status_cell(button, "")
	button.name = "Icon"
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.keep_keys_away(button)
	button.custom_minimum_size.x = Mark.ICON + HudStyle.STATUS_PAD * 2.0
	var mark := Mark.new()
	button.add_child(mark)
	dress(mark, CharAffects.normalise(effect), "", false, false, false, false, 0)
	return button

func dress(mark: Mark, effect: String, word: String, dim: bool, struck: bool, wait: bool, ringed: bool, count: int) -> void:
	var picture: Texture2D = icons.texture(effect, "effect") if icons != null else null
	var letters: String = Mark.letters_of(word_of(effect) if affects != null else effect)
	if mark.picture == picture and mark.letters == letters and mark.word == word and mark.dim == dim and mark.struck == struck \
			and mark.waiting == wait and mark.ringed == ringed and mark.count == count:
		mark.queue_redraw()
		return
	mark.picture = picture
	mark.letters = letters
	mark.word = word
	mark.dim = dim
	mark.struck = struck
	mark.waiting = wait
	mark.ringed = ringed
	mark.count = count
	mark.queue_redraw()

func on_cell_input(effect: String, event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.double_click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		close_card()
		press(effect)

func card_words(key: String) -> String:
	if places.has(key):
		var lines: PackedStringArray = [affects.tooltip_of(key) if affects != null else key.capitalize(), hint_of(key)]
		var timed: String = countdown_words(key)
		if not timed.is_empty():
			lines.append(timed.left(1).to_upper() + timed.substr(1))
		if can_cast(key):
			lines.append("Double-click to cast it again.")
		return "\n".join(lines)
	for trouble: Dictionary in troubles:
		if str(trouble["key"]) == key:
			var timed_trouble: String = countdown_words(str(trouble.get("effect", "")))
			var said: String = str(trouble.get("tooltip", trouble["word"]))
			return said if timed_trouble.is_empty() else "%s\n%s" % [said, timed_trouble.left(1).to_upper() + timed_trouble.substr(1)]
	return ""

func open_card(key: String) -> void:
	var cell: Button = cells.get(key, trouble_cells.get(key)) as Button
	var words: String = card_words(key)
	if cell == null or words.is_empty():
		return
	card_of = key
	card_text.text = words
	card.reset_size()
	var wanted: Vector2 = card.get_combined_minimum_size()
	var at: Rect2 = get_global_rect()
	if cell.visible:
		at = Rect2(global_position + row_rect(cell).position, row_rect(cell).size) if _targets.has(cell) else cell.get_global_rect()
	card.size = wanted
	card.global_position = Vector2(maxf(at.position.x - wanted.x - 6.0, 0.0), maxf(at.get_center().y - wanted.y * 0.5, 0.0))
	card.visible = true
	_card_opened = Engine.get_process_frames()

func close_card() -> void:
	card_of = ""
	card.visible = false

func _input(event: InputEvent) -> void:
	var press_of := event as InputEventMouseButton
	if card.visible and press_of != null and press_of.pressed and Engine.get_process_frames() > _card_opened:
		var cell: Control = cells.get(card_of, trouble_cells.get(card_of)) as Control
		if cell == null or not cell.get_global_rect().has_point(press_of.position):
			close_card()

func trouble_words() -> PackedStringArray:
	var words: PackedStringArray = []
	for trouble: Dictionary in troubles:
		words.append(str(trouble["word"]))
	return words

func good_words() -> PackedStringArray:
	var names: Array = places.keys()
	names.sort_custom(func(a: String, b: String) -> bool:
		return order_of(a) < order_of(b) if order_of(a) != order_of(b) else a < b)
	var words: PackedStringArray = []
	for effect: String in names:
		words.append(word_of(effect))
	return words

func row_rect(control: Control) -> Rect2:
	return _targets.get(control, Rect2())

func trouble_colour(key: String) -> Color:
	return BUBBLE.lerp(ModeLetters.colour(self, "partial"), clampf((now() - float(began.get(key, -INF))) / BUBBLE_SECONDS, 0.0, 1.0))


func make_cell(node: String, word: String, clickable: bool, pill: bool = false) -> Button:
	var button := Button.new()
	if pill:
		HudStyle.trouble_pill(button, word)
	else:
		HudStyle.status_cell(button, word)
	button.name = node
	if not clickable:
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(button)
	return button

static func paint(button: Button, colour: Color) -> void:
	if button.has_theme_color_override("font_color") and button.get_theme_color("font_color") == colour:
		return
	for which: String in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(which, colour)

func good_colour(effect: String) -> Color:
	match state_of(effect):
		"bright": return BRIGHT
		"on": return ModeLetters.colour(self, "on")
		"faded": return ModeLetters.colour(self, "partial")
	return ModeLetters.colour(self, "off")

func refresh() -> void:
	_since = 0.0
	var at: float = now()
	var show: bool = playing() and not held_back
	take_list(at)
	var names: Array = places.keys()
	names.sort_custom(func(a: String, b: String) -> bool:
		return order_of(a) < order_of(b) if order_of(a) != order_of(b) else a < b)
	for effect: String in names:
		if not cells.has(effect):
			var cell: Button = make_cell(effect.capitalize().replace(" ", ""), "", true)
			cell.pressed.connect(func() -> void: open_card(effect))
			cell.gui_input.connect(func(event: InputEvent) -> void: on_cell_input(effect, event))
			var made := Mark.new()
			cell.add_child(made)
			cell.visible = false
			cells[effect] = cell
			marks[effect] = made
		var button: Button = cells[effect]
		paint(button, good_colour(effect))
		var state: String = state_of(effect)
		dress(marks[effect], effect, "", state in ["faded", "off"], state == "faded", waiting(effect), false, 0)
		time(marks[effect], effect if state in ["on", "bright"] else "")
		KeyHints.set_hint(button, hint_of(effect))
		HudStyle.game_info(button, affects.tooltip_of(effect) if affects != null else effect.capitalize())
		button.modulate = ModeLetters.waiting_fade(waiting(effect))
	troubles = column_of(find_troubles(), at)
	var present: Dictionary = {}
	for trouble: Dictionary in troubles:
		var key: String = trouble["key"]
		present[key] = true
		if not trouble_cells.has(key):
			var made_cell: Button = make_cell(key.capitalize().replace(" ", ""), "", true, true)
			made_cell.pressed.connect(func() -> void: open_card(key))
			var made := Mark.new()
			made.mirrored = true
			made_cell.add_child(made)
			made_cell.visible = false
			trouble_cells[key] = made_cell
			trouble_marks[key] = made
		var cell: Button = trouble_cells[key]
		paint(cell, trouble_colour(key))
		var tmark: Mark = trouble_marks[key]
		tmark.phrase = active_phrase(trouble)
		tmark.phrase_alpha = phrase_alpha_of(trouble, at)
		dress(tmark, str(trouble["picture"]), "" if terse else shown_word(trouble), false, false, false, true, int(trouble.get("count", 1)))
		time(tmark, str(trouble.get("effect", "")))
		KeyHints.set_hint(cell, str(trouble["hint"]))
		HudStyle.game_info(cell, str(trouble.get("tooltip", "")))
	for key: String in began.keys():
		if not present.has(key):
			began.erase(key)
	var live_effects: Dictionary = {}
	for trouble: Dictionary in troubles:
		live_effects[CharAffects.normalise(str(trouble.get("effect", "")))] = true
	for effect: String in phrase_started.keys():
		if not live_effects.has(effect) and at - float(phrase_started[effect]) >= PHRASE_HOLD_SECONDS + PHRASE_FADE_SECONDS:
			phrase_started.erase(effect)
			phrases.erase(effect)
	_was_shown = show
	if visible != show:
		visible = show
	arrange()

func column_of(found: Array[Dictionary], at: float) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	var rank: Dictionary = {}
	for trouble: Dictionary in found:
		var key: String = trouble["key"]
		var effect: String = str(trouble.get("effect", ""))
		if affects != null and affects.places.state_of(effect if not effect.is_empty() else key) == MessagePlaces.FRAME:
			continue
		if not began.has(key):
			began[key] = at if _was_shown else -INF
		rank[key] = kept.size()
		kept.append(trouble)
	kept.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var when_a: float = began[a["key"]]
		var when_b: float = began[b["key"]]
		if when_a != when_b:
			return when_a < when_b
		var rank_a: int = rank[a["key"]]
		var rank_b: int = rank[b["key"]]
		return rank_a < rank_b)
	return kept

func arrange(resizing: bool = false) -> void:
	var at: float = now()
	var phrase_sig: Array = troubles.map(func(trouble: Dictionary) -> String:
		return "%s:%.2f" % [active_phrase(trouble), phrase_alpha_of(trouble, at)])
	var signature: String = "%s|%s|%s|%s|%s|%s" % [size, troubles.map(func(trouble: Dictionary) -> String: return str(trouble["key"])),
		troubles.map(shown_word), phrase_sig, max_rows, affects != null and affects.known]
	if signature == _arranged:
		return
	_arranged = signature
	for cell: Button in cells.values():
		cell.visible = false
	unknown.visible = false
	paint(unknown, ModeLetters.colour(self, ""))
	for each: Label in _dots:
		each.visible = false
	shown = PackedStringArray()
	folded = PackedStringArray()
	var present: Dictionary = {}
	for trouble: Dictionary in troubles:
		present[trouble["key"]] = true
	for key: String in trouble_cells:
		if not present.has(key):
			(trouble_cells[key] as Button).visible = false
	var count: int = troubles.size()
	var fit: int = count if count <= max_rows else maxi(max_rows - 1, 0)
	folded_troubles.clear()
	for index: int in range(count - fit):
		folded_troubles.append(str(troubles[index]["word"]))
	terse = false
	for trouble: Dictionary in troubles:
		if Mark.width_for(trouble_cells[trouble["key"]], shown_word(trouble)) > size.x:
			terse = true
	var row: int = 0
	for index: int in range(count - 1, count - 1 - fit, -1):
		var trouble: Dictionary = troubles[index]
		var cell: Button = trouble_cells[trouble["key"]]
		var mark: Mark = trouble_marks[trouble["key"]]
		mark.word = "" if terse else shown_word(trouble)
		mark.phrase = "" if terse else active_phrase(trouble)
		mark.phrase_alpha = 0.0 if terse else phrase_alpha_of(trouble, at)
		var label_for_width: String = mark.phrase if (not mark.phrase.is_empty() and mark.phrase_alpha > 0.0) else mark.word
		mark.queue_redraw()
		place_row(cell, row, Mark.width_for(cell, label_for_width), resizing)
		row += 1
	for index: int in range(count - fit):
		(trouble_cells[troubles[index]["key"]] as Button).visible = false
	more.visible = fit < count
	if more.visible:
		more.text = "+%d" % folded_troubles.size()
		KeyHints.set_hint(more, ", ".join(folded_troubles))
		paint(more, trouble_colour(str(troubles[0]["key"])))
		place_row(more, row, HudStyle.status_width(more, PackedStringArray([more.text])), resizing)
		row += 1
	else:
		paint(more, ModeLetters.colour(self, "off"))
	if row != rows_used:
		rows_used = row
		minimum_size_changed.emit()

func column_height() -> float:
	return rows_used * HudStyle.HIT + maxi(rows_used - 1, 0) * ROW_GAP

func place_row(control: Control, row: int, width: float, resizing: bool) -> void:
	var target := Vector2(size.x - width, size.y - HudStyle.HIT - row * (HudStyle.HIT + ROW_GAP))
	control.size = Vector2(width, HudStyle.HIT)
	_targets[control] = Rect2(target, control.size)
	var slide: Tween = _slides.get(control)
	if slide != null and slide.is_valid():
		slide.kill()
	if resizing or not control.visible or not is_inside_tree() or is_equal_approx(control.position.y, target.y):
		control.position = target
	else:
		control.position.x = target.x
		var made: Tween = control.create_tween()
		made.tween_property(control, "position:y", target.y, SLIDE_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_slides[control] = made
	control.visible = true

func dot(index: int) -> Label:
	while _dots.size() <= index:
		var made: Label = HudStyle.status_dot()
		made.visible = false
		add_child(made)
		_dots.append(made)
	return _dots[index]
