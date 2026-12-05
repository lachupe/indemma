class_name GroupFrames
extends Control

# The player's group as a column under the player's frame (TODO 8.1 phase 2, 12.2), from GMCP
# `Group.*` as GroupState keeps it. The player (`type` "you") is not in it: the player's frame is.
#
#    ┌────────────────────────────┐   the player's frame (UnitFrame)
#    └────────────────────────────┘
#                                     room kept for the affects row (8.2)
#    ┌──┐ ██████████░░ Hurt 94/120    up to 3 members: full frames, the player's own drawing
#    │hd│ ██████░░░░░░ Hot   30/60    (the race's head if known, the name under it, the three
#    └──┘ ▒▒▒▒▒░░░░░░░    Slow        bars with figures, or MUME's word over a hatched estimate)
#    Frodo                            and no experience line
#
#    Sam                     hurt     4 or 5: compact frames, the name and thin bars
#    ███████████████░░░░░░░░░░░
#    ██████░░░░░░  ████████░░░░
#
#    Merry                   fine     6 or more: a plain list, one line each; pinned members keep
#    Pippin                  bad      a compact frame on top of it
#    … and 3 more
#
# A member out of the player's room (their `mapid` is not the player's: the "you" member's own
# `mapid` where MUME sent one, otherwise MMapper's position) is dimmed; a dead one greyed. Each
# member is pinned, auto or hidden, chosen by right-click on their frame (a small menu, no letter
# keys) and kept per profile (src/runtime/profile/profile_group_frames.gd). Pinned members come first, then
# the others in the group's own order, which is never re-sorted by health so that frames do not
# jump; hidden ones never show. A right-click on the player's own frame lists every member, to
# show a hidden one again. When the column would reach the skills bar or the bottom window the
# frames step down a tier, and past the list's room the rest is counted ("… and 3 more").
#
# A left click on a member's frame picks that member's figure in the room (TargetState.select(); which figure
# that is, is GroupState.figures()' to say, the one matching of members and followers to Room.Chars; nothing while
# they are not there or it is not known), which the fight line then names on its Assist button; a click on the
# figure itself is a click on its frame or its follower's line (click_figure(), TODO 12.1);
# a double click asks for `assist <name>` (assist_requested, which the HUD hands to TargetBar.request_assist(),
# so that the button and the frames share one wait for MUME's answer). TODO 8.7; the user, 2026-10-01.
#
#
# The creatures of the group (MUME's `type` "npc": charmed, tamed or summoned followers, a mount taken into the
# group) are not among those frames. They stand under them in a block of their own (TODO 12.0), one line each
# whatever their number:
#
#    Followers
#    ▌Mother eagle · one     hurt     the name with the label the player gave it (MUME's `label`), the position
#    ▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔░░░░░░░░░░░░     word when it is not standing, MUME's word for its hit points, a thin bar
#     Black wolf     resting fine
#    ▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔░░░
#
# dimmed out of the room and greyed when dead as the members are. The mount the player is riding (Room.Chars'
# mount link naming the player) is left out: the R letter is the mount; one that is led is in the block. A left
# click on a line picks its figure in the room and makes it "the one" the order bar addresses (OrderBar,
# src/runtime/hud/order_bar.gd), marked by a bar at its left end and a warmer ground; a click on it again, or on the
# block beside the lines, goes back to all. A double click sends nothing. The right click is the frame's menu.
#
# Who the followers are and what state each is in is FollowersState's to say (src/runtime/session/followers_state.gd, the
# group's `following`): the group's creatures, and once MMapper sends its followers package also those not in the
# group and what MUME's lines told of each. A line shows it without a tooltip:
#
#    ● Mother eagle · one   refused ×2 hurt    a pip in the state's colour; "refused" for a few seconds after "You
#    ● Black wolf           lost resting fine  failed to control X", then the count of its recent refusals alone (the
#    ○ Hairy spider         not grouped        stand-in for the charm's age: MUME tells no expiry); "lost" for one
#                                              left behind in another room, the line dimmed but for that word; a
# hollow pip and "not grouped" for a follower that is not in the group (the order bar then offers "Group it"); one
# that left or died fades out over FollowersState.FADE_SECONDS and is gone. A line flashes when its follower
# refuses an order. When every follower is lost the block's title says so. What the figure in the room is (the
# label Room.Chars carries, the mount ridden) stays here, with the room's characters.
#
# In a fight (TODO 12.3; what is shown is GroupState's to say): a member or a follower whose hit points are at
# "bad" or worse has an edge in the danger colour round its frame or line, steady at "bad" and pulsing at "awful"
# and "dying" (GroupState.danger_rank()); and one that left the player's room has the way it went on its frame for
# a few seconds, "fled east" where it ran from a fight and "left east" otherwise (GroupState.departure_words()),
# undimmed over the dimmed frame. A follower's line says it where it says "lost".
#
# Who leads, whom the player follows and whom it protects (TODO 12.9; FollowersState's to say, from MMapper's
# followers package, and the group's `leader` where that is all there is): in words over the frame, undimmed as the
# notes are -- "leads" on the leader's, "following" on the one the player follows (usually the same frame),
# "protected" on those the player protects, "follow…" and "protect…" while MUME has not answered a click yet. On a
# full frame they stand at the head of the portrait, one under the other; on a compact frame or a line before hit
# points' word, where "fled east" stands instead for its seconds. The right-click menu of a player's frame offers
# Follow, Stop following, Protect and Stop protecting (bond_offers(), do_offer()): one command a click, through
# `send`, and nothing by itself.
#
# No tooltips: play mode gets no new ones. Nothing here takes the keyboard.

const ProfileGroupFramesScript = preload("res://src/runtime/profile/profile_group_frames.gd")

## A double click on a member's frame: `word` is what to type for them ("gandalf", "2.wolf").
signal assist_requested(word: String)
## The follower orders go to changed: its member id, or 0 for all of them.
signal follower_picked(id: int)

enum Kind { FULL, COMPACT, LINE, MORE, CARD, ROSTER }
## HUD v1 (docs/specs/hud-v1.md §5, the mockups' top band): `across` lays the group out across the top, right of the
## player's frame, instead of a column under it. While every member fits in one row as a card (CARD_WIDTH: a small
## portrait, the name, hit points' word and a segmented bar), they stand side by side; past that, a compact roster of
## lines (ROSTER_WIDTH × ROSTER_HEIGHT: a small head, the name, the word, a thin bar) in stable columns of up to
## ROSTER_ROWS, filled down then across (four columns of five for twenty), under a "GROUP · N" head; what does not fit
## is counted. The order is the group's, pinned first, never re-sorted by health. The followers' block stands under.
## The portraits grew at the user's first look (2026-10-10: "The avatars are all a bit too small, details are lost"):
## a card's circle from 32 to CARD_PORTRAIT, a roster line's head from 15 to ROSTER_PORTRAIT, the lines a little
## wider and taller for it.
const CARD_WIDTH: float = 200.0
const CARD_HEIGHT: float = 58.0
const CARD_PORTRAIT: float = 50.0
const CARD_GAP: float = 14.0
const ROSTER_WIDTH: float = 130.0
const ROSTER_HEIGHT: float = 32.0
const ROSTER_PORTRAIT: float = 28.0
const ROSTER_GAP: float = 8.0
const ROSTER_ROWS: int = 5
const ROSTER_HEAD: float = 18.0
const HEAD_TEXT: String = "GROUP · %d"
## Below this width not even the head's count is drawn in a place narrower than a roster column.
const NARROW_HEAD_LEAST: float = 48.0

## Full frames for up to this many members shown, compact ones up to COMPACT_MOST, a list past it.
const FULL_MOST: int = 3
const COMPACT_MOST: int = 5
## Left free between the player's frame and the column, for the affects row (8.2) to hang in.
const AFFECTS_ROOM: float = 20.0
## Between two frames; the list's lines touch.
const GAP: float = 4.0
## A full member frame's left block, as a share of the player's: the same, so that the portraits and
## the bars stand in one line down the column and a name as long as "Samwise" is not cut.
const MEMBER_SHARE: float = 1.0
const LINE_HEIGHT: float = 16.0
const THIN_HP: float = 6.0
const THIN_BAR: float = 4.0
const COMPACT_NAME: float = 14.0
const COMPACT_HEIGHT: float = UnitFrame.PAD * 2.0 + COMPACT_NAME + 1.0 + THIN_HP + 2.0 + THIN_BAR
const FULL_HEIGHT: float = UnitFrame.PAD * 2.0 + UnitFrame.BAR_HEIGHT * 3.0 + UnitFrame.BAR_GAP * 2.0
## A member out of the player's room, and a dead one.
const AWAY_ALPHA: float = 0.45
## The menu's item ids: the three choices for one member; toggles for each on the player's frame.
const MENU_TOGGLE: int = 100
## The menu's ids for what can be asked of a player (FollowersState.bond_offers()), in their order.
const MENU_BOND: int = 300
## The words over a frame (bond_words()).
const LEADS_TEXT: String = "leads"
const FOLLOWING_TEXT: String = "following"
const PROTECTED_TEXT: String = "protected"
const WAITING_TEXT: Dictionary[String, String] = {"follow": "follow…", "protect": "protect…"}
## The followers' block: its title's height, a line's, the words' share of a line, the bar under them, and what
## is left between two lines.
const FOLLOWER_HEAD: float = 14.0
const FOLLOWER_HEIGHT: float = 22.0
const FOLLOWER_TEXT: float = 15.0
const FOLLOWER_BAR: float = 3.0
const FOLLOWER_GAP: float = 2.0
const FOLLOWERS_TITLE: String = "Followers"
## The mark of the follower orders go to; its ground is `accent` at HudStyle.PICKED_ALPHA (FIX.453).
const PICKED_MARK: float = 3.0
## The states' tokens (FIX.453; decided by Fable, 2026-11-12, user asleep): a follower that follows `good`, a lost one
## `partial`, one that left or died `off` (darkened, a dead member's tint), `warning` for one that refuses; a flash
## is `partial` at HudStyle.FLASH_ALPHA over the line's ground.
const FOLLOWING_TOKEN: StringName = &"good"
const LOST_TOKEN: StringName = &"partial"
const GONE_TOKEN: StringName = &"off"
const PIP: float = 2.5
## A follower's words: fresh from a refusal, how many refusals lately, and one not in the group.
const REFUSED_TEXT: String = "refused"
const COUNT_TEXT: String = "×%d"
const UNGROUPED_TEXT: String = "not grouped"
const ALL_LOST_TEXT: String = "all lost"
## How long a line flashes when its follower refused an order, and the ground it flashes in.
const FLASH_SECONDS: float = 1.0
## The edge round the frame of one close to death: its width steady ("bad") and pulsing ("awful", "dying"), the
## pulse's beats a second and how faint it gets.
const PERIL_EDGE: float = 1.0
const PERIL_EDGE_WORSE: float = 2.0
const PERIL_BEAT: float = 1.2
const PERIL_LEAST: float = 0.35
## The member's own colour on its frame or line (TODO 12.4): an edge this wide down the left side, the colour of its
## dot on the minimap. The danger edge is drawn over it.
const COLOUR_EDGE: float = 3.0

