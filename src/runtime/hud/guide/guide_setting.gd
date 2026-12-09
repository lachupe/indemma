class_name GuideSetting
extends RefCounted

const CHOICES: StringName = &"choices"
const CHECK: StringName = &"check"
const TICK: StringName = &"tick"

class Choice extends RefCounted:
	var words: String = ""
	var chosen: bool = false
	var enabled: bool = true
	var id: StringName = &""
	var on: bool = true
	var preview: Callable

var form: StringName = &""
var where: String = ""
var choices: Array[Choice] = []
var registry: MenuRegistry
var spec: Dictionary = {}


static func of(page_spec: Variant, menu: MenuRegistry) -> GuideSetting:
	if not page_spec is Dictionary or menu == null:
		return null
	var made := GuideSetting.new()
	made.registry = menu
	made.spec = page_spec
	if made.spec.has("choices"):
		made.form = CHOICES
		made.where = path_words(TypedRead.text(made.spec, "choices", ""))
	elif made.spec.has("check"):
		made.form = CHECK
	elif made.spec.has("tick"):
		made.form = TICK
	else:
		return null
	made.refresh()
	return made if not made.choices.is_empty() else null


static func all_of(page: Dictionary, menu: MenuRegistry) -> Array[GuideSetting]:
	var out: Array[GuideSetting] = []
	for spec: Variant in TypedRead.arr(page, "settings"):
		var made: GuideSetting = of(spec, menu)
		if made != null:
			out.append(made)
	return out


func previewed() -> bool:
	return not choices.is_empty() and choices.all(func(choice: Choice) -> bool: return choice.preview.is_valid())


func name_words() -> String:
	var parts: PackedStringArray = where.split(" › ", false)
	return parts[parts.size() - 1] if not parts.is_empty() else ""


static func path_words(path: String) -> String:
	return " › ".join(path.split("/", false))


func refresh() -> void:
	choices.clear()
	match form:
		CHOICES:
			for entry: MenuRegistry.Entry in registry.entries(TypedRead.text(spec, "choices", "")):
				if entry.kind == MenuRegistry.Kind.RADIO:
					choices.append(_choice(entry.label, entry, true, entry.is_ticked()))
		CHECK:
			var entry: MenuRegistry.Entry = registry.find(StringName(TypedRead.text(spec, "check", "")))
			if entry != null:
				where = path_words(entry.path + "/" + entry.label)
				choices.append(_choice(TypedRead.text(spec, "on", "On"), entry, true, entry.is_ticked()))
				choices.append(_choice(TypedRead.text(spec, "off", "Off"), entry, false, not entry.is_ticked()))
		TICK:
			var entry: MenuRegistry.Entry = registry.find(StringName(TypedRead.text(spec, "tick", "")))
			if entry != null:
				where = path_words(entry.path + "/" + entry.label)
				choices.append(_choice(entry.label, entry, true, entry.is_ticked()))


func choose(index: int) -> bool:
	if index < 0 or index >= choices.size() or not choices[index].enabled:
		return false
	var picked: Choice = choices[index]
	var entry: MenuRegistry.Entry = registry.find(picked.id)
	if entry == null:
		return false
	var ran: bool = false
	match form:
		CHOICES:
			ran = registry.run(picked.id)
		CHECK:
			ran = entry.is_ticked() == picked.on or registry.run(picked.id)
		TICK:
			ran = registry.run(picked.id)
	refresh()
	return ran


func _choice(words: String, entry: MenuRegistry.Entry, on: bool, chosen: bool) -> Choice:
	var made := Choice.new()
	made.words = words
	made.preview = entry.preview
	made.id = entry.id
	made.on = on
	made.chosen = chosen
	made.enabled = entry.is_enabled()
	return made
