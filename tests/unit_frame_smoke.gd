# tier: fast
extends "res://tests/test_support.gd"

# The player's frame (UnitFrame, TODO 8.1), synthetic: a bare Hud in the tree and a CharVitals fed
# MUME's GMCP by hand, no map. That the frame says nothing before MUME reports; that it writes the
# figures in the bar ("44/44") where MUME gave the current figure and the maximum; that a pool MUME
# gave only a word for shows the word alone over a hatched, estimated fill; that the frame is HUD v1's
# hero frame (a tall portrait, the name and level over long bars, the effects' row under them inside the
# portrait's height), with no mood or alertness; that
# experience is a thin fourth line in the bars' stack, under moves, with its honest tooltip; that
# a blow eases rather than jumps; and the layer order: the frame stands in the top-left corner, the room panel
# below it (2026-10-11), below the menu's hot zone, first on the HUD's layer after the opponent marker,
# the menu, the popups and a left panel such as the editor's draw over it, and it is hidden while
# the left panel is open.
#
#   ./run.sh --headless --script tests/unit_frame_smoke.gd

var failed: bool = false
const MIN_APART: float = 20.0

func _initialize() -> void:
	call_deferred("run")

## "dying" as MUME's only word, with no figures, is black too.
func worded_dying_check() -> void:
	var said := CharVitals.new()
	var frame := UnitFrame.new()
	said.receive("Char.Vitals", {"hp-string": "dying"})
	frame.show_vitals(said)
	check(frame.hp.dying and frame.hp.estimated, "the word dying alone turns the bar black")
	frame.free()
	said.free()

func pool_update_check() -> void:
	var own := CharVitals.new()
	var frame := UnitFrame.new()
	var time := SessionClock.frozen_at(100.0)
	own.clock = time.seconds
	own.receive("Char.Name", {"name": "First"})
	own.receive("Room.Info", {"id": 5})
	own.receive("Char.Vitals", {"hp": 70, "maxhp": 70, "mp": 125, "maxmp": 125})
	check(not own.needs_refresh(time.seconds()), "a missing mana pool does not force polling")
	time.advance(9.0)
	own.receive("Char.Vitals", {"mp": 125})
	check(not own.needs_refresh(time.seconds()), "fresh pools suppress polling")
	time.advance(1.0)
	check(own.needs_refresh(time.seconds()), "a fresh moves count cannot refresh old HP")
	own.receive("Char.Vitals", {"hp-string": "wounded", "mp-string": "tired", "mana-string": "cold", "position": "fighting"})
	frame.show_vitals(own)
	check(frame.hp.estimated and frame.hp.word == "Wounded" and frame.hp.figures.is_empty() and frame.hp.target < 0.5, "a combat word supersedes full HP")
	check(frame.moves.estimated and frame.moves.target < 0.5 and frame.moves.figures.is_empty(), "tired replaces a full count")
	check(frame.mana.estimated and "Char.Vitals at " in frame.hp.tooltip_text, "the current source and time are visible")
	var sent: Dictionary[String, int] = own.pool_updates.duplicate()
	own.receive("MMapper.Char.Score", {"reply": "score", "hp": 63, "maxhp": 70})
	own.receive("Room.Info", {"id": 6})
	own.apply_marked_vitals({"hp": 20, "maxhp": 70, "mp": 125, "maxmp": 125, "mana": 50, "maxmana": 50}, sent)
	frame.show_vitals(own)
	check(frame.hp.figures == "63/70" and frame.hp.word == "Fine" and "score at " in frame.hp.tooltip_text, "manual score protects HP from an older marked reply")
	check(frame.moves.estimated and frame.moves.word == "Tired", "a pending count cannot overwrite a walk")
	check(frame.mana.figures == "50/50" and frame.mana.word == "Full" and "marked info at " in frame.mana.tooltip_text, "an untouched pool recovers independently")
	own.receive("Char.Vitals", {"mp": 80})
	frame.show_vitals(own)
	check(frame.moves.figures == "80/125" and frame.moves.word == "Rested", "a new number supersedes the previous word")
	sent = own.pool_updates.duplicate()
	own.receive("Room.Info", {"id": 7})
	own.apply_marked_vitals({"mp": 81, "maxmp": 125}, sent)
	check(own.estimated("mp") and own.needs_refresh(time.seconds()), "a late count cannot clear stale moves")
	own.apply_marked_vitals({"mp": 80, "maxmp": 125}, own.pool_updates.duplicate())
	check(own.figures("mp") == "80/125" and not own.needs_refresh(time.seconds()), "an unchanged fresh count restores precision")
	own.receive("Char.Name", {"name": "Second"})
	frame.show_vitals(own)
	check(not frame.hp.known and not frame.moves.known and not frame.mana.known and own.pool_updates.is_empty(), "new character starts with no counts or revisions")
	own.receive("Char.Vitals", {"hp": 12, "maxhp": 34})
	own.clear()
	check(own.figures("hp").is_empty() and "Char.Vitals" not in own.describe("hp"), "disconnect forgets reports and their source")
	frame.free()
	own.free()

