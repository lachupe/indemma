# tier: fast
extends "res://tests/test_support.gd"

# The clickable badges of the bottom band (TODO 8.5, 8.7), synthetic: the badges (ModeBadges), the mode letters
# (ModeLetters), the fight line (TargetBar) and the group's frames (GroupFrames) alone under the root, their
# state fed by hand as GMCP and MMapper packages, and a send that records what would have gone to MUME. No map,
# no link, no world scene.
#
#   - the mood: always shown, MUME's word and its colour; a left click sends `change mood <the next>` from every
#     mood and nothing at berserk, a right click the one before and nothing at wimpy; never flipped by the click,
#     faded and deaf until a Char.Vitals carries the mood, or five seconds; a second click while it waits is not sent;
#     a real left and right click on the pill does the same;
#   - the alertness: paranoid from normal, normal from paranoid and from any other word;
#   - the wimpy: hidden while unknown; "Flee <N · P%" with P of the hit points now, warm at or under it; a click
#     sends `change wimpy N` with the same share of the full hit points as when it was last set, answered by
#     MMapper.Char.Wimpy, .Stat or .Score; a wimpy set by hand moves the share; the share is kept in the profile;
#   - R: nothing while unknown, `lead` while riding, bare `ride` once the character is down with a mount to take;
#   - the buffer on the fight line: "→ Name word", a pill that sends `rescue <name>` for an ally, words only for
#     the player ("→ you", warm) and for one who is no ally; released by a Combat.Event rescue or the buffer changing;
#   - Assist: the picked ally, else the group's leader, else disabled and never a bare `assist`; released by the
#     player's own Combat.Event assist, a refusal, an opponent, or five seconds; Hit not for a group member;
#   - the group's frames: a click picks the member's figure in the room, a double click assists, neither does
#     anything for a member out of the room, and the right click still opens the menu;
#   - nothing is sent out of the game or when the send refuses, and nothing is left behind.
#
#   ./run.sh --headless --script tests/badges_smoke.gd

const Store = preload("res://src/runtime/profile/profile_store.gd")

var failed: bool = false
var sent: Array[String] = []
## Whether the send takes a command (the explorer's send_to_mume says no while nothing is attached).
var accept: bool = true
var playing: bool = true

var holder: Control
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var badges: ModeBadges
var letters: ModeLetters
var bar: TargetBar
var frames: GroupFrames
var roots: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	if accept:
		sent.append(text)
	return accept

## What was sent since `from`.
func since(from: int) -> Array[String]:
	return sent.slice(from)

## One package to everything that reads it, as the link would hand it out.
func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)
	refresh_all()

func refresh_all() -> void:
	badges.refresh()
	letters.refresh()
	bar.refresh()

## Puts a wait's start `seconds` back, as if that long had passed.
static func age(pending: Dictionary, key: String, seconds: float) -> void:
	(pending[key] as Dictionary)["at"] = float((pending[key] as Dictionary)["at"]) - seconds

## A press and release of `button` in the middle of a control, as the mouse would give it.
func click(control: Control, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await settle(2)
	var point: Vector2 = root.get_final_transform() * control.get_global_rect().get_center()
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.button_index = button
	down.button_mask = MOUSE_BUTTON_MASK_RIGHT if button == MOUSE_BUTTON_RIGHT else MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

static func let_go() -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	return event

static func press(button: MouseButton, double: bool = false) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.double_click = double
	event.position = Vector2(20, 12)
	event.global_position = Vector2(20, 12)
	return event

static func assist_words(bar: TargetBar) -> String:
	var ally: Dictionary = bar.assist_ally()
	return "Assist %s" % ally["title"] if not ally.is_empty() else "Assist"

static func assist_off(bar: TargetBar) -> bool:
	return bar.assist_ally().is_empty() or bar.waiting("assist")

static func faded(control: Control) -> bool:
	return control.modulate.a < 0.6

func throwaway(label: String) -> String:
	var path: String = "user://badges-smoke-%s-%d" % [label, OS.get_process_id()]
	remove_tree(path)
	roots.append(path)
	return path

static func remove_tree(path: String) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.include_hidden = true
	for sub: String in directory.get_directories():
		remove_tree(path.path_join(sub))
	for file: String in directory.get_files():
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)

func build() -> void:
	holder = Control.new()
	holder.name = "BadgesSmoke"
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(holder)
	vitals = CharVitals.new()
	modes = CharModes.new()
	sheet = CharSheet.new()
	vitals.sheet = sheet
	chars = RoomChars.new()
	group = GroupState.new()
	feed = CombatFeed.new()
	director = CombatDirector.new()
	for node: Node in [vitals, modes, sheet, chars, group, feed, director]:
		holder.add_child(node)
	# The fight without a crowd or a figure of the player's own: what the bars read needs neither.
	director.feed = feed
	director.vitals = vitals
	director.chars = chars
	var in_game: Callable = func() -> bool: return playing
	badges = ModeBadges.new()
	badges.position = Vector2(20, 20)
	holder.add_child(badges)
	badges.bind(vitals, modes, sheet, record)
	letters = ModeLetters.new()
	letters.position = Vector2(20, 60)
	holder.add_child(letters)
	letters.bind(modes, record, SessionGate.playing_when(in_game))
	bar = TargetBar.new()
	bar.position = Vector2(20, 110)
	holder.add_child(bar)
	bar.bind(director.targets, record, SessionGate.playing_when(in_game), group)
	frames = GroupFrames.new()
	holder.add_child(frames)
	frames.watch(group)
	frames.bind_fight(director.targets)
	frames.assist_requested.connect(bar.request_assist)
	frames.place(Vector2(20, 160), 246.0, 700.0, 160.0)