## One member's full frame: the player's frame drawn the same way, with a smaller hit-point bar,
## no experience line and no tooltips.
class MemberFrame extends UnitFrame:
	var member_id: int = 0
	## The member's own colour (GroupState.colour_of()), as on the minimap: an edge down the left side (place_edges()).
	var colour := GroupState.NO_COLOUR
	var pinned: bool = false
	## GroupState.danger_rank(): 0, or 1 to 3 for an edge in the danger colour.
	var peril: int = 0

	func _init() -> void:
		super()
		name = "MemberFrame"
		hp_height = BAR_HEIGHT
		with_xp = false
		tooltip_text = ""
		for bar: VitalBar in [hp, mana, moves]:
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.tooltip_text = ""

	func show_member(member: Dictionary, first: bool) -> void:
		GroupFrames.show_pools([hp, mana, moves], member, first)
		UnitFrame.mark_hp(hp, GroupState.pool_word(member, "hp"), CharVitals.number(member.get("hp"), 1.0))
		var race: String = str(member.get("race", ""))
		if race != portrait.race:
			portrait.set_race(race)
		set_identity(GroupFrames.name_of(member), -1)
		# A picture of the member from the portrait catalogue (assets/ui/avatars/index.json) by race, sex and class.
		portrait.find_avatar(str(member.get("sex", "")), str(member.get("class", "")), character)
		tooltip_text = ""

	func _draw() -> void:
		super()
		if pinned:
			GroupFrames.draw_pin(self)
		GroupFrames.draw_peril(self, peril)

## One member's compact frame: the name, hit points' word, and thin bars.
class CompactFrame extends Control:
	## The avatar's state (AvatarState), the status' first item after the name; "" while unknown.
	var state: String = ""
	var member_id: int = 0
	## The member's own colour (GroupState.colour_of()), as on the minimap: an edge down the left side (place_edges()).
	var colour := GroupState.NO_COLOUR
	var pinned: bool = false
	var peril: int = 0
	var who: String = ""
	var hp := VitalBar.new()
	var mana := VitalBar.new()
	var moves := VitalBar.new()

	func _init() -> void:
		name = "CompactFrame"
		mouse_filter = Control.MOUSE_FILTER_STOP
		for pair: Array in [[hp, &"hp", "HitPoints"], [mana, &"mana", "Mana"], [moves, &"moves", "Moves"]]:
			var bar: VitalBar = pair[0]
			bar.name = pair[2]
			bar.configure_token(pair[1], "")
			bar.show_text = false
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(bar)

	func layout_for(width: float) -> void:
		var pad: float = UnitFrame.PAD
		var inner: float = width - pad * 2.0
		hp.position = Vector2(pad, pad + COMPACT_NAME + 1.0)
		hp.size = Vector2(inner, THIN_HP)
		var half: float = floorf((inner - GAP) * 0.5)
		mana.position = Vector2(pad, hp.position.y + THIN_HP + 2.0)
		mana.size = Vector2(half, THIN_BAR)
		moves.position = Vector2(pad + inner - half, mana.position.y)
		moves.size = Vector2(half, THIN_BAR)
		size = Vector2(width, COMPACT_HEIGHT)
		queue_redraw()

	## The name line's top: the name and the bar stand together in the middle of the card's height.
	func card_top() -> float:
		return roundf((CARD_HEIGHT - COMPACT_NAME - 6.0 - THIN_HP) * 0.5) - 2.0

	func show_member(member: Dictionary, first: bool) -> void:
		GroupFrames.show_pools([hp, mana, moves], member, first)
		UnitFrame.mark_hp(hp, GroupState.pool_word(member, "hp"), CharVitals.number(member.get("hp"), 1.0))
		who = GroupFrames.name_of(member)
		queue_redraw()

	func _draw() -> void:
		draw_style_box(HudStyle.panel(Color(HudStyle.ink(self, &"surface_corner"), HudFade.GROUP_ALPHA), UnitFrame.PAD), Rect2(Vector2.ZERO, size))
		GroupFrames.draw_name_line(self, Rect2(UnitFrame.PAD, UnitFrame.PAD, size.x - UnitFrame.PAD * 2.0, COMPACT_NAME), who, hp, state)
		if pinned:
			GroupFrames.draw_pin(self)
		GroupFrames.draw_peril(self, peril)

## One line of the list: the name and hit points' word; or, with no member, "… and N more".
class MemberLine extends Control:
	## The avatar's state (AvatarState), the status' first item after the name; "" while unknown.
	var state: String = ""
	var member_id: int = 0
	## The member's own colour (GroupState.colour_of()), as on the minimap: an edge down the left side (place_edges()).
	var colour := GroupState.NO_COLOUR
	var pinned: bool = false
	var peril: int = 0
	var who: String = ""
	## Hit points as the full frames read them, kept for the word and its colour; never drawn.
	var hp := VitalBar.new()

	func _init() -> void:
		name = "MemberLine"
		mouse_filter = Control.MOUSE_FILTER_STOP
		hp.name = "HitPoints"
		hp.visible = false
		hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hp)

	func show_member(member: Dictionary, first: bool) -> void:
		GroupFrames.show_pools([hp], member, first)
		UnitFrame.mark_hp(hp, GroupState.pool_word(member, "hp"), CharVitals.number(member.get("hp"), 1.0))
		who = GroupFrames.name_of(member)
		queue_redraw()

	func show_more(count: int) -> void:
		name = "More"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		who = "… and %d more" % count
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(HudStyle.ink(self, &"surface_corner"), HudFade.GROUP_ALPHA))
		var row := Rect2(UnitFrame.PAD, 0.0, size.x - UnitFrame.PAD * 2.0, size.y)
		if member_id <= 0:
			var font: Font = get_theme_default_font()
			var baseline: float = (size.y + font.get_ascent(HudStyle.TINY_SIZE) - font.get_descent(HudStyle.TINY_SIZE)) * 0.5
			draw_string(font, Vector2(row.position.x, baseline), who, HORIZONTAL_ALIGNMENT_LEFT, row.size.x, HudStyle.TINY_SIZE, HudStyle.ink(null, &"text_dim"))
			return
		GroupFrames.draw_name_line(self, row, who, hp, state)
		if pinned:
			GroupFrames.draw_pin(self)
		GroupFrames.draw_peril(self, peril)

## One member as a card across the top (HUD v1, Kind.CARD): a small portrait, the name and hit points' word over a
## segmented hit-point bar. Mana and moves are kept (show_pools()) but not drawn: the card shows health.
class CardFrame extends Control:
	## The avatar's state (AvatarState), the status' first item after the name; "" while unknown.
	var state: String = ""
	var member_id: int = 0
	var colour := GroupState.NO_COLOUR
	var pinned: bool = false
	var peril: int = 0
	var who: String = ""
	var portrait := UnitFrame.Portrait.new()
	var hp := VitalBar.new()
	var mana := VitalBar.new()
	var moves := VitalBar.new()

	func _init() -> void:
		name = "CardFrame"
		mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(portrait)
		for pair: Array in [[hp, &"hp", "HitPoints"], [mana, &"mana", "Mana"], [moves, &"moves", "Moves"]]:
			var bar: VitalBar = pair[0]
			bar.name = pair[2]
			bar.configure_token(pair[1], "")
			bar.show_text = false
			bar.segments = UnitFrame.SEGMENTS
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(bar)
		for hidden: VitalBar in [mana, moves]: hidden.visible = false

	func layout_for(width: float) -> void:
		var pad: float = UnitFrame.PAD
		# A square: the picture is a circle, as wide as the card is high but for its padding.
		portrait.position = Vector2(pad, (CARD_HEIGHT - CARD_PORTRAIT) * 0.5)
		portrait.size = Vector2.ONE * CARD_PORTRAIT
		var left: float = portrait.get_rect().end.x + 8.0
		hp.position = Vector2(left, card_top() + COMPACT_NAME + 6.0)
		hp.size = Vector2(width - left - pad, THIN_HP)
		size = Vector2(width, CARD_HEIGHT)
		queue_redraw()

	## The name line's top: the name and the bar stand together in the middle of the card's height.
	func card_top() -> float:
		return roundf((CARD_HEIGHT - COMPACT_NAME - 6.0 - THIN_HP) * 0.5) - 2.0

	func show_member(member: Dictionary, first: bool) -> void:
		GroupFrames.show_pools([hp, mana, moves], member, first)
		UnitFrame.mark_hp(hp, GroupState.pool_word(member, "hp"), CharVitals.number(member.get("hp"), 1.0))
		who = GroupFrames.name_of(member)
		var race: String = str(member.get("race", ""))
		if race != portrait.race or portrait.texture == null:
			portrait.set_race(race)
		portrait.find_avatar(str(member.get("sex", "")), str(member.get("class", "")), who)
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED:
			queue_redraw()

	func _draw() -> void:
		draw_style_box(HudStyle.panel(Color(HudStyle.ink(self, &"surface_corner"), HudFade.GROUP_ALPHA), UnitFrame.PAD), Rect2(Vector2.ZERO, size))
		var left: float = hp.position.x
		GroupFrames.draw_name_line(self, Rect2(left, card_top() + 2.0, size.x - left - UnitFrame.PAD, COMPACT_NAME), who, hp, state)
		if pinned:
			GroupFrames.draw_pin(self)
		GroupFrames.draw_peril(self, peril)

