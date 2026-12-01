class_name EffectsStrip
extends Control

# The effects on the character (docs/current/hud-and-input.md, "Lower right: effects, modes and figures"). Since ADR 0191
# (the user, 2026-11-30: "The negative effects should go UP on the list, i.e. pop up and move up aligned to the right
# side of the screen. Positive build the same line as near avatar.") it draws only the troubles, as a column at the
# right edge over the figures (StatsBar): one trouble a row, its icon at the edge and its word left of it, the newest at
# the column's foot; a new one comes in bright and the rows over it move up (arrange(), place_row()). The good spells
# are still tracked here (their places, states, durations and casts) and drawn by the row under the portrait
# (CharacterEffects), whose click is press() below; which class stands where is the place table's (`frame`, `status`).
# The rest of this header is the earlier status line's design, kept for the tracking it describes. The user, 2026-10-02: "Probably middle is good for things
# like permanent positive casts - armour, shield, bless, sanctuary, bob, strength etc etc"; and of the troubles:
# "I wanted to 'bubble up' the negative effects on the right side and keep them there. This includes thirsty,
# hungry, wounds, poison, panic etc etc."
#
#     [armour] [shield] [str] [bless] [sanct] [bob] [sense]           [NQ] [poison] Poisoned [wounds] Wounds 2
#
# Every effect is an icon (FEAT.412; shown under the player's bars too, CharacterEffects, until the user's play test
# picks how the two places split them): its generated picture
# (HudIcons, assets/ui/generated/v1), or where it has none a drawn mark, its word's first letters in a disc (Mark).
# The important troubles carry their word beside the icon; which ones is the place table's `word` column
# (MessagePlaces.word(): poison, blindness, bleeding, hunger, thirst, panic, a critical or grievous wound...), never
# this view's. From the left, the good spells as switches, in the switches' own colours (ModeLetters.colour()):
#
#   on            the picture whole, in the "on" green
#   just cast     bright for BRIGHT_SECONDS after MUME's line said it took hold or was renewed, then green
#   just faded    dimmed and struck through, warm, for FADED_SECONDS: the moment to cast it again
#   off           dimmed, grey, in its place, until the character leaves the game
#   waiting       a cast sent, MUME has not answered: faded, a dotted bar under it
#
# A word gets its place once the spell has been on the character since it came into the game, and keeps it: the
# strip becomes the list of what this character keeps up. MUME does not say who cast a spell, so every good one
# that was on gets a place; one the character cannot cast again (not in a `prac` table that came whole, or no
# spell at all: a potion, a draught) goes after its FADED_SECONDS instead of staying grey. The words are
# data/ui/affects.json's `short`, their order is that file's, and a cell is as wide as its word, so nothing moves
# when a state changes. A name the file does not know stands after them while it is on. Before anything is known
# of the character's effects (no line, no `stat`) the strip says "—".
#
# A click on any cell opens its card (the effect's name, what it does, how long it has been on; it stays until clicked
# away). A double click on a good one casts the spell on the character, whatever its state (the user: "Recasting is ok when
# spell is still on. restoring hp pools, refreshing duration etc."): the command is the spell's own in
# data/ui/skills.json, asked of the spells' row beside the fight line (ActionButtons: `cast '<name>'` by default),
# and the action model is asked first under the same name a slot uses (`slot.<name>`), so mana, position and the
# fight's rules stop it with their reason on the line over the band. The word then fades and takes no click until
# MUME's line for the spell comes, a cast is refused, or ModeLetters.AWAIT_SECONDS pass. A spell the character
# does not know is not cast. Nothing is sent but by a double click.
#
# At the right end, right-aligned before the figures, every trouble while it lasts, in the warm colour, hungry
# and thirsty no dimmer than the rest. A word that begins comes in bright and settles to warm over
# BUBBLE_SECONDS; nothing else moves. Their order is fixed, the most pressing nearest the figures (RANK):
#
#     Hungry · Thirsty · the after-effects · No quit · Panic · Snared · Asleep · Blind · Poisoned · Bleeding · Wounds N
#
# They come from the live flags (EffectBubbles: the group's own member, Char.Vitals, a fresh `stat`, the wounds)
# and from CharAffects' bad and lock entries; where a flag and an effect say the same thing (blind and blindness)
# it is one cell, and noquit and novoid are one "No quit". The troubles cast nothing and are never folded: where
# the middle is too narrow the good spells at the table's end fold into "+N" first.
#
# What a word is about is its hint (KeyHints, while Alt is held): "armour · on 14 min", "armour · faded",
# "armour · off", "armour · from stat" where only `stat` told; a trouble's full name where its word is short for
# one ("Tired": "tiredness"). Each word carries the effect's tooltip (round 4, requested: FEAT.20).
#
# How long a spell lasted, from its last line to its end, is written to the profile by character and spell
# (`durations`, the last DURATIONS_KEPT), and nothing is drawn from it (docs/current/hud-and-input.md, "Lower right: effects, modes and figures"). An end `stat`
# told rather than a line counts too, since CharAffects does not say which it was: such a length is too long.
# tests/effects_strip_smoke.gd.

