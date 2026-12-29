# tier: fast
extends "res://tests/combat_smoke.gd"

var PATH: String = test_path("fight-sounds-smoke.cfg")

func run() -> void:
	place_checks()
	distance_checks()
	event_checks()
	stagger_checks()
	hurt_checks()
	await tell_checks()
	await blow_checks()
	await burst_checks()
	await fall_checks()
	await voice_checks()
	await notice_checks()
	await idle_checks()
	shipped_special_checks()
	await special_checks()
	await miss_checks()
	await arrow_checks()
	await mail_checks()
	await ride_checks()
	await moment_checks()
	await landing_checks()
	await death_checks()
	await deathtrap_checks()
	await cap_checks()
	await timing_checks()
	await admission_checks()
	print("fight sounds smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func made_engine() -> SoundEngine:
	var engine := SoundEngine.new(SoundSettings.new(PATH, false), true)
	root.add_child(engine)
	engine.shots = ShotVoices.new(engine)
	engine.add_child(engine.shots)
	engine.shots.set_process(false)
	engine.shots.rng.seed = 532
	return engine

func place_checks() -> void:
	var ear := Vector3(1.0, 1.6, 1.0)
	var none: SoundPlace.Place = SoundPlace.none()
	var struck: SoundPlace.Place = SoundPlace.point(ear)
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD]:
		var from: SoundPlace.Place = SoundPlace.point(ear + side * 3.0 + Vector3.UP * 2.0)
		var place: SoundPlace.Place = SoundPlace.of_contact(ear, true, from, struck)
		check(place.placed and place.at.is_equal_approx(ear + side * SoundPlace.TOWARDS),
			"a blow on the listener sounds %.1f towards its attacker, level with the ear: %s" % [SoundPlace.TOWARDS, place.at])
	check(not SoundPlace.of_contact(ear, true, none, struck).placed, "a blow on the listener from nobody has no direction")
	check(not SoundPlace.of_contact(ear, true, SoundPlace.point(ear + Vector3.UP), struck).placed,
		"nor one from straight above")
	var other: SoundPlace.Place = SoundPlace.point(Vector3(5.0, 0.0, 0.0))
	check(SoundPlace.of_contact(ear, false, none, other) == other, "a blow on another sounds at the one struck")
	check(SoundPlace.of_contact(ear, false, other, none) == other, "with nobody struck, at the attacker")
	check(not SoundPlace.of_contact(ear, false, none, none).placed, "with neither, at the listener")

func event_checks() -> void:
	var made := SoundCatalogue.new({
		"hit": {"files": ["a.ogg"]},
		"hard": {"files": ["b.ogg"]},
		"shatter": {"files": ["c.ogg"]},
	}, SoundCatalogue.FILES, ReactionRules.of_text("#reaction blow.hit sound=hit\n#reaction blow.hit.whip sound=hit\n#reaction blow.hard sound=hard\n#reaction blow.hard.shatter sound=shatter"))
	check(made.heard_on("blow.hit.slash") == "hit" and made.heard_on("blow.hit.") == "hit", "an event with no sound of its own takes its kind's")
	check(made.heard_on("blow.hard.shatter") == "shatter" and made.heard_on("blow.hard.crush") == "hard",
		"a shatter has its own sound where one is named, else the hard blow's")
	check(made.heard_on("tell.group").is_empty(), "an event nothing names is silent")

func stagger_checks() -> void:
	check(ShotVoices.staggered(1.0, 0.05) == 0.0, "a sound after its gap starts at once")
	check(is_equal_approx(ShotVoices.staggered(0.02, 0.05), 0.03), "one inside the gap waits for it")
	check(ShotVoices.staggered(0.0, 0.08) <= ShotVoices.STAGGER_MOST, "never longer than the most")
	check(ShotVoices.staggered(0.1, 1.0) < 0.0, "one that would wait longer is merged into the first")

func hurt_checks() -> void:
	check(FightSounds.fall_kind(100.0, 96.0, 100.0) == FightSounds.Hurt.PLAIN, "a small fall is a plain hurt")
	check(FightSounds.fall_kind(100.0, 84.0, 100.0) == FightSounds.Hurt.HEAVY, "a sixth of the pool at once is heavy")
	check(FightSounds.fall_kind(48.0, 44.0, 100.0) == FightSounds.Hurt.HEAVY, "crossing down into a worse word is heavy")
	check(FightSounds.fall_kind(98.0, 94.0, 100.0) == FightSounds.Hurt.PLAIN, "above the first bad word a crossing is plain")
	check(FightSounds.fall_kind(50.0, 60.0, 100.0) == FightSounds.Hurt.NONE, "healing is no hurt")
	check(FightSounds.fall_kind(-1.0, 60.0, 100.0) == FightSounds.Hurt.NONE, "the first reading is no hurt")
	check(FightSounds.hurt_of(FightSounds.Hurt.HEAVY, 0.4) == FightSounds.Hurt.NONE, "a fall beside a blow is the blow's sound")
	check(FightSounds.hurt_of(FightSounds.Hurt.HEAVY, -0.3) == FightSounds.Hurt.NONE, "also with the blow still in the air")
	check(FightSounds.hurt_of(FightSounds.Hurt.PLAIN, 5.0) == FightSounds.Hurt.PLAIN, "a fall with no blow sounds")
	var engine: SoundEngine = made_engine()
	var vitals := CharVitals.new()
	var fights := FightSounds.new(engine.shots)
	fights.vitals = vitals
	vitals.vitals_changed.connect(fights.on_vitals)
	vitals.receive("Char.Vitals", {"hp": 390, "maxhp": 394})
	vitals.receive(Protocol.MMAPPER_CHAR_SCORE, {"hp": 263, "maxhp": 394})
	check(fights.hurt_due == INF, "a score reply that corrects an old count is no hurt")
	vitals.receive("Char.Vitals", {"hp": 240})
	check(fights.hurt_due < INF, "a fall MUME reports afterwards is one")
	var time := SessionClock.frozen_at(100.0)
	vitals.clock = time.seconds
	var hit: Dictionary = {"kind": "blow", "actor": "A boar", "target": "you", "outcome": "hit"}
	vitals.receive("Char.Vitals", {"hp": 240})
	fights.hurt_due = INF
	time.advance(5.0)
	vitals.receive(Protocol.MMAPPER_COMBAT_EVENT, hit)
	vitals.receive("Char.Vitals", {"hp": 200})
	check(fights.hurt_due == INF, "a bare count that catches up with earlier hits is no hurt")
	vitals.receive("Char.Vitals", {"hp": 190})
	check(fights.hurt_due < INF, "the next fall is one")
	fights.hurt_due = INF
	time.advance(5.0)
	vitals.receive(Protocol.MMAPPER_COMBAT_EVENT, hit)
	vitals.receive("Char.Vitals", {"hp": 150, "hp-string": "wounded"})
	check(fights.hurt_due < INF, "a fall to a worse word is one, also after an old count")
	fights.free()
	vitals.free()
	engine.queue_free()

func tell_checks() -> void:
	check(NotifySounds.tell_heard(SoundSettings.TELL_IDLE, false, 0.0), "a tell sounds with the window in the background")
	check(NotifySounds.tell_heard(SoundSettings.TELL_IDLE, true, NotifySounds.IDLE_AFTER), "and after a minute without input")
	check(not NotifySounds.tell_heard(SoundSettings.TELL_IDLE, true, 5.0), "not while the player is at the keys")
	check(NotifySounds.tell_heard(SoundSettings.TELL_ALWAYS, true, 0.0), "always, when set so")
	check(not NotifySounds.tell_heard(SoundSettings.TELL_NEVER, false, 999.0), "never, when set so")
	var engine: SoundEngine = made_engine()
	var notes := NotifySounds.new(engine.shots)
	engine.add_child(notes)
	var now: Array[float] = [100.0]
	notes.clock = func() -> float: return now[0]
	notes.focused = func() -> bool: return false
	await settle()
	check(notes.message(LastTeller.DIRECT, {}) and engine.shots.sounding() == 1, "a tell in the background sounds")
	check(engine.shots.flats.any(func(voice: ShotVoices.Voice) -> bool: return voice.shot != null and voice.flat.bus == SoundMix.NOTIFY),
		"on the notifications' bus, with no place")
	engine.shots.clock += 0.01
	check(notes.message(LastTeller.GROUP, {}) and engine.shots.sounding() == 2, "a group tell has its own sound beside the tell's")
	engine.settings.set_value(SoundSettings.TELL, "sometimes", false)
	check(engine.settings.choice(SoundSettings.TELL) == SoundSettings.TELL_IDLE, "a tell setting that is no choice is the default")
	engine.queue_free()
	await settle()

