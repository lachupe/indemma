# tier: fast
extends "res://tests/test_support.gd"

# The character sheet's layout (FEAT.434 4.4), headless and without a map: Combat and survival across the top as tiles
# (OB, DB, PB, Armour, then the burden, the mood and the wimpy), the vitals with the needs and then the abilities in the
# left column, progress, languages and person in the right, and the lead holding the person's name and purse only.
#
#   ./run.sh --headless --script tests/character_sheet_layout_smoke.gd

const WindowScript = preload("res://src/runtime/hud/character_sheet_window.gd")

const SCORE: String = ('MMapper.Char.Score {"abilities":{"con":14,"dex":13,"int":18,"per":12,"str":19,"wil":14,"wis":16},'
	+ '"armour":77,"copper":59,"db":53,"gold":262,"hp":318,"mana":81,"maxhp":318,"maxmana":117,"maxmp":135,"mood":"wimpy",'
	+ '"mp":135,"ob":93,"pb":93,"wimpy":111,"level":30,"name":"Idwar"}')

func run() -> void:
	var link := detached_link()
	var sheet := CharSheet.new()
	sheet.listen(link)
	var window: PanelContainer = WindowScript.new()
	root.add_child(window)
	link.receive(SCORE)
	link.receive('MMapper.Char.Burden {"pounds":114,"text":"Your equipment weighs one hundred and fourteen pounds."}')
	link.receive('MMapper.Char.Needs {"hungry":true}')
	window.show_sheet(sheet, null, {})
	var combat: Node = window.find_child("Combat", true, false)
	var tiles: Node = window.find_child("Tiles", true, false)
	check(combat != null and tiles != null and tiles.get_parent() == combat, "the combat band holds the tiles")
	var names: Array[String] = []
	for tile: Node in tiles.get_children():
		names.append(str(tile.name))
	check(names == ["TileOB", "TileDB", "TilePB", "TileArmour", "TileBurden", "TileMood", "TileWimpy"], "the tiles in order: %s" % [names])
	check(window.tile_figures["ob"].text == "93%" and window.values["burden"]["Burden"].text == "114 lb", "OB and the burden: %s / %s" % [window.tile_figures["ob"].text, window.values["burden"]["Burden"].text])
	check(window.values["fight"]["Wimpy"].text == "111 hp", "the wimpy tile: %s" % window.values["fight"]["Wimpy"].text)
	check(window.part_text("fight").contains("flees below 111 hp") and window.part_text("burden").contains("114 lb"), "the records keep the words")
	check(window.values["needs"]["Hunger"].text == "Hungry" and window.values["needs"]["Thirst"].text == "—", "the needs: %s %s" % [window.values["needs"]["Hunger"].text, window.values["needs"]["Thirst"].text])
	var lead: Node = window.find_child("LeadBlock", true, false)
	check(lead != null and window.find_child("Pools", true, false) != null and not lead.is_ancestor_of(window.find_child("Pools", true, false)), "the pools are no longer in the lead")
	var columns: Node = window.columns
	var left: Node = columns.get_child(0)
	var right: Node = columns.get_child(1)
	check(left.is_ancestor_of(window.find_child("Pools", true, false)) and left.is_ancestor_of(window.find_child("AbilityGrid", true, false)), "vitals and abilities in the left column")
	check(right.is_ancestor_of(window.bodies["progress"]) and right.is_ancestor_of(window.bodies["person"]), "progress and person in the right column")
	check(combat.get_index() < columns.get_index(), "the combat band stands above the columns")
	link.free()
	sheet.free()
	window.free()
	end_test(0 if checks_run > 0 else 1)
