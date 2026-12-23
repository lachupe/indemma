# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	if not NatureKit.available():
		skip("the nature kit is not installed")
		end_test(0)
		return
	var kept: PackedStringArray = ModelPreload.listed()
	var held: Array[Resource] = []
	for name: String in SmialModel.models():
		var path: String = str(TypedRead.dict_of(SmialModel.models()[name]).get("path", ""))
		if not ResourceLoader.exists(path):
			continue
		check(path in kept, "Loading keeps the house model %s in memory, and what was read of it with it" % name)
		held.append(load(ModelTextures.resolve(path)))
	PropPrefabs.choose(true)
	var prefabs: PropPrefabs = PropPrefabs.held()
	var kinds: Dictionary = PropNames.kind_rows()
	var ahead := PropsAhead.new()
	for kind: String in kinds:
		var looks: Array[String] = [""]
		ahead.want(kind, TypedRead.dict_of(kinds[kind]), looks)
	ahead.gather()
	check(ahead.planning(), "the kind table names props to make in Loading")
	check(ahead.prepare_some(-1), "Loading makes them all")
	check(prefabs.tops_made > 100 and prefabs.tops_late == 0, "Loading reads the flat heights of the props' shapes: %d, %d of them late" % [
		prefabs.tops_made, prefabs.tops_late])
	var late: Array[String] = []
	var stood: int = 0
	for kind: String in kinds:
		var spec: Dictionary = TypedRead.dict_of(kinds[kind])
		var looks: Array[String] = [""]
		for look: String in TypedRead.dict_of(spec.get("appearances", {})):
			looks.append(look)
		for look: String in looks:
			for spot: int in range(PropPrefabs.VARIETIES):
				var before: int = prefabs.tops_late
				var group := Node3D.new()
				root.add_child(group)
				MapProps.place(group, spec, look, {"position": Vector3(spot, 0.0, 0.0), "yaw": 0.0}, null)
				stood += 1
				if prefabs.tops_late > before:
					late.append("%s:%s %d" % [kind, look, prefabs.tops_late - before])
				group.free()
	check(stood > 100, "every kind stood in every look: %d" % stood)
	check(late.is_empty(), "no prop's flat heights are read when it is first placed: %d of %d were: %s" % [late.size(), stood, late.slice(0, 12)])
	PropPrefabs.choose(false)
	end_test(1 if failed else 0)
