class_name SpaceNames
extends RefCounted

# A space found by what people call it (FEAT.83, docs/tasks/archive/space-model/DESIGN.md 4.3): its name, or one of its `aliases`,
# the nicknames players use ("vellum" for the troll place west of the Slag Pit, where the vellum scroll loads; set with
# `salias`, kept in the hand's layer). One lookup for the editor (sselect, mframe), the Spaces section and the map's
# search. A hand's name or alias wins over a name the rules gave: of the spaces a word matches, those a hand named so
# come first. Reads the laid-out spaces only (MapLayout.frames.spaces); keeps nothing.

## A space's nicknames, as its entry has them (every layer merged, the hand's over the rules').
static func aliases_of(layout: MapLayout, id: StringName) -> Array[String]:
	var found: Array[String] = []
	var record: Dictionary = layout.frames.spaces.get(id, {})
	var entry: Dictionary = TypedRead.dict_of(record.get("entry", {}))
	if entry.get("aliases") is Array:
		for alias: Variant in TypedRead.arr(entry, "aliases"):
			found.append(str(alias))
	return found

## Whether a hand said `word` of the space: its name in a hand's entry, or one of its aliases.
static func hand_says(layout: MapLayout, id: StringName, word: String) -> bool:
	var record: Dictionary = layout.frames.spaces.get(id, {})
	var hand: Dictionary = TypedRead.dict_of(record.get("hand", {}))
	if str(hand.get("name", "")).to_lower() == word:
		return true
	for alias: String in aliases_of(layout, id):
		if alias.to_lower() == word:
			return true
	return false

## The spaces whose name or an alias is `text` (any case; with `partly`, holds it), a hand's naming first, then by id.
static func find(layout: MapLayout, text: String, partly: bool = false) -> Array[StringName]:
	var word: String = text.strip_edges().to_lower()
	var by_hand: Array[StringName] = []
	var by_rule: Array[StringName] = []
	if word.is_empty() or layout == null:
		return []
	for id: StringName in layout.frames.spaces:
		var said: Array[String] = [str((layout.frames.spaces[id] as Dictionary).get("name", ""))]
		said.append_array(aliases_of(layout, id))
		var hand_word: String = ""
		for name: String in said:
			var lowered: String = name.to_lower()
			if lowered == word or (partly and lowered.contains(word)):
				hand_word = lowered
				break
		if hand_word.is_empty():
			continue
		if hand_says(layout, id, hand_word):
			by_hand.append(id)
		else:
			by_rule.append(id)
	by_hand.sort_custom(func(a: StringName, b: StringName) -> bool: return str(a) < str(b))
	by_rule.sort_custom(func(a: StringName, b: StringName) -> bool: return str(a) < str(b))
	return by_hand + by_rule

## The space a word names: a space's id as it is, else the first space find() gives for it (a whole name or alias); &""
## for none.
static func resolve(layout: MapLayout, text: String) -> StringName:
	var id := StringName(text.strip_edges())
	if layout == null or id.is_empty() or layout.frames.spaces.has(id):
		return id
	var found: Array[StringName] = find(layout, text)
	return found[0] if not found.is_empty() else &""

## A space's name with its aliases, as a list shows it: "The Troll Den (vellum)".
static func label(layout: MapLayout, id: StringName) -> String:
	var name: String = str(TypedRead.dict_of(layout.frames.spaces.get(id, {})).get("name", id))
	var aliases: Array[String] = aliases_of(layout, id)
	return name if aliases.is_empty() else "%s (%s)" % [name, ", ".join(PackedStringArray(aliases))]
