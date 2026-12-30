class_name CaveLight
extends RefCounted

const FigureSize = preload("res://src/runtime/core/figure_size.gd")

## One record of the dark under rock and under a roof (FIX.796 step 1): what stands behind the rooms, the haze the far walls fade into,
## the void down a shaft, a ceiling lost in darkness, the deep of a way in (OpeningDark), the share of the light the water's own
## bright terms take (light_share()), and the carried light's strength and reach there. Every one of these reads here;
## none is a free number of its own drawer.
##
## Why: the backdrop under rock was a constant (0.14, 0.13, 0.12), tuned in October when the lit cave walls came out at about 0.18 on
## screen. The caves since became the shell's dark rock, its 0.012 dark sheets and a lantern pool; the constant stayed, and it was the
## brightest large area of every cave picture (MAPEDIT.1251 at 97368, REQ-64 at 61: "some light still comes in in the far distance";
## the grey behind MAPEDIT.1257, 1261, REQ-33, REQ-69). The fog by depth paints far rock towards that colour, so a dark far wall was
## drawn lighter with distance and the band kept its distance from the eye. Now the backdrop is derived (derived(), held to it by
## lighting_smoke) from the darkest rock the shell is drawn in, lit by the underground fill alone (what MapLighting.flat_light()
## reads of the environment), and is a share under it: fog under rock only ever darkens (tests/lighting_smoke.gd, "dark:").

## The darkest rock a cave shell is drawn in: a frame's `rock` (data/cave_shell_pilot.json; the shell's default, TileStore.look_of(),
## is 6a6058, lighter). A frame given darker rock lowers this with it.
const DARKEST_ROCK: Color = Color(0.31, 0.29, 0.278)
## The fill under rock (MapLighting.SKIES' UNDERGROUND `ambient` and `ambient_color`): the only light the far rock has, the carried
## light and the room lamps reaching the near rooms only.
const FILL: float = 0.55
const FILL_COLOR: Color = Color(0.47, 0.48, 0.52)
## How much of the darkest lit rock's tone the backdrop and the haze are: a share under it, so that nothing behind a room or far down a
## hall is lighter than the rock in front of it (the ticket's DARKEST_LIT * 0.5).
const BACKDROP_SHARE: float = 0.5
## The void down a shaft (MapLighting.over_void), against the backdrop: darker, so each level down is darker than the one over it
## (it was 0.03 against the old 0.14; now about 0.03 against 0.043).
const VOID_SHARE: float = 0.7
const UNSEEN_SHARE: float = 0.28
const LANTERN: float = 2.6
const LANTERN_POOL: float = 3.0
const LANTERN_HANG: float = 2.0
const LANTERN_POOL_SHARE: float = 0.3125
const LANTERN_FALLOFF: float = log(1.0 / LANTERN_POOL_SHARE) / log(sqrt(pow(LANTERN_POOL * FigureSize.MANNEQUIN_HEIGHT, 2.0) + LANTERN_HANG * LANTERN_HANG) / LANTERN_HANG) - 1.0

## What is behind the rooms under rock and under a roof, and the haze the far walls fade into: derived(BACKDROP_SHARE).
const BACKDROP: Color = Color(0.0433, 0.0407, 0.0432)
## The void down a shaft seen from over it: derived(BACKDROP_SHARE * VOID_SHARE).
const VOID: Color = Color(0.0303, 0.0285, 0.0303)
const UNSEEN: Color = Color(0.0121, 0.0114, 0.0121)
const FADE: Color = Color(0.03, 0.028, 0.026)

static func lost_ceiling() -> StandardMaterial3D:
	return MaterialLibrary.standard(UNSEEN, 1.0, MaterialLibrary.UNSHADED | MaterialLibrary.CULL_OFF | MaterialLibrary.NO_FOG)

static func lose_face(rock: ShaderMaterial) -> void:
	rock.set_shader_parameter("lost_face", true)
	rock.set_shader_parameter("lost_colour", UNSEEN)