func bound(room: Dictionary) -> SoundEngine:
	var engine: SoundEngine = made_engine()
	engine.fights = FightSounds.new(engine.shots)
	engine.add_child(engine.fights)
	engine.fights.bind(room["director"], room["vitals"])
	var actor: EntityView = room["actor"]
	engine.listener.global_position = actor.global_position + Vector3.UP * SoundEngine.HEAD
	return engine

func sounding(engine: SoundEngine) -> Array[ShotVoices.Shot]:
	var out: Array[ShotVoices.Shot] = []
	for voice: ShotVoices.Voice in engine.shots.voices():
		if voice.shot != null:
			out.append(voice.shot)
	return out

func ids_of(shots: Array[ShotVoices.Shot]) -> PackedStringArray:
	var out := PackedStringArray()
	for shot: ShotVoices.Shot in shots:
		out.append(shot.id)
	out.sort()
	return out

func blow_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var feed: CombatFeed = room["feed"]
	var actor: EntityView = room["actor"]
	var orc: EntityView = room["occupants"].views[10]
	var engine: SoundEngine = bound(room)
	var ear: Vector3 = engine.listener.global_position
	var swings: Array[Dictionary] = []
	var contacts: Array[Dictionary] = []
	director.blow_swung.connect(func(event: Dictionary, attacker: EntityView, defender: EntityView, lands: float, catching: bool) -> void:
		var shot: ShotVoices.Shot = engine.fights.swing_shot(event, attacker, defender, lands, catching, 0)
		swings.append({"event": event, "lands": lands, "shot": shot}))
	director.blow_contact.connect(func(event: Dictionary, attacker: EntityView, defender: EntityView, _catching: bool) -> void:
		contacts.append({"event": event, "shots": engine.fights.contact_shots(event, attacker, defender)}))
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "a burly orc", "target": "you",
		"verb": "slash", "part": "body", "severity": "extremely hard"})
	await impact(director)
	check(swings.size() == 1 and contacts.size() == 1, "a hit is one swing and one contact: %d, %d" % [swings.size(), contacts.size()])
	var swing: ShotVoices.Shot = swings[0]["shot"]
	check(swing != null and swing.id == "fight.swing" and swing.place.placed, "the orc's swing sounds from the orc")
	check(swing.span > 0.0 and swing.span <= float(swings[0]["lands"]) - FightSounds.SWING_EARLY + 0.001,
		"and is over before the blow lands: %.2f of %.2f" % [swing.span, float(swings[0]["lands"])])
	var hit: Array[ShotVoices.Shot] = contacts[0]["shots"]
	check(ids_of(hit) == PackedStringArray(["fight.hit.heavy", "fight.hit.slash", "fight.hurt"]),
		"a hard slash on the player is the blade, the heavy layer and the hurt: %s" % [ids_of(hit)])
	var towards: Vector3 = orc.global_position - ear
	towards.y = 0.0
	check(hit[0].place.placed and hit[0].place.at.is_equal_approx(ear + towards.normalized() * SoundPlace.TOWARDS),
		"placed towards the orc from the ear")
	check(not hit[2].place.placed, "the hurt is the player's own body: no place")
	var shattering: Dictionary = {"kind": "blow", "outcome": "hit", "actor": "you", "target": "a burly orc", "verb": "pound",
		"effect": "shatter"}
	check(ids_of(engine.fights.contact_shots(shattering, actor, orc)) == PackedStringArray(["fight.hit.crush", "fight.hit.shatter"]),
		"a blow that shatters has the breaking layer, not the heavy one")
	swings.clear()
	contacts.clear()
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "miss", "actor": "you", "target": "a burly orc",
		"verb": "pierce", "part": "body"})
	await impact(director)
	check(swings.size() == 1 and contacts.is_empty(), "a miss is the swing with nothing after it")
	check(swings[0]["shot"] != null and not (swings[0]["shot"] as ShotVoices.Shot).place.placed, "the player's own swing has no place")
	swings.clear()
	for outcome: Array in [["parry", "", "fight.parry"], ["parry", "block", "fight.block"], ["dodge", "", "fight.dodge"],
			["dodge", "shimmer", "fight.dodge"]]:
		contacts.clear()
		feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": outcome[0], "detail": outcome[1], "actor": "you",
			"target": "a burly orc", "verb": "pierce", "part": "body"})
		await impact(director)
		check(contacts.size() == 1 and ids_of(contacts[0]["shots"]) == PackedStringArray([outcome[2]]),
			"a %s %s is %s: %s" % [outcome[0], outcome[1], outcome[2], contacts])
	contacts.clear()
	swings.clear()
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "a tall man", "target": "a burly orc",
		"verb": "pound", "part": "body"})
	await impact(director)
	var others: Array[ShotVoices.Shot] = contacts[0]["shots"]
	check(ids_of(others) == PackedStringArray(["fight.hit.crush"]) and others[0].place.at.is_equal_approx(SoundPlace.figure(orc).at),
		"a stranger's blow on the orc sounds at the orc")
	check(others[0].rank < hit[0].rank and others[0].gain_db < hit[0].gain_db + FightSounds.OTHERS_DB + 6.0,
		"lower and quieter than a blow on the player")
	var stranger: Dictionary = {"kind": "blow", "outcome": "hit", "actor": "a tall man", "target": "a burly orc", "verb": "pound"}
	check(engine.fights.swing_shot(stranger, room["occupants"].views[11], orc, 0.3, false, FightSounds.BUSY + 1) == null,
		"a stranger's swing is dropped while the fight is loud")
	check(engine.fights.swing_shot({"actor": "you"}, actor, orc, 0.3, false, FightSounds.BUSY + 1) != null, "the player's never")
	check(engine.fights.swing_shot({"actor": "you"}, actor, orc, 0.3, true, 0) == null, "no swing while catching up")
	var loosed: ShotVoices.Shot = engine.fights.swing_shot({"actor": "you", "verb": "shoot"}, actor, orc, 0.3, false, 0)
	check(loosed != null and loosed.id == "fight.shoot", "a shot is the bow, not a blade through the air")
	contacts.clear()
	feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": "you", "target": "a burly orc",
		"detail": "fireball"})
	await impact(director)
	check(contacts.is_empty(), "a spell's hit never sounds as a blow")
	check(not sounding(engine).is_empty() or engine.shots.last.size() > 0, "the blows played on the pool")
	engine.queue_free()
	await end_fight(room)

func burst_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var orc: EntityView = room["occupants"].views[10]
	var engine: SoundEngine = bound(room)
	engine.fights.set_process(false)
	engine.shots.stop_all()
	engine.shots.clock = 100.0
	engine.fights.on_contact({"outcome": "dodge", "actor": "you", "target": "a burly orc"}, room["actor"], orc, true)
	engine.fights.on_contact({"outcome": "hit", "actor": "a burly orc", "target": "you", "verb": "slash"}, orc, room["actor"], true)
	engine.fights.on_contact({"outcome": "dodge", "actor": "you", "target": "a burly orc"}, room["actor"], orc, true)
	check(sounding(engine).is_empty(), "a burst catching up waits for its frame")
	engine.fights.tick()
	check(ids_of(sounding(engine)) == PackedStringArray(["fight.hit.slash", "fight.hurt"]),
		"and plays only its most important contact: %s" % [ids_of(sounding(engine))])
	engine.queue_free()
	await end_fight(room)

func fall_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var orc: EntityView = room["occupants"].views[10]
	var engine: SoundEngine = bound(room)
	engine.fights.set_process(false)
	engine.shots.stop_all()
	var other: ShotVoices.Shot = engine.fights.fall_shot(orc)
	check(other != null and other.id == engine.fights.sounds.heard_on(FightSounds.FALL) and other.id == "fight.fall", "somebody else's body falling has its sound")
	check(other != null and other.place.placed, "and it falls where that body is")
	check(engine.fights.fall_shot(room["actor"]) == null, "your own body falling plays no fall")
	check(engine.fights.fall_shot(null) == null, "and a body nobody has plays none")
	engine.queue_free()
	await end_fight(room)

