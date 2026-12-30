# tier: fast
extends "res://tests/test_support.gd"

# The client's own reads sent quietly (QuietRead, docs/current/session-and-protocol.md, "Transcript filter and quiet reads"; the spec's section 36). Synthetic: a
# link that is never opened and is handed MMapper's packages by hand, recorders for what goes out, the helper on a
# clock the test moves. No map, no MUME, no MMapper.
#   - with `quiet` in the session's state the read goes as MMapper.Input.Quiet with an id, and the reply with that
#     id ends it; a reply with another id does not;
#   - one request is out at a time: a second line waits and goes with the first's reply, the same line again is
#     dropped, and no more than four wait;
#   - a read that was refused or failed, or cut short by the player's typing, gives one line for the Info tab, in
#     the warning colour and plain words; one that was done, or ended with the link or the game, gives none; nothing
#     is sent again;
#   - nothing goes while this client does not drive, or with no character in the game; leaving the game, and
#     losing the link, end what waits without a word and without a send; a reply that never comes is given up;
#   - KnownSkills and CharLevelRequest through it: `prac`, bare, and the level request's line, with
#     MMapper.Char.Skills and MMapper.Char.Level doing what they did; a refused `prac` is not asked again.
#
#   ./run.sh --headless --script tests/quiet_read_smoke.gd

const LevelRequest = preload("res://src/runtime/session/char_level_request.gd")
const CharItems = preload("res://src/runtime/session/char_items.gd")

var failed: bool = false
var link: OfflineLink
var reads: QuietRead
var filter: TranscriptFilter
## What went out: [package, payload] each.
var packages: Array = []
## The Info tab's lines as the filter writes them: [text, colour] each.
var info: Array = []
## The replies the test's own callback was handed.
var replies: Array[Dictionary] = []
var driving: bool = true
var t: float = 100.0

const PLAYING: Dictionary = {"game": "playing", "upstream": "connected", "role": "driving", "quiet": 1, "hidden": 1}

func build() -> void:
	link = OfflineLink.new()
	link.set_process(false)
	reads = QuietRead.new()
	filter = TranscriptFilter.new()
	for node: Node in [link, reads, filter]:
		root.add_child(node)
	link.set_process(false)
	reads.set_process(false)
	reads.clock = func() -> float: return t
	reads.may_send = func() -> bool: return driving
	reads.send_package = func(package: String, payload: Variant) -> void: packages.append([package, payload])
	reads.listen(link)
	filter.level_command = LevelRequest.REQUEST
	filter.write = func(text: String, color: String) -> void: info.append([text, color])
	filter.listen(link, reads)

func remember(reply: Dictionary) -> void:
	replies.append(reply)

func last_id() -> String:
	return str((packages[-1][1] as Dictionary).get("id", ""))

func reply(id: String, text: String, status: String, reason: String = "", lines: Array = []) -> void:
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": id, "text": text, "status": status, "reason": reason, "lines": lines,
		"paged": false, "complete": status == "done"}]])

func next_turn() -> void:
	t += QuietRead.SETTLE_SECONDS
	reads.tick()

func run() -> void:
	dispatch_results()
	dialog_reads()
	build()
	the_quiet_command()
	closed_window()
	one_at_a_time()
	after_a_fast_reply()
	the_player_takes_over()
	every_status()
	when_nothing_goes()
	the_skills()
	the_stat()
	the_carried()
	pressed_refused()
	the_level()
	for node: Node in [link, reads, filter]:
		node.queue_free()
	if not failed:
		print("PASS: the client's own reads go as MMapper.Input.Quiet, one at a time, never again by themselves, a refusal or a failure said in Info; prac and the level request go through it")
	end_test(1 if failed else 0)

