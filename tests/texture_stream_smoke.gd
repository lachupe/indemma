# tier: fast
extends "res://tests/test_support.gd"

const Stream = preload("res://src/runtime/render/texture_stream.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var source := Image.create_empty(2048, 1024, true, Image.FORMAT_RGBA8)
	var stream := Stream.new()
	for tier: String in ["minimum", "low", "medium", "high"]:
		stream.quality = tier
		var picture: ImageTexture = stream.create_picture(source, false)
		var data: Stream.Detail = picture.get_meta(Stream.DETAIL)
		check(data.small.get_width() == Stream.BASES[tier], "the fallback follows %s" % tier)
		check(data.near.get_width() == (2048 if tier == "high" else Stream.LIMITS[tier]), "the nearby mip follows %s" % tier)
		check(data.near.get_height() * 2 == data.near.get_width(), "mip aspect")
	stream.quality = "minimum"
	var actor: ImageTexture = stream.create_picture(source, true)
	var house: ImageTexture = stream.create_picture(source, false)
	var character: Stream.Detail = actor.get_meta(Stream.DETAIL)
	var scenery: Stream.Detail = house.get_meta(Stream.DETAIL)
	check(character.near.get_width() == 2048 and not character.promoted, "Medium characters start with a small resident image")
	stream.request(house, 10)
	stream.request(actor, 10)
	stream.advance(10, Stream.TARGET)
	check(not character.promoted and not scenery.promoted, "no promotion without temporary space")
	stream.advance(11, 0)
	check(character.promoted and not scenery.promoted and stream.upgrades == 1, "one upload, visible character first")
	stream.advance(12, 0)
	check(scenery.promoted and stream.upgrades == 2, "nearby scenery follows")
	stream.request(actor, 5000)
	stream.advance(5000, Stream.TARGET)
	check(character.promoted and not scenery.promoted, "return unused scenery to its small mip before characters")
	stream.advance(10000, 0)
	check(not character.promoted and stream.downgrades == 2, "unseen character yields memory")
	stream.request(actor, 10001)
	stream.advance(10001, 0)
	check(character.promoted and actor.get_size() == Vector2(source.get_size()), "return from the CPU image with the same layout")
	stream.stop(self)
	end_test()
