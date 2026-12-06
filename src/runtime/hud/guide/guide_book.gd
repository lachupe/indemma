class_name GuideBook
extends RefCounted

const PATH: String = "res://data/guide/pages.json"
const DATA_QUESTION: String = "data_program"
const NUMERALS: PackedStringArray = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"]

var pages: Array[Dictionary] = []
var chapters: Array[Dictionary] = []
var problems: PackedStringArray = []


static func read(path: String = PATH) -> GuideBook:
	var book := GuideBook.new()
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		book.problems.append("%s: not a JSON object" % path)
		return book
	var doc: Dictionary = parsed
	for chapter: Variant in TypedRead.arr(doc, "chapters"):
		if chapter is Dictionary:
			book.chapters.append(chapter)
	var known: Dictionary[String, bool] = {}
	for page: Variant in TypedRead.arr(doc, "pages"):
		if not page is Dictionary:
			continue
		var row: Dictionary = page
		var id: String = TypedRead.text(row, "id", "")
		if id.is_empty() or known.has(id):
			book.problems.append("%s: a page with no id or a second %s" % [path, id])
			continue
		if book.chapter_index(TypedRead.text(row, "chapter", "")) < 0:
			book.problems.append("%s: page %s names no chapter of the book" % [path, id])
		known[id] = true
		book.pages.append(row)
	return book


func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for page: Dictionary in pages:
		out.append(str(page["id"]))
	return out


func index_of(id: String) -> int:
	return ids().find(id)


func page(id: String) -> Dictionary:
	var at: int = index_of(id)
	return pages[at] if at >= 0 else {}


func chapter_index(id: String) -> int:
	for at: int in range(chapters.size()):
		if TypedRead.text(chapters[at], "id", "") == id:
			return at
	return -1


static func is_question(page: Dictionary) -> bool:
	return TypedRead.text(page, "question", "") == DATA_QUESTION


func walk(question_answered: bool) -> PackedStringArray:
	var out := PackedStringArray()
	for page: Dictionary in pages:
		if is_question(page) and question_answered:
			continue
		out.append(str(page["id"]))
	return out


func slides() -> PackedStringArray:
	var out := PackedStringArray()
	for page: Dictionary in pages:
		if not is_question(page):
			out.append(str(page["id"]))
	return out


static func least_seen_first(order: PackedStringArray, seen: Dictionary) -> PackedStringArray:
	var ranked: Array = []
	for at: int in range(order.size()):
		ranked.append([int(seen.get(order[at], 0)), at, order[at]])
	ranked.sort()
	var out := PackedStringArray()
	for row: Array in ranked:
		out.append(str(row[2]))
	return out


func chapter_line(id: String, shown: PackedStringArray) -> String:
	var row: Dictionary = page(id)
	var chapter: String = TypedRead.text(row, "chapter", "")
	var at: int = chapter_index(chapter)
	if at < 0:
		return ""
	var in_chapter := PackedStringArray()
	for each: String in shown:
		if TypedRead.text(page(each), "chapter", "") == chapter:
			in_chapter.append(each)
	var name: String = TypedRead.text(chapters[at], "name", "").to_upper()
	return "%s  ·  %s  ·  %d OF %d" % [NUMERALS[mini(at, NUMERALS.size() - 1)], name, in_chapter.find(id) + 1, in_chapter.size()]
