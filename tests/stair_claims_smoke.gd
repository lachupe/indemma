# tier: fast
extends "res://tests/test_support.gd"

const CUT: float = 3.0

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var plain: ShaderMaterial = Palette.shade(null, Color(0.42, 0.33, 0.25), 1.0, 0.0, Palette.DETAIL_NONE)
	way_then_cut(plain)
	cut_then_way(plain)
	deck_and_way(plain)
	remeshed(plain)
	freed(plain)
	print("stair_claims_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func stair_of(parent: Node, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.material = material
	var stair := MeshInstance3D.new()
	stair.mesh = mesh
	stair.add_to_group(PieceSurfaces.STAIR_MODELS)
	parent.add_child(stair)
	return stair

func wears(stair: MeshInstance3D, material: Material, said: String) -> void:
	check(stair.get_surface_override_material(0) == material, said)

func way_then_cut(plain: ShaderMaterial) -> void:
	var holder := Node3D.new()
	var stair: MeshInstance3D = stair_of(holder, plain)
	WallFade.fade_stair(stair, true)
	PieceSurfaces.claim(stair, PieceSurfaces.CUT_AT, CUT)
	wears(stair, Palette.cut_fade(PieceSurfaces.translucent_copy(plain), CUT), "In the way and then cut, the stair is see-through and cut")
	WallFade.fade_stair(stair, false)
	wears(stair, Palette.cut(plain, CUT), "Out of the way first, the cut stays")
	PieceSurfaces.clear_storey_cut(stair)
	wears(stair, null, "Then the cut leaves and the stair is as built")
	holder.free()

func cut_then_way(plain: ShaderMaterial) -> void:
	var holder := Node3D.new()
	var stair: MeshInstance3D = stair_of(holder, plain)
	PieceSurfaces.claim(stair, PieceSurfaces.CUT_AT, CUT)
	WallFade.fade_stair(stair, true)
	wears(stair, Palette.cut_fade(PieceSurfaces.translucent_copy(plain), CUT), "Cut and then in the way, the stair is see-through and cut")
	PieceSurfaces.clear_storey_cut(stair)
	wears(stair, PieceSurfaces.translucent_copy(plain), "The cut leaves first, the stair stays see-through")
	WallFade.fade_stair(stair, false)
	wears(stair, null, "Then out of the way, it is as built")
	holder.free()

func deck_and_way(plain: ShaderMaterial) -> void:
	var deck: ShaderMaterial = Palette.faded(plain, WallFade.DECK_OPACITY)
	for way_first: bool in [true, false]:
		var holder := Node3D.new()
		var stair: MeshInstance3D = stair_of(holder, plain)
		if way_first:
			WallFade.fade_stair(stair, true)
			WallFade.fade_all(holder, true)
		else:
			WallFade.fade_all(holder, true)
			WallFade.fade_stair(stair, true)
		wears(stair, deck, "Under a deck and in the way, the deck's opacity shows (way first %s)" % way_first)
		if way_first:
			WallFade.fade_stair(stair, false)
			wears(stair, deck, "Out of the way first, the deck's fade stays")
			WallFade.fade_all(holder, false)
		else:
			WallFade.fade_all(holder, false)
			wears(stair, PieceSurfaces.translucent_copy(plain), "The deck's fade leaves first, the way's stays")
			WallFade.fade_stair(stair, false)
		wears(stair, null, "Both gone, the stair is as built (way first %s)" % way_first)
		holder.free()

func remeshed(plain: ShaderMaterial) -> void:
	var holder := Node3D.new()
	var stair: MeshInstance3D = stair_of(holder, plain)
	var other: ShaderMaterial = Palette.shade(null, Color(0.7, 0.62, 0.5), 1.0, 0.0, Palette.DETAIL_NONE)
	WallFade.fade_stair(stair, true)
	var mesh := BoxMesh.new()
	mesh.material = other
	stair.mesh = mesh
	WallFade.fade_stair(stair, true)
	wears(stair, PieceSurfaces.translucent_copy(other), "Re-meshed while faded, the new mesh fades")
	WallFade.fade_stair(stair, false)
	wears(stair, null, "And comes back as built, nothing of the old mesh kept")
	holder.free()

func freed(plain: ShaderMaterial) -> void:
	var holder := Node3D.new()
	var stair: MeshInstance3D = stair_of(holder, plain)
	WallFade.fade_stair(stair, true)
	WallFade.fade_all(holder, true)
	stair.free()
	WallFade.fade_all(holder, false)
	var next: MeshInstance3D = stair_of(holder, plain)
	wears(next, null, "A stair freed while faded leaves nothing on the next one")
	holder.free()
