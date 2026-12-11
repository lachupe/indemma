# tier: fast
extends "res://tests/test_support.gd"

# FEAT.224 step A: DoorLook.mouth_of(), the bake's one decision of what a cave's mouth sits in, over made-up facts: one row per branch of the
# rule (first match wins), no room of the map. DoorLook.portal_of() lays it as `mouth`, per space too.
#
#   ./run.sh --headless --script tests/mouth_rule_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## Facts of a cave entered from open ground (FIELD, nothing said), `rest` over them.
func cave(rest: Dictionary = {}) -> Dictionary:
	var made: Dictionary = {"cave": true, "front_way": true, "under": false, "up_down": false, "outside_terrain": "FIELD",
		"words_out": "a field of tall grass", "words": "a field of tall grass . a small cave", "mouth_words": "", "ramp": false,
		"beside_terrains": ["FIELD", "FIELD"], "rock_side": false, "reading": {}}
	made.merge(rest, true)
	return made

func run() -> void:
	var rows: Array = [
		# [value, facts, what]
		["", cave({"cave": false}), "not a cave place: no mouth"],
		["", cave({"front_way": false}), "a cave place not entered by its front way: no mouth"],
		["", cave({"under": true}), "the room outside under rock: no mouth"],
		["", cave({"outside_terrain": "CITY"}), "a city street outside: no mouth"],
		["", cave({"outside_terrain": "INDOORS"}), "indoors outside: no mouth"],
		["rock_face", cave({"reading": {"setting": "rock_face", "conf": 0.8}}), "a confident reading: rock face"],
		["outcrop", cave({"reading": {"setting": "arch", "conf": 0.5}}), "a confident reading: an arch is an outcrop"],
		["hump", cave({"reading": {"setting": "hillside", "conf": 0.9}, "outside_terrain": "MOUNTAINS"}), "a confident reading beats the country"],
		["fissure", cave({"reading": {"setting": "fissure", "conf": 0.7}}), "a confident reading: fissure"],
		["hump", cave({"reading": {"setting": "hole", "conf": 0.7}}), "a reading's hole is not taken: words and readings never make a hole"],
		["hump", cave({"reading": {"setting": "rock_face", "conf": 0.2}}), "a doubtful reading is not used"],
		["outcrop", cave({"reading": {"setting": "built", "conf": 0.9}, "outside_terrain": "MOUNTAINS", "words_out": "a rock", "mouth_words": ""}),
			"a built setting goes by the country, not the words"],
		["bank", cave({"outside_terrain": "SHALLOW", "words_out": "a shallow lake", "words": "a shallow lake . a damp cave"}), "water outside, no rock: the bank"],
		["bank", cave({"outside_terrain": "WATER", "words_out": "a hole in the water", "words": "a hole in the water"}), "water outside: no hole from words"],
		["rock_face", cave({"outside_terrain": "SHALLOW", "words": "under the waterfall . a wet cave"}), "water outside, a waterfall: rock face"],
		["rock_face", cave({"outside_terrain": "RAPIDS", "words": "dark rocks . a cave"}), "water outside, rock words in either room: rock face"],
		["hump", cave({"words_out": "a pit in the ground"}), "a pit in the words is no hole: a horizontal exit goes by the country"],
		["hump", cave({"mouth_words": "hole", "ramp": true, "words": "you crawl down into the dark"}), "going down in the words is no hole either"],
		["hole", cave({"down": true, "up_down": true}), "a true down exit from land: the hole"],
		["", cave({"down": true, "up_down": true, "outside_terrain": "WATER"}), "a way down from water: no mouth"],
		["", cave({"up_down": true}), "a way up: no mouth"],
		["hole", cave({"hand": "hole", "outside_terrain": "HILLS"}), "a hand pick wins"],
		["hump", cave({"hand": "nonsense"}), "a hand pick of an unknown value is ignored"],
		["fissure", cave({"words_out": "a narrow crack in the hillside"}), "a crack: fissure"],
		["hump", cave({"words_out": "bushes grow in the cracks of the wall"}), "cracks in a wall are no fissure (5533's words)"],
		["fissure", cave({"words_out": "a rocky cleft"}), "a cleft beats rock words: fissure"],
		["rock_face", cave({"words_out": "a high cliff wall blocks the way"}), "a cliff in the room outside: rock face"],
		["rock_face", cave({"outside_terrain": "MOUNTAINS", "words_out": "the foot of a cliff"}), "a cliff beats the mountains: rock face"],
		["outcrop", cave({"words_out": "grey rock and boulders"}), "rock words outside: outcrop"],
		["outcrop", cave({"outside_terrain": "MOUNTAINS", "words_out": "a bleak slope"}), "mountains outside: outcrop"],
		["outcrop", cave({"outside_terrain": "HILLS", "beside_terrains": ["HILLS", "MOUNTAINS"]}), "mountains beside: outcrop"],
		["outcrop", cave({"rock_side": true}), "a rock side of the room outside: outcrop"],
		["hump", cave(), "open field, nothing said: a grassy knoll"],
		["hump", cave({"outside_terrain": "HILLS", "words_out": "gentle rolling hills", "beside_terrains": ["HILLS"]}), "hills with no rock: hump"],
		["hump", cave({"outside_terrain": "FOREST", "beside_terrains": ["FOREST", "BRUSH"]}), "forest: hump"],
	]
	for row: Array in rows:
		var got: String = DoorLook.mouth_of(row[1] as Dictionary)
		check(got == str(row[0]), "%s: '%s' (wanted '%s')" % [row[2], got, row[0]])
	var laid: Dictionary = DoorLook.portal_of(cave())
	check(laid.has("mouth") and str(laid["mouth"]) == "hump", "DoorLook.portal_of() lays the mouth: %s" % [laid.get("mouth")])
	check(DoorLook.PORTAL_KEYS.has("mouth"), "PORTAL_KEYS carries mouth, so the live record keeps it")
	check(str(DoorLook.portal_of({})["mouth"]) == "", "no facts: no mouth")
	# Another way in the bake made a cut (DoorLook.piece_of()) from a room under the sky gets its mouth too (4979 W, FEAT.224 package 2).
	var side: Dictionary = {"look": "model", "by": "rule", "kind": "cave", "underground": true, "outside_open": true, "outside_terrain": "SHALLOW",
		"words": "the source of the nen-i-sul . water pours from the rocks"}
	check(str(DoorLook.portal_of(side)["mouth"]) == "rock_face", "a side cut from water under rock words: rock_face (%s)" % DoorLook.portal_of(side)["mouth"])
	check(str(DoorLook.portal_of(side.merged({"outside_open": false}, true))["mouth"]) == "", "a side cut from under the rock: no mouth on the land")
	# A built place's doorway in its hill (piece inset, 2212 S's hobbit hole): the land is its hill, a hump with the inset's pocket (E13).
	var inset: Dictionary = DoorLook.portal_of(side.merged({"kind": "house", "outside_terrain": "FIELD", "words": "a green hill"}, true))
	check(str(inset["piece"]) == DoorLook.PIECE_INSET and str(inset["mouth"]) == "hump", "a built place's inset: a hump (%s, %s)" % [inset["piece"], inset["mouth"]])
	check(str(DoorLook.portal_of(side.merged({"kind": "house", "under": true}, true))["mouth"]) == "", "an inset from under a roof: no mouth")
	var shore: Dictionary = DoorLook.portal_of(side.merged({"kind": "house", "outside_terrain": "WATER", "words": "a river"}, true))
	check(str(shore["piece"]) == DoorLook.PIECE_INSET and str(shore["mouth"]) == "bank", "an inset out of a water room: the bank, no knoll in the water (%s, %s)"
		% [shore["piece"], shore["mouth"]])
	# A built place's front way the hand's site seats in raised land (MAPEDIT.162/330, the Dwarven Halls' gate at 86 W): the inset in the
	# face the bake raises, the hand's mouth, never the place's town icon standing before it; without the hand, its icon as before.
	var hall: Dictionary = {"look": "model", "by": "front", "front_way": true, "icon": "town", "kind": "", "underground": true,
		"outside_open": true, "outside_terrain": "ROAD", "words": "a marble stair leading down into the hill"}
	var seated: Dictionary = DoorLook.portal_of(hall.merged({"hand": "rock_face"}, true))
	check(str(seated["piece"]) == DoorLook.PIECE_INSET and str(seated["mouth"]) == "rock_face", "a hand-seated front way: inset in a rock face (%s, %s)" % [seated["piece"], seated["mouth"]])
	check(str(DoorLook.portal_of(hall)["piece"]) == "town" and str(DoorLook.portal_of(hall)["mouth"]) == "", "unseated: the place's icon, no mouth")
	check(str(DoorLook.portal_of(side.merged({"hand": "hump"}, true))["piece"]) == DoorLook.PIECE_CUT, "a cave's cut stays a cut under a hand's mouth")
	# E17: the cave-door model only at an unseated cave front or where a hand gave the place its icon (8107 N, MAPEDIT.61).
	var door: Dictionary = cave({"cave_door": true, "words_out": "a high cliff wall", "look": "model", "icon": "cave"})
	check(str(DoorLook.portal_of(door)["mouth"]) == "rock_face" and str(DoorLook.portal_of(door)["entrance_model"]) == "",
		"a seated mouth's door is the inset's leaf, no cave-door model: %s" % DoorLook.portal_of(door)["entrance_model"])
	check(str(DoorLook.portal_of(door.merged({"hand_icon": true}, true))["entrance_model"]) == "cave_door", "a hand's place keeps its cave door")
	check(str(DoorLook.portal_of(door.merged({"down": true, "up_down": true}, true))["entrance_model"]) == "cave_door", "a hole keeps the cave door (unseated)")
	# E20: a seat slid along its side (mouth_seats.json `along`) moves the inset east on a north/south side, north on an east/west one
	# (bake/planes/mouth_land.py frame()), the out term untouched.
	var rect := Rect2(10.0, 20.0, 1.0, 1.0)
	for at: int in range(4):
		var moved: Vector2 = ModelFooting.seat_point(rect, at, Vector2(3.0, 2.5)) - ModelFooting.seat_point(rect, at, Vector2(3.0, 0.0))
		var want: Vector2 = Vector2(2.5, 0.0) if Grid.OFFSETS[at].y != 0 else Vector2(0.0, 2.5)
		check(moved.is_equal_approx(want), "side %d: along 2.5 moves the seat by %s (wanted %s)" % [at, moved, want])
	check(ModelFooting.seat_point(rect, 1, Vector2.ZERO).is_equal_approx(Vector2(10.5, 21.0) * Grid.SIZE), "a north seat at the side's middle")
	end_test(1 if failed else 0)