const BRIGHT_SECONDS: float = 2.0
const FADED_SECONDS: float = 15.0
const BUBBLE_SECONDS: float = 2.0
const REFRESH_SECONDS: float = 0.25
## A spell just cast or renewed, and a trouble as it comes up.
const BRIGHT := Color(0.97, 1.0, 0.95)
const BUBBLE := Color(1.0, 0.96, 0.88)
## The least left between the good spells and the troubles.
const PART_GAP: float = 16.0
## The troubles' column (ADR 0191): the gap between its rows, and how long the rows take to move up or down a row.
const ROW_GAP: float = 4.0
const SLIDE_SECONDS: float = 0.18
## Where a trouble stands, the highest nearest the figures: the flags' keys and the words of the locks. An
## after-effect (a bad entry of the table that is no flag) stands at AFTER less its place in the table.
const RANK: Dictionary = {"hungry": 0, "thirsty": 1, "No quit": 100, "Panic": 101, "snared": 110, "slept": 111,
	"blind": 112, "poison": 113, "wound": 114, "wounds": 115}
const AFTER: int = 90
## A live flag's key -> the effect it is (data/ui/affects.json's `flag`, and the two flags no effect names).
const FLAG_EFFECTS: Dictionary[String, String] = {"poison": "poison", "blind": "blindness", "slept": "sleep",
	"hungry": "hunger", "thirsty": "thirst", "wound": "bleeding", "snared": "entangled"}
## The profile's field the spells' lengths are kept in, by character, and how many of each.
const DURATIONS_FIELD: String = "durations"
const DURATIONS_KEPT: int = 6

