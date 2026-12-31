class_name PropLooks
extends RefCounted
const LapSpy_prop_looks = preload("res://tools/lap_spy.gd")
## How a prop looks: a waterfront's deck, the seeded accents' size and tone, a bridge's material from the words of its
## banks, the appearance a culture or a kind's facets choose, and the Meshy kits' styles and the pieces a place may draw.
## Moved out of MapProps (R5 of docs/tasks/optimize/PLAN.md).

## The look of a waterfront's deck (ObjectBridges.build_bridge()) from its `waterfront` entry: "jetty" of stone, "pier"
## of planks, "pier_log" of logs, and "_ruined" after either of the last two where the words say it is in ruins (FIX.73's
## second step, the user: "A ruined log dock looks ruined": gaps, tilted planks, pilings gone).
static func deck_look(front: Dictionary) -> String:
	# A vessel's deck (TODO FIX.77): planks from side to side of the cell on a hull, no pilings. A ferry's (`hull`
	# "ferry", TODO FIX.113, the user's answer of 2026-10-15): a small hull in the river's channel with gangplanks to
	# its banks, the water showing round it.
	LapSpy_prop_looks.lap("prop_looks:14")
	if str(front.get("kind", "")) == BakedRooms.VESSEL:
		LapSpy_prop_looks.lap("prop_looks:15")
		return "ferry_hull" if str(front.get("hull", "")) == "ferry" else "ship_deck"
	LapSpy_prop_looks.lap("prop_looks:16")
	match str(front.get("deck", "planks")):
		"stone":
			LapSpy_prop_looks.lap("prop_looks:18")
			return "jetty"
		"logs":
			LapSpy_prop_looks.lap("prop_looks:20")
			return ("pier_log_ruined" if bool(front.get("ruined", false)) else "pier_log") + narrow_of(front)
	LapSpy_prop_looks.lap("prop_looks:21")
	return ("pier_ruined" if bool(front.get("ruined", false)) else "pier") + narrow_of(front)

## NARROW after a pier's look where its reading's quote calls it narrow (110713 Narrow Pier, "This pier is much narrower than the one to
## the east"): drawn narrow along its way, not as wide as a quay (FIX.596: "a wide square raft"; ObjectBridges.NARROW_WATERFRONT).
static func narrow_of(front: Dictionary) -> String:
	LapSpy_prop_looks.lap("prop_looks:26")
	return ObjectBridges.NARROW if WordLists.rx("prop_looks.NARROW_DECK").search(str(front.get("evidence", ""))) != null else ""

const ACCENT_HEIGHT := Vector2(0.35, 0.7)
## The heights the draw picks between, which ACCENT_HEIGHT maps onto.
const ACCENT_DRAWN := Vector2(0.7, 1.2)

## How an accent is told from a prop at a glance (2026-09-29): it is scenery, not a thing in the
## game, so it stands smaller than ACCENT_HEIGHT says and is drawn in the room's ground, its colour
## pulled away from the pack's and greyed, so that it sits back into the floor. Three looks for the
## user to choose between, each:
##
##   size        what ACCENT_HEIGHT is multiplied by
##   ground      how far the piece's tint moves from the region's palette to the room's ground
##               colour (lifted towards white first, as TerrainDressing.ground_material() draws ground
##               cover), 0 not at all, 1 wholly
##   saturation  what the room's own saturation is multiplied by for it
##
## "subtle" keeps the pieces their own colours, a little smaller and greyer; "muted" is between;
## "earthen" is nearly the ground's own colour, as if half grown over.
const ACCENT_LOOKS: Dictionary = {
	"subtle": {"size": 0.85, "ground": 0.3, "saturation": 0.7},
	"muted": {"size": 0.7, "ground": 0.55, "saturation": 0.45},
	"earthen": {"size": 0.55, "ground": 0.85, "saturation": 0.2},
}
## The look accents are drawn in: the user chose "subtle", with a little variation (2026-09-30).
const ACCENT_LOOK: String = "subtle"
## How far one accent's ground and saturation stray from the look, either way, so that no two sit
## back quite alike. Taken from the height the accent was drawn at, so it is stable per room.
const ACCENT_VARIATION: float = 0.12
## The look in use, ACCENT_LOOK unless something asks for another: the capture console's #accent takes
## --accent-look=NAME, to picture each for the choice.
static var accent_look: String = ACCENT_LOOK

