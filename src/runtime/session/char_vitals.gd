class_name CharVitals
extends Node

# The character's own pools and progress, as MUME publishes them over GMCP and MMapper relays.
#
#     Char.Vitals      hp, maxhp, mana, maxmana, mp, maxmp, their *-string words, xp, tp, ...
#     Char.StatusVars  level, next-level-xp, name, race, ...
#     The wimpy (MMapper.Char.Stat, .Score, .Wimpy) is the CharSheet's: wimpy() and wimpy_serial() read it there.
#     MMapper.Char.Level  level, xp, neededXp, tp, neededTp: MUME's reply to the request
#                      `info MMXP %l %x %X %t %T` (CharLevelRequest sends it), which gives where
#                      the next level begins (xp + neededXp, the exact floor once that level is
#                      reached: level_start()) and the travel points, which gate levelling too.
#
# MUME sends only what changed, so each message is merged into what is already known. A pool
# comes either as numbers or, when MUME's figure is inexact, as its prompt word as well --
# "wounded", "hot", "tired" -- and the word is what the player's frame prints beside the figures
# (UnitFrame). Where only numbers came,
# the word is the one MUME's prompt would have used for them, from the same thresholds
# MMapper's group panel estimates with (CGroupChar::setScore), so the band always speaks
# MUME's language.

signal vitals_changed
signal status_changed

const POOLS: PackedStringArray = ["hp", "mana", "mp"]
const SCORE_FIGURES: PackedStringArray = ["hp", "maxhp", "mana", "maxmana", "mp", "maxmp"]
const MOVES_OLD: String = "mp-old"
const MOVES_KEEP_SECONDS: float = 60.0
const XpFloorsScript = preload("res://src/runtime/profile/profile_xp_floors.gd")

## MUME's prompt words, best first, each with the lowest share of the pool it still describes.
## Moves are different below "steadfast": MUME words them by absolute points, not by share.
const HP_WORDS: Array[Array] = [["healthy", 1.0], ["fine", 0.71], ["hurt", 0.46], ["wounded", 0.26],
	["bad", 0.11], ["awful", 0.01], ["dying", 0.0]]
const MOVE_FULL: String = "unwearied"
const MANA_WORDS: Array[Array] = [["full", 1.0], ["burning", 0.76], ["hot", 0.46], ["warm", 0.26],
	["cold", 0.11], ["icy", 0.01], ["frozen", 0.0]]
const MOVE_WORDS: Array[Array] = [["rested", 50.0], ["tired", 30.0], ["slow", 15.0], ["weak", 5.0],
	["fainting", 1.0], ["exhausted", 0.0]]

var vitals: Dictionary = {}
var status: Dictionary = {}
var character: String = ""
var _level: int = -1
## Experience at the start of the current level, as far as this client has seen it: exact once a
## level has been gained while watching, and otherwise the lowest figure seen at this level, this
## session or, where the profile remembers one (`floors`), an earlier one (FIX.14).
var level_floor_xp: float = -1.0
## True once level_floor_xp is where the level really began, rather than where it was first seen.
var floor_exact: bool = false
## True while level_floor_xp is where MUME's own figures say the level begins (MMapper.Char.Level at
## the level below), rather than a level-up this client watched.
var floor_from_mume: bool = false
## The last MMapper.Char.Level as it came: level, and those of xp, neededXp, tp and neededTp that MUME
## printed as numbers (the others, likely at the highest level, are left out); empty before one came.
var level_reply: Dictionary = {}
## The travel points Char.Vitals said when level_reply came, or -1: what has been gained since is
## taken off its neededTp (tp_to_level()).
var _tp_at_reply: float = -1.0
## Where each level begins, as this session's MMapper.Char.Level replies gave it: level -> xp. The
## profile keeps them between sessions (`floors`).
var level_starts: Dictionary = {}
## True while level_floor_xp is a figure an earlier session saw, remembered in the profile.
var floor_remembered: bool = false
## When level_floor_xp was first seen, unix seconds; 0 where an earlier session did not say.
var floor_seen: int = 0
## Where each character's floor is kept between sessions (the profile's), or null for none.
var floors: XpFloorsScript = null
var _floor_level: int = -1
## The one owner of the character sheet's facts (the wimpy): SessionReaders.build() sets it; a vitals without one knows no wimpy.
var sheet: CharSheet = null:
	set(value):
		if sheet != null and sheet.wimpy_changed.is_connected(_wimpy_changed):
			sheet.wimpy_changed.disconnect(_wimpy_changed)
		sheet = value
		if sheet != null:
			sheet.wimpy_changed.connect(_wimpy_changed)
