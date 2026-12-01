# tier: fast
extends "res://tests/test_support.gd"

# The effects on the character (CharAffects, src/runtime/session/char_affects.gd; TODO 8.2), synthetic: the class alone,
# fed its packages by hand (receive(), and once through a link's signal), with a faked clock, so that every list
# is compared whole. Since ARCH.8 the list is MMapper's alone (MMapper.Char.Affects); the client's own rules over the
# player's affect and condition events and each stat's list are gone, and the affects_feed helper makes the package
# frames a test needs (it does what MMapper's CharAffectsTracker does):
#   - names (normalise()); a name's stored spell is no effect;
#   - MMapper's own list: taken whole, an empty one, a malformed one, the same one again; what an event or a
#     stat says is not read;
#   - `changed`: once per change, none where nothing changed;
#   - the kinds from data/ui/affects.json, a name it does not know, the table itself (every name of the spec,
#     a short word each and none twice but "No quit", colours that parse, the flags the bad ones name);
#   - the bleeding's end, the client's (FEAT.423 decision 5): MMapper keeps the entry with `refreshed`; quiet for
#     BLEED_QUIET_SECONDS it is out of the list, in a package and at tick();
#   - clear(), on its own and through CharSheet (which the explorer clears when the character leaves the game).
#
#   ./run.sh --headless --script tests/char_affects_smoke.gd

## Every name the spec's table and MMapper's notes list (affects-packages.md, "Names").
const NAMES: PackedStringArray = ["armour", "shield", "strength", "bless", "sanctuary", "sense life",
	"breath of briskness", "shroud", "detect magic", "night vision", "detect invisibility", "protection from evil",
	"battle glory", "blood of sauron", "watch room", "orkish draught", "poison", "blindness", "tiredness",
	"haggardness", "lethargy", "depression", "disorientation", "panic", "disease", "chill touch", "smother", "sleep",
	"hunger", "noquit", "novoid", "nosneak", "potion", "miruvor", "antidote", "invisibility", "growth"]

var failed: bool = false
var time: float = 1000.0
var emitted: int = 0

func fresh() -> CharAffects:
	var affects := CharAffects.new()
	affects.clock = func() -> float: return time
	affects.changed.connect(func() -> void: emitted += 1)
	emitted = 0
	return affects

## An event of the combat feed: no longer read by CharAffects.
func event(affects: CharAffects, kind: String, detail: String, phase: String = "", actor: String = "you") -> void:
	var payload: Dictionary = {"kind": kind, "detail": detail, "actor": actor, "text": "..."}
	if not phase.is_empty():
		payload["phase"] = phase
	affects.receive(Protocol.MMAPPER_COMBAT_EVENT, payload)

func stat(affects: CharAffects, words: Array) -> void:
	affects.receive(Protocol.MMAPPER_CHAR_STAT, {"ob": 60, "affects": words})

## Whether the list is exactly `wanted`, entry by entry, key by key.
func same(affects: CharAffects, wanted: Array) -> bool:
	var got: Array[Dictionary] = affects.list()
	if got.size() != wanted.size():
		return false
	for index: int in range(got.size()):
		var a: Dictionary = got[index]
		var b: Dictionary = wanted[index]
		if a.size() != b.size():
			return false
		for key: Variant in b:
			if not a.has(key) or typeof(a[key]) != typeof(b[key]) or a[key] != b[key]:
				return false
	return true