func unseen_hit_check() -> void:
	var own := CharVitals.new()
	var frame := UnitFrame.new()
	var time := SessionClock.frozen_at(100.0)
	own.clock = time.seconds
	own.receive("Char.Vitals", {"hp": 393, "maxhp": 394, "hp-string": "fine", "mana": 50, "maxmana": 100})
	time.advance(5.0)
	own.receive(Protocol.MMAPPER_COMBAT_EVENT, {"kind": "blow", "actor": "A boar", "target": "you", "outcome": "hit"})
	frame.show_vitals(own)
	check(frame.hp.figures.is_empty() and frame.hp.estimated and frame.hp.word == "Fine" and near(frame.hp.target, 0.85),
		"after a hit MUME gave no count for, the word and its middle: %s %s" % [frame.hp.figures, frame.hp.word])
	check("393 / 394 at the last count (" in own.describe("hp"), "the tooltip dates the last count: %s" % own.describe("hp"))
	check(frame.mana.figures == "50/100", "mana keeps its count: %s" % frame.mana.figures)
	own.receive("MMapper.Char.Score", {"hp": 340, "maxhp": 394})
	frame.show_vitals(own)
	check(frame.hp.figures == "340/394" and not frame.hp.estimated, "a score makes it known again: %s" % frame.hp.figures)
	frame.free()
	own.free()