## One member as a line of the roster (HUD v1, Kind.ROSTER): a small head, the name and hit points' word, a thin bar.
class RosterLine extends MemberLine:
	var head := UnitFrame.Portrait.new()

	func _init() -> void:
		super()
		name = "RosterLine"
		hp.visible = true
		hp.show_text = false
		hp.configure_token(&"hp", "")
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(head)

	func layout_for(width: float) -> void:
		head.position = Vector2(1.0, (ROSTER_HEIGHT - ROSTER_PORTRAIT) * 0.5)
		head.size = Vector2.ONE * ROSTER_PORTRAIT
		hp.position = Vector2(text_left(), LINE_HEIGHT + 4.0)
		hp.size = Vector2(width - text_left() - 2.0, THIN_BAR)
		size = Vector2(width, ROSTER_HEIGHT)
		queue_redraw()

	func show_member(member: Dictionary, first: bool) -> void:
		super(member, first)
		var race: String = str(member.get("race", ""))
		if race != head.race or head.texture == null:
			head.set_race(race)
		head.find_avatar(str(member.get("sex", "")), str(member.get("class", "")), who)

	## Where the name and the bar begin, right of the head.
	func text_left() -> float:
		return ROSTER_PORTRAIT + 6.0

	func _draw() -> void:
		var row := Rect2(text_left(), 2.0, size.x - text_left() - 2.0, LINE_HEIGHT)
		if member_id <= 0:
			return
		GroupFrames.draw_name_line(self, row, who, hp, state)
		if pinned:
			GroupFrames.draw_pin(self)
		GroupFrames.draw_peril(self, peril)

## The roster's head, "GROUP · 20": how many there are, and how many are shown where not all fit.
class RosterHead extends Label:
	func _init() -> void:
		name = "RosterHead"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
		HudStyle.tint(self, &"text_dim")

