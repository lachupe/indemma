class_name FleeMarks
extends Node3D

# What a flight risks, marked on the exits during a fight (TODO G.4; the user, 2026-10-04: "Mark on exits, I look
# live"). Flight goes a random way; on each way out of the body's room that FleeRisk finds a risk on -- a closed door,
# a guard, a fall, a climb, water, a way that hurts, a room no mount enters, a dead end -- a small plate of words
# stands over the doorway while the character fights, and nothing anywhere else or outside a fight. The plate is a
# Nameplate (the figures' own: small, outlined, kept at a steady size on screen) in a muted warning colour; no
# tooltip. Where the moves run low it says so after the risks ("few moves") on every way, since every flight costs
# moves; MUME tells no exact cost, so no figure is compared.
#
# It reads through callables the explorer sets (bind()), and checks twice a second whether anything changed.

const COLOUR := Color(0.86, 0.66, 0.42)
## Over the doorway, in room units.
const LIFT: float = 2.6
## The moves under this share of their most are "few".
const FEW_MOVES: float = 0.25
const CHECK_SECONDS: float = 0.5

## () -> bool: whether the character fights.
var fighting: Callable
## () -> Dictionary: FleeRisk.room() for the body's room, {direction: [risks]}.
var risks: Callable
## (direction) -> Vector3: the doorway of that way out, in the world (RoomOccupants.way_point()).
var point_of: Callable
## () -> bool: whether the moves run low.
var low_moves: Callable
## The plates standing, by direction.
var plates: Dictionary = {}
var _shown: String = ""
var _wait: float = 0.0

func _init() -> void:
	name = "FleeMarks"

func bind(is_fighting: Callable, risks_now: Callable, doorway: Callable, moves_low: Callable = Callable()) -> void:
	fighting = is_fighting
	risks = risks_now
	point_of = doorway
	low_moves = moves_low

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"world.flee_marks")
	process_frame_work(delta)
	FrameBudget.end(&"world.flee_marks")

func process_frame_work(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_SECONDS
	refresh()

## Puts up the plates the fight calls for, or takes them all down; nothing changes where nothing changed.
func refresh() -> void:
	var wanted: Dictionary = {}
	if fighting.is_valid() and bool(fighting.call()) and risks.is_valid():
		wanted = risks.call()
	var few: bool = not wanted.is_empty() and low_moves.is_valid() and bool(low_moves.call())
	var key: String = "%s|%s" % [str(wanted), few]
	if key == _shown:
		return
	_shown = key
	for direction: Variant in plates:
		(plates[direction] as Node).queue_free()
	plates.clear()
	for direction: Variant in wanted:
		var words: PackedStringArray = wanted[direction]
		var plate := Nameplate.new()
		plate.set_title(", ".join(words) + (", few moves" if few else ""))
		plate.kind = LabelKinds.EXITS
		plate.set_colour(COLOUR)
		add_child(plate)
		plate.position = (point_of.call(str(direction)) as Vector3) + Vector3(0.0, LIFT, 0.0) if point_of.is_valid() else Vector3.ZERO
		plates[str(direction)] = plate

## The words standing over a way out, "" for none (for the tests).
func words_at(direction: String) -> String:
	return (plates[direction] as Nameplate).label.text if plates.has(direction) else ""
