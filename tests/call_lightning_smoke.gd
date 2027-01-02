# tier: fast
extends "res://tests/test_support.gd"

# Call lightning uses the weather's lightning flash (TODO 8.9): a call lightning that lands -- MMapper.Combat.Event
# `kind` blow, `outcome` hit, `detail` "call lightning" -- shows MapLighting's flash once, at the strength of the
# player's flashes setting (on, soft, off), with a short bolt from above standing on the one struck; no other spell
# does, the cast's `done` does not, and two within MapLighting.STRIKE_GAP_MSEC are one flash.
#
#   ./run.sh --headless --script tests/call_lightning_smoke.gd
#
# Synthetic, no map. Headless, so only state: the flash's strength, the signals, where the bolt is put.

var failed: bool = false
var link: MumeLink
var chars: RoomChars
var feed: CombatFeed
var vitals: CharVitals
var occupants: RoomOccupants
var director: CombatDirector
var actor: EntityView
var clock: WorldClock
var weather: WeatherState
var lighting: MapLighting
var view: WeatherView
## The strength of every flash shown, and the point and strength of every bolt called down.
var flashes: Array[float] = []
var bolts: Array = []

func _initialize() -> void:
	call_deferred("run")

func near(a: float, b: float, tolerance: float = 0.01) -> bool:
	return absf(a - b) <= tolerance

func stage() -> void:
	link = MumeLink.new()
	chars = RoomChars.new()
	chars.listen(link)
	feed = CombatFeed.new()
	feed.listen(link)
	vitals = CharVitals.new()
	occupants = RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	actor = EntityView.new()
	root.add_child(actor)
	actor.configure_creature({"model": "res://assets/creatures/meshy/players/Man_Warrior_Male_Fists_Meshy.glb", "height": 1.7}, "")
	actor.snap(Vector3(0, 0, 6))
	director = CombatDirector.new()
	root.add_child(director)
	director.bind(feed, vitals, chars, occupants, actor)
	occupants.set_anchor(Vector3.ZERO)
	occupants.set_viewer(Vector3(0, 0, 6), Vector3(0, 0, -1), true, Rect2(-8, -8, 16, 16))
	clock = WorldClock.new()
	weather = WeatherState.new()
	lighting = MapLighting.new()
	root.add_child(clock)
	root.add_child(weather)
	root.add_child(lighting)
	lighting.bind(clock, weather)
	view = WeatherView.new()
	root.add_child(view)
	view.bind(lighting)
	await process_frame
	lighting.set_process(false)
	clock.set_process(false)
	view.set_process(false)
	lighting.frame(21.0)
	lighting.lightning.connect(func(strength: float) -> void: flashes.append(strength))
	lighting.bolt_called.connect(func(point: Vector3, strength: float) -> void: bolts.append([point, strength]))

## As though the last flash were long ago and gone, and no bolt stood.
func clear_sky() -> void:
	lighting._last_strike_msec = Time.get_ticks_msec() - MapLighting.STRIKE_GAP_MSEC - 1
	lighting._second_flash = -1.0
	lighting.flash = 0.0
	view.bolt.visible = false

## A blow as MMapper sends it, played through at once (the answer waits for the release's impact otherwise).
func blow(actor_name: String, target_name: String, detail: String) -> void:
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": actor_name, "target": target_name,
		"detail": detail})
	CombatBlows.flush(director)