## A cell's picture (FEAT.412): the effect's generated picture (HudIcons), or where it has none a drawn mark, its
## first letters in a disc; then its word where the place table says it stands beside the icon (MessagePlaces.word()).
## Each state reads by shape as well as colour: on whole; waiting dimmed, a dotted bar under it; faded dimmed and
## struck through; off dimmed; a trouble ringed; a count (wounds) at its lower right.
class Mark extends Control:
	const ICON: float = 18.0
	var picture: Texture2D = null
	var letters: String = ""
	var word: String = ""
	var dim: bool = false
	var struck: bool = false
	var waiting: bool = false
	var ringed: bool = false
	var count: int = 0
	## The countdown (FEAT.412 B, ADR 0184): the share of its time left, 0..1, or -1 for none; measured (this
	## character's own learned length: a solid ring) or community-observed (dimmed and dashed); past its time, "!".
	var left: float = -1.0
	var measured: bool = false
	var overrun: bool = false
	## The troubles' column (ADR 0191): the picture at the cell's right end, the word left of it, so that the pictures
	## stand in one line at the screen's edge.
	var mirrored: bool = false

	func _init() -> void:
		name = "Mark"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	## The box the picture stands in, at the cell's left (at its right end in the column).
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
				# Community-observed: dimmed, in dashes.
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
		if count > 1:
			var digits: String = str(count)
			var tiny: int = maxi(font_size - 4, 7)
			var corner: Vector2 = at.end + Vector2(1.0, 1.0) - font.get_string_size(digits, HORIZONTAL_ALIGNMENT_LEFT, -1, tiny)
			draw_string_outline(font, Vector2(corner.x, at.end.y + 1.0), digits, HORIZONTAL_ALIGNMENT_LEFT, -1, tiny, 3, Color(HudStyle.ink(self, &"shadow"), 0.8))
			draw_string(font, Vector2(corner.x, at.end.y + 1.0), digits, HORIZONTAL_ALIGNMENT_LEFT, -1, tiny, ink)
		if not word.is_empty():
			var baseline: float = (size.y - font.get_height(font_size)) * 0.5 + font.get_ascent(font_size)
			var word_x: float = at.end.x + HudStyle.STATUS_PAD
			if mirrored:
				word_x = at.position.x - HudStyle.STATUS_PAD - font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			draw_string(font, Vector2(word_x, baseline), word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)

	## How wide a cell with this word is: the picture alone, or the picture and the word after it.
	static func width_for(button: Button, word_of: String) -> float:
		if word_of.is_empty():
			return HudStyle.HIT
		var font: Font = button.get_theme_font("font")
		var font_size: int = button.get_theme_font_size("font_size")
		return ceilf(HudStyle.STATUS_PAD * 3.0 + ICON + font.get_string_size(word_of, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)

	## A drawn mark's letters for a word: the initials of two words ("No quit": "NQ"), else its first two letters.
	static func letters_of(word_of: String) -> String:
		var parts: PackedStringArray = word_of.split(" ", false)
		if parts.size() >= 2:
			return (parts[0].left(1) + parts[1].left(1)).to_upper()
		return word_of.left(2).capitalize()

var affects: CharAffects
## The live flags and the wounds, and which source wins.
var flags := EffectBubbles.new()
## The spells' row beside the fight line: its table says what a spell's command is and what the character knows.
var spells: ActionButtons
var send: Callable
var gate: SessionGate
## Hidden by View › HUD panels (Hud.set_panels_shown()).
var held_back: bool = false
## What the character can do now (bind_actions()); null for a strip that asks nobody.
var model: ActionModel
## Seconds, for the strip's own waits; a test replaces it.
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
## The profile the spells' lengths are kept in (open_profile()).
var store: ProfileStore = null
var profile: Dictionary = {}

## Spell -> {on, told (when a line last told of it, -1 none), since (-1 none), source, bright_until, faded_at}: every
## good spell that has been on the character since it came into the game.
var places: Dictionary = {}
## Spell -> its cell; spell -> the line through it.
var cells: Dictionary = {}
var marks: Dictionary = {}
## Trouble key -> its cell's picture.
var trouble_marks: Dictionary = {}
## The pictures (Hud's HudIcons); none: every cell is a drawn mark.
var icons: HudIcons = null
## The card a click opens (name, what it does, how long on): it stays until clicked away.
var card := PanelContainer.new()
var card_text := Label.new()
## What the card is about now ("" while closed).
var card_of: String = ""
var _card_opened: int = -1
## Whether the troubles stand without their words this time (arrange(): room for the good spells first).
var terse: bool = false
## Spell -> when its click went, while MUME's line is waited for.
var pending: Dictionary = {}
## The good spells that have a cell on the line now, in order, and those folded into "+N".
var shown: PackedStringArray = []
var folded: PackedStringArray = []
## The troubles on the line now, left to right: {key, word, hint}.
var troubles: Array[Dictionary] = []
## The troubles' column (ADR 0191): how many rows the HUD gives it (the room between the figures and the minimap, less
## the change notices'), and how many it holds now (its troubles and the "+N" over them; the HUD sets the notices over it).
var max_rows: int = 12
var rows_used: int = 0
## The troubles folded into the "+N" at the column's top, oldest first.
var folded_troubles: PackedStringArray = []
## Each row's move to its new place, so that a second move replaces the first, and the place it moves to.
var _slides: Dictionary = {}
var _targets: Dictionary = {}
## Trouble key -> its cell; key -> when its word came up.
var trouble_cells: Dictionary = {}
var began: Dictionary = {}
## "+N" and "—".
var more: Button
var unknown: Button
var _dots: Array[Label] = []
var _since: float = 0.0
var _epoch: int = -1
var _package: bool = false
## Whether nothing has been taken in since bind(): what is on already then is no news either.
var _fresh: bool = true
## Whether the strip showed at the last refresh: what is on as it comes into sight does not bubble up.
var _was_shown: bool = false
var _arranged: String = ""

func _init() -> void:
	name = "EffectsStrip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	more = make_cell("More", "+1", false)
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

## The action model: a click asks it before it sends, and a cast MUME refuses ends the words' waits.
func bind_actions(source: ActionModel) -> void:
	if model != null and model.refusal_heard.is_connected(on_refusal):
		model.refusal_heard.disconnect(on_refusal)
	model = source
	if model != null:
		model.refusal_heard.connect(on_refusal)

## The profile the spells' lengths are written to, saved through `with`.
func open_profile(with: ProfileStore, chosen: Dictionary) -> void:
	store = with
	profile = chosen

func playing() -> bool:
	return gate != null and gate.playing()

func now() -> float:
	return float(clock.call())

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		arrange()
	elif what == NOTIFICATION_THEME_CHANGED:
		# The font is the theme's: the cells are measured again where that changes.
		_arranged = ""
		arrange()

func _process(delta: float) -> void:
	_since += delta
	if _since >= REFRESH_SECONDS or (playing() and not held_back) != visible or settling():
		refresh()

## Whether a trouble's word is still settling from bright to warm: the strip is then coloured every frame.
func settling() -> bool:
	var at: float = now()
	for key: String in began:
		if at - float(began[key]) < BUBBLE_SECONDS:
			return true
	return false

# -- The good spells ------------------------------------------------------------------------------------------

## The table's word for an effect, or one made from its name (ActionButtons.short_of()).
func word_of(effect: String) -> String:
	var short: String = str(affects.look_of(effect).get("short", "")) if affects != null else ""
	return short if not short.is_empty() else ActionButtons.short_of({"name": effect})

## Where an effect stands among the good ones: its place in the table, past it for a name the table lacks.
func order_of(effect: String) -> int:
	var at: int = 0
	for key: String in affects.table:
		if effect == key or (bool((affects.table[key] as Dictionary).get("prefix", false)) and effect.begins_with(key)):
			return at
		at += 1
	return at

## The spells' row's entry for a good effect that is a spell (data/ui/skills.json, or the character's own table),
## cast on the character itself; {} for what is no spell.
func spell_entry(effect: String) -> Dictionary:
	if spells == null or affects == null or affects.kind_of(effect) != "good":
		return {}
	var told: bool = str((spells.table.get(effect, {}) as Dictionary).get("kind", "")) == "spell"
	if not told and not (spells.known != null and spells.known.knows(effect) == ActionFacts.YES):
		return {}
	var entry: Dictionary = spells.entry_of(effect)
	entry["target"] = false
	return entry

## Whether a click on the word casts: a spell, and not one a table that came whole lacks.
func can_cast(effect: String) -> bool:
	var entry: Dictionary = spell_entry(effect)
	return not entry.is_empty() and not spells.lacking(entry)

## Whether a double click on the cell would cast now: a spell the character may cast, and no cast waiting.
func castable(effect: String) -> bool:
	return can_cast(effect) and not waiting(effect)

func waiting(effect: String) -> bool:
	return pending.has(effect)

## "bright", "on", "faded" or "off"; "" for an effect with no place.
func state_of(effect: String) -> String:
	if not places.has(effect):
		return ""
	var place: Dictionary = places[effect]
	if bool(place["on"]):
		return "bright" if now() < float(place["bright_until"]) else "on"
	return "faded" if now() - float(place["faded_at"]) < FADED_SECONDS else "off"

## A double click on a good cell: the spell's command, sent once; the cell waits for MUME's line.
func press(effect: String) -> void:
	if waiting(effect) or not send.is_valid() or not playing() or not can_cast(effect):
		return
	var entry: Dictionary = spell_entry(effect)
	# The model's word first, as for a slot: a checked block holds the first click and says why.
	if model != null and not model.press(spells.action_of(entry), spells.about(entry)):
		ActionNotice.flash(cells.get(effect) as Button)
		return
	var went: Variant = send.call(spells.command_for(entry, ""))
	if went == null or bool(went):
		pending[effect] = now()
		refresh()

## MUME refused a cast (MMapper.Char.Refused): no line for the spell will come, so the waits are over.
func on_refusal(event: Dictionary) -> void:
	if str(event.get("action", "")) == "cast" and not pending.is_empty():
		pending.clear()
		refresh()

## Takes in what CharAffects lists now: which places are on, which lit up, which have just faded, which go.
func take_list(at: float) -> void:
	if affects == null:
		return
	if affects.epoch != _epoch:
		# The character left the game: nothing seen of it outlives that.
		_epoch = affects.epoch
		forget()
	# MMapper's own list as it first arrives is a replay of what was on already, not news.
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
		# Not the character's to cast again: gone once it has been seen to fade.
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

func drop(effect: String) -> void:
	places.erase(effect)
	if cells.has(effect):
		(cells[effect] as Button).queue_free()
		cells.erase(effect)
		marks.erase(effect)

## What a good word's hint says: "armour · on 14 min", "armour · from stat", "armour · faded", "armour · off".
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

## Keeps how long a spell lasted in the profile, by character: the last DURATIONS_KEPT of each. Nothing reads it yet.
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

## This character's own lengths of the effect (record()), their mean in seconds; -1 where none is kept.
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

## The effect's countdown (ADR 0184): {left (0..1, may be below 0), seconds_left, measured}, or {} where none is drawn:
## no line told when it began or was renewed (only `stat` listed it), or no length is known (no learned one, and the
## community table cites none or is contested). The real down or renew line always wins: a new line restarts it.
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

## Gives a cell its countdown ring.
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

## The countdown in words: "about 3 min left (community-observed)", "over its usual time"; "" for none.
func countdown_words(effect: String) -> String:
	var timer: Dictionary = countdown(effect)
	if timer.is_empty():
		return ""
	var left: float = float(timer["seconds_left"])
	if left < 0.0:
		return "over its usual time"
	return "about %s left (%s)" % [StatsBar.span(left), "measured" if bool(timer["measured"]) else "~ community-observed"]

# -- The troubles ---------------------------------------------------------------------------------------------

## The troubles on the character now, left to right, the most pressing last: {key, word, hint}. A live flag and an
## effect of the table that names it (`flag`) are one; two effects with one word (noquit, novoid) are one.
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
			# The wounds of the last stat or info: how many, and the worst of MUME's words for the word beside the icon.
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
			# The wounds are one cell: where the flags give them (the last stat or info), MMapper's own wound entries join it.
			if effect == "wound" and found.has(EffectBubbles.WOUNDS):
				continue
			var flag: String = str(look.get("flag", ""))
			if EffectBubbles.EFFECTS.has(flag):
				# The livest source first: the group's or Char.Vitals' no stands against a line seen earlier.
				if int(flags.live(flag)[0]) != 0 and not found.has(flag):
					found[flag] = {"key": flag, "word": flags.word_of(flag), "hint": "", "rank": int(RANK.get(flag, AFTER)),
						"tooltip": affects.tooltip_of(effect, entry), "picture": flag, "effect": effect}
				continue
			var word: String = word_of(effect)
			# A wound in words, as MMapper details it (round 4): "Deep wound, left foot: poorly bound".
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
				# Its full name where the word is short for one.
				found[word] = {"key": word, "word": word, "hint": effect if effect != word.to_lower() else "",
					"rank": int(RANK.get(word, AFTER - order_of(effect))), "tooltip": told, "picture": "wounds" if effect == "wound" else effect,
					"effect": effect, "severity": str(entry.get("severity", ""))}
	var list: Array[Dictionary] = []
	list.assign(found.values())
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["rank"]) < int(b["rank"]) if a["rank"] != b["rank"] else str(a["word"]) < str(b["word"]))
	return list

