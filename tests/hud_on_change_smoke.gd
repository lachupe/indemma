# tier: fast
extends "res://tests/test_support.gd"

const TESTER: Dictionary = {"id": 1, "name": "Tester", "hp": 90, "maxhp": 100}
const ROOM: Array = [
	{"id": 11, "name": "a man of the Tower guard", "type": "npc"},
	{"id": 13, "name": "an orc", "type": "npc"},
	{"id": 14, "name": "an orc", "type": "npc"},
]
const IDLE_FRAMES: int = 30

var failed: bool = false
var clock_now: float = 1000.0
var hud: Hud
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var model: ActionModel

func record(_text: String) -> bool:
	return true

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)

func build() -> void:
	hud = Hud.new()
	root.add_child(hud)
	hud.attach(ConsolePanel.new(), [])
	vitals = CharVitals.new()
	modes = CharModes.new()
	sheet = CharSheet.new()
	chars = RoomChars.new()
	group = GroupState.new()
	feed = CombatFeed.new()
	director = CombatDirector.new()
	for node: Node in [vitals, modes, sheet, chars, group, feed, director]:
		hud.add_child(node)
	var now: Callable = func() -> float: return clock_now
	chars.clock = now
	director.targets.pick_clock = now
	director.feed = feed
	director.vitals = vitals
	director.chars = chars
	director.group = group
	director.watch_pick()
	var gate: SessionGate = SessionGate.playing_when(func() -> bool: return true)
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, gate)
	hud.skill_buttons.load_entries(ActionButtons.read_dummy("skills"))
	hud.spell_buttons.load_entries(ActionButtons.read_dummy("spells"))
	model = ActionModel.new()
	model.clock = now
	model.load_rules()
	hud.bind_actions(model, gate)

func pieces() -> Array[HudInputs]:
	return [hud.target.inputs, hud.skill_buttons.inputs, hud.spell_buttons.inputs, hud.extra_buttons.inputs, hud.orders.inputs]

func counts() -> Array[int]:
	var found: Array[int] = []
	for inputs: HudInputs in pieces():
		found.append(inputs.repaints)
	return found

func run() -> void:
	root.size = Vector2i(1600, 900)
	build()
	await settle(3)
	say("Char.StatusVars", {"name": "Tester", "level": 10})
	say("Char.Vitals", {"hp": 90, "maxhp": 100, "mp": 80, "maxmp": 100, "mood": "normal", "position": "standing", "opponent": null})
	say("Group.Set", [TESTER])
	say("Room.Chars.Set", ROOM)
	director.targets.select(13)
	await settle(4)
	check(not hud.target.visible and hud.variables.target_value.text == "target: Orc", "Stats shows the picked orc once its inputs changed")
	check(hud.variables.target_value.has_meta(&"action_flash"), "the target chip lights up when the target is set")
	hud.variables.target_value.remove_meta(&"action_flash")
	hud.variables.refresh()
	check(not hud.variables.target_value.has_meta(&"action_flash"), "and not again while the target stays")
	var before: Array[int] = counts()
	await settle(IDLE_FRAMES)
	var after: Array[int] = counts()
	for index: int in range(before.size()):
		check(after[index] == before[index], "%s repaints nothing in %d frames where no input changed (%d -> %d)" % [
			pieces()[index].owner_name, IDLE_FRAMES, before[index], after[index]])
	say("Char.Vitals", {"hp": 70, "maxhp": 100})
	say("Room.Chars.Set", ROOM.slice(0, 2))
	director.targets.select(11)
	await settle(1)
	var moved: Array[int] = counts()
	for index: int in range(after.size()):
		check(moved[index] - after[index] == 1, "%s repaints once in the frame its inputs changed, however many changed (%d)" % [
			pieces()[index].owner_name, moved[index] - after[index]])
	var guard: String = RoomChars.title(ROOM[0])
	check(hud.target.target.text == guard, "the fight line shows the new pick after one repaint (%s, shows %s)" % [
		guard, hud.target.target.text])
	await settle(4)
	before = counts()
	say("Room.Chars.Set", [ROOM[1], ROOM[0]])
	await settle(1)
	after = counts()
	for index: int in range(before.size()):
		check(after[index] - before[index] == 1, "%s repaints for a room told in another order (%d)" % [
			pieces()[index].owner_name, after[index] - before[index]])
	var looked: Array[int] = []
	var step: Callable = func(_delta: float) -> bool:
		looked.append(Engine.get_process_frames())
		return true
	for inputs: HudInputs in pieces():
		check(inputs.driver == hud and not inputs.is_processing(), "%s under a Hud is run by the Hud alone" % inputs.owner_name)
	hud.target.inputs.animate(step)
	await settle(IDLE_FRAMES)
	var twice: int = 0
	for index: int in range(1, looked.size()):
		if looked[index] == looked[index - 1]:
			twice += 1
	check(looked.size() >= IDLE_FRAMES - 1 and twice == 0, "a piece under a Hud is looked at once a frame (%d steps in %d frames, %d frames twice)" % [
		looked.size(), IDLE_FRAMES, twice])
	hud.queue_free()
	await settle(2)
	end_test(1 if failed else 0)