func dialog_reads() -> void:
	var reader := QuietRead.new()
	var at: Array[float] = [100.0]
	var sent: Array[Dictionary] = []
	var finished: Array[Dictionary] = []
	reader.clock = func() -> float: return at[0]
	reader.send_package = func(_package: String, payload: Dictionary) -> void: sent.append(payload)
	reader.ended.connect(func(value: Dictionary) -> void: finished.append(value))
	reader.playing = true
	reader.quiet = 4
	reader.ask_dialog("show 2", Callable())
	check(sent.size() == 1 and not sent.back().has("bracket"), "an older connection sees an ordinary shop read")
	reader.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": reader.out.id, "text": "show 2", "status": "done"})
	reader.quiet = 5
	for text: String in ["show 2", "examine inventory.2.pouch", "stat", "score", "prac"]:
		at[0] += 6.0
		reader.ask_dialog(text, Callable())
		var payload: Dictionary = sent.back()
		check(payload.text == text and payload.get("bracket") == true, "dialog read asks for boundaries: " + text)
		reader.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": payload.id, "text": text, "processed": true,
			"status": "done", "complete": false})
		check(reader.settled() and finished.back().status == "failed", "processed but incomplete ends without success")
		reader.ask_dialog("show 3", Callable())
		check(not sent.back().has("bracket"), "two more markers cannot fit the instant read budget")
		reader.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": reader.out.id, "text": "show 3", "status": "done"})
	at[0] += 6.0
	reader.ask("stat", Callable(), AutoCommands.SOURCE_CHARACTER_SHEET)
	check(not sent.back().has("bracket"), "a background stat still uses one command")
	reader.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": reader.out.id, "text": "stat", "status": "done"})
	at[0] += 6.0
	check(reader.ask_container("examine corpse", Callable(), reader, false), "one immediate container request")
	var count: int = sent.size()
	check(sent.back().get("container") == true and sent.back().get("auto") == true, "container asks for typed proof")
	check(not reader.ask_container("examine bag", Callable(), reader, true), "a second selector never waits in a queue")
	at[0] += QuietRead.CONTAINER_ANSWER_SECONDS
	reader.tick()
	check(finished.back().status == "failed" and reader.out.is_empty() and sent.size() == count, "lost closing marker times out once")
	reader.free()

func dispatch_results() -> void:
	var first := QuietRead.new()
	var second := QuietRead.new()
	var notes: Array[String] = []
	var ids: Array[String] = []
	for reader: QuietRead in [first, second]:
		reader.on_session_state(PLAYING)
		reader.clock = func() -> float: return t
		reader.send_package = func(_package: String, payload: Dictionary) -> void: ids.append(payload["id"])
		reader.ask("info")
	check(ids.size() == 2 and ids[0] != ids[1] and ids[0].begins_with("indemma-") and ids[0].length() <= 128,
		"two clients start with distinct quiet ids")
	var answer: Dictionary = {"id": ids[0], "status": "done", "text": "info"}
	second.receive(Protocol.MMAPPER_INPUT_REPLY, answer)
	check(second.reading(), "a broadcast reply leaves another client's read alone")
	second.free()
	first.note = func(said: String, _source: String) -> void: notes.append(said)
	first.send_package = func(_package: String, _payload: Dictionary) -> bool: return false
	check(first.ask("stat", remember) == QuietRead.Way.QUIET, "a queued request is owed a reply")
	first.receive(Protocol.MMAPPER_INPUT_REPLY, answer)
	t += QuietRead.SETTLE_SECONDS
	first.tick()
	check(not first.reading() and replies.size() == 1 and replies[0].get("reason") == "not sent" and replies[0].get("local"),
		"a rejected queued send ends locally once")
	t += QuietRead.SETTLE_SECONDS
	check(first.ask("prac", remember, AutoCommands.SOURCE_SKILLS) == QuietRead.Way.NONE and replies.size() == 1,
		"an immediate send failure leaves no callback pending")
	first.gate = SessionGate.new()
	check(first.ask("stat", remember) == QuietRead.Way.NONE and first.gate.quiet_from < 0.0, "a rejected player read leaves the quiet timer alone")
	first.gate.room_fight_source = func() -> bool: return true
	check(first.ask("prac", remember, AutoCommands.SOURCE_SKILLS) == QuietRead.Way.HELD, "the gate can hold the next request")
	first.gate = null
	first.tick()
	check(not first.reading() and replies.size() == 2 and replies[1].get("reason") == "not sent"
		and first.sent_quiet == 1 and notes.is_empty(), "a held request ends too and no rejected send is logged or counted")
	t += QuietRead.SETTLE_SECONDS
	first.send_package = func(_package: String, payload: Dictionary) -> bool:
		first.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": payload["id"], "text": "prac", "status": "done"})
		return true
	check(first.ask("prac", remember, AutoCommands.SOURCE_SKILLS) == QuietRead.Way.QUIET and replies.size() == 2,
		"a synchronous answer waits until the caller has recorded the request")
	first.tick()
	check(not first.reading() and replies.size() == 3 and replies[2].get("status") == "done"
		and first.sent_quiet == 2 and notes.size() == 1, "the next request finishes once")
	t += QuietRead.SETTLE_SECONDS
	first.send_package = func(_package: String, _payload: Dictionary) -> bool:
		first.stop()
		first.on_session_state(PLAYING)
		first.send_package = func(_key: String, _body: Dictionary) -> bool: return true
		first.ask("score")
		return false
	check(first.ask("stat", remember) == QuietRead.Way.NONE and first.waiting_for("score")
		and replies.size() == 4 and replies[3].get("status") == "stopped", "a send interrupted by reconnect leaves the new request alone")
	first.free()
	replies.clear()