## Whether this session has named the character (Char.Name, or Char.StatusVars' name): `character`
## outlives the session, and a floor is recalled or remembered only for the character now playing.
var _named: bool = false
var _room_id: float = -1.0
var _moves_counted_at: String = ""
var _moves_heard_at: float = -1.0
var clock: Callable = Callable()

func listen(link: MumeLink) -> void:
	PackageRouter.of(link).on_each([Protocol.CHAR_VITALS, Protocol.CHAR_STATUS_VARS,
		Protocol.MMAPPER_CHAR_LEVEL, Protocol.CHAR_NAME, Protocol.MMAPPER_CHAR_SCORE, Protocol.ROOM_INFO], receive)

func now() -> float:
	return float(clock.call()) if clock.is_valid() else Time.get_ticks_msec() / 1000.0

func _process(_delta: float) -> void:
	expire_stale_moves()


func expire_stale_moves() -> void:
	if _moves_heard_at < 0.0 or not count_is_stale(_moves_heard_at, now()):
		return
	_moves_heard_at = -1.0
	if outdate(vitals):
		vitals_changed.emit()

func receive(package: String, payload: Variant) -> void:
	if not payload is Dictionary:
		return
	var fields: Dictionary = payload
	match package:
		Protocol.CHAR_VITALS:
			vitals.merge(fields, true)
			if fields.has("mp"):
				count_moves()
			note_floor()
			vitals_changed.emit()
		Protocol.CHAR_STATUS_VARS:
			if fields.has("name"):
				name_heard(str(fields["name"]))
			var before: int = level()
			status.merge(fields, true)
			if fields.has("level"):
				_level = int(number(fields["level"], -1.0))
			if before >= 0 and level() > before:
				level_floor_xp = number(vitals.get("xp"), -1.0)
				_floor_level = level()
				floor_exact = level_floor_xp >= 0.0
				floor_from_mume = false
				floor_remembered = false
				floor_seen = int(Time.get_unix_time_from_system())
			character = str(status.get("name", character))
			note_floor()
			status_changed.emit()
		Protocol.MMAPPER_CHAR_SCORE:
			for figure: String in SCORE_FIGURES:
				if fields.has(figure):
					vitals[figure] = fields[figure]
			if fields.has("mp"):
				count_moves()
			vitals_changed.emit()
		Protocol.ROOM_INFO:
			var room: float = number(fields.get("id"), -1.0)
			if room < 0.0:
				return
			var moved: bool = _room_id >= 0.0 and room != _room_id
			_room_id = room
			if moved and outdate(vitals):
				vitals_changed.emit()
		Protocol.MMAPPER_CHAR_LEVEL:
			level_heard(fields)
		Protocol.CHAR_NAME:
			name_heard(str(fields.get("name", "")))
			character = str(fields.get("name", character))
			# A floor the profile remembers for this character may apply now.
			note_floor()
			status_changed.emit()

func name_heard(name: String) -> void:
	if name.is_empty():
		return
	if _named and not character.is_empty() and name.to_lower() != character.to_lower():
		vitals.erase("xp")
		drop_character()
	_named = true

## MUME's reply to `info MMXP %l %x %X %t %T`, as MMapper.Char.Level: where the next level begins is
## xp + neededXp, which is kept (for this session, and in the profile once the character is named)
## as that level's exact floor; the travel points go to the tooltip and the lacking-TP colour.
func level_heard(fields: Dictionary) -> void:
	var at: int = int(number(fields.get("level"), -1.0))
	if at < 0:
		return
	level_reply = fields.duplicate()
	_tp_at_reply = number(vitals.get("tp"), -1.0)
	var xp: float = number(fields.get("xp"), -1.0)
	var xp_now: float = number(vitals.get("xp"), -1.0)
	if xp_now < 0.0 or (xp >= 0.0 and is_equal_approx(xp, xp_now)):
		_level = at
	var needed: float = number(fields.get("neededXp"), -1.0)
	if xp >= 0.0 and needed >= 0.0:
		level_starts[at + 1] = xp + needed
		if floors != null and _named and not character.is_empty():
			floors.remember_level_start(character, at + 1, xp + needed)
	note_floor()
	vitals_changed.emit()
	status_changed.emit()

## Where `at` begins, as MUME's figures said it (this session's or the profile's), or -1.
func level_start(at: int) -> float:
	var said: float = number(level_starts.get(at), -1.0)
	if said < 0.0 and floors != null and _named and not character.is_empty():
		said = floors.level_start(character, at)
	return said

