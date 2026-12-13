class_name AudioCommand
extends RefCounted

const VERBS: Array[String] = ["play", "loop", "stop", "list", "volume", "mute", "unmute"]
const VOLUMES: Dictionary[String, StringName] = {
	"master": SoundSettings.MASTER, "music": SoundSettings.MUSIC, "ambience": SoundSettings.AMBIENCE,
	"effects": SoundSettings.EFFECTS, "notify": SoundSettings.NOTIFY,
}
const MUTES: Dictionary[String, Array] = {
	"all": [SoundSettings.MUTE, true], "music": [SoundSettings.MUSIC_ON, false], "ambience": [SoundSettings.AMBIENCE_ON, false],
	"effects": [SoundSettings.EFFECTS_ON, false], "notify": [SoundSettings.NOTIFY_ON, false],
}
const ABOUT: String = "#audio {play|loop|stop|list|volume|mute|unmute} ...: the sounds of the catalogue and the mix (#help sound: each)"
const PAGES: Dictionary[String, String] = {
	"play": "#audio {play} {ID}: the catalogue's sound ID once, on its bus (#audio {list} gives the ids)",
	"loop": "#audio {loop} {ID}: the sound ID looping until #audio {stop} {ID}; up to 4 sounds can loop at once",
	"stop": "#audio {stop} {ID|all}: the sound ID stopped, or every sound a command started",
	"list": "#audio {list} [{TEXT}]: the catalogue's ids (those holding TEXT), with what each is, whether it has a file and whether it sounds now",
	"volume": "#audio {volume} {master|music|ambience|effects|notify} {0-100}: a volume, as Settings › Sound & Alerts sets it",
	"mute": "#audio {mute} {all|music|ambience|effects|notify}: every sound, the music, the ambience, the effects or the notifications off, as Settings › Sound & Alerts does",
	"unmute": "#audio {unmute} {all|music|ambience|effects|notify}: on again",
}

class Reply:
	var text: String = ""
	var bad: bool = false

	func _init(said: String, wrong: bool = false) -> void:
		text = said
		bad = wrong

var ports: Contexts

func _init(contexts: Contexts) -> void:
	ports = contexts

static func help_lines() -> String:
	var lines: PackedStringArray = [ABOUT]
	for verb: String in VERBS:
		lines.append(PAGES[verb])
	return "\n".join(lines)

func run(args: String) -> Reply:
	var words: PackedStringArray = CommandEngine.arguments(args)
	if words.is_empty():
		return Reply.new(help_lines())
	var verb: String = words[0].to_lower()
	if verb not in VERBS:
		return Reply.new("#audio: %s is no #audio command (%s)." % [words[0], ", ".join(VERBS)], true)
	var engine: SoundEngine = ports.ui.sound
	if engine == null or engine.commands == null:
		return Reply.new("#audio: there is no sound in this window.", true)
	var rest: PackedStringArray = words.slice(1)
	match verb:
		"play", "loop":
			return start(engine.commands, rest, verb == "loop")
		"stop":
			return stop(engine.commands, rest)
		"list":
			return listed(engine.commands, rest)
		"volume":
			return volume(engine.settings, rest)
	return mute(engine.settings, rest, verb == "mute")

func start(voices: CommandVoices, rest: PackedStringArray, looped: bool) -> Reply:
	var verb: String = "loop" if looped else "play"
	if rest.size() != 1:
		return Reply.new("#audio: " + PAGES[verb] + ".", true)
	var id: String = rest[0]
	match voices.start(id, looped):
		CommandVoices.Start.UNKNOWN:
			return Reply.new("#audio %s: no sound %s in the catalogue (#audio {list} gives the ids)." % [verb, id], true)
		CommandVoices.Start.NO_FILE:
			return Reply.new("#audio %s: %s has no sound file yet (%s)." % [verb, id, TypedRead.text(voices.sounds.entry(id), "status")], true)
		CommandVoices.Start.FULL:
			return Reply.new("#audio loop: up to %d sounds can loop at once and all %d loop now; each loops until #audio {stop} {ID}, so stop one first." % [CommandVoices.LOOPS, CommandVoices.LOOPS], true)
		CommandVoices.Start.SILENT:
			return Reply.new("#audio %s: sound is off in this run." % verb, true)
	return Reply.new("#audio: %s %s." % [id, "loops" if looped else "plays"])

func stop(voices: CommandVoices, rest: PackedStringArray) -> Reply:
	if rest.size() != 1:
		return Reply.new("#audio: " + PAGES["stop"] + ".", true)
	if rest[0].to_lower() == "all":
		return Reply.new("#audio: %d stopped." % voices.stop_all())
	if not voices.sounds.has(rest[0]):
		return Reply.new("#audio stop: no sound %s in the catalogue (#audio {list} gives the ids)." % rest[0], true)
	var stopped: int = voices.stop(rest[0])
	return Reply.new("#audio: %s stopped." % rest[0] if stopped > 0 else "#audio: %s was not sounding." % rest[0])

func listed(voices: CommandVoices, rest: PackedStringArray) -> Reply:
	var wanted: String = " ".join(rest).to_lower()
	var ids: Array = voices.sounds.sounds.keys()
	ids.sort()
	var lines: PackedStringArray = []
	for id: Variant in ids:
		var entry: Dictionary = voices.sounds.entry(str(id))
		if not wanted.is_empty() and not str(id).to_lower().contains(wanted) and not TypedRead.text(entry, "what").to_lower().contains(wanted):
			continue
		var file: String = "file" if not voices.sounds.files(str(id)).is_empty() else \
			("by " + voices.sounds.playable(str(id)) if not voices.sounds.playable(str(id)).is_empty() else "no file")
		var now: String = ", looping" if voices.looping(str(id)) else ", playing" if voices.sounding(str(id)) else ""
		lines.append("%s: %s (%s, %s%s)" % [id, TypedRead.text(entry, "what"), TypedRead.text(entry, "status"), file, now])
	if lines.is_empty():
		return Reply.new("#audio list: no sound holds %s." % wanted, true)
	return Reply.new("Sounds (%d):\n%s" % [lines.size(), "\n".join(lines)])

func volume(settings: SoundSettings, rest: PackedStringArray) -> Reply:
	if rest.size() != 2 or not VOLUMES.has(rest[0].to_lower()) or not rest[1].is_valid_int() \
			or rest[1].to_int() < 0 or rest[1].to_int() > 100:
		return Reply.new("#audio: " + PAGES["volume"] + ".", true)
	settings.set_value(VOLUMES[rest[0].to_lower()], rest[1].to_int() / 100.0)
	return Reply.new("#audio: %s volume %d." % [rest[0].to_lower(), rest[1].to_int()])

func mute(settings: SoundSettings, rest: PackedStringArray, off: bool) -> Reply:
	var verb: String = "mute" if off else "unmute"
	if rest.size() != 1 or not MUTES.has(rest[0].to_lower()):
		return Reply.new("#audio: " + PAGES[verb] + ".", true)
	var which: Array = MUTES[rest[0].to_lower()]
	var key: StringName = which[0]
	var muted_value: bool = which[1]
	settings.set_value(key, muted_value if off else not muted_value)
	return Reply.new("#audio: %s %s." % [rest[0].to_lower(), "muted" if off else "on"])