## The look in use, as ACCENT_LOOKS describes it.
static func look() -> Dictionary:
	LapSpy_prop_looks.lap("prop_looks:61")
	return ACCENT_LOOKS.get(accent_look, ACCENT_LOOKS[ACCENT_LOOK])

## A seeded accent's height as it stands, from the height it was drawn at.
static func accent_height(drawn: float) -> float:
	LapSpy_prop_looks.lap("prop_looks:65")
	var share: float = clampf(inverse_lerp(ACCENT_DRAWN.x, ACCENT_DRAWN.y, drawn), 0.0, 1.0)
	LapSpy_prop_looks.lap("prop_looks:66")
	return lerpf(ACCENT_HEIGHT.x, ACCENT_HEIGHT.y, share) * float(look()["size"])

## A seeded accent as a kind: one pack piece, standing accent_height() tall for the height it was
## drawn at, toned towards the room's `ground`, placed along the edge like anything else scattered
## should it need a place found.
static func piece_spec(piece: String, drawn: float, ground: Color = Color.WHITE) -> Dictionary:
	LapSpy_prop_looks.lap("prop_looks:72")
	if not NatureKit.has(piece):
		LapSpy_prop_looks.lap("prop_looks:73")
		return {}
	LapSpy_prop_looks.lap("prop_looks:74")
	var height: float = accent_height(drawn)
	LapSpy_prop_looks.lap("prop_looks:75")
	var scale: float = NatureKit.scale_for(piece, height)
	LapSpy_prop_looks.lap("prop_looks:76")
	var vary: float = clampf(inverse_lerp(ACCENT_DRAWN.x, ACCENT_DRAWN.y, drawn), 0.0, 1.0) * 2.0 - 1.0
	LapSpy_prop_looks.lap("prop_looks:77")
	return {"place": "edge", "footprint": NatureMeshes.drawn_radius_of(piece) * scale,
		"pieces": [{"piece": piece, "height": height, "ground": ground.to_html(false), "vary": vary}]}

## The colour an accent is toned towards: the room's ground as the room draws it, lifted towards
## white as the terrain's ground cover is, since the tint multiplies the piece's own colours.
static func accent_ground(patch: Dictionary, room: MapRoomView) -> Color:
	LapSpy_prop_looks.lap("prop_looks:83")
	var ground := Color(str(patch.get("ground_color", Vocab.ground_colour(room.terrain))))
	LapSpy_prop_looks.lap("prop_looks:84")
	return ground.lerp(Color.WHITE, 0.35)

## The kinds of bridge whose look the words of the rooms at their ends may give (banks_look()): not the drawbridge,
## which is its own build.
const BRIDGE_KINDS: Array[String] = PropNames.BRIDGE_KINDS
# What a room says a bridge beside it is made of: the looks ObjectBridges.build_bridge() draws, named just before
# "bridge". Wood is the look of a bridge with none, so its words are read too, to end the search.
# (the list: data/vocab/room_words.json, "prop_looks.BANKS_LOOK")

# Words of wood in the bridge's own room, which keep the banks' words off it: the stone bridge of Durin's Chimney
# fell, and its rooms (37520, 37521) say of what stands there now "a makeshift bridge of old wooden planks", while
# the rooms beside still name "a mighty stone bridge"; A Slender Bridge (96263) is "sturdy planks of wood" on columns,
# "a slender stone bridge" from the trail beside it.
# (the list: data/vocab/room_words.json, "prop_looks.OWN_WOOD")

