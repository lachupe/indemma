class_name HighlightPulse
extends RichTextEffect

# The glow of a level-2 Highlight's Log line (FEAT.43; HighlightStyle): `[hlpulse at=MS color=#rrggbb]...[/hlpulse]`
# brightens the text toward its colour lightened, PULSES times over SECONDS from `at` (Time.get_ticks_msec()), fading
# out, then leaves it as it is. Timed by the clock, not the label's own: a label written whole again (a tab switched)
# does not glow the old lines once more.

const SECONDS: float = 2.4
const PULSES: float = 3.0
## How far the glow goes at its height.
const STRENGTH: float = 0.75

var bbcode: String = "hlpulse"

func _process_custom_fx(fx: CharFXTransform) -> bool:
	var at: float = float(fx.env.get("at", 0))
	var age: float = (float(Time.get_ticks_msec()) - at) / 1000.0
	if age < 0.0 or age > SECONDS:
		return true
	fx.color = glowing(fx.color, colour_of(fx.env.get("color", "")), age)
	return true

## `base` at `age` seconds into the pulse of `colour`.
static func glowing(base: Color, colour: Color, age: float) -> Color:
	var wave: float = 0.5 - 0.5 * cos(age / SECONDS * PULSES * TAU)
	var amount: float = wave * (1.0 - age / SECONDS) * STRENGTH
	var glow: Color = colour.lightened(0.45)
	glow.a = base.a
	return base.lerp(glow, amount)

static func colour_of(value: Variant) -> Color:
	if value is Color:
		return value
	return Color.from_string(str(value), Color(0.95, 0.9, 0.75))
