# tier: fast
extends "res://tests/test_support.gd"

# Where the character's level began, kept in the profile between sessions (FIX.14's interim fix:
# CharVitals.note_floor() and src/runtime/profile/profile_xp_floors.gd), synthetic: CharVitals fed MUME's
# Char.Name, Char.StatusVars and Char.Vitals by hand, a profile store under a throwaway root, no
# map. That a first session keeps an inexact floor, written a few seconds later through the
# profile's save; that a second session at the same level with more experience keeps the lower
# floor, so the line does not start again from 0, and the tooltip says it was first seen in an
# earlier session; that nothing is recalled or remembered before the session names the character;
# that experience below the floor lowers it, in the session and across sessions; that a level-up
# watched gives an exact floor that survives a reload; that another level replaces the floor; and
# that with persistence off nothing is written at all.
#
# Then MMapper.Char.Level, MUME's reply to `info MMXP %l %x %X %t %T` (level_checks()): that xp +
# neededXp is kept in the profile as where the next level begins, and becomes that level's exact
# floor, replacing the lowest figure seen, in the session and in the next one; that the XP line
# turns reddish while only travel points are lacking, with the TP figures in the tooltip, and does
# not where a figure is missing or the reply is about another level; and CharLevelRequest: asked
# once on entering the game, at once on a level-up, after experience at most every 45 s (a fight holds it in
# QuietRead's gate, FIX.714: auto_gate_smoke), and through a sender that does not echo (input_routing_smoke checks the
# transcript).
#
#   ./run.sh --headless --script tests/xp_floor_smoke.gd
#
# Everything is written under throwaway roots in user://, removed again at the end.

const Store = preload("res://src/runtime/profile/profile_store.gd")
const Floors = preload("res://src/runtime/profile/profile_xp_floors.gd")
const LevelRequest = preload("res://src/runtime/session/char_level_request.gd")

var failed: bool = false
var roots: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func near(a: float, b: float, epsilon: float = 0.001) -> bool:
	return absf(a - b) <= epsilon

func throwaway(label: String) -> String:
	var path: String = "user://xp-floor-smoke-%s-%d" % [label, OS.get_process_id()]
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

## What profile.json on disk keeps for the character, or an empty dictionary.
func on_disk(store: Store, slug: String, character: String = "Testa") -> Dictionary:
	var kept: Dictionary = Store.read_json(store.folder(slug).path_join(Store.PROFILE_FILE))
	var floors: Variant = kept.get(Floors.FIELD, {})
	return (floors as Dictionary).get(character, {}) if floors is Dictionary else {}

## A session: a fresh CharVitals remembering through a fresh floors node for the profile `slug`,
## as a new run of the game would have them.
func session(store: Store, slug: String) -> Array:
	var floors := Floors.new()
	root.add_child(floors)
	store.bind(root)
	floors.open(store, store.load_profile(slug))
	var vitals := CharVitals.new()
	vitals.floors = floors
	return [vitals, floors]

func end(pair: Array) -> void:
	(pair[1] as Floors).flush()
	(pair[1] as Floors).queue_free()
	(pair[0] as CharVitals).free()