# -- The fight, as MUME states it -----------------------------------------------------
#
# Char.Vitals carries everything the prompt's "fight" field shows, whatever the player's prompt
# settings are: who the character is fighting, how that opponent is doing, and who the opponent
# is fighting in turn -- MUME calls that the buffer. These are read here rather than from the
# prompt because the prompt's fields are the player's to switch off.

## The short name of whoever the character is fighting, or "" when not engaged.
func opponent() -> String:
	var name: Variant = vitals.get("opponent")
	return name as String if name is String else ""

## The opponent's condition in MUME's words ("healthy", "fine", "hurt"...), or "".
func opponent_condition() -> String:
	var said: Variant = vitals.get("opponent-hits")
	return said as String if said is String else ""

## Whoever the opponent is fighting, which is not always the character: an opponent can be busy
## with someone else while the character hits it. The fight line shows it after the opponent's
## health, with buffer_condition() (TargetBar); mood() and alertness() are the badges' (ModeBadges).
func buffer() -> String:
	var name: Variant = vitals.get("buffer")
	return name as String if name is String else ""

func buffer_condition() -> String:
	var said: Variant = vitals.get("buffer-hits")
	return said as String if said is String else ""

## MUME's own word for how the character stands: standing, fighting, sitting, resting, sleeping,
## stunned, incapacitated, dying. "" while MUME has not said. The player's figure takes its pose
## from this (CombatDirector.on_vitals).
func position() -> String:
	var said: Variant = vitals.get("position")
	return said as String if said is String else ""

## In a fight. Having an opponent is what makes a character engaged; position is only "fighting"
## while nothing else about it -- being on the floor, say -- takes precedence.
func engaged() -> bool:
	return not opponent().is_empty()

# -- The character's own flags ---------------------------------------------------------
#
# MUME's Char.Vitals also carries a few yes-or-no states, the ones MMapper's group panel shows as
# affects (mmapper2character.h): ride, bashed, slept and waiting among them. Waiting is the delayed
# action -- a spell being concentrated on, but also a search or a reveal. None of them has been
# seen in a live session from this client yet, so each is read as "not said" until MUME sends it,
# and everything that uses them keeps working on the text's events alone.

## A yes-or-no field of Char.Vitals: 1 when MUME said yes, 0 when it said no, -1 while it has not
## said. MUME has been seen to send booleans; a number is taken as one too.
func flag(field: String) -> int:
	var said: Variant = vitals.get(field)
	if said is bool:
		return 1 if said else 0
	if said is float or said is int:
		return 1 if float(said) != 0.0 else 0
	return -1

## Whether MUME says the character is riding, or -1 while it has not said. MUME's field is `ride`;
## `riding` is read too, in case a later MUME spells it the way Room.Chars does.
func riding() -> int:
	var said: int = flag("ride")
	return said if said >= 0 else flag("riding")

## Whether MUME says the character is bashed, or -1 while it has not said.
func bashed() -> int:
	return flag("bashed")

## Whether MUME says the character is magically asleep, or -1 while it has not said.
func slept() -> int:
	return flag("slept")

## Whether a delayed action is under way -- MUME's `waiting` -- or -1 while it has not said. A cast
## ends when this goes back to no; see CombatDirector.on_vitals().
func waiting() -> int:
	return flag("waiting")

## The character's combat mood and alertness, as MUME words them, or "".
func mood() -> String:
	var said: Variant = vitals.get("mood")
	return said as String if said is String else ""

func alertness() -> String:
	var said: Variant = vitals.get("alertness")
	return said as String if said is String else ""

## The wimpy threshold in hit points, from MMapper.Char.Stat, .Score or .Wimpy, or -1 while unknown.
## The player's frame marks it on the hit-point bar (UnitFrame.set_wimpy()); the wimpy badge words it.
func wimpy() -> float:
	return sheet.wimpy if sheet != null else -1.0

## How many packages have stated the wimpy (the sheet's count); ModeBadges waits for it to go up.
func wimpy_serial() -> int:
	return sheet.wimpy_serial if sheet != null else 0

func _wimpy_changed() -> void:
	vitals_changed.emit()


## The hit points now and at most, as figures, or -1 while MUME has not given one.
func hit_points() -> float:
	return number(vitals.get("hp"), -1.0)

func max_hit_points() -> float:
	return number(vitals.get("maxhp"), -1.0)