func run() -> void:
	root.size = Vector2i(1280, 800)
	var orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	build()
	await settle(3)
	await the_mood()
	the_alertness()
	the_wimpy()
	the_share_kept()
	await riding()
	the_buffer()
	the_assist()
	the_frames()
	refusals()

	holder.queue_free()
	await settle(3)
	for path: String in roots:
		remove_tree(path)
	var left: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	check(left <= orphans, "nothing left behind: %d nodes without a parent, %d before" % [left, orphans])
	if failed:
		end_test(1)
		return
	print("PASS: the badges: mood, alertness, wimpy, R, the buffer and its rescue, Assist, the group's frames")
	end_test(0)

# -- The mood ------------------------------------------------------------------------------------

func the_mood() -> void:
	check(not badges.visible and not badges.mood.visible and not badges.alertness.visible and not badges.wimpy.visible,
		"no pill while MUME has said nothing")
	var mark: int = sent.size()
	badges.press_mood(1)
	badges.press_mood(-1)
	badges.press_alertness()
	badges.press_wimpy()
	check(since(mark).is_empty(), "and a press sends nothing then")
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	say("Char.Vitals", {"hp": 90, "maxhp": 100, "mood": "normal", "alertness": "normal"})
	check(badges.visible and badges.mood.visible and badges.mood.text == "Mood: Normal"
		and badges.mood.get_theme_color("font_color") == HudStyle.ink(null, &"text"), "the mood shows while it is normal too, plain: %s" % badges.mood.text)
	# ADR 0226 (amended by the user 2026-12-03): a plain control's tooltip only names it, never explains.
	check(badges.mood.tooltip_text == "Mood" and badges.alertness.tooltip_text == "Alertness" and badges.wimpy.tooltip_text == "Wimpy",
		"each pill's tooltip names what its word is, and says nothing more: %s / %s / %s"
		% [badges.mood.tooltip_text, badges.alertness.tooltip_text, badges.wimpy.tooltip_text])
	check(badges.mood.focus_mode == Control.FOCUS_NONE and badges.mood.mouse_filter == Control.MOUSE_FILTER_STOP,
		"a pill takes the mouse, never the keyboard")
	var colours: Dictionary = {"wimpy": HudStyle.ink(null, &"mood_cool"), "prudent": HudStyle.ink(null, &"mood_cool"), "normal": HudStyle.ink(null, &"text"),
		"brave": HudStyle.ink(null, &"warning"), "aggressive": HudStyle.ink(null, &"warning"), "berserk": HudStyle.ink(null, &"danger")}
	# Up from every mood, and down from every mood: the exact command, and nothing past either end.
	for index: int in range(CharModes.MOODS.size()):
		var word: String = CharModes.MOODS[index]
		for step: int in [1, -1]:
			say("Char.Vitals", {"mood": word})
			check(not badges.waiting("mood") and badges.mood.text == "Mood: " + word.capitalize()
				and badges.mood.get_theme_color("font_color") == colours[word], "%s in MUME's word and its colour" % word)
			mark = sent.size()
			badges.press_mood(step)
			var to: int = index + step
			var wanted: Array[String] = []
			if to >= 0 and to < CharModes.MOODS.size():
				wanted.append("change mood " + CharModes.MOODS[to])
			check(since(mark) == wanted, "%s, press_mood(%d): %s" % [word, step, since(mark)])
			check(badges.mood.text == "Mood: " + word.capitalize(), "and the step does not flip it")
			check(badges.waiting("mood") == (not wanted.is_empty()) and badges.mood.disabled == (not wanted.is_empty())
				and faded(badges.mood) == (not wanted.is_empty()), "faded and deaf while it waits, as it was where nothing went")
	# The wait: a second click is not sent; another key's frame does not end it; the mood's does.
	say("Char.Vitals", {"mood": "prudent"})
	mark = sent.size()
	badges.press_mood(1)
	badges.press_mood(1)
	badges.press_mood(-1)
	check(since(mark) == ["change mood normal"], "a second step while it waits is not sent: %s" % [since(mark)])
	say("Char.Vitals", {"hp": 88, "alertness": "normal"})
	check(badges.waiting("mood") and faded(badges.mood), "a Char.Vitals without the mood does not end the wait")
	say("Char.Vitals", {"mood": "normal"})
	check(not badges.waiting("mood") and not badges.mood.disabled and not faded(badges.mood) and badges.mood.text == "Mood: Normal",
		"the one carrying the mood does, and shows it")
	badges.press_mood(1)
	check(badges.waiting("mood"), "and it can be stepped again")
	age(badges.pending, "mood", ModeBadges.AWAIT_SECONDS - 1.0)
	badges.refresh()
	check(badges.waiting("mood"), "still waiting after four seconds")
	age(badges.pending, "mood", 2.0)
	badges.refresh()
	check(not badges.waiting("mood") and not faded(badges.mood) and badges.mood.text == "Mood: Normal",
		"with no answer in five seconds it shows what MUME last said again")
	# The mouse itself (FEAT.409, 2026-11-29: "one click on the mood opens the list of moods", the old swap gone): a click,
	# a right click or two clicks open the menu of every mood and send nothing; a choice in it sends that mood.
	mark = sent.size()
	await click(badges.mood)
	await create_timer(HudStyle.DOUBLE_CLICK_SECONDS + 0.15).timeout
	var clicked_open: bool = badges.mood_menu.visible
	badges.mood_menu.hide()
	check(clicked_open and since(mark).is_empty(), "a real click on the pill opens the menu of the moods and sends nothing: %s" % [since(mark)])
	say("Char.Vitals", {"mood": "brave"})
	mark = sent.size()
	badges.mood.gui_input.emit(press(MOUSE_BUTTON_RIGHT))
	var opened: bool = badges.mood_menu.visible
	badges.mood_menu.hide()
	check(opened and since(mark).is_empty(), "a right click opens the menu of the moods and sends nothing: %s" % [since(mark)])
	badges.mood.gui_input.emit(press(MOUSE_BUTTON_LEFT, true))
	opened = badges.mood_menu.visible
	var greyed: bool = badges.mood_menu.is_item_disabled(CharModes.MOODS.find("brave"))
	badges.mood_menu.hide()
	await create_timer(HudStyle.DOUBLE_CLICK_SECONDS + 0.15).timeout
	check(opened and greyed and since(mark).is_empty(), "so does a double click, with MUME's own mood greyed: %s" % [since(mark)])
	badges.mood_menu.id_pressed.emit(CharModes.MOODS.find("normal"))
	check(since(mark) == ["change mood normal"] and badges.waiting("mood"), "a choice in the menu sends that mood and waits: %s" % [since(mark)])
	say("Char.Vitals", {"mood": "normal"})
	# The stat's mood, while Char.Vitals has none.
	vitals.vitals.erase("mood")
	modes.values.erase("mood")
	say("MMapper.Char.Stat", {"ob": 60, "db": 42, "pb": 55, "mood": "wimpy", "alert": "careful"})
	check(badges.mood.text == "Mood: Wimpy", "the mood from the last stat while Char.Vitals has none: %s" % badges.mood.text)
	say("Char.Vitals", {"mood": "normal"})

