extends SceneTree

# Reports what the creature catalogue actually found, and what each archetype resolved to.
# Run after extracting a character pack to see whether it was picked up:
#
#     ./run.sh --headless --script tools/catalogue_probe.gd
#
# Each archetype shows the model it draws for its own name and how many models it can choose
# from. "stand-in" marks a declared substitute, which the archetype's own model replaces as
# soon as a pack carrying it is extracted; "silhouette" means nothing is installed for it
# and it is drawn as its kind's plain shape from assets/creatures/silhouettes; "townsfolk"
# means it borrows the neutral pool.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var catalogue := CreatureCatalogue.load_default()
	print("models found: %d under %s" % [catalogue.model_count(), CreatureCatalogue.CREATURE_ROOT])
	print("neutral townsfolk: %d  (%s)" % [catalogue.fallback_models.size(),
		", ".join(Array(catalogue.fallback_models).map(func(path: String) -> String:
			return path.get_file().get_basename()))])
	print("")

	var own: int = 0
	var stand_ins: int = 0
	var silhouettes: int = 0
	var reachable: Dictionary[String, bool] = {}
	for path: String in catalogue.fallback_models:
		reachable[path] = true
	var names: Array = catalogue.archetypes.keys()
	names.sort()
	for archetype: String in names:
		var entry: Dictionary = catalogue.archetypes[archetype]
		var pool: PackedStringArray = catalogue.pool_of(entry.get("models", []), entry.get("exclude", []))
		var substitute: Dictionary = entry.get("stand_in", {})
		if pool.is_empty() and not substitute.is_empty():
			pool = catalogue.pool_of(substitute.get("models", []), substitute.get("exclude", []))
		for path: String in pool:
			reachable[path] = true
		for path: String in catalogue.pool_of(entry.get("female_models", []), entry.get("exclude", [])):
			reachable[path] = true
		var appearance: Dictionary = catalogue.appearance_of(archetype, archetype)
		var model: String = str(appearance["model"])
		var how: String = ""
		if model.is_empty():
			how = "  (nothing)"
		elif bool(appearance.get("silhouette", false)):
			how = "  (silhouette)"
			silhouettes += 1
		elif bool(appearance.get("stand_in", false)):
			how = "  (stand-in)"
			stand_ins += 1
		elif model in catalogue.fallback_models and not model in catalogue.pool_of(entry.get("models", [])):
			how = "  (townsfolk)"
		else:
			own += 1
		print("  %-11s %5.2f %2d  %s%s" % [archetype, float(appearance["height"]), pool.size(),
			model.trim_prefix(CreatureCatalogue.CREATURE_ROOT + "/") if not model.is_empty() else "--", how])
	print("")
	print("%d of %d archetypes have a model of their own, %d a declared stand-in, %d a silhouette" % [
		own, names.size(), stand_ins, silhouettes])
	print("%d of %d models are reachable from a name" % [reachable.size(), catalogue.model_count()])
	var unreached := PackedStringArray()
	for path: String in catalogue.model_paths:
		if not reachable.has(path):
			unreached.append(path.trim_prefix(CreatureCatalogue.CREATURE_ROOT + "/"))
	if not unreached.is_empty():
		print("  only by hand: " + ", ".join(unreached))

	# A few real MUME names, end to end.
	print("")
	for mob_name: String in ["a renegade uruk", "a dirty uruk", "a lithe orc", "an angry troll",
			"a mother eagle", "a Hobbit shirriff", "an elven guard", "a Dunlending raider",
			"*a Man*", "a large skeleton", "a hunting warg", "a cave troll",
			"a white horse", "a pony", "a bull", "a Rohir outrider", "a Dúnadan gateguard",
			"a Zaugurz orc", "a goblin archer", "an old wizard", "a barrow-wight", "a black wraith",
			"a large brown bear", "a wild boar", "a giant spider", "a large rat", "a crow",
			"an elite orc-guard", "Bob", "A horse of the Rohirrim", "A cattle egret", "An elven woman",
			"an Ohurk-uai soldier", "A dwarven statue", "Necromancer", "a horse-thief", "A dove",
			"A young hinny", "A nathrach", "A cavern-wing", "A fisherhobbit", "Kraken", "a black cat",
			"a mountain lion", "a grim wolverine", "a field mouse", "a viper", "a goat", "an old woman",
			"a peaceful farmer", "Elrond"]:
		var appearance: Dictionary = catalogue.resolve(mob_name)
		var archetype: String = str(appearance["archetype"])
		print("  %-22s %-12s %5.2f  %s%s" % [
			mob_name,
			archetype if not archetype.is_empty() else "(unmatched)",
			float(appearance["height"]),
			str(appearance["model"]).get_file() if not str(appearance["model"]).is_empty() else "--",
			"  (stand-in)" if bool(appearance.get("stand_in", false)) \
				else ("  (silhouette)" if bool(appearance.get("silhouette", false)) else "")])

	# Players, whose names are matched against race words only.
	print("")
	for player: String in ["*a Hobbit*", "*an Elf*", "*a Man*", "*a Troll*", "Lark", "Shade", "Pike"]:
		var appearance: Dictionary = catalogue.resolve_player(player)
		var archetype: String = str(appearance["archetype"])
		print("  player %-15s %-12s %5.2f  %s" % [player, archetype if not archetype.is_empty() else "(townsfolk)",
			float(appearance["height"]), str(appearance["model"]).get_file()])
	quit(0)