func run() -> void:
	var at: String = throwaway("kept")
	var store := Store.new(at, true)
	var slug: String = str(store.create({"name": "Testa"}).get("slug", ""))
	check(not slug.is_empty(), "a profile to keep the floors in: %s" % store.error)

	# First session: the first figure seen is the floor, inexact, and written a few seconds later.
	var one: Array = session(store, slug)
	var v: CharVitals = one[0]
	var floors: Floors = one[1]
	v.receive("Char.Name", {"name": "Testa"})
	v.receive("Char.StatusVars", {"name": "Testa", "level": 10, "next-level-xp": 1000})
	v.receive("Char.Vitals", {"xp": 5000})
	check(near(v.level_floor_xp, 5000.0) and not v.floor_exact and not v.floor_remembered and near(v.xp_progress(), 0.0)
		and "since first seen this session" in v.describe_xp(), "first session: the first figure is the floor: %s" % v.describe_xp())
	check(floors.store.pending() and on_disk(store, slug).is_empty(), "the floor is not written at once")
	v.receive("Char.Vitals", {"xp": 5500})
	v.receive("Char.StatusVars", {"next-level-xp": 500})
	check(near(v.xp_progress(), 0.5) and near(v.level_floor_xp, 5000.0), "half way through what this session saw")
	await create_timer(float(Store.SAVE_DELAY_MS) / 1000.0 + 0.5).timeout
	var kept: Dictionary = on_disk(store, slug)
	check(not floors.store.pending() and int(kept.get("level", 0)) == 10 and int(kept.get("xp", 0)) == 5000
		and not bool(kept.get("exact", true)) and int(kept.get("seen", 0)) > 0,
		"written a few seconds later through the profile's save: %s" % str(kept))
	end(one)

	# Second session, same level, more experience, the vitals before the name: once the name comes,
	# the lower floor of the first session is the floor, and the line does not start at 0.
	var two: Array = session(store, slug)
	v = two[0]
	floors = two[1]
	v.receive("Char.StatusVars", {"level": 10, "next-level-xp": 300})
	v.receive("Char.Vitals", {"xp": 5700})
	check(near(v.level_floor_xp, 5700.0) and not floors.store.pending(), "nothing recalled or remembered before the character is named")
	v.receive("Char.Name", {"name": "Testa"})
	check(near(v.level_floor_xp, 5000.0) and v.floor_remembered and not v.floor_exact and near(v.xp_progress(), 0.7),
		"second session: the first session's lower floor, 70%% through: %.2f" % v.xp_progress())
	var date: String = Time.get_date_string_from_unix_time(v.floor_seen + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	check(("since first seen, " + date) in v.describe_xp() and "this session" not in v.describe_xp(),
		"the tooltip says an earlier session saw it: %s" % v.describe_xp())
	check(not floors.store.pending(), "a floor recalled as it is is not written again")
	var frame := UnitFrame.new()
	frame.show_vitals(v)
	check(near(frame.xp.progress, 0.7) and "since first seen, " in frame.tooltip_text,
		"the player's frame draws it and says so: %s" % frame.tooltip_text)
	frame.free()
	# Experience lost below the floor lowers it, inexact, and this session's now.
	v.receive("Char.Vitals", {"xp": 4800})
	check(near(v.level_floor_xp, 4800.0) and not v.floor_remembered and not v.floor_exact
		and "since first seen this session" in v.describe_xp(), "experience below the floor lowers it: %s" % v.describe_xp())
	floors.flush()
	check(int(on_disk(store, slug).get("xp", 0)) == 4800, "the lowered floor is kept")
	# A level-up watched: the exact floor.
	v.receive("Char.Vitals", {"xp": 6000})
	v.receive("Char.StatusVars", {"level": 11, "next-level-xp": 2000})
	check(near(v.level_floor_xp, 6000.0) and v.floor_exact and "since this level began" in v.describe_xp(),
		"a level-up watched gives the exact floor: %s" % v.describe_xp())
	floors.flush()
	kept = on_disk(store, slug)
	check(int(kept.get("level", 0)) == 11 and int(kept.get("xp", 0)) == 6000 and bool(kept.get("exact", false)),
		"the exact floor is kept: %s" % str(kept))
	# Nothing is remembered once the session is over, until it names the character again.
	v.clear()
	v.receive("Char.StatusVars", {"level": 30, "next-level-xp": 10})
	v.receive("Char.Vitals", {"xp": 1})
	check(not floors.store.pending() and int(on_disk(store, slug).get("level", 0)) == 11,
		"after the session ends, figures without a name are not remembered")
	end(two)

	# Third session, from a store read afresh: the exact floor survives, and holds while experience grows.
	var reread := Store.new(at, true)
	var three: Array = session(reread, slug)
	v = three[0]
	floors = three[1]
	v.receive("Char.StatusVars", {"name": "Testa", "level": 11, "next-level-xp": 1500})
	v.receive("Char.Vitals", {"xp": 6500})
	check(near(v.level_floor_xp, 6000.0) and v.floor_exact and near(v.xp_progress(), 0.25)
		and "since this level began" in v.describe_xp(), "the exact floor survives a reload: %s" % v.describe_xp())
	v.receive("Char.Vitals", {"xp": 7000})
	check(near(v.level_floor_xp, 6000.0) and v.floor_exact, "and holds while experience grows")
	# Below an exact floor: lowered, inexact.
	v.receive("Char.Vitals", {"xp": 5900})
	check(near(v.level_floor_xp, 5900.0) and not v.floor_exact, "experience below an exact floor lowers it and it is no longer exact")
	floors.flush()
	kept = on_disk(reread, slug)
	check(int(kept.get("xp", 0)) == 5900 and not bool(kept.get("exact", true)), "kept lowered and inexact: %s" % str(kept))
	end(three)

	# Fourth session at another level: the floor for level 11 is replaced.
	var four: Array = session(reread, slug)
	v = four[0]
	floors = four[1]
	v.receive("Char.StatusVars", {"name": "Testa", "level": 12, "next-level-xp": 4000})
	v.receive("Char.Vitals", {"xp": 9000})
	check(near(v.level_floor_xp, 9000.0) and not v.floor_remembered and not v.floor_exact,
		"another level: this session's figure, not the old level's floor")
	floors.flush()
	kept = on_disk(reread, slug)
	check(int(kept.get("level", 0)) == 12 and int(kept.get("xp", 0)) == 9000 and not bool(kept.get("exact", true)),
		"the old level's floor is replaced: %s" % str(kept))
	end(four)

	# Fifth session, same level, less experience than the floor kept (a death): lowered to it.
	var five: Array = session(reread, slug)
	v = five[0]
	floors = five[1]
	v.receive("Char.Name", {"name": "Testa"})
	v.receive("Char.StatusVars", {"level": 12, "next-level-xp": 4600})
	v.receive("Char.Vitals", {"xp": 8500})
	check(near(v.level_floor_xp, 8500.0) and not v.floor_remembered and not v.floor_exact,
		"a floor kept above the experience now is lowered to it")
	floors.flush()
	check(int(on_disk(reread, slug).get("xp", 0)) == 8500, "and kept lowered")
	# Another character in the same profile has a floor of its own.
	v.receive("Char.Name", {"name": "Otherone"})
	check(v.xp_progress() < 0.0 and v.level() < 0 and not floors.store.pending(),
		"another character on the same link: the last one's experience is not its, and nothing is remembered")
	v.receive("Char.StatusVars", {"name": "Otherone", "level": 3, "next-level-xp": 100})
	v.receive("Char.Vitals", {"xp": 50})
	floors.flush()
	check(int(on_disk(reread, slug, "Otherone").get("xp", 0)) == 50 and int(on_disk(reread, slug).get("xp", 0)) == 8500,
		"each character keeps its own floor")
	end(five)

	# Persistence off: remembered for the run, nothing written.
	var off_root: String = throwaway("off")
	var off := Store.new(off_root, false)
	var off_slug: String = str(off.create({"name": "Testa"}).get("slug", ""))
	var six: Array = session(off, off_slug)
	v = six[0]
	floors = six[1]
	v.receive("Char.StatusVars", {"name": "Testa", "level": 10, "next-level-xp": 1000})
	v.receive("Char.Vitals", {"xp": 5000})
	end(six)
	check(not DirAccess.dir_exists_absolute(off_root), "persistence off writes nothing")
	var seven: Array = session(off, off_slug)
	v = seven[0]
	v.receive("Char.StatusVars", {"name": "Testa", "level": 10, "next-level-xp": 500})
	v.receive("Char.Vitals", {"xp": 5500})
	check(v.floor_remembered and near(v.xp_progress(), 0.5), "but the run itself still remembers it")
	end(seven)
	check(not DirAccess.dir_exists_absolute(off_root), "still nothing written")

	await level_checks()
	request_checks()

	await process_frame
	for path: String in roots:
		remove_tree(path)
	if failed:
		end_test(1)
		return
	print("PASS: the XP floor is kept per character in the profile, only ever lowered unless a level-up was watched or MUME's figures gave it, replaced for another level, recalled only once the character is named, said truthfully in the tooltip, and never written with persistence off; lacking travel points turn the line reddish; the level request is sent on entry, on a level-up and throttled after experience")
	end_test(0)

## MMapper.Char.Level: exact floors from MUME's own figures, and the travel points.
func level_checks() -> void:
	var at: String = throwaway("level")
	var store := Store.new(at, true)
	var slug: String = str(store.create({"name": "Testa"}).get("slug", ""))
	var one: Array = session(store, slug)
	var v: CharVitals = one[0]
	var floors: Floors = one[1]
	v.receive("Char.StatusVars", {"name": "Testa", "level": 20, "next-level-xp": 500})
	v.receive("Char.Vitals", {"xp": 10000, "tp": 100})
	check(not v.floor_exact and near(v.level_floor_xp, 10000.0), "level 20 first seen at 10000, inexact")
	v.receive("MMapper.Char.Level", {"level": 20, "xp": 10000, "neededXp": 500, "tp": 100, "neededTp": 50,
		"text": "MMXP 20 10000 500 100 50"})
	check(near(v.level_start(21), 10500.0) and not v.floor_exact,
		"the reply says where level 21 begins, and level 20's floor stays as it was")
	check(v.tp_to_level() == 50.0 and not v.lacks_tp() and "50 tp to the next level" in v.describe_xp()
		and "100 tp" in v.describe_xp(), "the travel points are in the tooltip: %s" % v.describe_xp())
	floors.flush()
	var kept: Dictionary = Store.read_json(store.folder(slug).path_join(Store.PROFILE_FILE))
	var starts: Variant = (kept.get(Floors.STARTS_FIELD, {}) as Dictionary).get("Testa", {})
	check(starts is Dictionary and int((starts as Dictionary).get("21", 0)) == 10500,
		"kept in the profile by level: %s" % str(kept.get(Floors.STARTS_FIELD)))
	# A level-up watched a little past the threshold: the floor is MUME's figure, not the xp then.
	v.receive("Char.Vitals", {"xp": 10620, "tp": 160})
	v.receive("Char.StatusVars", {"level": 21, "next-level-xp": 2000})
	check(near(v.level_floor_xp, 10500.0) and v.floor_exact and v.floor_from_mume
		and "since this level began (MUME's figures)" in v.describe_xp(),
		"at level 21 the floor is where MUME's figures said it begins: %s" % v.describe_xp())
	check(v.tp_to_level() < 0.0 and not v.lacks_tp(), "the reply about level 20 says nothing about level 21's travel points")
	end(one)

	# The next session at level 21 with more experience: the exact floor, not the lowest seen.
	var two: Array = session(store, slug)
	v = two[0]
	v.receive("Char.StatusVars", {"name": "Testa", "level": 21, "next-level-xp": 1000})
	v.receive("Char.Vitals", {"xp": 12000})
	check(near(v.level_floor_xp, 10500.0) and v.floor_exact and v.floor_from_mume and near(v.xp_progress(), 0.6),
		"a later session starts from level 21's exact floor, 60%% through: %.2f" % v.xp_progress())
	var frame := UnitFrame.new()
	frame.show_vitals(v)
	check(not frame.xp.lacking_tp and frame.xp.fill == XpBar.FILL, "the line keeps its colour while nothing is lacking")
	# The experience is there, the travel points are not: reddish, and the tooltip says why.
	v.receive("Char.Vitals", {"xp": 13000, "tp": 200})
	v.receive("Char.StatusVars", {"next-level-xp": 0})
	v.receive("MMapper.Char.Level", {"level": 21, "xp": 13000, "neededXp": 0, "tp": 200, "neededTp": 40,
		"text": "MMXP 21 13000 0 200 40"})
	frame.show_vitals(v)
	check(v.lacks_tp() and frame.xp.lacking_tp and frame.xp.fill == XpBar.LACKING_TP
		and "lacking travel points: 40 tp to the next level" in frame.tooltip_text,
		"only travel points lacking: the line turns reddish: %s" % frame.tooltip_text)
	# Travel points gained since the reply, as Char.Vitals says them, count off what is lacking.
	v.receive("Char.Vitals", {"tp": 230})
	check(v.tp_to_level() == 10.0 and v.lacks_tp(), "travel points gained since the reply count: %.0f still needed" % v.tp_to_level())
	v.receive("Char.Vitals", {"tp": 240})
	frame.show_vitals(v)
	check(not v.lacks_tp() and not frame.xp.lacking_tp, "and once they are there the colour goes")
	# Unknown figures colour nothing.
	v.receive("MMapper.Char.Level", {"level": 21, "xp": 13000, "neededXp": 0, "tp": 240, "text": "MMXP 21 13000 0 240 x"})
	frame.show_vitals(v)
	check(not v.lacks_tp() and not frame.xp.lacking_tp and v.tp_to_level() < 0.0 and "tp to the next level" not in v.describe_xp(),
		"no neededTp: unknown, no colour: %s" % v.describe_xp())
	v.receive("MMapper.Char.Level", {"level": 21, "xp": 13000, "tp": 240, "neededTp": 40, "text": "MMXP 21 13000 x 240 40"})
	frame.show_vitals(v)
	check(not v.lacks_tp() and not frame.xp.lacking_tp, "no neededXp: unknown, no colour")
	v.receive("MMapper.Char.Level", {"level": 20, "xp": 12500, "neededXp": 0, "tp": 240, "neededTp": 40, "text": ""})
	check(not v.lacks_tp() and v.level() == 21, "a late reply about another level and other experience colours nothing and moves no level")
	v.receive("MMapper.Char.Level", {"level": 20, "xp": 13000, "neededXp": 500, "tp": 240, "neededTp": 0, "text": "MMXP 20 13000 500 240 0"})
	check(v.level() == 20, "a reply at the experience the character has now is the level MUME says: a level lost")
	v.receive("MMapper.Char.Level", {"xp": 1, "text": "MMXP"})
	check(int(v.level_reply.get("level", 0)) == 20, "a reply without a level is not taken")
	var live_v := CharVitals.new()
	live_v.receive("Char.StatusVars", {"name": "Live", "level": 3, "next-level-xp": 7000})
	live_v.receive("Char.Vitals", {"xp": 3988, "tp": 506})
	live_v.receive("MMapper.Char.Level", {"level": 3, "xp": 3988, "neededXp": 3012, "tp": 506, "neededTp": 94})
	check(near(live_v.xp_to_level(), 3012.0), "xp_to_level prefers MMapper.Char.Level neededXp over cumulative StatusVars next-level-xp: %.0f" % live_v.xp_to_level())
	live_v.receive("Char.Vitals", {"xp": 4488})
	check(near(live_v.xp_to_level(), 2512.0), "xp gained since the level reply comes off neededXp: %.0f" % live_v.xp_to_level())
	live_v.receive("Char.Vitals", {"xp": 7000})
	check(near(live_v.xp_to_level(), 0.0) and near(live_v.xp_progress(), 1.0) and live_v.lacks_tp(),
		"xp crossing zero via Char.Vitals fills XP bar and flags lacking TP: %.0f" % live_v.xp_to_level())
	live_v.receive("MMapper.Char.Level", {"level": 3, "xp": 7000, "neededXp": 0, "tp": 580, "neededTp": 20})
	check(near(live_v.xp_to_level(), 0.0) and near(live_v.xp_progress(), 1.0) and live_v.lacks_tp()
		and "experience enough for the next level" in live_v.describe_xp(),
		"neededXp 0 fills XP bar and flags lacking TP even with cumulative next-level-xp: %s" % live_v.describe_xp())
	live_v.receive("Char.StatusVars", {"next-level-xp": null})
	live_v.receive("MMapper.Char.Level", {"level": 3, "xp": 7050, "neededXp": -50, "tp": 580, "neededTp": 20})
	check(near(live_v.xp_to_level(), 0.0) and near(live_v.xp_progress(), 1.0) and live_v.lacks_tp(),
		"negative neededXp with null next-level-xp still fills XP bar and flags lacking TP")
	live_v.receive("MMapper.Char.Level", {"level": 3, "xp": 6500, "neededXp": 500, "tp": 600, "neededTp": 0})
	check(near(live_v.tp_to_level(), 0.0) and near(live_v.tp_progress(), 1.0),
		"neededTp 0 fills TP bar even while XP is partial: %.2f" % live_v.tp_progress())
	live_v.drop_character()
	live_v.receive("Char.StatusVars", {"level": 3})
	live_v.receive("Char.Vitals", {"xp": 5000})
	check(live_v.xp_to_level() < 0.0, "drop_character clears previous level reply and _xp_at_reply")
	var stale_v := CharVitals.new()
	stale_v.receive("Char.StatusVars", {"level": 5})
	stale_v.receive("Char.Vitals", {"xp": 5000, "tp": 200})
	stale_v.receive("MMapper.Char.Level", {"level": 5, "xp": 4900, "neededXp": 100, "tp": 190, "neededTp": 10})
	check(near(stale_v.xp_to_level(), 100.0) and near(stale_v.tp_to_level(), 10.0) and not stale_v.lacks_tp(),
		"level reply below stale Char.Vitals does not falsely subtract neededXp or neededTp: xp=%.0f tp=%.0f" % [stale_v.xp_to_level(), stale_v.tp_to_level()])
	stale_v.free()
	var alone := CharVitals.new()
	alone.receive("MMapper.Char.Level", {"level": 12, "xp": 15000, "neededXp": 0, "tp": 300, "neededTp": 50})
	check(near(alone.xp_progress(), 1.0) and "experience enough for the next level" in alone.describe_xp(),
		"level reply alone with neededXp 0 fills XP bar without prior Char.Vitals xp or floor: %s" % alone.describe_xp())
	alone.receive("MMapper.Char.Level", {"level": 12, "xp": 15000, "neededXp": 0, "tp": 300, "neededTp": 0})
	check(near(alone.tp_progress(), 1.0), "level reply alone with neededTp 0 fills TP bar without prior Char.Vitals tp")
	alone.free()
	live_v.free()
	frame.free()
	end(two)

## CharLevelRequest: when the request goes, through a recorder standing in for MMapper (QuietRead's quiet command;
## its side is tests/quiet_read_smoke.gd).
func request_checks() -> void:
	var v := CharVitals.new()
	var request := LevelRequest.new()
	var sent: Array[String] = []
	var driving: Array[bool] = [false]
	var reader := QuietRead.new()
	reader.playing = true
	reader.quiet = 1
	reader.may_send = func() -> bool: return driving[0]
	settle_reads_at_once(reader)
	reader.send_package = func(package: String, payload: Variant) -> void:
		if package == Protocol.MMAPPER_INPUT_QUIET:
			sent.append(str((payload as Dictionary).get("text", "")))
			reader.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": (payload as Dictionary).get("id"), "status": "done", "lines": []})
	request.bind(v, reader)
	var state: Dictionary = {"upstream": "connected", "role": "driving"}
	request.on_session_state(state.merged({"game": "menu"}))
	check(sent.is_empty() and not request.playing, "nothing asked at the menu")
	request.on_session_state(state.merged({"game": "playing"}))
	check(sent.is_empty() and request.entry_due, "not driving: the entry's request waits")
	driving[0] = true
	request.on_session_state(state.merged({"game": "playing"}))
	check(sent == [LevelRequest.REQUEST] and not request.entry_due, "driving: asked once on entering the game: %s" % str(sent))
	request.on_session_state(state.merged({"game": "playing"}))
	check(sent.size() == 1, "and only once")
	# Experience: waits out the throttle.
	v.receive("Char.StatusVars", {"level": 10, "next-level-xp": 1000})
	v.receive("Char.Vitals", {"xp": 5000})
	check(not request.xp_due, "the first experience figure is not a change")
	v.receive("Char.Vitals", {"xp": 5100})
	var now: int = Time.get_ticks_msec()
	check(request.xp_due and not request.may_ask_for_xp(now), "a change right after a request waits for the throttle")
	check(request.may_ask_for_xp(request.last_sent_ms + LevelRequest.THROTTLE_MS), "and may go %d s after it" % (LevelRequest.THROTTLE_MS / 1000))
	check(not request.may_ask_for_xp(request.last_sent_ms + LevelRequest.THROTTLE_MS - 1000), "not a second before")
	reader.tick()
	request.last_sent_ms -= LevelRequest.THROTTLE_MS
	request._process(0.0)
	check(sent.size() == 2 and not request.xp_due, "after the throttle it goes, once: %d" % sent.size())
	request._process(0.0)
	check(sent.size() == 2, "and not again without another change")
	reader.tick()
	# A level-up: at once, throttle or not, fight or not.
	v.receive("Char.Vitals", {"opponent": "a burly orc", "xp": 6000})
	v.receive("Char.StatusVars", {"level": 11, "next-level-xp": 3000})
	check(sent.size() == 3 and not request.xp_due, "a level-up asks at once: %d" % sent.size())
	reader.tick()
	# Out of the game: nothing more, and a new entry asks again.
	request.on_session_state(state.merged({"game": "rented"}))
	v.receive("Char.Vitals", {"xp": 7000})
	request.last_sent_ms -= LevelRequest.THROTTLE_MS
	request._process(0.0)
	check(sent.size() == 3 and not request.playing, "nothing is asked out of the game")
	request.on_session_state(state.merged({"game": "playing"}))
	check(sent.size() == 4, "coming back in asks again")
	reader.tick()
	v.receive("Char.Vitals", {"xp": 3000})
	check(sent.size() == 5 and not request.xp_due, "an experience fall (a death, a drain) asks at once, for the level MUME says now: %d" % sent.size())
	request.on_session_state({"upstream": "disconnected", "role": "driving", "game": "unknown"})
	check(not request.playing, "MUME gone: stopped")
	request.free()
	reader.free()
	v.free()