## The worse of two of MUME's wound words (CharAffects' order: light, deep, serious, critical, grievous).
static func worse(a: String, b: String) -> String:
	var order: PackedStringArray = ["", "light", "deep", "serious", "critical", "grievous"]
	return a if order.find(a) >= order.find(b) else b

## The word a trouble's cell shows beside its icon: the place table's important ones only (MessagePlaces.word()).
func shown_word(trouble: Dictionary) -> String:
	if affects == null or not affects.places.word(str(trouble.get("effect", "")), str(trouble.get("severity", ""))):
		return ""
	return str(trouble["word"])

## Sets a cell's picture: the effect's own, or a drawn mark of its word's letters.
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

## A double click on a good effect's cell casts it (FEAT.412: the plain click opens the card).
func on_cell_input(effect: String, event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.double_click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		close_card()
		press(effect)

## What the card says of a cell: the effect's name and what it does, its state, and how to cast it again.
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

## Opens the card over the cell of `key`; a click outside closes it.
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
	# ADR 0191: left of its row, level with it, so that it covers no other row of the column.
	card.global_position = Vector2(maxf(at.position.x - wanted.x - 6.0, 0.0), maxf(at.get_center().y - wanted.y * 0.5, 0.0))
	card.visible = true
	_card_opened = Engine.get_process_frames()

func close_card() -> void:
	card_of = ""
	card.visible = false

## The card stays until a click elsewhere: any press after the frame it opened in closes it (the press goes on).
func _input(event: InputEvent) -> void:
	var press_of := event as InputEventMouseButton
	if card.visible and press_of != null and press_of.pressed and Engine.get_process_frames() > _card_opened:
		var cell: Control = cells.get(card_of, trouble_cells.get(card_of)) as Control
		if cell == null or not cell.get_global_rect().has_point(press_of.position):
			close_card()

## The words of the troubles on the line, left to right.
func trouble_words() -> PackedStringArray:
	var words: PackedStringArray = []
	for trouble: Dictionary in troubles:
		words.append(str(trouble["word"]))
	return words

## The words of the good spells this strip tracks, in the table's order: what the row under the portrait draws (ADR 0191).
func good_words() -> PackedStringArray:
	var names: Array = places.keys()
	names.sort_custom(func(a: String, b: String) -> bool:
		return order_of(a) < order_of(b) if order_of(a) != order_of(b) else a < b)
	var words: PackedStringArray = []
	for effect: String in names:
		words.append(word_of(effect))
	return words

## Where a row of the column stands once its move is over (the rows slide, ADR 0191); an empty rect for none.
func row_rect(control: Control) -> Rect2:
	return _targets.get(control, Rect2())

## A trouble's colour now: bright as it comes up, settling to the switches' warm.
func trouble_colour(key: String) -> Color:
	return BUBBLE.lerp(ModeLetters.colour(self, "partial"), clampf((now() - float(began.get(key, -INF))) / BUBBLE_SECONDS, 0.0, 1.0))

# -- The line -------------------------------------------------------------------------------------------------

## A cell of the line: its word at the small size, as tall as the line, as wide as the word. One that takes no
## click lets the pointer through.
func make_cell(node: String, word: String, clickable: bool) -> Button:
	var button := Button.new()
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
	# The good spells' cells, each made once and kept while its place is.
	var names: Array = places.keys()
	names.sort_custom(func(a: String, b: String) -> bool:
		return order_of(a) < order_of(b) if order_of(a) != order_of(b) else a < b)
	for effect: String in names:
		if not cells.has(effect):
			var cell: Button = make_cell(effect.capitalize().replace(" ", ""), "", true)
			# FEAT.412: a click opens the card; a double click casts (the card says so).
			cell.pressed.connect(func() -> void: open_card(effect))
			cell.gui_input.connect(func(event: InputEvent) -> void: on_cell_input(effect, event))
			var made := Mark.new()
			cell.add_child(made)
			# ADR 0191: never drawn here (the row under the portrait draws the good spells).
			cell.visible = false
			cells[effect] = cell
			marks[effect] = made
		var button: Button = cells[effect]
		paint(button, good_colour(effect))
		var state: String = state_of(effect)
		dress(marks[effect], effect, "", state in ["faded", "off"], state == "faded", waiting(effect), false, 0)
		time(marks[effect], effect if state in ["on", "bright"] else "")
		KeyHints.set_hint(button, hint_of(effect))
		# Round 4: the effect's tooltip (the user asked for it; an exception to play mode's none).
		button.tooltip_text = affects.tooltip_of(effect) if affects != null else effect.capitalize()
		button.modulate = ModeLetters.waiting_fade(waiting(effect))
	# The troubles: what comes up while the strip shows comes in bright.
	troubles = column_of(find_troubles(), at)
	var present: Dictionary = {}
	for trouble: Dictionary in troubles:
		var key: String = trouble["key"]
		present[key] = true
		if not trouble_cells.has(key):
			var made_cell: Button = make_cell(key.capitalize().replace(" ", ""), "", true)
			made_cell.pressed.connect(func() -> void: open_card(key))
			var made := Mark.new()
			made.mirrored = true
			made_cell.add_child(made)
			# Hidden until arrange() gives it its row, so that a new row appears in place rather than sliding in.
			made_cell.visible = false
			trouble_cells[key] = made_cell
			trouble_marks[key] = made
		var cell: Button = trouble_cells[key]
		paint(cell, trouble_colour(key))
		dress(trouble_marks[key], str(trouble["picture"]), "" if terse else shown_word(trouble), false, false, false, true, int(trouble.get("count", 1)))
		time(trouble_marks[key], str(trouble.get("effect", "")))
		KeyHints.set_hint(cell, str(trouble["hint"]))
		cell.tooltip_text = str(trouble.get("tooltip", ""))
	for key: String in began.keys():
		if not present.has(key):
			began.erase(key)
	_was_shown = show
	if visible != show:
		visible = show
	arrange(names)

## The troubles the column holds, oldest first (ADR 0191): a new one comes in at the foot and those already there move
## up. Those there when the column first showed stand in RANK order before any that came later. A class the place
## table puts in the row under the portrait (state `frame`) stays out.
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

## Gives every trouble its row in the column (ADR 0191), the newest at the foot, right-aligned; where they are more
## than max_rows the oldest fold into a "+N" at the top. The good spells are not drawn here: the row under the
## portrait shows them (CharacterEffects reads their state from this strip).
func arrange(_names: Array = []) -> void:
	var signature: String = "%s|%s|%s|%s|%s" % [size, troubles.map(func(trouble: Dictionary) -> String: return str(trouble["key"])),
		troubles.map(shown_word), max_rows, affects != null and affects.known]
	if signature == _arranged:
		return
	_arranged = signature
	for cell: Button in cells.values():
		cell.visible = false
	unknown.visible = false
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
	# A word wider than the column gives way: every trouble then stands as its icon alone.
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
		mark.queue_redraw()
		place_row(cell, row, Mark.width_for(cell, mark.word))
		row += 1
	for index: int in range(count - fit):
		(trouble_cells[troubles[index]["key"]] as Button).visible = false
	more.visible = fit < count
	if more.visible:
		more.text = "+%d" % folded_troubles.size()
		KeyHints.set_hint(more, ", ".join(folded_troubles))
		paint(more, trouble_colour(str(troubles[0]["key"])))
		place_row(more, row, HudStyle.status_width(more, PackedStringArray([more.text])))
		row += 1
	if row != rows_used:
		rows_used = row
		minimum_size_changed.emit()

## The column's height now: its rows and the gaps between them (0 with no trouble).
func column_height() -> float:
	return rows_used * HudStyle.HIT + maxi(rows_used - 1, 0) * ROW_GAP

## Puts a control on row `row` from the column's foot, right-aligned. A row that was showing moves to its new place
## over SLIDE_SECONDS (the column moves up as a trouble comes in); a new one appears in place.
func place_row(control: Control, row: int, width: float) -> void:
	var target := Vector2(size.x - width, size.y - HudStyle.HIT - row * (HudStyle.HIT + ROW_GAP))
	control.size = Vector2(width, HudStyle.HIT)
	_targets[control] = Rect2(target, control.size)
	var slide: Tween = _slides.get(control)
	if slide != null and slide.is_valid():
		slide.kill()
	if not control.visible or not is_inside_tree() or is_equal_approx(control.position.y, target.y):
		control.position = target
	else:
		control.position.x = target.x
		var made: Tween = control.create_tween()
		made.tween_property(control, "position:y", target.y, SLIDE_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_slides[control] = made
	control.visible = true

## The "·" between two cells, made on first need.
func dot(index: int) -> Label:
	while _dots.size() <= index:
		var made: Label = HudStyle.status_dot()
		made.visible = false
		add_child(made)
		_dots.append(made)
	return _dots[index]