func the_quiet_command() -> void:
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	check(reads.quiet == 1 and reads.playing, "the session's state says the quiet command is there, and a character plays")
	check(reads.ask("prac", remember) == QuietRead.Way.QUIET, "a read goes as a quiet command")
	check(packages.size() == 1 and packages[0][0] == Protocol.MMAPPER_INPUT_QUIET and (packages[0][1] as Dictionary).get("text") == "prac"
		and not last_id().is_empty() , "MMapper.Input.Quiet with an id and the line: %s" % [packages])
	var id: String = last_id()
	reply("someone-elses", "stat", "done", "", ["OB: 60%"])
	check(replies.is_empty() and not reads.out.is_empty(), "a reply with another id does not end it")
	reply(id, "prac", "done", "", ["You have 0 practice sessions left.", "Skill / Spell", "Bash  Fair"])
	check(replies.size() == 1 and replies[0].get("status") == "done" and reads.out.is_empty(), "the reply with its id ends it, and whoever asked is told")
	check(info.is_empty(), "a read that was done writes nothing")
	reply(id, "prac", "refused", "busy")
	check(replies.size() == 1 and info.is_empty() and packages.size() == 1, "the same id again, late, is nobody's: nothing told, written or sent")

func closed_window() -> void:
	next_turn()
	packages.clear()
	replies.clear()
	var owner := Node.new()
	check(reads.ask("stat", remember, "", "", false, owner) == QuietRead.Way.QUIET, "window sends a read")
	var sent: String = last_id()
	reads.cancel_pending(owner)
	reads.cancel_pending(owner)
	owner.free()
	check(reads.ask("info", remember) == QuietRead.Way.QUIET and packages.size() == 1, "wait for the old wire reply")
	reply(sent, "stat", "done")
	check(replies.size() == 1 and replies[0]["status"] == "stopped", "the closed window only sees cancellation")
	next_turn()
	reply(last_id(), "info", "done")
	check(replies.size() == 2 and replies[1]["status"] == "done", "the next request still completes")

