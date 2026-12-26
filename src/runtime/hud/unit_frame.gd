class_name UnitFrame
extends Control

# The player's frame, in the top left corner: what the vital orbs used to show, in the form a
# player of other games knows as a unit frame (TODO 8.1, phase 1). The user's layout, 2026-09-29:
#
#    ┌────────┐ ██████████████░░░░░░░░ Hurt  94/120    hit points
#    │  head  │ ███████░░░░░░░░░░░░░░░ Hot   30/60     mana
#    └────────┘ ▒▒▒▒▒▒▒▒░░░░░░░░░░░░░░    Slow         moves, hatched: MUME gave only the word
#    Tester 10  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━    experience, a hairline through the level
#
# Hit points turn red at "bad" and "awful", and black at "dying" or at 0 hit points or below.
#
# On the left the head and shoulders of the race's silhouette, the paper doll's
# (assets/ui/silhouettes), with the character's name under it and the level beside the name where
# it fits. On the right the three bars (VitalBar) and experience as a fourth, thin line under
# them. No mood or alertness for now (8.5). The left block's width is a share of the window's
# height (Hud.layout()) and the bars are a few times as wide; the heights follow the type, which
# does not scale, as elsewhere in the HUD.
#
# The hero frame holds the good effects' row (CharacterEffects, hold_effects()) under its bars, beside the portrait,
# and lays it out with the rest (docs/current/ui-style.md 13.3): layout_for() places it and the frame's size includes
# it, so Hud lays the frame out once and reads its height. The troubles stand in their own column at the lower right
# (ADR 0191). The group column starts below all rows of effects.
#
# The avatar's state (AvatarState, FEAT.477: standing, fighting, riding, resting, sleeping, incap, dead) is the first item of
# the status row: on the hero frame it leads the effects' row, which follows it; on a member's full frame it stands
# after the name, where the player's level would (GroupFrames draws it after the name on the other kinds). Its colour
# is the palette's: `danger` and bold for fighting, `warning` for incap, `off` for dead, `text_dim` for the calm ones,
# riding among them (STATE_TOKENS).
#
# The frame's own tooltip is the experience's (CharVitals.describe_xp()), which was the bottom
# strip's; each bar's is its pool's, which was its orb's.

## The left block's width as a share of the window's height, and its bounds in pixels. The user, 2026-10-10, at
## HUD v1's first look: "The avatars are all a bit too small, details are lost ... your own avatar could be bigger":
## the hero's portrait went from 66 × 96 (a 66 px circle in a tall box) to a square about 97 at 880 high, its circle
## the frame's whole height, which stays about the 96 the spec keeps (docs/specs/hud-v1.md §2).
const PORTRAIT_SHARE: float = 0.11
const PORTRAIT_MIN: float = 96.0
const PORTRAIT_MAX: float = 120.0
## The bars are this many left blocks wide.
const BAR_SHARE: float = 2.4
## The ground's padding, and the gap between the left block and the bars.
const PAD: float = 4.0
const GAP: float = 8.0
const HP_HEIGHT: float = 18.0
const BAR_HEIGHT: float = 15.0
const BAR_GAP: float = 3.0
const XP_GAP: float = 3.0
const XP_HEIGHT: float = 3.0
## The bars' stack, experience included; the left block is as tall.
const STACK: float = HP_HEIGHT + 2.0 * (BAR_GAP + BAR_HEIGHT) + XP_GAP + XP_HEIGHT
const NAME_HEIGHT: float = 14.0
## The player's own frame of HUD v1 (`hero`, docs/specs/hud-v1.md §2 and §5; the mockup's top middle): a square
## portrait (HERO_TALL 1: the picture is a circle, so a taller box only left room under it unused) about 97 at 880
## high, the name over the bars, a long hit-point track HERO_HP high with its figures in the
## middle, thin mana and moves tracks, each after a small mark of its pool, the watched effects in a row under them
## inside the portrait's height. The bars are HERO_BARS portraits wide.
const HERO_TALL: float = 1.0
const HERO_BARS: float = 2.3
const HERO_HP: float = 17.0
const HERO_THIN: float = 9.0
const HERO_GAP: float = 5.0
const HERO_NAME: float = 18.0
const HERO_MARK: float = 14.0
const HERO_EFFECTS: float = 22.0
## The pools' segments: a mark every fifth of the pool.
const SEGMENTS: int = 5
const NAME_GAP: float = 2.0

