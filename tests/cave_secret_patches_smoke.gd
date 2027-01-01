# tier: fast
extends "res://tests/test_support.gd"
## Which patches of a cave's hidden ways the shell draws (CaveSecretDraw.drawn()), as the bake counts them (bake/cave_shell/secrets.py drawn()),
## and which of its materials are cut open where a patch stands (CaveShellDraw.set_secret_cuts()), those made after the cuts were set too.

const ROWS: Dictionary = {
	"1:east": {"storey": 0, "other": "2", "back": "west", "end": [1.0, 0.0, 1.0, 2.0, 0.0, 3.0]},
	"1:up": {"storey": 0, "other": "9"},
	"1:down": {"storey": 0, "other": "8"},
	"1:east+1:up": {"storey": 0, "ways": ["1:east", "1:up"]},
	"1:east+1:down": {"storey": 0, "ways": ["1:east", "1:down"]},
	"1:up+1:down": {"storey": 0, "ways": ["1:up", "1:down"]},
	"1:east+1:up+1:down": {"storey": 0, "ways": ["1:east", "1:up", "1:down"]},
	"2:west": {"storey": 0, "other": "1", "back": "east"},
}

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func shown(known: Array) -> Array:
	var got: Array = CaveSecretDraw.drawn(ROWS, func(way: String) -> bool: return known.has(way))
	got.sort()
	return got

func run() -> void:
	check(shown([]).is_empty(), "No patch shows before a way is known")
	check(shown(["1:up"]) == ["1:up"], "One known way shows its own patch")
	check(shown(["1:east", "1:up", "2:west"]) == ["1:east+1:up", "2:west"], "Two ways of a room show their joint patch in place of their own")
	check(shown(["1:east", "1:up", "1:down"]) == ["1:east+1:up+1:down"], "and three theirs")
	check(CaveSecretDraw.ends_of(ROWS, "1:east+1:up") == [["2:west", ROWS["1:east"]["end"]]], "A joint patch keeps the dark back of its level way")
	check(CaveSecretDraw.ends_of(ROWS, "1:up").is_empty(), "A way up has none")
	var built: Array = ["1:up"]
	var ready := func(key: String) -> bool: return built.has(key)
	check(CaveSecretDraw.standing_for(ROWS, "1:east", ready).is_empty(), "A way whose patch is not built yet shows nothing")
	check(CaveSecretDraw.standing_for(ROWS, "1:east+1:up", ready) == ["1:up"], "The way already open stays open while the joint patch loads")
	built.assign(["1:up", "1:east", "1:down", "1:east+1:up", "2:west"])
	check(CaveSecretDraw.standing_for(ROWS, "1:east+1:up+1:down", ready) == ["1:east+1:up", "1:down"], "and so do two that have a joint one")
	built.append("1:east+1:up+1:down")
	check(CaveSecretDraw.standing_for(ROWS, "1:east+1:up+1:down", ready) == ["1:east+1:up+1:down"], "The joint patch takes their place once it is built")
	late_materials()
	lip_waits()
	print("cave_secret_patches_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func count_of(material: Material) -> int:
	var held: Variant = (material as ShaderMaterial).get_shader_parameter("secret_cut_count")
	return 0 if held == null else int(held)

func rocks(shell: CaveShellDraw, colour: String) -> Array:
	var out: Array = []
	for batch: int in [CaveShellMeshes.FLOOR, CaveShellMeshes.TOP, CaveShellMeshes.BED, CaveShellMeshes.END, -1]:
		out.append(shell.material_for(batch, colour))
	return out

func late_materials() -> void:
	var shell := CaveShellDraw.new()
	var early: Array = rocks(shell, "808080")
	var cuts := PackedVector4Array([Vector4(1.0, 2.0, 3.0, 4.0), Vector4(5.0, 6.0, 7.0, 8.0)])
	shell.set_secret_cuts(cuts, PackedFloat32Array([0.0, 1.0]))
	var late: Array = rocks(shell, "a09080")
	check(early.map(count_of) == [2, 2, 2, 2, 2], "Every rock material made before the cuts has them: %s" % [early.map(count_of)])
	check(late.map(count_of) == [2, 2, 2, 2, 2], "Every rock material made after the cuts has them: %s" % [late.map(count_of)])
	for material: ShaderMaterial in late:
		var held: Variant = material.get_shader_parameter("secret_cuts")
		check(held != null and held[0] == cuts[0] and held[1] == cuts[1], "A late material is cut where the early ones are")
	var patch: Array = rocks(shell, "808080" + CaveShellDraw.UNCUT)
	check(patch.map(count_of) == [0, 0, 0, 0, 0], "A patch's own materials are never cut: %s" % [patch.map(count_of)])
	shell.set_secret_cuts(PackedVector4Array(), PackedFloat32Array())
	check(early.map(count_of) == [0, 0, 0, 0, 0] and late.map(count_of) == [0, 0, 0, 0, 0], "Cleared cuts clear")
	check(rocks(shell, "606060").map(count_of) == [0, 0, 0, 0, 0], "and a material made after they cleared has none")
	shell.free()

func lip_waits() -> void:
	var map: MapCatalogue = made_up_catalogue({"1": {"exits": {"down": "2"}}, "2": {"cell": Vector3i(0, 0, -1), "exits": {"up": "1"}}})
	var hidden: Dictionary = {"secret": true, "seamless": false, "delayed": false, "label": ""}
	BakedFixture.edge_rows(map, {"exit_doors": {"2:up": hidden}})
	var file := TileStore.new()
	file.frames["space:a"] = {"secrets": {"1:down": {"storey": 1, "other": "2", "lip": "2:up"}}}
	file.frame_of["1"] = "space:a"
	file.frame_of["2"] = "space:a"
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	check(CaveSecretFaces.known(map, "1:down") and not CaveSecretFaces.known(map, "2:up"), "The way is plain from above and unfound from below")
	policy.visit("2")
	check(not CaveSecretFaces.opened(map, file, "1:down"), "Nothing opens for a character who has only been below")
	policy.visit("1")
	check(CaveSecretFaces.opened(map, file, "1:down"), "It opens once the character has been above")
	policy.configure(map, {}, true)
	policy.visit("2")
	policy.learn("2", "up")
	check(CaveSecretFaces.opened(map, file, "1:down"), "It opens once the way is found from below")
	policy.configure(map, {}, false)
	check(CaveSecretFaces.opened(map, file, "1:down"), "With Discovery off it is open")