func old_count_check() -> void:
	var own := CharVitals.new()
	var frame := UnitFrame.new()
	own.receive("Room.Info", {"id": 1.0})
	own.receive("Char.Vitals", {"mp": 128.0, "maxmp": 129.0, "mp-string": "steadfast"})
	own.receive("Room.Info", {"id": 1.0})
	frame.show_vitals(own)
	check(frame.moves.figures == "128/129" and not frame.moves.estimated, "a look leaves the count: %s" % frame.moves.figures)
	own.receive("Room.Info", {"id": 2.0})
	frame.show_vitals(own)
	check(frame.moves.figures.is_empty() and frame.moves.estimated and frame.moves.word == "Steadfast" and near(frame.moves.target, 0.85)
		and RegEx.create_from_string("128 / 129 at the last count \\(\\d\\d:\\d\\d\\)").search(own.describe("mp")) != null, "after a walk the old count is not shown as current: %s %s" % [frame.moves.figures, own.describe("mp")])
	own.receive("MMapper.Char.Score", {"mp": 101.0, "maxmp": 129.0})
	frame.show_vitals(own)
	check(frame.moves.figures == "101/129" and not frame.moves.estimated, "the score reply counts again: %s" % frame.moves.figures)
	own.receive("Room.Info", {"id": 3.0})
	own.receive("Char.Vitals", {"mp": 129.0, "mp-string": "unwearied"})
	own.receive("Room.Info", {"id": 4.0})
	frame.show_vitals(own)
	check(frame.moves.figures.is_empty() and frame.moves.estimated and frame.moves.word == "Unwearied", "a walk ages even a full moves bar")
	var time: Array[float] = [1000.0]
	own.clock = func() -> float: return time[0]
	own.receive("Char.Vitals", {"mp": 101.0, "mp-string": "tired"})
	time[0] += CharVitals.MOVES_KEEP_SECONDS - 1.0
	own.expire_stale_moves()
	frame.show_vitals(own)
	check(frame.moves.figures == "101/129", "a count just heard stands where the player stands: %s" % frame.moves.figures)
	var heard: Array = []
	own.vitals_changed.connect(func() -> void: heard.append(true))
	time[0] += 1.0
	own.expire_stale_moves()
	own.expire_stale_moves()
	frame.show_vitals(own)
	check(heard.size() == 1 and frame.moves.figures.is_empty() and frame.moves.estimated and frame.moves.word == "Tired",
		"with no news it is old without a step, and said once: %s %d" % [frame.moves.figures, heard.size()])
	own.receive("MMapper.Char.Score", {"mp": 129.0, "maxmp": 129.0})
	time[0] += CharVitals.MOVES_KEEP_SECONDS * 10.0
	own.expire_stale_moves()
	frame.show_vitals(own)
	check(frame.moves.figures.is_empty() and frame.moves.estimated and frame.moves.word == "Unwearied", "a full score supersedes tired, then ages")
	frame.free()
	own.free()
	var group := GroupState.new()
	group.following.clock = func() -> float: return time[0]
	var bars: Array = [VitalBar.new(), VitalBar.new(), VitalBar.new()]
	var bar: VitalBar = bars[2]
	group.receive("Group.Add", {"id": 2.0, "name": "Sam", "mapid": 1.0, "mp": 133.0, "maxmp": 134.0, "mp-string": "steadfast"})
	group.receive("Group.Update", {"id": 2.0, "mapid": 2.0})
	GroupFrames.show_pools(bars, group.members[2], false)
	check(bar.figures.is_empty() and bar.estimated and bar.word == "Steadfast", "a member who walked: the word, not the old count: %s" % bar.figures)
	var told: Array = []
	group.member_updated.connect(func(_id: int, _member: Dictionary, changed: PackedStringArray) -> void: told.append(changed))
	group.receive("Group.Update", {"id": 2.0, "mp": 133.0})
	GroupFrames.show_pools(bars, group.members[2], false)
	check(told.size() == 1 and bar.figures == "133/134" and not bar.estimated, "the same count sent again is current and the card hears it: %s %s" % [told, bar.figures])
	group.receive("Group.Update", {"id": 2.0, "mapid": 3.0, "mp": 132.0})
	GroupFrames.show_pools(bars, group.members[2], false)
	check(bar.figures == "132/134", "moves sent with the new room are shown: %s" % bar.figures)
	told.clear()
	time[0] += CharVitals.MOVES_KEEP_SECONDS
	group.expire_stale_moves()
	group.expire_stale_moves()
	GroupFrames.show_pools(bars, group.members[2], false)
	check(told.size() == 1 and bar.figures.is_empty() and bar.estimated, "a member's count with no news is old too, and the card hears it once: %s %s" % [told, bar.figures])
	group.receive("Group.Set", [{"id": 2.0, "name": "Sam", "mp": 134.0, "maxmp": 134.0, "mp-string": "unwearied"}])
	time[0] += CharVitals.MOVES_KEEP_SECONDS
	group.expire_stale_moves()
	GroupFrames.show_pools(bars, group.members[2], false)
	check(bar.figures.is_empty() and bar.estimated and bar.word == "Unwearied", "a member's full count also ages")
	for each: VitalBar in bars:
		each.free()
	group.free()

static func lab_of(colour: Color) -> Vector3:
	var linear: Array[float] = []
	for channel: float in [colour.r, colour.g, colour.b]:
		linear.append(channel / 12.92 if channel <= 0.04045 else pow((channel + 0.055) / 1.055, 2.4))
	var x: float = (0.4124 * linear[0] + 0.3576 * linear[1] + 0.1805 * linear[2]) / 0.95047
	var y: float = 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
	var z: float = (0.0193 * linear[0] + 0.1192 * linear[1] + 0.9505 * linear[2]) / 1.08883
	var f: Array[float] = []
	for t: float in [x, y, z]:
		f.append(pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0)
	return Vector3(116.0 * f[1] - 16.0, 500.0 * (f[0] - f[1]), 200.0 * (f[1] - f[2]))

static func distance_of(one: Color, other: Color) -> float:
	return lab_of(one).distance_to(lab_of(other))

