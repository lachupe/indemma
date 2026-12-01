# tier: fast
extends "res://tests/test_support.gd"

# The player's followers as one list (FollowersState, src/runtime/session/followers_state.gd; TODO 12.0 step 4), synthetic:
# a GroupState alone, fed GMCP Group and MMapper's followers package by hand (receive(), and once through a link's
# signal), with a faked clock:
#   - the group alone: the list is the group's creatures, same ids, same order; `lost` by the `mapid` after a wait;
#     nothing else changes while the package never comes;
#   - the package alone: every field, an ungrouped follower with an id of its own that it keeps;
#   - both: one entry by label, by a name, two of a name paired once and kept; an ungrouped one after the grouped;
#     an id followed through current_id() when a follower is grouped;
#   - refusing and back to following, the count and the fresh "refused"; a replay's refusal not counted;
#   - lost and following again; the group's rooms beating the package's `here`;
#   - left and dead listed once, fading, then dropped; the mounted mount no loss;
#   - `reply` for every result, with who refused; `changed` once per change;
#   - clear(), by itself and with the group, and the group alone working again after it.
#
#   ./run.sh --headless --script tests/followers_state_smoke.gd

var failed: bool = false
var time: float = 1000.0
var emitted: int = 0
var replies: Array[Dictionary] = []

var group: GroupState
var state: FollowersState

func _initialize() -> void:
	call_deferred("run")

func fresh() -> void:
	if group != null:
		group.free()
	group = GroupState.new()
	state = group.following
	state.clock = func() -> float: return time
	state.changed.connect(func() -> void: emitted += 1)
	state.reply.connect(func(answer: Dictionary) -> void: replies.append(answer))
	emitted = 0
	replies.clear()

static func npc(id: int, name: String, extra: Dictionary = {}) -> Dictionary:
	var member: Dictionary = {"id": id, "name": name, "type": "npc", "mapid": 100, "hp": 100, "hp-string": "fine", "position": "standing"}
	member.merge(extra, true)
	return member