## One follower's line: a pip for its state, the name and its label, the state's words, the position word when not
## standing, hit points' word, a thin bar.
class FollowerLine extends Control:
	var member_id: int = 0
	## The member's own colour (GroupState.colour_of()), as on the minimap: an edge down the left side (place_edges()).
	var colour := GroupState.NO_COLOUR
	var pinned: bool = false
	## Whether orders go to this one alone.
	var picked: bool = false
	var who: String = ""
	## The label the player gave it, or "".
	var label: String = ""
	## "resting", "sleeping", "dead"; "" while it stands.
	var stance: String = ""
	## FollowersState's word: following, refusing, lost, left, dead.
	var state: String = FollowersState.FOLLOWING
	## What the line says of the state: "refused", "refused ×2", "×2", "lost", "left", "dead", or "".
	var status: String = ""
	## "not grouped" for a follower that is not in the group, else "".
	var note: String = ""
	## Whether it is a member of the group.
	var grouped: bool = true
	## Out of the player's room: the line is dimmed, but for the state's words.
	var away: bool = false
	## Its follower just refused an order.
	var flashing: bool = false
	var peril: int = 0
	## Where it went when it left the room ("fled east"), said in the state's place; "" for nothing.
	var went: String = ""
	var hp := VitalBar.new()

	func _init() -> void:
		name = "FollowerLine"
		mouse_filter = Control.MOUSE_FILTER_STOP
		hp.name = "HitPoints"
		hp.configure_token(&"hp", "")
		hp.show_text = false
		hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hp)

	func layout_for(width: float) -> void:
		hp.position = Vector2(UnitFrame.PAD, 1.0 + FOLLOWER_TEXT + 1.0)
		hp.size = Vector2(width - UnitFrame.PAD * 2.0, FOLLOWER_BAR)
		size = Vector2(width, FOLLOWER_HEIGHT)
		queue_redraw()

	## `entry` is FollowersState's; `label_word` the label the follower answers to.
	func show_follower(entry: Dictionary, label_word: String, first: bool) -> void:
		var member: Dictionary = entry["member"]
		var said: String = GroupState.pool_word(member, "hp")
		var fraction: float = GroupFrames.follower_fraction(member)
		hp.set_state(fraction, said.capitalize(), "", fraction >= 0.0 and GroupFrames.pool_figures(member, "hp").is_empty(), "")
		if first:
			hp.settle()
		UnitFrame.mark_hp(hp, said, CharVitals.number(member.get("hp"), 1.0))
		who = GroupFrames.follower_name(member)
		label = label_word
		var position_word: String = str(member.get("position", "")).to_lower()
		stance = "" if position_word in ["", "standing", "fighting"] else position_word
		state = str(entry["state"])
		grouped = bool(entry["grouped"])
		note = "" if grouped else UNGROUPED_TEXT
		away = FollowersState.bound(entry) and not bool(entry["here"])
		status = GroupFrames.status_of(entry)
		# Nothing is known of the hit points of one that is not in the group: no bar.
		hp.visible = grouped or fraction >= 0.0
		hp.modulate.a = AWAY_ALPHA if away else 1.0
		tooltip_text = ""
		queue_redraw()

	## The name as the line writes it: "Mother eagle · one".
	func text() -> String:
		return who if label.is_empty() else "%s · %s" % [who, label]

	## The colour of the state: of its pip, and of its words.
	func state_colour() -> Color:
		match state:
			FollowersState.REFUSING:
				return HudStyle.ink(self, &"warning")
			FollowersState.LOST:
				return HudStyle.ink(self, LOST_TOKEN)
			FollowersState.LEFT, FollowersState.DEAD:
				return HudStyle.ink(self, GONE_TOKEN)
		return HudStyle.ink(self, &"warning" if not status.is_empty() else FOLLOWING_TOKEN)

	func _draw() -> void:
		draw_style_box(HudStyle.panel(Color(HudStyle.ink(self, &"surface_corner"), HudFade.GROUP_ALPHA), UnitFrame.PAD), Rect2(Vector2.ZERO, size))
		if flashing or picked:
			draw_style_box(HudStyle.panel(HudStyle.ground(self, &"partial" if flashing else &"accent", HudStyle.FLASH_ALPHA if flashing else HudStyle.PICKED_ALPHA), UnitFrame.PAD), Rect2(Vector2.ZERO, size))
		# The line dims its own words out of the room, never itself: the colour stays whole.
		GroupFrames.draw_colour(self, colour, peril)
		var left: float = UnitFrame.PAD
		if picked:
			# Beside the member's own colour, where it has one.
			var edge: float = GroupFrames.colour_rect(size, peril).end.x + 1.0 if colour.a > 0.0 else 0.0
			draw_rect(Rect2(edge, 2.0, PICKED_MARK, size.y - 4.0), HudStyle.ink(self, &"title"))
			left += edge
			left += PICKED_MARK
		var font: Font = get_theme_default_font()
		var baseline: float = 1.0 + (FOLLOWER_TEXT + font.get_ascent(HudStyle.SMALL_SIZE) - font.get_descent(HudStyle.SMALL_SIZE)) * 0.5
		var right: float = size.x - UnitFrame.PAD
		var dim: float = AWAY_ALPHA if away else 1.0
		# The pip: filled for a member of the group, a ring for one that is not.
		var centre := Vector2(left + PIP, 1.0 + FOLLOWER_TEXT * 0.5 + 0.5)
		if grouped:
			draw_circle(centre, PIP, state_colour())
		else:
			draw_arc(centre, PIP - 0.5, 0.0, TAU, 16, state_colour(), 1.0, true)
		left += PIP * 2.0 + 4.0
		# From the right: hit points' word, how it lies, what state it is in, and that it is not in the group. The
		# state's words are never dimmed.
		var said: String = hp.word.to_lower() if hp.known else ""
		var lying: String = "" if stance == status else stance
		for part: Array in [[said, Color(HudStyle.ink(null, &"danger") if hp.danger or hp.dying else HudStyle.ink(null, &"text_dim"), dim)], [lying, Color(HudStyle.ink(null, &"text_dim"), dim)],
				[status, state_colour()], [note, HudStyle.ink(null, &"text_dim")]]:
			var words: String = part[0]
			if words.is_empty():
				continue
			var width: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE).x
			draw_string(font, Vector2(right - width, baseline), words, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, part[1])
			right -= width + 6.0
		# From the left: the name, cut where it must be, and the label after it, whole.
		var tail: String = "" if label.is_empty() else " · " + label
		var tail_width: float = font.get_string_size(tail, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x if not tail.is_empty() else 0.0
		var shown: String = UnitFrame.fitted(font, who, maxf(right - left - tail_width, 12.0))
		draw_string(font, Vector2(left, baseline), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE,
			Color(HudStyle.ink(null, &"title") if picked else HudStyle.ink(null, &"text"), dim))
		if not tail.is_empty():
			var at: float = left + font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x
			draw_string(font, Vector2(at, baseline), tail, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE, Color(HudStyle.ink(null, &"title"), dim))
		if pinned:
			GroupFrames.draw_pin(self)
		GroupFrames.draw_peril(self, peril)

## The followers' block: its title, and under it the lines. A click on it beside the lines goes back to all.
class FollowerBlock extends Control:
	var title: String = FOLLOWERS_TITLE
	## Said after the title in the lost followers' colour: "all lost", or "".
	var warning: String = ""

	func _init() -> void:
		name = "Followers"
		mouse_filter = Control.MOUSE_FILTER_STOP
		visible = false

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var baseline: float = (FOLLOWER_HEAD + font.get_ascent(HudStyle.TINY_SIZE) - font.get_descent(HudStyle.TINY_SIZE)) * 0.5
		draw_string_outline(font, Vector2(UnitFrame.PAD, baseline), title, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, 3,
			HudStyle.ink(self, &"shadow"))
		draw_string(font, Vector2(UnitFrame.PAD, baseline), title, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, HudStyle.ink(self, &"text_dim"))
		if not warning.is_empty():
			var at: float = UnitFrame.PAD + font.get_string_size(title + " · ", HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE).x
			draw_string_outline(font, Vector2(at, baseline), warning, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, 3, HudStyle.ink(self, &"shadow"))
			draw_string(font, Vector2(at, baseline), warning, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, HudStyle.ink(self, LOST_TOKEN))

var prefs: ProfileGroupFramesScript = ProfileGroupFramesScript.new()
## HUD v1: across the top, cards or a roster (see CARD_WIDTH); false keeps the column under the player's frame.
var across: bool = false
var roster_head: RosterHead
var state: GroupState
## The followers as one list, and the state of each (the group's `following`).
var followers: FollowersState
## The fight, for picking a member's figure in the room; null for none (a click then does nothing).
var targets: TargetState
## The avatars' states (AvatarState, FEAT.477), each member's the first status after its name; null shows none.
var avatar: AvatarState
## MUME's id for the player's room from MMapper's position, 0 while unknown. The "you" member's own
## `mapid` comes first where MUME sent it (own_room()).
var player_room: int = 0
## The width of the column (the player's frame's), the player's left block, and how far down it
## may reach, from its own top.
var column_width: float = 246.0
var player_side: float = UnitFrame.PORTRAIT_MIN
var room_below: float = 600.0
## What stands in the column now, by member id, and the kind each is drawn as.
var items: Dictionary[int, Control] = {}
var kinds: Dictionary[int, int] = {}
## The member ids in the order they stand, and how many were left out for want of room.
var shown: Array[int] = []
var left_out: int = 0
var more: MemberLine
## The followers' block, their lines by member id, the ids in the order they stand, and how many have no line for
## want of room (the title counts them).
var followers_block := FollowerBlock.new()
var follower_items: Dictionary[int, FollowerLine] = {}
var follower_shown: Array[int] = []
var followers_left_out: int = 0
## The follower orders go to, by its id in FollowersState (a member's id, or a negative one for a follower not in
## the group); 0 for all of them.
var picked: int = 0
## Follower id -> until when its line flashes (it refused an order), by the followers' clock.
var flash_until: Dictionary[int, float] = {}
## When the block next changes by itself (a fresh refusal ending, a line fading, a flash); INF for never.
var _due: float = INF
## Member id -> the words of where they went, over their frame (TODO 12.3).
var notes: Dictionary[int, Label] = {}
## Member id -> the words of who leads, is followed or protected, over their frame (TODO 12.9).
var tags: Dictionary[int, Label] = {}
## Sends a command to MUME and says whether it went (the explorer's send_to_mume); the menu's offers go through it.
var send: Callable
## What the open menu offers of following and protecting, in the order of its ids from MENU_BOND.
var menu_offers: Array[Dictionary] = []
## The members' own colours over their frames, by id (place_edges()): undimmed, as the notes are.
var edges: Dictionary[int, ColorRect] = {}
## Whether an edge is pulsing: the frames are drawn every frame meanwhile.
var _pulsing: bool = false
## What of room_below is the members' frames', once the followers' block has its own.
var players_room: float = 600.0
var _chars: RoomChars
var menu := PopupMenu.new()
## Whose menu is open: a member's id, or 0 for the player's frame (every member, to show or hide).
var menu_for: int = 0
var menu_names: PackedStringArray = []

func _init() -> void:
	name = "GroupFrames"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	prefs.name = "ProfileGroupFrames"
	add_child(prefs)
	add_child(followers_block)
	followers_block.gui_input.connect(on_block_input)
	menu.name = "GroupMenu"
	add_child(menu)
	menu.id_pressed.connect(on_menu)
	prefs.changed.connect(refresh)
	set_process(false)

## Follows `group`, and MMapper's position on `router` for where the player is.
func watch(group: GroupState, router: PackageRouter = null) -> void:
	state = group
	followers = group.following
	followers.changed.connect(refresh)
	followers.reply.connect(on_reply)
	group.member_joined.connect(func(_id: int, _member: Dictionary) -> void: refresh())
	group.member_updated.connect(func(_id: int, _member: Dictionary, _changed: PackedStringArray) -> void: refresh())
	group.member_left.connect(func(_id: int, _member: Dictionary) -> void: refresh())
	group.group_reset.connect(refresh)
	group.departure_changed.connect(func(_id: int) -> void: refresh())
	if router != null:
		router.on_position(func(payload: Dictionary) -> void:
			set_player_room(maxi(MumeLink.server_id(payload), 0)))
	refresh()

## Member `id`'s state for its frame (AvatarState.member()), "" without an owner.
func avatar_state_of(id: int) -> String:
	return avatar.member(id) if avatar != null else ""

## Takes in the avatars' states: their changes (a death seen, a hold run out) refresh the frames.
func bind_avatar(source: AvatarState) -> void:
	avatar = source
	source.changed.connect(refresh)
	refresh()

## The profile's choices of who is pinned and who hidden, saved through `store`.
func open_profile(store: ProfileStore, profile: Dictionary) -> void:
	prefs.open(store, profile)

## Takes in the fight, whose pick a left click on a frame sets.
func bind_fight(source: TargetState) -> void:
	targets = source
	watch_room()
	refresh()

## Follows the room's characters, whenever the fight has them: which follower is ridden, and a label that only
## Room.Chars carries, change with them.
func watch_room() -> void:
	var chars: RoomChars = targets.chars if targets != null else null
	if chars == _chars:
		return
	if _chars != null and is_instance_valid(_chars) and _chars.occupants_reset.is_connected(refresh):
		_chars.occupants_reset.disconnect(refresh)
		_chars.occupant_added.disconnect(on_room_changed)
		_chars.occupant_removed.disconnect(on_room_changed)
		_chars.occupant_updated.disconnect(on_room_updated)
	_chars = chars
	if _chars != null:
		_chars.occupants_reset.connect(refresh)
		_chars.occupant_added.connect(on_room_changed)
		_chars.occupant_removed.connect(on_room_changed)
		_chars.occupant_updated.connect(on_room_updated)

func on_room_changed(_id: int, _mob: Dictionary) -> void:
	if followers_block.visible or has_followers():
		refresh()

func on_room_updated(_id: int, _mob: Dictionary, changed: PackedStringArray) -> void:
	if has_followers() and ("labels" in changed or RoomChars.mount_changed(changed)):
		refresh()
	elif avatar != null and not shown.is_empty() and ("fighting" in changed or "position" in changed
			or RoomChars.mount_changed(changed)):
		# A member's fight or mount that Room.Chars shows and the group's word does not (AvatarState.member_engaged(),
		# member_mounted()).
		refresh()

func has_followers() -> bool:
	return followers != null and not followers.list().is_empty()

func set_player_room(id: int) -> void:
	if id != player_room:
		player_room = id
		if followers != null:
			followers.set_player_room(id)
		refresh()

## Only while something is due by itself: a fresh refusal ending, a line fading out, a flash, where a member
## went no longer said; or while an edge pulses.
## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.group_frames")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.group_frames")

func process_frame_work(_delta: float) -> void:
	if _pulsing:
		for item: Control in items.values() + follower_items.values():
			if int(item.get("peril")) >= 2:
				item.queue_redraw()
	if followers == null or followers.now() < _due:
		return
	followers.tick()
	refresh()

## MUME's answer to an order: the lines of those that refused flash.
func on_reply(answer: Dictionary) -> void:
	if str(answer.get("result", "")) != "failed":
		return
	for id: Variant in answer.get("ids", []):
		flash_until[int(id)] = followers.now() + FLASH_SECONDS
	refresh()

## What a follower's line says of its state: "dead", "left", "lost", "refused" fresh from a refusal (with the count
## from the second on), the count of its recent refusals alone after that, or "".
static func status_of(entry: Dictionary) -> String:
	var said: String = str(entry.get("state", ""))
	if said in [FollowersState.DEAD, FollowersState.LEFT, FollowersState.LOST]:
		return said
	var count: int = int(entry.get("refusals", 0))
	if bool(entry.get("refused", false)):
		return REFUSED_TEXT if count < 2 else "%s %s" % [REFUSED_TEXT, COUNT_TEXT % count]
	return COUNT_TEXT % count if count > 0 else ""

## Where the column stands: at `at`, `width` wide, down to `bottom` at most; `side` is the player's
## left block, which a full member frame's is a share of.
func place(at: Vector2, width: float, bottom: float, side: float) -> void:
	position = at
	column_width = width
	room_below = maxf(bottom - at.y, 0.0)
	player_side = side
	refresh()

# -- What a member shows ---------------------------------------------------------------

static func name_of(member: Dictionary) -> String:
	var given: String = RoomChars.bare_name(member)
	return given if not given.is_empty() else "someone"

## A pool's fill 0..1 from the member's figures, or the middle of its word's range, or -1.
static func pool_fraction(member: Dictionary, pool: String) -> float:
	var current: float = CharVitals.number(member.get(pool), -INF)
	var maximum: float = CharVitals.number(member.get("max" + pool), -1.0)
	if current > -INF and maximum > 0.0:
		return clampf(current / maximum, 0.0, 1.0)
	var said: String = str(member.get(pool + "-string", "")).to_lower()
	if said.is_empty():
		return -1.0
	return CharVitals.share_of_word(pool, said, maximum)

static func pool_figures(member: Dictionary, pool: String) -> String:
	var current: float = CharVitals.number(member.get(pool), -INF)
	var maximum: float = CharVitals.number(member.get("max" + pool), -1.0)
	if current == -INF or maximum <= 0.0:
		return ""
	return "%d/%d" % [roundi(current), roundi(maximum)]

## The member's hit points, mana and moves on `bars`, in that order, as the player's frame shows its
## own; no tooltip. A first showing fills at once.
static func show_pools(bars: Array, member: Dictionary, first: bool) -> void:
	var pools: PackedStringArray = ["hp", "mana", "mp"]
	for index: int in range(bars.size()):
		var bar: VitalBar = bars[index]
		var pool: String = pools[index]
		var fraction: float = pool_fraction(member, pool)
		var figures: String = pool_figures(member, pool)
		bar.set_state(fraction, GroupState.pool_word(member, pool).capitalize(), figures, figures.is_empty() and fraction >= 0.0, "")
		if first:
			bar.settle()

## The name on the left, the avatar's state after it (AvatarState, FEAT.477: the status' first item, in its colour,
## UnitFrame.draw_state()) and hit points' word on the right, in small type: the word in the danger colour at "bad" and
## worse.
static func draw_name_line(on: Control, row: Rect2, who: String, hp: VitalBar, state_word: String = "") -> void:
	var font: Font = on.get_theme_default_font()
	var baseline: float = row.position.y + (row.size.y + font.get_ascent(HudStyle.SMALL_SIZE) - font.get_descent(HudStyle.SMALL_SIZE)) * 0.5
	var said: String = hp.word.to_lower() if hp.known else ""
	var word_width: float = font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE).x if not said.is_empty() else 0.0
	var room: float = row.size.x - (word_width + 6.0 if word_width > 0.0 else 0.0)
	var lead: float = UnitFrame.state_lead(on, state_word)
	var shown: String = UnitFrame.fitted(font, who, maxf(room - lead, 0.0))
	on.draw_string(font, Vector2(row.position.x, baseline), shown, HORIZONTAL_ALIGNMENT_LEFT, room,
		HudStyle.SMALL_SIZE, HudStyle.ink(on, &"text"))
	if lead > 0.0:
		var name_width: float = font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x
		UnitFrame.draw_state(on, Vector2(row.position.x + name_width + UnitFrame.STATE_GAP, baseline), state_word)
	if not said.is_empty():
		var colour: Color = HudStyle.ink(on, &"danger") if hp.danger or hp.dying else HudStyle.ink(on, &"text_dim")
		on.draw_string(font, Vector2(row.position.x, baseline), said, HORIZONTAL_ALIGNMENT_RIGHT, row.size.x, HudStyle.TINY_SIZE, colour)

