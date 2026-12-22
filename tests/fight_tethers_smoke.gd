# tier: fast
extends "res://tests/test_support.gd"

# Who fights whom, drawn (TODO 12.8), synthetic: the room's crowd on a floor of one cell (RoomOccupants), the fight
# (CombatDirector) and the player's figure, with GMCP Room.Chars and Char.Vitals fed by hand. No map, no link, and no
# blow is ever fed: the tethers are Room.Chars' `fighting` alone.
#
#   - a room with several pairs: the tethers are exactly the pairs, each once whichever of the two names the other,
#     by a name, an id or "you"; the one fighting the player warm, the others faint;
#   - the player's own opponent is left to the player's tether; the target's own opponent, where that is not the
#     player, has the thinner amber one, for the opponent and for a figure picked;
#   - a Room.Chars.Set (a `look`) with other pairs changes them all at once; an Update of one `fighting` changes one;
#   - one of a pair leaving the room takes its tether; nobody is tethered to someone who is not in the room;
#   - each tether lies between its two figures, thin, and fades in and out; nothing is made per frame.
#
#   ./run.sh --headless --script tests/fight_tethers_smoke.gd

var failed: bool = false
var failures: int = 0

var vitals: CharVitals
var chars: RoomChars
var feed: CombatFeed
var director: CombatDirector
var occupants: RoomOccupants
var actor: EntityView

const ORC: int = 51
const GANDALF: int = 21
const WARG: int = 52
const SOLDIER: int = 31
const WOLF: int = 53
const SNAGA: int = 54
const DWARF: int = 55
const YOU: int = RoomChars.PLAYER

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failed = true
		failures += 1
		push_error(message)
	else:
		print("ok: ", message)

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, chars, feed]:
		reader.call("receive", package, payload)

static func who(id: int, name: String, fighting: Variant = null, type: String = "npc") -> Dictionary:
	return {"id": id, "name": name, "type": type, "position": "fighting" if fighting != null else "standing", "fighting": fighting}

static func key(a: int, b: int) -> String:
	return CombatTethers.pair_key(a, b)

## The pairs drawn, as sorted "key kind" words.
func drawn() -> Array[String]:
	var found: Array[String] = []
	var pairs: Dictionary[String, String] = CombatTethers.pair_tethers(director)
	for pair: String in pairs:
		found.append("%s %s" % [pair, pairs[pair]])
	found.sort()
	return found

