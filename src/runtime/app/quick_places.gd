class_name QuickPlaces
extends RefCounted

var engine: CommandEngine
var bar: QuickButtons
var inputs: HudInputs
var playing: Callable = Callable()
var names_of: Callable = Callable()
var chars: Callable = Callable()
var objects: Callable = Callable()
var _laid: Dictionary[String, Array] = {}

static func room_names(map: MapCatalogue, id: String) -> PackedStringArray:
	var names: PackedStringArray = []
	if map == null or not map.rooms.has(id):
		return names
	var server: String = str(map.rooms[id].get("server_id", ""))
	if not server.is_empty():
		names.append(RoomKey.server(server))
	if map.lineage_state == "same":
		names.append(MapCatalogue.lineage_key(id))
	names.append(RoomKey.LOCAL_PREFIX + id)
	names.append(id)
	return names

func start(on_bar: QuickButtons, room: Callable) -> void:
	bar = on_bar
	inputs = HudInputs.on(bar, &"hud.quick_places", sync)
	inputs.follow(func() -> Object: return bar, ["cleared"])
	inputs.follow(chars, ["occupant_added", "occupant_updated", "occupant_removed", "occupants_reset"])
	inputs.follow(objects, ["objects_changed"])
	inputs.fact(is_playing)
	inputs.fact(room)

func release() -> void:
	engine = null
	playing = Callable()
	names_of = Callable()
	chars = Callable()
	objects = Callable()

func is_playing() -> bool:
	var now: bool = playing.is_valid() and playing.call()
	return now

func read() -> void:
	_laid.clear()
	var rank: int = 0
	for layer: InputProfile in engine.layers():
		for id: String in layer.quicks:
			var line: QuickLine = layer.quicks[id]
			if not _laid.has(line.where()):
				_laid[line.where()] = []
			_laid[line.where()].append([rank, line])
			rank += 1
	if inputs != null:
		inputs.touch()

func lines_at(place: String, words: PackedStringArray) -> Array[QuickLine]:
	var ranked: Dictionary[int, QuickLine] = {}
	for word: String in words:
		for held: Array in _laid.get("%s %s" % [place, word], []):
			var rank: int = held[0]
			ranked[rank] = held[1]
	var order: Array[int] = []
	for rank: int in ranked:
		order.append(rank)
	order.sort()
	var by_label: Dictionary[String, QuickLine] = {}
	for rank: int in order:
		by_label[ranked[rank].label] = ranked[rank]
	var out: Array[QuickLine] = []
	for label: String in by_label:
		if not by_label[label].is_off():
			out.append(by_label[label])
	return out

func mob_here(word: String) -> bool:
	var here: RoomChars = chars.call()
	if here == null:
		return false
	for id: int in here.answering(word):
		if not RoomChars.is_player(here.occupants[id]):
			return true
	return false

func item_here(word: String) -> bool:
	var ground: GroundItems = objects.call()
	if ground == null:
		return false
	var named: PackedStringArray = ground.items
	if ground.from_contents:
		named = PackedStringArray()
		for object: Dictionary in ground.objects:
			named.append(GroundItems.shown_name(object))
	for one: String in named:
		if RoomChars.answers_to({"name": one}, word):
			return true
	return false

func sync() -> void:
	var found: Array[QuickButtons.Entry] = []
	if is_playing():
		var here: PackedStringArray = names_of.call(QuickLine.HERE)
		add_entries(found, QuickLine.ROOM, here)
		for where: String in _laid:
			var place: String = where.get_slice(" ", 0)
			var word: String = where.get_slice(" ", 1)
			if (place == QuickLine.MOB and mob_here(word)) or (place == QuickLine.ITEM and item_here(word)):
				add_entries(found, place, PackedStringArray([word]))
	bar.show_present(found)

func add_entries(found: Array[QuickButtons.Entry], place: String, words: PackedStringArray) -> void:
	for line: QuickLine in lines_at(place, words):
		var entry := QuickButtons.Entry.new()
		entry.key = "%s %s %s" % [place, words[0], line.label]
		entry.label = line.label
		entry.command = line.command
		entry.priority = line.priority
		found.append(entry)

func words_of(line: QuickLine) -> PackedStringArray:
	if line.place == QuickLine.ROOM:
		return names_of.call(line.word)
	return PackedStringArray([line.word])

static func unknown_room(line: QuickLine) -> String:
	return "the room you stand in is not known" if line.word == QuickLine.HERE else "no room %s" % line.word

