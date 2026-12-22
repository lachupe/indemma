class_name LandRock
extends RefCounted

static var _rock: Image = null
static var _corner := Vector2i.ZERO

static func hold(inputs: LandInputsFile) -> void:
	_rock = inputs.region_rock() if inputs != null else null
	_corner = Vector2i(inputs.west, inputs.north) if inputs != null else Vector2i.ZERO

static func held_at(cell: Vector3i) -> Color:
	var at := Vector2i(cell.x - _corner.x, _corner.y - cell.y)
	if _rock == null or not Rect2i(Vector2i.ZERO, _rock.get_size()).has_point(at):
		return Color.TRANSPARENT
	return Color(_rock.get_pixelv(at), 1.0)

static func under(view: MapRoomView) -> Color:
	var catalogue: MapCatalogue = view._catalogue
	if catalogue == null or catalogue.layout == null or view.in_rock() or catalogue.layout.space_of(view.id) != MapLayout.WORLD:
		return Color.TRANSPARENT
	return held_at(view.cell())

static func lit(rock: Color, tone: Color) -> Color:
	var cliff: Color = NatureKit.ROCK_TONES["cliff"]
	var full: float = RoomCliffs.CLIFF_LIGHT_MOST / RoomCliffs.CLIFF_SHADE_MEAN
	return Color(rock.r * full * tone.r / cliff.r, rock.g * full * tone.g / cliff.g, rock.b * full * tone.b / cliff.b)

static func material(view: MapRoomView, tone: Color, country: bool, family: String = "") -> ShaderMaterial:
	var said: Color = tone * family_tone(family)
	var rock: Color = under(view)
	if rock.a > 0.0:
		return Palette.shade(null, lit(rock, said), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)
	return Palette.shade(Palette.flat("dirt"), (Palette.COUNTRY if country else view.kit_tint) * said,
		Palette.SATURATION if country else view.kit_saturation)

static func family_tone(family: String) -> Color:
	match family:
		"chalk":
			var cliff: Color = NatureKit.ROCK_TONES["cliff"]
			return Color(SeaCliffs.CHALK_TONE.r / cliff.r, SeaCliffs.CHALK_TONE.g / cliff.g, SeaCliffs.CHALK_TONE.b / cliff.b)
		"clay", "bank":
			return FaceDressing.TONES["clay"]
		"sandstone":
			return FaceDressing.TONES["sandstone"]
	return Color.WHITE

static func family_of(view: MapRoomView, points: PackedVector3Array) -> String:
	var catalogue: MapCatalogue = view._catalogue
	if catalogue == null or catalogue.layout == null or points.is_empty():
		return ""
	var side: int = side_of((points[0] + points[points.size() - 1]) * 0.5)
	return str(FaceDressing.face_of(catalogue.layout.story, view.id, side).get("family", ""))

static func side_of(at: Vector3) -> int:
	var best: int = 0
	for side: int in range(1, FaceInput.NORMALS.size()):
		if FaceInput.NORMALS[side].dot(at) > FaceInput.NORMALS[best].dot(at):
			best = side
	return best
