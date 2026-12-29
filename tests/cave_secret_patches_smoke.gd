# tier: fast
extends "res://tests/test_support.gd"
## Which patches of a cave's hidden ways the shell draws (CaveSecretFaces.drawn()), as the bake counts them (bake/cave_shell/secrets.py drawn()).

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
	var got: Array = CaveSecretFaces.drawn(ROWS, func(way: String) -> bool: return known.has(way))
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
	print("cave_secret_patches_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