## The avatar's state word's colour by state (AvatarState.STATES), and the room after it.
const STATE_TOKENS: Dictionary[String, StringName] = {
	AvatarState.FIGHTING: &"danger", AvatarState.INCAP: &"warning", AvatarState.DEAD: &"off",
	AvatarState.STANDING: &"text_dim", AvatarState.RIDING: &"text_dim", AvatarState.RESTING: &"text_dim", AvatarState.SLEEPING: &"text_dim"}
const STATE_GAP: float = 6.0

const POSTURES: Dictionary[String, String] = {"Stand": "stand", "Rest": "rest", "Sleep": "sleep"}
const WAKE: Dictionary[String, String] = {"Wake": "wake"}
const DISMOUNT: String = "dismount"
const CHEVRON_ROOM: float = 8.0

const PaperDoll = preload("res://src/runtime/hud/paperdoll.gd")

## The portrait: the profile's chosen picture whole inside a circle (src/runtime/hud/avatar_portrait.gd, the catalogue in
## assets/ui/avatars/index.json), else the head and shoulders of the race's silhouette on HUD v1's portrait ground.
class Portrait extends "res://src/runtime/hud/avatar_portrait.gd":
	func ground_style() -> StyleBox:
		return HudStyle.soft_panel(HudStyle.ink(self, &"portrait"), 6, 0.0, 0.0)

## The hero frame's "flee at once" button (FEAT.512, the user's request of 2026-12-03: "there also needs to be a button and bind to set
## wimpy to 999"): a small wimpy glyph after the hit-point track, running FLEE_AT_ONCE through the client's commands
## (`run`, CommandRunner.setup() binds it), the same Command a key is bound to in the Keys window (shipped unbound).
## `#change wimpy` goes on to ModeBadges.ask_wimpy(), as the line's drag does. MUME's help gives no upper bound for the
## wimpy; 999 is the user's own number, above any character's hit points, so that the first blow makes the character flee.
const FLEE_AT_ONCE: String = "#change wimpy 999"
const FLEE_ICON: String = "wimpy-hp"
const FLEE_SIDE: float = 16.0
const FLEE_GAP: float = 3.0
## Runs a Command as a Binding does: Callable(command: String) (CommandRunner.run); unset, the button is hidden.
var run: Callable:
	set(value):
		run = value
		flee_now.visible = hero and run.is_valid()
		place_posture()
var posture := Button.new()
var posture_menu := PopupMenu.new()
var flee_now := Button.new()
var portrait := Portrait.new()
var hp := VitalBar.new()
var mana := VitalBar.new()
var moves := VitalBar.new()
var xp := XpBar.new()
## What the name under the portrait says: the name, and the level (-1 unknown).
var character: String = ""
var level: int = -1
## The profile's name, shown until MUME names the character.
var profile_name: String = ""
## The wimpy threshold in hit points, or -1 while nothing reports it (see set_wimpy()).
var wimpy: float = -1.0
## Asks MUME for a new wimpy, `change wimpy N` (the HUD binds ModeBadges.ask_wimpy()): the hero's wimpy line on the
## hit-point bar is dragged to change it (the user, 2026-10-15). Unset, the line does not move.
var wimpy_set: Callable
## The full hit points the wimpy line is a share of, -1 while unknown.
var _hp_most: float = -1.0
var portrait_side: float = 0.0
var with_xp: bool = true
## The player's own frame as HUD v1 draws it (Hud sets it): see HERO_TALL.
var hero: bool = false
## Where the watched effects' row stands in a hero frame (effects_rect()).
var _effects_rect := Rect2()
## The good effects' row the hero frame holds and lays out (hold_effects()); null in a group member's frame.
var effects: CharacterEffects
## The avatar's state (AvatarState), "" while unknown: the status row's first item (set_state()).
var state: String = ""

