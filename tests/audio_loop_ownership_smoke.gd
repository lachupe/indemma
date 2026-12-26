# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	var settings := SoundSettings.new(test_path("loop-ownership.cfg"), false)
	var engine := SoundEngine.new(settings, true)
	var sounds := SoundCatalogue.new({
		"pt.loop": {"files": ["shared.wav"], "loop": true},
		"pt.once": {"files": ["shared.wav"], "loop": false},
	})
	var points := PointSounds.new(engine, Contexts.new(), sounds, {"points": {}})
	var shared := AudioStreamWAV.new()
	var bytes := PackedByteArray()
	bytes.resize(4096)
	shared.data = bytes
	var repeat: PointSounds.Voice = points.loops[0]
	var single: PointSounds.Voice = points.calls[0]
	repeat.sound = "pt.loop"
	single.sound = "pt.once"
	for voice: PointSounds.Voice in [repeat, single]:
		voice.ticket = engine.request(voice.sound, "shared.wav", points.arrived.bind(voice))
		voice.ticket.finish(shared)
	var loop := repeat.ticket.stream as AudioStreamWAV
	check(loop != shared and loop.loop_mode == AudioStreamWAV.LOOP_FORWARD, "loop survives a second arrival")
	check(loop.loop_end > loop.loop_begin, "a loop spans the recording")
	check(single.ticket.stream == shared and shared.loop_mode == AudioStreamWAV.LOOP_DISABLED, "one-shot keeps its original source")
	var once := SoundEngine.for_playback(loop, false) as AudioStreamWAV
	check(once.loop_mode == AudioStreamWAV.LOOP_DISABLED and loop.loop_mode == AudioStreamWAV.LOOP_FORWARD, "one-shot leaves a loop intact")
	var ogg := AudioStreamOggVorbis.new()
	var mp3 := AudioStreamMP3.new()
	check((SoundEngine.for_playback(ogg, true) as AudioStreamOggVorbis).loop and not ogg.loop, "Ogg loop is local")
	check((SoundEngine.for_playback(mp3, true) as AudioStreamMP3).loop and not mp3.loop, "MP3 loop is local")
	points.free()
	engine.free()
	print("audio_loop_ownership_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