func voice_checks() -> void:
	check(FightSounds.own_voice({}) == "man", "with no profile the voice is the man's")
	check(FightSounds.own_voice({"sex": "female", "side": "free"}) == "woman.free", "a woman of the west side")
	check(FightSounds.own_voice({"sex": "female", "side": "shadow"}) == "woman.shadow", "a woman of the dark side")
	check(FightSounds.cry_due(false, 3.0) and not FightSounds.cry_due(false, 1.5), "a cry rests %.1f s" % FightSounds.CRY_REST)
	check(FightSounds.cry_due(true, 1.5) and not FightSounds.cry_due(true, 0.5), "a scream rests %.1f s" % FightSounds.SCREAM_REST)
	var room: Dictionary = await fight_room(["a burly orc"])
	var orc: EntityView = room["occupants"].views[10]
	var engine: SoundEngine = bound(room)
	var fights: FightSounds = engine.fights
	var time: Array[float] = [100.0]
	fights.set_process(false)
	fights.clock = func() -> float: return time[0]
	var heard: Dictionary[String, String] = {}
	for played: Dictionary in [{"sex": "male", "side": "free"}, {"sex": "male", "side": "shadow"}, {"sex": "female", "side": "free"},
			{"sex": "female", "side": "shadow"}]:
		fights.profile = func() -> Dictionary: return played
		heard[FightSounds.own_voice(played)] = fights.cry_shot(false).id + " " + fights.cry_shot(true).id
	check(heard["man.free"] == heard["man.shadow"] and heard["man.free"] == "voice.man.cry voice.man.scream",
		"one man's voice for every race: %s" % [heard])
	check(heard["woman.free"] == "voice.woman.cry voice.woman.scream", "the west side's women have theirs: %s" % heard["woman.free"])
	check(heard["woman.shadow"] == "voice.woman_dark.cry voice.woman_dark.scream",
		"the dark side's women have theirs: %s" % heard["woman.shadow"])
	fights.profile = func() -> Dictionary: return {"sex": "female", "side": "free"}
	var blow: Dictionary = {"outcome": "hit", "actor": "a burly orc", "target": "you", "verb": "slash"}
	engine.shots.stop_all()
	fights.on_contact(blow, orc, room["actor"], false)
	check(ids_of(sounding(engine)).has("voice.woman.cry"), "a blow on you makes your character cry out: %s" % [ids_of(sounding(engine))])
	engine.shots.stop_all()
	time[0] += 1.0
	fights.on_contact(blow, orc, room["actor"], false)
	check(not ids_of(sounding(engine)).has("voice.woman.cry"), "not again within the rest")
	engine.shots.stop_all()
	fights.on_contact({"outcome": "hit", "actor": "you", "target": "a burly orc", "verb": "slash"}, room["actor"], orc, false)
	time[0] += 5.0
	fights.on_contact({"outcome": "hit", "actor": "you", "target": "a burly orc", "verb": "slash"}, room["actor"], orc, false)
	check(not Array(ids_of(sounding(engine))).any(func(id: String) -> bool: return id.begins_with("voice.")), "your own blows make no cry")
	engine.shots.stop_all()
	var shipped: Reactions = fights.sounds.reactions
	fights.sounds.reactions = ReactionRules.of_text(FileAccess.get_file_as_string("res://data/config/system/reactions.txt") + "\n#reaction blow.hit.slash off\n")
	fights.cried = -INF
	fights.on_contact(blow, orc, room["actor"], false)
	var hushed: PackedStringArray = ids_of(sounding(engine))
	check(hushed.has("voice.woman.cry") and not Array(hushed).any(func(id: String) -> bool: return id.begins_with("fight.hit")),
		"the hit's own sound switched off, you still cry out: %s" % [hushed])
	fights.sounds.reactions = shipped
	engine.shots.stop_all()
	fights.cried = -INF
	fights.play_hurt(FightSounds.Hurt.HEAVY)
	check(ids_of(sounding(engine)).has("voice.woman.scream"), "a heavy fall with no blow is a scream: %s" % [ids_of(sounding(engine))])
	engine.queue_free()
	await end_fight(room)

func voiced(room: Dictionary, time: Array[float]) -> SoundEngine:
	var engine: SoundEngine = bound(room)
	var races: Dictionary = {"burly orc": "orc", "grim orc": "orc", "old troll": "troll", "grey wolf": "wolf", "brown bear": "bear", "tusky boar": "boar"}
	engine.fights.mobs = MobVoices.new({"races": {"orc": "orc", "troll": "troll", "wolf": "beast.wolf", "bear": "beast.bear", "boar": "beast.boar"}},
		func(mob: String) -> String: return str(races.get(MobDatabase.key_of(mob), "")))
	engine.fights.set_process(false)
	engine.fights.clock = func() -> float: return time[0]
	engine.fights.rng.seed = 551
	engine.shots.stop_all()
	return engine

func heard_after(engine: SoundEngine, does: Callable) -> PackedStringArray:
	engine.shots.stop_all()
	does.call()
	return ids_of(sounding(engine))

func fights_on(room: Dictionary, id: int, whom: Variant) -> void:
	(room["chars"] as RoomChars).receive("Room.Chars.Update", {"id": id, "fighting": whom})

func notice_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a grim orc", "an old troll", "a grey wolf", "a brown bear"])
	var chars: RoomChars = room["chars"]
	var time: Array[float] = [1000.0]
	var engine: SoundEngine = voiced(room, time)
	var notice := PackedStringArray(["mob.orc.notice"])
	var attack: Dictionary = {"actor": "a grim orc", "target": "you", "verb": "slash"}
	var swing: Callable = func() -> void:
		engine.fights.on_swung(attack, room["occupants"].views[11], room["actor"], 0.4, false)
	check(heard_after(engine, fights_on.bind(room, 10, "you")).is_empty(), "one that fought you already when you saw it gives no notice")
	check(heard_after(engine, fights_on.bind(room, 11, "you")) == notice, "a creature that turns on you gives its notice")
	engine.shots.stop_all()
	fights_on(room, 11, null)
	fights_on(room, 11, "you")
	check(sounding(engine).is_empty(), "not again when it turns on you a second time in the fight")
	time[0] += 1.0
	check(not heard_after(engine, swing).has("mob.orc.attack"), "its first blow right after has no attack cry on top")
	time[0] += 10.0
	check(heard_after(engine, swing).has("mob.orc.attack"), "a later one has")
	fights_on(room, 11, null)
	time[0] += FightSounds.NOTICE_AGAIN + 1.0
	check(heard_after(engine, fights_on.bind(room, 11, "you")) == notice, "after a good while away from you it does again")
	var figure: EntityView = room["occupants"].views[11]
	engine.shots.stop_all()
	fights_on(room, 11, null)
	time[0] += FightSounds.NOTICE_AGAIN + 1.0
	fights_on(room, 11, "you")
	check(sounding(engine).size() == 1 and sounding(engine)[0].place.at.is_equal_approx(SoundPlace.figure(figure).at), "at its figure")
	fights_on(room, 11, null)
	time[0] += FightSounds.NOTICE_AGAIN + 1.0
	engine.shots.stop_all()
	swing.call()
	fights_on(room, 11, "you")
	check(ids_of(sounding(engine)).has("mob.orc.attack") and not ids_of(sounding(engine)).has("mob.orc.notice"),
		"where the blow comes first, its attack cry stands alone")
	check(heard_after(engine, fights_on.bind(room, 12, "you")) == PackedStringArray(["mob.troll.notice"]), "a troll turns on you with its own")
	check(heard_after(engine, fights_on.bind(room, 13, "you")) == PackedStringArray(["mob.wolf.notice"]), "a wolf with the wolf's, not the plain beast's")
	check(heard_after(engine, fights_on.bind(room, 14, "you")).is_empty(), "a bear, a kind with no notice of its own, is silent")
	time[0] += 10.0
	check(heard_after(engine, func() -> void:
		chars.receive("Room.Chars.Remove", 11)
		chars.receive("Room.Chars.Add", {"id": 11, "name": "a grim orc", "type": "npc", "fighting": "you"})).is_empty(),
		"one that comes in already fighting you gives none")
	chars.receive("Room.Chars.Remove", 11)
	chars.receive("Room.Chars.Add", {"id": 11, "name": "a grim orc", "type": "npc"})
	check(heard_after(engine, fights_on.bind(room, 11, "you")) == notice, "one that left and came back does")
	var fighter: Dictionary = {"id": 20, "name": "a burly orc", "type": "npc", "fighting": "you"}
	time[0] += 10.0
	check(heard_after(engine, func() -> void:
		chars.receive("Room.Info", {})
		chars.receive("Room.Chars.Set", [fighter])
		chars.receive("Room.Chars.Set", [fighter])).is_empty(), "entering a room and a room told again are silent")
	chars.receive("Room.Chars.Add", {"id": 21, "name": "a grim orc", "type": "player"})
	check(heard_after(engine, fights_on.bind(room, 21, "you")).is_empty(), "a player gives none, whatever the name")
	engine.queue_free()
	await end_fight(room)