static func banks_look(catalogue: MapCatalogue, id: String) -> String:
	LapSpy_prop_looks.lap("prop_looks:100")
	if WordLists.rx("prop_looks.OWN_WOOD").search(BakedRooms.word(catalogue, id, "text")) != null:
		LapSpy_prop_looks.lap("prop_looks:101")
		return ""
	LapSpy_prop_looks.lap("prop_looks:102")
	var pattern := WordLists.rx("prop_looks.BANKS_LOOK")
	LapSpy_prop_looks.lap("prop_looks:103")
	for direction: String in MapLayout.HORIZONTAL:
		LapSpy_prop_looks.lap("prop_looks:104")
		for bank: String in catalogue.room_table.leads(id, direction):
			LapSpy_prop_looks.lap("prop_looks:105")
			if bank == id or not catalogue.room_table.has(bank):
				LapSpy_prop_looks.lap("prop_looks:106")
				continue
			LapSpy_prop_looks.lap("prop_looks:107")
			var found: RegExMatch = pattern.search(BakedRooms.word(catalogue, bank, "text"))
			LapSpy_prop_looks.lap("prop_looks:108")
			if found != null:
				LapSpy_prop_looks.lap("prop_looks:109")
				var said: String = found.get_string(1)
				LapSpy_prop_looks.lap("prop_looks:110")
				return said if said in ["stone", "marble", "rope", "log", "iron"] else ""
	LapSpy_prop_looks.lap("prop_looks:111")
	return ""

const CATALOGUE_LOOKS: Dictionary = {"fallen_trunk": "trunk", "web": "web", "stone_bare": "stone_bare", "cavern_walkway": "stone_bare",
	"stone_arch": "stone_arch", "stone_multi_arch": "stone_piers", "viaduct": "viaduct", "ruined_stone": "stone_ruined",
	"elven_ornate": "elven",
	"natural_rock": "natural"}
## The looks the words or a reading give that say only what a bridge is made of, which the catalogue's kind says better: a
## look that is a build of its own (covered, silver, iron, natural, a waterfront's) stays.
const PLAIN_LOOKS: Array[String] = ["", "stone", "marble", "log", "fallen", "trunk", "rope"]
## The conditions a plank bridge's words give that draw it rotten (ObjectBridges "plank_ruined").
const ROTTEN: Array[String] = ["rotten", "makeshift", "ruined"]

static func bridge_look(catalogue: MapCatalogue, id: String, key: String, kind: String, said: String, slot: Dictionary) -> String:
	LapSpy_prop_looks.lap("prop_looks:124")
	var look: String = said if not said.is_empty() else banks_look(catalogue, id)
	LapSpy_prop_looks.lap("prop_looks:125")
	if kind == "bridge":
		LapSpy_prop_looks.lap("prop_looks:126")
		look = catalogue_look(key, look, slot)
		LapSpy_prop_looks.lap("prop_looks:127")
		if BridgeModel.piece_of(look) in BridgeModel.BUILT:
			LapSpy_prop_looks.lap("prop_looks:128")
			var fit: Dictionary = slot[BridgeModel.FIT_SLOT]
			LapSpy_prop_looks.lap("prop_looks:129")
			var layout := catalogue.layout
			LapSpy_prop_looks.lap("prop_looks:130")
			var space := layout.frame_of(id)
			LapSpy_prop_looks.lap("prop_looks:131")
			var land := FrameLandFile.of(catalogue)
			LapSpy_prop_looks.lap("prop_looks:132")
			var bed := land.bed_at(space, layout.rect_of(id).get_center())
			LapSpy_prop_looks.lap("prop_looks:133")
			if is_finite(bed):
				LapSpy_prop_looks.lap("prop_looks:134")
				fit["bed_drop"] = SpaceRead.floor_in_frame(layout, id, space) - bed
	LapSpy_prop_looks.lap("prop_looks:135")
	if look == "natural" or natural_bridge(catalogue, id):
		LapSpy_prop_looks.lap("prop_looks:136")
		look = "natural_turf" if BakedRooms.word(catalogue, id, "text").containsn("grass") else "natural"
	LapSpy_prop_looks.lap("prop_looks:137")
	return look