static func follower(name: String, label: String = "", state_word: String = "following", extra: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {"name": name, "label": label, "kind": "charmie", "here": state_word != "lost", "state": state_word, "since": 1000}
	entry.merge(extra, true)
	return entry

func package(followers: Array, reply: Dictionary = {}) -> void:
	var payload: Dictionary = {"followers": followers}
	if not reply.is_empty():
		payload["reply"] = reply
	group.receive(Protocol.MMAPPER_CHAR_FOLLOWERS, payload)

## The list as "id name·label state" words, for whole comparisons.
func words() -> Array[String]:
	var lines: Array[String] = []
	for entry: Dictionary in state.list():
		lines.append("%d %s%s %s" % [entry["id"], entry["name"], "" if str(entry["label"]).is_empty() else "·" + str(entry["label"]), entry["state"]])
	return lines

const YOU: Dictionary = {"id": 1, "name": "Tester", "type": "you", "mapid": 100}
const GANDALF: Dictionary = {"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100}

func run() -> void:
	group_alone()
	package_alone()
	merged()
	refusing()
	lost()
	left_and_dead()
	the_replies()
	clearing()
	group.free()
	if failed:
		end_test(1)
		return
	print("PASS: the followers' state: the group alone, the package alone, both merged, refusals, lost, left and dead, replies, clear")
	end_test(0)

func group_alone() -> void:
	fresh()
	check(state.list().is_empty() and not state.has_package and not state.all_lost() and state.next_change_at() == INF,
		"nothing known: no followers, nothing due")
	group.receive("Group.Set", [YOU, GANDALF, npc(30, "a mother eagle", {"label": "one"}), npc(31, "a black wolf", {"mapid": 200})])
	var list: Array[Dictionary] = state.list()
	check(words() == ["30 a mother eagle·one following", "31 a black wolf following"], "the group's creatures, its ids, its order: %s" % [words()])
	check(list[0]["member"] == group.members[30] and list[0]["grouped"] and list[0]["kind"] == "" and list[0]["said"] == ""
		and list[0]["refusals"] == 0 and not list[0]["refused"] and list[0]["fade"] == 1.0 and list[0]["here"] and not list[1]["here"],
		"an entry carries the member, and where it is")
	check(state.can_order(30) and not state.can_order(31) and not state.can_order(2) and not state.can_order(99) and state.entry(2).is_empty(),
		"one here can be ordered, one elsewhere not, a player is no follower")
	check(state.by_label("One").get("id") == 30 and state.by_label("two").is_empty() and state.by_label("").is_empty(), "by its label")
	check(is_equal_approx(state.next_change_at(), time + FollowersState.LOST_AFTER), "the wolf in another room is not called lost at once")
	time += FollowersState.LOST_AFTER + 0.1
	check(state.state_of(31) == "lost" and state.state_of(30) == "following" and not state.all_lost() and state.next_change_at() == INF,
		"after the wait it is lost, by its mapid: %s" % [words()])
	emitted = 0
	group.receive("Group.Update", {"id": 31, "mapid": 100})
	check(state.state_of(31) == "following" and state.is_here(31) and emitted == 1, "in the player's room again: following (%d changed)" % emitted)
	group.receive("Group.Update", {"id": 2, "position": "resting"})
	check(emitted == 1, "a player's update is no change of the followers")
	group.receive("Group.Update", {"id": 30, "mapid": 300})
	group.receive("Group.Update", {"id": 31, "mapid": 300})
	time += 2.0
	check(state.all_lost(), "both elsewhere: all lost")
	group.receive("Group.Update", {"id": 1, "mapid": null})
	check(state.is_here(30) and state.is_here(31) and state.own_room() == 0, "where the player's room is not known nobody is taken to be away")
	state.set_player_room(300)
	check(state.is_here(30) and state.own_room() == 300, "MMapper's position stands in for the player's own mapid")
	state.set_player_room(100)
	check(not state.is_here(30), "and tells a follower elsewhere")
	state.set_player_room(0)
	emitted = 0
	group.receive("Group.Remove", 31)
	check(words() == ["30 a mother eagle·one following"] and emitted == 1, "a creature that leaves the group is gone at once: no fading without the package")
	group.receive("Group.Set", [YOU, GANDALF])
	check(state.list().is_empty() and not state.has_package, "no creature in the group: no followers")

func package_alone() -> void:
	fresh()
	package([follower("a mother eagle")])
	var eagle: Dictionary = state.list()[0]
	check(state.has_package and emitted == 1 and words() == ["-1 a mother eagle following"], "the package alone: an ungrouped follower, with an id of its own: %s" % [words()])
	check(not eagle["grouped"] and eagle["kind"] == "charmie" and eagle["here"] and eagle["said"] == "following" and eagle["since"] == 1000.0
		and eagle["member"] == {"id": -1, "name": "a mother eagle", "label": "", "type": "npc"} and not eagle.has("last_order"),
		"its fields, and a Dictionary in a member's shape: %s" % [eagle])
	check(state.can_order(-1) and state.entry(-1)["name"] == "a mother eagle", "it can be ordered")
	package([follower("a mother eagle")])
	check(emitted == 1, "the same list again is no change")
	package([follower("a mother eagle", "one", "following", {"lastOrder": "assist"})])
	check(words() == ["-1 a mother eagle·one following"] and state.by_label("one")["id"] == -1 and state.entry(-1)["last_order"] == "assist" and emitted == 2,
		"labelled, it keeps its id: %s" % [words()])
	package([follower("a mother eagle", "one"), follower("a black wolf"), follower("a black wolf", "", "following", {"kind": "summoned"}),
		follower("Harle the Hobbit", "", "following", {"kind": "odd"})])
	check(words() == ["-1 a mother eagle·one following", "-2 a black wolf following", "-3 a black wolf following", "-4 Harle the Hobbit following"]
		and state.entry(-3)["kind"] == "summoned" and state.entry(-4)["kind"] == "unknown", "more of them, in the package's order: %s" % [words()])
	package([follower("a black wolf"), follower("a black wolf", "two", "following", {"kind": "summoned"}), follower("Harle the Hobbit")])
	check(words() == ["-2 a black wolf following", "-3 a black wolf·two following", "-4 Harle the Hobbit following"],
		"one gone from the list, one labelled: each keeps its id: %s" % [words()])
	package([{"name": 5}, "junk", {"label": "x"}, follower("a black wolf", "two")])
	check(words() == ["-3 a black wolf·two following"], "what is no follower is not listed: %s" % [words()])
	var before: int = emitted
	group.receive(Protocol.MMAPPER_CHAR_FOLLOWERS, {"reply": {}})
	group.receive(Protocol.MMAPPER_CHAR_FOLLOWERS, [])
	check(emitted == before and state.list().size() == 1, "a malformed package changes nothing")
	package([])
	check(state.list().is_empty() and state.has_package and emitted == before + 1, "an empty list: no followers")
	# Through a link, as the game hears it.
	fresh()
	var link := MumeLink.new()
	group.listen(link)
	link.receive('MMapper.Char.Followers {"followers":[{"here":true,"kind":"mount","label":"my","name":"a trained horse","since":1790841000,"state":"following"}]}')
	check(words() == ["-1 a trained horse·my following"] and state.list()[0]["kind"] == "mount", "heard through the link: %s" % [words()])
	link.free()

func merged() -> void:
	fresh()
	group.receive("Group.Set", [YOU, GANDALF, npc(30, "a mother eagle", {"label": "one"}), npc(31, "a black wolf")])
	package([follower("a black wolf"), follower("a mother eagle", "one", "following", {"lastOrder": "assist"}), follower("a hairy spider")])
	var list: Array[Dictionary] = state.list()
	check(words() == ["30 a mother eagle·one following", "31 a black wolf following", "-3 a hairy spider following"],
		"known to both, a follower is one entry; the ungrouped one after the grouped: %s" % [words()])
	check(list[0]["grouped"] and list[0]["said"] == "following" and list[0]["last_order"] == "assist" and list[0]["member"] == group.members[30]
		and list[0]["uid"] == -2 and list[1]["uid"] == -1 and not list[2]["grouped"] and list[2]["uid"] == -3,
		"by its label, and by its name where one of that name is in each")
	# The label: the group's own, else the package's.
	package([follower("a black wolf", "two"), follower("a mother eagle", "one"), follower("a hairy spider")])
	check(state.entry(31)["label"] == "two" and state.by_label("two")["id"] == 31, "the package's label for a member the group has none for")
	group.receive("Group.Update", {"id": 31, "label": "pet"})
	check(words() == ["30 a mother eagle·one following", "31 a black wolf·pet following", "-1 a black wolf·two following", "-3 a hairy spider following"],
		"two labels that contradict are two followers: %s" % [words()])
	group.receive("Group.Update", {"id": 31, "label": "two"})
	check(words() == ["30 a mother eagle·one following", "31 a black wolf·two following", "-3 a hairy spider following"], "and one again when they agree")
	# The spider is grouped: its id becomes the member's, and the old one leads to it.
	check(state.current_id(-3) == -3 and state.current_id(30) == 30, "an id that did not change is itself")
	group.receive("Group.Add", npc(33, "a hairy spider"))
	check(words() == ["30 a mother eagle·one following", "31 a black wolf·two following", "33 a hairy spider following"]
		and state.current_id(-3) == 33 and state.entry(33)["uid"] == -3, "grouped, the spider has the member's id: %s" % [words()])
	group.receive("Group.Remove", 33)
	check(words().back() == "-3 a hairy spider following" and state.current_id(33) == -3 and state.current_id(-3) == -3,
		"out of the group and still following, it has its own id back")
	# Two of a name: paired in order, the room agreeing with `here` first, and kept.
	fresh()
	group.receive("Group.Set", [YOU, npc(40, "a grey wolf", {"mapid": 200}), npc(41, "a grey wolf")])
	package([follower("a grey wolf"), follower("a grey wolf", "", "lost")])
	check(state.entry(41)["uid"] == -1 and state.entry(40)["uid"] == -2 and state.list().size() == 2,
		"two wolves in both: two entries, the one here with the one the package has here: %s" % [words()])
	group.receive("Group.Update", {"id": 40, "mapid": 100})
	group.receive("Group.Update", {"id": 41, "mapid": 200})
	check(state.entry(41)["uid"] == -1 and state.entry(40)["uid"] == -2, "a pairing once made is kept, whatever the rooms then say")
	package([follower("a grey wolf"), follower("a grey wolf", "", "lost"), follower("a grey wolf")])
	check(state.list().size() == 3 and state.entry(-3)["grouped"] == false, "a third wolf in the package alone is the ungrouped one")
	# Only the group's creature, with the package listing nobody: as it was.
	package([])
	check(state.list().size() == 2 and state.entry(40)["said"] == "" and state.entry(40)["uid"] == 0, "the package empty: the group's creatures as plain followers")

func refusing() -> void:
	fresh()
	group.receive("Group.Set", [YOU, npc(30, "a mother eagle", {"label": "one"}), npc(31, "a black wolf", {"label": "two"})])
	# A replay: refusing at a time not known.
	package([follower("a mother eagle", "one", "refusing", {"lastRefused": "ride donk"}), follower("a black wolf", "two")])
	var eagle: Dictionary = state.entry(30)
	check(eagle["state"] == "refusing" and eagle["refusals"] == 0 and not eagle["refused"] and eagle["last_refused"] == "ride donk" and replies.is_empty(),
		"the first list shows it refusing: the state, but no count and nothing fresh")
	package([follower("a mother eagle", "one", "following", {"lastOrder": "assist"}), follower("a black wolf", "two", "following", {"lastOrder": "assist"})],
		{"failed": [], "order": "assist", "result": "ok", "who": "followers"})
	check(state.state_of(30) == "following" and replies.size() == 1, "an order taken: following again")
	# Refused, with the order's reply.
	package([follower("a mother eagle", "one", "refusing", {"lastRefused": "ride donk"}), follower("a black wolf", "two", "following", {"lastOrder": "ride donk"})],
		{"failed": ["a mother eagle"], "order": "ride donk", "result": "failed", "who": "followers"})
	eagle = state.entry(30)
	check(eagle["state"] == "refusing" and eagle["refusals"] == 1 and eagle["refused"] and state.entry(31)["refusals"] == 0 and state.can_order(30),
		"refused: refusing, counted once, fresh; the wolf is not: %s" % [eagle])
	check(is_equal_approx(state.next_change_at(), time + FollowersState.REFUSED_SECONDS), "the fresh refusal ends by itself")
	time += 2.0
	package([follower("a mother eagle", "one", "refusing", {"lastRefused": "sleep"}), follower("a black wolf", "two")],
		{"failed": ["a mother eagle"], "order": "sleep", "result": "failed", "who": "one"})
	check(state.entry(30)["refusals"] == 2 and state.entry(30)["refused"], "refused again while refusing: counted twice")
	time += FollowersState.REFUSED_SECONDS + 0.1
	check(not state.entry(30)["refused"] and state.entry(30)["refusals"] == 2 and state.state_of(30) == "refusing",
		"after a few seconds it is no longer fresh; the state and the count stay")
	package([follower("a mother eagle", "one", "following", {"lastOrder": "assist"}), follower("a black wolf", "two")],
		{"failed": [], "order": "assist", "result": "ok", "who": "followers"})
	check(state.state_of(30) == "following" and state.entry(30)["refusals"] == 2 and not state.entry(30)["refused"], "it takes an order: following, the count kept")
	# A refusal with no order of the player's: no reply, counted by the change of state.
	var heard: int = replies.size()
	package([follower("a mother eagle", "one", "refusing"), follower("a black wolf", "two")])
	check(state.entry(30)["refusals"] == 3 and state.entry(30)["refused"] and replies.size() == heard, "a refusal without a reply is counted by the state's change")
	# A follower first known by its refusal.
	package([follower("a mother eagle", "one", "refusing"), follower("a black wolf", "two"), {"name": "Harle the Hobbit", "label": "", "kind": "unknown", "here": true, "state": "refusing"}])
	check(state.entry(-3)["refusals"] == 1 and state.entry(-3)["refused"] and not state.entry(-3).has("since"), "one first known by refusing is counted")
	# The count wears off.
	time += FollowersState.REFUSALS_SECONDS - 5.0
	check(state.entry(30)["refusals"] == 1 and state.next_change_at() < INF, "after five minutes only the newest refusals count: %d" % state.entry(30)["refusals"])
	time += 10.0
	emitted = 0
	state.tick()
	check(state.entry(30)["refusals"] == 0 and emitted == 1 and state.next_change_at() == INF and state.state_of(30) == "refusing",
		"then none, and tick() says so once; refusing still, as the package said")
	state.tick()
	check(emitted == 1, "a tick with nothing due changes nothing")
	# A bond made anew forgets the count.
	package([follower("a mother eagle", "one", "refusing"), follower("a black wolf", "two", "refusing")],
		{"failed": ["a black wolf"], "order": "rest", "result": "failed", "who": "two"})
	check(state.entry(31)["refusals"] == 1, "the wolf refuses")
	package([follower("a mother eagle", "one", "refusing"), follower("a black wolf", "two", "following", {"since": 2000})])
	check(state.entry(31)["refusals"] == 0 and state.state_of(31) == "following", "charmed anew (a new `since`): the count is gone")
	# Two of a name: the reply's `who`, then the refused order, says which.
	fresh()
	package([follower("a grey wolf", "one"), follower("a grey wolf", "two")])
	package([follower("a grey wolf", "one", "refusing", {"lastRefused": "rest"}), follower("a grey wolf", "two", "refusing", {"lastRefused": "sleep"})],
		{"failed": ["a grey wolf"], "order": "sleep", "result": "failed", "who": "two"})
	check(replies.back()["ids"] == [-2], "of two wolves refusing, the one the order named: %s" % [replies.back()["ids"]])
	package([follower("a grey wolf", "one", "refusing", {"lastRefused": "flee"}), follower("a grey wolf", "two", "refusing", {"lastRefused": "sleep"})],
		{"failed": ["a grey wolf"], "order": "flee", "result": "failed", "who": "followers"})
	check(replies.back()["ids"] == [-1], "or the one whose last refused order it is: %s" % [replies.back()["ids"]])

func lost() -> void:
	fresh()
	group.receive("Group.Set", [YOU, npc(30, "a mother eagle", {"label": "one", "mapid": null})])
	var left: Array[String] = []
	state.left_behind.connect(func(name: String) -> void: left.append(name))
	package([follower("a mother eagle", "one"), follower("a hairy spider")])
	package([follower("a mother eagle", "one", "lost"), follower("a hairy spider", "", "lost")])
	check(left == ["a mother eagle", "a hairy spider"], "G.11: each follower that turns lost is told once: %s" % [left])
	package([follower("a mother eagle", "one", "lost"), follower("a hairy spider", "", "lost")])
	check(left.size() == 2, "and not again while it stays lost")
	check(words() == ["30 a mother eagle·one lost", "-2 a hairy spider lost"] and state.all_lost() and not state.can_order(30) and not state.can_order(-2)
		and not state.is_here(30), "ACK! both lost, at once, and out of reach: %s" % [words()])
	package([follower("a mother eagle", "one"), follower("a hairy spider", "", "lost")])
	check(state.state_of(30) == "following" and state.can_order(30) and not state.all_lost() and state.entry(30)["since"] == 1000.0,
		"the eagle arrives: following again, `since` as it was")
	# The group's rooms beat the package's `here`.
	group.receive("Group.Update", {"id": 30, "mapid": 100})
	package([follower("a mother eagle", "one", "lost"), follower("a hairy spider", "", "lost")])
	check(state.is_here(30) and state.state_of(30) == "following", "lost by the package, in the player's room by the group: here")
	package([follower("a mother eagle", "one"), follower("a hairy spider", "", "following", {"here": false})])
	group.receive("Group.Update", {"id": 30, "mapid": 200})
	check(not state.is_here(30) and state.state_of(30) == "following" and not state.can_order(30) and not state.is_here(-2) and state.state_of(-2) == "following",
		"following by the package, in another room by the group (a flight): away, not yet called lost")
	time += FollowersState.LOST_AFTER + 0.1
	check(state.state_of(30) == "lost" and state.state_of(-2) == "lost" and state.entry(30)["said"] == "following" and state.all_lost(),
		"and lost after the wait; so is one that left the room by itself")
	package([follower("a mother eagle", "one", "refusing", {"here": false}), follower("a hairy spider")])
	check(state.state_of(30) == "lost" and state.entry(30)["said"] == "refusing" and state.state_of(-2) == "following", "lost comes before refusing")
	group.receive("Group.Update", {"id": 30, "mapid": 100})
	package([follower("a mother eagle", "one"), follower("a hairy spider")])
	check(state.state_of(30) == "following" and state.can_order(30), "back")
	group.receive("Group.Update", {"id": 30, "mapid": 200})
	package([follower("a mother eagle", "one", "lost"), follower("a hairy spider")])
	check(state.state_of(30) == "lost", "the package's lost and another room by the group agree: lost without the wait")

func left_and_dead() -> void:
	fresh()
	group.receive("Group.Set", [YOU, npc(30, "a mother eagle", {"label": "one"}), npc(31, "a black wolf", {"label": "two"}), npc(32, "a trained horse", {"label": "my"})])
	package([follower("a mother eagle", "one"), follower("a black wolf", "two"), follower("a trained horse", "my", "following", {"kind": "mount"}), follower("a wild dog")])
	emitted = 0
	# The eagle dies: in one message, and the group drops it too.
	package([follower("a mother eagle", "one", "dead"), follower("a black wolf", "two"), follower("a trained horse", "my", "following", {"kind": "mount"}), follower("a wild dog")])
	group.receive("Group.Remove", 30)
	var eagle: Dictionary = state.entry(30)
	check(words() == ["30 a mother eagle·one dead", "31 a black wolf·two following", "32 a trained horse·my following", "-4 a wild dog following"],
		"dead: listed once more, where it stood: %s" % [words()])
	check(eagle["fade"] == 1.0 and not eagle["here"] and not state.can_order(30) and state.by_label("one").is_empty() and not FollowersState.bound(eagle)
		and eagle["member"]["hp-string"] == "fine", "not to be ordered or found by its label; its member's last figures kept")
	check(is_equal_approx(state.next_change_at(), time), "a fading follower is due at every moment")
	time += FollowersState.FADE_SECONDS * 0.5
	check(is_equal_approx(state.entry(30)["fade"], 0.5), "half way it has half faded")
	package([follower("a black wolf", "two"), follower("a trained horse", "my", "following", {"kind": "mount"}), follower("a wild dog")])
	check(state.list().size() == 4 and state.state_of(30) == "dead", "the next list, without it, does not cut the fading short")
	time += FollowersState.FADE_SECONDS * 0.5 + 0.1
	check(state.list().size() == 3 and state.entry(30).is_empty(), "after the fade it is not listed")
	var before: int = emitted
	state.tick()
	check(emitted == before + 1 and state.next_change_at() == INF, "tick() drops it and says so")
	# The dog's bond ends: left, fading, gone.
	package([follower("a black wolf", "two"), follower("a trained horse", "my", "following", {"kind": "mount"}), follower("a wild dog", "", "left")])
	check(words() == ["31 a black wolf·two following", "32 a trained horse·my following", "-4 a wild dog left"], "left: shown once: %s" % [words()])
	time += FollowersState.FADE_SECONDS + 0.1
	state.tick()
	check(words() == ["31 a black wolf·two following", "32 a trained horse·my following"], "then dropped")
	# The horse is mounted: `left` in the package, and no loss.
	package([follower("a black wolf", "two"), follower("a trained horse", "my", "left", {"kind": "mount"})])
	check(words() == ["31 a black wolf·two following", "32 a trained horse·my following"] and state.entry(32)["said"] == "" and state.next_change_at() == INF,
		"the mount mounted goes `left` in the package: not shown as a loss, nothing fades: %s" % [words()])
	package([follower("a black wolf", "two")])
	package([follower("a black wolf", "two"), follower("a trained horse", "my", "following", {"kind": "mount", "since": 3000})])
	check(state.entry(32)["said"] == "following" and state.entry(32)["since"] == 3000.0, "led again, it is a follower of the package's once more")
	# An ungrouped mount mounted: gone without a trace. A mount that dies does fade.
	group.receive("Group.Remove", 32)
	check(words() == ["31 a black wolf·two following", "-5 a trained horse·my following"], "the horse out of the group: %s" % [words()])
	package([follower("a black wolf", "two"), follower("a trained horse", "my", "left", {"kind": "mount"})])
	check(words() == ["31 a black wolf·two following"], "mounted: gone at once")
	package([follower("a black wolf", "two"), follower("a trained horse", "my", "dead", {"kind": "mount"})])
	check(words().size() == 2 and words()[1].ends_with("a trained horse·my dead"), "a mount that died is shown dying: %s" % [words()])
	# Left while still a member of the group: after the fade the group's creature is listed again.
	time += 10.0
	state.tick()
	package([follower("a black wolf", "two", "left")])
	check(words() == ["31 a black wolf·two left"], "left, and still in the group: fading")
	time += FollowersState.FADE_SECONDS + 0.1
	state.tick()
	check(words() == ["31 a black wolf·two following"] and state.entry(31)["said"] == "", "then the group's creature again, as the group has it")

func the_replies() -> void:
	fresh()
	package([follower("a mother eagle", "one"), follower("a black wolf", "two")])
	emitted = 0
	var both: Array = [follower("a mother eagle", "one"), follower("a black wolf", "two")]
	package(both, {"failed": [], "order": "hit orc", "result": "ok", "who": "followers"})
	check(replies.size() == 1 and replies[0] == {"order": "hit orc", "who": "followers", "result": "ok", "failed": PackedStringArray(), "ids": []} and emitted == 1,
		"ok: %s" % [replies[0]])
	package([follower("a mother eagle", "one", "refusing", {"lastRefused": "ride donk"}), follower("a black wolf", "two")],
		{"failed": ["A mother eagle"], "order": "ride donk", "result": "failed", "who": "Followers"})
	check(replies.size() == 2 and replies[1]["result"] == "failed" and replies[1]["failed"] == PackedStringArray(["A mother eagle"]) and replies[1]["ids"] == [-1]
		and replies[1]["who"] == "followers", "failed, with who refused: %s" % [replies[1]])
	for result: String in ["none-here", "syntax", "asleep"]:
		package([follower("a mother eagle", "one", "refusing", {"lastRefused": "ride donk"}), follower("a black wolf", "two")],
			{"failed": [], "order": "" if result == "syntax" else "hit orc", "result": result, "who": "followers"})
		check(replies.back()["result"] == result and replies.back()["ids"].is_empty() and state.entry(-1)["refusals"] == 1, "%s: %s" % [result, replies.back()])
	check(replies.size() == 5, "one reply signal for each")
	package(both, {"failed": [], "order": "x", "result": "who-knows", "who": "followers"})
	package(both, {"order": "x"})
	check(replies.size() == 5, "a result that is not known is no reply")
	# The order of the signals: the list has changed by the time the reply is heard.
	var seen: Array[String] = []
	state.reply.connect(func(_answer: Dictionary) -> void: seen.append(state.state_of(-1)))
	package([follower("a mother eagle", "one", "refusing"), follower("a black wolf", "two")], {"failed": ["a mother eagle"], "order": "rest", "result": "failed", "who": "one"})
	check(seen == ["refusing"], "the reply is heard after the list changed")

func clearing() -> void:
	fresh()
	group.receive("Group.Set", [YOU, npc(30, "a mother eagle", {"label": "one"})])
	package([follower("a mother eagle", "one", "refusing"), follower("a hairy spider"), follower("a wild dog", "", "dead")])
	package([follower("a mother eagle", "one", "refusing"), follower("a hairy spider", "", "refusing")], {"failed": ["a hairy spider"], "order": "rest", "result": "failed", "who": "followers"})
	check(state.list().size() == 3 and state.entry(-2)["refusals"] == 1, "a list with a refusal and one fading")
	emitted = 0
	state.clear()
	check(not state.has_package and words() == ["30 a mother eagle·one following"] and emitted == 1 and state.next_change_at() == INF,
		"clear(): the package's followers, counts and fading are forgotten; the group's creature is all there is: %s" % [words()])
	package([follower("a hairy spider", "", "refusing")])
	check(state.list().back()["name"] == "a hairy spider" and state.list().back()["refusals"] == 0 and state.list().back()["state"] == "refusing", "the next first list is a replay again: its refusal is not counted")
	# With the group, as the explorer clears it when the character leaves the game.
	group.clear()
	check(state.list().is_empty() and not state.has_package and group.members.is_empty(), "GroupState.clear() clears it too")
	group.receive("Group.Set", [YOU, npc(30, "a mother eagle", {"label": "one"})])
	check(words() == ["30 a mother eagle·one following"], "and the group alone works again")
	group.receive("Group.Set", [YOU, npc(30, "a mother eagle", {"label": "one"})])
	package([follower("a mother eagle", "one", "refusing")])
	group.receive("Group.Set", [YOU, npc(30, "a mother eagle", {"label": "one"})])
	check(state.has_package and state.state_of(30) == "refusing", "a Group.Set does not forget the package")