# -- The alertness -------------------------------------------------------------------------------

func the_alertness() -> void:
	check(modes.serial("alertness") > 0, "CharModes counts the alertness' frames")
	say("Char.Vitals", {"alertness": "normal"})
	check(badges.alertness.visible and badges.alertness.text == "Alert: Normal", "the alertness in MUME's word: %s" % badges.alertness.text)
	var mark: int = sent.size()
	badges.press_alertness()
	check(since(mark) == ["change alertness paranoid"] and badges.alertness.text == "Alert: Normal" and badges.waiting("alertness")
		and badges.alertness.disabled and faded(badges.alertness), "normal goes to paranoid, without flipping: %s" % [since(mark)])
	badges.press_alertness()
	check(since(mark).size() == 1, "a second click while it waits is not sent")
	say("Char.Vitals", {"mood": "normal"})
	check(badges.waiting("alertness"), "the mood's frame does not answer for the alertness")
	say("Char.Vitals", {"alertness": "paranoid"})
	check(not badges.waiting("alertness") and badges.alertness.text == "Alert: Paranoid" and not faded(badges.alertness),
		"MUME's answer shows it")
	mark = sent.size()
	badges.press_alertness()
	check(since(mark) == ["change alertness normal"], "paranoid goes to normal: %s" % [since(mark)])
	say("Char.Vitals", {"alertness": "careful"})
	mark = sent.size()
	badges.press_alertness()
	check(since(mark) == ["change alertness normal"] and badges.alertness.text == "Alert: Careful",
		"a word that is neither goes to normal: %s" % [since(mark)])
	age(badges.pending, "alertness", ModeBadges.AWAIT_SECONDS + 1.0)
	badges.refresh()
	check(not badges.waiting("alertness"), "five seconds end the wait")
	vitals.vitals.erase("alertness")
	badges.refresh()
	check(badges.alertness.text == "Alert: Careful", "the last stat's alertness while Char.Vitals has none: %s" % badges.alertness.text)
	say("Char.Vitals", {"alertness": "normal"})

# -- The wimpy -----------------------------------------------------------------------------------