func _init() -> void:
	HudStyle.on_theme(self, queue_redraw)
	name = "UnitFrame"
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Experience not reported yet"
	hp.levels = true
	hp.name = "HitPoints"
	hp.configure_token(&"hp", "Hit points · not reported yet")
	mana.name = "Mana"
	mana.configure_token(&"mana", "Mana · not reported yet")
	moves.name = "Moves"
	moves.configure_token(&"moves", "Moves · not reported yet")
	xp.name = "Experience"
	for child: Control in [portrait, hp, mana, moves, xp]:
		add_child(child)
	hp.drag_text = func(share: float) -> String: return "wimpy %d" % wimpy_for(share)
	hp.marker_dropped.connect(drop_wimpy)
	flee_now.name = "FleeAtOnce"
	HudStyle.bare_button(flee_now, "")
	flee_now.icon = AliasButtons.icon_texture(FLEE_ICON)
	flee_now.expand_icon = true
	flee_now.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flee_now.tooltip_text = "Wimpy 999: flee at the first blow (%s)" % FLEE_AT_ONCE
	flee_now.focus_mode = Control.FOCUS_NONE
	flee_now.visible = false
	flee_now.pressed.connect(flee_at_once)
	add_child(flee_now)
	posture.name = "Posture"
	HudStyle.bare_button(posture, "")
	posture.focus_mode = Control.FOCUS_NONE
	posture.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	posture.visible = false
	posture.pressed.connect(press_posture)
	posture.mouse_entered.connect(queue_redraw)
	posture.mouse_exited.connect(queue_redraw)
	add_child(posture)
	posture_menu.name = "PostureMenu"
	posture_menu.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	posture_menu.id_pressed.connect(choose_posture)
	add_child(posture_menu)
	layout_for(PORTRAIT_MIN)

func posture_choices() -> Dictionary[String, String]:
	return WAKE if state == AvatarState.SLEEPING else POSTURES

func press_posture() -> void:
	if not run.is_valid():
		return
	if state == AvatarState.RIDING:
		run.call(DISMOUNT)
		return
	posture_menu.clear()
	for label: String in posture_choices():
		posture_menu.add_item(label)
		posture_menu.set_item_metadata(posture_menu.item_count - 1, posture_choices()[label])
	if is_inside_tree():
		WindowPlace.menu_at(posture_menu, posture.get_global_rect().position + Vector2(0.0, posture.size.y))

func choose_posture(id: int) -> void:
	var command: Variant = posture_menu.get_item_metadata(posture_menu.get_item_index(id))
	if run.is_valid() and command is String:
		run.call(command)

func has_posture_control() -> bool:
	return hero and run.is_valid() and not state.is_empty() and state != AvatarState.DEAD

func state_room() -> float:
	var chevron: float = CHEVRON_ROOM if has_posture_control() and state != AvatarState.RIDING else 0.0
	return state_lead(self, state) + chevron

func place_posture() -> void:
	posture.visible = has_posture_control()
	if not posture.visible:
		posture_menu.hide()
		return
	posture.tooltip_text = "Click to dismount" if state == AvatarState.RIDING else "Stand, rest or sleep"
	posture.position = _effects_rect.position
	posture.size = Vector2(state_room() - STATE_GAP, CharacterEffects.ICON_SIZE)

## The "flee at once" button: FLEE_AT_ONCE through the client's commands; false where nothing runs them.
func flee_at_once() -> bool:
	if not run.is_valid():
		return false
	run.call(FLEE_AT_ONCE)
	return true

## The left block's width for a window `height` pixels high.
static func portrait_for(height: float) -> float:
	return roundf(clampf(height * PORTRAIT_SHARE, PORTRAIT_MIN, PORTRAIT_MAX))

## The bars' stack, experience included where it is drawn; the left block is as tall.
func stack() -> float:
	return HP_HEIGHT + 2.0 * (BAR_GAP + BAR_HEIGHT) + (XP_GAP + XP_HEIGHT if with_xp else 0.0)

