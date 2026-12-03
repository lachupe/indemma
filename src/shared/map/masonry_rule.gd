class_name MasonryRule
extends RefCounted

# A room's masonry: the one owner (FIX.803, ADR 0218; registry row `room.masonry`). MapOverlay.resolve() asks of() once and
# writes what it answers; no other code writes a resolved room's `masonry`, `hewn` or cut kit (docs/contracts/facts.json forbids
# it). Before FIX.803 resolve() set the masonry four times in a row (the readings, the uncut words, the complex's verdict, the cut
# rock) and a test recomputed it a fifth time.
#
# In order, each over the one before:
#   1. what the layers merged give (terrain, region, the room's own entry: a hand's or a place reading's `masonry`);
#   2. where the room's entry states no masonry, what its readings say its walls are or who built it (MaterialRule.masonry_of());
#   3. walls its own words say nobody cut (MaterialRule.uncut_masonry(), FIX.476): over every masonry laid over the room;
#   4. in a complex (ComplexRule.verdict()): the complex's masonry, or its cut rock where the words say unfinished work or the
#      room's entry states `hewn`, or the
#      natural rock where the words or the type prove a cave. A cave in a complex whose people cut their stone (the dwarves of the
#      Blue Mountains) is their cut rock: the user, 2026-12-02: "If the rooms are read and peoven to be caves - dress them as caves,
#      though in BM likely hewn, very straight lines, rough but flat floor and rough ceiling. Manual overrides may correct that" --
#      a hand's `masonry: natural` keeps it the mountain's own rock;
#   5. rock cut by hand (`hewn`) is drawn in a kit made for cut rock where its builders have one (WallKitRule.MASONRY_KITS: the
#      orcs' hacked pieces, family worked), else as the place's natural rock cut (family natural): `hewn` true either way (the cut
#      ceiling, straight walls, nothing growing on the floor).
#
# The answer: {"masonry": the CaveKit family the drawers read ("natural" or "worked") or "" for none, "hewn": bool,
# "cut_kit": the kit for cut rock or "", "stated": the masonry before step 5 ("hewn" where it was)}.
#
# Threads: pure functions only; any thread may ask.

## The answer for one room. `merged` the masonry the layers merged give ("" for none); `room_stated` the room's own entry's masonry
## ("" for none); `room_materials` the room's own `materials` (null for none); `materials` the merged materials before a complex's
## verdict is laid; `rock_or_region` whether the room is under rock or its region states a masonry;
## `verdict` ComplexRule.verdict() ({} outside a complex) and `complex` the complex's culture; `builders` who built the room as the kits
## know them (PlacePeople.kit_culture(), the one reader of facts.json place.people) and `read_builders` the same where a word of the
## room or its site named them (PlacePeople.read_culture(): its builders' masonry, MaterialRule.masonry_of()).
static func of(merged: String, room_stated: String, room_materials: Variant, materials: Variant,
		description: String, rock_or_region: bool, verdict: Dictionary, complex: String, builders: String, read_builders: String) -> Dictionary:
	var masonry: String = merged
	if room_materials != null and room_stated.is_empty():
		var family: String = MaterialRule.masonry_of(room_materials, read_builders, rock_or_region)
		if not family.is_empty():
			masonry = family
	masonry = of_words(masonry, materials, description)
	match str(verdict.get("wears", ComplexRule.OWN)):
		ComplexRule.COMPLEX:
			# Its people's rock left as the picks cut it: the words' unfinished work, or a hand's or a place reading's `hewn`.
			masonry = "hewn" if bool(verdict.get("cut", false)) or room_stated == "hewn" else ComplexRule.masonry_of(complex)
		ComplexRule.NATURAL:
			masonry = "hewn" if cuts_caves(complex, room_stated) else "natural"
	var answer: Dictionary = {"masonry": masonry, "hewn": false, "cut_kit": "", "stated": masonry}
	if masonry != "hewn":
		return answer
	# Only a kit made for cut rock (MASONRY_KITS): a culture's dressed kit is `built`, not `hewn`.
	var cut_kit: String = str((WallKitRule.MASONRY_KITS.get(str(WallKitRule.CULTURE_KITS.get(builders, "")), {}) as Dictionary).get("worked", ""))
	answer["masonry"] = "worked" if not cut_kit.is_empty() else "natural"
	answer["hewn"] = true
	answer["cut_kit"] = cut_kit
	return answer

## The masonry `masonry` ends in once the room's own words are heard (step 3): walls they say nobody cut win over it.
## A stated masonry (a hand's, a place reading's) is drawn as this answers (tests/readings_places_smoke.gd asks it).
static func of_words(masonry: String, materials: Variant, description: String) -> String:
	return MaterialRule.uncut_masonry(materials, description, masonry)

## Whether a cave in the complex of `complex` is its people's cut rock: they cut and lay their stone (the complex's masonry is
## worked), and no hand states the room the mountain's natural rock (the user's override).
static func cuts_caves(complex: String, room_stated: String) -> bool:
	return room_stated != "natural" and ComplexRule.masonry_of(complex) == "worked"