func the_wimpy() -> void:
	check(not badges.wimpy.visible, "no wimpy pill while no stat or info has said it")
	var mark: int = sent.size()
	badges.press_wimpy()
	check(since(mark).is_empty(), "and nothing to send")
	say("Char.Vitals", {"hp": 90, "maxhp": 100})
	say("MMapper.Char.Stat", {"ob": 60, "db": 42, "pb": 55, "wimpy": 30})
	check(badges.wimpy.visible and badges.wimpy.text == "Flee <30 · 33%" and badges.wimpy.get_theme_color("font_color") == HudStyle.ink(null, &"text"),
		"the wimpy and its share of the hit points now: %s" % badges.wimpy.text)
	check(is_equal_approx(badges.wimpy_share, 0.3), "the share of the full hit points is taken: %s" % badges.wimpy_share)
	say("Char.Vitals", {"hp": 40})
	check(badges.wimpy.text == "Flee <30 · 75%" and badges.wimpy.get_theme_color("font_color") == HudStyle.ink(null, &"text"),
		"of the hit points NOW, not of the full ones: %s" % badges.wimpy.text)
	say("Char.Vitals", {"hp": 30})
	check(badges.wimpy.text == "Flee <30 · 100%" and badges.wimpy.get_theme_color("font_color") == HudStyle.ink(null, &"warning"),
		"warm once the hit points are at the wimpy: it flees at the next blow")
	say("Char.Vitals", {"hp": 12})
	check(badges.wimpy.text == "Flee <30 · 250%" and badges.wimpy.get_theme_color("font_color") == HudStyle.ink(null, &"warning"), "and under it: %s" % badges.wimpy.text)
	say("Char.Vitals", {"hp": 90})
	mark = sent.size()
	var before: int = vitals.wimpy_serial()
	badges.press_wimpy()
	check(since(mark) == ["change wimpy 30"] and badges.waiting("wimpy") and badges.wimpy.disabled and faded(badges.wimpy)
		and badges.wimpy.text == "Flee <30 · 33%", "with the maximum unchanged a click sends the wimpy as it is, and waits: %s" % [since(mark)])
	badges.press_wimpy()
	check(since(mark).size() == 1, "a second click while it waits is not sent")
	say("Char.Vitals", {"hp": 91})
	check(badges.waiting("wimpy"), "a Char.Vitals does not answer for the wimpy")
	say("MMapper.Char.Wimpy", {"wimpy": 30})
	check(vitals.wimpy_serial() == before + 1 and not badges.waiting("wimpy") and not faded(badges.wimpy),
		"MMapper.Char.Wimpy does, with the same figure too")
	# The maximum grows: the same share is more hit points.
	say("Char.Vitals", {"hp": 120, "maxhp": 120})
	check(badges.wimpy.text == "Flee <30→36 · 25%", "after the maximum changed the pill says where a click puts it: %s" % badges.wimpy.text)
	mark = sent.size()
	badges.press_wimpy()
	check(since(mark) == ["change wimpy 36"], "the same share of the new maximum: %s" % [since(mark)])
	say("MMapper.Char.Wimpy", {"wimpy": 36})
	check(not badges.waiting("wimpy") and badges.wimpy.text == "Flee <36 · 30%" and is_equal_approx(badges.wimpy_share, 0.3),
		"answered, and the share is what it was: %s" % badges.wimpy.text)
	# Set by hand: the share follows.
	say("MMapper.Char.Score", {"wimpy": 60})
	check(badges.wimpy.text == "Flee <60 · 50%" and is_equal_approx(badges.wimpy_share, 0.5), "a wimpy set by hand moves the share: %s" % badges.wimpy_share)
	mark = sent.size()
	badges.press_wimpy()
	check(since(mark) == ["change wimpy 60"], "which a click asserts again: %s" % [since(mark)])
	age(badges.pending, "wimpy", ModeBadges.AWAIT_SECONDS + 1.0)
	badges.refresh()
	check(not badges.waiting("wimpy") and not faded(badges.wimpy), "with no answer (MMapper sends none yet) the wait ends after five seconds")
	badges.press_wimpy()
	say("MMapper.Char.Stat", {"ob": 60, "db": 42, "pb": 55, "wimpy": 60})
	check(not badges.waiting("wimpy"), "the next stat answers too")
	say("MMapper.Char.Stat", {"ob": 60, "db": 42, "pb": 55, "wimpy": 0})
	mark = sent.size()
	badges.press_wimpy()
	check(badges.wimpy.text == "Never flee" and since(mark) == ["change wimpy 0"], "wimpy 0 is never: %s, %s" % [badges.wimpy.text, since(mark)])
	say("MMapper.Char.Wimpy", {"wimpy": 30})
	check(badges.wimpy.text == "Flee <30 · 25%", "and back: %s" % badges.wimpy.text)