## Places the portrait, the bars and the experience line for a left block `side` pixels wide, and
## takes the size they need. The bars are BAR_SHARE left blocks wide unless `bars` says otherwise.
func layout_for(side: float, bars: float = -1.0) -> void:
	if hero:
		layout_hero(side, bars)
		return
	flee_now.visible = false
	portrait_side = side
	var bar_width: float = roundf(side * BAR_SHARE) if bars < 0.0 else roundf(bars)
	var column: float = PAD + side + GAP
	var tall: float = stack()
	portrait.position = Vector2(PAD, PAD)
	portrait.size = Vector2(side, tall - NAME_GAP - NAME_HEIGHT)
	hp.position = Vector2(column, PAD)
	hp.size = Vector2(bar_width, HP_HEIGHT)
	mana.position = Vector2(column, hp.position.y + HP_HEIGHT + BAR_GAP)
	mana.size = Vector2(bar_width, BAR_HEIGHT)
	moves.position = Vector2(column, mana.position.y + BAR_HEIGHT + BAR_GAP)
	moves.size = Vector2(bar_width, BAR_HEIGHT)
	xp.position = Vector2(column, moves.position.y + BAR_HEIGHT + XP_GAP)
	xp.size = Vector2(bar_width, XP_HEIGHT)
	xp.visible = with_xp
	size = Vector2(column + bar_width + PAD, PAD + tall + PAD)
	portrait.queue_redraw()
	queue_redraw()

## The hero frame (see HERO_TALL): the portrait `side` wide and HERO_TALL as tall, the name over the bars, the
## three tracks each after its mark, the effects' row under them, all inside the portrait's height.
func layout_hero(side: float, bars: float = -1.0) -> void:
	portrait_side = side
	var bar_width: float = roundf(side * HERO_BARS) if bars < 0.0 else roundf(bars)
	var tall: float = roundf(side * HERO_TALL)
	var column: float = PAD + side + GAP + HERO_MARK
	portrait.position = Vector2(PAD, PAD)
	portrait.size = Vector2(side, tall)
	var y: float = PAD + HERO_NAME
	hp.position = Vector2(column, y)
	hp.size = Vector2(bar_width, HERO_HP)
	y += HERO_HP + HERO_GAP
	mana.position = Vector2(column, y)
	mana.size = Vector2(bar_width, HERO_THIN)
	y += HERO_THIN + HERO_GAP
	moves.position = Vector2(column, y)
	moves.size = Vector2(bar_width, HERO_THIN)
	# HUD v1 round 4 (the user, 2026-10-11: "remove the xp bar from avatar bars"): the hero frame has no experience
	# line (Hud sets with_xp false); the effects follow the moves' bar.
	if with_xp:
		y += HERO_THIN + XP_GAP
		xp.position = Vector2(column, y)
		xp.size = Vector2(bar_width, XP_HEIGHT)
		y += XP_HEIGHT + HERO_GAP
	else:
		y += HERO_THIN + HERO_GAP
	xp.visible = with_xp
	_effects_rect = Rect2(column - HERO_MARK, y, bar_width + HERO_MARK, maxf(HERO_EFFECTS, PAD + tall - y))
	var foot: float = maxf(_effects_rect.end.y, place_effects())
	# The "flee at once" button after the hit-point track, centred on it.
	flee_now.position = Vector2(hp.position.x + bar_width + FLEE_GAP, hp.position.y + (HERO_HP - FLEE_SIDE) * 0.5)
	flee_now.size = Vector2(FLEE_SIDE, FLEE_SIDE)
	flee_now.visible = run.is_valid()
	hp.centred = true
	for bar: VitalBar in [hp, mana, moves]:
		bar.segments = SEGMENTS
	mana.show_text = false
	moves.show_text = false
	size = Vector2(column + bar_width + FLEE_GAP + FLEE_SIDE + PAD, maxf(PAD + tall, foot) + PAD)
	portrait.queue_redraw()
	queue_redraw()

## Places the effects' row after the state word, the row's first item; returns the row's foot (0 for no row).
func place_effects() -> float:
	place_posture()
	if effects == null:
		return 0.0
	var lead: float = state_room()
	effects.position = _effects_rect.position + Vector2(lead, 0.0)
	effects.size = Vector2(_effects_rect.size.x - lead, effects.icon_height(_effects_rect.size.x - lead))
	effects.refresh()
	return effects.get_rect().end.y

## The avatar's state now (AvatarState): the first item of the status row.
func set_state(word: String) -> void:
	if word == state:
		return
	state = word
	if hero:
		place_effects()
	queue_redraw()