static func lost_toned() -> StandardMaterial3D:
	return MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.UNSHADED | MaterialLibrary.CULL_OFF | MaterialLibrary.NO_FOG
		| MaterialLibrary.VERTEX_COLOURS)

static func lost_face() -> StandardMaterial3D:
	return MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.UNSHADED | MaterialLibrary.NO_FOG | MaterialLibrary.VERTEX_COLOURS)

static func lost_tone(lift: float) -> Color:
	return UNSEEN.lerp(BACKDROP, clampf(lift, 0.0, 1.0))

static func lost_veil() -> StandardMaterial3D:
	return MaterialLibrary.standard(UNSEEN, 1.0, MaterialLibrary.UNSHADED | MaterialLibrary.CULL_OFF | MaterialLibrary.NO_FOG
		| MaterialLibrary.ALPHA | MaterialLibrary.VERTEX_COLOURS)

## The deep of a way in (OpeningDark, opening_dark.gdshaderinc's `deep`): the albedo (sRGB) the far inside of every opening's dark is
## mottled from, a near black umber, never blue (the user, 2026-11-30: "a little bit more mixed colour, like shades in the darkness").
## Lit as the rock round it is, so it is held under the backdrop: lit by the underground fill alone it is no lighter than BACKDROP
## (lighting_smoke's `dark:`), and an opening never stands lighter than what is behind the rooms.
const OPENING_DEEP: Color = Color(0.09, 0.07, 0.052)
## The haze at an opening's rim (opening_dark.gdshaderinc's `haze`): the grey a share of the rock round it is mixed toward, an albedo.
const OPENING_HAZE: Color = Color(0.18, 0.17, 0.16)

## `albedo` (sRGB) lit by an ambient fill of `strength` in `colour` (sRGB), as the screen shows it (sRGB): the renderer lights a
## surface's albedo by the ambient light in linear light, as flat_light() takes it (colour turned linear times its strength).
static func lit(albedo: Color, colour: Color, strength: float) -> Color:
	var a: Color = albedo.srgb_to_linear()
	var f: Color = colour.srgb_to_linear()
	return Color(a.r * f.r * strength, a.g * f.g * strength, a.b * f.b * strength).linear_to_srgb()

## The darkest rock as the underground fill alone shows it on screen.
static func darkest_lit() -> Color:
	return lit(DARKEST_ROCK, FILL_COLOR, FILL)

## `share` of the darkest lit rock: what BACKDROP, VOID and UNSEEN are written as (MapLighting.SKIES is a constant, so they are
## constants too; lighting_smoke's `dark:` checks hold each to its derivation, so a change of the rock, the fill or a share that
## leaves them behind is red).
static func derived(share: float) -> Color:
	var rock: Color = darkest_lit()
	return Color(rock.r * share, rock.g * share, rock.b * share)

## How much of a clear noon's light (sun and fill, on screen, linear luminance) lights a place now: `sun` and `fill` the energies
## and `sun_color`, `fill_color` their colours (sRGB), against the open sky's (`open`, MapLighting.SKIES' OPEN). What the water's
## own bright terms (foam, caps, the light coming down through a sheet) are multiplied by, so they never stand lighter than the light
## that falls on them (water_surface.gdshader's `water_light`): about 0.12 under rock, 1 at a clear noon.
static func light_share(sun: float, sun_color: Color, fill: float, fill_color: Color, open: Dictionary) -> float:
	var now: float = sun_color.srgb_to_linear().get_luminance() * sun + fill_color.srgb_to_linear().get_luminance() * fill
	var noon: float = (open["sun_color"] as Color).srgb_to_linear().get_luminance() * float(open["sun"]) \
		+ (open["ambient_color"] as Color).srgb_to_linear().get_luminance() * float(open["ambient"])
	return clampf(now / maxf(noon, 0.0001), 0.0, 1.0)