## The edge of one close to death (GroupState.danger_rank()): a thin steady line at "bad", a wider one pulsing at
## "awful" and "dying".
static func draw_peril(on: Control, rank: int) -> void:
	if rank <= 0:
		return
	var worse: bool = rank >= 2
	var strength: float = 1.0
	if worse:
		strength = lerpf(PERIL_LEAST, 1.0, absf(sin(Time.get_ticks_msec() / 1000.0 * PI * PERIL_BEAT)))
	var width: float = PERIL_EDGE_WORSE if worse else PERIL_EDGE
	on.draw_rect(Rect2(Vector2.ONE * width * 0.5, on.size - Vector2.ONE * width), Color(HudStyle.ink(on, &"danger"), strength), false, width)

## Where the member's own colour stands on a frame or line of `extent`: a thin edge down the left side, inside the
## danger edge where there is one (`peril`, GroupState.danger_rank()), which is never covered.
static func colour_rect(extent: Vector2, peril: int) -> Rect2:
	var inset: float = 0.0 if peril <= 0 else (PERIL_EDGE_WORSE if peril >= 2 else PERIL_EDGE)
	return Rect2(inset, maxf(1.0, inset), COLOUR_EDGE, extent.y - maxf(1.0, inset) * 2.0)

## The member's own colour on a follower's line; nothing for NO_COLOUR.
static func draw_colour(on: Control, colour: Color, peril: int) -> void:
	if colour.a > 0.0:
		on.draw_rect(colour_rect(on.size, peril), colour)

## A pinned member's mark: a small corner in the title colour, top right.
static func draw_pin(on: Control) -> void:
	var corner := Vector2(on.size.x - 2.0, 2.0)
	on.draw_colored_polygon(PackedVector2Array([corner, corner + Vector2(-6.0, 0.0), corner + Vector2(0.0, 6.0)]), HudStyle.ink(on, &"accent"))

# -- Who stands in the column -----------------------------------------------------------

## The members other than the player, in the group's order, each with its id.
func others() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if state == null:
		return list
	for id: int in state.members:
		var member: Dictionary = state.members[id]
		if GroupState.is_you(member):
			continue
		list.append(member)
	return list

## MUME's id for the player's room: the "you" member's `mapid`, else MMapper's position, else 0.
func own_room() -> int:
	return followers.own_room() if followers != null else player_room

## Whether `member` is in the player's room, as far as is known (GroupState.in_room()).
func in_room(member: Dictionary) -> bool:
	return state == null or state.in_room(member)

## The followers the player was seen riding (Room.Chars links the figure to the player): mounts, which take no
## orders when they are led either. Kept while the follower is listed.
var _ridden: Dictionary[int, bool] = {}

## The followers still bound, as members (the group's own, or in a member's shape), in FollowersState's order.
func bound_followers() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if followers != null:
		for entry: Dictionary in followers.list():
			if FollowersState.bound(entry):
				list.append(entry["member"])
	return list

## The label FollowersState has for a follower: the group's own, else the package's; "".
func known_label(member: Dictionary) -> String:
	var entry: Dictionary = followers.entry(int(member.get("id", 0))) if followers != null else {}
	return str(entry["label"]) if not entry.is_empty() else GroupState.label_word(member)

func choice_of(member: Dictionary) -> String:
	return prefs.choice(name_of(member))

## A follower's name as its line writes it: without the article, its first letter a capital ("Mother eagle").
static func follower_name(member: Dictionary) -> String:
	var given: String = name_of(member)
	return given.substr(0, 1).to_upper() + given.substr(1)

## A follower's hit points 0..1: its figures, or the bare figure as the percentage MUME gives of a creature, or
## the middle of its word's range, or -1.
static func follower_fraction(member: Dictionary) -> float:
	var current: float = CharVitals.number(member.get("hp"), -INF)
	var maximum: float = CharVitals.number(member.get("maxhp"), -1.0)
	if current > -INF and maximum <= 0.0 and current >= 0.0 and current <= 100.0:
		return current / 100.0
	return pool_fraction(member, "hp")

# -- The followers ------------------------------------------------------------------------------

## Which figure of the room each member and follower is: GroupState.figures(), the one place that says so, over
## the room's characters the fight has. Empty with no group or no room.
func figures() -> Dictionary[int, Dictionary]:
	if state == null or targets == null or targets.chars == null:
		return {}
	return state.figures(targets.chars)

## What is known of the figure of `member` (figures()): its `occupant`, how it was found, whether it is certain.
func figure_of(member: Dictionary) -> Dictionary:
	return figures().get(int(member.get("id", 0)), {"occupant": -1, "by": "", "certain": false, "ambiguous": false, "candidates": [], "follower": false})

## The Room.Chars id of a follower's figure, or -1 while it is not in the room or which creature it is is not
## known: nothing is guessed between a follower and a wild creature of its name.
func follower_occupant(member: Dictionary) -> int:
	return int(figure_of(member)["occupant"])

## Whether a follower's figure is known to be one of the player's own: it has one (follower_occupant()), though
## among several followers of one name it may not be known which of them it is.
func figure_is_ours(member: Dictionary) -> bool:
	return follower_occupant(member) >= 0

## The Room.Chars id of the one figure that can only be this follower, or -1: the one carrying its label, or the
## only creature of its name here while it is the only follower of that name here. `group <keyword>` goes by this
## and never by a count along the room: said to a creature already in the group it might take it out again.
func certain_occupant(member: Dictionary) -> int:
	var figure: Dictionary = figure_of(member)
	return int(figure["occupant"]) if bool(figure["certain"]) else -1

## The label a follower answers to in `order <label> ...`: the group's own, else the one Room.Chars carries for
## the figure that can only be it; "" for none.
func follower_label(member: Dictionary) -> String:
	var said: String = known_label(member)
	if not said.is_empty():
		return said
	var occupant: int = certain_occupant(member)
	if occupant < 0:
		return ""
	var words: PackedStringArray = GroupState.room_labels(targets.chars.occupants[occupant])
	return words[0] if not words.is_empty() else ""

## The follower the player rides, by its id, or 0: the one whose figure Room.Chars links to the player.
func ridden_member() -> int:
	if targets == null or targets.chars == null or followers == null:
		return 0
	var mount: int = targets.chars.own_mount()
	if mount < 0:
		return 0
	var id: int = state.whose_figure(targets.chars, mount) if state != null else 0
	return id if FollowersState.bound(followers.entry(id)) else 0

## The followers an order reaches: every one still bound that takes orders (FollowersState.takes_orders(): a
## charmed or summoned creature, never a mount, ridden or led), hidden lines included; those not in the group too
## (`order followers ...` goes to every follower). The block's own lines may still list a led horse.
func orderable() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if followers == null:
		return list
	var ridden: int = ridden_member()
	if ridden != 0:
		_ridden[ridden] = true
	var listed: Dictionary[int, bool] = {}
	for entry: Dictionary in followers.list():
		var id: int = int(entry["id"])
		listed[id] = true
		# A follower the player rode is the player's mount when it is led too, package or no package.
		if FollowersState.takes_orders(entry) and not _ridden.has(id):
			list.append(entry["member"])
	for id: int in _ridden.keys():
		if not listed.has(id):
			_ridden.erase(id)
	return list

## The followers that have a line, pinned first, then in FollowersState's order; hidden ones and the ridden mount
## not. One that left or died keeps its line while it fades.
func follower_order() -> Array[int]:
	var pinned: Array[int] = []
	var auto: Array[int] = []
	if followers == null:
		return pinned
	var ridden: int = ridden_member()
	for entry: Dictionary in followers.list():
		var id: int = int(entry["id"])
		if id == ridden:
			continue
		match choice_of(entry["member"]):
			ProfileGroupFramesScript.PINNED:
				pinned.append(id)
			ProfileGroupFramesScript.AUTO:
				auto.append(id)
	return pinned + auto

## The follower orders go to, or an empty dictionary for all.
func picked_member() -> Dictionary:
	var entry: Dictionary = followers.entry(picked) if picked != 0 and followers != null else {}
	return entry["member"] if FollowersState.bound(entry) else {}

## Orders go to follower `id` alone, or with 0 to all again.
func set_picked(id: int) -> void:
	if id == picked:
		return
	picked = id
	for other: int in follower_items:
		follower_items[other].picked = other == picked
		follower_items[other].queue_redraw()
	follower_picked.emit(picked)

## From all to the first follower's line, on to the next, and after the last back to all.
func next_follower() -> void:
	var ids: Array[int] = []
	for id: int in follower_order():
		if FollowersState.bound(followers.entry(id)):
			ids.append(id)
	var at: int = ids.find(picked)
	set_picked(ids[at + 1] if at + 1 < ids.size() else 0)

## How many of `count` followers get a line in the room the column has.
func follower_rows(count: int) -> int:
	if count <= 0:
		return 0
	return clampi(int(floorf((room_below - FOLLOWER_HEAD + FOLLOWER_GAP) / (FOLLOWER_HEIGHT + FOLLOWER_GAP))), 0, count)

