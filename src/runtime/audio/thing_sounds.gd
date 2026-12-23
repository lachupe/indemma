class_name ThingSounds
extends Node

const ITEM: String = "item"
const TAKE: String = "take"
const DROP: String = "drop"
const WEAR: String = "wear"
const WIELD: String = "wield"
const SHEATHE: String = "sheathe"
const WEAPON: String = "weapon"
const COINS: String = "coins"
const LIGHT: String = "light"
const DOOR: String = "door"
const OPEN: String = "open"
const CLOSE: String = "close"
const WOOD: String = "wood"
const LOCK: String = "door.lock"
const THUNDER: String = "sky.thunder"
const FAR_DB: float = -8.0
const UP: String = "up"
const DOWN: String = "down"
const ACTS: Dictionary[String, String] = {
	"get": TAKE, "receive": TAKE, "hold": TAKE, "put": DROP, "drop": DROP, "give": DROP,
	"wear": WEAR, "remove": WEAR, "wield": WIELD,
}
const MATTERS: Dictionary[String, String] = {
	WEAPON: "metal", "ammo": "metal", "shield": "metal", "key": "metal", "lockpick": "metal", "tool": "metal",
	"armour": "cloth", "container": "cloth", "money": COINS,
}
const MAIL: PackedStringArray = ["mail", "chain", "chainmail", "plate", "metal", "steel", "iron", "mithril", "scale", "hauberk"]
const DEALS: PackedStringArray = ["buy", "sell"]
const LEAVES: Dictionary[String, String] = {
	"portcullis": "portcullis", "grate": "gate", "iron_gate": "gate", "cloth": "cloth", "carpet": "cloth",
}
const STUFF: Dictionary[String, String] = {
	"timber": WOOD, "wood": WOOD, "iron": "gate", "rock": "stone", "stone": "stone", "earth": "stone", "growth": "growth", "cloth": "cloth",
}

var shots: ShotVoices
var sounds: SoundCatalogue
var ports: Contexts
var here_of: Callable = Callable()

func _init(voices: ShotVoices, contexts: Contexts) -> void:
	name = "Things"
	shots = voices
	sounds = voices.sounds
	ports = contexts
	shots.warm(sounds.reactions.sounds_under([ITEM + SoundCatalogue.PART, DOOR + SoundCatalogue.PART, THUNDER]))

func bind(trade: TradeState) -> void:
	if trade != null and not trade.deal_seen.is_connected(on_deal):
		trade.deal_seen.connect(on_deal)

func bind_items(moved: Signal) -> void:
	moved.connect(on_item)

func bind_doors(swung: Signal, lock_turned: Signal, here: Callable) -> void:
	here_of = here
	swung.connect(on_swung)
	lock_turned.connect(on_lock_turned)

func bind_sky(thundered: Signal) -> void:
	thundered.connect(on_thunder)

static func matter_of(item: String, category: String) -> String:
	var matter: String = MATTERS.get(category, LIGHT)
	if category != "armour":
		return matter
	for word: String in item.to_lower().replace("-", " ").split(" ", false):
		if word in MAIL:
			return "metal"
	return matter

static func item_event(action: String, item: String, category: String) -> String:
	if not ACTS.has(action) or item.is_empty():
		return ""
	if action == "remove" and category == WEAPON:
		return SoundCatalogue.PART.join([ITEM, SHEATHE])
	return SoundCatalogue.PART.join([ITEM, ACTS[action], matter_of(item, category)])

static func door_event(door: Dictionary, opened: bool) -> String:
	var stuff: String = LEAVES.get(TypedRead.text(door, "leaf"), STUFF.get(TypedRead.text(door, "material"), WOOD))
	return SoundCatalogue.PART.join([DOOR, stuff, OPEN if opened else CLOSE])

func on_item(event: Dictionary) -> void:
	var item: String = TypedRead.text(event, "item")
	var category: String = TypedRead.text(ports.session.readers.classifier().classify(item), "category")
	if shots.engine.settings.on(SoundSettings.ITEMS_ON):
		play(item_event(TypedRead.text(event, "action"), item, category))

func on_deal(deal: Dictionary) -> void:
	if TypedRead.text(deal, "kind") in DEALS and shots.engine.settings.on(SoundSettings.ITEMS_ON):
		play(SoundCatalogue.PART.join([ITEM, TAKE, COINS]))

func on_swung(direction: String, opened: bool) -> void:
	if not shots.engine.settings.on(SoundSettings.DOORS_ON):
		return
	var catalogue: MapCatalogue = ports.map.catalogue()
	var ways: BakedEdges = BakedEdges.of(catalogue) if catalogue != null else null
	var here: String = here_of.call()
	play(door_event(ways.door(here, direction) if ways != null else {}, opened), door_place(here, direction))

func on_lock_turned(direction: String) -> void:
	if shots.engine.settings.on(SoundSettings.DOORS_ON):
		var here: String = here_of.call()
		play(LOCK, door_place(here, direction))

func on_thunder(far: bool) -> void:
	play(THUNDER, SoundPlace.none(), FAR_DB if far else 0.0)

func door_place(here: String, direction: String) -> SoundPlace.Place:
	var window: MapWindow = ports.map.window()
	if window == null or here.is_empty() or not window.views.has(here):
		return SoundPlace.none()
	var placed: Transform3D = window.global_transform * window.placement(here)
	return SoundPlace.point(at_side(placed, direction, PointSounds.floor_of(window, here), window.drawn_scale(here)))

static func at_side(placed: Transform3D, direction: String, floor_y: float, size: float) -> Vector3:
	var toward: Vector2 = PointSounds.SIDES.get(direction, Vector2.ZERO)
	var at: Vector3 = placed * (Vector3(toward.x, 0.0, toward.y) * Grid.SIZE * 0.5)
	var lift: float = SoundPlace.CHEST
	if direction == UP:
		lift = PointSounds.ABOVE * size
	elif direction == DOWN:
		lift = 0.0
	at.y = floor_y + lift
	return at

func play(event: String, place: SoundPlace.Place = SoundPlace.none(), gain_db: float = 0.0) -> bool:
	var id: String = sounds.heard_on(event) if not event.is_empty() else ""
	if id.is_empty():
		return false
	var shot := ShotVoices.Shot.new()
	shot.id = id
	shot.rank = int(sounds.number(id, "priority", 1.0))
	shot.place = place
	shot.gain_db = gain_db
	return shots.play(shot)
