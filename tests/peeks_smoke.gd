# tier: fast
extends "res://tests/test_support.gd"

# What a held key shows (Peeks, FEAT.478 slice 2; facts row hud.peek; Fable's plan 1.4). For every peek the HUD
# registers: not shown before its `show_after`, never shorter than its `min_show`, gone at the earlier of the key's
# release and its `max_show`, spoiled by another key where its row says so; the HUD's parts stand where they stood
# before and after (a peek lays nothing out). Then the rules of the shipped `Alt=#peek reveal`: AltGr (Ctrl+Alt, the
# right Alt) shows nothing, and a peek no key holds is refused. Synthetic: a bare Hud, no map, no MMapper.
#
#   ./run.sh --headless --script tests/peeks_smoke.gd

var failed: bool = false
var held := HeldKeys.new()

func _initialize() -> void:
	call_deferred("run")

func key_event(code: Key, down: bool, alt: bool = false, ctrl: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	event.alt_pressed = alt
	event.ctrl_pressed = ctrl
	return event

func let_go(code: Key) -> void:
	for hold: HeldKeys.Hold in held.up(key_event(code, false)):
		hold.finish(false)

## The parts of the HUD's tree, each control's global rect, by path.
func rects(hud: Hud) -> Dictionary:
	var out: Dictionary = {}
	for node: Node in hud.find_children("*", "Control", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and not control is KeyHints:
			out[str(hud.get_path_to(control))] = control.get_global_rect()
	return out

func run() -> void:
	var hud := Hud.new()
	root.add_child(hud)
	await process_frame
	await process_frame
	var peeks: Peeks = hud.peeks
	var reveal: PackedStringArray = peeks.groups.get("reveal", PackedStringArray())
	check(peeks.rows.has("keys") and peeks.rows.has("times") and "keys" in reveal and "times" in reveal,
		"the HUD registers its peeks, the key hints and the lines' times (FEAT.485) among them and in Alt's reveal: %s" % [peeks.rows.keys()])
	var before: Dictionary = rects(hud)
	for peek_name: String in peeks.rows:
		holds_by_its_row(peeks, peeks.rows[peek_name])
	await process_frame
	check(rects(hud) == before, "no peek moves a part of the HUD")
	altgr(peeks)
	check(not peeks.watch("nothing", held.down(key_event(KEY_F12, true), InputBindings.PLAY)).is_empty()
		and not peeks.watch("keys", null).is_empty(), "a peek that is none, or one no key holds, is refused with a reason")
	for hold: HeldKeys.Hold in held.take_all():
		hold.finish(true)
	hud.grip.free()
	hud.queue_free()
	await process_frame
	if not failed:
		print("PASS: every peek shows after its delay, stays its least and goes at the earlier of the release and its most,"
			+ " another key spoils it where its row says, the HUD's parts do not move; AltGr shows nothing")
	end_test(1 if failed else 0)

## One peek's row held to: wrapped so the test sees its show() and hide().
func holds_by_its_row(peeks: Peeks, peek: Peeks.Peek) -> void:
	var shown: Array[bool] = [false]
	var show: Callable = peek.show
	var hide: Callable = peek.hide
	peek.show = func() -> void:
		shown[0] = true
		show.call()
	peek.hide = func() -> void:
		shown[0] = false
		hide.call()
	var after: float = peek.after()
	if after < 0.0:
		print("peek %s is off by its setting: nothing to time" % peek.name)
		peek.show = show
		peek.hide = hide
		return
	var step: float = 0.05
	# Not before show_after.
	var hold: HeldKeys.Hold = held.down(key_event(KEY_ALT, true, true), InputBindings.PLAY)
	peeks.watch(peek.name, hold)
	if after > step:
		peeks.tick(after - step)
		check(not shown[0], "%s: not shown before %.2f s" % [peek.name, after])
	peeks.tick(step * 2.0)
	check(shown[0], "%s: shown once held %.2f s" % [peek.name, after])
	# Let go at once: it stays its min_show, then goes. A peek shown at once showed at the press, `step * 2` ago.
	let_go(KEY_ALT)
	var shown_for: float = step * 2.0 if after == 0.0 else 0.0
	if peek.min_show > step + shown_for:
		peeks.tick(peek.min_show - step - shown_for)
		check(shown[0], "%s: still shown inside its least time %.2f s" % [peek.name, peek.min_show])
	peeks.tick(step * 2.0)
	check(not shown[0], "%s: gone after the release and its least time" % peek.name)
	# Held on: gone at max_show where it has one, else still shown.
	hold = held.down(key_event(KEY_ALT, true, true), InputBindings.PLAY)
	peeks.watch(peek.name, hold)
	peeks.tick(after + step)
	if peek.max_show > 0.0:
		peeks.tick(peek.max_show)
		check(not shown[0], "%s: gone at its most %.2f s though still held" % [peek.name, peek.max_show])
	else:
		peeks.tick(30.0)
		check(shown[0], "%s: shown as long as held" % peek.name)
	let_go(KEY_ALT)
	peeks.tick(peek.min_show + step)
	# Spoiled by another key, before it shows.
	hold = held.down(key_event(KEY_ALT, true, true), InputBindings.PLAY)
	peeks.watch(peek.name, hold)
	held.down(key_event(KEY_W, true, true), InputBindings.PLAY)
	peeks.tick(after + step)
	check(shown[0] != peek.spoiled_by_other_key, "%s: another key %s it" % [peek.name, "spoils" if peek.spoiled_by_other_key else "does not spoil"])
	for each: HeldKeys.Hold in held.take_all():
		each.finish(true)
	peeks.tick(peek.min_show + step)
	check(not shown[0], "%s: gone when the keys are cut off" % peek.name)
	peek.show = show
	peek.hide = hide

## AltGr arrives as Ctrl+Alt, or as the right Alt: neither shows anything.
func altgr(peeks: Peeks) -> void:
	var shown: Array[bool] = [false]
	var row := Peeks.Peek.new()
	row.name = "probe"
	row.show_after = 0.1
	row.show = func() -> void: shown[0] = true
	row.hide = func() -> void: shown[0] = false
	peeks.add(row)
	peeks.watch("probe", held.down(key_event(KEY_ALT, true, true, true), InputBindings.PLAY))
	peeks.tick(1.0)
	check(not shown[0], "Ctrl+Alt (AltGr) shows nothing")
	for each: HeldKeys.Hold in held.take_all():
		each.finish(true)
	var right: InputEventKey = key_event(KEY_ALT, true, true)
	right.location = KEY_LOCATION_RIGHT
	peeks.watch("probe", held.down(right, InputBindings.PLAY))
	peeks.tick(1.0)
	check(not shown[0], "the right Alt (AltGr) shows nothing")
	for each: HeldKeys.Hold in held.take_all():
		each.finish(true)
	var left: InputEventKey = key_event(KEY_ALT, true, true)
	left.location = KEY_LOCATION_LEFT
	peeks.watch("probe", held.down(left, InputBindings.PLAY))
	peeks.tick(1.0)
	check(shown[0], "the left Alt alone shows it")
	for each: HeldKeys.Hold in held.take_all():
		each.finish(true)
	peeks.tick(0.1)
	peeks.rows.erase("probe")
