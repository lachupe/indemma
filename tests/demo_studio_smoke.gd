# tier: fast
extends "res://tests/test_support.gd"

# The demo studio (TODO 7.14), step 1: the game's explorer on the studio's made-up map, as tools/demo_studio.gd
# starts it. Every stage is built by the game's own room code with its door or its open ways; the Studio menu
# goes from one to another; data/world_overlay.json and data/mobs/mobs.json are neither written nor pointed at. Synthetic: no map.
#
#   ./run.sh --headless --script tests/demo_studio_smoke.gd

const DemoStudioScript = preload("res://src/runtime/demo/demo_studio.gd")

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failures += 1
		push_error(message)

var failures: int = 0

func run() -> void:
	var game_overlay: String = FileAccess.get_md5(OverlaySchema.GAME_OVERLAY)
	var game_mobs: String = FileAccess.get_md5(MobDatabase.DEFAULT_PATH)
	stage_checks()
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	var studio: DemoStudio = DemoStudioScript.new()
	studio.app = app
	app.add_feature(studio)
	await process_frame
	app.startup_watch.finish_load(BakedFixture.loaded(DemoStudioScript.load_result()))
	check(app.catalogue != null and app.catalogue.room_table.size() == DemoStage.KINDS.size() * 5,
		"the studio's map is loaded: %d rooms" % (app.catalogue.room_table.size() if app.catalogue != null else -1))
	check(not app.discovery.discovery_enabled(), "discovery is off: every stage is drawn")
	check(app.mob_db.path == DemoStudioScript.MOBS, "the mob panel saves to the studio's own file: " + app.mob_db.path)
	check(app.hud.menu.popup_of(DemoStudioScript.MENU) != null and app.hud.menu.registry.developer, "the game menu has the studio's submenu, and the developer options are on")
	for id: String in DemoStage.kind_ids():
		check(studio.go_to(id), "the studio goes to the %s stage" % id)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		var room: String = DemoStage.room_of(id)
		check(app.body_view.current == room and studio.stage == id, "the player stands on the %s stage: %s" % [id, app.body_view.current])
		check(app.window.views.has(room), "the %s stage is drawn" % id)
		for side: String in DemoStage.SIDES:
			check(app.window.views.has(DemoStage.neighbour(room, side)), "and its %s neighbour" % side)
		var kind: Dictionary = DemoStage.kind_of(id)
		if not app.window.views.has(room): continue
		var view: MapRoomView = app.window.views[room]
		var roofed: bool = str(kind["terrain"]) in ["INDOORS", "TUNNEL", "CAVERN"]
		check(view.indoor == roofed or str(kind["terrain"]) == "CITY", "the %s stage is indoor as its terrain says: %s" % [id, view.indoor])
		check(not app.overlay.region_of(app.catalogue, room).is_empty(), "the %s stage takes a region's look" % id)
	studio.go_to("indoor")
	await mob_checks(app, studio)
	preview_checks(app)
	check(FileAccess.get_md5(OverlaySchema.GAME_OVERLAY) == game_overlay, "data/world_overlay.json is untouched")
	check(FileAccess.get_md5(MobDatabase.DEFAULT_PATH) == game_mobs, "data/mobs/mobs.json is untouched")
	app.queue_free()
	await process_frame
	print("demo_studio_smoke: %s" % ("FAILED %d" % failures if failures > 0 else "ok"))
	end_test(1 if failures > 0 else 0)

func preview_checks(app: Node3D) -> void:
	var registry: MenuRegistry = app.hud.menu.registry
	app.world_clock.set_preview(12.5, 0.0)
	app.weather.set_preview("clear", "none", "none")
	app.ground_cover.set_preview(Vector4.ZERO)
	registry.set_developer(false)
	check(app.world_clock.previewing() and app.weather.previewing() and app.ground_cover.previewing(),
		"the studio's own hour, sky and ground stay when the developer options go off")
	registry.set_developer(true)

func frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func model_of(app: Node3D, id: int) -> String:
	return str(RoomOccupantsBodies.appearance_for(app.occupants, app.room_chars.occupants[id]).get("model", "")).get_file()