func health_scale_check() -> void:
	var steps: Array = [[VitalBar.Tier.GOOD, 0.0], [VitalBar.Tier.HURT, 0.0], [VitalBar.Tier.WOUNDED, 0.0],
		[VitalBar.Tier.DANGER, 0.0], [VitalBar.Tier.DANGER, 1.0]]
	for palette: StringName in UiTheme.names():
		var colours: Array[Color] = []
		for step: Array in steps:
			var level_tier: VitalBar.Tier = step[0]
			colours.append(VitalBar.shade(UiTheme.colour(palette, VitalBar.TIER_INKS[level_tier]), level_tier, float(step[1])))
		for index: int in colours.size():
			var behind: Color = VitalBar.behind_words(colours[index], UiTheme.colour(palette, &"shadow"))
			var contrast: float = contrast_of(UiTheme.colour(palette, &"text"), behind)
			check(contrast >= 4.5, "%s: the figures read on health colour %d: %.1f" % [palette, index, contrast])
		for index: int in range(1, colours.size()):
			var apart: float = distance_of(colours[index - 1], colours[index])
			check(apart >= MIN_APART, "%s: neighbouring health colours %d and %d differ clearly: %.1f" % [palette, index - 1, index, apart])
		check(distance_of(colours[2], colours[4]) >= MIN_APART, "%s: orange stays apart from the dimmest pulse of red" % palette)
		check(distance_of(colours[4], VitalBar.DYING_FILL) >= MIN_APART, "%s: the dimmest red stays apart from the black of dying" % palette)
	var bar := VitalBar.new()
	root.add_child(bar)
	bar.configure_token(&"hp", "")
	bar.set_state(0.5, "Hurt", "", true, "")
	bar.settle()
	check(bar.fill_colour().is_equal_approx(HudStyle.ink(bar, &"hp")), "a bar nobody graded keeps its own ink: the opponent's stays red")
	bar.grade("hurt", 5.0)
	check(bar.fill_colour().is_equal_approx(HudStyle.ink(bar, &"hp")), "a bar without levels keeps the red scale at hurt")
	bar.grade("awful", 5.0)
	check(bar.fill_colour().is_equal_approx(HudStyle.ink(bar, &"danger").darkened(0.2)) and not bar.pulsing(),
		"a bar without levels: the darker danger red at awful, no pulse")
	bar.grade("dying", 5.0)
	check(bar.fill_colour() == VitalBar.DYING_FILL, "a bar without levels: black at dying")
	bar.levels = true
	var seen: Array[Color] = []
	for said: String in ["healthy", "fine", "hurt", "wounded", "bad", "awful", "dying"]:
		bar.grade(said, 5.0)
		seen.append(bar.fill_colour())
	check(seen[0] == seen[1] and seen[4] == seen[5], "words of one level share a colour")
	check(seen[1] != seen[2] and seen[2] != seen[3] and seen[3] != seen[4] and seen[4] != seen[6], "every other step changes the colour")
	bar.grade("awful", 5.0)
	check(bar.danger and bar.pulsing() and not bar.is_processing(), "red pulses by a tween, not by a frame callback")
	bar.hide()
	check(not bar.pulsing(), "the pulse stops while the bar is hidden")
	bar.show()
	check(bar.pulsing(), "and starts again when it shows")
	bar.size = Vector2(200.0, 20.0)
	var plate: Rect2 = bar.plate_rect(bar.get_theme_default_font(), VitalBar.INSET, "110/120", HORIZONTAL_ALIGNMENT_CENTER, 192.0, HudStyle.BODY_SIZE)
	check(plate.has_area() and Rect2(Vector2.ZERO, bar.size).encloses(plate) and absf(plate.get_center().x - 100.0) <= 1.0,
		"the plate behind the figures stands in the middle, inside the bar: %s" % plate)
	plate = bar.plate_rect(bar.get_theme_default_font(), VitalBar.INSET, "48/120", HORIZONTAL_ALIGNMENT_RIGHT, 192.0, HudStyle.SMALL_SIZE)
	check(plate.position.x > 100.0 and plate.end.x >= 196.0 and plate.end.x <= 199.0, "and at the right end for figures set right: %s" % plate)
	bar.grade("hurt", 5.0)
	check(not bar.pulsing() and is_zero_approx(bar.pulse), "the pulse stops when health rises")
	wimpy_mark_check(bar)
	bar.queue_free()
	figures_plate_check()

func figures_plate_check() -> void:
	var frame := UnitFrame.new()
	root.add_child(frame)
	for pool: VitalBar in [frame.hp, frame.mana, frame.moves]:
		check(pool.call("plate_shown") == true, "the figures of %s stand on a plate, not on the fill" % pool.name)
	for palette: StringName in UiTheme.names():
		for token: StringName in [&"good", &"partial", &"warning", &"danger", &"hp", &"mana", &"moves"]:
			var behind: Color = VitalBar.behind_words(UiTheme.colour(palette, token), UiTheme.colour(palette, &"shadow"))
			var contrast: float = contrast_of(UiTheme.colour(palette, &"text"), behind)
			check(contrast >= 10.0, "%s: the figures read on a full %s bar: %.1f" % [palette, token, contrast])
	frame.queue_free()