## The share is kept in the profile by character, with the wimpy it was taken from, and comes back.
func the_share_kept() -> void:
	var store := Store.new(throwaway("profiles"), true)
	var profile: Dictionary = store.create({"name": "Tester"})
	check(profile.has("slug"), "a throwaway profile: %s" % store.error)
	badges.open_profile(store, profile)
	check(is_equal_approx(badges.wimpy_share, 0.25) and profile.get(ModeBadges.SHARE_FIELD) is Dictionary
		and (profile[ModeBadges.SHARE_FIELD] as Dictionary).has("Tester"), "the share goes into the profile: %s" % [profile.get(ModeBadges.SHARE_FIELD)])
	check(store.pending() and badges.flush() == OK and not store.pending(), "and is written")
	var again: Dictionary = store.load_profile(str(profile["slug"]))
	var kept: Variant = again.get(ModeBadges.SHARE_FIELD)
	check(kept is Dictionary and is_equal_approx(float(((kept as Dictionary)["Tester"] as Dictionary)["share"]), 0.25)
		and int(((kept as Dictionary)["Tester"] as Dictionary)["wimpy"]) == 30, "read back from the file: %s" % [kept])
	# A later session: the maximum has grown, the wimpy is the one the share was taken from.
	say("Char.Vitals", {"hp": 160, "maxhp": 160})
	badges.open_profile(store, again)
	check(is_equal_approx(badges.wimpy_share, 0.25) and badges.wimpy_after() == 40 and badges.wimpy.text == "Flee <30→40 · 19%",
		"it comes back, and a click would put the wimpy at the same share: %s" % badges.wimpy.text)
	badges.open_profile(null, {})
	check(is_equal_approx(badges.wimpy_share, 30.0 / 160.0), "with no profile the share is taken from what stands")
	say("Char.Vitals", {"hp": 90, "maxhp": 100})

# -- R -------------------------------------------------------------------------------------------

func riding() -> void:
	var ride: Button = letters.buttons["R"]
	await settle(2)
	check(letters.visible, "the letters show in the game")
	var mark: int = sent.size()
	letters.press("R")
	check(since(mark).is_empty() and ride.disabled, "R sends nothing while MUME has not said whether the character rides")
	say("Char.Vitals", {"ride": false})
	# The user, 2026-12-04: "I cannot click on R (ride) right after leading a horse": not riding, R sends `ride`
	# even with no mount known (a horse just led is none MUME has named); MUME answers where there is none.
	await settle(2)
	check(not ride.disabled and letters.command_of("R") == "ride", "not riding, R rides even with no mount known")
	say("Char.Vitals", {"ride": true})
	check(not ride.disabled and ride.get_theme_color("font_color") == ModeLetters.colour(null, "on") and ride.tooltip_text.is_empty()
		and KeyHints.hint_of(ride) == "ride" and letters.command_of("R") == "lead",
		"riding lights R: no tooltip, its hint is the word, a click leads: %s" % KeyHints.hint_of(ride))
	mark = sent.size()
	letters.press("R")
	check(since(mark) == ["lead"] and ride.text == "R" and ride.get_theme_color("font_color") == ModeLetters.colour(null, "on")
		and letters.waiting("ride") and ride.disabled and faded(ride), "riding, a click sends lead and does not flip it: %s" % [since(mark)])
	letters.press("R")
	check(since(mark).size() == 1, "a second click while it waits is not sent")
	say("Char.Vitals", {"ride": false})
	check(not letters.waiting("ride") and not ride.disabled and ride.get_theme_color("font_color") == ModeLetters.colour(null, "off")
		and ride.tooltip_text.is_empty() and letters.command_of("R") == "ride",
		"MUME's answer: down, with the mount to take again by a click: %s" % letters.command_of("R"))
	mark = sent.size()
	await click(ride)
	check(since(mark) == ["ride"] and letters.waiting("ride") and ride.get_theme_color("font_color") == ModeLetters.colour(null, "off"),
		"then a real click sends bare ride, and waits: %s" % [since(mark)])
	age(letters.pending, "ride", ModeLetters.AWAIT_SECONDS + 1.0)
	letters.refresh()
	check(not letters.waiting("ride") and not ride.disabled, "five seconds end the wait")
	say("Char.Vitals", {"ridden": true})
	mark = sent.size()
	letters.press("R")
	check(since(mark).is_empty() and ride.text == "R" and ride.get_theme_color("font_color") == ModeLetters.colour(null, "partial"), "ridden (r) has nothing to click")
	say("Char.Vitals", {"ridden": false})
	# A mount MUME names by its moves counts too; leaving the game forgets both.
	modes.clear()
	letters.refresh()
	check(not letters.rode and letters.command_of("R").is_empty(), "leaving the game forgets the mount")
	say("Char.Vitals", {"ride": false, "mount-moves": "rested"})
	check(letters.command_of("R") == "ride", "a mount whose moves MUME states can be ridden")
	say("Char.Vitals", {"mount-moves": null})
	# The other letters as they were.
	mark = sent.size()
	letters.press("S")
	letters.press("H")
	check(since(mark) == ["sneak"], "S still sends sneak, H nothing: %s" % [since(mark)])
	say("Char.Vitals", {"sneak": null})

