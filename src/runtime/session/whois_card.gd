class_name WhoisCard
extends RefCounted

const AGE_UNITS: PackedStringArray = ["years", "months", "days"]

var asked: String = ""
var name: String = ""
var full_name: String = ""
var about: String = ""
var facts: Array[PackedStringArray] = []
var text: String = ""

static func read(payload: Dictionary) -> WhoisCard:
	var card := WhoisCard.new()
	card.name = TypedRead.text(payload, "name")
	if card.name.is_empty():
		return null
	card.asked = TypedRead.text(payload, "asked").to_lower()
	card.full_name = TypedRead.text(payload, "fullname", card.name)
	var about_parts: PackedStringArray = []
	if payload.has("level"):
		about_parts.append("Level %d" % TypedRead.int_of(payload, "level"))
	about_parts.append((TypedRead.text(payload, "sex") + " " + TypedRead.text(payload, "about")).strip_edges())
	if TypedRead.flag(payload, "retired"):
		about_parts.append("retired")
	card.about = ", ".join(about_parts)
	card.add_fact("Seen", TypedRead.text(payload, "seen"))
	card.add_fact("Age", age_words(TypedRead.dict(payload, "age")))
	card.add_fact("Height", TypedRead.text(payload, "height"))
	card.add_fact("Weight", TypedRead.text(payload, "weight"))
	card.add_fact("Fellowship", TypedRead.text(payload, "fellowship"))
	for entry: Variant in TypedRead.arr(payload, "resets"):
		var reset: Dictionary = TypedRead.dict_of(entry)
		card.add_fact(TypedRead.text(reset, "what").capitalize(), TypedRead.text(reset, "when"))
	card.text = "\n".join(TypedRead.strings(payload, "text"))
	if not TypedRead.flag(payload, "complete", true):
		card.text = (card.text + "\n(The reply was cut short)").strip_edges(false)
	return card

static func age_words(age: Dictionary) -> String:
	var parts: PackedStringArray = []
	for unit: String in AGE_UNITS:
		if age.has(unit):
			var count: int = TypedRead.int_of(age, unit)
			parts.append("%d %s" % [count, unit.trim_suffix("s") if count == 1 else unit])
	return ", ".join(parts)

func add_fact(label: String, words: String) -> void:
	if not words.is_empty():
		facts.append(PackedStringArray([label, words]))