static func refused_rule(command: String, place: String) -> QuickButtons.Reply:
	return QuickButtons.Reply.new("%s %s: an action, a timer or a script changes no saved button; #quick -for 30 LABEL=COMMAND stands for this session." % [command, place], true)

func save(args: String) -> QuickButtons.Reply:
	var line: QuickLine = QuickLine.read(args)
	if not line.error.is_empty():
		return QuickButtons.Reply.new(line.error, true)
	if line.is_off():
		return QuickButtons.Reply.new("#quick %s wants LABEL=COMMAND (#unquick %s LABEL takes it away)." % [line.place, line.place], true)
	var words: PackedStringArray = words_of(line)
	if words.is_empty():
		return QuickButtons.Reply.new("#quick -room: %s." % unknown_room(line), true)
	var layer: InputProfile = written_in(line, words)
	if layer == null:
		return QuickButtons.Reply.new()
	line.word = words[0]
	line.layer = ""
	var before: PackedStringArray = []
	for word: String in words:
		var id: String = "%s %s %s" % [line.place, word, line.label]
		if layer.quicks.has(id):
			before.append(layer.quicks[id].line())
			layer.quicks.erase(id)
	layer.quicks[line.key()] = line
	if before != PackedStringArray([line.line()]):
		engine.changed.emit("quicks", layer)
	return QuickButtons.Reply.new("%s (%s).%s" % [line.line(), layer.name, hidden_by(layer, line, words)])

func take(args: String) -> QuickButtons.Reply:
	var line: QuickLine = QuickLine.head_of(args)
	line.label = line.rest
	if not line.error.is_empty():
		return QuickButtons.Reply.new(line.error.replace("#quick", "#unquick"), true)
	if not QuickButtons.valid_label(line.label):
		return QuickButtons.Reply.new("#unquick %s wants a LABEL (#quick lists them)." % line.place, true)
	var words: PackedStringArray = words_of(line)
	if words.is_empty() and line.word != QuickLine.HERE:
		words = PackedStringArray([line.word])
	if words.is_empty():
		return QuickButtons.Reply.new("#unquick -room: %s." % unknown_room(line), true)
	if not stands_in_file(line, words):
		return QuickButtons.Reply.new("No saved quick button %s for %s %s." % [line.label, line.place, words[0]])
	var layer: InputProfile = written_in(line, words)
	if layer == null:
		return QuickButtons.Reply.new()
	for word: String in words:
		layer.quicks.erase("%s %s %s" % [line.place, word, line.label])
	read()
	var hidden: String = hidden_by(layer, line, words)
	var switched_off: bool = hidden.is_empty() and stands_in_file(line, words)
	if switched_off:
		line.word = words[0]
		line.layer = ""
		layer.quicks[line.key()] = line
	engine.changed.emit("quicks", layer)
	return QuickButtons.Reply.new("Quick button %s of %s %s %s (%s).%s" % [line.label, line.place, words[0],
		"switched off" if switched_off else "removed", layer.name, hidden])

func stands_in_file(line: QuickLine, words: PackedStringArray) -> bool:
	return lines_at(line.place, words).any(func(one: QuickLine) -> bool: return one.label == line.label)

func holder_of(line: QuickLine, words: PackedStringArray) -> InputProfile:
	var layers: Array[InputProfile] = engine.layers()
	layers.reverse()
	for layer: InputProfile in layers:
		for word: String in words:
			if layer.quicks.has("%s %s %s" % [line.place, word, line.label]):
				return layer
	return null

func written_in(line: QuickLine, words: PackedStringArray) -> InputProfile:
	if not line.layer.is_empty():
		return engine.layer_of(line.layer)
	var holder: InputProfile = holder_of(line, words)
	var played: bool = not engine.character.character.is_empty()
	if holder == engine.character or (holder != null and played and holder.under == engine.character.name):
		return engine.character
	return engine.core

func hidden_by(layer: InputProfile, line: QuickLine, words: PackedStringArray) -> String:
	var holder: InputProfile = holder_of(line, words)
	var layers: Array[InputProfile] = engine.layers()
	if holder == null or layers.find(holder) <= layers.find(layer):
		return ""
	return " The one in %s stands over it." % holder.name

func listing() -> String:
	var said: Dictionary[String, String] = {}
	for layer: InputProfile in engine.layers():
		for id: String in layer.quicks:
			var line: QuickLine = layer.quicks[id]
			said[id] = "%s %s (%s)" % [id, "off" if line.is_off() else "= " + line.command, layer.name]
	return "Saved, each only in its place: " + ("none" if said.is_empty() else "\n" + "\n".join(PackedStringArray(said.values())))