func one_at_a_time() -> void:
	next_turn()
	packages.clear()
	replies.clear()
	check(reads.ask("prac", remember) == QuietRead.Way.QUIET and packages.size() == 1, "one request out")
	var first: String = last_id()
	check(reads.ask("prac", remember) == QuietRead.Way.NONE and packages.size() == 1, "the same line again while it is out is dropped")
	check(reads.ask(LevelRequest.REQUEST, remember) == QuietRead.Way.QUIET and packages.size() == 1, "another line waits its turn: nothing more is out")
	check(reads.ask(LevelRequest.REQUEST, remember) == QuietRead.Way.NONE, "and the same line again while it waits is dropped")
	for word: String in ["stat", "score", "time"]:
		reads.ask(word)
	check(reads.queue.size() == QuietRead.QUEUE_LIMIT and reads.ask("who") == QuietRead.Way.NONE and packages.size() == 1,
		"no more than %d wait" % QuietRead.QUEUE_LIMIT)
	reply(first, "prac", "done")
	next_turn()
	check(packages.size() == 2 and (packages[1][1] as Dictionary).get("text") == LevelRequest.REQUEST and last_id() != first,
		"the reply sends the next, with an id of its own: %s" % [packages[1]])
	for count: int in range(4):
		reply(last_id(), "x", "done")
		next_turn()
	check(packages.size() == 5 and reads.out.is_empty() and reads.queue.is_empty(), "each reply sends the next until none waits")
	check(replies.size() == 2, "and each asker with a callback heard once: %d" % replies.size())

func after_a_fast_reply() -> void:
	next_turn()
	packages.clear()
	replies.clear()
	info.clear()
	reads.ask("prac")
	reads.ask("stat", remember)
	t += 0.1
	reply(last_id(), "prac", "done")
	reads.tick()
	check(packages.size() == 1 and reads.waiting_for("stat"), "after a reply in 0.1 s the next read waits: MMapper is not idle yet")
	check(reads.ask("time") == QuietRead.Way.QUIET and packages.size() == 1, "so does a read asked for just after the reply")
	t += QuietRead.SETTLE_SECONDS - 0.05
	reads.tick()
	check(packages.size() == 1, "still within the half second")
	t += 0.05
	reads.tick()
	check(packages.size() == 2 and (packages[1][1] as Dictionary).get("text") == "stat", "then it goes: %s" % [packages])
	reply(last_id(), "stat", "refused", QuietRead.NOT_IDLE)
	check(replies.is_empty() and info.is_empty() and packages.size() == 2, "refused as not idle, the player typed meanwhile: not lost, nothing said")
	next_turn()
	check(packages.size() == 3 and (packages[2][1] as Dictionary).get("text") == "stat", "it is tried once more, before the others: %s" % [packages])
	reply(last_id(), "stat", "refused", QuietRead.NOT_IDLE)
	check(replies.size() == 1 and info.size() == 1, "refused again: told and said, once: %s" % [info])
	next_turn()
	check(packages.size() == 4 and (packages[3][1] as Dictionary).get("text") == "time", "and not a third time: the next goes")
	reply(last_id(), "time", "done")
	next_turn()
	info.clear()

func the_player_takes_over() -> void:
	var gate := SessionGate.new()
	var fight: Array[bool] = [true]
	gate.clock = func() -> float: return t
	gate.room_fight_source = func() -> bool: return fight[0]
	reads.gate = gate
	var known := KnownSkills.new()
	root.add_child(known)
	known.clock = func() -> float: return t
	known.reader = reads
	known.playing = true
	packages.clear()
	replies.clear()
	check(known.ask(AutoCommands.SOURCE_SKILLS) and packages.is_empty() and reads.holds("prac"), "the login's prac is held")
	check(known.request() and packages.size() == 1 and (packages[0][1] as Dictionary).get("text") == "prac", "Refresh skills sends it at once: %s" % [packages])
	check(reads.held.is_empty() and known.outstanding(), "nothing is held any more, the answer is waited for")
	check(not known.request() and packages.size() == 1, "and a second press sends no second one")
	reply(last_id(), "prac", "done")
	check(not known.outstanding(), "the reply ends the wait")
	next_turn()
	reads.ask("info", remember, AutoCommands.SOURCE_CHARACTER_SHEET)
	reads.ask("info")
	check(replies.size() == 1 and replies[0].get("status") == "stopped" and packages.size() == 2, "another asker whose read is taken over is told")
	reply(last_id(), "info", "done")
	next_turn()
	reads.gate = null
	packages.clear()
	reads.ask("stat")
	check(known.ask(AutoCommands.SOURCE_SKILLS) and packages.size() == 1 and reads.holds("prac"), "the login's prac waits behind another read")
	check(known.request() and reads.queue.size() == 1 and not bool(reads.queue[0]["auto"]), "Refresh skills makes it the player's own, once")
	reply(last_id(), "stat", "done")
	next_turn()
	check(packages.size() == 2 and (packages[1][1] as Dictionary).get("text") == "prac", "and it goes in its turn: %s" % [packages])
	reply(last_id(), "prac", "done")
	next_turn()
	known.free()

