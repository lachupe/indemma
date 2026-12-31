class_name RoomLamps
extends RefCounted
const LapSpy_room_lamps = preload("res://tools/lap_spy.gd")

# The light a room's own words say is lit there (TODO Y.5, second step): a torch, a fire, a campfire, a lamp, a
# glowing fungus, lava. tools/readings_light.py writes it from the room readings' quoted light sources as the
# overlay's `lamp` {kind, from, dark, evidence}; MapRoomView.build_lamp() hangs it as the room's one RoomLamp, which
# MapLighting.apply_lamps() fades by distance from the character as every room lamp is.
#
# One lamp a room at most, so the budget MapLighting.LAMP_NEAR and LAMP_FAR keep holds as it is: at most the lamps of
# about twenty rooms lit in a frame, under the Compatibility renderer's 32. A lamp's reach is cut short of the
# diagonal neighbours' floors wherever the words put it (reach()), so no floor has more than its own and its four
# side neighbours' lamps and the carried light, under the eight a mesh may have. A kind written `past_neighbours` is
# not cut short: it lights the rooms round its own, and is one more light on every mesh it reaches.
#
# In a room under a roof the room already has its lamp (MapRoomView.LAMPS): the source takes it over, in a colour
# between the two and never weaker, at the middle where it reaches as far as before. Elsewhere the source is a lamp
# of its own kind, where its words put it.
#
# Readability over atmosphere: a lamp only ever adds light. Under rock it is kept low (UNDER_ROCK_ENERGY) -- the
# underground's light is ambient, and a lamp in every cave room was "way too obvious" before.
#
# A DARK room (MMapper's flag from the game) is taken as it is, never overridden from its words (the user's standing
# rule): it has no daylight. But its own named fixed light is drawn (TODO Y.5, third step; the user, 2026-10-04: "DARK
# flag means that there is no sunlight ... But if the description says lamp or lantern or fireplace - add them, with
# light source"): a lamp written `dark` hangs as any other, under rock kept low as any other. The lamp changes
# nothing of the room's sky, so the daylight it gets (none under rock) stays the flag's and the map's.

## Each kind: its strength, colour (authored as the room lamp's are), reach, height over the floor, how far from
## the middle a `from` puts it, and its fall-off.
const KINDS: Dictionary = {
	"torch": {"energy": 1.1, "color": Color(1.0, 0.72, 0.44), "range": 8.0, "height": 2.3, "inset": 5.6, "attenuation": 1.6},
	"fire": {"energy": 1.3, "color": Color(1.0, 0.66, 0.40), "range": 9.5, "height": 1.2, "inset": 4.5, "attenuation": 1.6},
	"campfire": {"energy": 1.2, "color": Color(1.0, 0.68, 0.42), "range": 9.5, "height": 1.0, "inset": 3.0, "attenuation": 1.6},
	"lamp": {"energy": 1.2, "color": Color(1.0, 0.80, 0.52), "range": 9.5, "height": 2.9, "inset": 4.0, "attenuation": 1.6},
	"fungus": {"energy": 0.3, "color": Color(0.62, 0.84, 0.74), "range": 6.5, "height": 0.8, "inset": 5.6, "attenuation": 1.0},
	"lava": {"energy": 0.8, "color": Color(1.0, 0.45, 0.26), "range": 9.0, "height": 0.4, "inset": 3.0, "attenuation": 1.2},
	# A cold light the floor itself gives (the chasm of Unqalome's bottom, "a bright light ... glowing beneath the ice", FIX.639):
	# low, wide and soft, so a shaft's floor reads lit under the dark levels over it.
	# It lights the whole place, not only near the character (`whole_place`): from the rim, 46 units over it, the floor reads lit.
	"glow": {"energy": 6.0, "color": Color(0.74, 0.88, 1.0), "range": 12.0, "height": 1.2, "inset": 0.0, "attenuation": 0.5, "whole_place": true},
	"great_fire": {"energy": 8.0, "color": Color(1.0, 0.40, 0.24), "range": 38.0, "height": 3.5, "inset": 8.0, "attenuation": 0.8, "whole_place": true, "past_neighbours": true},
	# The light of the torches and lamps a hand stood along a room's walls (from_props()): one warm light high over the
	# middle reaching every wall, so the room is lit by them (FEAT.285, the user 2026-12-01: "its quite dark in blue
	# mountains, the torches do not light it up much"; a torch prop is a glowing shape, never a light of its own).
	"wall_torches": {"energy": 2.0, "color": Color(1.0, 0.74, 0.47), "range": 12.0, "height": 3.2, "inset": 0.0, "attenuation": 1.0},
}
## The hand props that give a room its light when its words name none, each with the lamp kind it gives (from_props()).
const PROP_LIGHTS: Dictionary = {"torch": "wall_torches", "wall_lantern": "wall_torches", "stone_bowl_lamp": "wall_torches",
	"gem_chandelier": "wall_torches", "lantern": "wall_torches", "brazier": "wall_torches", "hearth": "wall_torches",
	"campfire": "campfire"}

