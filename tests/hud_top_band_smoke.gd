# tier: fast
extends "res://tests/test_support.gd"

# HUD v1's top band (docs/specs/hud-v1.md §2 and §5; archive: captures/hud-v1-2026-10-10/ (git tag docs-archive-2026-10-21)), synthetic, no map:
#   - the player's hero frame: a square portrait (about 97 at 880 high, since the user's first look at HUD v1 found
#     the 66 × 96 one too small: its circle was only 66 across), the frame still about 96 high, the long segmented hit-point track with its
#     figures in the middle, thin mana and moves tracks without text, the effects' row under them inside the portrait's
#     height; unknown pools say "—", never zero; the bars draw the palette's tokens and follow a change;
#   - the group across the top: two members as cards side by side, twenty as a roster of four columns of five filled
#     down then across under "GROUP · 20", the group's order kept; a narrow band shows fewer and counts the rest,
#     and a place narrower than a roster column only the count, or nothing;
#   - the portrait's picture (the catalogue, assets/ui/avatars/index.json): a profile with no choice keeps the
#     silhouette, a saved choice shows in the circle, a group member's MUME words (race, sex, class) find one.
#
#   ./run.sh --headless --script tests/hud_top_band_smoke.gd

var failed: bool = false

static func you() -> Dictionary:
	return {"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 50, "maxhp": 100}

static func ally(id: int, name: String) -> Dictionary:
	return {"id": id, "name": name, "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100, "position": "standing",
		"race": "elf"}

func run() -> void:
	# -- The hero frame --
	var frame := UnitFrame.new()
	frame.hero = true
	root.add_child(frame)
	var side: float = UnitFrame.portrait_for(880.0)
	frame.layout_for(side)
	check(side >= 96.0 and side <= 100.0 and is_equal_approx(frame.portrait.size.y, frame.portrait.size.x),
		"the portrait is a square about 97 at 880 high, its circle larger than the old 66: %s" % frame.portrait.size)
	check(frame.size.y <= 110.0, "the frame stays about 96 high: %.0f" % frame.size.y)
	check(is_equal_approx(frame.hp.size.y, UnitFrame.HERO_HP) and is_equal_approx(frame.mana.size.y, UnitFrame.HERO_THIN)
		and is_equal_approx(frame.moves.size.y, UnitFrame.HERO_THIN), "hit points 17 high, mana and moves 9")
	check(frame.hp.size.x >= 220.0 and frame.mana.size.x == frame.hp.size.x and frame.moves.size.x == frame.hp.size.x,
		"the three tracks are long and as long as one another: %.0f" % frame.hp.size.x)
	check(frame.hp.centred and frame.hp.show_text and not frame.mana.show_text and not frame.moves.show_text,
		"the figures stand in the hit-point track only; no written headings")
	check(frame.hp.segments == UnitFrame.SEGMENTS and frame.mana.segments == UnitFrame.SEGMENTS, "the tracks are segmented")
	var effects: Rect2 = frame.effects_rect()
	check(effects.position.y >= frame.moves.get_rect().end.y and effects.position.x < frame.hp.position.x
		and effects.end.y <= frame.size.y and effects.position.x > frame.portrait.get_rect().end.x,
		"the effects' row is under the bars, beside the portrait: %s" % effects)
	check(frame.size.y <= frame.portrait.get_rect().end.y + UnitFrame.PAD + UnitFrame.HERO_EFFECTS,
		"no extra row below the portrait: %.0f" % frame.size.y)
	check(not frame.hp.known and frame.hp.word == "—", "an unknown pool says nothing, not zero")
	var vitals := CharVitals.new()
	root.add_child(vitals)
	frame.show_vitals(vitals)
	check(not frame.hp.known, "no report yet: still unknown")
	vitals.free()
	check(frame.hp.fill_token == &"hp" and frame.mana.fill_token == &"mana" and frame.moves.fill_token == &"moves",
		"the tracks draw the palette's tokens")
	var palette := HudPalette.new()
	palette.set_preset(&"classic")
	palette.apply(root)
	await process_frame
	check(frame.hp.fill_colour().is_equal_approx(HudPalettePresets.PRESETS[&"classic"][&"hp"]), "a palette change reaches the bar's fill")
	palette.reset()
	palette.apply(root)
	check(frame.hp.fill_colour().is_equal_approx(HudPalette.preset_colour(&"charcoal", &"hp")), "and back")
	frame.queue_free()

	# -- The group across the top --
	var state := GroupState.new()
	root.add_child(state)
	var group := GroupFrames.new()
	group.across = true
	root.add_child(group)
	group.watch(state)
	group.place(Vector2(400.0, 20.0), 700.0, 200.0, 66.0)
	state.receive(Protocol.GROUP_SET, [you(), ally(10, "Elda"), ally(11, "Borin")])
	group.refresh()
	await process_frame
	var elda: Control = group.item_of(10)
	var borin: Control = group.item_of(11)
	check(group.kind_of(10) == GroupFrames.Kind.CARD and group.kind_of(11) == GroupFrames.Kind.CARD, "two members are cards")
	check(elda != null and borin != null and is_equal_approx(elda.position.y, borin.position.y) and borin.position.x > elda.get_rect().end.x,
		"side by side, in the group's order")
	check(group.size.x <= 700.0 + 0.5, "inside the band: %.0f" % group.size.x)
	var card_face: Vector2 = (elda as GroupFrames.CardFrame).portrait.size
	check(card_face.x >= 48.0 and is_equal_approx(card_face.x, card_face.y)
		and (elda as GroupFrames.CardFrame).portrait.get_rect().end.y <= elda.size.y,
		"a card's portrait is a square of at least 48 (it was a 32 px circle), inside the card: %s" % card_face)
	var list: Array = [you()]
	for index: int in range(20):
		list.append(ally(20 + index, "Member%d" % index))
	state.receive(Protocol.GROUP_SET, list)
	group.place(Vector2(400.0, 20.0), 560.0, 200.0, 66.0)
	await process_frame
	check(group.shown.size() == 20 and group.left_out == 0 and group.kind_of(20) == GroupFrames.Kind.ROSTER,
		"twenty as a roster, all shown: %d shown, %d left out" % [group.shown.size(), group.left_out])
	var first: Control = group.item_of(20)
	var fifth: Control = group.item_of(24)
	var sixth: Control = group.item_of(25)
	var last: Control = group.item_of(39)
	check(is_equal_approx(first.position.x, fifth.position.x) and fifth.position.y > first.position.y
		and sixth.position.x > first.position.x and is_equal_approx(sixth.position.y, first.position.y),
		"columns of five, filled down then across")
	check(is_equal_approx(last.position.x, 3.0 * (GroupFrames.ROSTER_WIDTH + GroupFrames.ROSTER_GAP)), "four columns")
	check(group.roster_head != null and group.roster_head.visible and group.roster_head.text == "GROUP · 20", "headed GROUP · 20")
	var head: Control = (first as GroupFrames.RosterLine).head
	check(head.size.x >= 26.0 and is_equal_approx(head.size.x, head.size.y) and head.get_rect().end.y <= first.size.y
		and head.get_rect().end.x < (first as GroupFrames.RosterLine).hp.position.x,
		"a roster line's head is a square of at least 26 (it was 15 wide), left of the name and the bar: %s" % head.size)
	check(group.get_rect().end.y <= 200.0 + 0.5, "within the band's height")
	group.place(Vector2(400.0, 20.0), 2.0 * GroupFrames.ROSTER_WIDTH + GroupFrames.ROSTER_GAP + 2.0, 200.0, 66.0)
	await process_frame
	check(group.shown.size() == 9 and group.left_out == 11 and group.more != null and group.more.who == "… and 11 more",
		"a narrow band: two columns, the rest counted: %d shown, %d left" % [group.shown.size(), group.left_out])
	check("10 shown" in group.roster_head.text or "9 shown" in group.roster_head.text, "the head says how many show: %s" % group.roster_head.text)
	# A place narrower than one roster column (at 1280 × 1228 the frame ends 17 px short of the minimap): the count
	# alone, clipped to the place, or nothing; never a roster column over the minimap.
	group.place(Vector2(400.0, 20.0), 100.0, 200.0, 66.0)
	await process_frame
	var reach: float = 0.0
	for child: Node in group.get_children():
		if child is Control and (child as Control).visible:
			reach = maxf(reach, (child as Control).get_rect().end.x)
	check(group.shown.is_empty() and group.roster_head.visible and group.roster_head.text == "GROUP · 20" and reach <= 100.0 + 0.5
		and group.size.x <= 100.0 + 0.5, "a place narrower than a roster column: GROUP · 20 alone, inside it: %.0f wide" % reach)
	group.place(Vector2(400.0, 20.0), 17.5, 200.0, 66.0)
	await process_frame
	reach = 0.0
	for child: Node in group.get_children():
		if child is Control and (child as Control).visible:
			reach = maxf(reach, (child as Control).get_rect().end.x)
	check(group.shown.is_empty() and reach <= 17.5 + 0.5 and group.size.x <= 17.5 + 0.5, "17 px: nothing drawn past the place: %.0f" % reach)
	group.queue_free()
	state.queue_free()

	# -- The portrait's picture: the catalogue --
	var portrait := UnitFrame.Portrait.new()
	root.add_child(portrait)
	portrait.set_race("elf")
	check(portrait.avatar_id.is_empty() and portrait.texture != null, "no choice: the portrait keeps the race's silhouette")
	var hero := UnitFrame.new()
	root.add_child(hero)
	var pick: Dictionary = hero.portrait.catalogue.choices({"race": "dwarf", "sex": "male", "class": "warrior"})[0]
	hero.set_profile("dwarf", "Thrain", "male", "warrior", {"race": "dwarf", "sex": "male", "class": "warrior",
		"avatar_id": str(pick["id"])})
	check(hero.portrait.avatar_id == str(pick["id"]), "a saved choice shows in the hero frame: %s" % hero.portrait.avatar_id)
	hero.set_profile("dwarf", "Thrain", "male", "warrior")
	check(hero.portrait.avatar_id.is_empty(), "the four-argument call, no identity: the silhouette")
	hero.set_profile("dwarf", "Thrain", "male", "warrior", {"race": "dwarf", "sex": "male", "class": "warrior"})
	check(hero.portrait.avatar_id == str(pick["id"]), "no saved choice: the catalogue's first match (the user, 2026-10-17): %s" % hero.portrait.avatar_id)
	hero.queue_free()
	portrait.set_race("Half-Elf")
	portrait.find_avatar("Female", "Ranger", "Elda")
	check(not portrait.avatar_id.is_empty(), "a group member's MUME words find a picture: %s" % portrait.avatar_id)
	portrait.set_race("Black Numenorean")
	portrait.find_avatar("Male", "Warrior", "Azog")
	check(portrait.avatar_id.begins_with("numenorean"), "a Black Numenorean finds the Numenorean art: %s" % portrait.avatar_id)
	portrait.queue_free()

	await process_frame
	if not failed:
		print("PASS: the top band: the hero frame, cards and the roster across the top, the portrait's picture from the catalogue")
	end_test(1 if failed else 0)
