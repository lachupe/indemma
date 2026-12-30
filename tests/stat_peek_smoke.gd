# tier: fast
extends "res://tests/test_support.gd"

# The stat peek (FEAT.479; StatPeek, Peeks' row `stat`). Keypad Enter is `#peek stat` and acts while typing (a pad
# key); the press asks `stat` once and turns the lower right into MUME's stat text, each effect line with the effects
# column's icon at its left; a release before 3 s keeps it to 3 s, held longer it goes on the release, never let go it
# goes at its timeout; a fresh answer shows at the press; the figures held are the screen's Stat button; the corner's
# own rows come back where they stood. Fed a recorded MMapper.Char.Stat. Synthetic: a bare Hud, no map, no MMapper.
#
#   ./run.sh --headless --script tests/stat_peek_smoke.gd

## A recorded stat answer, as MMapper reads it (MMapper.Char.Stat: `text` one line per line, `affects` its list).
const STAT: Dictionary = {"affects": ["armour", "shield", "bless"], "alert": "normal", "armour": 0, "db": 24, "gold": 0,
	"mood": "wimpy", "neededTp": 0, "neededXp": 1108995, "ob": 131, "pb": 0, "wimpy": 111, "wounds": [],
	"text": "OB: 131%, DB: 24%, PB: 0%, Armour: 0%. Wimpy: 111. Mood: wimpy.\nNeeded: 1,108,995 xp, 0 tp. Gold: 0. Alert: normal.\nAffected by:\n- armour\n- shield\n- bless"}

## Every warning of HudStyle.tint() while the peek is used.
class TintWarnings extends Logger:
	var said: PackedStringArray = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		for text: String in [rationale, code]:
			if text.begins_with("HudStyle.tint"):
				said.append(text)
				break

var warnings := TintWarnings.new()
var failed: bool = false
var held := HeldKeys.new()
var clock: float = 1000.0

func _initialize() -> void:
	call_deferred("run")