func drop_character() -> void:
	status.clear()
	_level = -1
	level_reply = {}
	_tp_at_reply = -1.0
	level_starts.clear()
	level_floor_xp = -1.0
	floor_exact = false
	floor_from_mume = false
	floor_remembered = false
	floor_seen = 0
	_floor_level = -1

func clear() -> void:
	vitals.clear()
	_room_id = -1.0
	_moves_heard_at = -1.0
	drop_character()
	_named = false
	vitals_changed.emit()
	status_changed.emit()

## Where the current level began, from what this session has seen and what the profile remembers
## of the character (`floors`). A level-up watched gives the exact floor, kept until experience falls
## below it; otherwise the floor is the lowest experience ever seen at this level, so it only ever
## comes closer to the truth. A floor remembered for another level is replaced, and one above the
## experience now (lost in a death, say) is lowered to it and is not exact. Where MUME's figures have
## said where this level begins (level_start(), from MMapper.Char.Level at the level below), that is
## the floor, exact, whatever was seen -- as long as the experience now is not below it.
func note_floor() -> void:
	var xp: float = number(vitals.get("xp"), -1.0)
	var at: int = level()
	if xp < 0.0 or at < 0:
		return
	if _floor_level != at or level_floor_xp < 0.0 or xp < level_floor_xp:
		level_floor_xp = xp
		_floor_level = at
		floor_exact = false
		floor_from_mume = false
		floor_remembered = false
		floor_seen = int(Time.get_unix_time_from_system())
	var begins: float = level_start(at)
	if begins >= 0.0 and begins <= xp and not (floor_from_mume and roundi(begins) == roundi(level_floor_xp)):
		level_floor_xp = begins
		floor_exact = true
		floor_from_mume = true
		floor_remembered = false
		floor_seen = int(Time.get_unix_time_from_system())
	if floors == null or not _named or character.is_empty():
		return
	var kept: Dictionary = floors.recall(character)
	var kept_level: int = int(number(kept.get("level"), -1.0))
	var kept_xp: float = number(kept.get("xp"), -1.0)
	var kept_exact: bool = bool(kept.get("exact", false))
	var kept_seen: int = int(number(kept.get("seen"), 0.0))
	if kept_level == at and kept_xp >= 0.0 and kept_xp <= xp and not floor_exact \
			and (kept_exact or kept_xp < level_floor_xp):
		level_floor_xp = kept_xp
		floor_exact = kept_exact
		floor_remembered = true
		floor_seen = kept_seen
	if kept_level != at or roundi(kept_xp) != roundi(level_floor_xp) or kept_exact != floor_exact \
			or kept_seen != floor_seen:
		floors.remember(character, {"level": at, "xp": roundi(level_floor_xp), "exact": floor_exact,
			"seen": floor_seen})

func level() -> int:
	return _level

static func count_is_stale(heard_at: float, at: float) -> bool:
	return at - heard_at >= MOVES_KEEP_SECONDS

static func outdate(pools: Dictionary) -> bool:
	if pools.has(MOVES_OLD) or not pools.has("mp"):
		return false
	var said: String = str(pools.get("mp-string", "")).to_lower()
	if said.is_empty():
		said = word_for("mp", number(pools.get("mp"), 0.0), number(pools.get("maxmp"), INF))
	if said == MOVE_FULL or number(pools.get("mp"), 0.0) >= number(pools.get("maxmp"), INF):
		return false
	pools[MOVES_OLD] = true
	return true

## A pool's fill, 0..1, or -1 while MUME has said nothing about it.
func fraction(pool: String) -> float:
	var current: float = number(vitals.get(pool), -INF)
	var maximum: float = number(vitals.get("max" + pool), -1.0)
	if current > -INF and maximum > 0.0:
		return clampf(current / maximum, 0.0, 1.0)
	var said: String = str(vitals.get(pool + "-string", "")).to_lower()
	if said.is_empty():
		return -1.0
	return share_of_word(pool, said, maximum)

## MUME's word for a pool: its own where it sent one, otherwise its prompt's word for the figures.
func word(pool: String) -> String:
	var said: String = str(vitals.get(pool + "-string", ""))
	if not said.is_empty():
		return said.capitalize()
	var current: float = number(vitals.get(pool), -INF)
	var maximum: float = number(vitals.get("max" + pool), -1.0)
	if current == -INF or maximum <= 0.0:
		return ""
	return word_for(pool, current, maximum).capitalize()