## The colour token of a state's word.
static func state_token(word: String) -> StringName:
	return STATE_TOKENS.get(word, &"text_dim")

## The font of a state's word: bold for fighting, so that its `danger` red reads at the row's small size.
static func state_font(on: Control, word: String) -> Font:
	var base: Font = on.get_theme_default_font()
	if word != AvatarState.FIGHTING:
		return base
	var bold := FontVariation.new()
	bold.base_font = base
	bold.variation_embolden = 0.6
	return bold

## The room a state's word takes at the row's start, its gap included; 0 for none.
static func state_lead(on: Control, word: String) -> float:
	if word.is_empty():
		return 0.0
	return state_font(on, word).get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x + STATE_GAP

## Draws a state's word with its baseline at `at`, the glance outline under it where `outlined` (over the world).
static func draw_state(on: Control, at: Vector2, word: String, outlined: bool = false) -> void:
	if word.is_empty():
		return
	var font: Font = state_font(on, word)
	if outlined:
		on.draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE, HudStyle.GLANCE_OUTLINE,
			HudStyle.ink(on, &"glance_outline"))
	on.draw_string(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE, HudStyle.ink(on, state_token(word)))

## Takes in the good effects' row as the frame's own child; layout_for() places it from now on.
func hold_effects(row: CharacterEffects) -> void:
	effects = row
	if row.get_parent() != self:
		if row.get_parent() != null:
			row.get_parent().remove_child(row)
		add_child(row)

## Where the watched effects' row stands in a hero frame, in the frame's own coordinates: under the bars, from the
## pools' marks to the bars' end, inside the portrait's height.
func effects_rect() -> Rect2:
	return _effects_rect

## The chosen profile: its race for the portrait, its name until MUME gives one. `identity`, the saved profile, brings
## its portrait choice (avatar_id, the catalogue's); without one, or with one that does not fit, the catalogue's first match for race, sex and class (the user, 2026-10-17); the silhouette only where there is none.
func set_profile(race: String, profile: String, _sex: String = "", _klass: String = "", identity: Dictionary = {}) -> void:
	if identity.is_empty():
		portrait.set_race(race)
	else:
		portrait.set_profile(identity)
	profile_name = profile
	queue_redraw()

func set_identity(who: String, at_level: int) -> void:
	if who != character or at_level != level:
		character = who
		level = at_level
		queue_redraw()

## The wimpy threshold as a mark across the hit-point bar, `points` out of `maximum`; -1 for none.
## MUME's GMCP does not carry wimpy: it comes from MMapper.Char.Stat or .Score, the replies to
## `stat` and `info` (CharVitals.wimpy()), and show_vitals() passes it on. Not seen live yet.
func set_wimpy(points: float, maximum: float) -> void:
	wimpy = points
	_hp_most = maximum
	hp.set_marker(points / maximum if points >= 0.0 and maximum > 0.0 else -1.0)

## Whether the wimpy line can be dragged: MUME has said the wimpy (0 included: the line then starts at the bar's
## left end) and the full hit points, and the HUD bound where a change goes.
func set_wimpy_draggable(said: bool) -> void:
	hp.marker_draggable = said and _hp_most > 0.0 and wimpy_set.is_valid()

## The wimpy, in hit points, at `share` of the full hit points.
func wimpy_for(share: float) -> int:
	return maxi(roundi(share * _hp_most), 0) if _hp_most > 0.0 else 0

## The wimpy line was let go at `share`: `change wimpy N`, unless it is the wimpy MUME said. The line keeps MUME's
## value, the asked one drawn faintly beside it, until MUME's answer moves it (CharVitals: MMapper.Char.Wimpy, .Stat).
func drop_wimpy(share: float) -> void:
	var to: int = wimpy_for(share)
	if wimpy_set.is_valid() and to != roundi(maxf(wimpy, 0.0)):
		var went: Variant = wimpy_set.call(to)
		if went is bool and not bool(went):
			hp.ghost = -1.0
			hp.queue_redraw()
	else:
		hp.ghost = -1.0
		hp.queue_redraw()

