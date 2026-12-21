# tier: fast
extends "res://tests/test_support.gd"

const SHARE: float = 0.5
const LEAST_KINDS: int = 3
const ROOMS: int = 60
const WORDS: Dictionary = {
	"thorny": "brushy thistle patch . thorny bushes interspersed with prickly thistles grow in abundance here.",
	"dry": "dry scrub . withered bushes rattle in the wind.",
	"green": "thick brush . the air holds the smell of sage and other herbs. thick bushes stand tall here, providing shade.",
	"mixed": "maze through some brush . a maze of trails winds its way through the brush.",
}
const SPARSE: String = "scraggly brush . a few bushes stand here and there."
const DENSE: String = "thick brush . the brush is dense and impassable to the south."

func _initialize() -> void: call_deferred("run")

func site_of(key: String, words: String, variant: int) -> DressingSite:
	var site: DressingSite = DressingSite.warm()
	site.id = key
	site.key = key
	site.terrain = "BRUSH"
	site.words = words
	site.variant = variant
	return site

func shrubs_of(site: DressingSite) -> Dictionary:
	var groups: Dictionary[String, Array] = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = (site.key + ":terrain-v1").hash()
	TerrainPlacing.dress_brush(groups, site, rng, 1.0)
	var counts: Dictionary = {}
	for kind: String in groups:
		if kind in NatureKit.UNDERGROWTH["brush"]:
			counts[kind] = (groups[kind] as Array).size()
	return counts

func total(counts: Dictionary) -> int:
	var sum: int = 0
	for kind: String in counts:
		sum += int(counts[kind])
	return sum

func run() -> void:
	for look: String in WORDS:
		check_eq(TerrainPlacing.brush_look(WORDS[look]), look, "the words read as %s brush" % look)
	check_eq(TerrainPlacing.brush_look("the greenway runs through the passage of the brush."), "mixed",
		"a word inside another word names no look (greenway, passage)")
	check_eq(TerrainPlacing.brush_amount("thorns grow within the brush."), "some", "within is not thin")
	for look: String in WORDS:
		for room: int in range(ROOMS):
			for variant: int in range(3):
				var site: DressingSite = site_of("variety:%s:%d" % [look, room], WORDS[look], variant)
				var counts: Dictionary = shrubs_of(site)
				var laid: int = total(counts)
				if laid < 6:
					continue
				var most: int = 0
				for kind: String in counts:
					most = maxi(most, int(counts[kind]))
				check(float(most) / float(laid) <= SHARE, "%s: no one model is over %.0f%% of the field's %d shrubs: %s" % [site.key,
					SHARE * 100.0, laid, counts])
				check(counts.size() >= LEAST_KINDS, "%s: the field shows %d kinds of shrub at least: %s" % [site.key, LEAST_KINDS, counts])
				for kind: String in counts:
					check(kind in NatureKit.BRUSH_LOOKS[look], "%s: %s is of the %s look the words name" % [site.key, kind, look])
	var again: Dictionary = shrubs_of(site_of("variety:green:7", WORDS["green"], 1))
	check_eq(again, shrubs_of(site_of("variety:green:7", WORDS["green"], 1)), "the same room lays the same field every time")
	var sparse: int = 0
	var dense: int = 0
	for room: int in range(ROOMS):
		sparse += total(shrubs_of(site_of("amount:%d" % room, SPARSE, 0)))
		dense += total(shrubs_of(site_of("amount:%d" % room, DENSE, 0)))
	check(float(dense) > float(sparse) * 1.8, "dense words lay well over the shrubs of sparse words (%d against %d)" % [dense, sparse])
	end_test(0)
