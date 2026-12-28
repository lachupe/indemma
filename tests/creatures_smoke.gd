# tier: fast
extends "res://tests/test_support.gd"

# Checks what gets drawn for a creature MUME named, and what gets drawn for what MUME says
# is lying on the floor.

func _initialize() -> void:
	call_deferred("run")

var failed: bool = false

## A failed check is reported and the test runs on to its end, which gives the verdict: ending it here left the
## awaited checks running on in the shared runner after its verdict, on nodes the runner had freed.
func run() -> void:
	catalogue_checks()
	index_checks()
	object_checks()
	await pile_checks()
	await crowd_checks()
	print("creatures smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func unseen_name_checks(catalogue: CreatureCatalogue) -> void:
	for name: String in ["Something", "something", "SOMETHING", " Something ", "Someone", "someone"]:
		check(str(catalogue.resolve(name)["archetype"]).begins_with("unseen"), "%s is the figure of an unseen creature" % name)
		check(str(catalogue.resolve(name)["archetype"]).ends_with("beast") == name.strip_edges().to_lower().ends_with("thing"), "%s: a person is a figure, a thing a beast" % name)
		check(str(catalogue.resolve_player(name)["archetype"]).begins_with("unseen"), "an unseen player called %s is drawn alike" % name)
	for name: String in ["a stray dog looking for something", "something of interest", "someone else", "a something",
			"Something is here.", "Somethingwort", "something-eater"]:
		check(not str(catalogue.resolve(name)["archetype"]).begins_with("unseen"), "%s is not an unseen creature" % name)
	var something: Dictionary = catalogue.resolve("Something")
	check(str(something.get("finish", "")) == "unseen_beast" and not something.has("side"), "the unseen beast wears its own finish")
	check(str(something["model"]) != str(catalogue.resolve("Someone")["model"]), "and is another body than the unseen person")
	var someone: Dictionary = catalogue.resolve("Someone")
	check(str(someone.get("finish", "")) == "unseen", "an unseen person is drawn in the unseen finish")
	check(someone == catalogue.resolve("someone"), "every unseen person is drawn alike")
	check(not someone.has("side"), "an unseen person says nothing of its side")
	var man: float = float(catalogue.resolve("a man")["height"])
	check(absf(float(someone["height"]) - man) <= 0.1, "an unseen person stands about a man's height")
	check(not CreatureCatalogue.with_model(something.duplicate(), "res://other.glb").has("finish"), "a body chosen for it is drawn in its own colours")

func catalogue_checks() -> void:
	var catalogue := CreatureCatalogue.new()
	catalogue.load_table(CreatureCatalogue.TABLE_PATH)

	check(catalogue.archetypes.size() > 20, "the table loaded")

	# The adjective is flavour; the head noun is the model.
	check(catalogue.match_archetype("a renegade uruk") == "uruk", "an uruk is an uruk")
	check(catalogue.match_archetype("a dirty uruk") == "uruk", "whatever it is called")
	check(catalogue.match_archetype("a lithe orc") == "orc", "an orc is not an uruk")
	check(catalogue.match_archetype("a mother eagle") == "bird", "a bird is a bird")

	# The longest keyword wins, which is the whole reason a half-elf is not an elf.
	check(catalogue.match_archetype("a noble Half-Elf") == "half-elf", "a half-elf is its own kind")
	check(catalogue.match_archetype("an elven guard") == "elf", "and an elf is still an elf")
	# An occupation only decides it when no race did.
	check(catalogue.match_archetype("a merchant") == "civilian", "a bare trade falls back to the townsfolk")
	check(catalogue.match_archetype("a guard") == "soldier", "and a bare guard to a soldier")
	check(catalogue.match_archetype("an orc captain") == "orc", "but a race always outranks it")
	check(catalogue.match_archetype("a Dúnadan gateguard") == "man", "a subrace of Men outranks it too")
	check(catalogue.match_archetype("an Uruk-hai captain") == "uruk", "uruk-hai are uruks")

	# Whole words only: a substring match would make a Dunlending into a Man.
	check(catalogue.match_archetype("a Dunlending raider") == "dunlending", "Dunlendings are their own")
	check(catalogue.match_archetype("a tall man") == "man", "and a man is a Man")
	check(catalogue.match_archetype("a pack of wolves") == "wolf", "plurals resolve")

	check(catalogue.match_archetype("a thing from beyond") == "", "an unknown name matches nothing")

	var table := MobDatabase.new()
	table.load_file()
	for name: String in ["Thurn", "Vig"]:
		check(table.race_of(MobDatabase.key_of(name)) == "dwarf", "%s is a dwarf in the mob database" % name)
	check(catalogue.resolve("Thurn", "dwarf")["archetype"] == "dwarf" and catalogue.resolve("Galadriel the Lady of Lórien", "elf")["archetype"] == "elf",
		"a name that says no race is drawn by the database's race")
	check(catalogue.resolve("an elven blacksmith", "dwarf")["archetype"] == "elf", "a race word in the name outranks the database")
	check(catalogue.resolve("a merchant", "man")["archetype"] == "civilian" and catalogue.resolve("a merchant")["archetype"] == "civilian",
		"Men and no race leave the trade as it was")

	# Which is counted rather than lost, so the art backlog is ordered by what is met.
	var resolved: Dictionary = catalogue.resolve("a thing from beyond")
	check(resolved["archetype"] == "", "an unresolved creature says so")
	check(int(catalogue.unresolved.get("a thing from beyond", 0)) == 1, "and is counted")
	catalogue.resolve("a thing from beyond")
	check(int(catalogue.unresolved.get("a thing from beyond", 0)) == 2, "meeting it again counts again")

	unseen_name_checks(CreatureCatalogue.load_default())

	var troll: Dictionary = catalogue.resolve("a cave troll")
	check(troll["archetype"] == "troll", "a troll resolves")
	check(float(troll["height"]) > 2.0, "and stands taller than a Man")
	var hobbit: Dictionary = catalogue.resolve("a Hobbit shirriff")
	check(float(hobbit["height"]) < float(troll["height"]), "a hobbit does not")

	# A hyphen joins a word, but its parts are still looked at when the whole matched nothing.
	check(catalogue.match_archetype("an elite orc-guard") == "orc", "an orc-guard is an orc")
	check(catalogue.match_archetype("Crusher, a huge cave-troll") == "troll", "a cave-troll is a troll")
	check(catalogue.match_archetype("an orkish scout") == "orc", "orkish is orcish")
	# An adjective that is also a kind does not outrank the kind it describes.
	check(catalogue.match_archetype("a giant rat") == "rodent", "a giant rat is a rat")
	check(catalogue.match_archetype("a forest giant") == "giant", "and a forest giant a giant")

	# The head noun is the last word, and what follows "of" only qualifies it.
	for pair: Array in [["A horse of the Rohirrim", "horse"], ["a Rohirrim horse", "horse"],
			["a Rohirrim soldier", "man"], ["A cattle egret", "fowl"], ["An elven woman", "elf"],
			["a dwarf woman", "dwarf"], ["A dwarven statue", "construct"], ["an officer of the Uruk-tarkhnarb", "uruk"],
			["an Ohurk-uai soldier", "orc"], ["Grachul the Ohurk-murg", "orc"], ["Khorg the Ohurk-gothai", "orc"],
			["a lurg-leader", "orc"], ["a naugrim spectyre", "wraith"], ["Old Man Willow", "plant"]]:
		check(catalogue.match_archetype(str(pair[0])) == str(pair[1]),
			"%s is a %s, not %s" % [pair[0], pair[1], catalogue.match_archetype(str(pair[0]))])
	# A beast before a trade names the trade; a race before one still names the race.
	for pair: Array in [["a horse-thief", "brigand"], ["a rat-catcher", "civilian"], ["a wolf-hunter", "civilian"],
			["a pig-farmer", "civilian"], ["a bee-keeper", "civilian"], ["an orc-captain", "orc"]]:
		check(catalogue.match_archetype(str(pair[0])) == str(pair[1]),
			"%s is a %s, not %s" % [pair[0], pair[1], catalogue.match_archetype(str(pair[0]))])
	# Beasts from the project's own mob list, which once fell to the townsfolk.
	for pair: Array in [["A dove", "songbird"], ["A robin", "songbird"], ["A finch", "songbird"],
			["A black merlin", "falcon"], ["A pack leader", "wolf"], ["A young hinny", "pony"],
			["A nathrach", "snake"], ["A cavern-wing", "bat"], ["cavern wing [leader]", "bat"],
			["A mewlip", "undead"], ["A tentacled beast", "beast"], ["Kraken", "beast"],
			["A grey cloud of mist", "vapour"], ["A fisherhobbit", "hobbit"], ["A field mouse", "mouse"],
			["a grim wolverine", "smallbeast"], ["a mountain lion", "bigcat"], ["an old woman", "man"],
			["an innkeeper", "civilian"], ["a wicked black witch", "wizard"]]:
		check(catalogue.match_archetype(str(pair[0])) == str(pair[1]),
			"%s is a %s, not %s" % [pair[0], pair[1], catalogue.match_archetype(str(pair[0]))])

	# Players choose their names: only race words count.
	for pair: Array in [["*a Hobbit*", "hobbit"], ["*an Elf*", "elf"], ["*a Man*", "man"], ["Lark", ""],
			["Shade", ""], ["Pike", ""], ["Guardian", ""], ["Billy", ""], ["Raven", ""],
			# A name of several words is a creature's, however the packet calls it (a follower an ally): 2026-10-11.
			["Stray dog", "dog"], ["A large black crow", "crow"]]:
		check(str(catalogue.resolve_player(str(pair[0]))["archetype"]) == str(pair[1]),
			"the player %s is drawn as %s" % [pair[0], "townsfolk" if str(pair[1]).is_empty() else pair[1]])

	# A body chosen by hand keeps none of the looks the catalogue gave its own model.
	var chosen: Dictionary = CreatureCatalogue.with_model({"model": "a", "body_tint": Color.RED,
		"clips": {"idle": "X"}, "stand_in": true, "rise": 2.0}, "b")
	check(chosen["model"] == "b" and not chosen.has("body_tint") and not chosen.has("clips") \
		and not chosen.has("stand_in") and not chosen.has("rise"), "a chosen body drops the stand-in's looks")
	var kept: Dictionary = CreatureCatalogue.with_model({"model": "a", "body_tint": Color.RED}, "a")
	check(kept.has("body_tint"), "and choosing the same body keeps them")
	# A hand's pin may set its body apart from others sharing the model.
	var pinned: Dictionary = CreatureCatalogue.with_choice({"model": "a", "height": 1.8},
		{"model": "b", "body_tint": "#8090a0", "girth": 1.15, "size": 0.9, "accessories": ["cloak", {"kind": "hat", "tint": "#403020"}, {}]})
	check(pinned["model"] == "b" and pinned["body_tint"] is Color and is_equal_approx(float(pinned["girth"]), 1.15),
		"a pin's tint and girth reach the body")
	check(is_equal_approx(float(pinned["height"]), 1.62), "a pin's size scales the catalogue's height")
	check((pinned["accessories"] as Array).size() == 2 and (pinned["accessories"] as Array)[1]["tint"] is Color,
		"a pin's accessories are taken as a notable's, the empty one left out")
	check(is_equal_approx(float(CreatureCatalogue.with_choice({"height": 1.8}, {"height": 2.4, "size": 0.5})["height"]), 2.4),
		"a pin's height in metres wins over its size")

	# What `info`, `whois` and GMCP call a player: the subrace, not only the race.
	for pair: Array in [["Eriadorian", "man"], ["Dunadan", "man"], ["Dúnadan", "man"], ["Rohir", "man"],
			["Rohirrim", "man"], ["Beorning", "man"], ["Noldo", "elf"], ["Sinda", "elf"],
			["Sindar", "elf"], ["Silvan", "elf"], ["Harfoot", "hobbit"], ["Stoor", "hobbit"],
			["Fallohide", "hobbit"], ["Longbeard", "dwarf"], ["Firebeard", "dwarf"],
			["Broadbeam", "dwarf"], ["Tarkhnarb Orc", "orc"], ["Morruhk", "orc"], ["Zaugurz", "orc"],
			["Hill Troll", "troll"], ["Mountain Troll", "troll"], ["Cave Troll", "troll"],
			["Black Numenorean", "numenorean"], ["Black Númenórean", "numenorean"],
			["*a Bear*", "bear"]]:
		check(catalogue.match_archetype(str(pair[0])) == str(pair[1]),
			"%s resolves to %s, not %s" % [pair[0], pair[1], catalogue.match_archetype(str(pair[0]))])

	# Without any pack installed nothing breaks: no model, so EntityView draws a silhouette.
	check(str(catalogue.resolve("a cave troll")["model"]).is_empty(), "no pack, no model, no failure")

	# The same creature looks the same every time it is met.
	check(catalogue.resolve("a dirty uruk")["model"] == catalogue.resolve("a dirty uruk")["model"],
		"appearance is stable for a given name")

	installed_checks()

## What the installed packs give each archetype. The Ultimate Monsters were removed as
## off-theme cartoons, and the Kenney bodies wear modern clothes, so neither may come back
## through the catalogue.
func installed_checks() -> void:
	var catalogue := CreatureCatalogue.load_default()
	if catalogue.model_count() == 0:
		print("  (no character packs extracted; skipping the installed checks)")
		return
	var banned: Array[String] = ["/quaternius/monsters/", "res://assets/characters/"]
	var variations: Array[String] = ["", "a", "b", "the third", "Bob", "Broga", "a dirty one",
		"a renegade", "an old", "a young", "a black", "a large"]
	for archetype: String in catalogue.archetypes:
		for variation: String in variations:
			var model: String = str(catalogue.appearance_of(archetype, archetype + variation)["model"])
			for word: String in banned:
				check(not word in model, "%s never resolves to %s (%s)" % [archetype, word, model])
			check(model.is_empty() or BodyModel.exists(model), "%s resolved to a model that exists" % archetype)
	for name: String in ["Bob", "Broga", "a thing from beyond", "an obsessed man searches", "a clerk"]:
		var model: String = str(catalogue.resolve(name)["model"])
		for word: String in banned:
			check(not word in model, "%s never resolves to %s" % [name, word])

	# Every name that matches nothing, players shown by name among them, is one of the plain
	# Meshy townsfolk, chosen from the name.
	check(not catalogue.fallback_models.is_empty(), "the neutral townsfolk are installed")
	for path: String in catalogue.fallback_models:
		check("/meshy/Townsfolk_" in path, "the townsfolk are the Bree-land townsfolk: " + path)
	var bob: Dictionary = catalogue.resolve("Bob")
	check(str(bob["archetype"]).is_empty() and str(bob["model"]) in catalogue.fallback_models,
		"an unmatched name is drawn as one of the townsfolk")
	check(catalogue.resolve("Bob")["model"] == bob["model"], "the same one every time")

	# Every word's models are pooled, so the later words are reachable too.
	var reached: Dictionary[String, bool] = {}
	for index: int in range(200):
		reached[str(catalogue.appearance_of("man", "man %d" % index)["model"]).get_file()] = true
	check(reached.size() >= 4, "a Man can be any of several bodies: %s" % str(reached.keys()))
	check(not reached.has("Child.fbx"), "but never the child")
	check(str(catalogue.resolve("*a Man*")["model"]).get_file() != "Child.fbx", "*a Man* is not a child")
	var knights: PackedStringArray = catalogue.pool_of(["knight", "knight"])
	var unique: Dictionary[String, bool] = {}
	for path: String in knights:
		check(not unique.has(path), "a pool holds each model once: " + path)
		unique[path] = true
	check(str(catalogue.resolve("an old wizard")["model"]).get_file().contains("Wizard"), "a wizard is a wizard's body: " + str(catalogue.resolve("an old wizard")["model"]))
	# A pool draws from its best source (the user, 2026-11-19): Tripo, else our own Meshy bodies, else the packs and the
	# Meshy community models.
	var mixed := PackedStringArray(["res://assets/creatures/quaternius/animals/Husky.gltf", "res://assets/creatures/meshy/Orc_Pale_Meshy.glb",
		"res://assets/creatures/meshy/Troll_Tom_Meshy.glb", "res://assets/creatures/tripo/Red_Kine_Tripo.glb"])
	check(Array(catalogue.best_made(mixed)) == [mixed[3]], "Tripo first: %s" % catalogue.best_made(mixed))
	check(Array(catalogue.best_made(mixed.slice(0, 3))) == [mixed[2]], "then our own Meshy, over a community one and a pack's")
	var orc: String = str(catalogue.resolve("a Zaugurz orc")["model"])
	check(orc.contains("/tripo/"), "an orc is one of the Tripo orcs: " + orc)
	check(str(catalogue.resolve("a slug")["model"]).get_file() == "Slug_Meshy.glb",
		"a crawler's own word picks first (named_first): a slug stays the slug, though the pool has Tripo bodies")

	# Beasts and mounts have bodies of their own now.
	check(str(catalogue.resolve("a horse")["model"]).contains("/tripo/"), "a horse is a Tripo horse")
	check(str(catalogue.resolve("a pony")["model"]).contains("/tripo/"), "a pony is a Tripo pony or mule")
	var wolf_file: String = str(catalogue.resolve("a hunting wolf")["model"]).get_file()
	check(wolf_file.ends_with("_Tripo.glb") and ("Lupus" in wolf_file or "Wolfkin" in wolf_file), "a wolf is one of the Tripo wolves: " + wolf_file)
	check(str(catalogue.resolve("a bull")["model"]).contains("/tripo/"), "a bull is Tripo cattle")
	check(str(catalogue.resolve("a giant spider")["model"]).get_file() == "Forest_Araneid_Tripo.glb", "a spider is the Tripo spider")
	var horse: Dictionary = catalogue.resolve("a horse")
	check(str((horse.get("clips", {}) as Dictionary).get("run", "")) == "Gallop",
		"a horse names its own gallop for running")

	# A troll is the troll pool's: the Meshy trolls (Troll_*_Meshy, Olog_Hai_*_Meshy).
	var troll: Dictionary = catalogue.resolve("a cave troll")
	var troll_model: String = str(troll["model"])
	check(not bool(troll.get("stand_in", false)) and troll_model.contains("/tripo/"),
		"a troll is one of the Tripo trolls, not " + troll_model)
	check(catalogue.pool_of(["troll"]).size() >= 4, "the troll pool holds the Meshy trolls: %d"
		% catalogue.pool_of(["troll"]).size())
	check(str(catalogue.resolve("a stone golem")["model"]).contains("Golem"),
		"and a golem one of the golems")

	# A giant has a body of its own since 2026-10-09 (Giant_Meshy.glb, on Meshy's rig), at giant height.
	var giant: Dictionary = catalogue.resolve("a giant")
	check(not bool(giant.get("stand_in", false)) and str(giant["model"]).get_file() == "Giant_Meshy.glb" and float(giant["height"]) > 2.0,
		"a giant is the giant's own body, at giant height: %s" % giant["model"])
	# A declared stand-in says so, and carries its own look: a wose is a hunter or a monk, tinted; a stand-in may be
	# broadened too (`girth`, as the giant's bandit was).
	var stood: Dictionary = catalogue.resolve("a wose").duplicate()
	check(bool(stood.get("stand_in", false)) and stood.get("body_tint") is Color, "a wose is a tinted body standing in")
	stood["girth"] = 1.3
	var troll_view := EntityView.new()
	root.add_child(troll_view)
	troll_view.configure_creature(stood, "")
	catalogue.dress(troll_view, stood)
	var tinted: int = 0
	for node: Node in troll_view.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface: int in mesh.get_surface_override_material_count():
			var own := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			var drawn := mesh.get_surface_override_material(surface) as BaseMaterial3D
			if own != null and drawn != null \
					and drawn.albedo_color.is_equal_approx(own.albedo_color * (stood["body_tint"] as Color)):
				tinted += 1
	check(tinted > 0, "the stand-in's body is drawn in its tint")
	var body: Node3D = CreatureCatalogue.bodies_of(troll_view)[0]
	check(body.scale.x > body.scale.y * 1.15, "and drawn broader than the body it borrows")
	troll_view.free()
	# No animal is drawn from the Low World kit (the user, 2026-11-19: "get rid of lowworld"): the bear is Tripo's.
	var bear: Dictionary = catalogue.resolve("a large brown bear")
	check(not bool(bear.get("stand_in", false)) and str(bear["model"]).ends_with("/tripo/Bear_Tripo.glb"),
		"a bear is the Tripo bear: " + str(bear["model"]))
	for beast: String in ["a large brown bear", "a boar", "a roe deer", "a stag", "a red fox", "a grey wolf", "a rabbit"]:
		check(not "/lowworld/" in str(catalogue.resolve(beast)["model"]), "%s is not a Low World body" % beast)
	var undead: Dictionary = catalogue.resolve("a barrow-wight")
	check(str((undead.get("clips", {}) as Dictionary).get("walk", "")) == "Zombie_Walk_Fwd",
		"the undead shamble")

	# Nothing on theme is installed for these, and a cartoon is worse than a plain shape: each is
	# its own kind's silhouette, sized to its height, never a person.
	# (Willows, golems, swarms and goats were silhouettes until the treants, the Standout 7 golems,
	# the Easy Enemy wasp and the Farm Animals sheep were installed; they are checked below.)
	# A dragon and a balrog without bodies of their own were silhouettes until 2026-10-09: now Mithnaur's and the
	# Balrog's (Flame_Of_Udun since 2026-12-04; the older Durins_Bane left the release) Tripo bodies stand in
	# (data/creature_catalogue.json, dragon and demon).
	check(str(catalogue.resolve("a green dragon")["model"]).get_file() == "Mithnaur_Tripo.glb"
		and bool(catalogue.resolve("a green dragon").get("stand_in", false)), "a green dragon is Mithnaur's body, standing in")
	check(str(catalogue.resolve("a balrog")["model"]).get_file() == "Flame_Of_Udun_Tripo.glb", "a balrog is the Balrog's body")
	for archetype: String in catalogue.archetypes:
		check(str(catalogue.silhouette_of(archetype).get("shape", "")) in Silhouettes.SHAPES, "%s names a silhouette of Silhouettes.SHAPES" % archetype)
	check(str(catalogue.silhouette_of("").get("shape", "")) in Silhouettes.SHAPES, "the townsfolk name a silhouette")
	for pair: Array in [["a thick mist", "cloud"]]:
		var shaped: Dictionary = catalogue.resolve(str(pair[0]))
		check(bool(shaped.get("silhouette", false)) and Silhouettes.shape_of(str(shaped["model"])) == str(pair[1]),
			"%s is drawn as the %s silhouette, not %s" % [pair[0], pair[1], shaped["model"]])
		var figure := EntityView.new()
		root.add_child(figure)
		figure.configure_creature(shaped, "")
		var shape: Node3D = CreatureCatalogue.bodies_of(figure)[0]
		var drawn: float = BodyModel.measure(shape).size.y * shape.scale.y
		check(absf(drawn - float(shaped["height"])) < 0.02,
			"%s stands %.2f tall as asked, not %.2f" % [pair[0], float(shaped["height"]), drawn])
		figure.free()

	# The packs fetched by hand on 2026-09-29, each where its archetype's words find it. The
	# treants, the Horror bodies, the blue Army captain, the skeleton archer and the sheep are measured as
	# they are drawn only because tools/import/pack_import.gd moved their skinned vertices into
	# rest space; before that the treant was measured a hundred times its height.
	# An ent is the ent body its own word names (Ent_Bark_Meshy, a Meshy community model, 2026-10-07); a willow, whose
	# An elven guard is the fantasy-heroes Elf_Archer since the mobs layer's creatures catalogue (2026-10-09; no all-red elves).
	# name says no model's word, is one of the plant pool: that ent (the treants left the release, 2026-12-04).
	for row: Array in [["an ent", "/meshy/Ent_"], ["a mosquito swarm", "/tripo/"],
			["a bullfrog", "/tripo/Bullfrog_Tripo.glb"], ["a black wraith", "Wraith_"],
			["a fire wizard", "Wizard"], ["a goat", "/tripo/Sheep_Tripo.glb"], ["an elven guard", "/meshy/Elf_Soldier_Guard_"],
			["a large skeleton", "/meshy/Skeleton_Warrior"], ["a stone golem", "/meshy/Stone_Golem"]]:
		var found: Dictionary = catalogue.resolve(str(row[0]))
		check(str(found["model"]).contains(str(row[1])) and not bool(found.get("stand_in", false))
			and not bool(found.get("silhouette", false)), "%s is drawn from %s, not %s" % [row[0], row[1], found["model"]])
	var willow: Dictionary = catalogue.resolve("a willow")
	check(str(willow["model"]).contains("/meshy/Ent_") and not bool(willow.get("stand_in", false))
		and not bool(willow.get("silhouette", false)), "a willow is drawn from the plant pool, not %s" % willow["model"])
	check(catalogue.pool_of(["ent", "huorn"]).size() >= 1, "the plant pool holds the ent: %d"
		% catalogue.pool_of(["ent", "huorn"]).size())
	for path: String in ["res://assets/creatures/meshy/Wraith_Ghost_Hooded_Meshy.glb", "res://assets/creatures/meshy/Azure_Crest_Knight_Meshy.glb",
			"res://assets/creatures/meshy/Skeleton_Warrior_Meshy.glb", "res://assets/creatures/quaternius/animals-vol2/Eagle.fbx"]:
		var sized := EntityView.new()
		root.add_child(sized)
		sized.configure_creature({"model": path, "height": 2.0}, "")
		var sized_body: Node3D = CreatureCatalogue.bodies_of(sized)[0]
		var tall: float = BodyModel.measure(sized_body).size.y * sized_body.scale.y
		check(absf(tall - 2.0) < 0.05, "%s stands 2.00 tall as asked, not %.2f" % [path.get_file(), tall])
		sized.free()

	# Birds of prey: the Tripo eagle (2026-11-19), standing on its own feet, idling in its own clip.
	var eagle: Dictionary = catalogue.resolve("an eagle")
	check(str(eagle["model"]).ends_with("/tripo/Eagle_Great_Tripo.glb"), "an eagle is the Tripo eagle: " + str(eagle["model"]))
	check(str(catalogue.resolve("a vulture")["model"]).ends_with("/tripo/Eagle_Great_Tripo.glb"), "and so is a vulture")
	var bird := EntityView.new()
	root.add_child(bird)
	bird.configure_creature(eagle, "")
	catalogue.dress(bird, eagle)
	var flier: AnimationPlayer = bird.find_children("*", "AnimationPlayer", true, false)[0]
	check(flier.current_animation.ends_with("Idle"), "the eagle idles in its own clip, not " + flier.current_animation)
	bird.free()
	check(float(catalogue.resolve("a sparrow")["height"]) < float(catalogue.resolve("a crow")["height"]),
		"a sparrow is smaller than a crow")
	check(float(catalogue.resolve("a tiny spider")["height"]) < float(catalogue.resolve("a spider")["height"]),
		"and a tiny spider than a spider")

	check(str(catalogue.resolve("a black cat")["model"]).contains("/tripo/"), "a cat is the Tripo lynx until a cat is made")
	check(str(catalogue.resolve("a lion")["model"]).get_file() == "Lion_Tripo.glb", "and a lion the lion's body (Tripo, 2026-10-09)")
	for row: Array in [["a rabbit", "Rabbit_Tripo.glb", 3300], ["a red squirrel", "Squirrel_Tripo.glb", 3300], ["a viper", "Snake_Tripo.glb", 3300],
			["a trout", "Fish_Tripo.glb", 3300], ["a sparrow", "Songbird_Tripo.glb", 3300], ["a black beetle", "Beetle_Tripo.glb", 3300],
			["a slug", "Slug_Meshy.glb", 800], ["a fungus", "Fungus_Meshy.glb", 1200], ["a hobbit", "Hobbit_", 3300],
			["a crow", "Crow_Tripo.glb", 3300], ["a mallard", "Duck_Mallard_Tripo.glb", 3300], ["a swan", "Swan_Tripo.glb", 3300],
			["a bat", "Bat_Tripo.glb", 3300], ["a giant", "Giant_Meshy.glb", 3000], ["a mouse", "Mouse_Tripo.glb", 3300],
			["a lion", "Lion_Tripo.glb", 3000]]:
		var made: Dictionary = catalogue.resolve(str(row[0]))
		check(str(made["model"]).get_file().begins_with(str(row[1])) and not bool(made.get("silhouette", false)) and not bool(made.get("stand_in", false)),
			"%s is drawn as %s: %s" % [row[0], row[1], made["model"]])
		check(triangles_of(str(made["model"])) <= int(row[2]), "%s has at most %d triangles: %d" % [row[1], row[2], triangles_of(str(made["model"]))])
	for heavy: String in ["res://assets/creatures/meshy/Troll_Blue_Meshy.glb",
			"res://assets/creatures/meshy/Bruin_Meshy.glb", "res://assets/creatures/meshy/Tusker_Meshy.glb", "res://assets/creatures/meshy/Vines_Meshy.glb"]:
		check(triangles_of(heavy) <= 5000, "%s is within the bodies' budget: %d" % [heavy.get_file(), triangles_of(heavy)])
	check(not catalogue.pool_of(["bear"], ["smesh"]).is_empty() and not catalogue.pool_of(["boar"], ["smesh"]).is_empty(), "The bear and the boar that stand in without the Low World kit are installed")

	# Civilians are not armoured, and no brigand stands among the townsfolk.
	for name: String in ["a peaceful farmer", "an innkeeper", "a wealthy merchant", "a large grocer", "Farmer Green"]:
		var file: String = str(catalogue.resolve(name)["model"]).get_file()
		check(not file in ["Paladin.fbx", "Hero.fbx"], "%s is not drawn in armour (%s)" % [name, file])
	for path: String in catalogue.fallback_models:
		check(not path.get_file() in ["Poacher.fbx", "Scavenger.fbx"], "the townsfolk hold no brigand: " + path)
	var woman: String = str(catalogue.resolve("an old woman")["model"]).get_file()
	check(woman in ["Medieval_Woman.gltf", "Traveller_Female.glb"] or woman.contains("_Female_"), "a woman is drawn as a woman, not " + woman)
	check(str(catalogue.resolve("a wise old hobbit")["model"]).get_file() != "Child.fbx", "a hobbit is not a child")
	check(str(catalogue.resolve("Necromancer")["model"]).get_file().begins_with("Necromancer"), "a necromancer is the necromancer: " + str(catalogue.resolve("Necromancer")["model"]))
	check(catalogue.model_looks.has("Medieval_Woman"), "the Medieval Woman's sword is put out of sight")

## The model index, which is what reads whatever packs happen to be extracted.
func index_checks() -> void:
	# A model is known by the words in its filename and in the folder holding it. Runs of
	# capitals start a new word, because packs name files PascalCase as often as not.
	var tokens: PackedStringArray = CreatureCatalogue.tokens_of(
		"res://assets/creatures/lowworld/forest/BrownBear.fbx")
	check("brown" in tokens and "bear" in tokens, "PascalCase is split into words")
	check("forest" in tokens, "the folder names the model too")
	check("lowworld" not in tokens, "but only the folder it sits in")

	# The file's own words find it: Snake_Case is split as PascalCase is.
	var orcish: PackedStringArray = CreatureCatalogue.tokens_of(
		"res://assets/creatures/meshy/Orc_Shaman_Meshy.glb")
	check("orc" in orcish and "shaman" in orcish, "a file's own words are kept")

	# Whole words, not substrings: matching "ant" against the path would find a giant.
	var fantasy: PackedStringArray = CreatureCatalogue.tokens_of(
		"res://assets/creatures/meshy/Giant_Meshy.glb")
	check("ant" not in fantasy, "an insect is not a giant")
	check("giant" in fantasy, "but a giant is")

	var catalogue := CreatureCatalogue.load_default()
	# A model and its .import sit side by side and name the same resource.
	var unique: Dictionary[String, bool] = {}
	for path: String in catalogue.model_paths:
		check(not unique.has(path), "each model is indexed once: " + path)
		unique[path] = true

	if catalogue.model_count() == 0:
		print("  (no character packs extracted; skipping the rest)")
		return
	# Whatever is installed, an archetype that found a model must have found a real one.
	for archetype: String in catalogue.archetypes:
		var model: String = catalogue.pick_model(
			catalogue.archetypes[archetype].get("models", []), archetype)
		if not model.is_empty():
			check(ResourceLoader.exists(model), "%s resolved to a model that exists" % archetype)

func object_checks() -> void:
	var objects := GroundItems.new()
	var changes: Array = []
	objects.objects_changed.connect(func(items: PackedStringArray) -> void: changes.append(items.size()))

	# MUME nests an object inside the room's own markup, so it arrives as a child rather
	# than on its own, and both shapes have to be looked for.
	objects.receive({"tag": "room", "category": "room", "text": "A clearing.", "children": [
		{"tag": "object", "category": "entity", "text": "a rusty sword"},
		{"tag": "object", "category": "entity", "text": "a leather pack"},
	]})
	check(objects.items.size() == 2, "objects inside a room element are found")

	objects.receive({"tag": "object", "category": "entity", "text": "a silver ring"})
	check(objects.items.size() == 3, "and an object on its own is too")

	# Looking again names the same things again.
	objects.receive({"tag": "object", "category": "entity", "text": "a silver ring"})
	check(objects.items.size() == 3, "the same thing is not counted twice")

	# A weapon named in a blow is being swung, not lying about.
	objects.receive({"tag": "hit", "category": "combat", "text": "You hit it.", "children": [
		{"tag": "object", "category": "entity", "text": "your long sword"},
	]})
	check(objects.items.size() == 3, "objects named in combat are not on the floor")

	objects.receive({"tag": "tell", "category": "communication", "text": "bring a rope",
		"children": [{"tag": "object", "category": "entity", "text": "a rope"}]})
	check(objects.items.size() == 3, "nor are objects merely talked about")

	# The room element of a move comes before MMapper.Map.Position, so the move that follows it
	# must leave its objects standing; the next move empties the floor.
	var before: int = changes.size()
	objects.clear()
	check(objects.items.size() == 3 and changes.size() == before, "the move right after a room display keeps its objects")
	objects.clear()
	check(objects.items.is_empty(), "moving room empties the floor")
	check(changes.size() == before + 1, "and says so once")
	objects.clear()
	check(changes.size() == before + 1, "clearing an empty floor says nothing")
	objects.free()

func pile_checks() -> void:
	var view := GroundItemsView.new()
	view.loot = LootRows.new(SessionReaders.new().classifier())
	root.add_child(view)
	var centre := Vector3(16.0, 0.0, -32.0)
	view.set_anchor(centre)
	await process_frame

	check(view.tooltip_target() == null, "an empty floor has nothing to point at")
	check(view.lying().is_empty() and not view.taken().is_empty(), "an empty floor takes no place from the crowd, a keeper keeps off it all the same")
	var changes: Array[int] = []
	view.lying_changed.connect(func() -> void: changes.append(view.lying().size()))

	view.show_items(PackedStringArray(["a rusty sword", "a leather pack"]))
	await process_frame
	check(view.pile.get_child_count() == 2, "a shape per thing")
	check(changes == ([2] as Array[int]), "the heap says once that it takes its place and the floor before it: %s" % [changes])
	check(view.pile.visible and view.tooltip_target() != null, "and something to point at")
	check(view.pile.has_meta("extent"), "the tooltip picks by projected extent, so it needs one")

	var words: String = str(view.pile.get_meta("tooltip"))
	check("a rusty sword" in words and "a leather pack" in words, "the tooltip names the things")
	check((view.pile.position - centre).length() < 2.0, "the pile lies within the room")

	# A long list stops growing shapes but still says how much is there.
	var many := PackedStringArray()
	for index: int in range(GroundItemsView.MAX_SHAPES + 5):
		many.append("thing %d" % index)
	view.show_items(many)
	await process_frame
	check(view.pile.get_child_count() == GroundItemsView.MAX_SHAPES, "the heap is capped")
	check("%d things" % many.size() in str(view.pile.get_meta("tooltip")), "and the count is said")

	# FEAT.24: herbs lie in a herb patch of their own, and little pictures stand over both, at most MAX_ICONS each.
	view.show_items(PackedStringArray(["a rusty sword", "some athelas", "a woody root"]))
	await process_frame
	check(view.pile.visible and view.herbs.visible and view.pile.get_child_count() == 1,
		"a heap for the sword and a herb patch for the herbs")
	check(view.heap_icons.get_child_count() == 1 and view.herb_icons.get_child_count() == 2,
		"a picture over the heap for the sword and one over the patch for each herb")
	var herb_words: String = str(view.herbs.get_meta("tooltip", ""))
	check("some athelas" in herb_words and not "a rusty sword" in herb_words, "the patch names its herbs, and only them")
	var label: Label3D = view.herb_icons.get_child(0).get_child(1) as Label3D
	check(label != null and label.text == "athelas", "a picture has its short name under it: %s" % [label.text if label != null else "none"])
	view.show_items(PackedStringArray(["some athelas"]))
	await process_frame
	check(not view.pile.visible and view.herbs.visible and view.heap_icons.get_child_count() == 0, "only herbs: no heap")
	view.show_items(many)
	await process_frame
	check(view.heap_icons.get_child_count() == GroundItemsView.MAX_ICONS, "pictures are capped at MAX_ICONS over a marker")

	view.show_items(PackedStringArray())
	await process_frame
	check(not view.pile.visible and not view.herbs.visible and view.icons().is_empty(), "clearing hides the pile, the patch and the pictures")
	view.queue_free()

func crowd_checks() -> void:
	var chars := RoomChars.new()
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	var centre := Vector3.ZERO
	occupants.set_anchor(centre)

	# A Set is the room as it already was: nobody walks in.
	chars.apply_set([{"id": 2, "name": "a dirty uruk", "position": "standing"}])
	await process_frame
	var standing: EntityView = occupants.views[2]
	check((standing.position - centre).length() < RoomOccupants.ENTRY_RADIUS,
		"someone already here is standing in their place")

	# An Add with no line saying where from comes into sight where it is to stand (FIX.26, the user: "no direction
	# known: a short fade"); a line naming its side walks it in from that door (creature_entrances_smoke).
	chars.apply_add({"id": 3, "name": "a renegade uruk", "position": "standing"})
	var arriving: EntityView = occupants.views[3]
	check(arriving.position.distance_to(occupants.stand_point(3, chars.occupants[3])) < 0.01 and arriving.fade > 0.9,
		"an arrival with no side said fades in at its place")
	check((arriving.position - centre).length() < RoomOccupants.ENTRY_RADIUS, "which is inside the room")

	# Leaving is not a cut either; vanishing where they stood reads as a bug.
	chars.apply_remove(2)
	check(not occupants.views.has(2), "someone who left is no longer tracked")
	check(is_instance_valid(standing), "but is still on screen while they go")
	# With no line saying which way, they wait a moment for one where they stand (FIX.13), then fade there.
	check(not standing.moving() and is_zero_approx(standing.fade), "waiting a moment for the line saying which way")
	await create_timer(RoomOccupants.LATE_HINT_SECONDS + 0.1).timeout
	check(is_instance_valid(standing) and not standing.moving() and standing.fade > 0.0, "and then fading out where they stand")

	occupants.queue_free()
	chars.free()

## How many triangles a model's meshes have together.
func triangles_of(path: String) -> int:
	if not ResourceLoader.exists(path):
		return 0
	var scene: Node = (load(path) as PackedScene).instantiate()
	var total: int = 0
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		for surface: int in range(mesh.get_surface_count()):
			var arrays: Array = mesh.surface_get_arrays(surface)
			total += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if arrays[Mesh.ARRAY_INDEX] != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	scene.free()
	return total