func wimpy_mark_check(bar: VitalBar) -> void:
	for palette: StringName in UiTheme.names():
		var ink: Color = UiTheme.colour(palette, VitalBar.MARK_TOKEN)
		var apart: float = contrast_of(ink, VitalBar.MARK_CASING)
		check(apart >= 7.0, "%s: the wimpy line stands out from its dark edge whatever the bar's colour: %.1f" % [palette, apart])
		for token: StringName in [&"good", &"partial", &"warning", &"danger", &"title"]:
			var from: float = distance_of(ink, UiTheme.colour(palette, token))
			check(from >= MIN_APART, "%s: the wimpy line has a colour of its own, not %s: %.1f" % [palette, token, from])
	bar.set_marker(0.2)
	var line: Rect2 = bar.mark_rect(0.2)
	check(line.size.x >= 3.0 and VitalBar.MARK_CASE >= 1.0 and absf(line.get_center().x - bar.x_of(0.2)) <= 1.0,
		"the wimpy line is at least three pixels wide with a dark edge, at its share: %s" % line)
	var head: PackedVector2Array = bar.mark_head(0.2)
	check(head[0].y < 0.0 and head[1].x - head[0].x >= 10.0, "its head stands on the bar's upper edge, wider than the line: %s" % head)
	check(bar.beside_mark(bar.x_of(0.2)) and not bar.beside_mark(bar.x_of(0.4)), "a divider beside the line gives way to it, the others stay")
	for share: float in [0.0, 1.0]:
		var end: Rect2 = bar.mark_rect(share).grow_individual(VitalBar.MARK_CASE, 0.0, VitalBar.MARK_CASE, 0.0)
		check(end.position.x >= 0.0 and end.end.x <= bar.size.x, "at %s of the bar the line stays whole inside it: %s" % [share, end])
	bar.set_marker(-1.0)
	check(not bar.beside_mark(bar.x_of(0.2)), "without a wimpy every divider stands")

static func contrast_of(one: Color, other: Color) -> float:
	var a: float = one.srgb_to_linear().get_luminance()
	var b: float = other.srgb_to_linear().get_luminance()
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)

static func near(value: float, wanted: float, tolerance: float = 0.02) -> bool:
	return absf(value - wanted) <= tolerance

