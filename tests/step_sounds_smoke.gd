# tier: fast
extends "res://tests/combat_smoke.gd"

var PATH: String = test_path("step-sounds-smoke.cfg")

func run() -> void:
	var engine := SoundEngine.new(SoundSettings.new(PATH, false), true)
	root.add_child(engine)
	engine.shots = ShotVoices.new(engine)
	engine.add_child(engine.shots)
	engine.shots.set_process(false)
	var steps := StepSounds.new(engine.shots, null)
	engine.add_child(steps)
	steps.set_process(false)
	cadence_checks()
	ground_checks(steps)
	shot_checks(steps)
	stride_checks()
	print("step sounds smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func cadence_checks() -> void:
	check(StepSounds.contacts(-1.0, 0.0, 2) == 1, "a walk lands its first foot as it starts: the clip starts on a contact (FIX.1116)")
	check(StepSounds.contacts(-1.0, 0.6, 2) == 2, "a walk first seen past its middle has landed both feet")
	var leg: PackedFloat32Array = [-1.0, 0.0, 0.04, 0.08, 0.13, 0.17, 0.22, 0.26, -1.0]
	var heard: int = 0
	for at: int in range(1, leg.size()):
		heard += StepSounds.contacts(leg[at - 1], leg[at], 2)
	check(heard == 1, "a move of one room, shorter than half a stride, sounds one step (FIX.1116: it sounded none): %d" % heard)
	check(StepSounds.contacts(0.2, 0.3, 2) == 0, "nothing between two foot contacts")
	check(StepSounds.contacts(0.45, 0.55, 2) == 1, "one step as the cycle passes its middle")
	check(StepSounds.contacts(0.95, 0.05, 2) == 1, "and one as it wraps")
	check(StepSounds.contacts(0.2, 0.8, 4) == 3, "four hooves beat four times a cycle")
	check(StepSounds.contacts(0.3, -1.0, 2) == 0, "a walk that ends makes none")

func ground_checks(steps: StepSounds) -> void:
	for terrain: String in steps.grounds:
		var ground: String = steps.ground_of(terrain)
		var id: String = steps.sounds.heard_on(StepSounds.step_event(StepSounds.FOOT, ground, false))
		check(not id.is_empty() and id != "step.foot" and not steps.sounds.playable(id).is_empty(),
			"the terrain %s has its own step: %s" % [terrain, id])
		check(not steps.sounds.playable(steps.sounds.heard_on(StepSounds.step_event(StepSounds.HOOF, ground, false))).is_empty(),
			"and a hoof sounds on it")
	check(steps.sounds.heard_on(StepSounds.step_event(StepSounds.FOOT, steps.ground_of("NOWHERE"), false)) == "step.foot",
		"an unknown terrain has the plain step")
	check(steps.sounds.heard_on(StepSounds.step_event(StepSounds.FOOT, "grass", true)) == "step.swim", "a swimmer sounds strokes whatever the ground")
	check(steps.sounds.heard_on(StepSounds.step_event(StepSounds.HOOF, steps.ground_of("SHALLOW"), false)) == "step.wade",
		"a mount in the shallows wades")

func shot_checks(steps: StepSounds) -> void:
	var own: ShotVoices.Shot = steps.step_shot(StepSounds.FOOT, "FIELD", false, "walk", true, false, 0)
	var other: ShotVoices.Shot = steps.step_shot(StepSounds.FOOT, "FIELD", false, "walk", false, false, 0)
	check(own != null and own.id == "step.foot.grass" and own.gain_db == 0.0, "your step on a field is grass")
	check(other != null and other.gain_db == StepSounds.OTHERS_DB and other.rank < own.rank, "another's is quieter and gives way first")
	check(steps.step_shot(StepSounds.FOOT, "FIELD", false, "walk", true, true, 0) == null, "sneaking is silent")
	check(steps.step_shot(StepSounds.FOOT, "FIELD", false, "walk", false, false, StepSounds.BUSY + 1) == null,
		"others' steps drop while much else sounds")
	check(steps.step_shot(StepSounds.FOOT, "FIELD", false, "walk", true, false, StepSounds.BUSY + 1) != null, "your own never")
	var jog: ShotVoices.Shot = steps.step_shot(StepSounds.FOOT, "CITY", false, "jog", true, false, 0)
	check(jog.gain_db > own.gain_db, "a jog lands harder than a walk")

func stride_checks() -> void:
	var figure := EntityView.new()
	root.add_child(figure)
	check(figure.stride() == -1.0, "a figure that stands has no stride")
	figure.queue_free()