## Step 2 and the actions: figures put in the room through Room.Chars, the proposed smob looks, and every action
## button's frames through the game's link, each with what the game's code makes of it.
func mob_checks(app: Node3D, studio: DemoStudio) -> void:
	studio.go_to("field")
	await frames(10)
	check(studio.panel != null and studio.panel.get_parent() != null, "the studio's panel is on the HUD")
	check(app.body_view.body_confirmed, "the player has a body, not the spirit")
	for group: int in DemoPanel.GROUPS.size():
		check(not studio.candidates(group, "").is_empty(), "the panel lists %s" % DemoPanel.GROUPS[group])
	check(studio.candidates(0, "").size() >= 34, "every smob with a proposed look is listed: %d" % studio.candidates(0, "").size())
	var gateguards: Array[Array] = studio.candidates(3, "dwarven gateguard")
	check(gateguards.size() == 1 and str(gateguards[0][1]) == "a dwarven gateguard",
		"the mob database group lists what the importers wrote, not only what was met: %s" % str(gateguards))
	# Every body the game uses, from its own tables (TODO A.18, 2026-10-09), and the specials beside them.
	var bodies: Array[Array] = studio.candidates(4, "")
	var paths: Array = bodies.map(func(entry: Array) -> String: return str((entry[3] as Dictionary).get("model", "")))
	check(bodies.size() >= 100, "every body the game uses is listed: %d" % bodies.size())
	var tom_model: String = str(studio.notable_feature().look_of("tom-bombadil").get("model", ""))
	check(not tom_model.is_empty() and tom_model in paths, "a named mob's body is listed (Tom Bombadil): " + tom_model)
	check(paths.any(func(path: String) -> bool: return "/players/" in path), "a player body is listed")
	check(paths.all(func(path: String) -> bool: return ResourceLoader.exists(path)), "every body listed is installed")
	check(studio.candidates(5, "closed fists").size() == 1, "the fist trial is among the specials")
	var tom_rows: Array[Array] = studio.candidates(4, "named tom-bombadil")
	check(tom_rows.size() == 1, "Tom's body has one row, found by his use: %d" % tom_rows.size())
	if tom_rows.is_empty():
		return
	var tom: int = studio.spawn(tom_rows[0], false, "west")
	var fists: int = studio.spawn(studio.candidates(5, "closed fists")[0], false, "east")
	await frames(5)
	check(model_of(app, tom) == tom_model.get_file(), "a body is stood up with its own model: " + model_of(app, tom))
	check(model_of(app, fists) == "Man_Warrior_Male_Fists_Meshy.glb", "and a special too: " + model_of(app, fists))
	studio.clear_room()
	await frames(5)
	var broghha: int = studio.spawn(["Broghha", "Broghha", ""], false, "west")
	var orc: int = studio.spawn(["orc", "a studio orc", "orc"], true, "east")
	trace(app, 1, "var orc: int = studio.spawn(['orc', 'a studio orc', 'orc'], true, 'eas", broghha, orc)
	await frames(20)
	trace(app, 2, "await frames(20)", broghha, orc)
	check(app.occupants.views.has(broghha) and app.occupants.views.has(orc), "both figures are drawn")
	var proposed_body: String = str(studio.proposals.look_of("broghha").get("model", "")).get_file()
	var todays_body: String = str(studio.notable_feature().look_of("broghha").get("model", "")).get_file()
	check(not proposed_body.is_empty() and model_of(app, broghha) == proposed_body, "Broghha wears the proposed body: " + model_of(app, broghha))
	studio.set_proposed(false)
	trace(app, 3, "studio.set_proposed(false)", broghha, orc)
	# The proposals were adopted into notables.json (2026-09-30), so today's look is the same body.
	check(todays_body == proposed_body and model_of(app, broghha) == todays_body, "and today's is the same since the proposals were adopted: " + model_of(app, broghha))
	studio.set_proposed(true)
	trace(app, 4, "studio.set_proposed(true)", broghha, orc)
	check(str(RoomOccupantsBodies.appearance_for(app.occupants, app.room_chars.occupants[orc]).get("archetype", "")) == "orc", "the orc is drawn as an orc")
	check(proposed_body in studio.describe(broghha) and "proposed" in studio.describe(broghha), "the readout says what and why:\n" + studio.describe(broghha))
	var view: EntityView = app.occupants.views[broghha]
	var other: EntityView = app.occupants.views[orc]
	studio.act_on("sleeping", broghha)
	trace(app, 5, "studio.act_on('sleeping', broghha)", broghha, orc)
	check(view.target() == "sleep", "sleeping: " + view.target())
	studio.act_on("standing", broghha)
	trace(app, 6, "studio.act_on('standing', broghha)", broghha, orc)
	check(view.target() == "idle", "standing: " + view.target())
	studio.act_on("engage", broghha, orc)
	trace(app, 7, "studio.act_on('engage', broghha, orc)", broghha, orc)
	check(view.engaged and other.engaged, "the two engage each other")
	# A weapon through Room.Chars' weapon field: the figure holds it, and the blow is worded as the weapon strikes.
	var names: Array[String] = DemoActions.weapon_names()
	check(names.size() > 5, "the weapon row lists MUME's weapon names: %d" % names.size())
	var club: String = ""
	for candidate: String in names:
		if DemoActions.WeaponKindsScript.class_of_kind(DemoActions.WeaponKindsScript.kind_of(candidate)) == "crush":
			club = candidate
			break
	check(not club.is_empty(), "one of them crushes")
	studio.send(DemoActions.wield(broghha, club))
	trace(app, 8, "studio.send(DemoActions.wield(broghha, club))", broghha, orc)
	await frames(2)
	trace(app, 9, "await frames(2)", broghha, orc)
	check(not view.weapons.weapon_kind.is_empty() and view.weapons.weapon_class() == "crush", "Broghha holds %s: %s, %s" % [club, view.weapons.weapon_kind, view.weapons.weapon_class()])
	check(DemoActions.verb_of(view.weapons.weapon_class()) == "pound", "and his blows pound")
	check("Holds: " + club in studio.describe(broghha), "the readout says what he holds")
	studio.act_on("hit", broghha, orc)
	trace(app, 10, "studio.act_on('hit', broghha, orc)", broghha, orc)
	studio.act_on("parry", orc, broghha)
	trace(app, 11, "studio.act_on('parry', orc, broghha)", broghha, orc)
	# The Fight grid says who does what in the figures' names, both ways, and the transcript who strikes whom.
	var verbs: Array[String] = []
	for row: Array in DemoActions.FIGHT_ROWS:
		verbs.append(str(row[0]))
	check(verbs == ["hits", "misses", "is parried", "is dodged", "bashes", "bash fails", "kills"], "the Fight grid's rows: %s" % [verbs])
	var labels: Array[String] = []
	for button: Array in DemoActions.BUTTONS:
		labels.append(str(button[2]))
	for wanted: String in ["engage", "stop", "get_up", "die", "bring_back"]:
		check(wanted in labels, "the panel has \"%s\" for the one acting" % wanted)
	check(not "parry_other" in labels and not "dodge_other" in labels, "the old one-way buttons are gone")
	studio.panel.refresh_figures([[broghha, "Broghha"], [orc, "a studio orc"]])
	trace(app, 12, "studio.panel.refresh_figures([[broghha, 'Broghha'], [orc, 'a studio or", broghha, orc)
	studio.panel.figures.select(0)
	trace(app, 13, "studio.panel.figures.select(0)", broghha, orc)
	studio.panel.other.select(1)
	trace(app, 14, "studio.panel.other.select(1)", broghha, orc)
	studio.panel.refresh_readout()
	trace(app, 15, "studio.panel.refresh_readout()", broghha, orc)
	check(studio.panel.forward_head.text == "Broghha → studio orc" and studio.panel.back_head.text == "studio orc → Broghha"
		and studio.panel.acting.text == "Acting: Broghha",
		"the columns are headed by the figures: %s | %s, %s" % [studio.panel.forward_head.text, studio.panel.back_head.text, studio.panel.acting.text])
	check(DemoActions.blow_line("hit", "Broghha", "a studio orc") == "Broghha → a studio orc: hit", "a blow's line")
	check(DemoActions.blow_line("parry_by", "Broghha", "a studio orc") == "a studio orc → Broghha: parried",
		"the right column's blow parried: the other strikes")
	for pair: Array in [["bash", "bashed"], ["bash_fail", "bash failed"], ["kill", "killed"], ["miss", "missed"], ["dodge", "dodged"]]:
		check(DemoActions.blow_line(str(pair[0]), "A", "B") == "A → B: " + str(pair[1])
			and DemoActions.blow_line(str(pair[0]) + DemoActions.BY, "A", "B") == "B → A: " + str(pair[1]),
			"%s is told both ways" % pair[0])
	var parried: Array[Array] = DemoActions.frames("parry_by", broghha, "Broghha", orc, "a studio orc")
	check(str(parried[0][1]["actor"]) == "a studio orc" and str(parried[0][1]["target"]) == "Broghha"
		and str(parried[0][1]["outcome"]) == "parry", "and its frame has the other as the actor: %s" % str(parried[0][1]))
	var failed: Array[Array] = DemoActions.frames("bash_fail", broghha, "Broghha", orc, "a studio orc")
	check(str(failed[0][1]["kind"]) == "bash" and str(failed[0][1]["phase"]) == "dodged" and str(failed[0][1]["actor"]) == "Broghha"
		and str(failed[0][1]["target"]) == "a studio orc", "a failed bash is MMapper's dodged bash: %s" % str(failed[0][1]))
	studio.act_on("dodge_by", broghha, orc)
	trace(app, 16, "studio.act_on('dodge_by', broghha, orc)", broghha, orc)
	# The right column: the orc bashes Broghha, who is floored, and the orc is not; he gets up again.
	studio.act_on("bash_by", broghha, orc)
	trace(app, 17, "studio.act_on('bash_by', broghha, orc)", broghha, orc)
	await frames(2)
	trace(app, 18, "await frames(2)", broghha, orc)
	check(view.target() == "bashed" and other.target() != "bashed", "the orc bashes Broghha: %s, %s" % [view.target(), other.target()])
	studio.act_on("get_up", broghha)
	trace(app, 19, "studio.act_on('get_up', broghha)", broghha, orc)
	await frames(2)
	trace(app, 20, "await frames(2)", broghha, orc)
	check(view.target() != "bashed", "Broghha gets up: " + view.target())
	# The left column the other way: Broghha bashes the orc.
	studio.act_on("bash", broghha, orc)
	trace(app, 21, "studio.act_on('bash', broghha, orc)", broghha, orc)
	await frames(2)
	trace(app, 22, "await frames(2)", broghha, orc)
	check(other.target() == "bashed" and view.target() != "bashed", "Broghha bashes the orc: %s, %s" % [view.target(), other.target()])
	studio.act_on("get_up", orc)
	trace(app, 23, "studio.act_on('get_up', orc)", broghha, orc)
	if true:
		for layer: Node in app.hud.find_children("*", "CanvasLayer", true, false):
			(layer as CanvasLayer).visible = false
		await create_timer(15.0).timeout
		app.rig.follow_enabled = false
		app.rig.pitch = 0.12
		app.rig.yaw = atan2(other.global_position.x - view.global_position.x, other.global_position.z - view.global_position.z) + PI * 0.5
		app.rig.focus = other.global_position + Vector3.UP
		app.rig.snap_zoom(app.rig.closest())
		app.rig.update_camera()
		await frames(20)
		await snap("MAPEDIT.1791-side-0-before")
		body_state(view, "Broghha")
		body_state(other, "orc")
		body_state(app.player, "player") if app.get("player") is EntityView else print("PROBE no player view")
		return
		studio.act_on("bash_fail_by", broghha, orc)
		for moment: int in 8:
			await create_timer(0.2).timeout
			await snap("MAPEDIT.1791-side-%d-after" % (moment + 1))
		return
	studio.act_on("bash_fail_by", broghha, orc)
	await create_timer(0.25).timeout
	await snap("MAPEDIT.1791-1")
	await create_timer(0.55).timeout
	check(other.actions.acting == "stagger" and other.target() != "bashed" and view.target() != "bashed",
		"the orc's bash fails, the orc staggers and stays on its feet: %s, %s" % [other.actions.acting, other.target()])
	await snap("MAPEDIT.1791-2")
	await create_timer(0.4).timeout
	await snap("MAPEDIT.1791-3")
	await create_timer(0.8).timeout
	await snap("MAPEDIT.1791-4")
	studio.act_on("get_up", orc)
	await frames(2)
	# The same entry spawned again gets a name of its own, so that MUME's lines never name two figures alike.
	var again: int = studio.spawn(["orc", "a studio orc", "orc"], false, "east")
	var third: int = studio.spawn(["orc", "a studio orc", "orc"], false, "east")
	check(studio.name_of(again) == "a second studio orc" and studio.name_of(third) == "a third studio orc",
		"copies are named apart: %s, %s" % [studio.name_of(again), studio.name_of(third)])
	check(DemoStudio.distinct_name("Broghha", ["broghha"]) == "Broghha 2", "a proper name is numbered")
	await frames(2)
	check(str(RoomOccupantsBodies.appearance_for(app.occupants, app.room_chars.occupants[again]).get("archetype", "")) == "orc",
		"and drawn as the first is")
	studio.act_on("walk_out", again)
	# A kill from the right column: Broghha kills the third orc, which is taken out of the room and dies, and its
	# corpse is among the room's contents for the game's ContainerView; Bring back stands it up again.
	studio.send(DemoActions.wield(third, club))
	await frames(2)
	studio.act_on("kill_by", third, broghha)
	await frames(10)
	var corpse: String = DemoActions.corpse_line("a third studio orc")
	var room_contents: Node = app.thing_card.containers.contents
	check(not app.room_chars.occupants.has(third) and not app.occupants.views.has(third), "the third orc is out of the room")
	check(view.target() != "die", "and Broghha lives: " + view.target())
	check(room_contents.objects.size() == 1 and str(room_contents.objects[0]["line"]) == corpse
		and bool(room_contents.objects[0]["container"]), "its corpse reaches RoomContents: %s" % [room_contents.objects])
	check(app.thing_card.containers.belongs(), "for the stage the player stands on")
	check(app.thing_card.containers.shown.size() == 1, "and the game's ContainerView draws it: %d" % app.thing_card.containers.shown.size())
	studio.bring_back()
	await frames(10)
	var back: int = -1
	for id: int in app.room_chars.occupants:
		if studio.name_of(id) == "a third studio orc":
			back = id
	check(back >= 0 and back != third, "Bring back puts the third orc back, as a new figure of the same name")
	if back >= 0:
		check(str(app.room_chars.occupants[back].get("position", "")) == "standing" and app.occupants.views.has(back)
			and app.occupants.views[back].target() == "idle", "standing")
		check(RoomChars.weapon(app.room_chars.occupants[back]) == club, "with its weapon: %s" % app.room_chars.occupants[back].get("weapon"))
		check(not app.occupants.views[back].weapons.weapon_kind.is_empty(), "in its hand")
		studio.act_on("walk_out", back)
	check(room_contents.objects.is_empty() and studio.corpses.is_empty(), "and its corpse is gone from the room: %s" % [room_contents.objects])
	studio.act_on("cast_started", orc)
	check(app.combat.ring_of(other) != null, "a cast raises the ring over the caster")
	studio.act_on("cast_broken", orc)
	studio.act_on("stop", broghha)
	studio.act_on("stop", orc)
	studio.act_on("mount", broghha, orc)
	await frames(2)
	check(view.saddle.mount == other, "Broghha rides the orc")
	studio.act_on("dismount", broghha)
	await frames(2)
	check(view.saddle.mount == null, "and gets down")
	studio.panel.refresh_figures([[broghha, "Broghha"], [orc, "a studio orc"]])
	studio.panel.figures.select(0)
	studio.perform_social("bow", false)
	studio.perform_social("wave", false)
	await frames(5)
	check(not app.find_children("*", "SocialBillboard", true, false).is_empty(), "a social raises its stamp")
	studio.play_clip("flinch")
	studio.act_on("die", orc)
	check(other.target() == "die", "the orc dies: " + other.target())
	check(not app.room_chars.occupants.has(orc) and studio.corpses.size() == 1, "taken out of the room, leaving a corpse")
	studio.act_on("flee_out", broghha)
	await frames(2)
	check(view.hurry, "Broghha flees at a run")
	await create_timer(1.5).timeout
	check(not app.occupants.views.has(broghha), "and is gone through the door")
	studio.clear_room()
	await frames(2)
	check(app.occupants.views.is_empty(), "the room is cleared")
	check(studio.corpses.is_empty() and app.thing_card.containers.contents.objects.is_empty(), "and its corpses with it")
	# The super mobs with bodies of their own (Tripo, 2026-10-06/07) are in the first list and wear them there; what
	# each has of its own (its look's clips) heads the clips list for the figure chosen, and plays.
	check(not studio.candidates(0, "balrog").is_empty(), "the Balrog is among the super mobs")
	var own_bodies: Dictionary = {}
	for key: String in studio.proposals.notables:
		var proposal: Dictionary = studio.proposals.notables[key]
		var title_of: String = str(proposal.get("title", ""))
		var models: Array = proposal.get("models", [])
		var bound: String = studio.proposals.made_for.model_of_notable(key)
		var body: String = bound if not bound.is_empty() else str(models[0]) if not models.is_empty() else ""
		if title_of in ["Balrog", "Kraken", "Mithnaur", "Mormaeg", "The scaly beast"] and not body.is_empty():
			own_bodies[title_of] = body.get_file()
	check(own_bodies.size() == 5, "the five super mobs have proposed bodies: %s" % str(own_bodies.keys()))
	studio.set_proposed(true)
	for title: String in own_bodies:
		var found: Array[Array] = studio.candidates(0, title.to_lower())
		check(not found.is_empty(), "%s is listed" % title)
		if found.is_empty():
			continue
		var smob: int = studio.spawn(found[0], false, "west")
		await frames(12)
		check(model_of(app, smob) == own_bodies[title], "%s wears its own body: %s" % [title, model_of(app, smob)])
		studio.clear_room()
		await frames(2)
	var dragon: int = studio.spawn(studio.candidates(0, "mithnaur")[0], false, "west")
	await frames(12)
	studio.panel.refresh_figures([[dragon, "Mithnaur"]])
	var own: Array[Array] = studio.own_clips(dragon)
	var own_labels: Array = own.map(func(entry: Array) -> String: return str(entry[0]))
	check(own_labels.any(func(label: String) -> bool: return label.begins_with("WingBuffet")) and own_labels.any(func(label: String) -> bool: return label.begins_with("Sleep")),
		"Mithnaur's own clips are offered: %s" % str(own_labels))
	check(studio.panel.clips.get_item_text(0) == str(own[0][0]) if not own.is_empty() else false, "at the head of the clips list")
	var dragon_view: EntityView = app.occupants.views.get(dragon)
	for entry: Array in own:
		if str(entry[0]).begins_with("WingBuffet") or str(entry[0]).begins_with("Sleep"):
			studio.play_own(str(entry[1]))
			await frames(3)
			check(dragon_view.animator.current_animation.get_file().split("|")[-1] == str(entry[0]).get_slice(" (", 0),
				"%s plays: %s" % [entry[0], dragon_view.animator.current_animation])
			await create_timer(0.5).timeout
	# The same clips have a button each in the row under the Fight grid; a press plays the clip; an orc has none.
	var row: HFlowContainer = studio.panel.own_row
	var fight: Node = studio.panel.forward_head.get_parent()
	check(fight is GridContainer and row.get_parent() == fight.get_parent() and row.get_index() == fight.get_index() + 1,
		"the row of own clips is right under the Fight grid (%d, the grid %d)" % [row.get_index(), fight.get_index()])
	var row_labels: Array = row.get_children().map(func(each: Node) -> String: return (each as Button).text)
	check(row.visible and row_labels == own_labels, "a button for each of Mithnaur's own clips, labelled as the list: %s" % str(row_labels))
	for label: String in ["WingBuffet", "Sleep"]:
		# The blow the list's Play started above has ended by then: a second one would wait its turn behind it.
		await create_timer(3.0).timeout
		for each: Node in row.get_children():
			var button := each as Button
			if not button.text.begins_with(label):
				continue
			button.pressed.emit()
			await frames(3)
			check(dragon_view.animator.current_animation.get_file().split("|")[-1] == button.text.get_slice(" (", 0),
				"the button %s plays its clip: %s" % [button.text, dragon_view.animator.current_animation])
			await create_timer(0.3).timeout
	var first_button: Node = row.get_child(0) if row.get_child_count() > 0 else null
	studio.panel.refresh_readout()
	check(row.get_child_count() > 0 and row.get_child(0) == first_button, "the row is left alone while the figure and its clips stay")
	var plain: Array[Array] = studio.candidates(2, "orc")
	check(not plain.is_empty(), "an orc is among the creatures")
	if not plain.is_empty():
		var plain_orc: int = studio.spawn(plain[0], false, "west")
		await frames(12)
		studio.panel.refresh_figures([[dragon, "Mithnaur"], [plain_orc, "an orc"]])
		studio.panel.figures.select(1)
		studio.panel.refresh_readout()
		await frames(2)
		check(studio.own_clips(plain_orc).is_empty() and row.get_child_count() == 0 and not row.visible,
			"choosing an orc empties and hides the row: %d buttons, %s" % [row.get_child_count(), str(studio.own_clips(plain_orc))])
		studio.panel.figures.select(0)
		studio.panel.refresh_readout()
		await frames(2)
		check(row.visible and row.get_child_count() == own.size(), "and choosing Mithnaur again fills it: %d" % row.get_child_count())
	studio.clear_room()
	await frames(2)
	studio.panel.refresh_figures([])
	check(row.get_child_count() == 0 and not row.visible, "with nobody chosen the row is empty and hidden")
	check(studio.panel.clips.get_item_text(0) == str(EntityView.ACTION_CLIPS[0][0]), "and the list is the shared one again with nobody chosen")
	# The dead orc's figure lies its moment out before the explorer goes, or its timer outlives the room.
	await create_timer(RoomOccupants.DEAD_LINGER_SECONDS).timeout

