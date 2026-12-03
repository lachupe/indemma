class_name ModeBadges
extends HBoxContainer

# How the character is set to fight, as one row of worded pills (TODO 8.5). The user, 2026-10-01: "badges
# should all be clickable. Riding - to lead, wimpy to aggressive etc."
#
#     ( Mood: Prudent ) ( Alert: Normal ) ( Flee <30 · 32% )
#
# Each pill says what it is before MUME's word, since "Normal" is a mood and an alertness both.
#
# On the status line (StatsBar, docs/current/hud-and-input.md, "Lower right: effects, modes and figures") the same two clicks stand as cells instead of
# pills (line()): "Mood normal · Alert normal", words parted by a thin "·", each cell as wide as its longest
# value so that a mood that changes moves nothing beside it, "—" until MUME has said it, and no wimpy. The
# names go where the line has no room for them (set_named()), and the owner's own cell, the spellcasting
# effort, stands between the two (place_between()).
#
#   mood        MUME's word, always shown once MUME has said it ("Normal" too): cool for wimpy and prudent,
#               plain for normal, warm for brave and aggressive, the danger colour for berserk. A click (left or
#               right) opens every mood to pick from, the one MUME has greyed (FEAT.413: the user, 2026-11-29,
#               "keep it as is, a list"; the one-click swap of wimpy and aggressive is gone). The keys step along
#               MUME's order (press_mood(); `#change mood next|prev`) or name one (`#change mood aggressive`, or MUME's
#               own `change mood aggressive`, which Hud.line_sent() sees); in a fight the fight
#               band offers Aggressive and Wimpy (TargetBar).
#   alertness   MUME's word. A click sends `change alertness paranoid` from normal and `change alertness
#               normal` from anything else: only those two are certain until the whole list has been seen in
#               a live session.
#   wimpy       "Flee <30 · 32%": the hit points under which the character flees, and that as a share of the
#               hit points it has NOW (powwow #15), in the warning colour once they are at or under it: it
#               would flee at the next blow. "Never flee" at 0. Hidden while no `stat` or `info` has said it.
#               A click sends `change wimpy <N>` with N the same share of the full hit points as when the
#               wimpy was last set (wimpy_share), so that after the maximum has changed one click brings the
#               wimpy back to where the player had put it; the pill then says "Flee <30→36". With the maximum
#               unchanged it sends the wimpy as it is.
#
# No click changes a pill: the command goes out once, the pill fades and takes no further click until MUME
# answers -- a Char.Vitals carrying the mood or the alertness (CharModes.serial()), a package stating the
# wimpy (CharSheet.wimpy_serial: MMapper.Char.Stat, .Score, or .Wimpy once MMapper sends it) -- or
# AWAIT_SECONDS have passed: meanwhile the pill is pending (HudStyle.pending(): faded, a `partial` line along its foot;
# docs/current/ui-style.md 6.1). Each pill's tooltip names what its word is ("Mood", "Alertness", "Wimpy"; guide 7.2 b).
#
# Before a command goes the action model is asked, as the fight band asks it (TODO 8.13 step 2c; bind_actions(),
# allowed()): a block the rules have checked holds the first press and says why on the line over the band (berserk
# in a fight: "Berserk: no mood change in a fight · press again to send anyway"), and the same press again within
# a second is sent; anything else is sent at once. The question is asked inside choose_mood(), press_mood() and the
# two other presses, so the mood's one click (after the double-click window), its menu and its keys all ask it.
# A refusal MMapper reports for the change just sent (MMapper.Char.Refused, ActionModel.refusal_heard) ends the
# wait at once, with MUME's words on that line, instead of after AWAIT_SECONDS.
#
# The share is kept in the profile by character, with the wimpy it was taken from:
#
#     <profile folder>/profile.json
#     "wimpy_share": {"<Character>": {"share": 0.25, "wimpy": 30}}
#
# A wimpy other than the one kept is a wimpy the player set, and the share is taken afresh from it; the same
# wimpy with another maximum leaves the share alone. Written through the profile store's own save, as the group
# frames' choices are (profile_group_frames.gd): a few seconds after a change, and at once on closing. With no
# profile open it lasts for the run.
#
# StatsBar owns the row and refreshes it; it stands alone, as pills, in tests/badges_smoke.gd.