func keypad_enter(down: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = KEY_KP_ENTER
	event.physical_keycode = KEY_KP_ENTER
	event.pressed = down
	return event

func let_go() -> void:
	for hold: HeldKeys.Hold in held.up(keypad_enter(false)):
		hold.finish(false)

## Every control of the corner's rows, shown or not, and where it stands.
func place(corner: StatusCorner, area: Rect2) -> void:
	corner.place_rows(area)
	corner.place_upper(area.position.y)

func corner_rects(corner: StatusCorner) -> Dictionary:
	var out: Dictionary = {}
	for node: Node in corner.rows.find_children("*", "Control", true, false):
		out[str(corner.get_path_to(node))] = (node as Control).get_global_rect()
	return out

func run() -> void:
	OS.add_logger(warnings)
	var hud := Hud.new()
	root.add_child(hud)
	await process_frame
	await process_frame
	hud.peeks.set_process(false)
	var corner: StatusCorner = hud.status_corner
	var stat: StatPeek = corner.stat
	var sheet := CharSheet.new()
	sheet.clock = func() -> float: return clock
	var asked: Array[int] = [0]
	stat.bind(sheet, func() -> void: asked[0] += 1, hud.effects)
	var peek: Peeks.Peek = hud.peeks.rows.get("stat")
	check(peek != null and peek.show_after == 0.0 and peek.min_show == 3.0 and peek.max_show == StatPeek.TIMEOUT_SHOW
		and not peek.spoiled_by_other_key, "Peeks holds the row `stat`: at once, at least 3 s, at most the timeout, not spoiled")

	# The key: Keypad Enter is `#peek stat`, a pad key (it acts while the command line is typed into); Enter is the line's.
	var pad: InputEventKey = keypad_enter(true)
	check(hud.bindings.command_for(InputBindings.PLAY, pad) == "#peek stat" and hud.bindings.on_pad(pad),
		"Keypad Enter is #peek stat, on the pad: %s" % hud.bindings.command_for(InputBindings.PLAY, pad))
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	check(hud.bindings.command_for(InputBindings.PLAY, enter) == "#window line", "the main Enter still goes to the command line")

	place(corner, Rect2(800.0, 300.0, 400.0, 500.0))
	var before: Dictionary = corner_rects(corner)

	# Press: asked once, shown at once (a waiting line), the rows hidden whole.
	hud.peeks.watch("stat", held.down(pad, InputBindings.PLAY))
	check(asked[0] == 1 and stat.showing and stat.visible and not corner.rows.visible, "the press asks stat once and the corner turns")
	check(stat.lines == PackedStringArray([StatPeek.WAITING_WORDS]), "with no answer yet, a waiting line: %s" % [stat.lines])
	# The answer comes.
	clock += 0.2
	sheet.receive(Protocol.MMAPPER_CHAR_STAT, STAT.duplicate(true))
	check(stat.lines.size() == 6 and stat.lines[0].begins_with("OB: 131%") and stat.lines[2] == "Affected by:",
		"MUME's stat text, line for line: %s" % [stat.lines])
	check(stat.effect_lines.size() == 3 and stat.effect_lines.get(3) == "armour" and stat.effect_lines.get(4) == "shield"
		and stat.effect_lines.get(5) == "bless","each effect line is known: %s" % [stat.effect_lines])
	var icons: Dictionary[int, Control] = stat.icon_rows()
	var marked: bool = icons.size() == 3
	for line: int in icons:
		var mark: Node = icons[line].get_node_or_null("Mark")
		marked = marked and mark != null and (mark.get("picture") != null or not str(mark.get("letters")).is_empty())
		marked = marked and icons[line].get_global_rect().position.x <= (stat.get_child(line).get_child(1) as Control).get_global_rect().position.x
	check(marked, "each effect line has the effects' icon at its left")
	check(corner.words_rect() == stat.get_global_rect() and stat.get_global_rect().end.x <= 1200.5
		and stat.get_global_rect().end.y <= 800.5, "the panel stands in the corner's region, its ground with it")

	# Let go at 1 s: it stays to 3 s, then goes; the rows come back where they stood.
	hud.peeks.tick(1.0)
	let_go()
	hud.peeks.tick(1.9)
	check(stat.showing, "let go before 3 s, still shown")
	hud.peeks.tick(0.2)
	check(not stat.showing and corner.rows.visible, "gone at 3 s")
	place(corner, Rect2(800.0, 300.0, 400.0, 500.0))
	check(corner_rects(corner) == before, "the corner's rows stand where they stood")

	# A fresh answer shows at the press; held past 3 s it goes on the release.
	clock += 2.0
	hud.peeks.watch("stat", held.down(pad, InputBindings.PLAY))
	check(asked[0] == 2 and stat.lines.size() == 6, "an answer younger than %.0f s shows at the press, and stat is asked again" % StatPeek.FRESH_SECONDS)
	hud.peeks.tick(4.0)
	check(stat.showing, "held, still shown")
	let_go()
	hud.peeks.tick(0.05)
	check(not stat.showing, "held past 3 s, it goes on the release")

	# Never let go (a typed `#peek stat`): it goes at the timeout.
	check(hud.peeks.watch("stat", null).is_empty() and stat.showing, "a peek with a most may be asked with no key")
	hud.peeks.tick(StatPeek.TIMEOUT_SHOW - 0.1)
	check(stat.showing, "still shown before the timeout")
	hud.peeks.tick(0.2)
	check(not stat.showing, "gone at the timeout (%.0f s)" % StatPeek.TIMEOUT_SHOW)

	# The screen's Stat button: the figures held, let go at once: 3 s.
	var cell: Button = hud.stats.figure_cells.values()[0]
	cell.button_down.emit()
	check(stat.showing and asked[0] == 4, "pressing the figures asks stat and shows it")
	hud.peeks.tick(0.3)
	cell.button_up.emit()
	hud.peeks.tick(2.6)
	check(stat.showing, "the button let go: still shown to 3 s")
	hud.peeks.tick(0.2)
	check(not stat.showing and corner.rows.visible, "and gone after")
	place(corner, Rect2(800.0, 300.0, 400.0, 500.0))
	check(corner_rects(corner) == before, "the corner's rows stand where they stood, again")

	timer_checks(hud, sheet, stat)
	check(asked[0] == 4, "the timer peek never sends a stat request")
	colour_checks(hud, sheet, stat)
	check(warnings.said.is_empty(), "the peek warns of no colour, with and without spells: %s" % [warnings.said.slice(0, 3)])
	OS.remove_logger(warnings)
	for hold: HeldKeys.Hold in held.take_all():
		hold.finish(true)
	# The rows shown again queue the HUD's layout (their visibility changed): let it run before the grip goes.
	await process_frame
	sheet.free()
	hud.grip.free()
	hud.queue_free()
	await process_frame
	if not failed:
		print("PASS: the stat peek asks once, shows MUME's stat with the effects' icons, keeps 3 s, goes on the release or"
			+ " the timeout, and gives the corner its rows back where they stood")
	end_test(1 if failed else 0)

func timer_checks(hud: Hud, sheet: CharSheet, stat: StatPeek) -> void:
	var feed := CombatFeed.new()
	var group := GroupState.new()
	var room := RoomChars.new()
	var timers: SpellTimers = sheet.timers
	timers.clock = SessionClock.frozen_at(100.0)
	timers.watch(feed, group, room)
	sheet.affects.clock = timers.clock.seconds
	hud.effects.bind(sheet.affects, null, Callable(), null)
	sheet.affects.take_package({"affects": [{"name": "shield", "source": "line", "since": 100.0}]})
	group.apply_add({"id": 9, "name": "Khadir", "type": "pc", "sanctuary": true})
	check(timers.sanctuary(9, 270) == "active", "a flag alone cannot date sanctuary")
	feed.receive(Protocol.MMAPPER_COMBAT_EVENT, {"kind": "affect", "phase": "up", "detail": "sanctuary", "actor": "Khadir"})
	feed.receive(Protocol.MMAPPER_COMBAT_EVENT, {"kind": "condition", "detail": "blind", "actor": "an orc"})
	feed.receive(Protocol.MMAPPER_COMBAT_EVENT, {"kind": "affect", "detail": "charm", "phase": "up", "actor": "a wolf"})
	feed.receive(Protocol.MMAPPER_COMBAT_EVENT, {"kind": "stored", "phase": "up", "actor": "you", "detail": "fireball"})
	check(hud.peeks.watch("timers", null).is_empty() and stat.showing, "timers open locally")
	timers.clock.advance(15.0)
	stat.update_timers()
	check("Shield  ~25:45" in stat.extra.text and "Khadir  ~4:15" in stat.extra.text and "orc  ~1:15" in stat.extra.text,
		"personal and other estimates move together: " + stat.extra.text)
	check("fireball  ~89:45" in stat.extra.text and "wolf  0:15 elapsed" in stat.extra.text, "store decays and charm counts up")
	group.apply_update({"id": 9, "sanctuary": false})
	check(timers.sanctuary(9, 270).is_empty(), "group evidence ends the timer")
	timers.clock.advance(76)
	stat.update_timers()
	check("orc" not in stat.extra.text, "blind estimate expires")
	sheet.receive(Protocol.MMAPPER_CHAR_STAT, {"complete": false, "affects": []})
	check(timers.stored.size() == 1, "cut stat cannot discard a stored spell")
	timers.on_store("up", "fireball")
	timers.on_store("up", "shield")
	feed.receive(Protocol.MMAPPER_COMBAT_EVENT, {"kind": "cast", "phase": "started", "effect": "stored", "actor": "you", "detail": "fireball"})
	check(timers.stored.size() == 2 and timers.stored[0].at == 100.0, "recall consumes the newest matching copy")
	timers.on_store("down", "")
	check(timers.stored.size() == 1 and timers.stored[0].name == "shield", "decay takes the oldest")
	sheet.receive(Protocol.MMAPPER_CHAR_STAT, {"affects": ["stored spell armour"]})
	check(timers.stored.size() == 1 and timers.stored[0].at < 0, "late stat restores the spell without inventing a start")
	timers.on_store("up", "shield")
	timers.on_store("up", "")
	var recall := {"kind": "cast", "phase": "started", "effect": "stored", "actor": "you", "detail": "magic missile"}
	timers.on_cast(recall)
	check(timers.stored.size() == 2 and timers.stored.back().name == "shield" and timers.stored.back().at > 0,
		"a named recall without a match consumes one unidentified spell")
	recall.detail = "stored"
	timers.on_cast(recall)
	check(timers.stored.size() == 1 and timers.stored[0].name == "" and timers.stored[0].at < 0,
		"an unidentified recall leaves the surviving count without guessing")
	for i: int in range(12):
		timers.on_store("up", "spell%d" % i)
	stat.update_timers()
	check("spell11" in stat.extra.text and stat.extra.get_parent() is ScrollContainer, "long timer views retain the last spell")
	hud.peeks.tick(StatPeek.TIMEOUT_SHOW + 1)
	check(not stat.showing, "timer view closes at timeout")
	sheet.clear()
	check(timers.others(270).is_empty(), "character reset clears spell history")
	feed.free()
	group.free()
	room.free()

func shown_in(label: Label, palette: HudPalette, token: StringName) -> bool:
	return label.get_theme_color("font_color").is_equal_approx(palette.colour(token))

## The timers beside the effects and the list under them, in every palette.
func colour_checks(hud: Hud, sheet: CharSheet, stat: StatPeek) -> void:
	var clock_of: SessionClock = sheet.timers.clock
	sheet.affects.take_package({"affects": [{"name": "shield", "source": "line", "since": clock_of.seconds()}]})
	sheet.receive(Protocol.MMAPPER_CHAR_STAT, STAT.duplicate(true))
	check(hud.peeks.watch("stat", null).is_empty() and stat.showing and stat.timer_labels.size() == 3, "stat opens with a timer beside each effect")
	var beside: Label = null
	for label: Label in stat.timer_labels:
		if stat.timer_labels[label] == "shield":
			beside = label
	check(beside != null and beside.visible, "the shield has a countdown")
	if beside == null:
		return
	var left: float = float(hud.effects.countdown("shield")["seconds_left"])
	var presets: Array[StringName] = [UiTheme.DEFAULT]
	for which: StringName in UiTheme.names():
		if not UiTheme.colour(which, &"effect_gained").is_equal_approx(UiTheme.colour(UiTheme.DEFAULT, &"effect_gained")):
			presets.append(which)
	check(presets.size() > 1, "some palette draws a gained effect differently")
	var palette := HudPalette.new()
	for running_out: bool in [false, true]:
		if running_out:
			clock_of.advance(left - 20.0)
			stat.update_timers()
		var token: StringName = &"warning" if running_out else &"effect_gained"
		for which: StringName in presets + ([UiTheme.DEFAULT] as Array[StringName]):
			palette.set_preset(which)
			palette.apply(root)
			check(shown_in(beside, palette, token), "%s: the timer beside the effect is %s: %s" % [which, token, beside.get_theme_color("font_color")])
			check(shown_in(stat.extra, palette, &"effect_gained"), "%s: the list under the effects has the gained colour: %s" % [which, stat.extra.get_theme_color("font_color")])
	hud.peeks.tick(StatPeek.TIMEOUT_SHOW + 1)
	sheet.clear()