func stage_checks() -> void:
	var map: MapCatalogue = DemoStage.catalogue()
	for kind: Dictionary in DemoStage.KINDS:
		var id: String = DemoStage.room_of(str(kind["id"]))
		check(DemoStage.kind_at(id) == str(kind["id"]) and DemoStage.kind_at(DemoStage.neighbour(id, "west")) == str(kind["id"]),
			"the %s stage and its neighbours belong to it" % kind["id"])
		check(map.room_table.has(id), "the %s stage is on the map" % id)
		for side: String in DemoStage.SIDES:
			var exit: Dictionary = map.room_table.exit_of(id, side)
			check(map.room_table.outgoing(id, side) == [DemoStage.neighbour(id, side)], "the %s stage leads %s" % [id, side])
			check(map.room_table.outgoing(DemoStage.neighbour(id, side), DemoStage.OPPOSITE[side]) == [id], "and back from its %s neighbour" % side)
			check(("DOOR" in exit.get("flags", [])) == (side == str(kind["door"])), "the %s stage's %s side has a door only where it should" % [id, side])

func body_state(figure: EntityView, named: String) -> void:
	print("PROBE %s fade=%s by_materials=%s veiled=%s visible=%s model=%s camera_mask=%s method=%s" % [named, figure.fade, figure.fader.by_materials, figure.veiled,
		figure.is_visible_in_tree(), figure.model, root.get_camera_3d().cull_mask if root.get_camera_3d() != null else -1, RenderPath.method()])
	for node: Node in figure.find_children("*", "GeometryInstance3D", true, false):
		var drawn := node as GeometryInstance3D
		var mesh := node as MeshInstance3D
		print("PROBE   %s %s transparency=%s layers=%s visible=%s shadow=%s range=%s..%s override=%s overlay=%s surface=%s" % [named, figure.get_path_to(node), drawn.transparency, drawn.layers,
			drawn.is_visible_in_tree(), drawn.cast_shadow, drawn.visibility_range_begin, drawn.visibility_range_end, drawn.material_override, drawn.material_overlay,
			mesh.get_active_material(0) if mesh != null and mesh.mesh != null else null])

func trace(app: Node, step: int, said: String, first: int, second: int) -> void:
	for id: int in [first, second]:
		var figure: EntityView = app.occupants.views.get(id)
		if figure == null:
			print("TRACE %d %s id=%d no view" % [step, said, id])
			continue
		var tween: Tween = figure.fader._fading
		print("TRACE %02d %s id=%d ms=%d fade=%.2f body=%s entering=%s tween=%s running=%s inside=%s" % [step, said, id, Time.get_ticks_msec(), figure.fade, figure.has_body(),
			app.occupants._entering.has(id), tween != null and tween.is_valid(), tween != null and tween.is_valid() and tween.is_running(), figure.is_inside_tree()])
