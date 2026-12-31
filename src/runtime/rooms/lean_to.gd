class_name LeanTo
extends RefCounted
const LapSpy_lean_to = preload("res://tools/lap_spy.gd")

# A shelter of trunks as the way into a place (the forest way-in's variant "lean_to", LayoutPlacement.forest_variant(): a place
# entered from a wood whose rooms' names say a shelter, a lean-to, a wigwam). MAPEDIT.639/640, the user, 2026-11-14, at the Crude
# Shelter 118148: "You placed a 2 storey building where a "shelter of leaning trunks" was expected"; its front room 118143 Dense
# Forest: "dozens of slim, downed trunks are organised in a wide circle with their tops leaning against each other and forming a
# primitive shelter". Drawn by PortalIcon in its own frame (the footprint's middle at the origin, the front room towards -Z), from
# its logs: TRUNKS slim trunks from a ring on the ground up to a point over its middle, crossing there, a gap and the dark of the
# way in towards the front room.

## How many trunks, the ring's radius and the point's height (room units, at the thicket's full scale).
const TRUNKS: int = 18
const RADIUS: float = 2.3
const HIGH: float = 3.4
## Half the gap's angle at the front, in radians.
const GAP: float = 0.42

## Draws the lean-to into `icon` on a footprint `across` by `deep` units, in the colours `look` gives (PortalIcon.build()).
static func build(icon: PortalIcon, across: float, deep: float, look: Dictionary) -> void:
	LapSpy_lean_to.lap("lean_to:21")
	var tint: Color = look.get("tint", Palette.COUNTRY)
	LapSpy_lean_to.lap("lean_to:22")
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	LapSpy_lean_to.lap("lean_to:23")
	var bark: Color = tint * PortalIcon.BARK
	# Scaled as the thicket is (PortalIcon.build_thicket()).
	LapSpy_lean_to.lap("lean_to:25")
	var k: float = clampf(minf(across, deep) / PortalIcon.THICKET_FULL, 0.4, 1.0)
	LapSpy_lean_to.lap("lean_to:26")
	var radius: float = RADIUS * k
	LapSpy_lean_to.lap("lean_to:27")
	var apex := Vector3(0.0, HIGH * k, 0.0)
	# Seeded by the space's stored number, as every look a space seeds.
	LapSpy_lean_to.lap("lean_to:29")
	var grain: float = float(posmod(icon.look_seed().hash(), 997))
	LapSpy_lean_to.lap("lean_to:30")
	for i: int in range(TRUNKS):
		LapSpy_lean_to.lap("lean_to:31")
		var turn: float = -PI * 0.5 + GAP + (TAU - 2.0 * GAP) * float(i) / float(TRUNKS - 1)
		LapSpy_lean_to.lap("lean_to:32")
		var wander: float = 1.0 + 0.08 * sin(grain * 0.41 + i * 2.7)
		LapSpy_lean_to.lap("lean_to:33")
		var foot := Vector3(cos(turn) * radius * wander, 0.0, sin(turn) * radius * wander)
		# Each top a little past the point and off it, so that the tops cross as leaning trunks do.
		LapSpy_lean_to.lap("lean_to:35")
		var top: Vector3 = apex + Vector3(-cos(turn), 0.0, -sin(turn)) * 0.35 * k + Vector3(0.0, 0.15 * sin(grain + i * 1.3) * k, 0.0)
		LapSpy_lean_to.lap("lean_to:36")
		var span: Vector3 = top - foot
		LapSpy_lean_to.lap("lean_to:37")
		var level: float = Vector2(span.x, span.z).length()
		LapSpy_lean_to.lap("lean_to:38")
		var shape: Basis = Basis(Vector3.UP, atan2(-span.z, span.x)) * Basis(Vector3.BACK, atan2(span.y, level))
		LapSpy_lean_to.lap("lean_to:39")
		icon.add_log(foot + span * 0.5, span.length(), (0.2 + 0.05 * absf(sin(grain * 0.3 + i * 1.7))) * k, shape, bark, saturation, "Trunk")
	# The dark of the way in, low behind the gap.
	LapSpy_lean_to.lap("lean_to:41")
	var hole := ShapeLibrary.make_sphere(0.5, 1.0, 18, 9, true)
	LapSpy_lean_to.lap("lean_to:42")
	icon.add_piece(hole, Transform3D(Basis.from_scale(Vector3(1.5 * k, 3.0 * k, 1.2 * k)), Vector3(0.0, 0.0, -radius * 0.55)),
		OpeningDark.volume(hole, Vector3.BACK, bark), "Opening")