## "94/120" where MUME has given the pool's current figure and its maximum, otherwise "".
func figures(pool: String) -> String:
	if pool == "mp" and vitals.has(MOVES_OLD):
		return ""
	var current: float = number(vitals.get(pool), -INF)
	var maximum: float = number(vitals.get("max" + pool), -1.0)
	if current == -INF or maximum <= 0.0:
		return ""
	return "%d/%d" % [roundi(current), roundi(maximum)]

## True when all MUME has given for a pool is its word, so that its fill is only the middle of the
## word's range (share_of_word()) and must not be drawn as if it were exact.
func estimated(pool: String) -> bool:
	return figures(pool).is_empty() and fraction(pool) >= 0.0

## "Hit points 94 / 120 · Hurt", with whatever of that is known.
func describe(pool: String) -> String:
	var title: String = {"hp": "Hit points", "mana": "Mana", "mp": "Moves"}[pool]
	var current: float = number(vitals.get(pool), -INF)
	var maximum: float = number(vitals.get("max" + pool), -1.0)
	var parts: PackedStringArray = [title]
	if current > -INF and maximum > 0.0:
		var counted: String = "%d / %d" % [roundi(current), roundi(maximum)]
		parts.append("%s at the last count (%s)" % [counted, _moves_counted_at] if pool == "mp" and vitals.has(MOVES_OLD) else counted)
	var said: String = word(pool)
	if not said.is_empty():
		parts.append(said)
	if parts.size() == 1:
		parts.append("not reported yet")
	return " · ".join(parts)

func count_moves() -> void:
	vitals.erase(MOVES_OLD)
	_moves_heard_at = now()
	_moves_counted_at = Time.get_time_string_from_system().left(5)

## The experience still needed for the next level, or -1 when MUME has not said. MUME's
## `next-level-xp` is "experience needed for next level", read here as what is still to earn,
## the way its `info` command puts it.
func xp_to_level() -> float:
	return number(status.get("next-level-xp"), -1.0)

## How far through the level the character is, 0..1, or -1 when it cannot be told.
func xp_progress() -> float:
	var xp: float = number(vitals.get("xp"), -1.0)
	var needed: float = xp_to_level()
	if xp < 0.0 or needed < 0.0 or level_floor_xp < 0.0:
		return -1.0
	var span: float = xp + needed - level_floor_xp
	if span <= 0.0:
		return 1.0
	return clampf((xp - level_floor_xp) / span, 0.0, 1.0)

func describe_xp() -> String:
	var xp: float = number(vitals.get("xp"), -1.0)
	var needed: float = xp_to_level()
	var parts: PackedStringArray = []
	if level() >= 0:
		parts.append("Level %d" % level())
	if xp >= 0.0:
		parts.append("%s xp" % grouped(xp))
	if needed >= 0.0:
		parts.append("%s xp to the next level" % grouped(needed))
	var progress: float = xp_progress()
	if progress >= 0.0:
		parts.append("%d%% since %s" % [roundi(progress * 100.0), floor_origin()])
	var tp: float = travel_points()
	var tp_needed: float = tp_to_level()
	if lacks_tp():
		parts.append("lacking travel points: %s tp to the next level" % grouped(tp_needed))
	elif tp_needed > 0.0:
		parts.append("%s tp to the next level" % grouped(tp_needed))
	elif tp_needed == 0.0:
		parts.append("travel points enough for the next level")
	if tp >= 0.0:
		parts.append("%s tp" % grouped(tp))
	return " · ".join(parts) if not parts.is_empty() else "Experience not reported yet"

func tp_progress() -> float:
	var tp: float = travel_points()
	var needed: float = tp_to_level()
	if tp < 0.0 or needed < 0.0:
		return -1.0
	var total: float = tp + needed
	if total <= 0.0:
		return 1.0
	return clampf(tp / total, 0.0, 1.0)

func describe_tp() -> String:
	var tp: float = travel_points()
	var needed: float = tp_to_level()
	var parts: PackedStringArray = []
	if level() >= 0:
		parts.append("Level %d" % level())
	if tp >= 0.0:
		parts.append("%s tp" % grouped(tp))
	if needed > 0.0:
		parts.append("%s tp to the next level" % grouped(needed))
	elif needed == 0.0:
		parts.append("travel points enough for the next level")
	var progress: float = tp_progress()
	if progress >= 0.0:
		parts.append("%d%%" % roundi(progress * 100.0))
	return " · ".join(parts) if not parts.is_empty() else "Travel points not reported yet"

