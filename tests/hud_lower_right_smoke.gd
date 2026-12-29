# tier: fast
extends "res://tests/test_support.gd"

const AffectsFeed = preload("res://tests/affects_feed.gd")

# HUD v1's lower right (docs/specs/hud-v1.md §8 and §9), synthetic, no map:
#   - the change notices (EffectNotices) from CharAffects and CharNeeds, placed by the place table (MessagePlaces):
#     gained, refreshed (a repeat counted, not stacked), a lost protection an alert and not a notice, one line per
#     effect in a fight; nothing for a snapshot (the first list, a stat, MMapper's package replay, a cleared list, the
#     needs' first word); lines go after their lifetime, at most MOST;
#   - the system strip (SystemButtons) runs the menu's own entries; Trading, Inn and Guild greyed where the
#     room has neither -- as Account and the rest are too, where their menu entry is;
#   - in the Hud: system strip, modes, OB/DB/PB stacked bottom up, right-aligned to one edge; the notices above.
#
#   ./run.sh --headless --script tests/hud_lower_right_smoke.gd

var failed: bool = false

func affect(told: AffectsFeed, what: String, phase: String) -> void:
	match phase:
		"up": told.up(what)
		"refresh": told.refresh(what)
		"down": told.down(what)

func under_pointer(point: Vector2) -> Control:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * point
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await settle(2)
	return root.gui_get_hovered_control()

func words(notices: EffectNotices) -> Array:
	return notices.lines.map(func(line: Dictionary) -> String: return EffectNotices.words_of(line))