## The lamp a room hangs from its overlay entry `patch`: the one its words name (`lamp`), else the one its hand props
## give (from_props()), else null. The one reader of a room's lamp source (MapRoomView, the lamps' smoke).
static func source(patch: Dictionary) -> Variant:
	LapSpy_room_lamps.lap("room_lamps:55")
	var named: Variant = patch.get("lamp")
	LapSpy_room_lamps.lap("room_lamps:56")
	if named != null:
		LapSpy_room_lamps.lap("room_lamps:57")
		return named
	LapSpy_room_lamps.lap("room_lamps:58")
	var lit: Dictionary = from_props(patch.get("hand"))
	LapSpy_room_lamps.lap("room_lamps:59")
	return lit if not lit.is_empty() else null

## The lamp a room's hand props give it, {} when none of them is a light: `hand` is the overlay's `hand` list. Torches
## and other wall lights give `wall_torches`, which wins over a campfire.
static func from_props(hand: Variant) -> Dictionary:
	LapSpy_room_lamps.lap("room_lamps:64")
	if not hand is Array:
		LapSpy_room_lamps.lap("room_lamps:65")
		return {}
	LapSpy_room_lamps.lap("room_lamps:66")
	var lit: Dictionary = {}
	LapSpy_room_lamps.lap("room_lamps:67")
	for line: Variant in hand:
		LapSpy_room_lamps.lap("room_lamps:68")
		if not line is Dictionary or PropLooks.unlit(str((line as Dictionary).get("state", ""))):
			LapSpy_room_lamps.lap("room_lamps:69")
			continue
		LapSpy_room_lamps.lap("room_lamps:70")
		var prop: String = str((line as Dictionary).get("prop", ""))
		LapSpy_room_lamps.lap("room_lamps:71")
		var kind: String = str(PROP_LIGHTS.get(prop.get_slice(":", 0), ""))
		LapSpy_room_lamps.lap("room_lamps:72")
		if kind.is_empty() or (not lit.is_empty() and kind != "wall_torches"):
			LapSpy_room_lamps.lap("room_lamps:73")
			continue
		LapSpy_room_lamps.lap("room_lamps:74")
		lit = {"kind": kind, "origin": "hand", "evidence": "the light of its own %s (a hand prop)" % prop}
		LapSpy_room_lamps.lap("room_lamps:75")
		if kind == "wall_torches":
			LapSpy_room_lamps.lap("room_lamps:76")
			break
	LapSpy_room_lamps.lap("room_lamps:77")
	return lit

## Where a `from` puts the lamp, on the floor's square (x east, z south): a side, a corner, overhead or low.
const FROM: Dictionary = {
	"north": Vector2(0, -1), "south": Vector2(0, 1), "east": Vector2(1, 0), "west": Vector2(-1, 0),
	"northeast": Vector2(0.7, -0.7), "northwest": Vector2(-0.7, -0.7), "southeast": Vector2(0.7, 0.7),
	"southwest": Vector2(-0.7, 0.7),
}
const ABOVE_HEIGHT: float = 3.4
const BELOW_HEIGHT: float = 0.3
const UNDER_ROCK_ENERGY: float = 0.75
## How much of the source's colour a roofed room's own lamp takes.
const ROOFED_BLEND: float = 0.5
## How far short of the diagonal neighbours' floors a lamp's reach stops.
const CLEARANCE: float = 0.25

## Whether `value` is a lamp the overlay may hold (OverlaySchema's "lamp", whose kinds are KINDS').
static func valid(value: Variant) -> bool:
	LapSpy_room_lamps.lap("room_lamps:95")
	return OverlaySchema.valid_value("lamp", value)