func run() -> void:
	# -- Nothing yet --
	var affects: CharAffects = fresh()
	check(affects.list().is_empty() and not affects.known and not affects.from_package, "nothing seen: an empty list, not known")
	check(is_equal_approx(CharAffects.new().now(), Time.get_unix_time_from_system()) or absf(CharAffects.new().now() - Time.get_unix_time_from_system()) < 2.0,
		"the clock is the wall clock, in unix seconds, unless replaced")

	# -- What an event or a stat says is not read --
	event(affects, "affect", "armour", "up")
	event(affects, "condition", "poisoned")
	stat(affects, ["armour", "noquit"])
	check(affects.list().is_empty() and not affects.known and emitted == 0,
		"an affect event, a condition event and a stat change nothing: the list is MMapper's alone")

	# -- The names --
	check(CharAffects.normalise("poison (type: psylonia)") == "poison" and CharAffects.normalise("watch room (xanscasoebb)") == "watch room"
		and CharAffects.normalise("Orkish draught") == "orkish draught" and CharAffects.normalise(" Blood of Sauron ") == "blood of sauron"
		and CharAffects.normalise("disease (type: flu)") == "disease" and CharAffects.normalise("Mandos sleep for 89 days") == "mandos sleep for 89 days",
		"names: lowercase, without stat's brackets")
	check(CharAffects.normalise("blindness") == "blindness" and CharAffects.normalise("armour") == "armour",
		"the others as they are")
	check(CharAffects.normalise("stored spell fireball").is_empty() and CharAffects.normalise("").is_empty() and CharAffects.normalise("  ").is_empty(),
		"a stored spell is not an effect")

	affects = fresh()

	# -- The kinds and the table --
	check(affects.kind_of("panic") == "lock" and affects.kind_of("novoid") == "lock" and affects.kind_of("sleep") == "bad"
		and affects.kind_of("miruvor") == "good" and affects.kind_of("mandos sleep for 89 days") == "neutral"
		and affects.kind_of("zzz") == "neutral", "kinds: panic and novoid lock, sleep bad, miruvor good, mandos sleep and an unknown name neutral")
	check(affects.look_of("mandos sleep for 89 days").get("short") == "Mandos" and not affects.look_of("zzz").has("short")
		and not affects.look_of("mandos").has("short"), "a name beginning with a prefix key takes its look; an unknown one the default, with no word")
	var missing: PackedStringArray = []
	var labels: Dictionary = {}
	var clashes: PackedStringArray = []
	var bad_looks: PackedStringArray = []
	for name: String in NAMES:
		if not affects.table.has(name):
			missing.append(name)
	for name: String in affects.table:
		var look: Dictionary = affects.table[name]
		# The strip's word (the two-letter monograms of the affects row went with it, 2026-10-02): one each, at most
		# 8 letters, none where the entry is never a word on the strip (nosneak).
		var label: String = str(look.get("short", ""))
		var wordless: bool = not bool(look.get("strip", true))
		if labels.has(label) and not wordless and label != "No quit":
			clashes.append("%s/%s" % [labels[label], name])
		labels[label] = name
		if ((label.is_empty() != wordless) or label.length() > 8 or look.has("label") or look.has("kind") or affects.places.class_of(name) == MessagePlaces.UNKNOWN_CLASS
				or not Color.html_is_valid(str(look.get("colour", "")))):
			bad_looks.append(name)
	check(missing.is_empty(), "the table has every name of the spec (%d): missing %s" % [NAMES.size(), missing])
	check(clashes.is_empty() and bad_looks.is_empty() and affects.table.size() >= NAMES.size(),
		("its %d entries: a class in the place table (no kind of their own), a colour that parses and a short word each, "
			+ "no word twice but noquit's and novoid's \"No quit\": %s %s") % [affects.table.size(), clashes, bad_looks])
	var flagged: Dictionary = {}
	for name: String in affects.table:
		if (affects.table[name] as Dictionary).has("flag"):
			flagged[name] = str(affects.table[name]["flag"])
	check(flagged == {"poison": "poison", "blindness": "blind", "sleep": "slept", "hunger": "hungry", "thirst": "thirsty"}
		and flagged.values().all(func(flag: String) -> bool: return EffectBubbles.EFFECTS.has(flag))
		and not bool(affects.look_of("nosneak").get("strip", true)) and bool(affects.look_of("poison").get("strip", true)),
		"the five effects a live flag tells too name that flag (one word on the strip for both); nosneak is never a word there: %s" % [flagged])
	var bare := CharAffects.new()
	bare.table = {}
	bare.load_table("res://data/ui/no_such_file.json")
	bare.places = MessagePlaces.new()
	check(bare.places.load_file("res://data/ui/no_such_file.json") == false and bare.table.is_empty() and bare.kind_of("armour") == "neutral",
		"without its tables every effect is neutral, and nothing breaks (two warnings above)")

	# -- MMapper's own list --
	affects = fresh()
	time = 5000.0
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [
		{"name": "armour", "refreshed": 1790842600, "since": 1790842000, "source": "line"},
		{"name": "poison", "since": 1790842300.0, "source": "line"},
		{"name": "sanctuary", "refreshed": 1790842650.0, "source": "line"},
		{"name": "noquit", "source": "stat"}]})
	check(same(affects, [{"name": "armour", "since": 1790842000.0, "refreshed": 1790842600.0, "source": "line", "kind": "good"},
		{"name": "poison", "since": 1790842300.0, "source": "line", "kind": "bad"},
		{"name": "sanctuary", "refreshed": 1790842650.0, "source": "line", "kind": "good"},
		{"name": "noquit", "source": "stat", "kind": "lock"}]) and emitted == 1 and affects.from_package and affects.known,
		"MMapper's list arrives: taken whole in its order: %s" % [affects.list()])
	event(affects, "affect", "bless", "up")
	event(affects, "affect", "armour", "down")
	event(affects, "condition", "blind")
	stat(affects, ["shield"])
	check(affects.list().size() == 4 and affects.has("armour") and not affects.has("bless") and not affects.has("shield") and emitted == 1,
		"events and stats are not read")
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [
		{"name": "armour", "refreshed": 1790842600, "since": 1790842000, "source": "line"},
		{"name": "poison", "since": 1790842300.0, "source": "line"},
		{"name": "sanctuary", "refreshed": 1790842650.0, "source": "line"},
		{"name": "noquit", "source": "stat"}]})
	check(emitted == 1, "the same list again tells nothing")
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [
		{"name": "Poison (type: venom)", "since": "soon", "source": "elsewhere"}, {"name": "poison"}, {"source": "line"},
		{"name": 5}, "armour", null, {"name": "stored spell fireball"}]})
	check(same(affects, [{"name": "poison", "source": "line", "kind": "bad"}]) and emitted == 2,
		"a malformed list: entries without a name dropped, a name normalised, listed once, a time that is no number left out: %s" % [affects.list()])
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": "none"})
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, [])
	check(affects.list().size() == 1 and emitted == 2, "a package without a list says nothing")
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": []})
	check(affects.list().is_empty() and affects.known and affects.from_package and emitted == 3, "an empty list: nothing on the character, known")
	var first := fresh()
	first.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": []})
	check(first.known and first.from_package and emitted == 1, "the first list, even empty, is told: the list is known from then on")
	var copy: Array[Dictionary] = affects.list()
	copy.append({"name": "armour"})
	check(affects.list().is_empty(), "list() hands out copies")

	# -- The bleeding's end: the client's --
	affects = fresh()
	time = 2000.0
	var bleed: Dictionary = {"name": "bleeding", "since": 1950, "refreshed": 1990, "source": "line"}
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [bleed, {"name": "armour", "since": 1900, "source": "line"}]})
	check(affects.has("bleeding") and is_equal_approx(affects.bleeding_ends_at(), 1990.0 + CharAffects.BLEED_QUIET_SECONDS)
		and emitted == 1, "a bleeding renewed 10 s ago is on, until 90 s after its last bleed line")
	time = 1990.0 + CharAffects.BLEED_QUIET_SECONDS - 1.0
	affects.tick()
	check(affects.has("bleeding") and emitted == 1, "a second before that: still on, nothing told")
	time = 1990.0 + CharAffects.BLEED_QUIET_SECONDS
	affects.tick()
	check(not affects.has("bleeding") and affects.has("armour") and emitted == 2 and affects.bleeding_ends_at() < 0.0,
		"quiet for 90 s: stopped, told once, the rest kept")
	affects.tick()
	check(emitted == 2, "a later tick changes nothing")
	# MMapper keeps the old entry: its next list (another effect changed) does not bring it back.
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [bleed, {"name": "armour", "since": 1900, "source": "line"}]})
	check(not affects.has("bleeding") and emitted == 2, "MMapper's stale bleeding is left out of its next list")
	# A new bleed line renews it.
	var renewed: Dictionary = bleed.duplicate()
	renewed["refreshed"] = int(time)
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [renewed, {"name": "armour", "since": 1900, "source": "line"}]})
	check(affects.has("bleeding") and emitted == 3, "a new bleed line: bleeding again")
	# A bleeding without times is kept (none to go by).
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [{"name": "bleeding", "source": "stat"}]})
	time += 1000.0
	affects.tick()
	check(affects.has("bleeding"), "a bleeding with no time stays")
	affects.clear()

	# -- Leaving the game --
	affects = fresh()
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [{"name": "armour", "since": 100, "source": "line"}]})
	emitted = 0
	affects.clear()
	check(affects.list().is_empty() and not affects.known and not affects.from_package and emitted == 1,
		"clear(): nothing, not known, and told")
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [{"name": "shield", "since": 6000, "source": "line"}]})
	check(same(affects, [{"name": "shield", "since": 6000.0, "source": "line", "kind": "good"}]) and affects.known and affects.from_package,
		"after it MMapper's next list is taken again")

	# -- Owned by CharSheet, on its link --
	var link := MumeLink.new()
	var sheet := CharSheet.new()
	sheet.listen(link)
	sheet.affects.clock = func() -> float: return time
	link.package_received.emit(Protocol.MMAPPER_CHAR_STAT, {"ob": 60, "affects": ["strength", "novoid"]})
	check(sheet.affects.list().is_empty() and (sheet.section("stat").get("affects") as Array).size() == 2,
		"the sheet keeps its stat as before, and the stat's words make no effects")
	link.package_received.emit(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [{"name": "bless", "since": 5990, "source": "line"}]})
	check(sheet.affects.from_package and sheet.affects.list().size() == 1 and sheet.affects.has("bless"), "and MMapper's list takes over there too")
	sheet.clear()
	check(sheet.affects.list().is_empty() and not sheet.affects.known and not sheet.affects.from_package,
		"the sheet cleared (the link gone, the character out of the game): its effects with it")
	sheet.listen(link)
	check(PackageRouter.of(link).handler_count() == 2 and link.package_received.get_connections().size() == 1,
		"listening twice registers once each, with the link's one subscriber, its router")
	sheet.free()
	link.free()

	if not failed:
		print("PASS: the character's effects: names, MMapper's list as the only source, the table, clearing")
	end_test(1 if failed else 0)