## The look of the bridge in the room keyed `key` (OverlayKeys.stable_key()) by the catalogue, where it has a stand-in for
## the room's kind, else `said` (what the words, a reading or the banks gave): the Mighty Tree Bridge a trunk, not a
## raft of logs; the Great Causeway a viaduct on columns; a rotten plank bridge's planks rotten. A model's fit to its crossing
## (bridge_fit()) goes in `slot` (BridgeModel.FIT_SLOT), which MapProps.place() hands to BridgeModel.stand().
static func catalogue_look(key: String, said: String, slot: Dictionary = {}) -> String:
	# A bridge the catalogue draws by a model of its own (BridgeModel, FIX.491): the model is its deck, whatever the words' token said.
	LapSpy_prop_looks.lap("prop_looks:145")
	var model: String = bridge_model(key)
	LapSpy_prop_looks.lap("prop_looks:146")
	if not model.is_empty():
		LapSpy_prop_looks.lap("prop_looks:147")
		var fit: Dictionary = bridge_fit(key)
		LapSpy_prop_looks.lap("prop_looks:148")
		fit["openings"] = TypedRead.arr(slot, "openings").duplicate()
		LapSpy_prop_looks.lap("prop_looks:149")
		slot[BridgeModel.FIT_SLOT] = fit
		LapSpy_prop_looks.lap("prop_looks:150")
		return BridgeModel.LOOK + model
	LapSpy_prop_looks.lap("prop_looks:151")
	if not said in PLAIN_LOOKS:
		LapSpy_prop_looks.lap("prop_looks:152")
		return said
	LapSpy_prop_looks.lap("prop_looks:153")
	var room: Dictionary = bridge_room(key)
	LapSpy_prop_looks.lap("prop_looks:154")
	var kind: String = str(room.get("kind", ""))
	LapSpy_prop_looks.lap("prop_looks:155")
	var condition: String = str(room.get("condition", ""))
	LapSpy_prop_looks.lap("prop_looks:156")
	if kind == "plank" and condition in ROTTEN and said.is_empty():
		LapSpy_prop_looks.lap("prop_looks:157")
		return "plank_ruined"
	LapSpy_prop_looks.lap("prop_looks:158")
	if kind == "viaduct" and condition == "ruined":
		LapSpy_prop_looks.lap("prop_looks:159")
		return "viaduct_ruined"
	# Two logs pulled across and tied, still round (FIX.525, 1196 On a Small Bridge): not one great trunk worn flat on top.
	LapSpy_prop_looks.lap("prop_looks:161")
	if kind == "fallen_trunk" and str(room.get("width", "")) == "two logs":
		LapSpy_prop_looks.lap("prop_looks:162")
		return "two_logs"
	LapSpy_prop_looks.lap("prop_looks:163")
	return str(CATALOGUE_LOOKS.get(kind, said))

## The model the catalogue draws the bridge of the room keyed `key` by (its record's `model`: a piece of
## data/props/imported_pieces.json), "" for the built deck. The only way a bridge model is drawn (BridgeModel).
static func bridge_model(key: String) -> String:
	LapSpy_prop_looks.lap("prop_looks:168")
	var row := bridge_room(key)
	LapSpy_prop_looks.lap("prop_looks:169")
	return str(row.get("model", row.get("built_model", "")))

## How the catalogue fits the model of the bridge in the room keyed `key` to its crossing (BridgeModel.FIT_SCALE, FIT_YAW): the
## keys its record has, empty where it has none (the model as installed, along the crossing).
static func bridge_fit(key: String) -> Dictionary:
	LapSpy_prop_looks.lap("prop_looks:174")
	var room: Dictionary = bridge_room(key)
	LapSpy_prop_looks.lap("prop_looks:175")
	var fit: Dictionary = {}
	LapSpy_prop_looks.lap("prop_looks:176")
	if (room.get("kind") == "stone_arch" and room.get("role") == "span") or bool(room.get(BridgeModel.FIT_ARCH, false)):
		LapSpy_prop_looks.lap("prop_looks:177")
		fit[BridgeModel.FIT_ARCH] = true
	LapSpy_prop_looks.lap("prop_looks:178")
	for name: String in [BridgeModel.FIT_SCALE, BridgeModel.FIT_YAW]:
		LapSpy_prop_looks.lap("prop_looks:179")
		if room.has(name):
			LapSpy_prop_looks.lap("prop_looks:180")
			fit[name] = float(room[name])
	LapSpy_prop_looks.lap("prop_looks:181")
	return fit