static func block_height(rows: int) -> float:
	return FOLLOWER_HEAD + rows * FOLLOWER_HEIGHT + maxi(rows - 1, 0) * FOLLOWER_GAP

## Lays the followers' block out from `top` down; returns where it ends.
func place_followers(ids: Array[int], rows: int, top: float) -> float:
	follower_shown.clear()
	followers_left_out = ids.size() - rows
	var at_now: float = followers.now() if followers != null else 0.0
	# A follower taken into the group, or out of it, has another id: its line and the pick go with it.
	for id: int in follower_items.keys():
		var to: int = followers.current_id(id)
		if to != id and not ids.has(id) and ids.has(to) and not follower_items.has(to):
			follower_items[to] = follower_items[id]
			follower_items[to].member_id = to
			follower_items.erase(id)
			if flash_until.has(id):
				flash_until[to] = flash_until[id]
	if picked != 0 and (not ids.has(picked) or picked_member().is_empty()):
		var to: int = followers.current_id(picked) if followers != null else picked
		set_picked(to if to != picked and ids.has(to) and FollowersState.bound(followers.entry(to)) else 0)
	for id: int in flash_until.keys():
		if flash_until[id] <= at_now or not ids.has(id):
			flash_until.erase(id)
	var keep: Dictionary[int, bool] = {}
	var y: float = FOLLOWER_HEAD
	for index: int in range(rows):
		var id: int = ids[index]
		var entry: Dictionary = followers.entry(id)
		var member: Dictionary = entry["member"]
		var line: FollowerLine = follower_items.get(id)
		var first: bool = line == null
		if first:
			line = FollowerLine.new()
			line.member_id = id
			line.gui_input.connect(on_follower_input.bind(line))
			followers_block.add_child(line)
			follower_items[id] = line
		keep[id] = true
		follower_shown.append(id)
		line.position = Vector2(0.0, y)
		line.layout_for(column_width)
		line.pinned = choice_of(member) == ProfileGroupFramesScript.PINNED
		line.picked = id == picked
		line.colour = state.colour_of(id) if state != null else GroupState.NO_COLOUR
		line.flashing = flash_until.has(id)
		line.peril = GroupState.danger_rank(member) if FollowersState.bound(entry) else 0
		line.show_follower(entry, follower_label(member), first)
		# Where it went, in the place of "lost": the same fact, with the way.
		line.went = state.departure_words(id) if state != null else ""
		if not line.went.is_empty() and line.status in ["", FollowersState.LOST]:
			line.status = line.went
		# Out of the room the line dims itself, but for the state's words (FollowerLine.away); one that left or died fades.
		var gone: bool = str(entry["state"]) == FollowersState.DEAD or str(member.get("position", "")).to_lower() == "dead"
		line.modulate = Color(Color(HudStyle.ink(self, GONE_TOKEN).darkened(0.25), 1.0) if gone else HudStyle.fade(1.0), float(entry["fade"]))
		y += FOLLOWER_HEIGHT + FOLLOWER_GAP
	for id: int in follower_items.keys():
		if not keep.has(id):
			follower_items[id].queue_free()
			follower_items.erase(id)
	followers_block.visible = not ids.is_empty()
	_due = INF
	if followers != null:
		_due = followers.next_change_at()
		for id: int in flash_until:
			_due = minf(_due, flash_until[id])
	set_process(_due < INF)
	if ids.is_empty():
		return top
	var at: float = top + (GAP * 2.0 if top > 0.0 else 0.0)
	followers_block.title = FOLLOWERS_TITLE if followers_left_out <= 0 else "%s · %d more" % [FOLLOWERS_TITLE, followers_left_out]
	followers_block.warning = ALL_LOST_TEXT if followers.all_lost() else ""
	followers_block.position = Vector2(0.0, at)
	followers_block.size = Vector2(column_width, block_height(rows))
	followers_block.queue_redraw()
	return at + block_height(rows)

## The members to show, pinned first, then auto ones in the group's order; hidden ones left out, and the
## creatures, which have the followers' block.
func order() -> Array[int]:
	var pinned: Array[int] = []
	var auto: Array[int] = []
	for member: Dictionary in others():
		if GroupState.is_npc(member):
			continue
		var id: int = int(member.get("id", 0))
		match choice_of(member):
			ProfileGroupFramesScript.PINNED:
				pinned.append(id)
			ProfileGroupFramesScript.AUTO:
				auto.append(id)
	return pinned + auto

static func height_of(kind: int) -> float:
	match kind:
		Kind.FULL:
			return FULL_HEIGHT
		Kind.COMPACT:
			return COMPACT_HEIGHT
	return LINE_HEIGHT

## How tall `plan` ([[id, kind], ...]) stands: a gap between frames, none between list lines.
static func plan_height(plan: Array) -> float:
	var total: float = 0.0
	var last: int = -1
	for entry: Array in plan:
		var kind: int = entry[1]
		if last >= 0 and not (last in [Kind.LINE, Kind.MORE] and kind in [Kind.LINE, Kind.MORE]):
			total += GAP
		total += height_of(kind)
		last = kind
	return total

## The tier the count calls for: [[id, kind], ...], `tier` the kind of the auto members.
func plan_for(ids: Array[int], tier: int) -> Array:
	var plan: Array = []
	var pinned_frames: int = 0
	for id: int in ids:
		var kind: int = tier
		if tier == Kind.LINE and pinned_frames < COMPACT_MOST and choice_of(state.members[id]) == ProfileGroupFramesScript.PINNED:
			kind = Kind.COMPACT
			pinned_frames += 1
		plan.append([id, kind])
	return plan

## What stands in the column: the tier by how many are shown, a tier down where it would not fit,
## and past the list's room the rest counted.
func plan() -> Array:
	var ids: Array[int] = order()
	left_out = 0
	if ids.is_empty():
		return []
	var tier: int = Kind.FULL if ids.size() <= FULL_MOST else (Kind.COMPACT if ids.size() <= COMPACT_MOST else Kind.LINE)
	var chosen: Array = plan_for(ids, tier)
	while tier != Kind.LINE and plan_height(chosen) > players_room:
		tier += 1
		chosen = plan_for(ids, tier)
	while not chosen.is_empty() and plan_height(chosen + ([[0, Kind.MORE]] if left_out > 0 else [])) > players_room:
		chosen.pop_back()
		left_out += 1
	return chosen

func refresh() -> void:
	if across:
		refresh_across()
		return
	watch_room()
	# The followers' block has its room first: a line each is little, and the members' frames step down a tier.
	var following: Array[int] = follower_order()
	var rows: int = follower_rows(following.size())
	players_room = room_below - (block_height(rows) + GAP * 2.0 if not following.is_empty() else 0.0)
	var chosen: Array = plan() if state != null else []
	var keep: Dictionary[int, bool] = {}
	shown.clear()
	var y: float = 0.0
	var last: int = -1
	for entry: Array in chosen:
		var id: int = entry[0]
		var kind: int = entry[1]
		var member: Dictionary = state.members[id]
		var first: bool = not items.has(id) or kinds.get(id, -1) != kind
		if first and items.has(id):
			items[id].queue_free()
			items.erase(id)
		if first:
			items[id] = make_item(kind, id)
			kinds[id] = kind
		var item: Control = items[id]
		keep[id] = true
		shown.append(id)
		if last >= 0 and not (last == Kind.LINE and kind == Kind.LINE):
			y += GAP
		place_item(item, kind, y)
		item.set("pinned", choice_of(member) == ProfileGroupFramesScript.PINNED)
		item.set("peril", GroupState.danger_rank(member))
		item.set("colour", state.colour_of(id))
		item.set("state", avatar_state_of(id))
		item.call("show_member", member, first)
		var tint: Color = Color(HudStyle.ink(self, GONE_TOKEN).darkened(0.25), 1.0) if str(member.get("position", "")).to_lower() == "dead" else HudStyle.fade(1.0)
		item.modulate = Color(tint, 1.0 if in_room(member) else AWAY_ALPHA)
		item.queue_redraw()
		y += height_of(kind)
		last = kind
	for id: int in items.keys():
		if not keep.has(id):
			items[id].queue_free()
			items.erase(id)
			kinds.erase(id)
	if left_out > 0:
		if more == null:
			more = MemberLine.new()
			add_child(more)
		more.show_more(left_out)
		if last >= 0 and last != Kind.LINE:
			y += GAP
		more.position = Vector2(0.0, y)
		more.size = Vector2(column_width, LINE_HEIGHT)
		y += LINE_HEIGHT
	elif more != null:
		more.queue_free()
		more = null
	y = place_followers(following, rows, y)
	size = Vector2(column_width, y)
	place_notes()
	place_tags()
	place_edges()
	# What changes by itself: the followers' own (place_followers()), where a member went ending, a pulsing edge.
	_pulsing = false
	for item: Control in items.values() + follower_items.values():
		_pulsing = _pulsing or int(item.get("peril")) >= 2
	if state != null:
		_due = minf(_due, state.departures_due())
	set_process(_due < INF or _pulsing)

## How many cards stand side by side in the band's width.
func cards_fit() -> int:
	return maxi(int(floorf((column_width + CARD_GAP) / (CARD_WIDTH + CARD_GAP))), 0)

## The roster's grid for `count` members: [columns, rows a column], rows at most ROSTER_ROWS and what room_below
## holds under the head, columns at most what the width holds.
func roster_grid(count: int) -> Vector2i:
	var rows: int = clampi(int(floorf((room_below - ROSTER_HEAD) / ROSTER_HEIGHT)), 1, ROSTER_ROWS)
	var columns_most: int = maxi(int(floorf((column_width + ROSTER_GAP) / (ROSTER_WIDTH + ROSTER_GAP))), 1)
	var columns: int = clampi(ceili(float(count) / rows), 1, columns_most)
	return Vector2i(columns, rows)