## The last MMapper.Char.Level, while it is about the level the character has now; empty otherwise
## (none came yet, or a level has been gained since, until the next reply).
func current_level_reply() -> Dictionary:
	if level_reply.is_empty():
		return {}
	var at: int = level()
	return level_reply if at < 0 or int(number(level_reply.get("level"), -1.0)) == at else {}

## The character's travel points: Char.Vitals' where it says them, else the last MMapper.Char.Level's;
## -1 while neither has.
func travel_points() -> float:
	var said: float = number(vitals.get("tp"), -1.0)
	return said if said >= 0.0 else number(current_level_reply().get("tp"), -1.0)

## The travel points the next level still needs, from the last MMapper.Char.Level, less what
## Char.Vitals says has been gained since (never below 0); -1 while unknown (no reply for this level,
## or MUME did not print the figure).
func tp_to_level() -> float:
	var reply: Dictionary = current_level_reply()
	var needed: float = number(reply.get("neededTp"), -INF)
	if needed == -INF:
		return -1.0
	var now: float = number(vitals.get("tp"), -1.0)
	if needed > 0.0 and now >= 0.0 and _tp_at_reply >= 0.0:
		needed -= maxf(now - _tp_at_reply, 0.0)
	return maxf(needed, 0.0)

## True when the experience for the next level is there and the travel points are not: MUME levels a
## character only when both are met. Needs both figures from MMapper.Char.Level for this level; either
## missing is unknown, and false. The experience is taken as met while MUME's reply said so and
## Char.StatusVars does not say more is needed now.
func lacks_tp() -> bool:
	var reply: Dictionary = current_level_reply()
	var xp_needed: float = number(reply.get("neededXp"), INF)
	if xp_needed == INF or not reply.has("neededTp"):
		return false
	return xp_needed <= 0.0 and xp_to_level() <= 0.0 and tp_to_level() > 0.0

## Where the experience line counts from, as the tooltip words it: the level's own start where it is
## exact, a figure an earlier session saw (with its date where known), or this session's first.
func floor_origin() -> String:
	if floor_exact and floor_from_mume:
		return "this level began (MUME's figures)"
	if floor_exact:
		return "this level began (level-up watched)"
	if floor_remembered:
		if floor_seen <= 0:
			return "first seen, an earlier session"
		var bias: int = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
		return "first seen, " + Time.get_date_string_from_unix_time(floor_seen + bias)
	return "first seen this session"

static func word_for(pool: String, current: float, maximum: float) -> String:
	if pool == "mp":
		if current >= maximum:
			return "unwearied"
		if current >= maximum * 0.70:
			return "steadfast"
		for entry: Array in MOVE_WORDS:
			if current >= float(entry[1]):
				return str(entry[0])
		return "exhausted"
	var share: float = current / maximum
	for entry: Array in (HP_WORDS if pool == "hp" else MANA_WORDS):
		if share >= float(entry[1]):
			return str(entry[0])
	return str((HP_WORDS if pool == "hp" else MANA_WORDS).back()[0])

## Roughly how full a pool is when all MUME said is its word: the middle of the word's range.
static func share_of_word(pool: String, said: String, maximum: float) -> float:
	if pool == "mp":
		match said:
			"unwearied": return 1.0
			"steadfast": return 0.85
		var points: float = -1.0
		for index: int in range(MOVE_WORDS.size()):
			if MOVE_WORDS[index][0] == said:
				var high: float = float(MOVE_WORDS[index - 1][1]) if index > 0 else maxf(maximum * 0.69, 50.0)
				points = (float(MOVE_WORDS[index][1]) + high) * 0.5
		if points < 0.0:
			return -1.0
		return clampf(points / maximum, 0.0, 1.0) if maximum > 0.0 else clampf(points / 100.0, 0.0, 1.0)
	var table: Array[Array] = HP_WORDS if pool == "hp" else MANA_WORDS
	for index: int in range(table.size()):
		if table[index][0] == said:
			var low: float = float(table[index][1])
			var high: float = float(table[index - 1][1]) if index > 0 else 1.0
			return 1.0 if index == 0 else (low + minf(high, 0.99)) * 0.5
	return -1.0

static func number(value: Variant, fallback: float) -> float:
	if value is float or value is int:
		return float(value)
	return fallback

## 12345 as "12,345".
static func grouped(value: float) -> String:
	var digits: String = str(roundi(value))
	var result: String = ""
	while digits.length() > 3:
		result = "," + digits.right(3) + result
		digits = digits.left(digits.length() - 3)
	return digits + result