func run() -> void:
	root.size = Vector2i(1920, 1080)
	var hud := Hud.new()
	root.add_child(hud)
	var vitals := CharVitals.new()
	root.add_child(vitals)
	await settle()
	hud.layout(Vector2(1920, 1080))
	var frame: UnitFrame = hud.frame

	# Nothing reported.
	frame.show_vitals(vitals)
	for bar: VitalBar in [frame.hp, frame.mana, frame.moves]:
		check(not bar.known and bar.word == "—" and bar.figures.is_empty() and not bar.estimated,
			"%s says nothing until MUME reports" % bar.name)
	check(frame.xp.progress < 0.0 and not frame.with_xp and frame.tooltip_text.is_empty(), "nor does experience, which the hero's frame does not show (round 4): %s" % frame.tooltip_text)
	check(frame.shown_name().is_empty() and frame.level_text().is_empty(), "and there is no name without a profile")
	frame.set_profile("half-elf", "Profiled")
	check(frame.shown_name() == "Profiled" and frame.portrait.texture != null
		and frame.portrait.texture.resource_path.ends_with("/elf.svg"), "the profile gives the portrait and a name until MUME names the character")

	# Figures.
	vitals.receive("Char.Vitals", {"hp": 44, "maxhp": 44, "mana": 30, "maxmana": 60, "mp": 20, "maxmp": 120, "xp": 1500})
	frame.show_vitals(vitals)
	check(frame.hp.known and frame.hp.figures == "44/44" and not frame.hp.estimated and frame.hp.word == "Healthy"
		and near(frame.hp.target, 1.0), "hit points written as figures in the bar: %s %s" % [frame.hp.figures, frame.hp.word])
	await snap("MAPEDIT.1790-full")
	check(near(frame.hp.level, 1.0), "a first report fills the bar at once rather than draining it")
	check(frame.mana.figures == "30/60" and frame.mana.word == "Hot" and near(frame.mana.target, 0.5), "mana: %s %s" % [frame.mana.figures, frame.mana.word])
	check(frame.moves.figures == "20/120" and frame.moves.word == "Slow", "moves are worded by points, as MUME does: %s" % frame.moves.word)
	check("44 / 44" in frame.hp.tooltip_text, "the pool's tooltip is the orb's was: %s" % frame.hp.tooltip_text)

	# The widest figures and word fit the bar, and the type fits its height.
	var font: Font = frame.hp.get_theme_default_font()
	var widest: float = font.get_string_size("Exhausted  9999/9999", HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x
	check(widest + VitalBar.INSET * 2.0 < frame.moves.size.x, "the widest word and figures fit in the bar: %f of %f" % [widest, frame.moves.size.x])
	var ascent: float = font.get_ascent(HudStyle.SMALL_SIZE)
	check(ascent <= UnitFrame.BAR_HEIGHT - 2.0, "the type's ascent fits inside the bar's height: %f in %f" % [ascent, UnitFrame.BAR_HEIGHT])

	# A blow eases the fill down; MUME's "bad" turns it to danger.
	vitals.receive("Char.Vitals", {"hp": 5, "hp-string": "bad"})
	frame.show_vitals(vitals)
	check(frame.hp.word == "Bad" and frame.hp.figures == "5/44" and frame.hp.danger, "a blow: %s %s, danger" % [frame.hp.word, frame.hp.figures])
	check(frame.hp.level > frame.hp.target + 0.5 and frame.hp.is_processing(), "drains gradually")
	await settle(30)
	check(frame.hp.level < 0.9, "and keeps draining: %f" % frame.hp.level)
	await create_timer(1.5).timeout
	check(near(frame.hp.level, frame.hp.target, 0.002) and not frame.hp.is_processing(), "then settles and stops redrawing: %f" % frame.hp.level)
	await snap("MAPEDIT.1790-low")

	# Dying turns the bar black; a death, and the character back in Mandos at "awful", turns it red.
	check(not frame.hp.dying, "not dying at bad")
	vitals.receive("Char.Vitals", {"hp": 0, "hp-string": "dying"})
	frame.show_vitals(vitals)
	check(frame.hp.dying and not frame.hp.danger and frame.hp.fill_colour() == VitalBar.DYING_FILL
		and frame.hp.fill_colour().get_luminance() < 0.2 and frame.hp.figures == "0/44",
		"dying: the bar is black: %s %s" % [frame.hp.word, frame.hp.figures])
	check(VitalBar.DYING_FILL.get_luminance() > VitalBar.DYING_TROUGH.get_luminance() + 0.05
		and HudStyle.ink(null, &"text").get_luminance() > 0.6, "its fill still tells from its trough, and its text is light")
	vitals.receive("Char.Vitals", {"hp": -3})
	frame.show_vitals(vitals)
	check(frame.hp.dying and frame.hp.known and frame.hp.figures == "-3/44" and frame.hp.word == "Dying",
		"below 0 hit points too, a figure rather than nothing reported: %s %s" % [frame.hp.word, frame.hp.figures])
	vitals.receive("Char.Vitals", {"hp": 2, "hp-string": "awful"})
	frame.show_vitals(vitals)
	check(not frame.hp.dying and frame.hp.danger and frame.hp.fill_colour() != VitalBar.DYING_FILL,
		"reborn in Mandos at awful: back to red")
	worded_dying_check()
	unseen_hit_check()
	old_count_check()
	pool_update_check()
	health_scale_check()
	vitals.receive("Char.Vitals", {"hp": 5, "hp-string": "bad"})
	frame.show_vitals(vitals)

	# Words only.
	var worded := CharVitals.new()
	root.add_child(worded)
	var other := UnitFrame.new()
	root.add_child(other)
	worded.receive("Char.Vitals", {"hp-string": "hurt", "mana-string": "warm", "mp-string": "tired"})
	other.show_vitals(worded)
	check(other.hp.known and other.hp.estimated and other.hp.figures.is_empty() and other.hp.word == "Hurt"
		and near(other.hp.target, CharVitals.share_of_word("hp", "hurt", -1.0)), "a word alone: estimated fill, no figures: %f" % other.hp.target)
	check(other.mana.estimated and other.mana.word == "Warm" and other.moves.estimated and other.moves.word == "Tired",
		"for every pool")
	check("not reported" not in other.hp.tooltip_text and "Hurt" in other.hp.tooltip_text, "the tooltip gives the word: %s" % other.hp.tooltip_text)

	# The name under the portrait, the level beside it where it fits; no mood or alertness.
	vitals.receive("Char.StatusVars", {"name": "Tester", "level": 10, "next-level-xp": 500})
	vitals.receive("Char.Vitals", {"mood": "aggressive", "alertness": "paranoid"})
	frame.show_vitals(vitals)
	check(frame.shown_name() == "Tester" and frame.level_text() == "10" and frame.level_fits(),
		"MUME's name under the portrait, the level beside it: %s %s" % [frame.shown_name(), frame.level_text()])
	check(not frame.has_method("set_mood") and frame.get("mood") == null, "no mood or alertness in the frame for now")
	frame.set_identity("Glorfindelionmirdan", 42)
	var cut: String = UnitFrame.fitted(font, "Glorfindelionmirdan", frame.portrait.size.x)
	check(not frame.level_fits() and font.get_string_size(cut, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x <= frame.portrait.size.x,
		"a long name leaves the level out and fits under the portrait: %s" % cut)
	frame.show_vitals(vitals)

	# Experience: still counted (CharVitals), no longer drawn on the hero's frame (round 4; the user: "remove the xp bar
	# from avatar bars"), and no tooltip.
	check(near(frame.xp.progress, 0.0) and "since first seen this session" in vitals.describe_xp() and frame.tooltip_text.is_empty(),
		"experience counts from the first figure seen, and says so: %s" % vitals.describe_xp())
	vitals.receive("Char.Vitals", {"xp": 1750})
	vitals.receive("Char.StatusVars", {"next-level-xp": 250})
	frame.show_vitals(vitals)
	check(near(frame.xp.progress, 0.5) and "250 xp to the next level" in vitals.describe_xp(), "half way: %s" % vitals.describe_xp())
	var xp_rect: Rect2 = frame.moves.get_rect()
	check(not frame.xp.visible, "no experience line on the hero's frame")
	# HUD v1's hero frame: the name over the bars, the bars and the effects' row inside the tall portrait's height.
	check(frame.hero and near(frame.portrait.position.x, UnitFrame.PAD, 0.01) and frame.portrait.get_rect().end.x < frame.hp.position.x
		and near(frame.portrait.size.y, roundf(frame.portrait.size.x * UnitFrame.HERO_TALL), 0.5)
		and frame.hp.position.y >= frame.portrait.position.y + UnitFrame.HERO_NAME - 0.5 and xp_rect.end.y <= frame.portrait.get_rect().end.y
		and frame.effects_rect().position.y >= xp_rect.end.y and frame.effects_rect().end.y <= frame.size.y,
		"the tall portrait on the left, the name over the bars, the bars and the effects' row under them inside its height: %s, effects %s" % [frame.portrait.get_rect(), frame.effects_rect()])
	check(frame.xp.mouse_filter == Control.MOUSE_FILTER_IGNORE and frame.mouse_filter == Control.MOUSE_FILTER_STOP,
		"the line takes no pointer, the frame does")

	# The wimpy notch, a stub.
	frame.set_wimpy(11.0, 44.0)
	var letters: Font = frame.get_theme_default_font()
	var name_foot: float = UnitFrame.hero_baseline(letters) + letters.get_descent(HudStyle.BODY_SIZE)
	var head_top: float = frame.hp.position.y + frame.hp.mark_head(0.25, VitalBar.MARK_HEAD_CASE)[0].y
	check(head_top >= name_foot, "the wimpy line's head stays under the name's letters: %.1f, the letters end at %.1f" % [head_top, name_foot])
	check(near(frame.hp.marker, 0.25), "the wimpy notch at its share: %f" % frame.hp.marker)
	frame.set_wimpy(-1.0, 44.0)
	check(frame.hp.marker < 0.0, "and gone when nothing reports it")

	# Layout at 1080p and 720p. Laid out again: a layout the engine deferred (the room's lines wrapping round the frame,
	# round 4) ran at the window's logical size.
	hud.layout(Vector2(1920, 1080))
	var full: float = UnitFrame.portrait_for(1080.0)
	var side: float = Hud.hero_portrait(1080.0)
	check(frame.position == Vector2(hud.frame_left(), Hud.EDGE_PAD) and near(frame.portrait.size.x, side, 0.5)
		and near(full, 1080.0 * UnitFrame.PORTRAIT_SHARE, 0.5) and near(frame.portrait.size.y, roundf(side * UnitFrame.HERO_TALL), 0.5),
		"in the top-left corner, the portrait %d%% of the height wide and HERO_TALL as tall: %s %s" % [int(UnitFrame.PORTRAIT_SHARE * 100.0), frame.position, frame.portrait.size])
	# Since b8b3b0b05 (2026-10-11, the user: the avatar in the top-left corner, the room's information below it) the
	# room panel starts under the frame and nothing covers its text; round 4 had the frame over the panel (FIX.147).
	check(frame.get_rect().end.x < hud.map_corner.position.x
		and frame.get_rect().end.y < hud.dock_bottom() - hud.dock_height(hud.screen),
		"clear of the minimap and the log's place: %s" % frame.get_rect())
	check(hud.info.visible and frame.get_rect().end.y <= hud.info.position.y and not hud.info.cover.has_area(),
		"the room panel below the frame, its text uncovered: %s %s" % [frame.get_rect(), hud.info.get_rect()])
	check(near(frame.hp.size.x, roundf(full * UnitFrame.HERO_BARS), 0.5) and near(frame.mana.size.x, frame.hp.size.x, 0.01),
		"long bars, HERO_BARS portraits wide: %f" % frame.hp.size.x)
	hud.layout(Vector2(1280, 720))
	check(near(frame.portrait.size.x, Hud.hero_portrait(720.0), 0.5) and not frame.xp.visible
		and near(frame.size.x, UnitFrame.PAD * 2.0 + UnitFrame.GAP + UnitFrame.HERO_MARK + Hud.hero_portrait(720.0) + Hud.hero_bars(720.0), 0.5),
		"at 720p the portrait keeps its least width and the bars their stack: %s" % frame.size)
	hud.layout(Vector2(1920, 1080))

	# Layer order: the menu, the popups and the left panels draw over the frame.
	# HUD v1 slice 3 put the opponent marker (drawn over the world, under everything) first; the frame comes next.
	# Round 4: the frame came right after the room panel it overlapped; it stays there, the panel now below it.
	# FEAT.266: the corner grounds (HudCorners) stand under every HUD block, so they come first, the marker next.
	check(frame.get_parent() == hud.base and hud.grounds.get_index() == 0 and hud.marker.get_index() == 1
		and frame.get_index() == hud.info.get_index() + 1,
		"the corner grounds first, then the opponent marker; the frame right after the room panel")
	check(hud.menu_layer.layer > hud.base.layer and hud.top.layer > hud.base.layer, "the menu and the minimap are on higher layers")
	var popup := PanelContainer.new()
	popup.visible = false
	HudStyle.window_ground(popup, 8.0)
	hud.add_popup(popup)
	check(hud.popup_layer.layer > hud.base.layer, "and popups (the profile screen, the inventory) on a higher one still")
	var editor := PanelContainer.new()
	editor.custom_minimum_size = Vector2(320, 200)
	editor.visible = false
	hud.add_left_panel(editor)
	check(editor.get_parent() == hud.base and editor.get_index() > frame.get_index(), "a left panel draws over the frame")
	editor.visible = true
	await settle(2)
	check(not frame.visible and editor.get_rect().position.x <= Hud.MARGIN + 0.5, "the frame is hidden while the editor's panel is open")
	editor.visible = false
	await settle(2)
	check(frame.visible, "and back when it closes")
	hud.set_map_large(true)
	check(hud.minimap.size.is_equal_approx(hud.screen * 0.85)
		and hud.minimap.get_rect().get_center().is_equal_approx(hud.screen * 0.5), "the large map is centred at 85% in both dimensions")
	hud.set_map_large(false)

	# The bottom window's grip joins the tree only with the transcript (Hud.attach()), which a bare
	# Hud never gets.
	hud.grip.free()
	for node: Node in [hud, vitals, worded, other]:
		node.queue_free()
	await settle(2)
	if failed:
		print("FAIL: the player's frame")
	else:
		print("PASS: the player's frame: figures, words, nothing reported, name and level, experience, layers")
	end_test(1 if failed else 0)