func idle_heard(engine: SoundEngine, time: Array[float], rounds: int = 1) -> PackedStringArray:
	var heard := PackedStringArray()
	for index: int in rounds:
		time[0] += FightSounds.IDLE_WAIT.y + 1.0
		heard.append_array(heard_after(engine, engine.fights.tick))
	return heard

func idle_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a grim orc", "a grey wolf", "an old troll", "a tusky boar"])
	var chars: RoomChars = room["chars"]
	var time: Array[float] = [1000.0]
	var engine: SoundEngine = voiced(room, time)
	check(idle_heard(engine, time).is_empty(), "nobody idles while one of the room fights you")
	fights_on(room, 10, null)
	var one: PackedStringArray = idle_heard(engine, time)
	check(one.size() == 1 and one[0] in ["mob.orc.idle", "mob.wolf.idle", "mob.troll.idle"], "in peace one creature of the room is heard: %s" % [one])
	check(sounding(engine)[0].place.placed and is_zero_approx(sounding(engine)[0].gain_db), "at its figure, as loud as its take")
	engine.shots.stop_all()
	time[0] += FightSounds.IDLE_WAIT.x - 1.0
	engine.fights.tick()
	check(sounding(engine).is_empty(), "and none for a long pause after it")
	var all: PackedStringArray = idle_heard(engine, time, 40)
	check(all.size() == 40 and all.has("mob.orc.idle") and all.has("mob.wolf.idle") and all.has("mob.troll.idle"),
		"one at a time, now one creature, now another")
	check(not all.has("mob.beast.idle"), "and the boar, a kind with no idle take, never with the bear's")
	(room["vitals"] as CharVitals).receive("Char.Vitals", {"opponent": "a wild boar"})
	check((room["vitals"] as CharVitals).engaged() and idle_heard(engine, time).is_empty(), "nobody idles while you have an opponent")
	(room["vitals"] as CharVitals).receive("Char.Vitals", {"opponent": null})
	check(not (room["vitals"] as CharVitals).engaged() and not idle_heard(engine, time).is_empty(), "after it they do")
	time[0] += FightSounds.IDLE_WAIT.y + 1.0
	engine.shots.stop_all()
	for id: String in ["fight.hit.slash", "fight.hit.crush", "fight.hit.pierce", "fight.dodge", "fight.parry"]:
		var shot := ShotVoices.Shot.new()
		shot.id = id
		shot.place = SoundPlace.point(engine.listener.global_position)
		engine.shots.play(shot)
	var loud: int = engine.shots.sounding()
	engine.fights.tick()
	check(loud > FightSounds.BUSY and engine.shots.sounding() == loud, "an idle cry is dropped while sounds are busy: %d" % loud)
	for word: String in AvatarState.WORDS:
		if AvatarState.WORDS[word] not in FightSounds.SILENT_STATES:
			continue
		for id: int in [10, 11, 12, 13]:
			chars.receive("Room.Chars.Update", {"id": id, "position": word})
		check(idle_heard(engine, time).is_empty(), "a creature %s does not idle, nor a kind with no idle take" % word)
	chars.receive("Room.Info", {})
	chars.receive("Room.Chars.Set", [{"id": 30, "name": "a burly orc", "type": "player", "position": "standing"}])
	check(idle_heard(engine, time, 3).is_empty(), "a player never does")
	chars.receive("Room.Chars.Add", {"id": 31, "name": "a burly orc", "type": "npc", "position": "standing"})
	check(idle_heard(engine, time).size() == 1, "a creature that joins does")
	chars.receive("Room.Chars.Remove", 31)
	chars.receive("Room.Chars.Remove", 30)
	check(engine.fights.idle_due == INF and idle_heard(engine, time).is_empty(), "an empty room has no pause running")
	engine.queue_free()
	await end_fight(room)

func arrow_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var orc: EntityView = room["occupants"].views[10]
	var man: EntityView = room["occupants"].views[11]
	var engine: SoundEngine = bound(room)
	engine.fights.set_process(false)
	var fly: String = "fight.arrow.fly"
	var arrow: Callable = func() -> ShotVoices.Shot:
		for shot: ShotVoices.Shot in sounding(engine):
			if shot.id == fly:
				return shot
		return null
	for pair: Array in [["you", room["actor"], "a burly orc", orc], ["a tall man", man, "a burly orc", orc], ["a burly orc", orc, "you", room["actor"]]]:
		var event: Dictionary = {"actor": pair[0], "target": pair[2], "verb": "shoot"}
		engine.shots.stop_all()
		director.blow_swung.emit(event, pair[1], pair[3], 0.5, false)
		var shot: ShotVoices.Shot = arrow.call()
		var halfway: Vector3 = SoundPlace.figure(pair[1]).at.lerp(SoundPlace.figure(pair[3]).at, 0.5)
		check(shot != null and shot.place.placed and shot.place.at.is_equal_approx(halfway) and shot.span > 0.0 and shot.span <= 0.5,
			"%s shooting %s is an arrow between them until it lands" % [pair[0], pair[2]])
		check(ids_of(sounding(engine)).has("fight.shoot"), "beside the bow")
	for other: Array in [["slash", orc, false, "a blade"], ["", orc, false, "a blow with no weapon named"], ["shoot", orc, true, "a blow catching up"],
			["shoot", null, false, "a shot at nobody seen"]]:
		engine.shots.stop_all()
		director.blow_swung.emit({"actor": "you", "target": "a burly orc", "verb": other[0]}, room["actor"], other[1], 0.5, other[2])
		check(arrow.call() == null, "%s has no arrow" % other[3])
	check(engine.fights.fly_shot({"actor": "a tall man", "target": "a burly orc", "verb": "shoot"}, man, orc, 0.5, false, FightSounds.BUSY + 1) == null,
		"a stranger's arrow is dropped while the fight is loud")
	engine.queue_free()
	await end_fight(room)

const SPECIAL_LINES: String = "#reaction mob.special.web sound=mob.orc.attack\n#reaction mob.special.wind sound=mob.troll.attack\n" \
	+ "#reaction mob.special.shriek sound=mob.undead.attack\n#reaction mob.special.roar sound=mob.beast.attack\n" \
	+ "#reaction mob.special.howl sound=mob.wolf.attack\n#reaction mob.special.howl_far sound=mob.bear.attack\n" \
	+ "#reaction mob.special.whip sound=mob.person.attack\n#reaction mob.special.tail sound=mob.insect.attack\n"

func shipped_without_specials() -> String:
	var kept: PackedStringArray = []
	for line: String in FileAccess.get_file_as_string("res://data/config/system/reactions.txt").split("\n"):
		if not line.begins_with("#reaction mob.special.") and not line.begins_with("#reaction blow.miss.missile "):
			kept.append(line)
	return "\n".join(kept)

func with_specials(fights: FightSounds, extra: String = "") -> void:
	fights.sounds.reactions = ReactionRules.of_text(shipped_without_specials() + "\n" + SPECIAL_LINES + extra)

func without_specials(fights: FightSounds) -> void:
	fights.sounds.reactions = ReactionRules.of_text(shipped_without_specials())

func shipped_special_checks() -> void:
	var sounds: SoundCatalogue = SoundCatalogue.shipped()
	for detail: String in ["web-start", "web", "wind", "shriek", "roar", "howl", "far-howl", "whip", "tail"]:
		var event: String = MobVoices.special_event(detail)
		var heard: String = sounds.heard_on(event)
		check(heard == event and not sounds.playable(heard).is_empty(), "%s sounds with a file as shipped: %s" % [detail, heard])
	var miss: String = sounds.heard_on(FightSounds.MISS + ".missile")
	check(miss == "fight.arrow.miss" and not sounds.playable(miss).is_empty(), "a missed arrow sounds with a file as shipped: %s" % miss)