const AWAIT_SECONDS: float = 5.0
const WAITING_ALPHA: float = 0.45
## What each pill's tooltip names it.
const PILL_NAMES: Dictionary = {"mood": "Mood", "alertness": "Alertness", "wimpy": "Wimpy"}
const SHARE_FIELD: String = "wimpy_share"
## What stands before MUME's word on the mood's and the alertness' pill.
const MOOD_LABEL: String = "Mood: "
const ALERT_LABEL: String = "Alert: "
## The same on the status line, where a value MUME has not said is "—" in a fainter colour.
const MOOD_NAME: String = "Mood "
const ALERT_NAME: String = "Alert "
const UNKNOWN_WORD: String = "—"
## A value MUME has not said: the palette's `mood_unsaid`.
const UNSAID: StringName = &"mood_unsaid"
## The hints of a cell on the status line (KeyHints), short: eight of them stand in one row, and one wider than
## its cell by the screen's right edge would be put beside the cell, over its neighbours (KeyHints.bubble_rect()).
const SWAP_HINT: String = "swap · twice: all"
const CHANGE_HINT: String = "click changes"
## The two alertness settings a click goes between.
const ALERT_NORMAL: String = "normal"
const ALERT_HIGH: String = "paranoid"
## The two moods a fight is switched between: the fight band's quick actions (TargetBar, FEAT.413).
const CAREFUL_MOOD: String = "wimpy"
const BOLD_MOOD: String = "aggressive"

var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
## Sends a command to MUME and says whether it went (the explorer's send_to_mume).
var send: Callable
## What the character can do now (bind_actions()); null for badges that ask nobody.
var model: ActionModel
## The rules' action of each pill.
const ACTIONS: Dictionary[String, StringName] = {"mood": &"change.mood", "alertness": &"change.alertness", "wimpy": &"change.wimpy"}

## The names were written or dropped (set_named()); a cell of the owner's in the row follows them.
signal named_changed(on: bool)

var mood := Button.new()
var alertness := Button.new()
var wimpy := Button.new()
var mood_menu := PopupMenu.new()
## Whether the names stand before MUME's words ("Mood: " on a pill, "Mood " on the status line), and whether
## the wimpy has a pill. The status line has no wimpy, and drops the names where it lacks the room.
var labelled: bool = true
var show_wimpy: bool = true
## Whether the two stand as cells of the status line (line()) rather than as pills.
var in_line: bool = false
## "·" after the mood where the two stand on the status line.
var dot: Label = HudStyle.status_dot()
## What waits for MUME's answer: "mood", "alertness" or "wimpy" -> {"at": seconds, "serial": its serial when sent}.
var pending: Dictionary = {}
## The wimpy as a share of the full hit points when it was last set, and the wimpy that was taken from; -1
## while unknown.
var wimpy_share: float = -1.0
var share_wimpy: float = -1.0
var store: ProfileStore = null
## The profile being played, the very dictionary its owner saves.
var profile: Dictionary = {}
## Which character the share is of.
var _share_for: String = ""
## The mouse button of the last press or release on the mood pill: right goes back.
var _mood_button: int = MOUSE_BUTTON_LEFT
var _looks: Dictionary = {}

func _init() -> void:
	name = "ModeBadges"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 3)
	for pair: Array in [[mood, "Mood"], [alertness, "Alertness"], [wimpy, "Wimpy"]]:
		var pill: Button = pair[0]
		HudStyle.soft_button(pill, "", HudStyle.TINY_SIZE)
		pill.name = pair[1]
		pill.visible = false
		add_child(pill)
	# A click opens every mood (FEAT.413; the user, 2026-11-29: "keep it as is, a list").
	mood.set_meta(&"one_click_menu", true)
	HudStyle.one_or_two_clicks(mood, open_mood_menu, open_mood_menu)
	mood_menu.name = "MoodMenu"
	for index: int in range(CharModes.MOODS.size()):
		mood_menu.add_item(CharModes.MOODS[index].capitalize(), index)
	mood_menu.id_pressed.connect(func(id: int) -> void: choose_mood(CharModes.MOODS[id]))
	add_child(mood_menu)
	alertness.pressed.connect(press_alertness)
	wimpy.pressed.connect(press_wimpy)
	dot.visible = false
	add_child(dot)
	move_child(dot, alertness.get_index())
	visible = false

