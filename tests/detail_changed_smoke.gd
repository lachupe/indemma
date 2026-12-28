# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

func check_pending() -> void:
	var land := preload("res://src/runtime/world/world_terrain.gd").new()
	land.surface = preload("res://src/shared/map/world_surface.gd").new()
	land.surface.loaded = true
	land.materials.append(ShaderMaterial.new())
	var horizon := MapHorizon.new()
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "one", Vector3i.ZERO, "FIELD", {})
	horizon.hidden_ids["one"] = true
	var textures: GroundTextures = land.textures
	var budget := FrameBudget.new()
	budget.begin_frame(FrameBudget.Mode.FILLING)
	budget.spent(&"full", budget.cap())
	textures.prepare_detail(horizon, map.layout, budget)
	check(textures.detail_bytes.is_empty(), "a full budget defers the first mask")
	textures.prepare_detail(horizon, map.layout)
	check(textures.detail_bytes.count(255) > 0, "the current patch publishes only after completion")
	var first: PackedByteArray = textures.detail_bytes
	horizon.detail_revision += 1
	textures.prepare_detail(horizon, map.layout, null, 0)
	check(textures.detail_bytes == first, "expiry keeps the published patch")
	horizon.hidden_ids.clear()
	horizon.detail_revision += 1
	textures.prepare_detail(horizon, map.layout)
	check(textures.detail_bytes.count(255) == 0, "a changed horizon cancels stale work")
	horizon.free()
	land.free()

func run() -> void:
	check_pending()
	end_test(0)