## Each status and reason: its line for Info, in the warning colour, in plain words ("" for none: the link or the
## game went, which explains itself); and nothing sent again.
func every_status() -> void:
	var cases: Array = [
		["refused", "busy", "prac: not read (MMapper busy with another request)"],
		["refused", "not idle", "prac: not read (MUME busy)"],
		["refused", "pager open", "prac: not read (MUME's pager is open)"],
		["refused", "not allowed", "prac: not read (MMapper does not send that quietly)"],
		["refused", "invalid arguments", "prac: not read (MMapper could not read the request)"],
		["refused", "observing", "prac: not read (another client drives the session)"],
		["refused", "not connected", "prac: not read (MUME is not connected)"],
		["refused", "not in the game", "prac: not read (no character is in the game)"],
		["refused", "echo off", "prac: not read (MUME is asking for a pass phrase)"],
		["failed", "timeout", "prac: not read (no reply from MUME)"],
		["failed", "no reply", "prac: not read (MUME gave no reply)"],
		["failed", "overlapping command", "prac: not read (another command got in its way; MUME's answer is in Main)"],
		["stopped", "player input", "prac: cut short (you typed while it was being read)"],
		["stopped", "too many pages", "prac: cut short (the reply is too long)"],
		["stopped", "disconnected", ""],
		["stopped", "session released", ""],
		["stopped", "left the game", ""],
		["stopped", "echo changed", ""],
		["refused", "fight", ""],
		["stopped", "fight", ""],
		["failed", "something new", "prac: not read (something new)"],
	]
	for case: Array in cases:
		packages.clear()
		info.clear()
		replies.clear()
		next_turn()
		reads.ask("prac", remember)
		reply(last_id(), "prac", case[0], case[1])
		if str(case[2]).is_empty():
			check(info.is_empty(), "%s, %s: no line" % [case[0], case[1]])
		else:
			check(info.size() == 1 and info[0][0] == case[2] and info[0][1] == TranscriptFilter.WARNING_COLOR, "%s, %s: %s" % [case[0], case[1], info])
		check(packages.size() == 1 and reads.out.is_empty() and replies.size() == 1 and replies[0].get("status") == case[0],
			"  whoever asked is told, and nothing is sent again")
	info.clear()
	next_turn()
	reads.ask(LevelRequest.REQUEST)
	reply(last_id(), LevelRequest.REQUEST, "refused", "not idle")
	check(info.size() == 1 and info[0][0] == "level and experience: not read (MUME busy)", "the level request's: %s" % [info])
	packages.clear()
	info.clear()
	replies.clear()
	next_turn()
	reads.ask("prac", remember)
	reads.ask("stat")
	t += QuietRead.ANSWER_SECONDS - 1.0
	reads._process(0.0)
	check(not reads.out.is_empty() and packages.size() == 1, "a reply is waited for")
	t += 2.0
	reads._process(0.0)
	check(replies.size() == 1 and replies[0].get("status") == "failed" and info.size() == 1 and info[0][0] == "prac: not read (MMapper did not answer)",
		"after %d s without one the request is given up: %s" % [int(QuietRead.ANSWER_SECONDS), info])
	check(packages.size() == 2 and (packages[1][1] as Dictionary).get("text") == "stat", "and the one waiting goes; the lost one is not sent again")
	reply(last_id(), "stat", "done")