## The status line's way of showing them: the mood and the alertness as cells of fixed width with a "·"
## between, "Mood normal · Alert normal", there from the start ("Mood —" until MUME says), and no wimpy.
## Each cell is still the click it was.
func line() -> void:
	in_line = true
	show_wimpy = false
	add_theme_constant_override("separation", 0)
	for pill: Button in [mood, alertness]:
		HudStyle.status_cell(pill, pill.text)
	dot.visible = true
	fit()
	_looks.clear()
	refresh()

## Stands a cell of the owner's between the mood and the alertness on the status line, with a "·" of its
## own after it (the spellcasting effort, which StatsBar keeps).
func place_between(cell: Control) -> void:
	add_child(cell)
	move_child(cell, alertness.get_index())
	var after: Label = HudStyle.status_dot()
	add_child(after)
	move_child(after, alertness.get_index())

## HUD v1's settings row (round 3; the user, 2026-10-10: "No need to write 'mood', 'alert', 'cast'. Just write wimpy,
## aggressive. Let it be clickable and selectable." and "Hide alertness unless it is not normal"): bare words, no names
## ever; a click (left or right) on the mood opens every mood to pick from, as the owner's effort cell does; a bold
## mood (brave, aggressive, berserk) is drawn warm on a faint warm ground; the alertness stands first, at the row's
## left, showing "paranoid" in grey while inactive and red while active; each cell keeps its measured width.
## StatsBar.split_modes() puts the row in this way. Set before the row is shown.
var bare: bool = false
## Whether the bare row stands the alertness ("paranoid") at all. The user's first live play-test (2026-10-16):
## "remove the paranoid alertness badge for now"; its cell, menu and click stay for when it comes back.
var show_alertness: bool = false