## The catalogue's record of the room keyed `key`, empty where it has none (read once, JsonFile.cached(), any thread).
static func bridge_room(key: String) -> Dictionary:
	LapSpy_prop_looks.lap("prop_looks:185")
	return BridgeCatalogue.room(key)

# What the words call a bridge of rock nobody built: "a natural bridge", "a natural rock arch", a slab or a block "forming a
# natural bridge". A fallen trunk is no such thing (it is a log, whose build is its own).
# (the list: data/vocab/room_words.json, "prop_looks.NATURAL_BRIDGE")

static func natural_bridge(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_prop_looks.lap("prop_looks:192")
	var pattern: RegEx = WordLists.rx("prop_looks.NATURAL_BRIDGE")
	LapSpy_prop_looks.lap("prop_looks:193")
	var not_rock: RegEx = WordLists.rx("prop_looks.NOT_ROCK_BRIDGE")
	LapSpy_prop_looks.lap("prop_looks:194")
	var texts: Array[String] = [BakedRooms.word(catalogue, id, "text")]
	LapSpy_prop_looks.lap("prop_looks:195")
	for direction: String in ["west", "north", "east", "south", "up", "down"]:
		LapSpy_prop_looks.lap("prop_looks:196")
		for other: String in catalogue.room_table.leads(id, direction):
			LapSpy_prop_looks.lap("prop_looks:197")
			if other != id and catalogue.room_table.has(other):
				LapSpy_prop_looks.lap("prop_looks:198")
				texts.append(BakedRooms.word(catalogue, other, "text"))
	LapSpy_prop_looks.lap("prop_looks:199")
	for text: String in texts:
		LapSpy_prop_looks.lap("prop_looks:200")
		if pattern.search(text) != null and not_rock.search(text) == null:
			LapSpy_prop_looks.lap("prop_looks:201")
			return true
	LapSpy_prop_looks.lap("prop_looks:202")
	return false

## The appearance a prop is drawn in: the one its name gives it (`said`: "tree:apple"), or, where its name gives
## none, the one its kind has for the people who built the room (`culture`: MapRoomView.culture, the room's own over
## its region's) -- an appearance named for a culture, as the street lamp's "elven" (data/props/rules.json), stands
## only in that culture's places. A culture's look that already is what the name says (`stands_for`: the trolls' granite
## slab is a table of stone) keeps the culture's: a troll's "stone table" stays the troll's slab (FIX.48).
static func culture_appearance(spec: Dictionary, said: String, culture: String) -> String:
	LapSpy_prop_looks.lap("prop_looks:210")
	var looks: Dictionary = spec.get("appearances", {})
	LapSpy_prop_looks.lap("prop_looks:211")
	if not culture.is_empty() and looks.has(culture) and (said.is_empty()
			or said in ((looks[culture] as Dictionary).get("stands_for", []) as Array)):
		LapSpy_prop_looks.lap("prop_looks:213")
		return culture
	LapSpy_prop_looks.lap("prop_looks:214")
	return said

static func material_look(spec: Dictionary, said: String, material: String) -> String:
	LapSpy_prop_looks.lap("prop_looks:217")
	if said.is_empty() and bool(spec.get("by_material", false)) and (spec.get("appearances", {}) as Dictionary).has(material):
		LapSpy_prop_looks.lap("prop_looks:218")
		return material
	LapSpy_prop_looks.lap("prop_looks:219")
	return said

static func facet_appearance(spec: Dictionary, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, key: String) -> String:
	LapSpy_prop_looks.lap("prop_looks:222")
	var text: String = ""
	LapSpy_prop_looks.lap("prop_looks:223")
	var state: String = ""
	LapSpy_prop_looks.lap("prop_looks:224")
	var area: String = ""
	LapSpy_prop_looks.lap("prop_looks:225")
	if catalogue != null and catalogue.room_table.has(room.id):
		LapSpy_prop_looks.lap("prop_looks:226")
		text = catalogue.field(room.id, "description", "") + " " + catalogue.field(room.id, "contents", "")
		LapSpy_prop_looks.lap("prop_looks:227")
		area = catalogue.field(room.id, "area", "")
		LapSpy_prop_looks.lap("prop_looks:228")
		if overlay != null:
			LapSpy_prop_looks.lap("prop_looks:229")
			var materials: Variant = overlay.resolve(catalogue, room.id).get("materials")
			LapSpy_prop_looks.lap("prop_looks:230")
			state = str((materials as Dictionary).get("state", "")) if materials is Dictionary else ""
	LapSpy_prop_looks.lap("prop_looks:231")
	return faceted(spec["facets"], spec.get("appearances", {}), key, text, room.culture, state, area)

## Which of a kind's `appearances` its `facets` choose (data/props/rules.json; the user, 2026-10-08, of statues: "For
## the ones that name nothing in particular - use the culture of the original creators of the area ... for the
## required races, required state"). A look is WHO it shows and its STATE, "<who>" or "<who>_<state>":
##   rooms           {room key: look}: a hand's word for one room, which wins (a thing known in the lore keeps the
##                   built shape, "built", until it has a model of its own)
##   near            only the sentences of the room's words that match this are read for who and state
##   who             [[look, pattern] ...], the first whose pattern those sentences match; else `areas`[the room's
##                   area] (a town whose people the culture does not tell apart: Bree, Tharbad); else `cultures`[the
##                   place's culture]; else `who_weak` the same way (words any people's statue may bear); else `default`
##   state           [[state, pattern] ...] the same way; else one of `state_by_place`[the place's state] by a hash
##                   of the room's key ("" is whole): a ruined hall's statues are some whole, some broken, some fallen
## A look the kind has no appearance for falls back to its who alone, then to "" (the kind's own pieces).
static func faceted(facets: Dictionary, appearances: Dictionary, key: String, text: String, culture: String, place_state: String, area: String = "") -> String:
	LapSpy_prop_looks.lap("prop_looks:246")
	var hand: String = str((facets.get("rooms", {}) as Dictionary).get(key, ""))
	LapSpy_prop_looks.lap("prop_looks:247")
	if not hand.is_empty():
		LapSpy_prop_looks.lap("prop_looks:248")
		return hand if appearances.has(hand) else ""
	LapSpy_prop_looks.lap("prop_looks:249")
	var said: String = ""
	LapSpy_prop_looks.lap("prop_looks:250")
	var near: RegEx = WordLists.compiled(str(facets.get("near", ".")))
	LapSpy_prop_looks.lap("prop_looks:251")
	for sentence: String in text.replace("!", ".").replace("?", ".").split(".", false):
		LapSpy_prop_looks.lap("prop_looks:252")
		var lowered: String = RoomWords.normalize(sentence)
		LapSpy_prop_looks.lap("prop_looks:253")
		if near.search(lowered) != null:
			LapSpy_prop_looks.lap("prop_looks:254")
			said += lowered + " . "
	LapSpy_prop_looks.lap("prop_looks:255")
	var who: String = ""
	LapSpy_prop_looks.lap("prop_looks:256")
	for row: Variant in facets.get("who", []):
		LapSpy_prop_looks.lap("prop_looks:257")
		if not said.is_empty() and WordLists.compiled(str(row[1])).search(said) != null:
			LapSpy_prop_looks.lap("prop_looks:258")
			who = str(row[0])
			LapSpy_prop_looks.lap("prop_looks:259")
			break
	LapSpy_prop_looks.lap("prop_looks:260")
	if who.is_empty():
		LapSpy_prop_looks.lap("prop_looks:261")
		who = str((facets.get("areas", {}) as Dictionary).get(area, ""))
	LapSpy_prop_looks.lap("prop_looks:262")
	if who.is_empty():
		LapSpy_prop_looks.lap("prop_looks:263")
		who = str((facets.get("cultures", {}) as Dictionary).get(culture, ""))
	LapSpy_prop_looks.lap("prop_looks:264")
	if who.is_empty():
		LapSpy_prop_looks.lap("prop_looks:265")
		for row: Variant in facets.get("who_weak", []):
			LapSpy_prop_looks.lap("prop_looks:266")
			if not said.is_empty() and WordLists.compiled(str(row[1])).search(said) != null:
				LapSpy_prop_looks.lap("prop_looks:267")
				who = str(row[0])
				LapSpy_prop_looks.lap("prop_looks:268")
				break
	LapSpy_prop_looks.lap("prop_looks:269")
	if who.is_empty():
		LapSpy_prop_looks.lap("prop_looks:270")
		who = str(facets.get("default", ""))
	LapSpy_prop_looks.lap("prop_looks:271")
	var state: String = ""
	LapSpy_prop_looks.lap("prop_looks:272")
	for row: Variant in facets.get("state", []):
		LapSpy_prop_looks.lap("prop_looks:273")
		if not said.is_empty() and WordLists.compiled(str(row[1])).search(said) != null:
			LapSpy_prop_looks.lap("prop_looks:274")
			state = str(row[0])
			LapSpy_prop_looks.lap("prop_looks:275")
			break
	LapSpy_prop_looks.lap("prop_looks:276")
	if state.is_empty():
		LapSpy_prop_looks.lap("prop_looks:277")
		var by_place: Array = (facets.get("state_by_place", {}) as Dictionary).get(place_state, [])
		LapSpy_prop_looks.lap("prop_looks:278")
		if not by_place.is_empty():
			LapSpy_prop_looks.lap("prop_looks:279")
			state = str(by_place[absi((key + ":state").hash()) % by_place.size()])
	LapSpy_prop_looks.lap("prop_looks:280")
	if not state.is_empty() and appearances.has(who + "_" + state):
		LapSpy_prop_looks.lap("prop_looks:281")
		return who + "_" + state
	LapSpy_prop_looks.lap("prop_looks:282")
	return who if appearances.has(who) else ""

const BARE := "empty"

static func bare(item_state: String) -> bool:
	LapSpy_prop_looks.lap("prop_looks:287")
	return item_state == BARE

static func bare_spec() -> Dictionary:
	LapSpy_prop_looks.lap("prop_looks:290")
	var torch: Dictionary = PropNames.kind_row("torch")
	LapSpy_prop_looks.lap("prop_looks:291")
	return {"place": torch["place"], "footprint": torch["footprint"], "max": torch["max"], "arranged": torch["arranged"],
		"pieces": [{"hang": (torch["pieces"] as Array)[0]["hang"]}]}

static func unlit(item_state: String) -> bool:
	LapSpy_prop_looks.lap("prop_looks:295")
	return not item_state.is_empty() and item_state in PropNames.unlit_states()

## The style of each Meshy prop kit and the places that may not draw some (TODO FEAT.5; the user, 2026-10-17: whole kits
## tagged, the Blue Mountains' dwarven halls drawing nothing rustic, timber or ruined).
const KIT_STYLES: JSON = preload("res://data/props/kit_styles.json")

## The style of the kit `piece` comes from (data/props/kit_styles.json), or "" for a piece of no styled kit.
static func style_of(piece: String) -> String:
	LapSpy_prop_looks.lap("prop_looks:303")
	var kit: String = str(ImportedPieces.value(piece, "kit", ""))
	LapSpy_prop_looks.lap("prop_looks:304")
	return str(((KIT_STYLES.data as Dictionary).get("styles", {}) as Dictionary).get(kit, "")) if not kit.is_empty() else ""

## The prop styles the space `space` may not draw (MapLayout.space_of()), none for most.
static func banned_styles(space: StringName) -> Array:
	LapSpy_prop_looks.lap("prop_looks:308")
	var place: Variant = ((KIT_STYLES.data as Dictionary).get("places", {}) as Dictionary).get(str(space))
	LapSpy_prop_looks.lap("prop_looks:309")
	return (place as Dictionary).get("banned", []) if place is Dictionary else []


## `slot` with what `item` says of whose it is and what shape it is in, for choosing among a piece's tagged `any` models
## (MapProps.place(), matching_models()): `item_culture` is the item's own culture where it names one, else its room's things'
## people (MapRoomView.things_culture); `item_state` the baked item's `state` (whole, worn, ruined, broken, out, empty), "" where whole.
static func tagged_slot(slot: Dictionary, item: Dictionary, room: MapRoomView) -> Dictionary:
	LapSpy_prop_looks.lap("prop_looks:316")
	slot["item_culture"] = str(item.get("culture", room.things_culture if room != null else ""))
	LapSpy_prop_looks.lap("prop_looks:317")
	slot["item_state"] = str(item.get("state", ""))
	LapSpy_prop_looks.lap("prop_looks:318")
	return slot

## The model an `any` entry names: the entry itself, or the `piece` of a tagged one ({"piece": NAME, "culture": [...],
## "state": [...]}).
static func model_name(entry: Variant) -> String:
	LapSpy_prop_looks.lap("prop_looks:323")
	return str((entry as Dictionary).get("piece", "")) if entry is Dictionary else str(entry)

## The names among a piece's `any` entries that suit an item of `culture` and `state` (the baked item's `state`: whole,
## worn, ruined, broken; "" is whole). An entry may be tagged with the cultures and states it is for (data/props/rules.json,
## {"piece", "culture": [...], "state": [...]}); a tag it does not carry matches anything, so an untagged entry suits every
## item. Where a tagged entry suits, the tagged ones that suit are all there is (a ruined tower beats the standing ones for a
## ruined item); else every untagged one. A list with no tagged entry comes back whole, in its order: such a kind draws as it
## always did.
static func matching_models(models: Array, culture: String = "", state: String = "") -> Array:
	LapSpy_prop_looks.lap("prop_looks:332")
	var untagged: Array = []
	LapSpy_prop_looks.lap("prop_looks:333")
	var tagged: Array = []
	LapSpy_prop_looks.lap("prop_looks:334")
	var seen: String = state if not state.is_empty() else "whole"
	LapSpy_prop_looks.lap("prop_looks:335")
	for entry: Variant in models:
		LapSpy_prop_looks.lap("prop_looks:336")
		if not entry is Dictionary or (not (entry as Dictionary).has("culture") and not (entry as Dictionary).has("state")):
			LapSpy_prop_looks.lap("prop_looks:337")
			untagged.append(model_name(entry))
			LapSpy_prop_looks.lap("prop_looks:338")
			continue
		LapSpy_prop_looks.lap("prop_looks:339")
		var tags: Dictionary = entry
		LapSpy_prop_looks.lap("prop_looks:340")
		if (not tags.has("culture") or culture in (tags["culture"] as Array)) and (not tags.has("state") or seen in (tags["state"] as Array)):
			LapSpy_prop_looks.lap("prop_looks:341")
			tagged.append(model_name(entry))
	LapSpy_prop_looks.lap("prop_looks:342")
	return tagged if not tagged.is_empty() else untagged

## One of a piece's `any` models by `seed`'s hash (the room, the slot, the piece's place in its kind), among those that suit
## the item's `culture` and `state` (matching_models()), skipping names that are not pieces and models of a `banned` style
## (style_of()) while another is left; "" when none is a piece.
static func any_piece(models: Array, seed: String, banned: Array = [], culture: String = "", state: String = "") -> String:
	LapSpy_prop_looks.lap("prop_looks:348")
	var known: Array[String] = []
	LapSpy_prop_looks.lap("prop_looks:349")
	for model: Variant in matching_models(models, culture, state):
		LapSpy_prop_looks.lap("prop_looks:350")
		if NatureKit.has(str(model)) and not style_of(str(model)) in banned:
			LapSpy_prop_looks.lap("prop_looks:351")
			known.append(str(model))
	# Where every model is of a banned style the prop keeps them all rather than vanish (the user, 2026-10-17: "keep
	# them"; the dwarven models still wanted are FEAT.61's list).
	LapSpy_prop_looks.lap("prop_looks:354")
	if known.is_empty() and not banned.is_empty():
		LapSpy_prop_looks.lap("prop_looks:355")
		return any_piece(models, seed, [], culture, state)
	LapSpy_prop_looks.lap("prop_looks:356")
	return known[absi(seed.hash()) % known.size()] if not known.is_empty() else ""