# -- The buffer on the fight line ----------------------------------------------------------------

func the_buffer() -> void:
	say("Group.Set", [
		{"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100, "leader": true},
		{"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 90, "maxhp": 100},
		{"id": 3, "name": "Sam", "type": "ally", "mapid": 100, "hp": 60, "maxhp": 90},
		{"id": 4, "name": "Merry", "type": "ally", "mapid": 200, "hp": 60, "maxhp": 90},
		{"id": 5, "name": "a grey wolf", "type": "npc", "mapid": 100, "hp": 60, "maxhp": 90},
	])
	say("Room.Chars.Set", [
		{"id": 21, "name": "*Gandalf*", "type": "ally", "fighting": 8},
		{"id": 22, "name": "*Sam*", "type": "ally"},
		{"id": 23, "name": "a black wolf", "type": "npc"},
		{"id": 24, "name": "a grey wolf", "type": "npc"},
		{"id": 25, "name": "*Grishnakh*", "type": "enemy"},
		{"id": 26, "name": "*Bob*", "type": "neutral"},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": 21},
	])
	check(not bar.buffer.visible, "no buffer while there is no fight")
	say("Char.Vitals", {"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting", "buffer": "Gandalf", "buffer-hits": "wounded"})
	check(bar.visible and bar.buffer.visible and bar.buffer.text == "→ Gandalf wounded" and not bar.buffer.disabled
		and bar.buffer.mouse_filter == Control.MOUSE_FILTER_STOP and bar.buffer.tooltip_text.is_empty(),
		"whom the opponent is on, after its health, a pill to click: %s" % bar.buffer.text)
	check(bar.buffer.get_index() == bar.health.get_index() + 1, "right after the opponent's health bar")
	var mark: int = sent.size()
	bar.press_rescue()
	check(since(mark) == ["rescue gandalf"] and bar.waiting("rescue") and bar.buffer.disabled and faded(bar.buffer)
		and bar.buffer.text == "→ Gandalf wounded", "a click sends rescue and waits: %s" % [since(mark)])
	bar.press_rescue()
	check(since(mark).size() == 1, "a second click while it waits is not sent")
	say("MMapper.Combat.Event", {"kind": "rescue", "actor": "you", "target": "Gandalf", "text": "You rescue Gandalf!"})
	check(not bar.waiting("rescue"), "the player's own rescue event answers")
	bar.press_rescue()
	say("MMapper.Combat.Event", {"kind": "rescue", "phase": "failed", "actor": "you", "target": "Gandalf"})
	check(not bar.waiting("rescue"), "and so does a rescue that failed")
	bar.press_rescue()
	say("MMapper.Combat.Event", {"kind": "rescue", "actor": "Sam", "target": "Gandalf"})
	check(bar.waiting("rescue"), "somebody else's rescue does not")
	say("Char.Vitals", {"buffer": "Tester", "buffer-hits": "fine"})
	check(not bar.waiting("rescue") and bar.buffer.text == "→ you" and bar.buffer.disabled
		and bar.buffer.get_theme_color("font_disabled_color") == HudStyle.ink(bar.buffer, &"danger")
		and bar.buffer.mouse_filter == Control.MOUSE_FILTER_IGNORE and not faded(bar.buffer),
		"the buffer changing ends the wait; on the player it is \"→ you\", in the danger colour, nothing to click: %s" % bar.buffer.text)
	mark = sent.size()
	bar.press_rescue()
	check(since(mark).is_empty(), "nobody rescues themselves")
	say("Char.Vitals", {"buffer": "you"})
	check(bar.buffer.text == "→ you", "MUME's own \"you\" reads the same")
	say("Char.Vitals", {"buffer": "a grey wolf", "buffer-hits": "hurt"})
	mark = sent.size()
	bar.press_rescue()
	check(bar.buffer.text == "→ Grey wolf hurt" and since(mark) == ["rescue 2.wolf"],
		"a group member that is no player is rescued by what Room.Chars counts: %s" % [since(mark)])
	age(bar.pending, "rescue", TargetBar.AWAIT_SECONDS + 1.0)
	bar.refresh()
	check(not bar.waiting("rescue"), "five seconds end the wait")
	say("Char.Vitals", {"buffer": "a black wolf", "buffer-hits": "fine"})
	mark = sent.size()
	bar.press_rescue()
	check(bar.buffer.text == "→ Black wolf fine" and bar.buffer.disabled and since(mark).is_empty()
		and bar.buffer.mouse_filter == Control.MOUSE_FILTER_IGNORE, "one who is no ally is only named: %s" % bar.buffer.text)
	say("Char.Vitals", {"buffer": "Grishnakh", "buffer-hits": "fine"})
	bar.press_rescue()
	check(since(mark).is_empty() and bar.buffer.disabled, "an enemy player is not rescued")
	say("Char.Vitals", {"buffer": "Bob", "buffer-hits": "fine"})
	bar.press_rescue()
	check(since(mark) == ["rescue bob"], "a player who is no enemy can be: %s" % [since(mark)])
	say("Char.Vitals", {"buffer": "Merry", "buffer-hits": "bad"})
	mark = sent.size()
	bar.press_rescue()
	check(since(mark) == ["rescue merry"], "a group member Room.Chars does not list goes by name: %s" % [since(mark)])
	say("Char.Vitals", {"buffer": "", "buffer-hits": ""})
	check(not bar.buffer.visible and not bar.waiting("rescue"), "no buffer, no pill")

# -- Assist --------------------------------------------------------------------------------------

func the_assist() -> void:
	say("Char.Vitals", {"opponent": "", "opponent-hits": "", "position": "standing"})
	director.targets.select(-1)
	bar.refresh()
	# Step 2b: the words Hit sends and Label it stand between the two.
	check(bar.visible and assist_words(bar) == "Assist Gandalf" and not assist_off(bar),
		"with nobody picked it names the group's leader, and the line is up while he fights: %s" % assist_words(bar))
	var mark: int = sent.size()
	bar.press_assist()
	check(since(mark) == ["assist gandalf"] and bar.waiting("assist") and assist_off(bar) and bar.waiting("assist"),
		"a click sends assist for the leader and waits: %s" % [since(mark)])
	bar.press_assist()
	bar.request_assist("sam")
	check(since(mark).size() == 1, "a second click while it waits is not sent")
	say("MMapper.Combat.Event", {"kind": "assist", "actor": "Sam", "target": "Gandalf"})
	check(bar.waiting("assist"), "somebody else joining does not answer")
	say("MMapper.Combat.Event", {"kind": "assist", "actor": "you", "target": "Gandalf"})
	check(not bar.waiting("assist") and not assist_off(bar) and not bar.waiting("assist"), "the player's own assist event does")
	bar.press_assist()
	say("MMapper.Combat.Event", {"kind": "assist", "phase": "refused", "detail": "no-target"})
	check(not bar.waiting("assist"), "a refusal does")
	bar.press_assist()
	say("Char.Vitals", {"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting"})
	check(not bar.waiting("assist"), "getting an opponent does")
	bar.press_assist()
	check(bar.waiting("assist"), "in a fight it waits again")
	say("Char.Vitals", {"opponent-hits": "wounded"})
	check(bar.waiting("assist"), "and the fight going on does not answer")
	age(bar.pending, "assist", TargetBar.AWAIT_SECONDS + 1.0)
	bar.refresh()
	check(not bar.waiting("assist") and not bar.waiting("assist"), "five seconds end the wait")
	say("Char.Vitals", {"opponent": "", "opponent-hits": "", "position": "standing"})

	# The picked ally comes before the leader.
	director.targets.select(22)
	bar.refresh()
	mark = sent.size()
	bar.press_assist()
	check(assist_words(bar) == "Assist Sam" and since(mark) == ["assist sam"], "a picked member is the one: %s" % [since(mark)])
	# Step 2b: Hit is no longer disabled on a member; it reads whose friend, and the press is stopped.
	mark = sent.size()
	bar.press_hit()
	check(bool(bar.hit_about()["friend"]) and since(mark).is_empty(), "and Hit at a member of the group sends nothing: %s" % [since(mark)])
	say("MMapper.Combat.Event", {"kind": "assist", "actor": "you", "target": "Sam"})
	director.targets.select(26)
	bar.refresh()
	mark = sent.size()
	bar.press_assist()
	check(assist_words(bar) == "Assist Bob" and since(mark) == ["assist bob"],
		"a picked player who is no enemy too: %s" % [since(mark)])
	say("MMapper.Combat.Event", {"kind": "assist", "actor": "you", "target": "Bob"})
	director.targets.select(24)
	bar.refresh()
	mark = sent.size()
	bar.press_assist()
	check(assist_words(bar) == "Assist Grey wolf" and since(mark) == ["assist 2.wolf"], "a group member that is no player: %s" % [since(mark)])
	say("MMapper.Combat.Event", {"kind": "assist", "actor": "you", "target": "a grey wolf"})
	for id: int in [25, 23, 8]:
		director.targets.select(id)
		bar.refresh()
		check(assist_words(bar) == "Assist Gandalf", "an enemy, a creature or the opponent picked leaves the leader: %d" % id)
	director.targets.select(-1)

	# The leader elsewhere, the player leading, no group: nobody to name.
	say("Group.Update", {"id": 2, "mapid": 300})
	mark = sent.size()
	bar.press_assist()
	check(assist_words(bar) == "Assist" and assist_off(bar) and since(mark).is_empty(), "a leader in another room is nobody to name")
	say("Group.Update", {"id": 2, "mapid": 100})
	say("Group.Set", [{"id": 3, "name": "Sam", "type": "ally"}, {"id": 1, "name": "Tester", "type": "you"}])
	bar.press_assist()
	bar.request_assist("")
	check(assist_words(bar) == "Assist" and assist_off(bar) and since(mark).is_empty(),
		"nobody known to lead: plain Assist, disabled, never the first of the list and never a bare assist: %s" % [since(mark)])
	say("Group.Set", [{"id": 1, "name": "Tester", "type": "you", "leader": true}, {"id": 3, "name": "Sam", "type": "ally"}])
	bar.press_assist()
	bar.request_assist("")
	check(assist_words(bar) == "Assist" and assist_off(bar) and since(mark).is_empty(),
		"the player leading: plain Assist, disabled, and never a bare assist: %s" % [since(mark)])
	say("Group.Set", [{"id": 1, "name": "Tester", "type": "you"}, {"id": 3, "name": "Sam", "type": "ally", "leader": true}])
	check(assist_words(bar) == "Assist Sam" and not assist_off(bar), "a member carrying `leader` is the leader wherever it stands in the list")
	say("Group.Set", [])
	check(assist_words(bar) == "Assist" and assist_off(bar), "no group, nobody")
	say("Room.Chars.Set", [])
	bar.refresh()
	check(not bar.visible, "and with nothing to say the line takes no room")

# -- The group's frames --------------------------------------------------------------------------

func the_frames() -> void:
	say("Group.Set", [
		{"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100},
		{"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 90, "maxhp": 100},
		{"id": 3, "name": "Sam", "type": "ally", "mapid": 100, "hp": 60, "maxhp": 90},
		{"id": 4, "name": "Merry", "type": "ally", "mapid": 200, "hp": 60, "maxhp": 90},
	])
	say("Room.Chars.Set", [
		{"id": 21, "name": "*Gandalf*", "type": "ally"},
		{"id": 22, "name": "*Sam*", "type": "ally", "fighting": 8},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": 22},
	])
	var sam: Control = frames.item_of(3)
	var merry: Control = frames.item_of(4)
	check(sam != null and merry != null and director.targets.selected == -1, "the members stand in the column, nobody picked")
	var mark: int = sent.size()
	sam.gui_input.emit(press(MOUSE_BUTTON_LEFT))
	sam.gui_input.emit(let_go())
	bar.refresh()
	check(director.targets.selected == 22 and since(mark).is_empty() and assist_words(bar) == "Assist Sam" and bar.visible,
		"a click on a frame picks the member's figure in the room, and the fight line names it: %d" % director.targets.selected)
	sam.gui_input.emit(press(MOUSE_BUTTON_LEFT, true))
	bar.refresh()
	check(since(mark) == ["assist sam"] and bar.waiting("assist") and bar.waiting("assist"),
		"a double click sends assist, and the button waits with it: %s" % [since(mark)])
	sam.gui_input.emit(press(MOUSE_BUTTON_LEFT, true))
	check(since(mark).size() == 1, "another double click while it waits is not sent")
	say("MMapper.Combat.Event", {"kind": "assist", "actor": "you", "target": "Sam"})
	mark = sent.size()
	merry.gui_input.emit(press(MOUSE_BUTTON_LEFT))
	merry.gui_input.emit(let_go())
	merry.gui_input.emit(press(MOUSE_BUTTON_LEFT, true))
	check(director.targets.selected == 22 and since(mark).is_empty(), "a member out of the room: a click and a double click do nothing")
	frames.item_of(2).gui_input.emit(press(MOUSE_BUTTON_LEFT, true))
	check(director.targets.selected == 21 and since(mark) == ["assist gandalf"], "a double click alone picks and assists: %s" % [since(mark)])
	say("MMapper.Combat.Event", {"kind": "assist", "actor": "you", "target": "Gandalf"})
	sam.gui_input.emit(press(MOUSE_BUTTON_RIGHT))
	check(frames.menu.visible and frames.menu_for == 3 and director.targets.selected == 21, "the right click still opens the member's menu")
	frames.menu.hide()
	check(sam.tooltip_text.is_empty(), "no tooltip on a frame")
	director.targets.select(-1)

# -- Out of the game, and a send that refuses ------------------------------------------------------

func refusals() -> void:
	say("Char.Vitals", {"mood": "normal", "alertness": "normal", "ride": true, "hp": 90, "maxhp": 100,
		"opponent": "a big orc", "opponent-hits": "hurt", "buffer": "Sam", "buffer-hits": "hurt"})
	accept = false
	var mark: int = sent.size()
	badges.press_mood(1)
	badges.press_alertness()
	badges.press_wimpy()
	letters.press("R")
	bar.press_assist()
	bar.press_rescue()
	check(since(mark).is_empty() and badges.pending.is_empty() and letters.pending.is_empty() and bar.pending.is_empty(),
		"a send that refuses leaves nothing waiting")
	accept = true
	playing = false
	bar.refresh()
	mark = sent.size()
	bar.press_assist()
	bar.request_assist("sam")
	check(not bar.visible and since(mark).is_empty(), "out of the game the fight line is gone and Assist sends nothing")
	playing = true
	vitals.clear()
	modes.clear()
	sheet.clear()
	refresh_all()
	check(not badges.visible and not badges.mood.visible and not badges.wimpy.visible and not badges.alertness.visible,
		"with everything forgotten the pills are gone")
