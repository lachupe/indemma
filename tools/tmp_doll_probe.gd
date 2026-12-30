extends SceneTree

const View = preload("res://src/runtime/hud/inventory_window.gd")
const Demo = preload("res://tests/inventory_fixture.gd")
const AvatarCatalogueScript = preload("res://src/runtime/profile/avatar_catalogue.gd")

func _initialize() -> void:
	call_deferred("run")

func since(at: int) -> float:
	return (Time.get_ticks_usec() - at) / 1000.0

func run() -> void:
	var sorter: ItemClassifier = SessionReaders.bare_classifier()
	var at: int = Time.get_ticks_usec()
	sorter.item_texture("a long sword", "")
	print("DOLL artwork index and first picture %.1f ms" % since(at))
	at = Time.get_ticks_usec()
	var view: View = View.new()
	root.add_child(view)
	print("DOLL window made %.1f ms" % since(at))
	at = Time.get_ticks_usec()
	var demo: Demo = Demo.new(view)
	print("DOLL fixture shown %.1f ms" % since(at))
	at = Time.get_ticks_usec()
	view.visible = true
	print("DOLL visible %.1f ms" % since(at))
	await process_frame
	await process_frame
	var worn: Array = view.doll.items.duplicate(true)
	print("DOLL worn %d: %s" % [worn.size(), worn.map(func(item: Dictionary) -> String: return str(item.get("name", "")))])
	var avatars := AvatarCatalogueScript.new()
	var bodies: Array[String] = []
	for race: String in ["man", "troll"]:
		var found: PackedStringArray = avatars.bodies({"race": race, "sex": "male"})
		if not found.is_empty():
			bodies.append(found[0])
	bodies.append(avatars.stand_in_body())
	print("DOLL bodies %s" % [bodies])
	for turn: int in range(4):
		var fresh: ItemClassifier = SessionReaders.bare_classifier()
		at = Time.get_ticks_usec()
		var doll: EquipmentDoll = EquipmentDoll.new(fresh)
		print("DOLL %d new %.1f ms" % [turn, since(at)])
		at = Time.get_ticks_usec()
		root.add_child(doll)
		print("DOLL %d in tree %.1f ms" % [turn, since(at)])
		var pictures: Array[Texture2D] = []
		var parts: PackedStringArray = []
		for item: Dictionary in worn:
			at = Time.get_ticks_usec()
			var info: Dictionary = fresh.classify(str(item.get("name", "")))
			var classed: float = since(at)
			at = Time.get_ticks_usec()
			var picture: Texture2D = fresh.item_texture(str(item.get("name", "")), str(info.icon))
			pictures.append(picture)
			parts.append("%s class %.1f picture %.1f size %s" % [item.get("name", ""), classed, since(at), picture.get_size() if picture != null else Vector2.ZERO])
		print("DOLL %d pictures: %s" % [turn, "; ".join(parts)])
		for index: int in range(worn.size()):
			if pictures[index] != null and str(fresh.classify(str((worn[index] as Dictionary).get("name", ""))).get("category", "")) == "weapon":
				at = Time.get_ticks_usec()
				doll.upright_angle(pictures[index])
				print("DOLL %d turn of %s %.1f ms" % [turn, (worn[index] as Dictionary).get("name", ""), since(at)])
		at = Time.get_ticks_usec()
		doll.show_items(worn)
		print("DOLL %d show_items %.1f ms" % [turn, since(at)])
		at = Time.get_ticks_usec()
		doll.set_body(bodies[turn % bodies.size()])
		print("DOLL %d body %.1f ms" % [turn, since(at)])
		await process_frame
		at = Time.get_ticks_usec()
		doll.free()
		print("DOLL %d freed %.1f ms" % [turn, since(at)])
	var held: Array[Resource] = []
	for body: String in bodies:
		var sharp: String = ModelTextures.resolve(body, true)
		at = Time.get_ticks_usec()
		var scene: Resource = load(sharp)
		held.append(scene)
		print("SPLIT %s load %.1f ms" % [sharp.get_file(), since(at)])
		for again: int in 2:
			at = Time.get_ticks_usec()
			var stood: Node = (scene as PackedScene).instantiate()
			print("SPLIT instantiate %.1f ms" % since(at))
			stood.free()
			var doll: EquipmentDoll = EquipmentDoll.new(SessionReaders.bare_classifier())
			root.add_child(doll)
			doll.show_items(worn)
			at = Time.get_ticks_usec()
			doll.set_body(body)
			print("SPLIT body with its file in memory %.1f ms" % since(at))
			await process_frame
			doll.free()
	quit()