## The HUD v1 band across the top (see `across`): cards in a row while they fit, else the roster's columns.
func refresh_across() -> void:
	watch_room()
	var ids: Array[int] = order() if state != null else ([] as Array[int])
	var keep: Dictionary[int, bool] = {}
	shown.clear()
	left_out = 0
	# A place narrower than one roster column (the frame and the minimap close together on a narrow screen): the head's
	# "GROUP · N" alone, clipped to the place, nothing past the minimap's left edge.
	var narrow: bool = column_width < ROSTER_WIDTH
	var cards: bool = not narrow and ids.size() <= cards_fit()
	var kind: int = Kind.CARD if cards else Kind.ROSTER
	var grid: Vector2i = roster_grid(ids.size())
	var room: int = 0 if narrow else (ids.size() if cards else grid.x * grid.y)
	if not narrow and not cards and ids.size() > room:
		left_out = ids.size() - (room - 1)
		room -= 1
	var top: float = 0.0 if cards else ROSTER_HEAD
	var bottom: float = 0.0
	var right: float = 0.0
	for index: int in range(mini(ids.size(), room)):
		var id: int = ids[index]
		var member: Dictionary = state.members[id]
		var first: bool = not items.has(id) or kinds.get(id, -1) != kind
		if first and items.has(id):
			items[id].queue_free()
			items.erase(id)
		if first:
			items[id] = make_item(kind, id)
			kinds[id] = kind
		var item: Control = items[id]
		keep[id] = true
		shown.append(id)
		var at := Vector2(index * (CARD_WIDTH + CARD_GAP), 0.0) if cards \
			else Vector2((index / grid.y) * (ROSTER_WIDTH + ROSTER_GAP), top + (index % grid.y) * ROSTER_HEIGHT)
		place_item(item, kind, at.y, at.x)
		item.set("pinned", choice_of(member) == ProfileGroupFramesScript.PINNED)
		item.set("peril", GroupState.danger_rank(member))
		item.set("colour", state.colour_of(id))
		item.set("state", avatar_state_of(id))
		item.call("show_member", member, first)
		var tint: Color = Color(HudStyle.ink(self, GONE_TOKEN).darkened(0.25), 1.0) if str(member.get("position", "")).to_lower() == "dead" else HudStyle.fade(1.0)
		item.modulate = Color(tint, 1.0 if in_room(member) else AWAY_ALPHA)
		item.queue_redraw()
		bottom = maxf(bottom, item.get_rect().end.y)
		right = maxf(right, item.get_rect().end.x)
	for id: int in items.keys():
		if not keep.has(id):
			items[id].queue_free()
			items.erase(id)
			kinds.erase(id)
	if left_out > 0:
		if more == null:
			more = MemberLine.new()
			add_child(more)
		more.show_more(left_out)
		var index: int = room
		more.position = Vector2((index / grid.y) * (ROSTER_WIDTH + ROSTER_GAP), top + (index % grid.y) * ROSTER_HEIGHT)
		more.size = Vector2(ROSTER_WIDTH, LINE_HEIGHT)
		bottom = maxf(bottom, more.get_rect().end.y)
	elif more != null:
		more.queue_free()
		more = null
	if not cards and not ids.is_empty():
		if roster_head == null:
			roster_head = RosterHead.new()
			add_child(roster_head)
		roster_head.text = HEAD_TEXT % ids.size() if left_out <= 0 else (HEAD_TEXT % ids.size()) + " · %d shown" % shown.size()
		roster_head.position = Vector2.ZERO
		roster_head.clip_text = narrow
		roster_head.size = Vector2(column_width if narrow else maxf(right, ROSTER_WIDTH), ROSTER_HEAD)
		roster_head.visible = not narrow or column_width >= NARROW_HEAD_LEAST
		if narrow:
			right = column_width if roster_head.visible else 0.0
			bottom = ROSTER_HEAD if roster_head.visible else 0.0
	elif roster_head != null:
		roster_head.visible = false
	# The followers' block under the members, as wide as a column of the old layout.
	var following: Array[int] = ([] as Array[int]) if narrow else follower_order()
	var band_width: float = column_width
	var below: float = room_below
	column_width = minf(band_width, 246.0)
	room_below = maxf(below - bottom - GAP * 2.0, 0.0)
	var follower_lines: int = follower_rows(following.size())
	var end: float = place_followers(following, follower_lines, bottom)
	column_width = band_width
	room_below = below
	size = Vector2(maxf(right, followers_block.size.x if followers_block.visible else 0.0), end)
	place_notes()
	place_tags()
	place_edges()
	_pulsing = false
	for item: Control in items.values() + follower_items.values():
		_pulsing = _pulsing or int(item.get("peril")) >= 2
	if state != null:
		_due = minf(_due, state.departures_due())
	set_process(_due < INF or _pulsing)

## The words of where a member went ("fled east"), over their frame and undimmed: on a full frame across the foot
## of the portrait, on a compact frame or a line before hit points' word. Followers say it on their own lines.
func place_notes() -> void:
	var keep: Dictionary[int, bool] = {}
	for id: int in shown:
		var words: String = state.departure_words(id) if state != null else ""
		if words.is_empty():
			continue
		keep[id] = true
		var note: Label = notes.get(id)
		if note == null:
			note = HudStyle.text("", HudStyle.TINY_SIZE, &"warning")
			note.name = "Went%d" % id
			note.mouse_filter = Control.MOUSE_FILTER_IGNORE
			note.add_theme_stylebox_override("normal", HudStyle.soft_panel(&"surface_dense", 4, 3.0, 0.0))
			add_child(note)
			notes[id] = note
		note.text = words
		note.reset_size()
		var item: Control = items[id]
		var wanted: Vector2 = note.get_combined_minimum_size()
		if kinds.get(id, -1) == Kind.FULL:
			var portrait: Rect2 = (item as MemberFrame).portrait.get_rect()
			note.position = item.position + Vector2(portrait.position.x + (portrait.size.x - wanted.x) * 0.5, portrait.end.y - wanted.y)
		else:
			var hp: VitalBar = item.get("hp")
			var said: String = hp.word.to_lower() if hp != null and hp.known else ""
			var word_width: float = get_theme_default_font().get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE).x + 6.0 if not said.is_empty() else 0.0
			var row: float = COMPACT_NAME if kinds.get(id, -1) == Kind.COMPACT else LINE_HEIGHT
			var top: float = UnitFrame.PAD if kinds.get(id, -1) == Kind.COMPACT else 0.0
			note.position = item.position + Vector2(item.size.x - UnitFrame.PAD - word_width - wanted.x, top + (row - wanted.y) * 0.5)
	for id: int in notes.keys():
		if not keep.has(id):
			notes[id].queue_free()
			notes.erase(id)

## What a member's frame says of leading, following and protecting (TODO 12.9): "leads" for the one who leads
## (GroupState.leader_id()), "following" for the one the player follows, "protected" for one the player protects,
## and while a click waits for MUME's word "follow…" or "protect…". Empty for nothing known, which is the case of
## every frame until MMapper sends those fields.
func bond_words(id: int) -> PackedStringArray:
	var words: PackedStringArray = []
	if state == null or followers == null or not state.members.has(id):
		return words
	var named: String = str(state.members[id].get("name", ""))
	if state.leader_id() == id:
		words.append(LEADS_TEXT)
	var waits: String = followers.waiting_word(named)
	if followers.follows(named):
		words.append(FOLLOWING_TEXT)
	elif waits == FollowersState.FOLLOW:
		words.append(WAITING_TEXT["follow"])
	if followers.protects(named):
		words.append(PROTECTED_TEXT)
	elif waits == FollowersState.PROTECT:
		words.append(WAITING_TEXT["protect"])
	return words

## The words of bond_words() over each frame shown, undimmed: at the head of a full frame's portrait, one under the
## other; on a compact frame or a line before hit points' word, unless where they went stands there.
func place_tags() -> void:
	var keep: Dictionary[int, bool] = {}
	for id: int in shown:
		var words: PackedStringArray = bond_words(id)
		var full: bool = kinds.get(id, -1) == Kind.FULL
		if words.is_empty() or (not full and notes.has(id)):
			continue
		keep[id] = true
		var tag: Label = tags.get(id)
		if tag == null:
			tag = HudStyle.text("", HudStyle.TINY_SIZE, &"title")
			tag.name = "Bond%d" % id
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tag.add_theme_constant_override("line_spacing", -2)
			tag.add_theme_stylebox_override("normal", HudStyle.soft_panel(&"surface_dense", 4, 3.0, 0.0))
			tag.z_index = 1
			add_child(tag)
			tags[id] = tag
		tag.text = "\n".join(words) if full else " · ".join(words)
		tag.reset_size()
		var item: Control = items[id]
		var wanted: Vector2 = tag.get_combined_minimum_size()
		tag.size = wanted
		if full:
			var portrait: Rect2 = (item as MemberFrame).portrait.get_rect()
			tag.position = item.position + Vector2(portrait.position.x + (portrait.size.x - wanted.x) * 0.5, portrait.position.y)
		else:
			var hp: VitalBar = item.get("hp")
			var said: String = hp.word.to_lower() if hp != null and hp.known else ""
			var word_width: float = get_theme_default_font().get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE).x + 6.0 if not said.is_empty() else 0.0
			var row: float = COMPACT_NAME if kinds.get(id, -1) == Kind.COMPACT else LINE_HEIGHT
			var top: float = UnitFrame.PAD if kinds.get(id, -1) == Kind.COMPACT else 0.0
			tag.position = item.position + Vector2(item.size.x - UnitFrame.PAD - word_width - wanted.x, top + (row - wanted.y) * 0.5)
	for id: int in tags.keys():
		if not keep.has(id):
			tags[id].queue_free()
			tags.erase(id)

## The words over member `id`'s frame of leading, following and protecting, or "" for none: for the tests.
func tag_of(id: int) -> String:
	return tags[id].text if tags.has(id) else ""

## The member's own colour (TODO 12.4) down the left side of each frame and line of the members shown, the colour of
## its mark on the minimap: over the frame and undimmed, since the frame of one out of the room is dimmed and that
## is the one the minimap marks. Inside the danger edge, which stays whole. The followers' lines draw their own.
func place_edges() -> void:
	var keep: Dictionary[int, bool] = {}
	for id: int in shown:
		var colour: Color = state.colour_of(id) if state != null else GroupState.NO_COLOUR
		if colour.a <= 0.0:
			continue
		keep[id] = true
		var edge: ColorRect = edges.get(id)
		if edge == null:
			edge = ColorRect.new()
			edge.name = "Colour%d" % id
			edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			edge.z_index = 1
			add_child(edge)
			edges[id] = edge
		var item: Control = items[id]
		var box: Rect2 = colour_rect(item.size, int(item.get("peril")))
		edge.color = colour
		edge.position = item.position + box.position
		edge.size = box.size
	for id: int in edges.keys():
		if not keep.has(id):
			edges[id].queue_free()
			edges.erase(id)