static func wanted(pairs: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for pair: String in pairs:
		found.append("%s %s" % [pair, pairs[pair]])
	found.sort()
	return found

func three_pairs() -> void:
	say("Room.Chars.Set", [
		who(ORC, "an orc", "you"),
		who(GANDALF, "*Gandalf*", "a hungry warg", "ally"),
		who(WARG, "a hungry warg", GANDALF),
		who(SOLDIER, "a soldier", "a grey wolf"),
		who(WOLF, "a grey wolf", "a soldier"),
		who(DWARF, "a dwarf"),
	])

func build() -> void:
	vitals = CharVitals.new()
	chars = RoomChars.new()
	feed = CombatFeed.new()
	director = CombatDirector.new()
	occupants = RoomOccupants.new()
	for node: Node in [vitals, chars, feed, occupants, director]:
		root.add_child(node)
	actor = EntityView.new()
	root.add_child(actor)
	actor.configure_creature({"model": "res://assets/creatures/meshy/players/Man_Warrior_Male_Fists_Meshy.glb", "height": 1.7}, "")
	actor.snap(Vector3(0.0, 0.0, 2.0))
	occupants.bind(chars)
	occupants.set_viewer(Vector3(0.0, 0.0, 3.0), Vector3(0.0, 0.0, -1.0), true, Rect2(-8.0, -8.0, 16.0, 16.0))
	director.bind(feed, vitals, chars, occupants, actor)
	say("Char.Vitals", {"hp": 100, "maxhp": 100})
	await settle(4)

func run() -> void:
	await build()
	await the_pairs()
	await the_target()
	await a_look()
	await leaving()
	await fading()
	for node: Node in [actor, director, occupants, feed, chars, vitals]:
		node.queue_free()
	await settle(2)
	print("fight tethers smoke " + ("FAILED (%d)" % failures if failed else "OK"))
	end_test(1 if failed else 0)

# -- The pairs ------------------------------------------------------------------------------------

func the_pairs() -> void:
	check(drawn().is_empty(), "an empty room has no tether")
	three_pairs()
	check(drawn() == wanted({key(ORC, YOU): "you", key(GANDALF, WARG): "other", key(SOLDIER, WOLF): "other"}),
		"three pairs, three tethers, each once: %s" % [drawn()])
	CombatTethers.update_pairs(director, CombatDirector.PAIR_FADE)
	await settle(2)
	var pair: MeshInstance3D = CombatTethers.pair_mesh(director, WARG, GANDALF)
	var first: Vector3 = occupants.view_of(GANDALF).global_position
	var second: Vector3 = occupants.view_of(WARG).global_position
	check(pair != null and pair.visible and pair.global_position.distance_to((first + second) * 0.5 + Vector3(0.0, CombatDirector.PAIR_LIFT, 0.0)) < 0.01,
		"a tether lies midway between its two figures, on the floor")
	check(pair != null and absf(pair.global_transform.basis.z.length() - first.distance_to(second)) < 0.01
		and absf(pair.global_transform.basis.x.length() - CombatDirector.PAIR_WIDTHS["other"]) < 0.001 and is_zero_approx(pair.transparency),
		"as long as they are apart, thin, and faded in: %s" % [pair.global_transform.basis.get_scale() if pair != null else Vector3.ZERO])
	var warm: MeshInstance3D = CombatTethers.pair_mesh(director, ORC, YOU)
	check(warm != null and warm.visible and warm.global_position.distance_to((occupants.view_of(ORC).global_position + actor.global_position) * 0.5) < 0.1,
		"the one fighting the player is tethered to the player's figure")
	var warm_colour: Color = (warm.material_override as StandardMaterial3D).albedo_color
	var faint: Color = (pair.material_override as StandardMaterial3D).albedo_color
	check(warm_colour.is_equal_approx(CombatDirector.TETHER_COLOUR) and faint.a < 0.5 and faint.a < warm_colour.a
		and CombatDirector.PAIR_WIDTHS["other"] < CombatDirector.PAIR_WIDTHS["target"] and CombatDirector.PAIR_WIDTHS["target"] < CombatDirector.PAIR_WIDTHS["you"],
		"in the warm colour of the player's own tether; the others fainter and thinner")
	check(CombatTethers.pair_mesh(director, DWARF, YOU) == null and not drawn().any(func(word: String) -> bool: return word.contains(str(DWARF))),
		"one who fights nobody has none")
	# By id, both ways round, is still one pair.
	say("Room.Chars.Update", {"id": GANDALF, "fighting": WARG})
	check(drawn().size() == 3, "an id for a name is the same pair: %s" % [drawn()])
	# One side alone naming the other is a pair too.
	say("Room.Chars.Update", {"id": WOLF, "fighting": null, "position": "standing"})
	check(key(SOLDIER, WOLF) + " other" in drawn(), "a pair only one of whom names the other is drawn all the same")
	say("Room.Chars.Update", {"id": WOLF, "fighting": "a soldier"})

# -- The target's own opponent --------------------------------------------------------------------

func the_target() -> void:
	# The player's opponent fights the player: the player's own tether has that pair.
	say("Char.Vitals", {"opponent": "an orc", "opponent-hits": "hurt"})
	check(director.targets.opponent_id() == ORC and not drawn().any(func(word: String) -> bool: return word.begins_with(key(ORC, YOU))),
		"the player's own opponent is left to the player's tether: %s" % [drawn()])
	await settle(2)
	check(director._tether.visible, "which shows")
	# The player hits the warg, which is on Gandalf.
	say("Char.Vitals", {"opponent": "a hungry warg", "opponent-hits": "fine"})
	check(drawn() == wanted({key(ORC, YOU): "you", key(GANDALF, WARG): "target", key(SOLDIER, WOLF): "other"}),
		"the opponent's own opponent, who is not the player, has the target's tether: %s" % [drawn()])
	var amber: MeshInstance3D = CombatTethers.pair_mesh(director, GANDALF, WARG)
	await settle(2)
	check(absf(amber.global_transform.basis.x.length() - CombatDirector.PAIR_WIDTHS["target"]) < 0.001
		and (amber.material_override as StandardMaterial3D).albedo_color.is_equal_approx(CombatDirector.PAIR_COLOURS["target"]),
		"thinner than the player's and in its own colour, the same tether dressed anew")
	say("Char.Vitals", {"opponent": null, "opponent-hits": null})
	check(key(GANDALF, WARG) + " other" in drawn() and key(ORC, YOU) + " you" in drawn(), "with no opponent it is a pair like the others again")
	# A figure picked is the target.
	director.targets.select(WOLF)
	check(drawn() == wanted({key(ORC, YOU): "you", key(GANDALF, WARG): "other", key(SOLDIER, WOLF): "target"}),
		"a figure picked is the target: its opponent's tether: %s" % [drawn()])
	director.targets.select(GANDALF)
	check(key(GANDALF, WARG) + " target" in drawn() and key(SOLDIER, WOLF) + " other" in drawn(), "and the pick moving moves it")
	director.targets.select(ORC)
	check(drawn() == wanted({key(ORC, YOU): "you", key(GANDALF, WARG): "other", key(SOLDIER, WOLF): "other"}),
		"a target that fights the player has only the warm one: %s" % [drawn()])
	director.targets.select(-1)

# -- A look ---------------------------------------------------------------------------------------

func a_look() -> void:
	# The room again, the pairs different: the soldier's wolf is on Gandalf now, the soldier fights nobody, a snaga
	# came for the player.
	say("Room.Chars.Set", [
		who(ORC, "an orc", "you"),
		who(SNAGA, "a snaga", "you"),
		who(GANDALF, "*Gandalf*", "a hungry warg", "ally"),
		who(WARG, "a hungry warg", "Gandalf"),
		who(SOLDIER, "a soldier"),
		who(WOLF, "a grey wolf", "Gandalf"),
	])
	check(drawn() == wanted({key(ORC, YOU): "you", key(SNAGA, YOU): "you", key(GANDALF, WARG): "other", key(WOLF, GANDALF): "other"}),
		"a Set with other pairs changes them all at once: %s" % [drawn()])
	CombatTethers.update_pairs(director, CombatDirector.PAIR_FADE)
	await settle(2)
	check(CombatTethers.pair_mesh(director, SOLDIER, WOLF) == null, "and the tether of a pair that is no more is gone after its fade")
	check(CombatTethers.pair_mesh(director, WOLF, GANDALF).visible and CombatTethers.pair_mesh(director, SNAGA, YOU).visible, "the new ones show")
	say("Room.Chars.Update", {"id": WOLF, "fighting": "a soldier"})
	check(key(SOLDIER, WOLF) + " other" in drawn() and not key(WOLF, GANDALF) + " other" in drawn(), "an Update of one `fighting` changes that pair alone: %s" % [drawn()])

# -- Leaving, and not in the room -----------------------------------------------------------------

func leaving() -> void:
	say("Room.Chars.Remove", WARG)
	check(not drawn().any(func(word: String) -> bool: return word.contains(str(WARG))), "one of a pair leaving takes its tether: %s" % [drawn()])
	check(drawn() == wanted({key(ORC, YOU): "you", key(SNAGA, YOU): "you", key(SOLDIER, WOLF): "other"}),
		"Gandalf, who still fights a warg that is not here, has none: %s" % [drawn()])
	await settle(2)
	var gone: MeshInstance3D = CombatTethers.pair_mesh(director, GANDALF, WARG)
	check(gone == null or not gone.visible, "and it is not drawn to where the warg stood")
	say("Room.Chars.Update", {"id": SNAGA, "fighting": "Boromir"})
	check(not drawn().any(func(word: String) -> bool: return word.contains(str(SNAGA))), "nobody is tethered to a name that is nobody in the room")
	say("Room.Chars.Update", {"id": SNAGA, "fighting": 999})
	check(not drawn().any(func(word: String) -> bool: return word.contains(str(SNAGA))), "nor to an id that is")
	say("Room.Chars.Set", [])
	check(drawn().is_empty(), "an empty room again: none")
	CombatTethers.update_pairs(director, CombatDirector.PAIR_FADE)
	await settle(2)
	check(director._pairs.is_empty(), "and none left fading")

# -- Fading ---------------------------------------------------------------------------------------

func fading() -> void:
	three_pairs()
	CombatTethers.update_pairs(director, 0.0)
	var pair: MeshInstance3D = CombatTethers.pair_mesh(director, SOLDIER, WOLF)
	check(pair != null and not pair.visible, "a new tether starts unseen")
	CombatTethers.update_pairs(director, CombatDirector.PAIR_FADE * 0.5)
	check(pair.visible and pair.transparency > 0.4 and pair.transparency < 0.6
		and pair.global_transform.basis.x.length() < CombatDirector.PAIR_WIDTHS["other"] * 0.6, "half faded in half way through: %.2f" % pair.transparency)
	CombatTethers.update_pairs(director, CombatDirector.PAIR_FADE)
	check(is_zero_approx(pair.transparency), "whole after its fade")
	say("Room.Chars.Update", {"id": SOLDIER, "fighting": null})
	say("Room.Chars.Update", {"id": WOLF, "fighting": null})
	CombatTethers.update_pairs(director, CombatDirector.PAIR_FADE * 0.5)
	check(is_instance_valid(pair) and pair.visible and pair.transparency > 0.4 and not key(SOLDIER, WOLF) + " other" in drawn(),
		"a pair that stopped fades out, no longer counted")
	var children: int = director.get_child_count()
	for step: int in range(5):
		CombatTethers.update_pairs(director, 0.01)
	check(director.get_child_count() == children, "following the figures makes nothing new")
	CombatTethers.update_pairs(director, CombatDirector.PAIR_FADE)
	check(CombatTethers.pair_mesh(director, SOLDIER, WOLF) == null, "and is dropped when it has faded out")
	director.forget()
	check(director._pairs.is_empty(), "the link gone: none")