## Everything the frame shows, from what MUME has reported so far.
func show_vitals(vitals: CharVitals) -> void:
	for pair: Array in [[hp, "hp"], [mana, "mana"], [moves, "mp"]]:
		var bar: VitalBar = pair[0]
		var pool: String = pair[1]
		var first: bool = not bar.known
		bar.set_state(vitals.fraction(pool), vitals.word(pool), vitals.figures(pool), vitals.estimated(pool), vitals.describe(pool))
		if first:
			bar.settle()
	hp.grade(vitals.word("hp"), CharVitals.number(vitals.vitals.get("hp"), 1.0))
	set_identity(vitals.character, vitals.level())
	# Wimpy 0 fights to the death: no mark.
	var flee_below: float = vitals.wimpy()
	set_wimpy(flee_below if flee_below > 0.0 else -1.0, CharVitals.number(vitals.vitals.get("maxhp"), -1.0))
	set_wimpy_draggable(flee_below >= 0.0)
	xp.set_progress(vitals.xp_progress())
	xp.set_lacking_tp(vitals.lacks_tp())
	tooltip_text = vitals.describe_xp() if with_xp else ""

## The name under the portrait: MUME's, or the profile's until MUME names the character.
func shown_name() -> String:
	return character if not character.is_empty() else profile_name

## The level as written beside the name, "" when unknown.
func level_text() -> String:
	return str(level) if level >= 0 else ""