## The colour edge over member `id`'s frame, or null: for the tests.
func edge_of(id: int) -> ColorRect:
	return edges.get(id)

## The words over member `id`'s frame of where they went, or "" for none.
func note_of(id: int) -> String:
	return notes[id].text if notes.has(id) else ""

func make_item(kind: int, id: int) -> Control:
	var item: Control
	match kind:
		Kind.FULL:
			item = MemberFrame.new()
		Kind.COMPACT:
			item = CompactFrame.new()
		Kind.CARD:
			item = CardFrame.new()
		Kind.ROSTER:
			item = RosterLine.new()
		_:
			item = MemberLine.new()
	item.set("member_id", id)
	item.gui_input.connect(on_item_input.bind(id))
	add_child(item)
	return item

func place_item(item: Control, kind: int, y: float, x: float = 0.0) -> void:
	item.position = Vector2(x, y)
	match kind:
		Kind.CARD:
			(item as CardFrame).layout_for(CARD_WIDTH)
		Kind.ROSTER:
			(item as RosterLine).layout_for(ROSTER_WIDTH)
		Kind.FULL:
			var side: float = roundf(player_side * MEMBER_SHARE)
			(item as MemberFrame).layout_for(side, column_width - UnitFrame.PAD * 2.0 - side - UnitFrame.GAP)
		Kind.COMPACT:
			(item as CompactFrame).layout_for(column_width)
		_:
			item.size = Vector2(column_width, LINE_HEIGHT)

## The item standing for member `id`, or null.
func item_of(id: int) -> Control:
	return items.get(id)

func kind_of(id: int) -> int:
	return kinds.get(id, -1) if shown.has(id) else -1

# -- Clicks: picking, assisting, and the right-click menu ---------------------------------------

func on_item_input(event: InputEvent, id: int) -> void:
	if not event is InputEventMouseButton or not (event as InputEventMouseButton).pressed:
		return
	var click: InputEventMouseButton = event
	if click.button_index == MOUSE_BUTTON_RIGHT:
		open_menu(id, click.global_position)
		accept_event()
	elif click.button_index == MOUSE_BUTTON_LEFT:
		if click.double_click:
			assist_member(id)
		else:
			pick_member(id)
		accept_event()

## A click on a follower's line: its figure is picked and orders go to it alone; on the one they go to already,
## back to all. A double click does nothing more (and sends nothing); the right click is the frame's menu.
func on_follower_input(event: InputEvent, line: FollowerLine) -> void:
	if not event is InputEventMouseButton or not (event as InputEventMouseButton).pressed:
		return
	var id: int = line.member_id
	var click: InputEventMouseButton = event
	if click.button_index == MOUSE_BUTTON_RIGHT:
		open_menu(id, click.global_position)
		accept_event()
	elif click.button_index == MOUSE_BUTTON_LEFT:
		if not click.double_click:
			click_follower(id)
		accept_event()

func click_follower(id: int) -> void:
	# One that left or died is nobody to order.
	if followers == null or not FollowersState.bound(followers.entry(id)):
		return
	pick_member(id)
	set_picked(0 if picked == id else id)

## A click on the block beside the lines: orders go to all again.
func on_block_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		set_picked(0)
		followers_block.accept_event()

## The Room.Chars id of member `id`'s figure in the player's room (figures()), or -1 while they are not there or
## which figure they are is not known.
func occupant_of(id: int) -> int:
	var member: Dictionary = (state.member_of(id) if state != null else {})
	if targets == null or member.is_empty():
		return -1
	return int(figure_of(member)["occupant"])

## A click on the figure `occupant` in the room (RoomOccupants.figure_clicked): a follower's figure is its line
## clicked -- orders go to it alone, and at a second click to all again --, a member's figure their frame clicked.
## Says whether the figure was anyone of the group. The fight picks the figure as its target either way.
func click_figure(occupant: int) -> bool:
	var id: int = state.whose_figure(targets.chars, occupant) if state != null and targets != null and targets.chars != null else 0
	if id == 0:
		return false
	if followers != null and not followers.entry(id).is_empty():
		click_follower(id)
	else:
		pick_member(id)
	return true

## What the room's figures show of the group (RoomOccupants.party): the Room.Chars ids of the group's players and
## of the followers in the room, and the figure of the follower orders go to, or -1.
func party_figures() -> Dictionary:
	var players: Array[int] = []
	var following: Array[int] = []
	var all: Dictionary[int, Dictionary] = figures()
	for id: int in all:
		var occupant: int = int(all[id]["occupant"])
		if occupant < 0:
			continue
		if bool(all[id]["follower"]):
			following.append(occupant)
		else:
			players.append(occupant)
	var one: int = int(all[picked]["occupant"]) if picked != 0 and all.has(picked) else -1
	return {"players": players, "followers": following, "picked": one}

## A left click: the member's figure in the room becomes the one picked. Says whether there was one.
func pick_member(id: int) -> bool:
	var occupant: int = occupant_of(id)
	if occupant < 0:
		return false
	targets.select(occupant)
	return true

## A double click: asks for `assist <name>` for the member, while their figure is in the room.
func assist_member(id: int) -> bool:
	var occupant: int = occupant_of(id)
	if occupant < 0:
		return false
	targets.select(occupant)
	var word: String = targets.chars.target_for(occupant)
	if word.is_empty():
		return false
	assist_requested.emit(word)
	return true

## A right-click on the player's own frame: every member, checked while shown, to hide or show.
func player_frame_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		open_menu(0, (event as InputEventMouseButton).global_position)

# -- Follow and protect (TODO 12.9) -------------------------------------------------------------

## Whether the player is fighting the figure `occupant`: it fights the player, or is the player's opponent. Nothing
## of following or protecting is offered on it meanwhile (docs/current/session-and-protocol.md, "Group fight").
func fought(occupant: int) -> bool:
	if occupant < 0 or targets == null or targets.chars == null:
		return false
	return RoomChars.fights_you(targets.chars.occupants.get(occupant, {})) or targets.opponent_id() == occupant

## What can be asked of member `id` (FollowersState.bond_offers()): none for a creature, a follower or the player.
func member_offers(id: int) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if state == null or followers == null or not state.members.has(id):
		return none
	var member: Dictionary = state.members[id]
	if GroupState.is_npc(member) or GroupState.is_you(member):
		return none
	return followers.bond_offers(str(member.get("name", "")), true, fought(occupant_of(id)))

## What can be asked of the figure `occupant` in the room: none for a creature, for one the player is fighting and
## without a room; Protect only where it is a member of the group. The player's own figure is not among them.
func figure_offers(occupant: int) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if followers == null or targets == null or targets.chars == null or not targets.chars.occupants.has(occupant):
		return none
	var mob: Dictionary = targets.chars.occupants[occupant]
	if not RoomChars.is_player(mob):
		return none
	var named: String = str(mob.get("name", ""))
	var member: bool = state != null and state.member_called(RoomChars.bare_name(mob)) != 0
	return followers.bond_offers(named, member, fought(occupant))

## An offer taken, at a click or a key: its one command goes through `send`, and it waits for MUME's word. Nothing
## goes for an offer still waiting, or with no way to send. Says whether a command went.
func do_offer(offer: Dictionary) -> bool:
	if offer.is_empty() or followers == null or not send.is_valid():
		return false
	if followers.waiting(str(offer["kind"]), str(offer["name"])):
		return false
	var went: Variant = send.call(str(offer["command"]))
	if went != null and not bool(went):
		return false
	followers.asked(str(offer["kind"]), str(offer["name"]))
	return true

## Opens the menu for member `id` (Pinned, Auto, Hidden; for a player also what can be asked of following and
## protecting), or for 0 the list of every member, at `at`. Returns whether there was anything to offer.
func open_menu(id: int, at: Vector2) -> bool:
	menu.clear()
	menu_for = id
	menu_names = []
	menu_offers = member_offers(id)
	if id != 0:
		var member: Dictionary = (state.member_of(id) if state != null else {})
		if member.is_empty():
			return false
		var current: String = choice_of(member)
		menu.add_separator(name_of(member))
		for index: int in range(ProfileGroupFramesScript.CHOICES.size()):
			var value: String = ProfileGroupFramesScript.CHOICES[index]
			menu.add_radio_check_item(value.capitalize(), index)
			menu.set_item_checked(menu.get_item_index(index), value == current)
		if not menu_offers.is_empty():
			menu.add_separator()
		for index: int in range(menu_offers.size()):
			menu.add_item(str(menu_offers[index]["label"]), MENU_BOND + index)
			menu.set_item_disabled(menu.get_item_index(MENU_BOND + index), bool(menu_offers[index]["waiting"]))
	else:
		var list: Array[Dictionary] = others()
		if list.is_empty():
			return false
		menu.add_separator("Group frames")
		for member: Dictionary in list:
			var index: int = menu_names.size()
			menu_names.append(name_of(member))
			menu.add_check_item(name_of(member), MENU_TOGGLE + index)
			menu.set_item_checked(menu.get_item_index(MENU_TOGGLE + index), choice_of(member) != ProfileGroupFramesScript.HIDDEN)
	WindowPlace.menu_at(menu, at)
	return true

func on_menu(id: int) -> void:
	if id >= MENU_BOND:
		if id - MENU_BOND < menu_offers.size():
			do_offer(menu_offers[id - MENU_BOND])
		return
	if id >= MENU_TOGGLE:
		var index: int = id - MENU_TOGGLE
		if index < menu_names.size():
			var who: String = menu_names[index]
			var hidden: bool = prefs.choice(who) == ProfileGroupFramesScript.HIDDEN
			prefs.set_choice(who, ProfileGroupFramesScript.AUTO if hidden else ProfileGroupFramesScript.HIDDEN)
		return
	if menu_for != 0 and not (state.member_of(menu_for) if state != null else {}).is_empty() and id < ProfileGroupFramesScript.CHOICES.size():
		prefs.set_choice(name_of((state.member_of(menu_for) if state != null else {})), ProfileGroupFramesScript.CHOICES[id])