func special_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = room["occupants"].views[10]
	var engine: SoundEngine = bound(room)
	var fights: FightSounds = engine.fights
	var time: Array[float] = [100.0]
	fights.set_process(false)
	fights.clock = func() -> float: return time[0]
	fights.mobs = MobVoices.new({"races": {}}, func(_mob: String) -> String: return "")
	var told: Callable = func(detail: String, actor: String, target: String, way: String = "") -> PackedStringArray:
		return heard_after(engine, func() -> void:
			feed.receive("MMapper.Combat.Event", {"kind": "special", "detail": detail, "actor": actor, "target": target, "direction": way}))
	without_specials(fights)
	check(told.call("shriek", "a burly orc", "").is_empty(), "with no reactions line a special attack is silent")
	with_specials(fights)
	var expected: Dictionary[String, String] = {"wind": "mob.troll.attack", "shriek": "mob.undead.attack", "roar": "mob.beast.attack",
		"howl": "mob.wolf.attack", "whip": "mob.person.attack", "tail": "mob.insect.attack"}
	for detail: String in expected:
		time[0] += 100.0
		var heard: PackedStringArray = told.call(detail, "a burly orc", "you")
		check(heard == PackedStringArray([expected[detail]]), "%s is one sound: %s" % [detail, heard])
		var shot: ShotVoices.Shot = sounding(engine)[0]
		check(shot.place.placed and shot.place.at.is_equal_approx(SoundPlace.figure(orc).at), "%s at the creature that did it" % detail)
	var alone: PackedStringArray = told.call("wind", "an ebon wraith", "")
	check(alone == PackedStringArray(["mob.troll.attack"]) and not sounding(engine)[0].place.placed, "a creature no figure is seen for sounds with no place")
	check(told.call("wind", "you", "").is_empty(), "your own character is never a mob")
	time[0] += 100.0
	check(told.call("web-start", "a burly orc", "you") == PackedStringArray(["mob.orc.attack"]), "a web start sounds")
	time[0] += 2.0
	check(told.call("web", "a burly orc", "you").is_empty(), "the web that follows it is the same attack, not a second sound")
	check(told.call("web", "a tall man", "you") == PackedStringArray(["mob.orc.attack"]), "another creature's web is its own")
	time[0] += 100.0
	check(told.call("web", "a burly orc", "you") == PackedStringArray(["mob.orc.attack"]), "a spider webs one victim")
	check(told.call("web", "a burly orc", "Oswin") == PackedStringArray(["mob.orc.attack"]), "a spider of the same name webbing another victim is another web")
	check(told.call("web", "a burly orc", "Oswin").is_empty(), "the same web twice is one")
	time[0] += MobVoices.SPECIAL_RESTS["web"] + 1.0
	check(told.call("web", "a burly orc", "a tall man") == PackedStringArray(["mob.orc.attack"]), "a later web sounds again")
	time[0] += 100.0
	var hear: Vector3 = fights.ear()
	for way: Array in [["east", Vector3.RIGHT], ["west", Vector3.LEFT], ["north", Vector3.FORWARD], ["south", Vector3.BACK], ["up", Vector3.UP], ["down", Vector3.DOWN]]:
		var howled: PackedStringArray = told.call("far-howl", "", "", way[0])
		var far: ShotVoices.Shot = sounding(engine)[0] if not sounding(engine).is_empty() else null
		check(howled == PackedStringArray(["mob.bear.attack"]) and far != null and far.place.placed
			and far.place.at.is_equal_approx(hear + (way[1] as Vector3) * MobVoices.FAR) and far.gain_db < 0.0, "a howl from the %s is heard that way, some way off: %s" % [way[0], howled])
	check(told.call("far-howl", "", "", "sideways").is_empty(), "a howl from no direction is not placed anywhere")
	heard_after(engine, func() -> void: feed.receive("MMapper.Combat.Event", {"kind": "special", "detail": "mystery", "actor": "a burly orc"}))
	check(feed.unrouted == 1 and sounding(engine).is_empty(), "a special this client does not know is counted and silent")
	time[0] += 100.0
	var slap: PackedStringArray = heard_after(engine, func() -> void:
		feed.receive("MMapper.Combat.Event", {"kind": "bash", "detail": "tail", "actor": "a burly orc", "target": "a tall man"}))
	check(slap.has("mob.insect.attack"), "a tail slap that knocks somebody down sounds as the tail: %s" % [slap])
	var skills := SkillSounds.new(engine.shots)
	engine.add_child(skills)
	skills.bind(room["director"])
	var tail_bash: Dictionary = {"kind": "bash", "detail": "tail", "actor": "a burly orc", "target": "a tall man"}
	time[0] += 100.0
	engine.shots.clock += 100.0
	var both: PackedStringArray = heard_after(engine, func() -> void: feed.receive("MMapper.Combat.Event", tail_bash))
	check(both == PackedStringArray(["mob.insect.attack"]), "a tail slap with a tail take is that one sound, not the bash's too: %s" % [both])
	without_specials(fights)
	var plain: PackedStringArray = heard_after(engine, func() -> void: feed.receive("MMapper.Combat.Event", tail_bash))
	check(plain == PackedStringArray([skills.sounds.heard_on(SkillSounds.BASH)]), "with none it is the bash's sound, once: %s" % [plain])
	with_specials(fights)
	check(not heard_after(engine, func() -> void:
		feed.receive("MMapper.Combat.Event", {"kind": "bash", "actor": "a burly orc", "target": "a tall man"})).has("mob.insect.attack"), "a plain bash is no tail")
	check(fights.special_shot("wind", "a burly orc", "a tall man", "", FightSounds.BUSY + 1) == null, "a stranger's attack on another is dropped while the fight is loud")
	check(fights.special_shot("wind", "a burly orc", "you", "", FightSounds.BUSY + 1) != null, "one on the player is not")
	engine.queue_free()
	await end_fight(room)

func miss_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var feed: CombatFeed = room["feed"]
	var orc: EntityView = room["occupants"].views[10]
	var man: EntityView = room["occupants"].views[11]
	var engine: SoundEngine = bound(room)
	var fights: FightSounds = engine.fights
	fights.set_process(false)
	var arrow: String = "mob.bat.attack"
	var shot_at: Callable = func(outcome: String, verb: String) -> Array[ShotVoices.Shot]:
		engine.shots.stop_all()
		(room["director"] as CombatDirector)._busy.clear()
		(room["director"] as CombatDirector)._striking.clear()
		feed.receive("MMapper.Combat.Event", {"kind": "blow", "outcome": outcome, "actor": "a tall man", "target": "a burly orc", "verb": verb})
		return sounding(engine).filter(func(shot: ShotVoices.Shot) -> bool: return shot.id == arrow)
	without_specials(fights)
	check(shot_at.call("miss", "shoot").is_empty(), "with no reactions line a missed arrow is silent")
	with_specials(fights, "#reaction blow.miss.missile sound=" + arrow + "\n")
	var waits: Array[float] = []
	var note_wait: Callable = func(_event: Dictionary, _from: EntityView, _to: EntityView, wait: float, _late: bool) -> void: waits.append(wait)
	(room["director"] as CombatDirector).blow_timed.connect(note_wait)
	var passed: Array[ShotVoices.Shot] = shot_at.call("miss", "shoot")
	(room["director"] as CombatDirector).blow_timed.disconnect(note_wait)
	check(passed.size() == 1, "a missed arrow, driven through the director, passes once: %d" % passed.size())
	if passed.size() == 1:
		check(waits.size() == 1 and waits[0] > 0.0 and is_equal_approx(passed[0].delay, maxf(0.0, waits[0] - FightSounds.LAND_FLIGHT)),
			"when it would have arrived, as the landing strike is delayed: %.3f, lands after %s" % [passed[0].delay, waits])
		var to: Vector3 = SoundPlace.figure(orc).at
		var beyond: Vector3 = to - SoundPlace.figure(man).at
		beyond.y = 0.0
		check(passed[0].place.placed and passed[0].place.at.is_equal_approx(to + beyond.normalized() * FightSounds.PAST_TARGET), "a little beyond the target on the line of the shot")
	for outcome: String in ["dodge", "parry", "hit"]:
		check(shot_at.call(outcome, "shoot").is_empty(), "a %s gives no miss" % outcome)
	for blade: String in ["slash", "cleave", "stab", ""]:
		check(shot_at.call("miss", blade).is_empty(), "a blade's miss ('%s') stays silent" % blade)
	var miss: Dictionary = {"outcome": "miss", "actor": "a tall man", "target": "a burly orc", "verb": "shoot"}
	check(fights.miss_shot(miss, man, orc, 0.5, false, FightSounds.BUSY + 1) == null, "a stranger's miss is dropped while the fight is loud")
	check(fights.miss_shot(miss, man, orc, 0.5, true, 0) == null, "none while catching up")
	check(fights.miss_shot({"outcome": "miss", "actor": "a tall man", "target": "you", "verb": "shoot"}, man, room["actor"], 0.5, false, FightSounds.BUSY + 1) != null, "one at the player is not")
	engine.queue_free()
	await end_fight(room)

