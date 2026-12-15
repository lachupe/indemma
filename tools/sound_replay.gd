extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const ORC: String = "a burly orc"
const MAN: String = "a tall man"
const YOU: String = "you"
const ROUND: float = 2.4
const FIGHT: Array[Array] = [
	[0.0, {"outcome": "hit", "actor": YOU, "target": ORC, "verb": "slash", "part": "body"}],
	[0.6, {"outcome": "hit", "actor": ORC, "target": YOU, "verb": "pound", "part": "head", "severity": "hard"}],
	[1.2, {"outcome": "parry", "actor": YOU, "target": ORC, "verb": "slash", "part": "body"}],
	[1.8, {"outcome": "miss", "actor": ORC, "target": YOU, "verb": "pound", "part": "body"}],
	[2.4, {"outcome": "hit", "actor": MAN, "target": ORC, "verb": "pierce", "part": "left leg"}],
	[3.0, {"outcome": "dodge", "actor": YOU, "target": ORC, "verb": "slash", "part": "body"}],
	[3.6, {"outcome": "parry", "detail": "block", "actor": ORC, "target": MAN, "verb": "pound", "part": "body"}],
	[4.2, {"outcome": "hit", "actor": ORC, "target": YOU, "verb": "pound", "part": "body", "severity": "extremely hard"}],
	[4.8, {"outcome": "hit", "actor": YOU, "target": ORC, "verb": "slash", "part": "head", "quality": "barely"}],
	[5.4, {"outcome": "hit", "actor": ORC, "target": MAN, "verb": "bite", "part": "right arm"}],
]

var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	var link := OfflineLink.new()
	link.attached = false
	link.driving = false
	link.open_state = ""
	app = await HeadlessWorld.boot(self, map_path, OverlaySchema.GAME_OVERLAY, link)
	while app.startup.is_active():
		await process_frame
	var room: String = HeadlessWorld.argument("room")
	if not room.is_empty():
		app.navigator.request_room(room, true)
	await HeadlessWorld.settle_ground(self, app, 90.0)
	link.feed([[Protocol.ROOM_CHARS_SET, [{"id": 10, "name": ORC, "position": "standing", "fighting": YOU},
		{"id": 11, "name": MAN, "position": "standing", "fighting": ORC}]]])
	await HeadlessWorld.frames(self, 30)
	var rounds: int = int(HeadlessWorld.argument("rounds", "4"))
	var last: float = TypedRead.num_of(FIGHT.back()[0])
	for turn: int in rounds:
		var began: float = Time.get_ticks_msec() / 1000.0
		for blow: Array in FIGHT:
			while Time.get_ticks_msec() / 1000.0 - began < TypedRead.num_of(blow[0]):
				await process_frame
			var event: Dictionary = (blow[1] as Dictionary).duplicate()
			event["kind"] = "blow"
			link.feed([[Protocol.MMAPPER_COMBAT_EVENT, event]])
		while Time.get_ticks_msec() / 1000.0 - began < last + ROUND:
			await process_frame
		var played: Array = app.contexts.ui.sound.shots.last.keys()
		played.sort()
		print("sound_replay: round %d of %d, sounds played so far: %s" % [turn + 1, rounds, ", ".join(played)])
	if HeadlessWorld.flag("tell"):
		app.contexts.ui.sound.notes.focused = func() -> bool: return false
		link.feed([[Protocol.COMM_CHANNEL_TEXT, {"channel": "tells", "talker": "Kili", "text": "Hello"}]])
		await HeadlessWorld.frames(self, 90)
	quit(0)