## Whether the level fits beside the name under the portrait; where it does not, it is left out.
func level_fits() -> bool:
	if level_text().is_empty():
		return false
	var font: Font = get_theme_default_font()
	var needed: float = font.get_string_size(shown_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x \
		+ 4.0 + font.get_string_size(level_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE).x
	return needed <= portrait.size.x

func _draw() -> void:
	if hero:
		draw_hero()
		return
	var who: String = shown_name()
	if who.is_empty() and level < 0:
		return
	var font: Font = get_theme_default_font()
	var width: float = portrait.size.x
	var top: float = portrait.get_rect().end.y + NAME_GAP
	var baseline: float = top + (NAME_HEIGHT + font.get_ascent(HudStyle.SMALL_SIZE) - font.get_descent(HudStyle.SMALL_SIZE)) * 0.5
	if not state.is_empty():
		# A member's full frame: the state after the name, the status row's first item.
		var lead: float = state_lead(self, state)
		var shown: String = fitted(font, who, maxf(width - lead, 0.0))
		var name_width: float = font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x
		var start: float = PAD + maxf((width - name_width - lead) * 0.5, 0.0)
		draw_string(font, Vector2(start, baseline), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE, HudStyle.ink(self, &"text"))
		draw_state(self, Vector2(start + name_width + STATE_GAP, baseline), state)
	elif level_fits():
		var name_width: float = font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x
		var level_width: float = font.get_string_size(level_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE).x
		var start: float = PAD + (width - name_width - 4.0 - level_width) * 0.5
		draw_string(font, Vector2(start, baseline), who, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE, HudStyle.ink(null, &"text"))
		draw_string(font, Vector2(start + name_width + 4.0, baseline), level_text(), HORIZONTAL_ALIGNMENT_LEFT, -1,
			HudStyle.TINY_SIZE, HudStyle.ink(null, &"text_dim"))
	else:
		draw_string(font, Vector2(PAD, baseline), fitted(font, who, width), HORIZONTAL_ALIGNMENT_CENTER, width,
			HudStyle.SMALL_SIZE, HudStyle.ink(null, &"text"))

## The hero frame's own drawing: the name and level over the bars, and each pool's mark before its track (a heart,
## a diamond, a chevron), so that the tracks need no written headings and are told apart by shape as well as colour.
func draw_hero() -> void:
	var font: Font = get_theme_default_font()
	var who: String = shown_name()
	var left: float = hp.position.x
	var baseline: float = PAD + (HERO_NAME + font.get_ascent(HudStyle.BODY_SIZE) - font.get_descent(HudStyle.BODY_SIZE)) * 0.5 - 2.0
	if not who.is_empty():
		var room: float = hp.size.x
		var level_width: float = 0.0
		# The name and level stand over the world with the glance outline, so that they read over a bright daylight
		# scene (the user, 2026-11-12, FIX.453: "Yes, make them stand out").
		var edge: Color = HudStyle.ink(self, &"glance_outline")
		# On the frame's corner ground (HudCorners), which runs on to the screen's edges.
		if not level_text().is_empty():
			level_width = font.get_string_size(level_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x
			draw_string_outline(font, Vector2(left, baseline), level_text(), HORIZONTAL_ALIGNMENT_RIGHT, room, HudStyle.SMALL_SIZE,
				HudStyle.GLANCE_OUTLINE, edge)
			draw_string(font, Vector2(left, baseline), level_text(), HORIZONTAL_ALIGNMENT_RIGHT, room, HudStyle.SMALL_SIZE,
				HudStyle.ink(self, &"text_dim"))
		var shown: String = fitted(font, who, room - level_width - 6.0)
		draw_string_outline(font, Vector2(left, baseline), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.BODY_SIZE,
			HudStyle.GLANCE_OUTLINE, edge)
		draw_string(font, Vector2(left, baseline), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.BODY_SIZE, HudStyle.ink(self, &"title"))
	if not state.is_empty():
		# The status row's first item, centred on the effects' first row of pictures.
		var row_baseline: float = _effects_rect.position.y + (CharacterEffects.ICON_SIZE + font.get_ascent(HudStyle.SMALL_SIZE)
			- font.get_descent(HudStyle.SMALL_SIZE)) * 0.5
		draw_state(self, Vector2(_effects_rect.position.x, row_baseline), state, true)
		if has_posture_control():
			draw_posture_mark(row_baseline)
	var marks: Array = [[hp, &"hp", "heart"], [mana, &"mana", "diamond"], [moves, &"moves", "chevron"]]
	for entry: Array in marks:
		var bar: VitalBar = entry[0]
		var centre := Vector2(bar.position.x - HERO_MARK * 0.5 - 1.0, bar.position.y + bar.size.y * 0.5)
		draw_pool_mark(centre, minf(bar.size.y, 10.0) * 0.5 + 1.0, entry[2], HudStyle.ink(self, entry[1]).lightened(0.25))

func draw_posture_mark(baseline: float) -> void:
	var colour: Color = HudStyle.ink(self, state_token(state))
	var word_width: float = state_lead(self, state) - STATE_GAP
	var start: float = _effects_rect.position.x
	if state != AvatarState.RIDING:
		var centre := Vector2(start + word_width + CHEVRON_ROOM * 0.6, baseline - 4.0)
		draw_colored_polygon(PackedVector2Array([centre + Vector2(-3.0, -1.5), centre + Vector2(3.0, -1.5),
			centre + Vector2(0.0, 2.0)]), colour)
	if posture.is_hovered():
		draw_line(Vector2(start, baseline + 2.0), Vector2(start + word_width, baseline + 2.0), colour, 1.0)

## A small shape for a pool's mark, `radius` about its centre.
func draw_pool_mark(centre: Vector2, radius: float, shape: String, colour: Color) -> void:
	match shape:
		"heart":
			var r: float = radius * 0.55
			draw_circle(centre + Vector2(-r * 0.8, -r * 0.4), r, colour, true, -1.0, true)
			draw_circle(centre + Vector2(r * 0.8, -r * 0.4), r, colour, true, -1.0, true)
			draw_colored_polygon(PackedVector2Array([centre + Vector2(-radius, -r * 0.1), centre + Vector2(radius, -r * 0.1),
				centre + Vector2(0.0, radius)]), colour)
		"diamond":
			draw_colored_polygon(PackedVector2Array([centre + Vector2(0.0, -radius), centre + Vector2(radius * 0.7, 0.0),
				centre + Vector2(0.0, radius), centre + Vector2(-radius * 0.7, 0.0)]), colour)
		_:
			draw_polyline(PackedVector2Array([centre + Vector2(-radius * 0.7, -radius * 0.5), centre + Vector2(0.0, radius * 0.3),
				centre + Vector2(radius * 0.7, -radius * 0.5)]), colour, 2.0, true)

## `text` cut short with an ellipsis where it would not fit in `room` pixels.
static func fitted(font: Font, text: String, room: float) -> String:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x <= room:
		return text
	var cut: String = text
	while cut.length() > 1 and font.get_string_size(cut + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x > room:
		cut = cut.left(cut.length() - 1)
	return cut + "…"