func run() -> void:
	await stage()
	chars.apply_set([{"id": 3, "name": "a burly orc", "type": "npc", "position": "standing"}])
	await create_timer(0.5).timeout
	var orc: EntityView = occupants.views[3]
	check(director.lighting == null, "the director has not looked for the sky's light before a call lightning")
	print("call lightning: exposure %.2f, closeness %.2f" % [float(lighting.current.get("exposure", 0.0)), lighting.closeness()])

	# Flashes on. The room's line: "*an Elf* strikes a burly orc with a mighty bolt of lightning from the sky."
	clear_sky()
	blow("*an Elf*", "a burly orc", "call lightning")
	check(director.lighting == lighting, "the director finds the sky's light beside it")
	check(flashes.size() == 1 and near(flashes[0], 1.0), "a call lightning that lands is one flash at full strength: %s" % str(flashes))
	check(near(lighting.flash, 1.0), "the weather's own flash: %.2f" % lighting.flash)
	check(bolts.size() == 1 and (bolts[0][0] as Vector3).distance_to(orc.global_position) < 0.01, "called down on the one struck")
	var foot: Vector3 = view.bolt.global_position - Vector3.UP * WeatherView.BOLT_SIZE.y * WeatherView.CALLED_BOLT * 0.5
	check(view.bolt.visible and foot.distance_to(orc.global_position) < 0.01, "a bolt stands on the one struck: %s" % str(foot))
	check(near(view.bolt.scale.y, WeatherView.CALLED_BOLT) and view.bolt.scale.y < 1.0, "a short one, from above")
	check(view.bolt_material.distance_fade_max_distance < 2.0, "that does not fade a few steps from the eyes")

	# The minimum gap between flashes: a second one straight after is not shown.
	view.bolt.visible = false
	blow("*an Elf*", "a burly orc", "call lightning")
	check(flashes.size() == 1 and bolts.size() == 1 and not view.bolt.visible, "a second one straight after is no second flash: %s" % str(flashes))

	# Another spell, and the words of the cast alone, flash nothing.
	clear_sky()
	blow("*an Elf*", "a burly orc", "lightning bolt")
	blow("*an Elf*", "you", "fireball")
	blow("*an Elf*", "a burly orc", "")
	feed.receive("MMapper.Combat.Event", {"kind": "cast", "phase": "done", "actor": "a burly orc", "detail": "call lightning"})
	CombatBlows.flush(director)
	check(flashes.size() == 1 and bolts.size() == 1, "another spell, a plain blow and the cast's words flash nothing: %s" % str(flashes))
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "miss", "actor": "*an Elf*", "target": "a burly orc",
		"detail": "call lightning"})
	CombatBlows.flush(director)
	check(flashes.size() == 1, "nor one that did not land")

	# Soft. The victim's line: "A loud crack of thunder can be heard as *an Elf* calls down lightning on you."
	clear_sky()
	lighting.set_flashes("soft")
	blow("*an Elf*", "you", "call lightning")
	check(flashes.size() == 2 and near(flashes[1], 0.45), "soft flashes: one flash at the soft strength: %s" % str(flashes))
	check(near(lighting.flash, 0.45), "the light's flash is the soft one: %.2f" % lighting.flash)
	check(bolts.size() == 2 and (bolts[1][0] as Vector3).distance_to(actor.global_position) < 0.01 and view.bolt.visible,
		"the bolt on the player's character")

	# Off: the strike is asked for once and shows nothing.
	clear_sky()
	lighting.set_flashes("off")
	blow("*an Elf*", "a burly orc", "call lightning")
	check(flashes.size() == 3 and near(flashes[2], 0.0) and near(lighting.flash, 0.0), "flashes off: nothing is shown: %s" % str(flashes))
	check(not view.bolt.visible, "and no bolt")

	# The caster's own line, at one who is not among the room's figures: the flash, and the weather's bolt if any.
	clear_sky()
	lighting.set_flashes("on")
	blow("you", "a pale ghost", "call lightning")
	check(flashes.size() == 4 and near(flashes[3], 1.0), "the player's own call lightning flashes: %s" % str(flashes))
	check(bolts.size() == 3, "with nobody to stand the bolt on, none is called down: %d" % bolts.size())

	# The weather's own bolt keeps its full size after a called one.
	view.on_bolt_called(orc.global_position, 1.0)
	weather.receive("Char.Vitals", {"weather": "\""})
	lighting.stepped()
	for step: int in range(120):
		clock.advance(0.1)
		lighting.advance(0.1)
	view.on_lightning(1.0)
	check(view.bolt.visible and view.bolt.scale == Vector3.ONE
		and near(view.bolt_material.distance_fade_max_distance, WeatherView.NEAR_FADE.y)
		and Vector2(view.bolt.position.x, view.bolt.position.z).length() >= WeatherView.BOLT_DISTANCE.x - 0.01,
		"the weather's bolt is full size, fading near the camera and a few rooms away after a called one")

	# Where the sky does not reach in, no bolt (MUME refuses the spell there anyway).
	view.bolt.visible = false
	lighting.set_shown("exposure", 0.0)
	view.on_bolt_called(orc.global_position, 1.0)
	check(not view.bolt.visible, "no bolt where the sky does not reach in")

	for node: Node in [view, lighting, weather, clock, director, actor, occupants]:
		node.queue_free()
	feed.free()
	vitals.free()
	chars.free()
	link.free()
	await process_frame
	await process_frame
	print("call lightning smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