func when_nothing_goes() -> void:
	next_turn()
	packages.clear()
	replies.clear()
	info.clear()
	driving = false
	check(reads.ask("prac", remember) == QuietRead.Way.NONE and packages.is_empty(), "not driving: nothing goes")
	driving = true
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "menu"}, true)]])
	check(reads.ask("prac", remember) == QuietRead.Way.NONE and packages.is_empty(), "no character in the game: nothing goes")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	reads.ask("prac", remember)
	reads.ask("stat", remember)
	driving = false
	reply(last_id(), "prac", "done")
	next_turn()
	check(packages.size() == 1 and replies.size() == 2 and replies[1].get("status") == "refused" and bool(replies[1].get("local", false)),
		"a turn that comes while this client does not drive is ended here: %s" % [replies])
	check(info.size() == 1 and info[0][0] == "stat: not read (this client could not send it)", "and said: %s" % [info])
	driving = true
	# Leaving the game ends what waits, without a word and without a send.
	packages.clear()
	replies.clear()
	info.clear()
	reads.ask("prac", remember)
	reads.ask("stat", remember)
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "rented"}, true)]])
	check(replies.size() == 2 and replies.all(func(one: Dictionary) -> bool: return one.get("status") == "stopped")
		and reads.out.is_empty() and reads.queue.is_empty(), "leaving the game ends what waits: %s" % [replies])
	check(packages.size() == 1 and info.is_empty(), "nothing is sent for it and nothing written")
	# So does losing the link.
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	replies.clear()
	reads.ask("prac", remember)
	link.link_state_changed.emit("disconnected")
	check(replies.size() == 1 and reads.out.is_empty() and not reads.playing and reads.quiet == 0, "the link going ends it, and nothing is known of MMapper any more")
	check(reads.ask("prac") == QuietRead.Way.NONE, "and nothing goes until a character plays again")

## KnownSkills through it: the bare prac, the table by its package as before.
func the_skills() -> void:
	var known := KnownSkills.new()
	root.add_child(known)
	known.clock = func() -> float: return t
	known.reader = reads
	known.listen(link)
	var changes: Array[int] = [0]
	known.changed.connect(func() -> void: changes[0] += 1)
	packages.clear()
	info.clear()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	check(packages.is_empty() and known.due, "in the game, no room yet: nothing is sent")
	link.feed([[Protocol.ROOM_INFO, {"id": 100, "name": "A street"}]])
	check(packages.size() == 1 and packages[0][0] == Protocol.MMAPPER_INPUT_QUIET and (packages[0][1] as Dictionary).get("text") == "prac"
		and known.outstanding(), "the first room: one quiet prac, bare, as MMapper.Input.Quiet: %s" % [packages])
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 4, "complete": true, "paged": true, "rows": [
		{"name": "Bash", "knowledge": "Fair", "class": "Warrior"}, {"name": "Kick", "knowledge": "Good", "class": "Warrior"}]}]])
	check(known.known and known.whole and known.knows("bash") == ActionFacts.YES and known.knowledge("kick") == "Good"
		and known.sessions_left == 4 and not known.outstanding(), "MMapper.Char.Skills is the table, as before, and answers it")
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"complete": true, "paged": false, "rows": [
		{"name": "Cure light", "knowledge": "Superb", "class": "Cleric", "mana": 10}]}]])
	check(known.rows.size() == 2 and known.knows("cure light") == ActionFacts.NO,
		"the example table in `help train`, with no sessions line before it, is not the character's list: %s" % [known.rows.keys()])
	var before: int = changes[0]
	reply(last_id(), "prac", "done", "", ["You have 4 practice sessions left.", "Bash  Fair", "Kick  Good"])
	check(known.rows.size() == 2 and changes[0] == before, "the reply after it changes nothing: its lines are not read")
	link.feed([[Protocol.ROOM_INFO, {"id": 101, "name": "A lane"}]])
	check(packages.size() == 1, "and no second prac with the next room")
	next_turn()
	check(known.request() and packages.size() == 2 and known.outstanding(), "Refresh skills sends one")
	check(not known.request() and packages.size() == 2, "never two outstanding")
	reply(last_id(), "prac", "refused", "busy")
	check(not known.outstanding() and known.knows("bash") == ActionFacts.YES and changes[0] > before, "a refusal ends the wait and leaves what is known")
	check(info.size() == 1 and info[0][0] == "prac: not read (MMapper busy with another request)", "and is said in Info: %s" % [info])
	for id: int in range(102, 108):
		link.feed([[Protocol.ROOM_INFO, {"id": id, "name": "A lane"}]])
	t += 3600.0
	reads._process(0.0)
	check(packages.size() == 2, "nothing is sent again by itself: not with later rooms, not with time")
	# A first request refused: not owed again, the Refresh is the player's.
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "menu"}, true)]])
	known.forget()
	packages.clear()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	link.feed([[Protocol.ROOM_INFO, {"id": 100, "name": "A street"}]])
	reply(last_id(), "prac", "refused", "not idle")
	link.feed([[Protocol.ROOM_INFO, {"id": 101, "name": "A lane"}]])
	check(packages.size() == 1 and not known.due and not known.known, "the session's one prac, refused, is not sent again with the next room")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "menu"}, true)]])
	known.forget()
	next_turn()
	packages.clear()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	link.feed([[Protocol.ROOM_INFO, {"id": 100, "name": "A street"}]])
	check(packages.size() == 1 and known.outstanding(), "a fresh game: one quiet prac, outstanding")
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 4, "complete": true, "rows": [{"name": "Bash", "knowledge": "Fair"}]}]])
	check(known.known, "its table is kept as it arrives")
	reply(last_id(), "prac", "done")
	check(known.known and not known.outstanding(), "and MMapper's reply ends the wait")
	# A skill improved by use: the one MUME names, else the one last used from a slot; the next table forgets it.
	link.feed([[Protocol.MMAPPER_CHAR_IMPROVED, {"skill": "awareness", "text": "You feel your awareness improve."}]])
	check(known.improved_since("Awareness") and not known.improved_since("bash"), "a named improvement marks its skill")
	known.note_used("Bash")
	link.feed([[Protocol.MMAPPER_CHAR_IMPROVED, {"skill": null, "text": "Yes! You're beginning to get the idea."}]])
	check(known.improved_since("bash"), "an unnamed one marks the skill just used")
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 4, "complete": true, "rows": [{"name": "Bash", "knowledge": "Fair"}]}]])
	check(not known.improved_since("bash") and not known.improved_since("awareness"), "and the next table forgets both")
	known.free()