func use_bare() -> void:
	if bare:
		return
	bare = true
	set_named(false)
	for cell: Button in [mood, alertness]:
		cell.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	alertness.pressed.disconnect(press_alertness)
	alertness.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	alertness.gui_input.connect(func(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		if press != null and press.pressed and not alertness.disabled:
			open_alert_menu())
	alert_menu = PopupMenu.new()
	alert_menu.name = "AlertMenu"
	for index: int in range(ALERT_WORDS.size()):
		alert_menu.add_item(ALERT_WORDS[index].capitalize(), index)
	alert_menu.id_pressed.connect(func(id: int) -> void: choose_alertness(ALERT_WORDS[id]))
	add_child(alert_menu)
	# The alertness first, then its "·", then the mood; the "·" only while the alertness stands.
	move_child(alertness, 0)
	move_child(dot, 1)
	dot.visible = show_alertness
	fit()
	_looks.clear()
	refresh()

## The bare row's hints (KeyHints, shown while Alt is held).
const PICK_MOOD: String = "mood: click to pick"
const PICK_ALERT: String = "alertness: click to pick"
const PICK_EFFORT: String = "spellcasting: click to pick"

## The alertness words the bare row offers: the two the client is sure of (see the head of the file).
const ALERT_WORDS: PackedStringArray = [ALERT_NORMAL, ALERT_HIGH]
var alert_menu: PopupMenu

func open_alert_menu() -> void:
	var said: String = alertness_now()
	for index: int in range(ALERT_WORDS.size()):
		alert_menu.set_item_disabled(index, ALERT_WORDS[index] == said or waiting("alertness"))
	alert_menu.reset_size()
	var where: Vector2 = alertness.get_global_rect().position - Vector2(0.0, alert_menu.get_contents_minimum_size().y + 4.0)
	alert_menu.popup(Rect2i(Vector2i(get_viewport().get_final_transform() * where), Vector2i.ZERO))

## `change alertness <word>`, sent once; nothing for the alertness MUME already has or while one waits.
func choose_alertness(word: String) -> void:
	if word.is_empty() or word == alertness_now() or waiting("alertness") or not allowed("alertness", alertness):
		return
	if dispatch("change alertness " + word):
		expect("alertness")

## Whether a mood is a bold one, drawn warm on the bare row.
static func bold_mood(word: String) -> bool:
	return word in ["brave", "aggressive", "berserk"]

## The faint ground of a highlighted cell on the bare row (a bold mood, a quick spellcasting) in the state's own
## colour, with an edge of it, or none: as designed (HUD v1 round 3), so that it stands out at a glance (the user,
## 2026-11-12, FIX.453).
const HIGHLIGHT_GROUND: float = 0.22
const HIGHLIGHT_EDGE: float = 0.55

static func highlight(cell: Button, colour: Color, on: bool) -> void:
	if not on:
		var empty := StyleBoxEmpty.new()
		empty.content_margin_left = HudStyle.STATUS_PAD
		empty.content_margin_right = HudStyle.STATUS_PAD
		cell.add_theme_stylebox_override("normal", empty)
		cell.add_theme_stylebox_override("disabled", empty)
		return
	var ground := StyleBoxFlat.new()
	ground.bg_color = Color(colour, HIGHLIGHT_GROUND)
	ground.border_color = Color(colour, HIGHLIGHT_EDGE)
	ground.set_border_width_all(1)
	ground.set_corner_radius_all(3)
	ground.content_margin_left = HudStyle.STATUS_PAD
	ground.content_margin_right = HudStyle.STATUS_PAD
	cell.add_theme_stylebox_override("normal", ground)
	cell.add_theme_stylebox_override("disabled", ground)

## Writes the names before the words, or leaves them out; on the status line the cells are measured again.
func set_named(on: bool) -> void:
	if bare:
		on = false
	if on == labelled:
		return
	labelled = on
	fit()
	_looks.clear()
	refresh()
	named_changed.emit(on)

## Stands the owner's cell (place_between()) last, after the alertness, with its "·" before it: HUD v1's settings
## row reads Mood · Alertness · Spellcasting (docs/specs/hud-v1.md §6).
func place_last(cell: Control) -> void:
	if cell.get_parent() != self:
		return
	var at: int = cell.get_index()
	if at + 1 < get_child_count() and get_child(at + 1) is Label:
		move_child(get_child(at + 1), -1)
	move_child(cell, -1)

## On the status line: gives each cell the width of its longest value, measured with its own font.
func fit() -> void:
	if not in_line:
		return
	# The bare row (the play-test, 2026-10-16: "aggressive" boxed in the middle, "normal" pushed right): each cell as
	# wide as its word, so a bold mood's ground hugs it and the row's words end flush at its right.
	if bare:
		for cell: Button in [mood, alertness]:
			cell.custom_minimum_size.x = 0.0
		return
	var moods: PackedStringArray = [worded(MOOD_LABEL, MOOD_NAME, "")]
	for word: String in CharModes.MOODS:
		moods.append(worded(MOOD_LABEL, MOOD_NAME, word))
	HudStyle.status_width(mood, moods)
	var alerts: PackedStringArray = []
	for word: String in ["", ALERT_NORMAL, ALERT_HIGH]:
		alerts.append(worded(ALERT_LABEL, ALERT_NAME, word))
	HudStyle.status_width(alertness, alerts)

## MUME's `word` as its pill ("Mood: Prudent", "" while unknown) or its cell ("Mood prudent", "Mood —")
## writes it, with the name before it where names are written.
func worded(pill_name: String, cell_name: String, word: String) -> String:
	if in_line:
		return (cell_name if labelled else "") + (word if not word.is_empty() else UNKNOWN_WORD)
	return (pill_name if labelled else "") + word.capitalize() if not word.is_empty() else ""

## The lists `#cycle` steps through that this row owns (FEAT.478 slice 2, KeyCycles): `mood` and `alert`, applied
## through `#change` as a click is (MUME's `change mood X`), their strip beside this row.
func own_cycles(cycles: KeyCycles) -> void:
	cycles.own("mood", mood_now, func(word: String) -> String: return "#change mood " + word, row_rect)
	cycles.own("alert", alertness_now, func(word: String) -> String: return "#change alert " + word, row_rect)

## Where the row stands, global; empty while hidden.
func row_rect() -> Rect2:
	return get_global_rect() if is_visible_in_tree() else Rect2()

func bind(character_vitals: CharVitals, character_modes: CharModes, character_sheet: CharSheet, sender: Callable) -> void:
	vitals = character_vitals
	modes = character_modes
	sheet = character_sheet
	send = sender
	refresh()

## The action model: every pill asks it before it sends, and a refusal MMapper reports ends a pill's wait.
func bind_actions(source: ActionModel) -> void:
	if model != null and model.refusal_heard.is_connected(on_refusal):
		model.refusal_heard.disconnect(on_refusal)
	model = source
	if model != null:
		model.refusal_heard.connect(on_refusal)

## Whether a pill's command goes now: the action model's word (ActionModel.press()), which says the reason on the
## line over the band when it holds the press. The pill flashes when it does.
func allowed(key: String, pill: Button) -> bool:
	if model == null or model.press(ACTIONS[key]):
		return true
	ActionNotice.flash(pill)
	return false

## MUME refused a command (MMapper.Char.Refused): where it was a pill's change, its wait is over now. The model
## has put MUME's words on the reason line already.
func on_refusal(event: Dictionary) -> void:
	var action: String = str(event.get("action", ""))
	for key: String in ACTIONS:
		if pending.has(key) and bool(event.get("answered", false)) and action == String(ACTIONS[key]):
			pending.erase(key)
			refresh()

# -- What MUME says ----------------------------------------------------------------------------

## The mood in MUME's word, lowercase: Char.Vitals' (CharVitals, then CharModes), else the last stat's; "" while
## none has said.
func mood_now() -> String:
	var said: String = vitals.mood().to_lower() if vitals != null else ""
	if said.is_empty() and modes != null:
		said = modes.word("mood")
	if said.is_empty() and sheet != null and sheet.value("mood") is String:
		said = str(sheet.value("mood")).to_lower()
	return said

## The alertness in MUME's word, lowercase: Char.Vitals', else the last stat's; "" while none has said.
func alertness_now() -> String:
	var said: String = vitals.alertness().to_lower() if vitals != null else ""
	if said.is_empty() and sheet != null and sheet.value("alert") is String:
		said = str(sheet.value("alert")).to_lower()
	return said

## The mood a click goes to, `step` along MUME's order (1 the next, -1 the one before), or "" at either end and
## while the mood is unknown.
func mood_after(step: int) -> String:
	var at: int = CharModes.MOODS.find(mood_now())
	var to: int = at + step
	return CharModes.MOODS[to] if at >= 0 and to >= 0 and to < CharModes.MOODS.size() else ""

## The alertness a click goes to: paranoid from normal, normal from anything else; "" while unknown.
func alertness_after() -> String:
	var said: String = alertness_now()
	if said.is_empty():
		return ""
	return ALERT_HIGH if said == ALERT_NORMAL else ALERT_NORMAL

## The wimpy a click sets: the kept share of the full hit points, or the wimpy as it is while either is unknown;
## -1 while the wimpy is.
func wimpy_after() -> int:
	if vitals == null or vitals.wimpy() < 0.0:
		return -1
	var most: float = vitals.max_hit_points()
	if wimpy_share < 0.0 or most <= 0.0:
		return roundi(vitals.wimpy())
	return maxi(roundi(wimpy_share * most), 0)

## "Flee <30 · 32%", "Flee <30→36 · 32%" where a click would move it, "Never flee" at 0; "" while unknown.
func wimpy_text() -> String:
	if vitals == null or vitals.wimpy() < 0.0:
		return ""
	var at: int = roundi(vitals.wimpy())
	var to: int = wimpy_after()
	var text: String = "Flee <%d" % at if at > 0 else "Never flee"
	if to != at:
		text += "→%d" % to
	var have: float = vitals.hit_points()
	if at > 0 and have > 0.0:
		text += " · %d%%" % roundi(vitals.wimpy() / have * 100.0)
	return text

## Whether the character is at or under its wimpy now: it flees at the next blow.
func would_flee() -> bool:
	if vitals == null or vitals.wimpy() <= 0.0:
		return false
	var have: float = vitals.hit_points()
	return have >= 0.0 and vitals.wimpy() >= have

## The token of a mood or a spellcasting word on the bare row (the status line), as designed in HUD v1 round 3 and
## kept by the user, 2026-11-12 (FIX.453: "the colours need to stand out and be noticeable, even just in the corner of
## an eye"): normal `mood_normal` green, the cautious words `mood_cool` blue, every bold or hasty word `danger`.
static func mode_token(word: String) -> StringName:
	match word:
		"normal": return &"mood_normal"
		"wimpy", "prudent", "defensive", "thorough": return &"mood_cool"
		"brave", "aggressive", "berserk", "quick", "fast", "paranoid": return &"danger"
	return &"text"

## The token of a mood on a pill (the named, framed modes): the cautious ones `mood_cool`, brave and aggressive
## `warning`, berserk `danger`; "" (not said) `mood_unsaid`.
static func mood_token(word: String) -> StringName:
	match word:
		"": return UNSAID
		"wimpy", "prudent": return &"mood_cool"
		"brave", "aggressive": return &"warning"
		"berserk": return &"danger"
	return &"text"

# -- Sending -----------------------------------------------------------------------------------

## A click on the mood: every mood, the one MUME has greyed.
func open_mood_menu() -> void:
	var said: String = mood_now()
	for index: int in range(CharModes.MOODS.size()):
		mood_menu.set_item_disabled(index, CharModes.MOODS[index] == said or waiting("mood"))
	mood_menu.reset_size()
	var where: Vector2 = mood.get_global_rect().position - Vector2(0.0, mood_menu.get_contents_minimum_size().y + 4.0)
	mood_menu.popup(Rect2i(Vector2i(get_viewport().get_final_transform() * where), Vector2i.ZERO))

## `change mood <word>`, sent once; nothing for the mood MUME already has or while one waits.
func choose_mood(word: String) -> void:
	if word.is_empty() or word == mood_now() or waiting("mood") or not allowed("mood", mood):
		return
	if dispatch("change mood " + word):
		expect("mood")

## A step along MUME's moods, for the keys (FightKeys' mood.next and mood.prev): `change mood <the next>`
## (step 1) or the one before (step -1), sent once.
func press_mood(step: int) -> void:
	var to: String = mood_after(step)
	if to.is_empty() or waiting("mood") or not allowed("mood", mood):
		return
	if dispatch("change mood " + to):
		expect("mood")

func press_alertness() -> void:
	var to: String = alertness_after()
	if to.is_empty() or waiting("alertness") or not allowed("alertness", alertness):
		return
	if dispatch("change alertness " + to):
		expect("alertness")

func press_wimpy() -> void:
	var to: int = wimpy_after()
	if to < 0 or waiting("wimpy") or not allowed("wimpy", wimpy):
		return
	if dispatch("change wimpy %d" % to):
		expect("wimpy")

## `change wimpy N` for a wimpy chosen elsewhere (the hero's wimpy line dragged on the hit-point bar, UnitFrame),
## asked of the action model and waited for like the pill's own click. Says whether it went.
func ask_wimpy(to: int) -> bool:
	if to < 0 or waiting("wimpy") or not allowed("wimpy", wimpy):
		return false
	if dispatch("change wimpy %d" % to):
		expect("wimpy")
		return true
	return false

func dispatch(command: String) -> bool:
	if not send.is_valid():
		return false
	var went: Variant = send.call(command)
	return went == null or bool(went)

func serial(key: String) -> int:
	if key == "wimpy":
		return vitals.wimpy_serial() if vitals != null else 0
	return modes.serial(key) if modes != null else 0

func expect(key: String) -> void:
	pending[key] = {"at": now(), "serial": serial(key)}
	refresh()

func waiting(key: String) -> bool:
	return pending.has(key)

func settle_pending() -> void:
	for key: String in pending.keys():
		var entry: Dictionary = pending[key]
		if serial(key) > int(entry["serial"]) or now() - float(entry["at"]) > AWAIT_SECONDS:
			pending.erase(key)

# -- Showing -----------------------------------------------------------------------------------

func _notification(what: int) -> void:
	# The colours are the palette's (FIX.453): painted again where it changes.
	if what == NOTIFICATION_THEME_CHANGED and is_inside_tree():
		_looks.clear()
		if mood != null and mood.has_meta(&"bold"):
			mood.remove_meta(&"bold")
		refresh()

func refresh() -> void:
	settle_pending()
	note_share()
	var mood_word: String = mood_now()
	if bare and mood_word.is_empty():
		mood_word = BOLD_MOOD
	show_pill(mood, "mood", worded(MOOD_LABEL, MOOD_NAME, mood_word),
		HudStyle.ink(self, mode_token(mood_word) if bare else mood_token(mood_word)))
	var alert_word: String = alertness_now()
	show_pill(alertness, "alertness", (ALERT_HIGH if show_alertness else "") if bare else worded(ALERT_LABEL, ALERT_NAME, alert_word),
		HudStyle.ink(self, (&"danger" if alert_word == ALERT_HIGH else &"text_dim") if bare else
		UNSAID if alert_word.is_empty() else &"text" if alert_word == ALERT_NORMAL else &"title"))
	show_pill(wimpy, "wimpy", wimpy_text() if show_wimpy else "", HudStyle.ink(self, &"warning" if would_flee() else &"text"))
	if bare:
		var bold: bool = bold_mood(mood_word)
		if bool(mood.get_meta(&"bold", false)) != bold:
			mood.set_meta(&"bold", bold)
			highlight(mood, HudStyle.ink(self, mode_token(mood_word)), bold)
	# What a click does is each one's hint (KeyHints), shown while Alt is held. On the status line they are
	# short, and name the cell only where the line does not.
	if bare:
		KeyHints.set_hint(mood, PICK_MOOD)
		KeyHints.set_hint(alertness, PICK_ALERT)
	elif in_line:
		KeyHints.set_hint(mood, PICK_MOOD)
		KeyHints.set_hint(alertness, CHANGE_HINT if labelled else "alert: " + CHANGE_HINT)
	else:
		KeyHints.set_hint(mood, PICK_MOOD)
		KeyHints.set_hint(alertness, "alertness · click to change")
	KeyHints.set_hint(wimpy, "wimpy · click to set")
	var any: bool = mood.visible or alertness.visible or wimpy.visible
	if any != visible:
		visible = any

## A pill with `text` in `colour`, hidden while there is nothing to say, faded and deaf while it waits.
func show_pill(pill: Button, key: String, text: String, colour: Color) -> void:
	var awaiting: bool = waiting(key)
	var signature: String = "%s|%s|%s" % [text, colour, awaiting]
	if str(_looks.get(key, "")) == signature:
		return
	_looks[key] = signature
	pill.text = text
	pill.visible = not text.is_empty()
	for which: String in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		pill.add_theme_color_override(which, colour)
	HudStyle.pending(pill, awaiting)
	pill.disabled = awaiting
	pill.modulate = HudStyle.fade(WAITING_ALPHA if awaiting else 1.0)
	pill.tooltip_text = str(PILL_NAMES.get(key, ""))

# -- The share, kept in the profile ---------------------------------------------------------------

## The profile's kept shares, saved through `with`, after writing down the last profile's.
func open_profile(with: ProfileStore, chosen: Dictionary) -> void:
	flush()
	store = with
	profile = chosen
	_share_for = ""
	wimpy_share = -1.0
	share_wimpy = -1.0
	refresh()

## Takes the share from the wimpy and the full hit points whenever the wimpy is not the one the share was taken
## from; another character's is recalled from the profile first.
func note_share() -> void:
	if vitals == null:
		return
	var who: String = ProfileStore.tidy_name(vitals.character)
	if who != _share_for:
		_share_for = who
		wimpy_share = -1.0
		share_wimpy = -1.0
		var kept: Variant = profile.get(SHARE_FIELD)
		var entry: Variant = (kept as Dictionary).get(who) if kept is Dictionary else null
		if entry is Dictionary:
			wimpy_share = CharVitals.number((entry as Dictionary).get("share"), -1.0)
			share_wimpy = CharVitals.number((entry as Dictionary).get("wimpy"), -1.0)
	var at: float = vitals.wimpy()
	var most: float = vitals.max_hit_points()
	if at < 0.0 or most <= 0.0 or (wimpy_share >= 0.0 and at == share_wimpy):
		return
	wimpy_share = at / most
	share_wimpy = at
	if who.is_empty():
		return
	var all: Dictionary = profile.get(SHARE_FIELD) if profile.get(SHARE_FIELD) is Dictionary else {}
	all[who] = {"share": snappedf(wimpy_share, 0.0001), "wimpy": roundi(at)}
	if store != null:
		store.set_field(profile, SHARE_FIELD, all)
	else:
		ProfileStore.put_field(profile, SHARE_FIELD, all)

## Writes what is not yet written, now (the store's: ProfileStore.flush()).
func flush() -> Error:
	return store.flush() if store != null else OK

func now() -> float:
	return Time.get_ticks_msec() / 1000.0
