# tier: fast
extends "res://tests/test_support.gd"

const FIXTURE: String = "res://tests/fixtures/parity/terrain_sky.json"
const TOPS: String = "res://tests/fixtures/parity/open_top.json"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var rows: Dictionary = (JsonFile.read(FIXTURE) as Dictionary).get("rows", {})
	check(not rows.is_empty(), "The fixture has rows")
	for terrain: String in rows:
		check_eq(SkyRule.terrain_sky(terrain), str(rows[terrain]), "The sky of terrain %s" % terrain)
	var tops: Dictionary = (JsonFile.read(TOPS) as Dictionary).get("rows", {})
	check(not tops.is_empty(), "The open top fixture has rows")
	for said: String in tops:
		check_eq(SkyRule.open_words(said), bool(tops[said]), "An open top by these words: %s" % said)
	print("Sky parity smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