func run() -> void:
	var affects := CharAffects.new()
	# MMapper's tracker: the lines and stats below become its whole list.
	# A clock that goes on a second at each look, as MMapper's does between two lines.
	var ticks: Array[float] = [100.0]
	# The client ends a bleeding 90 s after its last bleed line (CharAffects.BLEED_QUIET_SECONDS): read on the same clock.
	affects.clock = func() -> float: return ticks[0]
	var told := AffectsFeed.new(func(frame: Array) -> void: affects.take_package(frame[1]), func() -> float:
		ticks[0] += 1.0
		return ticks[0])
	var notices := EffectNotices.new()
	root.add_child(notices)
	notices.size = Vector2(280, 120)
	var needs := CharNeeds.new()
	var gate := SessionGate.new()
	var fighting: Array[bool] = [false]
	gate.room_fight_source = func() -> bool: return fighting[0]
	var alerts: Array[String] = []
	notices.bind(affects, HudIcons.new(), needs, gate, func(_zone: String, text: String, _colour: String) -> void: alerts.append(text))
	told.stat(["armour", "strength"])
	check(notices.lines.is_empty(), "a stat's list is a snapshot: no news")
	affect(told, "shield", "up")
	check(words(notices) == ["Shield gained"], "a spell taking hold: %s" % [words(notices)])
	affect(told, "strength", "refresh")
	affect(told, "strength", "refresh")
	check(words(notices) == ["Shield gained", "Strength refreshed ×2"], "a repeated refresh is counted, not stacked: %s" % [words(notices)])
	# The place table (ADR 0184): a protection lost is critical, said by the alert beside the frame and not here.
	affect(told, "shield", "down")
	check(alerts == ["Shield lost"] and not words(notices).has("Shield lost"), "a lost shield is an alert, not a notice too: %s %s" % [alerts, words(notices)])
	affect(told, "strength", "down")
	check(words(notices).back() == "Strength lost" and not bool(notices.lines.back()["critical"]), "a lost strength is an ordinary notice")
	check(notices.lines.size() <= EffectNotices.MOST, "at most %d lines" % EffectNotices.MOST)
	notices.advance(EffectNotices.LIFETIME + 0.1)
	check(notices.lines.is_empty(), "the notices go after their lifetime")
	# In a fight the notices of one effect join one line, saying the newest.
	fighting[0] = true
	affect(told, "bless", "up")
	affect(told, "bless", "refresh")
	affect(told, "bless", "down")
	check(words(notices) == ["Bless lost ×3"], "in a fight one line per effect: %s" % [words(notices)])
	fighting[0] = false
	notices.lines.clear()
	affects.clear()
	check(notices.lines.is_empty(), "a cleared list (the session ended) says nothing was lost")
	affects.take_package({"affects": [{"name": "armour", "since": 100.0}, {"name": "shield", "since": 100.0}]})
	check(notices.lines.is_empty(), "MMapper's package replayed on attach is a snapshot")
	affects.take_package({"affects": [{"name": "armour", "since": 100.0}]})
	check(alerts.size() == 2 and notices.lines.is_empty(), "then its changes are news: %s" % [alerts])
	# FIX.468: a need (hunger, thirst) is CharNeeds' to tell; its effect coming or going in the list is no notice.
	affects.take_package({"affects": [{"name": "armour", "since": 100.0}, {"name": "hunger", "since": 101.0, "source": "line"}]})
	affects.take_package({"affects": [{"name": "armour", "since": 100.0}]})
	check(notices.lines.is_empty(), "no Hunger from the effects list: %s" % [words(notices)])
	needs.receive(Protocol.MMAPPER_CHAR_NEEDS, {"hungry": false})
	check(notices.lines.is_empty(), "the needs' first word is a snapshot")
	needs.receive(Protocol.MMAPPER_CHAR_NEEDS, {"hungry": true})
	needs.receive(Protocol.MMAPPER_CHAR_NEEDS, {"hungry": true})
	needs.receive(Protocol.MMAPPER_CHAR_NEEDS, {"hungry": false})
	# The user, 2026-12-04: "for sure not thirsty and hungry": the troubles' column shows a need, no line says it.
	check(notices.lines.is_empty(), "a need coming and going is no notice: %s" % [words(notices)])
	notices.lines.clear()
	# Round 4: a notice's tooltip says what its effect is; a wound keeps MMapper's detail.
	affects.take_package({"affects": [{"name": "armour", "since": 100.0}, {"name": "strength", "since": 102.0, "source": "line"}]})
	affects.take_package({"affects": [{"name": "armour", "since": 100.0}]})
	notices.advance(EffectNotices.DRIFT_SECONDS)
	var row: Vector2 = Vector2(4.0, notices.size.y - 4.0)
	check(notices.line_at(row) == notices.lines.size() - 1 and notices._get_tooltip(row).begins_with("Strength\nStronger"),
		"a notice's tooltip names the effect and what it does: %s" % notices._get_tooltip(row))
	check(await under_pointer(notices.global_position + row) == notices, "a line on show takes the pointer")
	check(await under_pointer(notices.global_position + Vector2(4.0, 4.0)) != notices, "the empty room above it lets the pointer through")
	affects.take_package({"affects": [{"name": "wound", "source": "stat", "severity": "deep", "location": "left foot", "state": "poorly bound"},
		{"name": "wound", "source": "stat", "location": "right arm", "dirty": true, "bandaged": false}, {"name": "bleeding", "since": 100.0}]})
	var wounds: Array = affects.list().filter(func(entry: Dictionary) -> bool: return entry["name"] == "wound")
	check(wounds.size() == 2 and CharAffects.wound_label(wounds[0]) == "Deep wound, left foot: poorly bound"
		and CharAffects.wound_label(wounds[1]) == "Wound, right arm: not bandaged, dirty" and CharAffects.wound_label({}) == "Wound"
		and affects.has("bleeding") and affects.kind_of("bleeding") == "bad",
		"two wounds kept apart with their detail, bleeding a trouble: %s" % [wounds.map(func(w: Dictionary) -> String: return CharAffects.wound_label(w))])

	affects.clear()
	alerts.clear()
	ticks[0] = 200.0
	affects.take_package({"affects": [{"name": "bless", "since": 200.0, "source": "line"}]})
	check(words(notices) == ["Bless gained"], "first cast in a session before any stat is notified: %s" % [words(notices)])
	affects.take_package({"affects": [{"name": "bless", "since": 200.0, "source": "line"},
		{"name": "breath of briskness", "refreshed": 201.0, "source": "line"}]})
	check(words(notices).back() == "Breath Of Briskness refreshed",
		"refresh of an unseen effect without since is notified: %s" % [words(notices)])
	affects.take_package({"affects": [{"name": "bless", "since": 202.0, "source": "line"},
		{"name": "breath of briskness", "refreshed": 201.0, "source": "line"}]})
	check(words(notices).back() == "Bless gained ×2",
		"re-applying an existing effect with a new since is notified: %s" % [words(notices)])

	var combat := CombatFeed.new()
	notices.follow_combat(combat)
	affects.clear()
	alerts.clear()
	ticks[0] = 300.0
	combat.receive(Protocol.MMAPPER_COMBAT_EVENT, {"kind": "affect", "phase": "up", "actor": "you", "detail": "shield"})
	affects.take_package({"affects": [{"name": "shield", "since": 290.0, "source": "line"}]})
	check(words(notices) == ["Shield gained"],
		"live combat affect before first affects package is recognized even with clock skew: %s" % [words(notices)])
	combat.receive(Protocol.MMAPPER_COMBAT_EVENT, {"kind": "affect", "phase": "up", "actor": "you", "detail": "heal", "effect": "cure critic"})
	combat.receive(Protocol.MMAPPER_COMBAT_EVENT, {"kind": "affect", "phase": "up", "actor": "Frodo", "detail": "heal", "effect": "heal"})
	check(words(notices).back() == "Cure Critic",
		"heal cast on you is notified while heal on others is ignored: %s" % [words(notices)])
	combat.receive(Protocol.MMAPPER_COMBAT_EVENT, {"kind": "affect", "phase": "up", "actor": "you", "detail": "heal", "effect": "heal"})
	check(words(notices).back() == "Healed ×2",
		"repeated heals coalesce into one line: %s" % [words(notices)])
	combat.receive(Protocol.MMAPPER_COMBAT_EVENT, {"kind": "condition", "actor": "you", "detail": "entangled"})
	combat.receive(Protocol.MMAPPER_COMBAT_EVENT, {"kind": "affect", "phase": "down", "actor": "you", "detail": "entangled"})
	check(alerts == ["Entangled gained"] and words(notices).back() == "Entangled lost",
		"entangled on you alerts on gain and notifies on loss: %s %s" % [alerts, words(notices)])
	combat.free()
	notices.queue_free()

	# -- The system strip --
	var registry := MenuRegistry.new()
	var ran: Array[String] = []
	registry.add(&"game.characters", "Game", "Characters…", func() -> void: ran.append("account"))
	registry.add_check(&"character.inventory", "Character", "Inventory", func() -> void: ran.append("inventory"), func() -> bool: return false)
	registry.add_check(&"character.sheet", "Character", "Character sheet", func() -> void: ran.append("sheet"), func() -> bool: return false)
	registry.add(&"game.profile", "HUD", "Profile…", func() -> void: ran.append("profile"))
	registry.add(&"character.trophies", "Character", "Trophies", func() -> void: ran.append("trophies"))
	var shop_open: Array[bool] = [false]
	var inn_open: Array[bool] = [false]
	registry.add(&"character.shop", "Character", "Shop", func() -> void: ran.append("shop")).when(func() -> bool: return shop_open[0])
	registry.add(&"character.guild", "Character", "Guild", func() -> void: ran.append("guild")).when(func() -> bool: return false)
	registry.add(&"character.inn", "Character", "Inn", func() -> void: ran.append("inn")).when(func() -> bool: return inn_open[0])
	var system := SystemButtons.new()
	root.add_child(system)
	system.bind(registry)
	check(not system.more.visible, "all dialogs sit directly on the strip with no hidden overflow button")
	for word: String in ["Account", "Profile", "Inventory", "Info", "Trophies"]:
		(system.get_node(word) as Button).pressed.emit()
	check(ran == ["account", "profile", "inventory", "sheet", "trophies"], "Account, Profile, Inventory, Info and Trophies run the menu's entries: %s" % [ran])
	check((system.get_node("Trading") as Button).disabled and (system.get_node("Inn") as Button).disabled and (system.get_node("Guild") as Button).disabled,
		"Trading, Inn and Guild follow their menu entry state")
	var pictured: bool = true
	for word: String in ["Account", "Profile", "Inventory", "Info", "Trophies", "Trading", "Inn", "Guild"]:
		var button: Button = system.get_node(word)
		var named: bool = button.tooltip_text.begins_with(word) if not button.disabled else (not button.tooltip_text.is_empty() and button.tooltip_text != word)
		pictured = pictured and button.icon != null and button.text.is_empty() and named
		pictured = pictured and button.get_combined_minimum_size().x >= HudStyle.HIT and button.get_combined_minimum_size().y >= HudStyle.HIT
	check(pictured and system.get_combined_minimum_size().x < 300.0,
		"glyphs named by their tooltips (the reason where off), 24 px targets, a compact strip: %.0f wide" % system.get_combined_minimum_size().x)
	var order: Array[String] = []
	for child: Node in system.get_children():
		if child is Button and child != system.more:
			order.append(str(child.name))
		elif child.name.begins_with("Divider"):
			order.append("|")
	check(order == ["Info", "Inventory", "Skills", "Trophies", "|", "Trading", "Inn", "Guild", "|", "Account", "Profile"],
		"the strip stands in three groups with an upright divider between: %s" % [order])
	shop_open[0] = true
	inn_open[0] = true
	system.refresh()
	(system.get_node("Trading") as Button).pressed.emit()
	(system.get_node("Inn") as Button).pressed.emit()
	check(not (system.get_node("Trading") as Button).disabled and not (system.get_node("Inn") as Button).disabled and ran[-2] == "shop" and ran[-1] == "inn",
		"with a shop and an inn they open them: %s" % [ran])
	# The menu's own condition greys a button: Account's as the keeper's.
	registry.find(&"game.characters").when(func() -> bool: return false)
	system.refresh()
	check((system.get_node("Account") as Button).disabled, "and Account is greyed where its menu entry is")
	registry.find(&"game.characters").when(func() -> bool: return true)
	system.refresh()
	system.queue_free()
	# Let go of the registry here: the coroutine's locals live until the test ends, and its entries' lambdas with them.
	registry = null

	# -- In the Hud --
	root.size = Vector2i(1440, 880)
	var hud := Hud.new()
	root.add_child(hud)
	await process_frame
	var parts: Array[Node] = [CharSheet.new(), CharVitals.new(), CharModes.new()]
	for part: Node in parts:
		hud.add_child(part)
	hud.stats.bind(parts[0], parts[1], parts[2], func(_command: String) -> void: pass, SessionGate.playing_when(func() -> bool: return true))
	for frame: int in range(3):
		await process_frame
	hud.layout()
	await process_frame
	var edge: float = hud.right_edge(hud.screen)
	var purse_rect: Rect2 = hud.status_corner.purse_money.get_global_rect()
	var progress_rect: Rect2 = hud.status_corner.progress_row.get_global_rect()
	check(absf(hud.system.get_rect().end.x - edge - hud.strip_reserve()) < 0.5 and absf(hud.stats.get_rect().end.x - edge) < 0.5
		and absf(purse_rect.end.x - edge) < 0.5 and absf(hud.mode_row.get_global_rect().end.x - edge) < 0.5,
		"system strip, purse money, modes and figures are right aligned")
	var line := hud.system.get_node("Divider1/Line") as ColorRect
	var before: Rect2 = (hud.system.get_node("Trophies") as Button).get_global_rect()
	var after: Rect2 = (hud.system.get_node("Trading") as Button).get_global_rect()
	check(line.color.is_equal_approx(HudStyle.ink(line, &"text")) and line.get_global_rect().position.x - before.end.x >= HudStyle.GAP_ROW
		and after.position.x - line.get_global_rect().end.x >= HudStyle.GAP_ROW,
		"the divider is as light as the icons and stands clear of both groups: %s in %s..%s" % [line.get_global_rect(), before, after])
	for pair: Array in [["Divider2", "Scout", "Quests"], ["Divider1", "Weather", "Who"]]:
		var lying := hud.toolbox.get_node("%s/Line" % pair[0]) as ColorRect
		var above: Rect2 = (hud.toolbox.get_node(str(pair[1])) as Button).get_global_rect()
		var below: Rect2 = (hud.toolbox.get_node(str(pair[2])) as Button).get_global_rect()
		var drawn: Rect2 = lying.get_global_rect()
		check(lying.color.is_equal_approx(HudStyle.ink(lying, &"text")) and drawn.size.x > drawn.size.y and drawn.position.y - above.end.y >= HudStyle.GAP_ROW
			and below.position.y - drawn.end.y >= HudStyle.GAP_ROW, "the column's divider lies clear between %s and %s: %s" % [pair[1], pair[2], drawn])
	check(hud.system.position.y > purse_rect.end.y and purse_rect.position.y > progress_rect.end.y and progress_rect.position.y > hud.stats.get_rect().end.y
		and hud.stats.position.y > hud.mode_row.get_rect().end.y,
		"bottom up: system strip, XP gain and purse, bars, OB/DB/PB/Arm, modes")
	check(hud.mode_row.get_parent() == hud.status_corner.rows and hud.mode_row.visible, "the modes stand on their own row, shown with the figures")
	# ADR 0191: the troubles' column reaches from the minimap's foot down to the figures, its used rows at the foot; the
	# notices stand over those rows (FIX.750).
	var troubles_top: float = hud.effects.get_rect().end.y - (hud.effects.column_height() if hud.effects.visible and hud.effects.rows_used > 0 else 0.0)
	check(hud.notices.get_rect().end.y <= troubles_top + 0.5, "the notices stand over the ongoing states")
	# StatusCorner (guide 13.2): one container owns the rows; the column takes the whole height to the minimap (the notices
	# lie over its top rather than reserving rows); the corner reports where it begins, and the action block keeps clear.
	var corner: StatusCorner = hud.status_corner
	var sheet := parts[0] as CharSheet
	corner.bind(parts[1] as CharVitals, sheet)
	sheet.receive(Protocol.MMAPPER_CHAR_STAT, {"gold": 3, "silver": 4, "copper": 5})
	check(is_equal_approx(hud.system.get_rect().end.x, hud.screen.x - Hud.EDGE_PAD) and is_equal_approx(corner.purse_money.get_rect().end.x, edge),
		"a sheet update keeps the system buttons on the outer edge and the purse inside the toolbox")
	check(hud.system.get_parent() == corner.rows and hud.stats.get_parent() == corner.rows and hud.effects.get_parent() == corner.rows
		and hud.notices.get_parent() == corner.rows
		and hud.effects.max_rows == maxi(1, int((hud.effects.size.y + EffectsStrip.ROW_GAP) / (HudStyle.HIT + EffectsStrip.ROW_GAP)))
		and hud.effects.get_rect().position.y >= hud.map_corner.end.y - 0.5
		and is_equal_approx(corner.top(), hud.notices.position.y) and corner.left() <= hud.stats.position.x + 0.5
		and (not hud.bars.visible or hud.bars.get_rect().end.x <= corner.left()),
		"the lower right is one container: the troubles' column uses its whole height, top() and left() reported, the bars clear of it")
	check_gain(hud, parts[1] as CharVitals)
	hud.queue_free()

	for frame: int in range(5):
		await process_frame
	if not failed:
		print("PASS: the lower right: change notices without snapshot bursts, the system strip, the right-aligned rows")
	end_test(1 if failed else 0)