func landing_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var director: CombatDirector = room["director"]
	var orc: EntityView = room["occupants"].views[10]
	var man: EntityView = room["occupants"].views[11]
	var engine: SoundEngine = bound(room)
	engine.fights.set_process(false)
	var land: String = "fight.arrow.land"
	var plain: String = "fight.hit.pierce"
	var contact: Callable = func(event: Dictionary, attacker: EntityView, defender: EntityView, catching_up: bool) -> PackedStringArray:
		engine.shots.stop_all()
		director.blow_timed.emit(event, attacker, defender, 0.5, catching_up)
		director.blow_contact.emit(event, attacker, defender, catching_up)
		return ids_of(sounding(engine))
	for pair: Array in [["you", room["actor"]], ["a tall man", man]]:
		var heard: PackedStringArray = contact.call({"outcome": "hit", "actor": pair[0], "target": "a burly orc", "verb": "shoot"}, pair[1], orc, false)
		check(heard.has(land) and not heard.has(plain), "an arrow of %s that hits strikes, with no plain hit on top: %s" % [pair[0], heard])
		var struck: Array[ShotVoices.Shot] = sounding(engine).filter(func(shot: ShotVoices.Shot) -> bool: return shot.id == land)
		check(struck.size() == 1 and struck[0].place.placed and struck[0].place.at.is_equal_approx(SoundPlace.figure(orc).at), "at the one it hits")
		check(is_equal_approx(struck[0].delay, 0.5 - FightSounds.LAND_FLIGHT), "begun so that its strike meets the blow: %.2f" % struck[0].delay)
	var shot_at: Dictionary = {"outcome": "hit", "actor": "you", "target": "a burly orc", "verb": "shoot"}
	director.blow_timed.emit(shot_at, room["actor"], orc, 0.5, false)
	engine.shots.stop_all()
	director.blow_contact.emit(shot_at, room["actor"], orc, false)
	check(ids_of(sounding(engine)).has(plain), "an arrow whose own sound was cut off still has the plain hit")
	director.blow_timed.emit(shot_at, room["actor"], orc, 0.5, false)
	engine.shots.tick(0.25)
	engine.shots.stop_all()
	director.blow_contact.emit(shot_at, room["actor"], orc, false)
	check(not ids_of(sounding(engine)).has(plain) and engine.fights.landing.is_empty(), "one already heard has no plain hit after it")
	engine.shots.stop_all()
	var begun: Array[Dictionary] = []
	var timed: Callable = func(_event: Dictionary, _attacker: EntityView, _defender: EntityView, wait: float, _catching_up: bool) -> void:
		begun.append({"at": Time.get_ticks_msec() / 1000.0 + wait})
	var met: Callable = func(_event: Dictionary, _attacker: EntityView, _defender: EntityView, _catching_up: bool) -> void:
		begun.append({"met": Time.get_ticks_msec() / 1000.0})
	director.blow_timed.connect(timed)
	director.blow_contact.connect(met)
	for shooter: String in ["you", "a tall man"]:
		(room["feed"] as CombatFeed).receive("MMapper.Combat.Event", {"kind": "blow", "outcome": "hit", "actor": shooter,
			"target": "a burly orc", "verb": "shoot"})
	var until: float = Time.get_ticks_msec() / 1000.0 + 5.0
	while begun.size() < 4 and Time.get_ticks_msec() / 1000.0 < until:
		await process_frame
	var due: Array = begun.filter(func(row: Dictionary) -> bool: return row.has("at"))
	var meets: Array = begun.filter(func(row: Dictionary) -> bool: return row.has("met"))
	check(due.size() == 2 and meets.size() == 2, "two arrows at one target are each told their time and each land: %s" % [begun])
	for index: int in mini(due.size(), meets.size()):
		check(absf(float(due[index]["at"]) - float(meets[index]["met"])) < 0.15, "arrow %d meets at the time it was told: %s" % [index, begun])
	director.blow_timed.disconnect(timed)
	director.blow_contact.disconnect(met)
	var on_you: PackedStringArray = contact.call({"outcome": "hit", "actor": "a burly orc", "target": "you", "verb": "shoot"}, orc, room["actor"], false)
	check(on_you.has(land) and on_you.has("fight.hurt") and not on_you.has(plain), "one that hits you strikes and hurts: %s" % [on_you])
	for outcome: String in ["miss", "dodge", "parry"]:
		check(not contact.call({"outcome": outcome, "actor": "you", "target": "a burly orc", "verb": "shoot"}, room["actor"], orc, false).has(land),
			"an arrow with the outcome %s does not strike" % outcome)
	for verb: String in ["slash", "stab", ""]:
		var blade: PackedStringArray = contact.call({"outcome": "hit", "actor": "you", "target": "a burly orc", "verb": verb}, room["actor"], orc, false)
		check(not blade.is_empty() and not blade.has(land), "a blow that is no missile has its own hit: '%s' %s" % [verb, blade])
	contact.call({"outcome": "hit", "actor": "you", "target": "a burly orc", "verb": "shoot"}, room["actor"], orc, true)
	engine.fights.tick()
	var late: PackedStringArray = ids_of(sounding(engine))
	check(late.has(plain) and not late.has(land), "an arrow catching up is the short plain hit: %s" % [late])
	engine.queue_free()
	await end_fight(room)

func mail_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var orc: EntityView = room["occupants"].views[10]
	var engine: SoundEngine = bound(room)
	var worn: Dictionary = {}
	engine.fights.worn_in = func(slot: String) -> Array: return worn.get(slot, [])
	var hit: Callable = func(target: String, part: String, defender: EntityView, attacker: EntityView) -> PackedStringArray:
		engine.shots.stop_all()
		var event: Dictionary = {"outcome": "hit", "actor": "a tall man" if target == "you" else "you", "target": target, "verb": "shoot", "part": part}
		room["director"].blow_timed.emit(event, attacker, defender, 0.5, false)
		return ids_of(sounding(engine))
	worn["body"] = [{"name": "a fine chain mail hauberk"}]
	worn["legs"] = [{"name": "a fine pair of metal greaves"}]
	worn["arms"] = [{"name": "a fine pair of chain mail sleeves"}]
	var you: EntityView = room["actor"]
	check(hit.call("you", "body", you, orc).has("fight.arrow.mail"), "an arrow on your body in a mail hauberk sounds on mail")
	check(not hit.call("you", "body", you, orc).has("fight.arrow.land"), "and not as the plain landing")
	check(hit.call("you", "left arm", you, orc).has("fight.arrow.mail"), "the left arm is the arms slot: mail sleeves")
	check(hit.call("you", "right leg", you, orc).has("fight.arrow.land"), "greaves are no mail")
	check(hit.call("you", "head", you, orc).has("fight.arrow.land"), "a bare head is no mail")
	check(hit.call("you", "", you, orc).has("fight.arrow.land"), "a hit with no part said is not guessed to be mail")
	check(hit.call("a burly orc", "body", orc, you).has("fight.arrow.land"), "an arrow on somebody else is never mail: nobody's armour is known")
	worn.clear()
	check(hit.call("you", "body", you, orc).has("fight.arrow.land"), "equipment not listed yet: plain landing")
	engine.queue_free()
	await end_fight(room)

