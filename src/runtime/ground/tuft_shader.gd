## The tufts' own shader (TODO FIX.2): the palette's opaque shader with a few lines at the top of its vertex() that
## sink each tuft by its distance from the focus and from the camera (SurroundCover draws the tufts with it; MapLighting
## warms it). Split out of InstanceSurround (R6).
class_name TuftShader
extends RefCounted

static var _tuft_shader: Shader
static var _tuft_shader_tried: bool = false
const PALETTE_INCLUDE: String = "res://src/runtime/world/shaders/palette.gdshaderinc"

## The palette's opaque shader (Palette.SHADER) with its include written out and a few lines at the top of
## its vertex(): each tuft, by a share of its own drawn from where it stands, sinks into the ground between
## TUFT_NEAR and TUFT_FAR from the focus and between TUFT_EYE_NEAR and TUFT_EYE_FAR from the camera. Made
## from the palette's code, so that it keeps to how the palette draws as that changes, as wedge_shader()
## does (an include of its own by a res:// path, as of ground_cover.gdshaderinc, resolves as well in the code written
## out; a relative one would not); if the code no longer has the one include and the one vertex() it expects, null, and the tufts
## take the palette's own material and end where the batches end.
static func tuft_shader() -> Shader:
	if _tuft_shader_tried:
		return _tuft_shader
	_tuft_shader_tried = true
	var line: String = '#include "%s"' % PALETTE_INCLUDE
	var include := load(PALETTE_INCLUDE) as ShaderInclude
	var source: String = Palette.SHADER.code
	if include == null or source.count(line) != 1 or include.code.count("void vertex() {") != 1 \
			or include.code.count("#include") != include.code.count('#include "res://'):
		push_warning("InstanceSurround: the palette's shader is not as expected; the tufts do not fade")
		return null
	var sink: String = """uniform vec3 tuft_focus = vec3(0.0);
uniform vec4 tuft_reach = vec4(26.0, 42.0, 6.0, 0.0);
uniform vec2 tuft_eye = vec2(130.0, 170.0);
void vertex() {
	// TuftShader.tuft_shader(): each tuft sinks at a distance of its own, so the cover thins out.
	vec3 tuft_at = MODEL_MATRIX[3].xyz;
	vec3 tuft_hash = fract(tuft_at.xzx * 0.1031);
	tuft_hash += dot(tuft_hash, tuft_hash.yzx + 33.33);
	float tuft_share = fract((tuft_hash.x + tuft_hash.y) * tuft_hash.z);
	float tuft_out = mix(tuft_reach.x, tuft_reach.y, tuft_share);
	float tuft_keep = 1.0 - smoothstep(tuft_out - tuft_reach.z * 0.5, tuft_out + tuft_reach.z * 0.5,
		distance(tuft_at.xz, tuft_focus.xz));
	float tuft_eye_out = mix(tuft_eye.x, tuft_eye.y, tuft_share);
	tuft_keep *= 1.0 - smoothstep(tuft_eye_out - 8.0, tuft_eye_out + 8.0, distance(tuft_at, INV_VIEW_MATRIX[3].xyz));
	VERTEX *= tuft_keep;"""
	var shader := Shader.new()
	shader.code = source.replace(line, include.code.replace("void vertex() {", sink))
	_tuft_shader = shader
	return shader