## The lamp a room under `sky` hangs for its overlay `lamp` (or {} for none; a lamp written `dark`, a DARK room's, too),
## over `roofed`, the lamp the room has of its own (MapRoomView.LAMPS[sky], or {} when it has none), at `roofed_height` and `roofed_range`:
## {energy, color, position, range, attenuation}. `position` is over the room's middle at floor level 0; the caller
## lifts it by the ground there.
static func settings(sky: String, lamp: Variant, roofed: Dictionary, roofed_height: float, roofed_range: float) -> Dictionary:
	LapSpy_room_lamps.lap("room_lamps:102")
	var own: bool = not roofed.is_empty() and float(roofed.get("energy", 0.0)) > 0.0
	LapSpy_room_lamps.lap("room_lamps:103")
	if not valid(lamp):
		LapSpy_room_lamps.lap("room_lamps:104")
		if not own:
			LapSpy_room_lamps.lap("room_lamps:105")
			return {}
		LapSpy_room_lamps.lap("room_lamps:106")
		return {"energy": float(roofed["energy"]), "color": roofed["color"], "position": Vector3(0, roofed_height, 0),
			"range": roofed_range, "attenuation": 1.6}
	LapSpy_room_lamps.lap("room_lamps:108")
	var kind: Dictionary = KINDS[str(lamp["kind"])]
	LapSpy_room_lamps.lap("room_lamps:109")
	var colour: Color = Color.html(str(lamp["tint"])) if (lamp as Dictionary).has("tint") else kind["color"]
	LapSpy_room_lamps.lap("room_lamps:110")
	if own:
		LapSpy_room_lamps.lap("room_lamps:111")
		return {"energy": maxf(float(roofed["energy"]), float(kind["energy"])),
			"color": (roofed["color"] as Color).lerp(colour, ROOFED_BLEND),
			"position": Vector3(0, roofed_height, 0), "range": roofed_range, "attenuation": 1.6}
	LapSpy_room_lamps.lap("room_lamps:114")
	var where: String = str(lamp.get("from", ""))
	LapSpy_room_lamps.lap("room_lamps:115")
	var across: Vector2 = (FROM.get(where, Vector2.ZERO) as Vector2) * float(kind["inset"])
	LapSpy_room_lamps.lap("room_lamps:116")
	var height: float = float(kind["height"])
	LapSpy_room_lamps.lap("room_lamps:117")
	if where == "above":
		LapSpy_room_lamps.lap("room_lamps:118")
		height = ABOVE_HEIGHT
	elif where == "below":
		LapSpy_room_lamps.lap("room_lamps:120")
		height = BELOW_HEIGHT
	LapSpy_room_lamps.lap("room_lamps:121")
	var energy: float = float(kind["energy"])
	LapSpy_room_lamps.lap("room_lamps:122")
	var range_: float = float(kind["range"])
	LapSpy_room_lamps.lap("room_lamps:123")
	if sky == BakedRooms.UNDERGROUND:
		LapSpy_room_lamps.lap("room_lamps:124")
		energy *= UNDER_ROCK_ENERGY
	LapSpy_room_lamps.lap("room_lamps:125")
	var at := Vector3(across.x, height, across.y)
	LapSpy_room_lamps.lap("room_lamps:126")
	if not bool(kind.get("past_neighbours", false)):
		LapSpy_room_lamps.lap("room_lamps:127")
		range_ = minf(range_, reach(at))
	LapSpy_room_lamps.lap("room_lamps:128")
	return {"energy": energy, "color": colour, "position": at, "range": range_,
		"attenuation": float(kind["attenuation"]), "whole_place": bool(kind.get("whole_place", false)),
		"night_only": bool(lamp.get("night", false))}

## Marks a room's lamp for MapLighting.apply_lamps(): its full strength (`energy`), and whether it is lit wherever the character is
## in the place (`whole_place`, a floor that lights a shaft) or fades with distance as every other room lamp.
static func mark(lamp: Light3D, settings: Dictionary) -> void:
	LapSpy_room_lamps.lap("room_lamps:135")
	lamp.set_meta("energy", float(settings["energy"]))
	LapSpy_room_lamps.lap("room_lamps:136")
	if bool(settings.get("whole_place", false)):
		LapSpy_room_lamps.lap("room_lamps:137")
		lamp.set_meta("whole_place", true)
	LapSpy_room_lamps.lap("room_lamps:138")
	if bool(settings.get("night_only", false)):
		LapSpy_room_lamps.lap("room_lamps:139")
		lamp.set_meta("night_only", true)

## How far a lamp at `at` (room-local, over a floor at 0) may reach and still stop short of the four diagonal
## neighbours' floors, the nearest corner of which is Grid.SIZE / 2 from the middle on both axes.
static func reach(at: Vector3) -> float:
	LapSpy_room_lamps.lap("room_lamps:144")
	var half: float = Grid.SIZE * 0.5
	LapSpy_room_lamps.lap("room_lamps:145")
	var dx: float = maxf(half - absf(at.x), 0.0)
	LapSpy_room_lamps.lap("room_lamps:146")
	var dz: float = maxf(half - absf(at.z), 0.0)
	LapSpy_room_lamps.lap("room_lamps:147")
	return maxf(sqrt(dx * dx + dz * dz + at.y * at.y) - CLEARANCE, 0.5)