func ride_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var feed: CombatFeed = room["feed"]
	var engine: SoundEngine = bound(room)
	var steps := StepSounds.new(engine.shots, null)
	engine.add_child(steps)
	steps.set_process(false)
	steps.bind(room["director"])
	var told: Callable = func(detail: String, actor: String) -> Array[ShotVoices.Shot]:
		engine.shots.stop_all()
		feed.receive("MMapper.Combat.Event", {"kind": "ride", "detail": detail, "actor": actor, "target": "a pack horse"})
		return sounding(engine)
	var up: Array[ShotVoices.Shot] = told.call("mount", "you")
	check(ids_of(up) == PackedStringArray(["step.mount"]) and not up[0].place.placed, "you get on: the saddle, with no place")
	var down: Array[ShotVoices.Shot] = told.call("dismount", "you")
	check(ids_of(down) == PackedStringArray(["step.dismount"]), "you get off: the dismount")
	var other: Array[ShotVoices.Shot] = told.call("mount", "a tall man")
	check(ids_of(other) == PackedStringArray(["step.mount"]) and other[0].place.placed and other[0].gain_db == StepSounds.OTHERS_DB,
		"another gets on: quieter, at its figure")
	check(told.call("mount", "somebody out of the room").is_empty(), "a rider not in the room has no place and is silent")
	check(told.call("unseated", "you").is_empty() and told.call("unseated", "a tall man").is_empty(), "a fall from the mount has no sound of its own")
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "thrown", "target": "A pack horse"})
	check(told.call("dismount", "you").is_empty(), "the stop line right after ZBLAM is a throw, not a dismount")
	check(not told.call("dismount", "you").is_empty(), "the throw is used up by the one stop line: the next dismount sounds")
	check(told.call("mystery", "you").is_empty(), "an unknown detail is silent")
	engine.shots.stop_all()
	engine.settings.set_value(SoundSettings.STEPS_ON, false, false)
	check(told.call("mount", "you").is_empty(), "with footsteps off the saddle is silent too")
	engine.queue_free()
	await end_fight(room)

func moment_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc", "a tall man"])
	var man: EntityView = room["occupants"].views[11]
	var engine: SoundEngine = bound(room)
	var ports := Contexts.new()
	ports.ui.combat = room["director"]
	ports.session.occupants = room["occupants"]
	var steps := StepSounds.new(engine.shots, ports)
	engine.add_child(steps)
	steps.set_process(false)
	var actor: EntityView = room["actor"]
	for view: EntityView in [actor, man]:
		var library: AnimationLibrary = view.animator.get_animation_library("")
		for clip: String in ["swim_idle", "swim", "climb", "climb_down"]:
			if not library.has_animation(clip):
				library.add_animation(clip, Animation.new())
			view.clips[clip] = clip
	steps.tick()
	check(sounding(engine).is_empty(), "figures seen the first time sound nothing")
	actor.set_water("swim")
	steps.tick()
	check(ids_of(sounding(engine)) == PackedStringArray(["step.splash"]), "you into deep water splash: %s" % [ids_of(sounding(engine))])
	engine.shots.stop_all()
	man.set_water("swim")
	steps.tick()
	check(ids_of(sounding(engine)) == PackedStringArray(["step.splash"]), "another into deep water splashes at its figure: %s" % [ids_of(sounding(engine))])
	engine.shots.stop_all()
	steps.tick()
	check(sounding(engine).is_empty(), "staying in the water is no new splash: only its strokes")
	var late := EntityView.new()
	root.add_child(late)
	late.water = "swim"
	room["occupants"].views[99] = late
	steps.tick()
	for clip: String in ["swim_idle", "swim"]:
		late.clips[clip] = clip
	late.configure(Color.WHITE, "Late")
	steps.tick()
	steps.tick()
	check(sounding(engine).is_empty(), "somebody already swimming whose body comes a frame later is no splash")
	room["occupants"].views.erase(99)
	late.queue_free()
	steps.forget()
	steps.tick()
	check(sounding(engine).is_empty(), "after a forget nothing is known of the figures")
	for view: EntityView in [actor, man]:
		view.set_water("")
	steps.tick()
	actor.set_water("swim")
	steps.tick()
	check(ids_of(sounding(engine)) == PackedStringArray(["step.splash"]), "out of the water and in again splashes again")
	engine.shots.stop_all()
	RoomWaysBuilder.climb(man, 1.0, Vector3.FORWARD, 1.0, 1.0)
	steps.tick()
	check(man.shown in StepSounds.CLIMBING, "the climb plays on the figure: %s" % man.shown)
	check(ids_of(sounding(engine)).has("step.climb"), "a figure that begins a climb sounds the climb: %s" % [ids_of(sounding(engine))])
	engine.shots.stop_all()
	steps.tick()
	check(sounding(engine).is_empty(), "a climb under way sounds once")
	engine.queue_free()
	await end_fight(room)

func death_checks() -> void:
	var room: Dictionary = await fight_room(["a burly orc"])
	var feed: CombatFeed = room["feed"]
	var engine: SoundEngine = bound(room)
	engine.fights.set_process(false)
	var fall: String = "fight.death_you"
	var dies: Callable = func(who: String) -> void: feed.receive("MMapper.Combat.Event", {"actor": who, "kind": "death"})
	check(not heard_after(engine, dies.bind("you")).has(fall), "your own death anywhere else has no falling scream")
	engine.fights.trapped = func() -> bool: return true
	check(heard_after(engine, dies.bind("you")) == PackedStringArray([fall]), "your own death in a deathtrap has it, once")
	check(not sounding(engine)[0].place.placed, "at your own ear")
	check(not heard_after(engine, dies.bind("a burly orc")).has(fall), "another's death never")
	engine.queue_free()
	await end_fight(room)

func deathtrap_checks() -> void:
	var map: MapCatalogue = made_up_catalogue({"1": {}, "2": {}})
	BakedFixture.room_rows(map, {"1": {"deathtrap": true}, "2": {"deathtrap": false}})
	var loaded: Array[MapCatalogue] = [map]
	var room: Dictionary = await fight_room(["a burly orc"])
	var contexts := Contexts.new()
	contexts.map.bind_ports(func() -> MapCatalogue: return loaded[0], func() -> MapOverlay: return null, func() -> MapWindow: return null)
	contexts.ui.combat = room["director"]
	var engine := SoundEngine.new(SoundSettings.new(PATH, false), true)
	root.add_child(engine)
	engine.bind_contexts(contexts)
	for node: Node in [engine, engine.beds, engine.points, engine.music, engine.shots, engine.fights]:
		node.set_process(false)
	var body: BodyView = contexts.body_view
	var screams: Callable = func() -> bool:
		return heard_after(engine, func() -> void:
			(room["feed"] as CombatFeed).receive("MMapper.Combat.Event", {"actor": "you", "kind": "death"})).has("fight.death_you")
	check(not screams.call(), "a death before any room is known is silent")
	body.stand("1")
	body.confirm_body(true)
	check(screams.call(), "a death in the deathtrap MUME named is the fall")
	for how: String in ["tracked", "searching", "guess", ""]:
		body.place_synced(how)
		check(not screams.call(), "a deathtrap only thought to be yours ('%s') is silent" % how)
	body.stand("2")
	body.confirm_body(true)
	check(not screams.call(), "a death in a room that is no deathtrap is silent")
	body.stand("99")
	check(not screams.call(), "so is one in a room the map lacks")
	body.stand("1")
	body.view("2")
	check(screams.call(), "where the eyes are does not matter")
	loaded[0] = null
	check(not screams.call(), "with no map loaded it is silent")
	engine.queue_free()
	await end_fight(room)