func check_gain(hud: Hud, vitals: CharVitals) -> void:
	var original_clock: Callable = vitals.clock
	var clock := SessionClock.frozen_at(100.0)
	vitals.clock = clock.seconds
	var source := CharMoments.new()
	source.watch(vitals, null)
	var corner: StatusCorner = hud.status_corner
	corner.follow_moments(source)
	var gain: Label = corner.xp_gain
	corner.sheet.receive(Protocol.MMAPPER_CHAR_STAT, {"gold": 123456, "silver": 17, "copper": 75})
	hud.layout(Vector2(1024, 768))
	var layout: Rect2 = corner.figures_rect()
	vitals.receive(Protocol.CHAR_NAME, {"name": "Beren"})
	vitals.receive(Protocol.CHAR_VITALS, {"xp": 4000, "tp": 20})
	vitals.receive(Protocol.CHAR_VITALS, {"tp": 21})
	check(not gain.visible, "first XP and TP alone do not flash")
	vitals.receive(Protocol.CHAR_VITALS, {"xp": 5000})
	check(gain.get_global_rect().end.x + StatusCorner.GROUP_GAP <= corner.purse_money.get_global_rect().position.x
		and gain.size.x >= gain.get_theme_font(&"font").get_string_size(gain.text, HORIZONTAL_ALIGNMENT_LEFT, -1, gain.get_theme_font_size(&"font_size")).x,
		"the gain fits to the left of the purse")
	check(gain.visible and gain.text == "+1,000 xp" and gain.mouse_filter == Control.MOUSE_FILTER_IGNORE, "a confirmed gain shows immediately and takes no clicks")
	clock.advance(0.5)
	vitals.receive(Protocol.CHAR_VITALS, {"xp": 5030})
	check(gain.text == "+1,030 xp" and corner.figures_rect() == layout, "XP within half a second adds up in the same space")
	clock.advance(2.0)
	corner.process_frame_work(0.0)
	check(gain.visible and is_equal_approx(gain.modulate.a, 1.0), "the latest award stays bright for two seconds")
	vitals.receive(Protocol.CHAR_VITALS, {"xp": 5030})
	clock.advance(1.5)
	corner.process_frame_work(0.0)
	check(gain.visible and is_equal_approx(gain.modulate.a, 0.5), "the repeat does not delay the three-second fade")
	vitals.receive(Protocol.CHAR_VITALS, {"xp": 5032})
	check(gain.text == "+2 xp" and is_equal_approx(gain.modulate.a, 1.0), "a later award replaces the fading one")
	clock.advance(5.0)
	corner.process_frame_work(0.0)
	check(not gain.visible and corner.figures_rect() == layout, "the number disappears without moving the rows")
	vitals.receive(Protocol.CHAR_VITALS, {"xp": 5040})
	vitals.receive(Protocol.CHAR_VITALS, {"xp": 4000})
	check(not gain.visible, "a loss clears any gain")
	vitals.receive(Protocol.CHAR_VITALS, {"xp": 4010})
	vitals.clear()
	vitals.receive(Protocol.CHAR_VITALS, {"xp": 8000})
	check(not gain.visible, "reconnecting before the name arrives starts fresh")
	vitals.receive(Protocol.CHAR_NAME, {"name": "Beren"})
	vitals.receive(Protocol.CHAR_VITALS, {"xp": 8020})
	vitals.receive(Protocol.CHAR_NAME, {"name": "Luthien"})
	vitals.receive(Protocol.CHAR_VITALS, {"xp": 9000})
	check(not gain.visible, "changing character clears the previous award")
	vitals.receive(Protocol.CHAR_VITALS, {"xp": 132456})
	check(gain.text == "+123,456 xp" and gain.size.x >= gain.get_theme_font(&"font").get_string_size(gain.text, HORIZONTAL_ALIGNMENT_LEFT, -1, gain.get_theme_font_size(&"font_size")).x,
		"a six-digit XP gain fits beside a wide purse on a 1024px display")
	corner.follow_moments(null)
	vitals.clock = original_clock