## CharStatRequest through it (FIX.30): one quiet `stat` with the first room, never again that session.
func the_stat() -> void:
	var stat := CharStatRequest.new()
	root.add_child(stat)
	stat.reader = reads
	stat.listen(link)
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "menu"}, true)]])
	next_turn()
	packages.clear()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	check(packages.is_empty() and stat.due, "stat: in the game, no room yet, nothing is sent")
	link.feed([[Protocol.ROOM_INFO, {"id": 100, "name": "A street"}]])
	check(packages.size() == 1 and (packages[0][1] as Dictionary).get("text") == "stat" and stat.sent == 1,
		"the first room: one quiet stat: %s" % [packages])
	reply(last_id(), "stat", "done", "", ["OB: 50%, DB: 20%, PB: 10%."])
	link.feed([[Protocol.ROOM_INFO, {"id": 101, "name": "A lane"}]])
	check(packages.size() == 1 and stat.sent == 1, "and no second stat with the next room")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "menu"}, true)]])
	next_turn()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	link.feed([[Protocol.ROOM_INFO, {"id": 100, "name": "A street"}]])
	check(stat.sent == 2, "back in the game from the menu: one more")
	reply(last_id(), "stat", "done", "", [])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "menu"}, true)]])
	stat.free()

func the_carried() -> void:
	var stat := CharStatRequest.new()
	var items := CharItems.new()
	root.add_child(stat)
	root.add_child(items)
	items.set_process(false)
	items.listen(link)
	stat.reader = reads
	stat.carried = items
	stat.listen(link)
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "menu"}, true)]])
	next_turn()
	packages.clear()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	link.feed([[Protocol.ROOM_INFO, {"id": 100, "name": "A street"}]])
	var asked: Array[String] = []
	for step: int in 3:
		if reads.out.is_empty():
			break
		var text: String = str(reads.out.text)
		asked.append(text)
		if text == "equipment":
			link.feed([[Protocol.MMAPPER_CHAR_EQUIPMENT, {"owner": "you", "items": []}]])
		elif text == "inventory":
			link.feed([[Protocol.MMAPPER_CHAR_INVENTORY, {"owner": "you", "peek": false, "items": []}]])
		reply(last_id(), text, "done")
		next_turn()
	check(asked == ["stat", "equipment", "inventory"], "after login both lists are asked once: %s" % [asked])
	check(items.equipment_known and items.inventory_known, "and both are known")
	link.feed([[Protocol.ROOM_INFO, {"id": 101, "name": "A lane"}]])
	check(packages.size() == 3, "and not again with the next room: %s" % [packages])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "menu"}, true)]])
	next_turn()
	packages.clear()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	link.feed([[Protocol.ROOM_INFO, {"id": 100, "name": "A street"}]])
	check(packages.size() == 1 and str(reads.out.text) == "stat", "lists still known are not asked again: %s" % [packages])
	reply(last_id(), "stat", "done")
	next_turn()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "menu"}, true)]])
	stat.free()
	items.free()