func cap_checks() -> void:
	var engine: SoundEngine = made_engine()
	engine.shots.clock = 10.0
	var most: int = int(engine.shots.sounds.number("fight.parry", "max_instances", 0.0))
	var played: int = 0
	for index: int in most + 3:
		var shot := ShotVoices.Shot.new()
		shot.id = "fight.parry"
		shot.place = SoundPlace.point(Vector3(float(index), 0.0, 0.0))
		engine.shots.clock += 0.2
		if engine.shots.play(shot):
			played += 1
	check(most > 0 and played == most, "one sound plays at most its max_instances at once: %d of %d" % [played, most])
	var personal := ShotVoices.Shot.new()
	personal.id = "fight.parry"
	personal.rank = 5
	engine.shots.clock += 0.2
	check(engine.shots.play(personal) and engine.shots.sounding("fight.parry") == most and personal in sounding(engine),
		"a player parry replaces a weaker placed parry at the ID cap")
	engine.shots.stop_all()
	var low: Array[ShotVoices.Shot] = []
	for id: String in ["fight.hit.slash", "fight.hit.crush", "fight.hit.pierce", "fight.dodge"]:
		for index: int in 3:
			var shot := ShotVoices.Shot.new()
			shot.id = id
			shot.rank = 1
			shot.place = SoundPlace.point(Vector3.ZERO)
			engine.shots.clock += 0.2
			engine.shots.play(shot)
			low.append(shot)
	check(engine.shots.sounding() == ShotVoices.SPOTS, "the placed voices are full: %d" % engine.shots.sounding())
	var high := ShotVoices.Shot.new()
	high.id = "fight.parry"
	high.rank = 5
	high.place = SoundPlace.point(Vector3.ZERO)
	check(engine.shots.play(high) and engine.shots.sounding() == ShotVoices.SPOTS, "a more important sound takes a lesser one's voice")
	var equal := ShotVoices.Shot.new()
	equal.id = "fight.block"
	equal.rank = 1
	equal.place = SoundPlace.point(Vector3.ZERO)
	check(not engine.shots.play(equal), "one no more important than the rest is dropped")
	var far := ShotVoices.Shot.new()
	far.id = "fight.parry"
	far.place = SoundPlace.point(Vector3(500.0, 0.0, 0.0))
	check(engine.shots.heard("fight.parry", far.place) == 0.0, "past its reach a sound is silent")
	far.rank = 10
	engine.shots.clock += 1.0
	var before: Array[ShotVoices.Shot] = sounding(engine)
	var last: float = engine.shots.last[far.id]
	check(not engine.shots.play(far) and before == sounding(engine) and engine.shots.last[far.id] == last,
		"an inaudible request takes neither a voice nor a cooldown")
	engine.queue_free()
	await settle()

func admission_checks() -> void:
	var engine: SoundEngine = made_engine()
	var shots: ShotVoices = engine.shots
	var notes := NotifySounds.new(shots)
	engine.add_child(notes)
	var ui := UiSounds.new(shots)
	engine.add_child(ui)
	engine.settings.set_value(SoundSettings.TELL, SoundSettings.TELL_ALWAYS, false)
	await settle()
	var effects: Array[ShotVoices.Shot] = []
	for id: String in ["fight.hurt", "voice.man.scream", "spell.land.struck", "spell.fire"]:
		var shot := ShotVoices.Shot.new()
		shot.id = id
		shot.rank = int(shots.sounds.number(id, "priority", 1.0)) + 2
		effects.append(shot)
	engine.settings.set_value(SoundSettings.EFFECTS_ON, false, false)
	for effect: ShotVoices.Shot in effects:
		check(not shots.play(effect), "muted effects leave voices free")
	check(shots.last.is_empty() and shots.sounding() == 0, "mute consumes no cooldown")
	check(notes.message(LastTeller.DIRECT, {}) and shots.sounding() == 1, "a tell remains audible with Effects off")
	engine.settings.set_value(SoundSettings.NOTIFY_ON, false, false)
	check(shots.sounding() == 0 and not notes.message(LastTeller.GROUP, {}) and not ui.notice("ui.alert"), "Notify mute releases and blocks alerts")
	engine.settings.set_value(SoundSettings.NOTIFY_ON, true, false)
	engine.settings.set_value(SoundSettings.EFFECTS_ON, true, false)
	shots.clock += 2.0
	for effect: ShotVoices.Shot in effects:
		check(shots.play(effect), "an audible effect occupies a voice")
	check(shots.sounding() == ShotVoices.FLATS and not ui.play(UiSounds.CLICK), "a click yields to a full pool")
	check(notes.message(LastTeller.DIRECT, {}) and ui.notice("ui.alert"), "a tell and critical alert displace higher-ranked effects")
	check(shots.sounding() == ShotVoices.FLATS, "alerts respect the voice budget")
	engine.settings.set_value(SoundSettings.EFFECTS, 0.0, false)
	check(shots.sounding() == 2 and shots.sounding("note.tell") == 1 and shots.sounding("ui.alert") == 1,
		"zero effects volume releases only effects")
	for voice: ShotVoices.Voice in shots.flats:
		if voice.shot != null:
			check(voice.flat.bus == SoundMix.NOTIFY, "notifications use Notify")
	engine.settings.set_value(SoundSettings.MUTE, true, false)
	check(shots.sounding() == 0 and not notes.message(LastTeller.GROUP, {}), "master mute also frees notifications")
	engine.queue_free()
	await settle()

func timing_checks() -> void:
	var engine: SoundEngine = made_engine()
	var shots: ShotVoices = engine.shots
	var first := ShotVoices.Shot.new()
	first.id = "cast.orc"
	var next := ShotVoices.Shot.new()
	next.id = first.id
	next.span = 0.2
	var gap: float = shots.sounds.number(first.id, "cooldown_s", 0.0)
	check(shots.play(first) and shots.play(next), "the second murmur is queued")
	shots.end(next)
	check(shots.sounding() == 1 and next not in sounding(engine), "ending a pending gather immediately frees its voice")
	check(shots.play(next), "a cancelled reservation leaves no extra cooldown")
	var personal := ShotVoices.Shot.new()
	personal.id = first.id
	personal.span = next.span
	personal.rank = 5
	check(shots.play(personal) and next not in sounding(engine) and first in sounding(engine),
		"a player cast inherits the queued slot and respects the playing murmur")
	next = personal
	shots.tick(gap + 0.02)
	var queued: ShotVoices.Voice = null
	for voice: ShotVoices.Voice in shots.flats:
		if voice.shot == next:
			queued = voice
	check(queued != null and queued.started and is_equal_approx(queued.ends_at - shots.clock, next.span - 0.02),
		"the tick crossing the start consumes the elapsed portion of the span once")
	shots.tick(next.span - 0.01)
	check(next not in sounding(engine), "a late tick ends the finite sound by its deadline")
	shots.stop_all()
	check(shots.play(first) and shots.play(next), "reset frees voices and cooldowns")
	shots.tick(gap + next.span + 0.01)
	check(next not in sounding(engine) and is_equal_approx(shots.last[first.id], shots.clock - gap - next.span - 0.01),
		"a tick beyond both deadlines skips the delayed sound")
	shots.stop_all()
	check(shots.play(first) and shots.play(next), "another pair can queue")
	shots.end(next)
	shots.tick(gap + 0.01)
	check(next not in sounding(engine), "no cancelled murmur starts on a later tick")
	shots.stop_all()
	check(shots.last.is_empty() and shots.sounding() == 0, "session reset forgets all reservations")
	engine.queue_free()
	await settle()

func distance_checks() -> void:
	var engine := made_engine()
	var sounds := SoundCatalogue.new({
		"pt.test": {"files": ["points/drips.ogg"], "loop": true, "emitter": "nearest",
			"unit_size": 3.0, "max_distance": 14.0, "gain_db": -4.0},
		"hit": {"files": ["points/bell_1.ogg"], "unit_size": 3.0, "max_distance": 14.0, "gain_db": -4.0},
	})
	var points := PointSounds.new(engine, Contexts.new(), sounds, {})
	engine.add_child(points)
	points.set_process(false)
	engine.shots.sounds = sounds
	var shot := ShotVoices.Shot.new()
	shot.id = "hit"
	shot.place = SoundPlace.point(Vector3.RIGHT)
	var source := PointSounds.Source.new("pt.test", shot.place.at)
	points.hold(points.chosen([source], Vector3.ZERO))
	check(engine.shots.play(shot), "a nearby shot starts")
	var spot := engine.shots.spots[0].spot
	var loop := points.loops[0].player
	for away: float in [1.0, 10.0, 4.0]:
		var ear := shot.place.at - Vector3.RIGHT * away
		engine.listener.global_position = ear
		points.glide(PointSounds.FADE, ear)
		engine.shots.tick(0.01)
		var close := SoundMix.heard(3.0, 14.0, away)
		check(is_equal_approx(spot.volume_db, loop.volume_db) and is_equal_approx(spot.volume_linear, close * sounds.gain_of("hit")),
			"moving listeners hear the point and shot at the same level")
		check(is_equal_approx(spot.attenuation_filter_db, loop.attenuation_filter_db)
			and is_equal_approx(spot.attenuation_filter_db, SoundMix.shelf_db(SoundMix.dull_db(close), spot.volume_linear)),
			"both players apply the same distance filter")
	engine.listener.global_position = Vector3.RIGHT * 18.0
	engine.shots.tick(0.01)
	check(engine.shots.sounding() == 0 and not engine.shots.play(shot), "leaving range frees the voice and a distant start takes none")
	engine.free()
