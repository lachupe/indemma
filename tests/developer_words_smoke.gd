# tier: fast
extends "res://tests/test_support.gd"

# FIX.454: developer words only while the developer options are on (decided by Fable, 2026-11-12, user asleep), synthetic,
# no map. With Developer off the room details window shows no file name, id, package name or internal word -- no
# source or why under a row, no Stable key or MUME id, no Where section, no map number after an exit's room, no JSON
# button -- and opens on the description; with it on they are all there. The link status says "Connected" and
# "Watching". (The cards' source names: tests/hover_card_smoke.gd; the Graphics notes: tests/graphics_settings_smoke.gd.
# The Log's "(auto: ...)" lines and the room card's Drawn/Missing lines are wanted and stay: not checked away here.)
#
#   ./run.sh --headless --script tests/developer_words_smoke.gd

## Words that must not show with the developer options off.
const DEVELOPER_WORDS: PackedStringArray = ["Stable key", "mume:1234", "MUME id", "MMapper cell", "Room.Chars", "(97017)",
	"exit flags", "OverlayKeys", "for developers", "Placement", "DrawnPlace", "Drawn as", "overlay regions",
	"Drawn here", "a painted well", "a broken cart"]

var failed: bool = false

func dossier() -> Dictionary:
	return {"key": "mume:1234", "name": "A Dusty Trail", "sections": [
		{"title": "Room", "developer": false, "rows": [
			{"label": "Name", "value": "A Dusty Trail", "source": "MMapper", "routine": true},
			{"label": "Region", "value": "the Shire", "source": "overlay regions", "routine": false},
			{"label": "MUME id", "value": "1234", "source": "MMapper", "routine": true},
			{"label": "Map id", "value": "97016", "source": "MMapper", "routine": true},
			{"label": "Stable key", "value": "mume:1234", "source": "OverlayKeys", "routine": true}]},
		{"title": "Exits", "developer": false, "rows": [
			{"label": "North", "value": "→ A Dusty Trail (97017) · door \"gate\"", "source": "MMapper", "routine": true,
				"why": "exit flags [\"DOOR\",\"EXIT\"]"}]},
		{"title": "Description", "developer": false, "rows": [
			{"label": "Text", "value": "A trail winds through the dust.", "source": "MMapper"}]},
		{"title": "Where", "developer": false, "rows": [
			{"label": "MMapper cell", "value": "12, 34, 5", "source": "MMapper", "routine": true},
			{"label": "Drawn as", "value": "world", "source": "DrawnPlace.place_of", "routine": true}]},
		{"title": "Who is here", "developer": false, "rows": [
			{"label": "Present now", "value": "a hobbit", "source": "live Room.Chars", "routine": false}]},
		RoomNotesLines.section({"d": ["a painted well"], "m": ["a broken cart"]}),
		{"title": "Placement", "developer": true, "rows": [{"label": "Our cell", "value": "9, 34, 5", "source": "MapLayout.cell_of"}]}]}

## Every word the window shows now: labels, rich text and buttons in the tree and visible.
func shown_words(window: Control) -> String:
	var words: PackedStringArray = []
	for node: Node in window.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree():
			continue
		if control is Label:
			words.append((control as Label).text)
		elif control is RichTextLabel:
			words.append((control as RichTextLabel).text)
		elif control is Button:
			words.append((control as Button).text)
	return "\n".join(words)

## The first group's words: what the window opens on.
func first_words(window: RoomDetailsWindow) -> String:
	return shown_words(window.groups.get_child(0) as Control) if window.groups.get_child_count() > 0 else ""

func run() -> void:
	root.size = Vector2i(1280, 800)
	var window := RoomDetailsWindow.new()
	root.add_child(window)
	window.visible = true
	window.size = Vector2(880, 600)
	window.show_dossier(dossier(), true)
	await process_frame
	var off: String = shown_words(window).to_lower()
	for word: String in DEVELOPER_WORDS:
		check(not off.contains(word.to_lower()), "Developer off: room details does not show '%s'" % word)
	check(off.contains("97016") and off.contains("a dusty trail") and off.contains("a hobbit"),
		"Developer off: the map id, the exit's room and who is here stay: %s" % off.c_escape())
	check(not window.offers_json() and window.copy_plain.is_visible_in_tree() and not window.copy_button.is_visible_in_tree()
		and window.pin_button.is_visible_in_tree(), "Developer off: Pin and a plain Copy, no menu and no JSON (FIX.776 R1)")
	window.copy_plain.pressed.emit()
	check(window.copy_plain.text == "Copied", "Copy says it copied")
	check(first_words(window).contains("A trail winds through the dust."), "it opens on the description: %s" % first_words(window).c_escape())
	check(window.groups.get_child_count() > 1 and shown_words(window.groups.get_child(1) as Control).to_upper().contains("EXITS"),
		"the exits come right after the description (FEAT.437)")
	check(not RoomDossier.to_text(dossier(), false).contains("Drawn here"), "Developer off: the text copy leaves Drawn here out")
	var card: Label = Label.new()
	var folded: Control = window.fold("a part", card, "3 rows")
	window.groups.add_child(folded)
	var head: Button = folded.get_node("FoldHead")
	check(not card.visible and head.text.contains("A PART") and head.text.contains("3 rows"), "a fold starts shut, its words on the head")
	head.button_pressed = true
	check(card.visible and window.open_folds.get("a part", false), "a click opens it, and the window keeps it open")

	window.set_developer(true)
	await process_frame
	check(window.tab_row.visible and window.offers_json(), "Developer on: shows Overview/Inspector tabs and Copy offers JSON")
	check(first_words(window).contains("A trail winds through the dust."), "Developer on, Overview opens on the description too")
	window.select_tab(RoomDetailsWindow.TAB_INSPECTOR)
	await process_frame
	var on: String = shown_words(window).to_lower()
	for word: String in ["Stable key", "MMapper cell", "Room.Chars", "(97017)", "exit flags", "for developers", "Placement", "Drawn here",
			"a painted well", "a broken cart"]:
		check(on.contains(word.to_lower()), "Developer on (Inspector tab): room details shows '%s'" % word)
	var copied: String = RoomDossier.to_text(dossier(), true)
	check(copied.contains("Drawn: a painted well") and copied.contains("Missing: a broken cart"), "Developer on: the text copy has Drawn here")
	check(copied.find("for developers") < copied.find("Drawn here"), "Drawn here stands behind the developers' divider")
	window.free()

	# The link status in the player's words.
	var link := LinkStatus.new()
	root.add_child(link)
	link.show_state("connected", "connected", "driving")
	check(link.words.text == "Connected", "driving reads Connected: %s" % link.words.text)
	link.show_state("connected", "connected", "observing")
	check(link.words.text == "Watching", "observing reads Watching: %s" % link.words.text)
	link.free()

	if not failed:
		print("PASS: developer words only with the developer options on")
	end_test(1 if failed else 0)