func pressed_refused() -> void:
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "menu"}, true)]])
	next_turn()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	packages.clear()
	replies.clear()
	reads.ask("equipment", remember, AutoCommands.SOURCE_INVENTORY, "", false, null, Callable(), false, true)
	check(packages.size() == 1, "a pressed read goes: %s" % [packages])
	var reasons: Array[String] = ["not idle", "fight", "busy", "fight", "fight", "busy", "not idle"]
	for attempt: int in reasons.size():
		reply(last_id(), "equipment", "refused", reasons[attempt])
		reads.tick()
		check(replies.is_empty() and packages.size() == attempt + 1,
			"refused as %s, the press is not over and waits for the settle: %s" % [reasons[attempt], packages])
		next_turn()
		check(packages.size() == attempt + 2, "and it is asked again: %s" % [packages])
	reply(last_id(), "equipment", "done")
	next_turn()
	check(replies.size() == 1 and replies[0].get("status") == "done" and packages.size() == reasons.size() + 1,
		"answered, it is over: %s, %s" % [replies, packages])

## CharLevelRequest through it: its line as it was, MMapper.Char.Level as before.
func the_level() -> void:
	var vitals := CharVitals.new()
	var request: Node = LevelRequest.new()
	root.add_child(vitals)
	root.add_child(request)
	request.set_process(false)
	vitals.listen(link)
	request.bind(vitals, reads)
	link.session_state_changed.connect(request.on_session_state)
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "menu"}, true)]])
	next_turn()
	packages.clear()
	info.clear()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	check(packages.size() == 1 and packages[0][0] == Protocol.MMAPPER_INPUT_QUIET
		and (packages[0][1] as Dictionary).get("text") == "info MMXP %l %x %X %t %T" and request.sent == 1,
		"entering the game: the level request, its line as it was, as MMapper.Input.Quiet: %s" % [packages])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	check(packages.size() == 1, "and only once")
	link.feed([[Protocol.MMAPPER_CHAR_LEVEL, {"level": 56, "xp": 45370716, "neededXp": 1029284, "tp": 271013, "neededTp": 0,
		"text": "MMXP 56 45370716 1029284 271013 0"}]])
	check(int(vitals.level_reply.get("level", 0)) == 56 and int(vitals.level_reply.get("neededXp", 0)) == 1029284,
		"MMapper.Char.Level is read as before: %s" % [vitals.level_reply])
	link.feed([[Protocol.MMAPPER_TERMINAL_HIDDEN, {"kind": "quiet.command", "id": last_id(), "command": LevelRequest.REQUEST, "count": 1}]])
	reply(last_id(), LevelRequest.REQUEST, "done", "", ["MMXP 56 45370716 1029284 271013 0"])
	check(info.is_empty(), "and nothing is said of it: %s" % [info])
	request.free()
	vitals.free()
