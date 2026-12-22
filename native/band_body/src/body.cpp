// RoomBands.band_body() (src/runtime/rooms/room_bands.gd): a hedge's thicket or a rock side's bank, and the steep slope's
// planting after it -- band_thicket(), band_hedge_trees(), band_outliers(), band_rocks(), band_rubble(), band_steep() and
// everything they read of the band (band_piece(), band_range(), band_line(), site_ground(), ...) -- and the finer kinds
// the readings name (ctx "style": SideKindBands, src/runtime/rooms/side_kind_bands.gd: cliff, crag, scree, bank, ruin_wall,
// thorns, brush, wood_edge, fence). A line-for-line port, the same draws in the same order and the same numbers to the
// bit (tests/native_bands_smoke.gd, tools/band_body_probe.gd --mode=compare). A change to those GDScript functions is a
// change here. Reads only the ctx it is handed and the kit's table in it: it runs on any thread, nothing of GDScript's
// is called. The kit's name lists are not written here: GDScript hands them over (NativeBands.configure(), NativeBandConfig), and the
// band numbers below are checked against GDScript's there.
#include "body.h"

#include <godot_cpp/classes/mesh.hpp>

#include <vector>

namespace nb {

namespace {

constexpr double BAND_REACH = 2.6;
const double BAND_DEPTH_X = f32(0.7), BAND_DEPTH_Y = f32(2.6);
constexpr double BAND_WANDER = 1.5;
constexpr double BAND_THIN = 3.5;
constexpr double BAND_END_OVER = 0.2;
const double BAND_BODY_X = f32(2.0), BAND_BODY_Y = f32(3.1);
const double BAND_FRINGE_X = f32(1.0), BAND_FRINGE_Y = f32(1.9);
constexpr double STEEP_REACH = 4.6;
constexpr double BAND_SLOPE_BED = 0.15;
constexpr double BAND_HILL_DROP = 1.2;
constexpr double BAND_LINE_TAPER = 3.0;
constexpr double BAND_LINE_LAND = 0.5;
constexpr double EDGE_WANDER = 3.6;
constexpr double SLOPED_BANK = 0.25;
constexpr double STEEP_BANK = 0.7;
const double MAX_BANK_LEAN = 30.0 * (GD_PI / 180.0);
const double MAX_HEDGE_LEAN = 15.0 * (GD_PI / 180.0);
const char *const RUIN_RUN = "desolation_models_ruin_wall_mannish_run";
const char *const RUIN_BREACH = "desolation_models_ruin_wall_mannish_breach";
const char *const RUIN_FALLEN = "ruins1219_fallen_masonry_blocks";
const double RUIN_BREACHES = 0.35;
const double RUIN_FALLS = 0.3;
const double RUIN_LOW = 1.0;
const double RUIN_HIGH = 2.2;
const double MARK_SCREE_LEAN = 40.0 * (GD_PI / 180.0);
const double BEYOND_ALONG_X = f32(10.0), BEYOND_ALONG_Y = f32(2.0);
const double BEYOND_OUT[4] = { 0.0, 1.0, 2.0, 3.2 };

using Names = std::vector<String>;

// The keys of the ctx dictionary this body reads and writes, handed over by GDScript (NativeBands.configure(), NativeBandConfig.ctx_keys():
// the field here -> the key RoomBands writes), so that C++ holds no key string of its own. Written once with the lists, read by any thread after.
#define CTX_KEY_FIELDS(X) \
	X(side) X(kind) X(key) X(style) X(tall) X(floors_apart) X(ground_tone) X(normal) \
	X(axis) X(across_axis) X(lift) X(gaps) X(openings) X(span) X(origin) X(ends) \
	X(part) X(high) X(low) X(abs_high) X(abs_low) X(shore) X(shades) X(stone_shades) \
	X(tones) X(free_ends) X(fillets) X(line) X(lands) X(wooded) X(has_relief) X(relief) \
	X(land_edge) X(segment) X(across) X(foreign) X(own_rects) X(beyond) X(hill_mine) X(hill_theirs) \
	X(kit) X(out) X(fillet_e) X(fillet_radius) X(fillet_inner) X(line_mode) X(line_plus) X(line_minus) \
	X(line_land) X(across_normal) X(across_ground) X(across_relief) X(across_edge) X(across_shift) X(across_squash) X(out_adds) \
	X(out_depth) X(out_missed) X(out_missing) X(out_strips)

struct CtxKeys {
#define X(n) String n;
	CTX_KEY_FIELDS(X)
#undef X
};

CtxKeys &ctx_keys_made() {
	static CtxKeys made;
	return made;
}

const CtxKeys &K() {
	return ctx_keys_made();
}

// The finer kinds of a side the band dispatches on (ctx "style"): the role here -> the name SideKindBands holds (STYLE_* consts), handed over by
// NativeBands.configure() (NativeBandConfig.styles()).
#define STYLE_FIELDS(X) X(cliff) X(ruin_wall) X(fence) X(scree) X(crag) X(bank) X(thorns) X(brush) X(wood_edge)

struct Styles {
#define X(n) String n;
	STYLE_FIELDS(X)
#undef X
};

Styles &styles_made() {
	static Styles made;
	return made;
}

struct TreeHeights {
	Vector2 band_tree, young_tree, outlier_tree, hedge_tree;
	double thicket_most = 0.0;
};

// The kit's name lists, handed over by GDScript (NativeBands.configure(), NativeBandConfig): C++ holds no piece name of its own, so
// renaming a kit piece in GDScript changes what is drawn here without an edit to this file. Written once, on the main thread,
// before a body runs; read by any thread after.
struct Lists {
	bool ready = false;
	TreeHeights trees;
	Names shadowed, big_rocks, round_rocks, flat, broadleaves, conifers, undergrowth, cliff_rocks, thorn_pieces, thorn_bodies, crag_rocks, leafy_hedges, foot_tufts, hedge_scrub, hedge_body, hedge_tall, hedge_wood, hedge_trees, hedge_firs;
	// The kit's keys of the lists kit_present() asks for: "p:" and the list's Array.hash().
	String key_big, key_round, key_broad, key_conifers, key_cliff, key_crag, key_leafy, key_under;
	static Array to_array(const Names &list) {
		Array result;
		for (const String &name : list) {
			result.push_back(name);
		}
		return result;
	}
	static String present_key(const Names &list) { return "p:" + String::num_int64(to_array(list).hash()); }
	void make_keys() {
		key_big = present_key(big_rocks);
		key_round = present_key(round_rocks);
		key_broad = present_key(broadleaves);
		key_conifers = present_key(conifers);
		key_cliff = present_key(cliff_rocks);
		key_crag = present_key(crag_rocks);
		key_leafy = present_key(leafy_hedges);
		key_under = present_key(undergrowth);
	}
};

Lists &lists_made() {
	static Lists made;
	return made;
}

const Lists &lists() {
	return lists_made();
}

bool has(const Names &list, const String &name) {
	for (const String &one : list) {
		if (one == name) {
			return true;
		}
	}
	return false;
}

int64_t find(const Names &list, const String &name) {
	for (size_t i = 0; i < list.size(); i++) {
		if (list[i] == name) {
			return (int64_t)i;
		}
	}
	return -1;
}

Names names_of(const Variant &value) {
	Names result;
	const Array held = value;
	const Array &array = held;
	for (int64_t i = 0; i < array.size(); i++) {
		result.push_back(String(array[i]));
	}
	return result;
}

// NativeBands.configure(): the kit's lists from GDScript's consts (spec["lists"], every key of LIST_FIELDS and no other), and a check of the
// band numbers C++ keeps against GDScript's (spec["numbers"]: each a float, or a Vector2 as two). Returns "" where all is as it should
// be, else what is not (the library is then not used: BandBodies.load_native() keeps the reason). A list is replaced whole.
String configure_bands(const Dictionary &spec) {
	static const std::vector<std::pair<const char *, Names Lists::*>> LIST_FIELDS = {
		{ "shadowed", &Lists::shadowed },
		{ "big_rocks", &Lists::big_rocks },
		{ "round_rocks", &Lists::round_rocks },
		{ "flat", &Lists::flat },
		{ "broadleaves", &Lists::broadleaves },
		{ "conifers", &Lists::conifers },
		{ "undergrowth", &Lists::undergrowth },
		{ "cliff_rocks", &Lists::cliff_rocks },
		{ "thorn_pieces", &Lists::thorn_pieces },
		{ "thorn_bodies", &Lists::thorn_bodies },
		{ "crag_rocks", &Lists::crag_rocks },
		{ "leafy_hedges", &Lists::leafy_hedges },
		{ "foot_tufts", &Lists::foot_tufts },
		{ "hedge_scrub", &Lists::hedge_scrub },
		{ "hedge_body", &Lists::hedge_body },
		{ "hedge_tall", &Lists::hedge_tall },
		{ "hedge_wood", &Lists::hedge_wood },
		{ "hedge_trees", &Lists::hedge_trees },
		{ "hedge_firs", &Lists::hedge_firs },
	};
	static const std::vector<std::pair<const char *, std::vector<double>>> NUMBERS = {
		{ "BAND_REACH", { BAND_REACH } },
		{ "BAND_DEPTH", { BAND_DEPTH_X, BAND_DEPTH_Y } },
		{ "BAND_WANDER", { BAND_WANDER } },
		{ "BAND_THIN", { BAND_THIN } },
		{ "BAND_END_OVER", { BAND_END_OVER } },
		{ "BAND_BODY", { BAND_BODY_X, BAND_BODY_Y } },
		{ "BAND_FRINGE", { BAND_FRINGE_X, BAND_FRINGE_Y } },
		{ "STEEP_REACH", { STEEP_REACH } },
		{ "BAND_SLOPE_BED", { BAND_SLOPE_BED } },
		{ "BAND_HILL_DROP", { BAND_HILL_DROP } },
		{ "BAND_LINE_TAPER", { BAND_LINE_TAPER } },
		{ "BAND_LINE_LAND", { BAND_LINE_LAND } },
		{ "SLOPED_BANK", { SLOPED_BANK } },
		{ "STEEP_BANK", { STEEP_BANK } },
		{ "MAX_BANK_LEAN", { MAX_BANK_LEAN } },
		{ "MAX_HEDGE_LEAN", { MAX_HEDGE_LEAN } },
		{ "MARK_SCREE_LEAN", { MARK_SCREE_LEAN } },
		{ "BEYOND_ALONG", { BEYOND_ALONG_X, BEYOND_ALONG_Y } },
	};
	Lists made;
	const Dictionary given_lists = spec.get("lists", Dictionary());
	String problems;
	for (const auto &field : LIST_FIELDS) {
		const String key(field.first);
		if (!given_lists.has(key) || given_lists[key].get_type() != Variant::ARRAY || ((Array)given_lists[key]).is_empty()) {
			problems += " list " + key + " is missing or empty;";
			continue;
		}
		made.*(field.second) = names_of(given_lists[key]);
	}
	if (given_lists.size() != (int64_t)LIST_FIELDS.size()) {
		problems += " the lists given are not the lists asked for;";
	}
	const Dictionary given_numbers = spec.get("numbers", Dictionary());
	for (const auto &row : NUMBERS) {
		const String key(row.first);
		if (!given_numbers.has(key)) {
			problems += " number " + key + " is missing;";
			continue;
		}
		const Variant value = given_numbers[key];
		std::vector<double> theirs;
		if (value.get_type() == Variant::VECTOR2) {
			const Vector2 v = value;
			theirs = { (double)v.x, (double)v.y };
		} else {
			theirs = { (double)value };
		}
		bool same = theirs.size() == row.second.size();
		for (size_t i = 0; same && i < theirs.size(); i++) {
			same = std::fabs(theirs[i] - row.second[i]) < 1e-9;
		}
		if (!same) {
			problems += " number " + key + " differs from GDScript's;";
		}
	}
	static const std::vector<std::pair<const char *, Vector2 TreeHeights::*>> TREE_SPANS = {
		{ "band_tree", &TreeHeights::band_tree },
		{ "young_tree", &TreeHeights::young_tree },
		{ "outlier_tree", &TreeHeights::outlier_tree },
		{ "hedge_tree", &TreeHeights::hedge_tree },
	};
	const Dictionary given_trees = spec.get("tree_heights", Dictionary());
	for (const auto &field : TREE_SPANS) {
		const String key(field.first);
		if (!given_trees.has(key) || given_trees[key].get_type() != Variant::VECTOR2) {
			problems += " tree height " + key + " is missing or not a span;";
			continue;
		}
		made.trees.*(field.second) = given_trees[key];
	}
	if (!given_trees.has("thicket_most") || given_trees["thicket_most"].get_type() != Variant::FLOAT) {
		problems += " tree height thicket_most is missing or not a number;";
	} else {
		made.trees.thicket_most = given_trees["thicket_most"];
	}
	if (given_trees.size() != (int64_t)TREE_SPANS.size() + 1) {
		problems += " the tree heights given are not the tree heights asked for;";
	}
	CtxKeys keys;
	const Dictionary given_keys = spec.get("ctx_keys", Dictionary());
	int64_t asked = 0;
#define X(n) \
	asked++; \
	if (!given_keys.has(#n) || given_keys[#n].get_type() != Variant::STRING || String(given_keys[#n]).is_empty()) { \
		problems += " ctx key " #n " is missing or not a string;"; \
	} else { \
		keys.n = given_keys[#n]; \
	}
	CTX_KEY_FIELDS(X)
#undef X
	if (given_keys.size() != asked) {
		problems += " the ctx keys given are not the ctx keys asked for;";
	}
	Styles styles;
	const Dictionary given_styles = spec.get("styles", Dictionary());
	int64_t styles_asked = 0;
#define X(n) \
	styles_asked++; \
	if (!given_styles.has(#n) || given_styles[#n].get_type() != Variant::STRING || String(given_styles[#n]).is_empty()) { \
		problems += " style " #n " is missing or not a string;"; \
	} else { \
		styles.n = given_styles[#n]; \
	}
	STYLE_FIELDS(X)
#undef X
	if (given_styles.size() != styles_asked) {
		problems += " the styles given are not the styles asked for;";
	}
	if (!problems.is_empty()) {
		return problems.strip_edges();
	}
	ctx_keys_made() = keys;
	styles_made() = styles;
	made.make_keys();
	made.ready = true;
	lists_made() = made;
	return "";
}


std::vector<Vector2> vectors_of(const Variant &value) {
	std::vector<Vector2> result;
	const Array held = value;
	const Array &array = held;
	for (int64_t i = 0; i < array.size(); i++) {
		result.push_back(Vector2(array[i]));
	}
	return result;
}

std::vector<Rect2> rects_of(const Variant &value) {
	std::vector<Rect2> result;
	const Array held = value;
	const Array &array = held;
	for (int64_t i = 0; i < array.size(); i++) {
		result.push_back(Rect2(array[i]));
	}
	return result;
}

struct Fillet {
	double e, radius, inner;
};

// What the body writes: ctx "out", shared by the band and its hillside's frame (band_hillside()).
struct Out {
	Dictionary dict;
	Array adds;
	double depth = 0.0;
	bool missed = false;
	Dictionary missing;
	// A bank's mound strips (SideKindBands.bank()); ctx "out"."strips" where there are any.
	Array strips;
};

// A mesh of the kit's table and its bounds.
struct Piece {
	Variant mesh;
	AABB bounds;
	bool ok() const { return mesh.get_type() == Variant::OBJECT && mesh.operator godot::Object *() != nullptr; }
};

struct Ctx {
	int side = 0;
	String kind, key, style;
	// The words' height (RoomBands.style_tall()), the two floors apart, a bank's ground colour.
	double tall = 1.0, floors_apart = 0.0;
	Variant ground_tone;
	// Whether a cliff fell back to the plain rock band (SideKindBands.cliff() writes "" over ctx "style").
	bool style_cleared = false;
	Vector3 normal, axis, across_axis;
	double lift = 0.0;
	std::vector<Vector2> gaps, openings;
	Vector2 span = Vector2(-INF, INF);
	Vector2 origin;
	Vector2 ends = Vector2(-INF, INF);
	Vector2 part = Vector2(-INF, INF);
	double high = 0.0, low = 0.0, abs_high = INF, abs_low = -INF;
	bool shore = false;
	std::vector<int64_t> shades, stone_shades;
	std::vector<Variant> tones;
	std::vector<double> free_ends;
	std::vector<Fillet> fillets;
	bool has_line = false, line_empty = true, line_two = true, line_land = false;
	double line_plus = 0.0, line_minus = 0.0;
	Names lands;
	bool wooded = false;
	bool has_relief = false;
	PackedFloat32Array relief, land_edge, beyond;
	Transform3D segment;
	Transform3D back;
	bool has_across = false;
	Vector3 across_normal;
	double across_ground = 0.0;
	PackedFloat32Array across_relief, across_edge;
	Vector2 across_shift, across_squash = Vector2(1, 1);
	std::vector<Rect2> rects; // foreign, then own moved by `back`: band_blocked()'s list.
	bool hill_mine = false, hill_theirs = false;
	Dictionary kit;
	Out *out = nullptr;
};

// Every Array and Dictionary is read through a const reference: godot-cpp's non-const operator[] is the engine's write
// access, which copies an array's storage that is shared (copy on write) -- the kit's lists are shared by every worker,
// and one body's copying swapped the storage under another's read (1 band in 600 differed on 2 and 3 workers).
void read_ctx(const Dictionary &d, Ctx &c) {
	const CtxKeys &k = K();
	c.side = (int)(int64_t)d[k.side];
	c.kind = d[k.kind];
	c.key = d[k.key];
	c.style = d.get(k.style, "");
	c.tall = d.get(k.tall, 1.0);
	c.floors_apart = d.get(k.floors_apart, 0.0);
	c.ground_tone = d.get(k.ground_tone, godot::Color::html("8a8a5c"));
	c.normal = d[k.normal];
	c.axis = d[k.axis];
	c.across_axis = d[k.across_axis];
	c.lift = d[k.lift];
	c.gaps = vectors_of(d[k.gaps]);
	c.openings = vectors_of(d.get(k.openings, Array()));
	c.span = d.get(k.span, Vector2(-INF, INF));
	c.origin = d[k.origin];
	c.ends = d.get(k.ends, Vector2(-INF, INF));
	c.part = d.get(k.part, Vector2(-INF, INF));
	c.high = d[k.high];
	c.low = d[k.low];
	c.abs_high = d.get(k.abs_high, INF);
	c.abs_low = d.get(k.abs_low, -INF);
	c.shore = d.get(k.shore, false);
	const Array shades = d[k.shades];
	for (int64_t i = 0; i < shades.size(); i++) {
		c.shades.push_back((int64_t)shades[i]);
	}
	const Array stone_shades = d[k.stone_shades];
	for (int64_t i = 0; i < stone_shades.size(); i++) {
		c.stone_shades.push_back((int64_t)stone_shades[i]);
	}
	const Array tones = d[k.tones];
	for (int64_t i = 0; i < tones.size(); i++) {
		c.tones.push_back(tones[i]);
	}
	const Array free = d.get(k.free_ends, Array());
	for (int64_t i = 0; i < free.size(); i++) {
		c.free_ends.push_back((double)free[i]);
	}
	const Array fillets = d.get(k.fillets, Array());
	for (int64_t i = 0; i < fillets.size(); i++) {
		const Dictionary f = fillets[i];
		c.fillets.push_back({ (double)f[k.fillet_e], (double)f[k.fillet_radius], (double)f[k.fillet_inner] });
	}
	c.has_line = d.has(k.line);
	const Dictionary line = d.get(k.line, Dictionary());
	c.line_empty = line.is_empty();
	if (!c.line_empty) {
		c.line_two = String(line[k.line_mode]) == "two";
		c.line_plus = line[k.line_plus];
		c.line_minus = line[k.line_minus];
		c.line_land = line[k.line_land];
	}
	c.lands = names_of(d[k.lands]);
	c.wooded = d[k.wooded];
	c.has_relief = d[k.has_relief];
	c.relief = d[k.relief];
	c.land_edge = d[k.land_edge];
	c.segment = d[k.segment];
	c.back = c.segment.affine_inverse();
	const Dictionary across = d[k.across];
	c.has_across = !across.is_empty();
	if (c.has_across) {
		c.across_normal = across[k.across_normal];
		c.across_ground = across[k.across_ground];
		c.across_relief = across[k.across_relief];
		c.across_edge = across.get(k.across_edge, PackedFloat32Array());
		c.across_shift = across[k.across_shift];
		c.across_squash = across[k.across_squash];
	}
	c.rects = rects_of(d[k.foreign]);
	std::vector<Rect2> own = rects_of(d[k.own_rects]);
	for (const Rect2 &rect : own) {
		AABB moved = c.back.xform(AABB(Vector3(rect.position.x, 0.0, rect.position.y), Vector3(rect.size.x, 0.0, rect.size.y)));
		c.rects.push_back(Rect2(moved.position.x, moved.position.z, moved.size.x, moved.size.z));
	}
	c.beyond = d.get(k.beyond, PackedFloat32Array());
	c.hill_mine = d[k.hill_mine];
	c.hill_theirs = d[k.hill_theirs];
	c.kit = d[k.kit];
}

// --- The kit's table (kit_mesh() and its kin): a body here always reads it as frozen; what it lacks it says. ---

void kit_missed(Ctx &c, const String &key, const Variant &asked) {
	c.out->missed = true;
	c.out->missing[key] = asked;
}

Piece piece_of(const Variant &mesh) {
	Piece piece;
	piece.mesh = mesh;
	if (piece.ok()) {
		godot::Mesh *m = godot::Object::cast_to<godot::Mesh>(mesh.operator godot::Object *());
		if (m != nullptr) {
			piece.bounds = m->get_aabb();
		} else {
			piece.mesh = Variant();
		}
	}
	return piece;
}

Piece kit_mesh(Ctx &c, const String &piece, const char *prefix = "m:") {
	String key = String(prefix) + piece;
	const Dictionary &kit = c.kit;
	if (kit.has(key)) {
		return piece_of(kit[key]);
	}
	kit_missed(c, key, piece);
	return Piece();
}

Piece kit_hedge(Ctx &c, const String &piece) {
	return kit_mesh(c, piece, "h:");
}

Names kit_present(Ctx &c, const Names &pieces, const String &key) {
	const Dictionary &kit = c.kit;
	if (kit.has(key)) {
		return names_of(kit[key]);
	}
	kit_missed(c, key, Lists::to_array(pieces));
	return Names();
}

Names kit_pool(Ctx &c, const String &name) {
	String key = "o:" + name;
	const Dictionary &kit = c.kit;
	if (kit.has(key)) {
		return names_of(kit[key]);
	}
	kit_missed(c, key, name);
	return Names();
}

Variant token_hedge(const Piece &p, int64_t shade) {
	Array token;
	token.push_back((int64_t)0);
	token.push_back(p.mesh);
	token.push_back(shade);
	return token;
}

Variant token_shaded(const Piece &p, int64_t shade, const Variant &tone) {
	Array token;
	token.push_back((int64_t)1);
	token.push_back(p.mesh);
	token.push_back(shade);
	token.push_back(tone);
	return token;
}

Variant token_kit(const Piece &p) {
	Array token;
	token.push_back((int64_t)2);
	token.push_back(p.mesh);
	return token;
}

String pick_varied(Rng &rng, const Names &pool, const String &last) {
	int64_t size = (int64_t)pool.size();
	int64_t index = rng.randi() % size;
	if (pool[index] == last && size > 1) {
		index = (index + 1 + rng.randi() % (size - 1)) % size;
	}
	return pool[index];
}

Vector3 hedge_turn(int side, Rng &rng, double tip) {
	// One draw after the other, as GDScript evaluates them (C++ leaves the order of a sum's operands open).
	double flip = rng.randf() < 0.5 ? GD_PI : 0.0;
	double yaw = (side % 2 == 1 ? 0.0 : GD_PI * 0.5) + flip;
	yaw = yaw + rng.randf_range(-0.15, 0.15);
	double x = rng.randf_range(-tip, tip);
	double z = rng.randf_range(-tip, tip);
	return Vector3(x, yaw, z);
}

String num(int64_t n) {
	return String::num_int64(n);
}

// --- Where the band lies (band_line(), band_curve(), band_at(), band_limits(), band_open(), band_range()) ---

Vector2 band_map(const Ctx &c, Vector3 point) {
	return c.origin + Vector2(point.x, point.z);
}

double line_wander(Vector2 spot) {
	return gsmooth(0.3, 0.7, cliff_noise(spot * 0.5f + Vector2(-63.0, 29.0)));
}

double band_line(const Ctx &c, double along) {
	if (c.line_empty) {
		return 0.0;
	}
	Vector2 spot = band_map(c, c.normal * (float)GRID * 0.5f + c.axis * (float)along);
	double wander = line_wander(spot);
	double off;
	if (c.line_two) {
		double swing = wander * 2.0 - 1.0;
		off = swing * (swing > 0.0 ? c.line_plus : c.line_minus);
	} else {
		double share = wander;
		if (c.line_land) {
			share = glerp(wander, edge_reach(spot) / EDGE_WANDER, BAND_LINE_LAND);
		}
		off = share * (c.line_plus - c.line_minus);
	}
	double near = INF;
	for (const Vector2 &gap : c.openings) {
		near = gmin(near, gmax(gmax((double)gap.x - along, along - (double)gap.y), 0.0));
	}
	if ((double)c.span.x > -INF) {
		near = 0.0;
	}
	if (near < INF) {
		off *= gsmooth(0.0, BAND_THIN + BAND_LINE_TAPER, near);
	}
	for (const Fillet &f : c.fillets) {
		double leaves = GRID * 0.5 - f.radius;
		double middle = GRID * 0.5 - f.radius * (1.0 - std::sqrt(0.5));
		off *= 1.0 - gsmooth(leaves - BAND_LINE_TAPER, middle, along * f.e);
	}
	return off;
}

Vector2 band_fillet(const Ctx &c, double along) {
	for (const Fillet &f : c.fillets) {
		double past = (along - f.e * (GRID * 0.5 - f.radius)) * f.e;
		if (past > 0.0) {
			past = gmin(past, f.radius * 0.999);
			double root = std::sqrt(f.radius * f.radius - past * past);
			return Vector2(f.inner * (f.radius - root), f.inner * f.e * past / root);
		}
	}
	return Vector2(0, 0);
}

Vector2 band_curve(const Ctx &c, double along) {
	Vector2 fillet = band_fillet(c, along);
	if (!c.has_line) {
		return fillet;
	}
	double step = 0.25;
	return fillet + Vector2(band_line(c, along), (band_line(c, along + step) - band_line(c, along - step)) / (2.0 * step));
}

Vector3 band_at(const Ctx &c, double along, double across) {
	Vector2 curve = band_curve(c, along);
	Vector2 square = Vector2(-curve.y, 1.0).normalized();
	return c.normal * (float)GRID * 0.5f + c.axis * (float)(along + (double)square.x * across)
			+ c.across_axis * (float)((double)curve.x + (double)square.y * across);
}

Vector2 band_limits(const Ctx &c, double along) {
	double off = band_line(c, along);
	return Vector2(gmax(c.low, c.abs_low - off), gmin(c.high, c.abs_high - off));
}

double band_open(const Ctx &c, double along, bool ends = true) {
	double near = INF;
	for (const Vector2 &gap : c.openings) {
		near = gmin(near, gmax(gmax((double)gap.x - along, along - (double)gap.y), 0.0) / BAND_THIN);
	}
	if ((double)c.span.x > -INF) {
		near = gmin(near, gmax(gmin(along - (double)c.span.x, (double)c.span.y - along), 0.0) / (BAND_THIN * 0.5));
	}
	if (ends) {
		for (double end : c.free_ends) {
			near = gmin(near, std::fabs(end - along) / (BAND_THIN * 1.2));
		}
	}
	if (ends && (double)c.part.x > -GRID * 0.5) {
		near = gmin(near, gmax(along - (double)c.part.x, 0.0) / BAND_THIN);
	}
	if (ends && (double)c.part.y < GRID * 0.5) {
		near = gmin(near, gmax((double)c.part.y - along, 0.0) / BAND_THIN);
	}
	if (near == INF) {
		return 1.0;
	}
	return glerp(0.35, 1.0, gsmooth(0.0, 1.0, gclamp(near, 0.0, 1.0)));
}

double band_soft(double depth, double most) {
	double knee = most * 0.68;
	if (depth <= knee || most <= knee) {
		return depth;
	}
	return knee + (most - knee) * std::tanh((depth - knee) / (most - knee));
}

double band_depth(Vector2 spot, Vector2 shift) {
	double slow = hedge_noise(spot * 0.085f + shift);
	double quick = hedge_noise(spot * 0.29f + shift * 1.7f);
	return glerp(BAND_DEPTH_X, BAND_DEPTH_Y, gclamp(0.45 + slow * 0.9 + quick * 0.75, 0.0, 1.0));
}

Vector2 band_range(const Ctx &c, double along) {
	Vector2 spot = band_map(c, band_at(c, along, 0.0));
	double open = band_open(c, along);
	double middle = gclamp(hedge_noise(spot * 0.11f) * 1.8, -1.0, 1.0) * BAND_WANDER * open;
	double ahead = band_depth(spot, Vector2(-17.9, 41.3)) * open;
	double behind = band_depth(spot, Vector2(53.1, -8.7)) * open;
	Vector2 limits = band_limits(c, along);
	double low = limits.x;
	double high = limits.y;
	double shore = gclamp(hedge_noise(spot * 0.13f + Vector2(5.1, 9.7)) * 1.6 + 0.35, 0.0, 1.3) * open;
	if (high < 0.0) {
		return Vector2(gmax(high - shore - (ahead + behind) * 0.75, low), gmax(high - shore, low + 0.6));
	}
	if (low > 0.0) {
		return Vector2(gmin(low + shore, high - 0.6), gmin(low + shore + (ahead + behind) * 0.75, high));
	}
	double least = BAND_DEPTH_X * open;
	double edge = -band_line(c, along);
	return Vector2(gmax(-band_soft(-gmin(middle - behind, gmin(-least, edge - least)), -low), low),
			gmin(band_soft(gmax(middle + ahead, gmax(least, edge + least)), high), high));
}

double band_fit(const Ctx &c, double along, double width) {
	double fit = width;
	for (const Vector2 &gap : c.gaps) {
		if (along > gap.x && along < gap.y) {
			return 0.0;
		}
		double clear = along <= gap.x ? (double)gap.x - along : along - (double)gap.y;
		fit = gmin(fit, 2.0 * (clear - 0.15) / 1.12);
	}
	return gmax(fit, 0.0);
}

// --- The ground under it (site_ground(), site_slope(), site_base(), beyond_at()) ---

double beyond_at(const Ctx &c, Vector3 point) {
	if (c.beyond.is_empty()) {
		return NAN;
	}
	const float *lattice = c.beyond.ptr();
	Vector3 tangent(-c.normal.z, 0.0, c.normal.x);
	double out = (double)point.dot(c.normal) - GRID * 0.5;
	double along = gclamp(((double)point.dot(tangent) + BEYOND_ALONG_X) / BEYOND_ALONG_Y, 0.0, BEYOND_ALONG_X * 2.0 / BEYOND_ALONG_Y - 0.001);
	const int rows = 4;
	int o = 0;
	while (o < rows - 2 && out > BEYOND_OUT[o + 1]) {
		o += 1;
	}
	double fo = gclamp((out - BEYOND_OUT[o]) / (BEYOND_OUT[o + 1] - BEYOND_OUT[o]), 0.0, 1.0);
	int64_t a = gfloori(along);
	double fa = along - a;
	auto at = [&](int64_t i, int64_t j) { return (double)lattice[i * rows + j]; };
	return glerp(glerp(at(a, o), at(a, o + 1), fo), glerp(at(a + 1, o), at(a + 1, o + 1), fo), fa);
}

double site_ground(const Ctx &c, Vector3 point, bool drawn = false) {
	if (drawn && (double)point.dot(c.normal) > GRID * 0.5) {
		double beyond = beyond_at(c, point);
		if (!std::isnan(beyond)) {
			return gmin(site_ground(c, point), beyond);
		}
	}
	if (c.has_across && (double)point.dot(c.across_normal) > GRID * 0.5) {
		Vector3 there = point - c.across_normal * (float)GRID;
		Vector2 local = (Vector2(there.x, there.z) + c.across_shift) * c.across_squash;
		Floats relief(c.across_relief);
		Floats edge(c.across_edge);
		if (drawn && c.across_squash == Vector2(1, 1)) {
			return c.across_ground + drawn_height(relief, edge, local);
		}
		return c.across_ground + ground_height(relief, edge, local);
	}
	if (!c.has_relief) {
		return 0.0;
	}
	Vector3 at = c.segment.xform(point);
	Floats relief(c.relief);
	Floats edge(c.land_edge);
	if (drawn) {
		return drawn_height(relief, edge, Vector2(at.x, at.z));
	}
	return ground_height(relief, edge, Vector2(at.x, at.z));
}

Vector3 site_slope(const Ctx &c, Vector3 point, Vector3 tangent, Vector3 normal, double reach = 1.0) {
	if (!c.has_relief && !c.has_across) {
		return Vector3();
	}
	double across = (site_ground(c, point + normal * (float)reach) - site_ground(c, point - normal * (float)reach)) * 0.5 / reach;
	double along = (site_ground(c, point + tangent * (float)reach) - site_ground(c, point - tangent * (float)reach)) * 0.5 / reach;
	return normal * (float)across + tangent * (float)along;
}

double site_base(const Ctx &c, Vector3 point, Vector3 up, double along, double across, Vector3 tangent, Vector3 normal) {
	double lowest = INF;
	Vector3 ta = tangent * (float)along;
	Vector3 na = normal * (float)across;
	Vector3 offsets[9] = { Vector3(), ta, -tangent * (float)along, na, -normal * (float)across, (ta + na) * 0.7f, (ta - na) * 0.7f,
		(na - ta) * 0.7f, -(ta + na) * 0.7f };
	for (const Vector3 &offset : offsets) {
		double base = -((double)up.x * (double)offset.x + (double)up.z * (double)offset.z) / (double)up.y;
		lowest = gmin(lowest, site_ground(c, point + offset, true) - base);
	}
	return lowest;
}

bool band_steep_at(const Ctx &c, double along) {
	Vector3 edge = band_at(c, along, 0.0);
	Vector2 limits = band_limits(c, along);
	const double first[5] = { 0.0, -1.0, 1.0, -2.0, 2.0 };
	for (double across : first) {
		if (across != 0.0 && (across < limits.x || across > limits.y)) {
			continue;
		}
		if ((double)site_slope(c, band_at(c, along, across), c.axis, c.across_axis).length() > STEEP_BANK) {
			return true;
		}
	}
	const double second[2] = { -2.4, 2.4 };
	for (double across : second) {
		if (across >= limits.x && across <= limits.y
				&& std::fabs(site_ground(c, band_at(c, along, across)) - site_ground(c, edge)) / 2.4 > STEEP_BANK * 0.8) {
			return true;
		}
	}
	return false;
}

bool band_flat_ok(const Ctx &c, double along, double across, double spread = 1.2) {
	Vector2 offsets[7] = { Vector2(), Vector2(0.0, -spread), Vector2(0.0, spread), Vector2(-spread * 0.5, 0.0), Vector2(spread * 0.5, 0.0),
		Vector2(0.0, -spread * 0.5), Vector2(0.0, spread * 0.5) };
	for (const Vector2 &offset : offsets) {
		Vector2 limits = band_limits(c, along + offset.x);
		double at = gclamp(across + offset.y, limits.x, limits.y);
		if ((double)site_slope(c, band_at(c, along + offset.x, at), c.axis, c.across_axis).length() > SLOPED_BANK - 0.02) {
			return false;
		}
	}
	return true;
}

bool band_hill_at(const Ctx &c, double along) {
	if (band_steep_at(c, along)) {
		return true;
	}
	return std::fabs(site_ground(c, band_at(c, along, BAND_REACH)) - site_ground(c, band_at(c, along, -BAND_REACH))) >= BAND_HILL_DROP;
}

Vector3 slope_up(Vector3 slope, double max_lean) {
	Vector3 up = (Vector3(0, 1, 0) - slope).normalized();
	double lean = Vector3(0, 1, 0).angle_to(up);
	if (lean > max_lean) {
		up = Vector3(0, 1, 0).slerp(up, (float)(max_lean / lean));
	}
	return up;
}

Vector3 rock_size(const Piece &p, double width, double height, double depth) {
	Vector3 native = p.bounds.size.max(Vector3(1, 1, 1) * 0.001f);
	double across = width / native.x;
	return Vector3(width, gclamp(height / native.y, across * 0.7, across * 1.4) * native.y, depth);
}

Rect2 band_blocked(const Ctx &c, const AABB &box) {
	Rect2 flat(box.position.x, box.position.z, box.size.x, box.size.z);
	for (const Rect2 &rect : c.rects) {
		if (rect.grow(0.1).intersects(flat)) {
			return rect;
		}
	}
	return Rect2();
}

struct Placed {
	bool ok = false;
	double along = 0.0, across = 0.0, height = 0.0;
	Vector2 half;
};

Basis shaped(Vector3 turn, Vector3 size, const AABB &bounds) {
	return Basis::from_euler(turn) * Basis::from_scale(size / bounds.size.max(Vector3(1, 1, 1) * 0.001f));
}

Basis upright(Vector3 up) {
	return Basis(Quaternion(Vector3(0, 1, 0), up));
}

AABB spread_of(const Basis &basis, const AABB &bounds) {
	return Transform3D(basis, Vector3()).xform(bounds);
}

Placed band_piece(Ctx &c, const String &piece, const String &role, const Piece &p, const Variant &material, Vector3 size, Vector3 turn,
		double along, double across, double lean, double bed, double foot = -1.0) {
	Placed none;
	if (!p.ok() || (material.get_type() == Variant::NIL && role != "tree" && role != "outlier_tree")) {
		return none;
	}
	if (along < c.ends.x || along > c.ends.y) {
		return none;
	}
	if (along < c.part.x || along > c.part.y) {
		return none;
	}
	Vector3 normal = c.normal;
	Vector3 axis = c.axis;
	Vector3 across_axis = c.across_axis;
	const AABB &bounds = p.bounds;
	Vector2 curve = band_curve(c, along);
	turn.y = (double)turn.y + std::atan((double)curve.y) * (c.side % 2 == 0 ? 1.0 : -1.0);
	Basis shape = shaped(turn, size, bounds);
	Vector3 at = band_at(c, along, across);
	AABB spread = spread_of(shape, bounds);
	Vector2 half(gmax(-spread.position.dot(axis), spread.get_end().dot(axis)), gmax(-spread.position.dot(across_axis), spread.get_end().dot(across_axis)));
	Vector3 up(0, 1, 0);
	Vector2 reach = foot < 0.0 ? half * 0.8f : Vector2(foot, foot);
	if (lean > 0.0) {
		Vector3 slope = site_slope(c, at, axis, across_axis, gclamp(gmin(half.x, half.y), 0.3, 1.0));
		up = slope_up(slope, lean);
		if (foot < 0.0) {
			reach = half * (float)glerp(0.8, 0.5, gsmooth(SLOPED_BANK, STEEP_BANK, slope.length()));
		}
		double deeper = BAND_SLOPE_BED * gsmooth(0.1, STEEP_BANK, slope.length());
		// Under the highest of the ground under its middle and round it, where the burial check reads it (RoomBands.band_piece(),
		// FIX.178: a hillside's uphill side buried the rock band's boulders).
		double highest = site_ground(c, at, true);
		Vector3 rounds[4] = { axis * reach.x, -axis * reach.x, across_axis * reach.y, -across_axis * reach.y };
		for (const Vector3 &offset : rounds) {
			highest = gmax(highest, site_ground(c, at + offset, true));
		}
		double sinks = gmax(highest - site_base(c, at, up, reach.x, reach.y, axis, across_axis), 0.0);
		double tall = spread_of(upright(up) * shape, bounds).size.y;
		double stretch = gclamp((tall * (1.0 - bed) + sinks) / gmax(tall * (1.0 - bed - deeper), 0.01), 1.0, 1.6);
		bed += deeper;
		size.y = (double)size.y * stretch;
		shape = shaped(turn, size, bounds);
	}
	Basis basis = upright(up) * shape;
	AABB turned = spread_of(basis, bounds);
	Vector2 limits = band_limits(c, along);
	double room = (double)limits.y - (double)limits.x;
	double deep = (double)turned.size.dot(across_axis) * 1.05;
	if (deep > room) {
		bool odd = c.side % 2 == 1;
		double square = (odd ? 0.0 : GD_PI * 0.5) + std::atan((double)curve.y) * (odd ? -1.0 : 1.0);
		const double yaws[2] = { square, square + GD_PI * 0.5 };
		for (double yaw : yaws) {
			Basis lying = Basis::from_euler(Vector3(turn.x, yaw, turn.z)) * Basis::from_scale(size / bounds.size.max(Vector3(1, 1, 1) * 0.001f));
			double narrower = (double)spread_of(upright(up) * lying, bounds).size.dot(across_axis) * 1.05;
			if (narrower < deep) {
				deep = narrower;
				turn.y = yaw;
				shape = lying;
			}
		}
		basis = upright(up) * shape;
		turned = spread_of(basis, bounds);
	}
	if (deep > room) {
		if (room < deep * 0.6) {
			return none;
		}
		size *= (float)(room / deep);
		shape = shaped(turn, size, bounds);
		basis = upright(up) * shape;
		turned = spread_of(basis, bounds);
	}
	double least = (double)limits.x - (double)turned.position.dot(across_axis);
	double most = (double)limits.y - (double)turned.get_end().dot(across_axis);
	if (least > most) {
		return none;
	}
	across = gclamp(across, least, most);
	at = band_at(c, along, across);
	double from = (double)at.dot(axis) + (double)turned.position.dot(axis);
	double to = (double)at.dot(axis) + (double)turned.get_end().dot(axis);
	for (double end : c.free_ends) {
		double over = end > 0.0 ? (to - end - BAND_END_OVER) : end < 0.0 ? (end - BAND_END_OVER - from) : 0.0;
		if (over > 0.0) {
			along -= over * gsign(end);
			at = band_at(c, along, across);
			from = (double)at.dot(axis) + (double)turned.position.dot(axis);
			to = (double)at.dot(axis) + (double)turned.get_end().dot(axis);
		}
	}
	for (const Vector2 &gap : c.gaps) {
		if (to > gap.x && from < gap.y) {
			return none;
		}
	}
	if (from < (double)c.span.x - 0.5 || to > (double)c.span.y + 0.5) {
		return none;
	}
	double edge = (normal * (float)GRID * 0.5f).dot(across_axis);
	Rect2 blocked = band_blocked(c, Transform3D(basis, at).xform(bounds));
	if (blocked.has_area()) {
		bool beyond = (double)blocked.get_center().dot(Vector2(across_axis.x, across_axis.z)) > edge;
		across = (beyond ? (-0.1 - (double)turned.get_end().dot(across_axis)) : (0.1 - (double)turned.position.dot(across_axis))) - (double)curve.x;
		if (across < least - 0.001 || across > most + 0.001) {
			return none;
		}
		at = band_at(c, along, across);
		if (band_blocked(c, Transform3D(basis, at).xform(bounds)).has_area()) {
			return none;
		}
	}
	if (has(lists().flat, piece) && (double)site_slope(c, at, axis, across_axis).length() > SLOPED_BANK) {
		return none;
	}
	double tipped = (std::fabs((double)turn.x) * (double)size.z + std::fabs((double)turn.z) * (double)size.x) * 0.5;
	double height = turned.size.y;
	at.y = site_base(c, at, up, reach.x, reach.y, axis, across_axis) - bed * height - tipped
			- (double)basis.xform(Vector3(0.0, bounds.position.y, 0.0)).y - c.lift;
	double standing = height * (1.0 - bed) - tipped;
	double crown = (double)at.y + c.lift + (double)turned.get_end().y;
	double shows = crown - site_ground(c, Vector3(at.x, 0.0, at.z), true);
	double clear = INF;
	Vector3 offsets[4] = { axis * reach.x, -axis * reach.x, across_axis * reach.y, -across_axis * reach.y };
	for (const Vector3 &offset : offsets) {
		clear = gmin(clear, crown - site_ground(c, Vector3(at.x, 0.0, at.z) + offset, true));
	}
	if (shows < gmax(0.2, standing * 0.4) || clear < 0.1) {
		return none;
	}
	standing = gmin(standing, shows);
	double into = -(double)normal.dot(across_axis);
	double off = (double)at.dot(across_axis) - edge;
	double inward = into > 0.0 ? (off + (double)turned.get_end().dot(across_axis)) : -(off + (double)turned.position.dot(across_axis));
	c.out->depth = gmax(c.out->depth, inward);
	Array add;
	add.push_back(piece);
	add.push_back(role);
	add.push_back(p.mesh);
	add.push_back(material);
	add.push_back(Transform3D(basis, at));
	add.push_back(has(lists().shadowed, role));
	c.out->adds.push_back(add);
	Placed placed;
	placed.ok = true;
	placed.along = along;
	placed.across = across;
	placed.height = standing;
	placed.half = Vector2(turned.size.dot(axis), turned.size.dot(across_axis)) * 0.5f;
	return placed;
}

std::vector<double> band_places(const String &key, double low, double high) {
	Rng rng(seed_of(key + String(":pitch")));
	std::vector<double> places;
	double at = -GRID * 0.5 + rng.randf_range(0.0, low * 0.5);
	while (at <= GRID * 0.5) {
		places.push_back(at);
		at += rng.randf_range(low, high);
	}
	return places;
}

double gap_of(const std::vector<double> &places, size_t step) {
	double along = places[step];
	return gmax(step > 0 ? along - places[step - 1] : 0.0, step + 1 < places.size() ? places[step + 1] - along : 0.0);
}

// --- The thicket (band_thicket(), band_hedge_trees(), band_outliers()) ---

void band_hedge_trees(Ctx &c, const std::vector<Placed> &drawn, bool wooded) {
	Rng rng(seed_of(c.key + String(":trees")));
	const Names &pool = wooded ? lists().hedge_firs : lists().hedge_trees;
	const double chances_wooded[2] = { 0.3, 0.45 };
	const double chances_open[2] = { 0.45, 0.2 };
	const double *chances = wooded ? chances_wooded : chances_open;
	std::vector<double> taken;
	for (int k = 0; k < 2; k++) {
		double chance = chances[k];
		double roll = rng.randf();
		double target = rng.randf_range(-5.5, 5.5);
		String piece = pool[rng.randi() % (int64_t)pool.size()];
		double tall = rng.randf_range(lists().trees.hedge_tree.x, lists().trees.hedge_tree.y);
		double yaw = rng.randf_range(0.0, GD_TAU);
		if (roll >= chance) {
			continue;
		}
		const Placed *host = nullptr;
		for (const Placed &mass : drawn) {
			double along = mass.along;
			bool near_taken = false;
			for (double t : taken) {
				near_taken = near_taken || std::fabs(t - along) < 4.0;
			}
			if (std::fabs(along) > GRID * 0.5 - 2.5 || near_taken) {
				continue;
			}
			if (host == nullptr || std::fabs(along - target) < std::fabs(host->along - target)) {
				host = &mass;
			}
		}
		Piece mesh = kit_mesh(c, piece);
		if (host == nullptr || !mesh.ok()) {
			continue;
		}
		Placed placed = band_piece(c, piece, "hedge_tree", mesh, token_hedge(mesh, c.shades[0]),
				mesh.bounds.size * (float)(tall / gmax(mesh.bounds.size.y, 0.01)), Vector3(0.0, yaw, 0.0), host->along, host->across, 0.0,
				0.1 / tall, 0.3);
		if (placed.ok) {
			taken.push_back(host->along);
		}
	}
}

void band_outliers(Ctx &c, const Names &bodies, const Names &fringes, bool wooded) {
	String key = c.key + String(":out");
	int side = c.side;
	const Lists &l = lists();
	Names trees = kit_present(c, wooded ? l.conifers : l.broadleaves, wooded ? l.key_conifers : l.key_broad);
	for (int i = 0; i < 7; i++) {
		Rng rng(seed_of(key + String(":") + num(i)));
		double along = rng.randf_range(-7.2, 7.2);
		double towards = rng.randf() < 0.5 ? -1.0 : 1.0;
		double off = rng.randf_range(0.3, 1.2);
		double roll = rng.randf();
		int which = rng.randf() < 0.5 ? 0 : 1;
		double size = rng.randf_range(0.8, 1.25);
		Vector3 turn = hedge_turn(side, rng, 0.05);
		double tall = rng.randf_range(l.trees.outlier_tree.x, l.trees.outlier_tree.y);
		if (band_steep_at(c, along)) {
			continue;
		}
		Vector2 band = band_range(c, along);
		double edge = towards > 0.0 ? band.y : band.x;
		double swing = band_line(c, along);
		Vector2 limits = band_limits(c, along).clamp(Vector2(-BAND_REACH - gmax(swing, 0.0), -BAND_REACH),
				Vector2(BAND_REACH, BAND_REACH - gmin(swing, 0.0)));
		double limit = towards > 0.0 ? limits.y : limits.x;
		if ((limit - edge) * towards < 1.0 || std::fabs(limit) < BAND_REACH - 0.001) {
			continue;
		}
		if (roll < 0.85 || trees.empty()) {
			String piece = roll < 0.55 ? fringes[which] : bodies[which];
			Piece mesh = kit_hedge(c, piece);
			if (!mesh.ok()) {
				continue;
			}
			double high = roll < 0.55 ? glerp(BAND_FRINGE_X, BAND_FRINGE_Y, size - 0.8) : glerp(1.5, 2.2, size - 0.8);
			double long_ = band_fit(c, along, glerp(1.1, 1.9, size - 0.8));
			if (long_ < 0.8) {
				continue;
			}
			double deep = long_ * 0.75;
			double spare = (limit - edge) * towards - deep * 0.6 - 0.1;
			if (spare < 0.3) {
				continue;
			}
			band_piece(c, piece, "outlier", mesh, token_hedge(mesh, c.shades[which]), Vector3(long_, high / 0.85, deep), turn, along,
					edge + towards * (gmin(off, spare) + deep * 0.5), MAX_HEDGE_LEAN, 0.15);
		} else {
			String piece = trees[which % (int64_t)trees.size()];
			Piece mesh = kit_mesh(c, piece);
			if (!mesh.ok()) {
				continue;
			}
			Vector3 drawn = mesh.bounds.size * (float)(tall / gmax(mesh.bounds.size.y, 0.01));
			double widest = gmax(drawn.x, drawn.z);
			if (band_fit(c, along, widest) < widest) {
				continue;
			}
			band_piece(c, piece, "outlier_tree", mesh, Variant(), drawn, Vector3(0.0, turn.y, 0.0), along,
					edge + towards * (off + widest * 0.5), 0.0, 0.1 / tall, 0.3);
		}
	}
}

void band_thicket(Ctx &c, bool wooded) {
	const Lists &l = lists();
	String key = c.key;
	int side = c.side;
	Rng pools(seed_of(key + String(":pools")));
	const Names &body_pool = wooded ? l.hedge_wood : l.hedge_body;
	Names bodies;
	bodies.push_back(l.hedge_tall[pools.randi() % (int64_t)l.hedge_tall.size()]);
	bodies.push_back(body_pool[pools.randi() % (int64_t)body_pool.size()]);
	String first = l.hedge_scrub[pools.randi() % (int64_t)l.hedge_scrub.size()];
	Names fringes;
	fringes.push_back(first);
	fringes.push_back(pick_varied(pools, l.hedge_scrub, first));
	String tuft = l.foot_tufts[pools.randi() % (int64_t)l.foot_tufts.size()];
	std::vector<double> places = band_places(key, 1.3, 2.1);
	double before = NAN;
	std::vector<Placed> drawn;
	for (size_t step = 0; step < places.size(); step++) {
		double along = places[step];
		double gap = gap_of(places, step);
		Rng rng(seed_of(key + String(":") + num((int64_t)step)));
		Vector2 spot = band_map(c, band_at(c, along, 0.0));
		int64_t kind = rng.randi() % (int64_t)bodies.size();
		String piece = bodies[kind];
		double height = glerp(BAND_BODY_X, BAND_BODY_Y, gclamp(hedge_noise(spot * 0.1f + Vector2(-41.7, 23.9)) * 0.9 + 0.5, 0.0, 1.0));
		height = height * rng.randf_range(0.88, 1.12);
		double roll = rng.randf();
		if (roll < 0.15) {
			height = gmin(height * 1.2, lists().trees.thicket_most);
		} else if (roll > 0.82) {
			height = glerp(1.3, 1.7, rng.randf());
		}
		// A hedge the words call high or tall (`side_kinds` hedge with `height`, RoomBands.style_tall(); the High Hay at
		// Buckland's North-Gate, MAPEDIT.24, bc98a2d4): taller by as much. 1 for every hedge the words say nothing of.
		height *= c.tall;
		int64_t shade = c.shades[kind];
		Vector3 turn = hedge_turn(side, rng, 0.05);
		double jitter = rng.randf_range(-0.5, 0.5);
		double stretch = rng.randf_range(0.9, 1.12);
		double sides[2][6];
		for (int i = 0; i < 2; i++) {
			sides[i][0] = rng.randf();
			sides[i][1] = rng.randf_range(1.3, 2.4);
			sides[i][2] = rng.randf_range(BAND_FRINGE_X, BAND_FRINGE_Y);
			sides[i][3] = rng.randf_range(-0.6, 0.6);
			sides[i][4] = rng.randf();
			sides[i][5] = rng.randf();
		}
		if (band_steep_at(c, along)) {
			before = NAN;
			continue;
		}
		Vector2 band = band_range(c, along);
		height *= glerp(0.6, 1.0, ginvlerp(0.35, 1.0, band_open(c, along, false)));
		Piece mesh = kit_hedge(c, piece);
		if (!mesh.ok()) {
			continue;
		}
		Vector3 native = mesh.bounds.size.max(Vector3(1, 1, 1) * 0.01f);
		double width = band_fit(c, along, gclamp(gmax(height * native.x / native.y * stretch, gap + 1.1), 1.6, 3.8)
						* std::sqrt(1.0 + std::pow((double)band_curve(c, along).y, 2.0)));
		if (width < 0.8) {
			before = NAN;
			continue;
		}
		double depth = gclamp(width * gclamp((double)native.z / (double)native.x, 0.5, 0.85), 1.1, gmax(((double)band.y - (double)band.x) * 0.6, 1.1));
		double middle = ((double)band.x + (double)band.y) * 0.5 + jitter;
		if (!std::isnan(before)) {
			middle = gclamp(middle, before - depth * 0.5, before + depth * 0.5);
		}
		Placed body = band_piece(c, piece, "body", mesh, token_hedge(mesh, shade), Vector3(width, height / 0.85, depth), turn, along, middle,
				MAX_HEDGE_LEAN, 0.15);
		if (!body.ok) {
			before = NAN;
			continue;
		}
		before = body.across;
		drawn.push_back(body);
		for (int i = 0; i < 2; i++) {
			double towards = i == 0 ? -1.0 : 1.0;
			double *draw = sides[i];
			double edge = body.across + towards * (double)body.half.y;
			double room = ((towards > 0.0 ? (double)band.y : (double)band.x) - edge) * towards;
			if (room < 0.3 || draw[0] > 0.92 || hedge_noise(spot * 0.21f + Vector2(19.3 + i * 31.7, -7.1)) > 0.25) {
				continue;
			}
			int which = draw[4] < 0.5 ? 0 : 1;
			String fringe = fringes[which];
			bool bulge = draw[4] > 0.8 || (room > 1.3 && draw[4] > 0.62);
			if (bulge) {
				fringe = bodies[1 - kind];
				draw[2] = glerp(BAND_FRINGE_Y, BAND_BODY_X + 0.4, draw[5]);
			}
			Piece low = kit_hedge(c, fringe);
			if (!low.ok()) {
				continue;
			}
			double reach = gclamp(room + 0.4, 0.9, 2.0);
			double long_ = band_fit(c, along + draw[3], draw[1]);
			if (long_ < 0.8) {
				continue;
			}
			Vector3 fringe_turn = hedge_turn(side, rng, 0.04);
			Placed placed = band_piece(c, fringe, bulge ? "body" : "fringe", low, token_hedge(low, bulge ? c.shades[1 - kind] : c.shades[which]),
					Vector3(long_, draw[2] / 0.85, reach), fringe_turn, along + draw[3], edge + towards * (reach * 0.5 - 0.4), MAX_HEDGE_LEAN, 0.15);
			Piece grass = kit_mesh(c, tuft);
			if (placed.ok && draw[5] < 0.3 && grass.ok()) {
				double tuft_size = rng.randf_range(0.7, 1.1);
				double yaw = rng.randf_range(0.0, GD_TAU);
				double tuft_along = along + rng.randf_range(-0.8, 0.8);
				band_piece(c, tuft, "tuft", grass, token_kit(grass), Vector3(1, 1, 1) * (float)tuft_size, Vector3(0.0, yaw, 0.0), tuft_along,
						placed.across + towards * ((double)placed.half.y + tuft_size * 0.3), MAX_HEDGE_LEAN, 0.0);
			}
		}
	}
	band_hedge_trees(c, drawn, wooded);
	band_outliers(c, bodies, fringes, wooded);
}

// --- The bank of rocks (band_rocks(), band_rubble()) ---

void band_rubble(Ctx &c, Rng &pools, const Names &stones, const String &round_rock, const String &tuft) {
	int64_t clusters = pools.randi_range(3, 5);
	for (int64_t cluster = 0; cluster < clusters; cluster++) {
		Rng rng(seed_of(c.key + String(":rubble:") + num(cluster)));
		double centre = rng.randf_range(-7.4, 7.4);
		double towards = rng.randf() < 0.5 ? -1.0 : 1.0;
		double inset = rng.randf_range(0.1, 0.7);
		int64_t count = rng.randi_range(3, 6);
		Vector2 band = band_range(c, centre);
		double out = towards > 0.0 ? ((double)band.y - inset) : ((double)band.x + inset);
		for (int64_t i = 0; i < count; i++) {
			double along = centre + rng.randf_range(-1.3, 1.3);
			double across = out + rng.randf_range(-0.7, 0.7);
			double tall = i == 0 ? rng.randf_range(0.6, 1.0) : rng.randf_range(0.2, 0.55);
			String piece = i > 0 ? stones[rng.randi() % (int64_t)stones.size()] : round_rock;
			double yaw = rng.randf_range(0.0, GD_TAU);
			Vector3 turn(0.0, yaw, 0.0);
			int64_t shade = c.stone_shades[0];
			double stretch = rng.randf_range(1.1, 1.6);
			if (has(lists().flat, piece) && !band_flat_ok(c, along, across, 0.8)) {
				piece = round_rock;
			}
			Piece mesh = kit_mesh(c, piece);
			if (!mesh.ok()) {
				continue;
			}
			band_piece(c, piece, "rubble", mesh, token_shaded(mesh, shade, c.tones[0]), rock_size(mesh, tall * stretch, tall, tall * stretch * 0.85),
					turn, along, across, MARK_SCREE_LEAN, 0.25);
		}
		Piece grass = kit_mesh(c, tuft);
		if (grass.ok() && rng.randf() < 0.7) {
			double along = centre + rng.randf_range(-1.5, 1.5);
			double across = out + towards * rng.randf_range(0.0, 0.5);
			double size = rng.randf_range(0.7, 1.1);
			if ((double)site_slope(c, band_at(c, along, across), c.axis, c.across_axis).length() <= STEEP_BANK) {
				double yaw = rng.randf_range(0.0, GD_TAU);
				band_piece(c, tuft, "tuft", grass, token_kit(grass), Vector3(1, 1, 1) * (float)size / (float)gmax(grass.bounds.size.x, 0.01) * grass.bounds.size,
						Vector3(0.0, yaw, 0.0), along, across, MAX_HEDGE_LEAN, 0.0);
			}
		}
	}
}

void band_rocks(Ctx &c) {
	const Lists &l = lists();
	String key = c.key;
	Rng pools(seed_of(key + String(":pools")));
	Names own = kit_pool(c, "boulders");
	Names round_rocks = kit_present(c, l.round_rocks, l.key_round);
	Names big_rocks = kit_present(c, l.big_rocks, l.key_big);
	Names stout;
	for (const String &rock : round_rocks) {
		Piece mesh = kit_mesh(c, rock);
		if (mesh.ok() && mesh.bounds.size.y >= mesh.bounds.size.x * 0.5) {
			stout.push_back(rock);
		}
	}
	Names small = kit_pool(c, "stones");
	if (own.empty() || round_rocks.empty() || small.empty()) {
		return;
	}
	Names boulders;
	boulders.push_back(own[pools.randi() % (int64_t)own.size()]);
	boulders.push_back(pick_varied(pools, own, boulders[0]));
	boulders.push_back(pick_varied(pools, round_rocks, boulders[1]));
	if (c.shore) {
		boulders[0] = round_rocks[pools.randi() % (int64_t)round_rocks.size()];
	}
	Names bigs = boulders;
	if (!big_rocks.empty()) {
		bigs = Names{ big_rocks[pools.randi() % (int64_t)big_rocks.size()] };
	}
	Names stones;
	stones.push_back(small[pools.randi() % (int64_t)small.size()]);
	stones.push_back(pick_varied(pools, small, stones[0]));
	String tuft = l.foot_tufts[pools.randi() % (int64_t)l.foot_tufts.size()];
	std::vector<double> places = band_places(key, 1.5, 2.4);
	String last = "";
	for (size_t step = 0; step < places.size(); step++) {
		double along = places[step];
		double gap = gap_of(places, step);
		Rng rng(seed_of(key + String(":") + num((int64_t)step)));
		String piece = pick_varied(rng, boulders, last);
		last = piece;
		int64_t kind = find(boulders, piece);
		double width = gclamp(gap + 0.6, 1.7, 3.0) * rng.randf_range(0.95, 1.12);
		double roll = rng.randf();
		double height = roll < 0.2 ? rng.randf_range(0.7, 1.0) : roll < 0.8 ? rng.randf_range(1.1, 1.8) : rng.randf_range(1.8, 2.3);
		double depth = width * rng.randf_range(0.75, 1.05);
		double tx = rng.randf_range(-0.1, 0.1);
		double ty = rng.randf_range(0.0, GD_TAU);
		double tz = rng.randf_range(-0.1, 0.1);
		Vector3 turn(tx, ty, tz);
		double jitter = rng.randf_range(-0.45, 0.45);
		int64_t shade = c.stone_shades[kind % 2];
		Variant tone = c.tones[kind < 2 ? 0 : 1];
		rng.randi();
		rng.randf();
		if (band_steep_at(c, along)) {
			continue;
		}
		Vector2 band = band_range(c, along);
		double middle = ((double)band.x + (double)band.y) * 0.5 + jitter;
		if (has(l.flat, piece) && !band_flat_ok(c, along, middle)) {
			piece = boulders[2];
		}
		Piece mesh = kit_mesh(c, piece);
		if (!mesh.ok()) {
			continue;
		}
		height *= glerp(0.6, 1.0, ginvlerp(0.35, 1.0, band_open(c, along, false)));
		if ((double)rock_size(mesh, width, height / 0.85, depth).y * 0.85 < gmin(height, 1.0) && !stout.empty() && !has(stout, piece)) {
			piece = stout[step % stout.size()];
			mesh = kit_mesh(c, piece);
			if (!mesh.ok()) {
				continue;
			}
		}
		double fit = band_fit(c, along, gmax(width, depth) * 1.2) / 1.2;
		if (fit < 0.7) {
			continue;
		}
		depth *= gmin(fit / width, 1.0);
		width = gmin(width, fit);
		band_piece(c, piece, "boulder", mesh, token_shaded(mesh, shade, tone), rock_size(mesh, width, height / 0.85, depth), turn, along, middle,
				MAX_BANK_LEAN, 0.15);
	}
	std::vector<double> taken;
	int64_t big_count = pools.randi_range(1, 3);
	for (int64_t i = 0; i < big_count; i++) {
		double along = pools.randf_range(-6.0, 6.0);
		double height = pools.randf_range(2.4, 3.4);
		double width = pools.randf_range(2.8, 3.8);
		double tx = pools.randf_range(-0.08, 0.08);
		double ty = pools.randf_range(0.0, GD_TAU);
		double tz = pools.randf_range(-0.08, 0.08);
		Vector3 turn(tx, ty, tz);
		String piece = bigs[pools.randi() % (int64_t)bigs.size()];
		int64_t shade = c.stone_shades[0];
		Variant tone = c.tones[1];
		pools.randi();
		pools.randi();
		double jitter = pools.randf_range(-0.3, 0.3);
		bool near_taken = false;
		for (double t : taken) {
			near_taken = near_taken || std::fabs(t - along) < 3.0;
		}
		if (near_taken || band_steep_at(c, along)) {
			continue;
		}
		Vector2 band = band_range(c, along);
		double middle = ((double)band.x + (double)band.y) * 0.5 + jitter;
		if (has(l.flat, piece) && !band_flat_ok(c, along, middle, 1.8)) {
			piece = boulders[2];
		}
		Piece mesh = kit_mesh(c, piece);
		if (!mesh.ok()) {
			continue;
		}
		if (band_piece(c, piece, "big", mesh, token_shaded(mesh, shade, tone), rock_size(mesh, width, height / 0.82, width * 0.85), turn, along,
					middle, MAX_BANK_LEAN, 0.18)
						.ok) {
			taken.push_back(along);
		}
	}
	band_rubble(c, pools, stones, boulders[2], tuft);
}

// --- The hillside (band_steep(), band_hillside(), band_hill_across(), band_on_hillside()) ---

Ctx band_hillside(const Ctx &c) {
	Ctx hill = c;
	double into = -(double)c.normal.dot(c.across_axis);
	bool deep_high = into > 0.0 ? c.hill_mine : c.hill_theirs;
	bool deep_low = into > 0.0 ? c.hill_theirs : c.hill_mine;
	if (c.high > 0.0 && deep_high) {
		hill.high = STEEP_REACH;
		hill.abs_high = STEEP_REACH;
	}
	if (c.low < 0.0 && deep_low) {
		hill.low = -STEEP_REACH;
		hill.abs_low = -STEEP_REACH;
	}
	return hill;
}

double band_hill_across(const Ctx &c, const Ctx &hill, Rng &rng, double along) {
	bool wide = rng.randf() < 0.33;
	double at = rng.randf();
	Vector2 limits = band_limits(wide ? hill : c, along);
	return glerp(limits.x, limits.y, at);
}

bool band_on_hillside(const Ctx &c, const Ctx &hill, Vector2 spot, double keep) {
	Vector2 limits = band_limits(hill, spot.x);
	if (spot.y < limits.x || spot.y > limits.y) {
		return false;
	}
	if (!band_hill_at(c, spot.x)) {
		return false;
	}
	Vector3 at = band_at(c, spot.x, spot.y);
	if (std::fabs((double)spot.y) > BAND_REACH
			&& (double)site_slope(c, at, c.axis, c.across_axis, 0.5).length() < BAND_HILL_DROP / (BAND_REACH * 2.0) * 0.75) {
		return false;
	}
	double clump = gclamp(hedge_noise(band_map(c, at) * 0.3f + Vector2(71.3, -12.9)) * 0.9 + 0.5, 0.0, 1.0);
	return keep < 0.35 + clump * 0.65;
}

bool near_any(const std::vector<Vector3> &standing, Vector2 spot, double distance) {
	for (const Vector3 &o : standing) {
		if (Vector2(o.x, o.y).distance_to(spot) < distance) {
			return true;
		}
	}
	return false;
}

void band_steep(Ctx &c, bool wooded) {
	const Lists &l = lists();
	String key = c.key + String(":steep");
	bool hedge = c.kind == "hedge";
	int side = c.side;
	Rng pools(seed_of(key + String(":pools")));
	Names trees = kit_present(c, wooded ? l.conifers : l.broadleaves, wooded ? l.key_conifers : l.key_broad);
	if ((has(c.lands, "FOREST") || has(c.lands, "BRUSH")) && !wooded) {
		Names more = kit_present(c, l.conifers, l.key_conifers);
		trees.insert(trees.end(), more.begin(), more.end());
	}
	Names kinds;
	if (!trees.empty()) {
		kinds.push_back(trees[pools.randi() % (int64_t)trees.size()]);
		kinds.push_back(pick_varied(pools, trees, kinds[0]));
	}
	String first = l.hedge_scrub[pools.randi() % (int64_t)l.hedge_scrub.size()];
	Names scrubs{ first, pick_varied(pools, l.hedge_scrub, first) };
	String under = l.undergrowth[pools.randi() % (int64_t)l.undergrowth.size()];
	Names round_rocks = kit_present(c, l.round_rocks, l.key_round);
	Names boulders;
	if (!round_rocks.empty()) {
		boulders.push_back(round_rocks[pools.randi() % (int64_t)round_rocks.size()]);
		boulders.push_back(pick_varied(pools, round_rocks, boulders[0]));
	}
	std::vector<double> places = band_places(key, 1.7, 2.5);
	bool any = false;
	for (size_t step = 0; step < places.size(); step++) {
		double along = places[step];
		double gap = gap_of(places, step);
		Rng rng(seed_of(key + String(":") + num((int64_t)step)));
		double draws[8];
		for (int i = 0; i < 8; i++) {
			draws[i] = rng.randf();
		}
		if (!(band_steep_at(c, along) || band_steep_at(c, along - 1.0) || band_steep_at(c, along + 1.0))) {
			any = any || band_hill_at(c, along);
			continue;
		}
		any = true;
		Vector2 band = band_range(c, along);
		double middle = ((double)band.x + (double)band.y) * 0.5 + (draws[4] - 0.5) * 0.8;
		if (hedge || draws[0] < 0.55) {
			int which = draws[1] < 0.5 ? 0 : 1;
			Piece mesh = kit_hedge(c, scrubs[which]);
			if (mesh.ok()) {
				double high = hedge ? glerp(0.7, 1.1, draws[2]) : glerp(0.5, 0.8, draws[2]);
				Vector3 size(hedge ? gclamp(gap + 0.8, 1.6, 2.8) : glerp(1.4, 2.2, draws[3]), high / 0.75, glerp(0.8, 1.3, draws[3]));
				Vector3 turn = hedge_turn(side, rng, 0.03);
				band_piece(c, scrubs[which], "scrub", mesh, token_hedge(mesh, c.shades[which]), size, turn, along, middle, MAX_BANK_LEAN, 0.25);
			}
		}
		if (!hedge && !boulders.empty()) {
			int which = draws[5] < 0.5 ? 0 : 1;
			Piece mesh = kit_mesh(c, boulders[which]);
			double width = gmax(glerp(1.3, 2.4, draws[6]), gap + 0.5);
			if (mesh.ok()) {
				band_piece(c, boulders[which], "boulder", mesh, token_shaded(mesh, c.stone_shades[which], c.tones[0]),
						rock_size(mesh, width, glerp(0.9, 2.1, draws[7]) / 0.6, width * 0.9), Vector3(0.0, draws[3] * GD_TAU, 0.0), along,
						middle + (draws[2] - 0.5) * 1.6, MAX_BANK_LEAN, 0.4);
			}
		}
	}
	if (!any) {
		return;
	}
	Ctx hill = band_hillside(c);
	std::vector<Vector3> standing;
	int64_t mountains = 0;
	for (const String &land : c.lands) {
		mountains += land == "MOUNTAINS" ? 1 : 0;
	}
	int tree_count = hedge ? 34 : (mountains == 0 ? 10 : mountains == 1 ? 5 : 0);
	for (int i = 0; i < tree_count; i++) {
		if (kinds.empty()) {
			break;
		}
		Rng rng(seed_of(key + String(":tree:") + num(i)));
		double along = rng.randf_range(-7.8, 7.8);
		double across = band_hill_across(c, hill, rng, along);
		Vector2 spot(along, across);
		String piece = kinds[rng.randf() < 0.6 ? 0 : 1];
		const Vector2 span = rng.randf() < 0.75 ? lists().trees.band_tree : lists().trees.young_tree;
		double tall = rng.randf_range(span.x, span.y);
		if (!hedge) {
			tall *= 0.8;
		}
		double yaw = rng.randf_range(0.0, GD_TAU);
		double keep = rng.randf();
		if (!band_on_hillside(c, hill, spot, keep) || near_any(standing, spot, 1.5)) {
			continue;
		}
		Piece mesh = kit_mesh(c, piece);
		if (!mesh.ok()) {
			continue;
		}
		Placed placed = band_piece(hill, piece, "tree", mesh, Variant(), mesh.bounds.size * (float)(tall / gmax(mesh.bounds.size.y, 0.01)),
				Vector3(0.0, yaw, 0.0), spot.x, spot.y, 0.0, 0.12 / tall, 0.3);
		if (placed.ok) {
			standing.push_back(Vector3(placed.along, placed.across, 1.0));
		}
	}
	int low_count = hedge ? 26 : 24;
	for (int i = 0; i < low_count; i++) {
		Rng rng(seed_of(key + String(":low:") + num(i)));
		double along = rng.randf_range(-7.8, 7.8);
		double across = band_hill_across(c, hill, rng, along);
		Vector2 spot(along, across);
		double roll = rng.randf();
		double keep = rng.randf();
		double size = rng.randf_range(0.8, 1.4);
		double high = rng.randf_range(0.5, 1.0);
		Vector3 turn = hedge_turn(side, rng, 0.03);
		if (!band_on_hillside(c, hill, spot, keep) || near_any(standing, spot, 0.9)) {
			continue;
		}
		Placed placed;
		if (roll < 0.45) {
			int which = roll < 0.22 ? 0 : 1;
			Piece mesh = kit_hedge(c, scrubs[which]);
			if (mesh.ok()) {
				placed = band_piece(hill, scrubs[which], "scrub", mesh, token_hedge(mesh, c.shades[which]), Vector3(size * 1.5, high / 0.75, size), turn,
						spot.x, spot.y, MAX_BANK_LEAN, 0.25);
			}
		} else if (roll < 0.75 || boulders.empty()) {
			Piece mesh = kit_mesh(c, under);
			if (mesh.ok()) {
				placed = band_piece(hill, under, "undergrowth", mesh, token_kit(mesh), mesh.bounds.size * (float)(size / gmax(mesh.bounds.size.x, 0.01)),
						Vector3(0.0, turn.y, 0.0), spot.x, spot.y, MAX_HEDGE_LEAN, 0.1);
			}
		} else {
			int which = roll < 0.87 ? 0 : 1;
			Piece mesh = kit_mesh(c, boulders[which]);
			double tall = keep < 0.5 ? high * 0.8 : high * 2.2;
			if (mesh.ok()) {
				placed = band_piece(hill, boulders[which], "boulder", mesh, token_shaded(mesh, c.stone_shades[which], c.tones[0]),
						rock_size(mesh, tall * 1.4, tall / 0.6, tall * 1.2), Vector3(0.0, turn.y, 0.0), spot.x, spot.y, MAX_BANK_LEAN, 0.4);
			}
		}
		if (placed.ok) {
			standing.push_back(Vector3(placed.along, placed.across, 0.0));
		}
	}
}

// --- The finer kinds the readings name (SideKindBands, src/runtime/rooms/side_kind_bands.gd) ---

constexpr double CLIFF_RISE = 1.0;
constexpr double FENCE_HIGH = 1.25;
constexpr double FENCE_BEND = 1.1;
const double FENCE_LEAN = 12.0 * (GD_PI / 180.0);
const double CRAG_HIGH_X = f32(0.7), CRAG_HIGH_Y = f32(1.4);
constexpr double BANK_HIGH = 0.95;
constexpr double BANK_STEP = 0.5;
constexpr int BANK_COLUMNS = 8;
constexpr double BANK_JUMP = 0.6;
constexpr double BANK_SINK = 0.06;

Variant token_shaded_white(const Piece &p, int64_t shade) {
	return token_shaded(p, shade, godot::Color(1, 1, 1, 1));
}

Vector3 turn_of(Rng &rng, double tip_x, double tip_z) {
	double x = rng.randf_range(-tip_x, tip_x);
	double y = rng.randf_range(0.0, GD_TAU);
	double z = rng.randf_range(-tip_z, tip_z);
	return Vector3(x, y, z);
}

bool rises(const Ctx &c) {
	if (c.floors_apart >= CLIFF_RISE) {
		return true;
	}
	const double alongs[3] = { -GRID * 0.25, 0.0, GRID * 0.25 };
	for (double along : alongs) {
		Vector2 limits = band_limits(c, along);
		double near = site_ground(c, band_at(c, along, gmax(limits.x, -BAND_REACH)));
		double far = site_ground(c, band_at(c, along, gmin(limits.y, BAND_REACH)));
		if (std::fabs(far - near) >= CLIFF_RISE) {
			return true;
		}
	}
	return false;
}

void cliff(Ctx &c) {
	const Lists &l = lists();
	String key = c.key + String(":cliff");
	double tall = c.tall;
	Rng pools(seed_of(key + String(":pools")));
	Names crags = kit_present(c, l.cliff_rocks, l.key_cliff);
	Names round_rocks = kit_present(c, l.round_rocks, l.key_round);
	Names small = kit_pool(c, "stones");
	if (c.out->missed) {
		return;
	}
	if (crags.empty() || round_rocks.empty() || small.empty() || !rises(c)) {
		c.style = "";
		c.style_cleared = true;
		band_rocks(c);
		band_steep(c, c.wooded);
		return;
	}
	Names mine{ crags[pools.randi() % (int64_t)crags.size()] };
	mine.push_back(pick_varied(pools, crags, mine[0]));
	mine.push_back(pick_varied(pools, crags, mine[1]));
	Names stones{ small[pools.randi() % (int64_t)small.size()] };
	stones.push_back(pick_varied(pools, small, stones[0]));
	String tuft = l.foot_tufts[pools.randi() % (int64_t)l.foot_tufts.size()];
	std::vector<double> places = band_places(key, 1.2, 1.9);
	String last = "";
	for (size_t step = 0; step < places.size(); step++) {
		double along = places[step];
		double gap = gap_of(places, step);
		Rng rng(seed_of(key + String(":") + num((int64_t)step)));
		String piece = pick_varied(rng, mine, last);
		last = piece;
		double extra = rng.randf_range(0.8, 1.8) * tall;
		double roll = rng.randf();
		Vector3 turn = turn_of(rng, 0.07, 0.07);
		Vector3 upper_turn = turn_of(rng, 0.09, 0.09);
		String upper_piece = mine[rng.randi() % (int64_t)mine.size()];
		int64_t shade = c.stone_shades[step % 2];
		Variant tone = c.tones[roll < 0.7 ? 0 : 1];
		Vector2 band = band_range(c, along);
		Vector2 limits = band_limits(c, along);
		double near_x = gclamp(band.x, limits.x, limits.y);
		double near_y = gclamp(band.y, limits.x, limits.y);
		double ground_x = site_ground(c, band_at(c, along, near_x), true);
		double ground_y = site_ground(c, band_at(c, along, near_y), true);
		double high = gmax(ground_x, ground_y);
		double low_edge = ground_x < ground_y ? near_x : near_y;
		double high_edge = ground_x < ground_y ? near_y : near_x;
		double middle = ((double)band.x + (double)band.y) * 0.5;
		double lower = glerp(middle, low_edge, 0.3) + rng.randf_range(-0.45, 0.45);
		double here = site_ground(c, band_at(c, along, lower), true);
		double open = glerp(0.55, 1.0, ginvlerp(0.35, 1.0, band_open(c, along)));
		double height = gclamp(high - here + extra, 1.4 * tall, 7.5);
		if (roll > 0.85) {
			height *= 0.65;
		} else if (roll < 0.12) {
			height += 0.8 * tall;
		}
		height *= open;
		Piece mesh = kit_mesh(c, piece);
		if (!mesh.ok()) {
			continue;
		}
		double width = gclamp(gmax(gap + 0.5, height * 0.7), 1.5, 3.8);
		double fit = band_fit(c, along, width * 1.1) / 1.1;
		if (fit < 0.8) {
			continue;
		}
		double depth = gclamp(width * rng.randf_range(0.65, 0.95), 1.0, gmax(((double)band.y - (double)band.x) * 0.7, 1.0));
		Placed face = band_piece(c, piece, "big", mesh, token_shaded(mesh, shade, tone), Vector3(fit, gmin(height, fit * 2.0) / 0.88, depth), turn,
				along, lower, MAX_BANK_LEAN * 0.5, 0.12);
		double rest = high - here + extra * 0.5 - gmin(height, fit * 2.0);
		Piece upper = kit_mesh(c, upper_piece);
		if (!face.ok || rest < 0.6 || !upper.ok()) {
			continue;
		}
		double up_height = gclamp(rest + extra * 0.5, 1.0, 3.6) * open;
		double up_width = band_fit(c, along, gclamp(up_height * 0.9, 1.2, 3.0));
		if (up_width < 0.8) {
			continue;
		}
		double up_along = along + rng.randf_range(-0.4, 0.4);
		band_piece(c, upper_piece, "big", upper, token_shaded(upper, shade, tone), Vector3(up_width, up_height / 0.88, up_width * 0.8), upper_turn,
				up_along, glerp(middle, high_edge, 0.45), MAX_BANK_LEAN * 0.5, 0.15);
	}
	band_rubble(c, pools, stones, round_rocks[0], tuft);
}

void scree(Ctx &c) {
	const Lists &l = lists();
	String key = c.key + String(":scree");
	double tall = c.tall;
	Names small = kit_pool(c, "stones");
	Names round_rocks = kit_present(c, l.round_rocks, l.key_round);
	Names boulders = kit_pool(c, "boulders");
	if (small.empty() || round_rocks.empty()) {
		band_rocks(c);
		return;
	}
	std::vector<double> places = band_places(key, 0.7, 1.3);
	for (size_t step = 0; step < places.size(); step++) {
		double along = places[step];
		Rng rng(seed_of(key + String(":") + num((int64_t)step)));
		int64_t count = rng.randi_range(1, 3);
		Vector2 spot = band_map(c, band_at(c, along, 0.0));
		if (hedge_noise(spot * 0.27f + Vector2(3.1, 9.3)) > 0.45) {
			continue;
		}
		Vector2 band = band_range(c, along);
		double open = glerp(0.6, 1.0, ginvlerp(0.35, 1.0, band_open(c, along)));
		for (int64_t i = 0; i < count; i++) {
			bool big = i == 0 && !boulders.empty() && rng.randf() < 0.2;
			String piece;
			if (big) {
				piece = boulders[rng.randi() % (int64_t)boulders.size()];
			} else if (rng.randf() < 0.65) {
				piece = small[rng.randi() % (int64_t)small.size()];
			} else {
				piece = round_rocks[rng.randi() % (int64_t)round_rocks.size()];
			}
			double height = (big ? rng.randf_range(0.8, 1.3) : rng.randf_range(0.25, 0.6)) * tall * open;
			double width = height * rng.randf_range(1.3, 2.2);
			double across = rng.randf_range(band.x, band.y);
			double at = along + rng.randf_range(-0.5, 0.5);
			Vector3 turn = turn_of(rng, 0.15, 0.15);
			if (has(l.flat, piece) && !band_flat_ok(c, at, across, 0.8)) {
				piece = round_rocks[0];
			}
			Piece mesh = kit_mesh(c, piece);
			if (!mesh.ok()) {
				continue;
			}
			band_piece(c, piece, big ? "boulder" : "rubble", mesh, token_shaded(mesh, c.stone_shades[i % 2], c.tones[i % 2]),
					rock_size(mesh, width, height, width * 0.85), turn, at, across, MARK_SCREE_LEAN, 0.25);
		}
	}
}

void crag(Ctx &c) {
	const Lists &l = lists();
	String key = c.key + String(":crag");
	double tall = c.tall;
	Rng pools(seed_of(key + String(":pools")));
	Names crags = kit_present(c, l.crag_rocks, l.key_crag);
	Names boulders = kit_pool(c, "boulders");
	Names small = kit_pool(c, "stones");
	Names round_rocks = kit_present(c, l.round_rocks, l.key_round);
	if (crags.empty() || small.empty() || round_rocks.empty()) {
		band_rocks(c);
		return;
	}
	Names mine{ crags[pools.randi() % (int64_t)crags.size()] };
	mine.push_back(pick_varied(pools, crags, mine[0]));
	mine.push_back(pick_varied(pools, crags, mine[1]));
	String tuft = l.foot_tufts[pools.randi() % (int64_t)l.foot_tufts.size()];
	std::vector<double> places = band_places(key, 1.3, 2.3);
	String last = "";
	for (size_t step = 0; step < places.size(); step++) {
		double along = places[step];
		Rng rng(seed_of(key + String(":") + num((int64_t)step)));
		bool boulder = !boulders.empty() && rng.randf() < 0.3;
		String piece = boulder ? boulders[rng.randi() % (int64_t)boulders.size()] : pick_varied(rng, mine, last);
		double roll = rng.randf();
		double height = rng.randf_range(CRAG_HIGH_X, CRAG_HIGH_Y) * tall;
		double width = rng.randf_range(1.1, 1.9);
		double jitter = rng.randf_range(-0.45, 0.45);
		Vector3 turn = turn_of(rng, 0.08, 0.08);
		Variant tone = c.tones[rng.randf() < 0.7 ? 0 : 1];
		int64_t shade = c.stone_shades[step % 2];
		int64_t foot_count = rng.randi_range(1, 3);
		int64_t foot_seed = rng.randi();
		double depth_share = rng.randf_range(0.6, 0.9);
		Vector2 spot = band_map(c, band_at(c, along, 0.0));
		if (hedge_noise(spot * 0.19f + Vector2(-14.3, 6.6)) > 0.42 || band_steep_at(c, along)) {
			continue;
		}
		if (roll < 0.15) {
			height *= 0.55;
		} else if (roll > 0.88) {
			height += 0.35 * tall;
		}
		double open = gclamp(ginvlerp(0.35, 1.0, band_open(c, along)), 0.0, 1.0);
		if (open < 0.15) {
			continue;
		}
		height *= glerp(0.45, 1.0, open);
		Piece mesh = kit_mesh(c, piece);
		if (!mesh.ok()) {
			continue;
		}
		Vector2 band = band_range(c, along);
		double middle = ((double)band.x + (double)band.y) * 0.5 + jitter;
		double fit = band_fit(c, along, width);
		if (fit < 0.8) {
			continue;
		}
		Placed body = band_piece(c, piece, boulder ? "boulder" : "big", mesh, token_shaded(mesh, shade, tone),
				rock_size(mesh, fit, height, fit * depth_share), turn, along, middle, MAX_BANK_LEAN * 0.5, 0.15);
		if (!body.ok) {
			continue;
		}
		last = piece;
		Rng foot((uint64_t)foot_seed);
		double towards = hedge_noise(spot * 0.09f + Vector2(31.7, -2.2)) > 0.0 ? 1.0 : -1.0;
		double edge = body.across + towards * (double)body.half.y;
		for (int64_t i = 0; i < foot_count; i++) {
			String stone;
			if (foot.randf() < 0.7) {
				stone = small[foot.randi() % (int64_t)small.size()];
			} else {
				stone = round_rocks[foot.randi() % (int64_t)round_rocks.size()];
			}
			double high = foot.randf_range(0.2, 0.5);
			double at = along + foot.randf_range(-0.9, 0.9);
			double across = edge + towards * foot.randf_range(0.0, 0.9);
			Vector3 stone_turn = turn_of(foot, 0.15, 0.15);
			double spread = high * foot.randf_range(1.3, 2.0);
			if (has(l.flat, stone) && !band_flat_ok(c, at, across, 0.8)) {
				stone = round_rocks[0];
			}
			Piece pebble = kit_mesh(c, stone);
			if (!pebble.ok()) {
				continue;
			}
			band_piece(c, stone, "rubble", pebble, token_shaded(pebble, shade, tone), rock_size(pebble, spread, high, spread * 0.85), stone_turn, at,
					across, MARK_SCREE_LEAN, 0.25);
		}
	}
	band_rubble(c, pools, small, round_rocks[0], tuft);
}

void bank(Ctx &c) {
	String key = c.key + String(":bank");
	double tall = c.tall;
	Variant tone = c.ground_tone;
	Vector3 normal = c.normal;
	Vector3 across_axis = c.across_axis;
	double lift = c.lift;
	double edge_at = (normal * (float)GRID * 0.5f).dot(across_axis);
	double into = -(double)normal.dot(across_axis);
	double first = gmax(gmax(-GRID * 0.5, c.ends.x), gmax(c.part.x, c.span.x));
	double final = gmin(gmin(GRID * 0.5, c.ends.y), gmin(c.part.y, c.span.y));
	if (final - first < BANK_STEP * 2.0) {
		return;
	}
	int64_t rows = (int64_t)std::ceil((final - first) / BANK_STEP);
	godot::PackedVector3Array points;
	PackedFloat32Array grounds;
	godot::PackedColorArray colours;
	PackedFloat32Array heights;
	Array ridge;
	double depth = 0.0;
	for (int64_t row = 0; row < rows + 1; row++) {
		double along = glerp(first, final, (double)row / rows);
		Vector2 spot = band_map(c, band_at(c, along, 0.0));
		double swell = glerp(0.6, 1.15, gclamp(hedge_noise(spot * 0.17f + Vector2(8.3, -21.4)) * 0.8 + 0.5, 0.0, 1.0));
		double uneven = 1.0 + 0.14 * hedge_noise(spot * 0.85f + Vector2(-3.7, 12.9));
		double gap = 1.0 - gsmooth(0.2, 0.45, hedge_noise(spot * 0.12f + Vector2(19.1, 4.4)));
		double open = gclamp(ginvlerp(0.35, 1.0, band_open(c, along)), 0.0, 1.0);
		double clear = 1.0;
		for (const Vector2 &kept : c.gaps) {
			clear = gmin(clear, gsmooth(0.0, 1.2, gmax((double)kept.x - along, along - (double)kept.y)));
		}
		double height = BANK_HIGH * tall * swell * uneven * gap * gsmooth(0.0, 1.0, open) * clear;
		if (band_steep_at(c, along)) {
			height = 0.0;
		}
		Vector2 band = band_range(c, along);
		Vector2 limits = band_limits(c, along);
		double half = gclamp(((double)band.y - (double)band.x) * 0.5, 0.9, 2.4);
		double middle = ((double)band.x + (double)band.y) * 0.5 + hedge_noise(spot * 0.33f + Vector2(17.7, -9.1)) * half * 0.6;
		double low = gmax(middle - half, limits.x);
		double high = gmin(middle + half, limits.y);
		double crest = 0.5 + 0.3 * hedge_noise(spot * 0.45f + Vector2(-40.2, 2.8));
		double shade = 0.95 + 0.05 * hedge_noise(spot * 0.5f + Vector2(5.5, 5.5));
		heights.push_back(height);
		for (int column = 0; column < BANK_COLUMNS + 1; column++) {
			double t = (double)column / BANK_COLUMNS;
			double rise = gsmooth(0.0, 1.0, t < crest ? t / crest : (1.0 - t) / (1.0 - crest));
			Vector3 at = band_at(c, along, glerp(low, high, t));
			double ground = site_ground(c, at, true);
			grounds.push_back(ground);
			double sink = column == 0 || column == BANK_COLUMNS ? BANK_SINK : 0.0;
			points.push_back(Vector3(at.x, ground + height * rise - sink - lift, at.z));
			double tint = shade * glerp(0.93, 1.0, rise);
			colours.push_back(godot::Color(tint, tint, tint));
			if (height > 0.05) {
				double off = (double)at.dot(across_axis) - edge_at;
				depth = gmax(depth, into > 0.0 ? off : -off);
			}
		}
		if (height > 0.15) {
			Vector3 top = band_at(c, along, glerp(low, high, crest));
			ridge.push_back(Transform3D(Basis(), Vector3(top.x, site_ground(c, top, true) + height - lift, top.z)));
		}
	}
	godot::PackedInt32Array indices;
	int64_t stride = BANK_COLUMNS + 1;
	for (int64_t row = 0; row < rows; row++) {
		if ((double)heights[row] <= 0.04 && (double)heights[row + 1] <= 0.04) {
			continue;
		}
		for (int64_t column = 0; column < BANK_COLUMNS; column++) {
			int64_t a = row * stride + column;
			int64_t b = a + 1;
			int64_t cc = a + stride;
			int64_t d = cc + 1;
			double ga = grounds[a], gb = grounds[b], gc = grounds[cc], gd = grounds[d];
			double jump = gmax(gmax(std::fabs(ga - gb), std::fabs(gc - gd)), gmax(std::fabs(ga - gc), std::fabs(gb - gd)));
			if (jump > BANK_JUMP) {
				continue;
			}
			AABB box = AABB(points[a], Vector3()).expand(points[b]).expand(points[cc]).expand(points[d]);
			box.position.y = (double)box.position.y + lift;
			if (band_blocked(c, box).has_area()) {
				continue;
			}
			if ((points[b] - points[a]).cross(points[cc] - points[a]).y < 0.0f) {
				const int32_t order[6] = { (int32_t)a, (int32_t)b, (int32_t)cc, (int32_t)b, (int32_t)d, (int32_t)cc };
				for (int32_t k : order) {
					indices.push_back(k);
				}
			} else {
				const int32_t order[6] = { (int32_t)a, (int32_t)cc, (int32_t)b, (int32_t)b, (int32_t)cc, (int32_t)d };
				for (int32_t k : order) {
					indices.push_back(k);
				}
			}
		}
	}
	if (indices.is_empty()) {
		return;
	}
	c.out->depth = gmax(c.out->depth, depth);
	Array material;
	material.push_back((int64_t)3);
	material.push_back(tone);
	Dictionary strip;
	strip["points"] = points;
	strip["colours"] = colours;
	strip["indices"] = indices;
	strip["material"] = material;
	strip["role"] = "mound";
	strip["ridge"] = ridge;
	strip["key"] = key;
	c.out->strips.push_back(strip);
}

void ruin(Ctx &c) {
	String key = c.key + String(":ruin");
	int side = c.side;
	double tall = c.tall;
	Piece walls[2] = {kit_mesh(c, RUIN_RUN), kit_mesh(c, RUIN_BREACH)};
	Piece fallen_mesh = kit_mesh(c, RUIN_FALLEN);
	if (!walls[0].ok() || !walls[1].ok() || !fallen_mesh.ok()) {
		band_rocks(c);
		return;
	}
	double base_yaw = side % 2 == 1 ? 0.0 : GD_PI * 0.5;
	Rng start(seed_of(key + String(":start")));
	double along = -GRID * 0.5 + start.randf_range(0.0, 0.4);
	int64_t step = 0;
	while (along < GRID * 0.5) {
		Rng rng(seed_of(key + String(":") + num(step)));
		step += 1;
		const Piece &wall = walls[rng.randf() < RUIN_BREACHES ? 1 : 0];
		Vector3 size = wall.bounds.size;
		bool along_z = size.z > size.x;
		Vector2 here = band_map(c, band_at(c, along, 0.0));
		double course = gclamp(hedge_noise(here * 0.33f + Vector2(2.1, 4.4)) * 0.9 + 0.55, 0.15, 1.0);
		double height = glerp(RUIN_LOW, RUIN_HIGH, course) * tall * rng.randf_range(0.9, 1.1);
		height = height * glerp(0.7, 1.0, ginvlerp(0.35, 1.0, band_open(c, along)));
		double grown = height / size.y;
		double length = (along_z ? size.z : size.x) * grown;
		double centre = along + length * 0.5;
		along += length * rng.randf_range(1.0, 1.15);
		Vector2 spot = band_map(c, band_at(c, centre, 0.0));
		int64_t shade = c.stone_shades[step % 2];
		Variant tone = c.tones[rng.randf() < 0.75 ? 0 : 1];
		double flip = rng.randf() < 0.5 ? GD_PI : 0.0;
		double ty = base_yaw + (along_z ? GD_PI * 0.5 : 0.0) + flip + rng.randf_range(-0.05, 0.05);
		Vector3 turn(0.0, ty, 0.0);
		Vector2 limits = band_limits(c, centre);
		double across = gclamp(rng.randf_range(-0.2, 0.2), (double)limits.x + 0.4, gmax((double)limits.y - 0.4, (double)limits.x + 0.4));
		bool whole = hedge_noise(spot * 0.21f + Vector2(-5.3, 8.8)) <= 0.4 && rng.randf() >= 0.1;
		if (whole && band_fit(c, centre, length) >= 0.9) {
			band_piece(c, RUIN_RUN, "body", wall, token_shaded(wall, shade, tone), size * (float)grown, turn, centre, across,
					4.0 * (GD_PI / 180.0), 0.06);
		}
		if (rng.randf() < RUIN_FALLS) {
			Vector3 fallen_size = fallen_mesh.bounds.size;
			double fallen_grown = rng.randf_range(0.35, 0.6) / fallen_size.y;
			double towards = rng.randf() < 0.5 ? -1.0 : 1.0;
			Vector3 fallen_turn(0.0, rng.randf_range(0.0, GD_TAU), 0.0);
			double fallen_along = centre + rng.randf_range(-0.8, 0.8);
			double fallen_across = across + towards * rng.randf_range(0.9, 1.6);
			band_piece(c, RUIN_FALLEN, "rubble", fallen_mesh, token_shaded(fallen_mesh, shade, tone), fallen_size * (float)fallen_grown,
					fallen_turn, fallen_along, fallen_across, MAX_BANK_LEAN, 0.1);
		}
	}
}

void thorns(Ctx &c) {
	const Lists &l = lists();
	String key = c.key + String(":thorns");
	int side = c.side;
	double tall = c.tall;
	if (tall > 1.0) {
		band_thicket(c, false);
		return;
	}
	const Names &bodies = l.thorn_bodies;
	std::vector<double> places = band_places(key, 0.9, 1.5);
	for (size_t step = 0; step < places.size(); step++) {
		double along = places[step];
		Rng rng(seed_of(key + String(":") + num((int64_t)step)));
		Vector2 spot = band_map(c, band_at(c, along, 0.0));
		String piece = bodies[rng.randi() % (int64_t)bodies.size()];
		String low_piece = l.thorn_pieces[rng.randi() % (int64_t)l.thorn_pieces.size()];
		double height = glerp(0.9, 1.6, gclamp(hedge_noise(spot * 0.17f + Vector2(13.7, -2.9)) * 0.9 + 0.5, 0.0, 1.0));
		height = height * rng.randf_range(0.85, 1.15) * tall;
		Vector3 turn = hedge_turn(side, rng, 0.08);
		Vector3 low_turn = hedge_turn(side, rng, 0.06);
		double second = rng.randf();
		double towards = rng.randf() < 0.5 ? -1.0 : 1.0;
		double jitter = rng.randf_range(-0.4, 0.4);
		double asked = rng.randf_range(1.3, 2.2);
		double shift = rng.randf_range(-0.5, 0.5);
		int64_t shade = c.shades[rng.randi() % (int64_t)c.shades.size()];
		if (band_steep_at(c, along)) {
			continue;
		}
		Vector2 band = band_range(c, along);
		height *= glerp(0.6, 1.0, ginvlerp(0.35, 1.0, band_open(c, along, false)));
		Piece mesh = kit_hedge(c, piece);
		if (!mesh.ok()) {
			continue;
		}
		double gap = gap_of(places, step);
		double width = band_fit(c, along, gmax(asked, gap + 1.4));
		if (width < 0.7) {
			continue;
		}
		double depth = gclamp(((double)band.y - (double)band.x) * 0.55, 1.0, 2.2);
		double middle = ((double)band.x + (double)band.y) * 0.5;
		Placed body = band_piece(c, piece, "body", mesh, token_hedge(mesh, shade), Vector3(width, height / 0.85, depth), turn, along, middle + jitter,
				MAX_HEDGE_LEAN, 0.15);
		if (!body.ok) {
			body = band_piece(c, piece, "body", mesh, token_hedge(mesh, shade), Vector3(width, height / 0.85, 1.0), turn, along, middle, MAX_HEDGE_LEAN,
					0.15);
		}
		if (!body.ok || second > 0.85) {
			continue;
		}
		double edge = body.across + towards * (double)body.half.y;
		double room = ((towards > 0.0 ? (double)band.y : (double)band.x) - edge) * towards;
		Piece low = kit_hedge(c, low_piece);
		double long_ = band_fit(c, along + shift, width * 0.85);
		if (room < 0.3 || !low.ok() || long_ < 0.6) {
			continue;
		}
		double reach = gclamp(room + 0.3, 0.8, 1.8);
		band_piece(c, low_piece, "fringe", low, token_hedge(low, shade), Vector3(long_, height * 0.65 / 0.85, reach), low_turn, along + shift,
				edge + towards * (reach * 0.5 - 0.3), MAX_HEDGE_LEAN, 0.15);
	}
}

void brush(Ctx &c) {
	const Lists &l = lists();
	String key = c.key + String(":brush");
	int side = c.side;
	double tall = c.tall;
	Names leafy = kit_present(c, l.leafy_hedges, l.key_leafy);
	std::vector<double> places = band_places(key, 1.0, 1.9);
	for (size_t step = 0; step < places.size(); step++) {
		double along = places[step];
		Rng rng(seed_of(key + String(":") + num((int64_t)step)));
		Vector2 spot = band_map(c, band_at(c, along, 0.0));
		bool scrub = leafy.empty() || rng.randf() < 0.55;
		String piece = scrub ? l.hedge_scrub[rng.randi() % (int64_t)l.hedge_scrub.size()] : leafy[rng.randi() % (int64_t)leafy.size()];
		double height = rng.randf_range(0.7, 1.4) * tall;
		double width = rng.randf_range(1.0, 1.8);
		double pick = rng.randf();
		double at = along + rng.randf_range(-0.4, 0.4);
		int64_t shade = c.shades[rng.randi() % (int64_t)c.shades.size()];
		Vector3 turn = hedge_turn(side, rng, 0.06);
		if (hedge_noise(spot * 0.19f + Vector2(7.7, -3.1)) > 0.3 || band_steep_at(c, along)) {
			continue;
		}
		Vector2 band = band_range(c, along);
		double across = (double)band.y - (double)band.x > 0.8 ? glerp((double)band.x + 0.4, (double)band.y - 0.4, pick)
															   : ((double)band.x + (double)band.y) * 0.5;
		height *= glerp(0.6, 1.0, ginvlerp(0.35, 1.0, band_open(c, along, false)));
		if (scrub) {
			Piece mass = kit_hedge(c, piece);
			double long_ = band_fit(c, at, width);
			if (!mass.ok() || long_ < 0.6) {
				continue;
			}
			band_piece(c, piece, "fringe", mass, token_hedge(mass, shade), Vector3(long_, height / 0.85, long_ * 0.8), turn, at, across, MAX_HEDGE_LEAN,
					0.12);
		} else {
			Piece plant = kit_mesh(c, piece);
			if (!plant.ok()) {
				continue;
			}
			Vector3 native = plant.bounds.size.max(Vector3(1, 1, 1) * 0.01f);
			Vector3 size = native * (float)(height / native.y);
			double widest = gmax(size.x, size.z);
			if (band_fit(c, at, widest) < widest) {
				continue;
			}
			band_piece(c, piece, "fringe", plant, token_shaded_white(plant, c.stone_shades[0]), size, Vector3(0.0, turn.y, 0.0), at, across,
					MAX_HEDGE_LEAN, 0.1);
		}
	}
}

void wood_edge(Ctx &c, bool wooded) {
	const Lists &l = lists();
	String key = c.key + String(":wood");
	int side = c.side;
	double tall = c.tall;
	bool high = wooded || has(c.lands, "MOUNTAINS");
	Names trees = kit_present(c, high ? l.conifers : l.broadleaves, high ? l.key_conifers : l.key_broad);
	Names odd = kit_present(c, high ? l.broadleaves : l.conifers, high ? l.key_broad : l.key_conifers);
	Names under = kit_present(c, l.undergrowth, l.key_under);
	if (trees.empty()) {
		band_thicket(c, true);
		return;
	}
	std::vector<double> places = band_places(key, 2.2, 3.6);
	for (size_t step = 0; step < places.size(); step++) {
		double along = places[step];
		Rng rng(seed_of(key + String(":") + num((int64_t)step)));
		String piece;
		if (odd.empty() || rng.randf() < 0.85) {
			piece = trees[rng.randi() % (int64_t)trees.size()];
		} else {
			piece = odd[rng.randi() % (int64_t)odd.size()];
		}
		double height = glerp((double)lists().trees.band_tree.x, (double)lists().trees.band_tree.y, rng.randf()) * tall;
		double yaw = rng.randf_range(0.0, GD_TAU);
		double jitter = rng.randf_range(-1.0, 1.0);
		String mass_piece = l.hedge_wood[rng.randi() % (int64_t)l.hedge_wood.size()];
		double mass_height = rng.randf_range(1.1, 1.8) * tall;
		double mass_width = rng.randf_range(1.6, 2.4);
		double mass_shift = rng.randf_range(-0.6, 0.6);
		Vector3 mass_turn = hedge_turn(side, rng, 0.05);
		double under_roll = rng.randf();
		String under_piece = !under.empty() ? under[rng.randi() % (int64_t)under.size()] : String("");
		double under_size = rng.randf_range(0.6, 1.1);
		double ux = rng.randf_range(-1.0, 1.0);
		double uy = rng.randf();
		Vector2 under_at(ux, uy);
		double log_roll = rng.randf();
		String log_piece = rng.randf() < 0.6 ? "log" : "stump";
		double log_length = rng.randf_range(1.6, 2.4);
		if (band_steep_at(c, along)) {
			continue;
		}
		Vector2 band = band_range(c, along);
		double open = band_open(c, along, false);
		height *= glerp(0.7, 1.0, ginvlerp(0.35, 1.0, open));
		double middle = ((double)band.x + (double)band.y) * 0.5 + jitter * gmin(1.0, ((double)band.y - (double)band.x) * 0.3);
		Piece mesh = kit_mesh(c, piece);
		if (mesh.ok()) {
			Vector3 drawn = mesh.bounds.size * (float)(height / gmax(mesh.bounds.size.y, 0.01));
			double crown = gmax(drawn.x, drawn.z);
			if (band_fit(c, along, crown) >= crown * 0.8) {
				band_piece(c, piece, "tree", mesh, Variant(), drawn, Vector3(0.0, yaw, 0.0), along, middle, 0.0, 0.1 / height, 0.3);
			}
		}
		double between = step + 1 < places.size() ? along + (places[step + 1] - along) * 0.5 : along + 1.2;
		Piece mass = kit_hedge(c, mass_piece);
		double long_ = band_fit(c, between, mass_width);
		if (mass.ok() && long_ >= 0.8) {
			band_piece(c, mass_piece, "body", mass, token_hedge(mass, c.shades[step % c.shades.size()]),
					Vector3(long_, mass_height / 0.85, gclamp(((double)band.y - (double)band.x) * 0.5, 1.0, 2.0)), mass_turn, between,
					((double)band.x + (double)band.y) * 0.5 + mass_shift, MAX_HEDGE_LEAN, 0.15);
		}
		if (!under_piece.is_empty() && under_roll < 0.6) {
			Piece plant = kit_mesh(c, under_piece);
			if (plant.ok()) {
				Vector3 native = plant.bounds.size.max(Vector3(1, 1, 1) * 0.01f);
				band_piece(c, under_piece, "undergrowth", plant, token_kit(plant), native * (float)(under_size / native.y), Vector3(0.0, yaw, 0.0),
						along + (double)under_at.x, glerp(band.x, band.y, under_at.y), MAX_HEDGE_LEAN, 0.05);
			}
		}
		if (log_roll < 0.12) {
			Piece wood = kit_mesh(c, log_piece);
			if (wood.ok()) {
				Vector3 native = wood.bounds.size.max(Vector3(1, 1, 1) * 0.01f);
				Vector3 size = log_piece == "log"
						? Vector3(log_length, log_length * native.y / native.x, log_length * native.z / native.x)
						: native * (float)(0.7 / native.y);
				band_piece(c, log_piece, "log", wood, token_kit(wood), size, Vector3(0.0, (side % 2 == 1 ? 0.0 : GD_PI * 0.5) + yaw * 0.1, 0.0),
						along - 1.0, middle + jitter * 0.5, MAX_BANK_LEAN, 0.2);
			}
		}
	}
}

void fence(Ctx &c) {
	String key = c.key + String(":fence");
	int side = c.side;
	double tall = c.tall;
	Piece mesh = kit_mesh(c, "fence");
	if (!mesh.ok()) {
		band_thicket(c, false);
		return;
	}
	Vector3 native = mesh.bounds.size.max(Vector3(1, 1, 1) * 0.01f);
	double base_yaw = side % 2 == 1 ? 0.0 : GD_PI * 0.5;
	Rng start(seed_of(key + String(":start")));
	double along = -GRID * 0.5 + start.randf_range(0.0, 0.4);
	int64_t step = 0;
	while (along < GRID * 0.5) {
		Rng rng(seed_of(key + String(":") + num(step)));
		step += 1;
		double length = rng.randf_range(1.8, 2.3);
		double centre = along + length * 0.5;
		along += length * rng.randf_range(0.97, 1.0);
		double roll = rng.randf();
		double tx = rng.randf_range(-0.05, 0.05);
		double ty = base_yaw + rng.randf_range(-0.07, 0.07);
		double tz = rng.randf_range(-0.04, 0.04);
		Vector3 turn(tx, ty, tz);
		double height = FENCE_HIGH * tall * rng.randf_range(0.92, 1.06);
		Vector2 spot = band_map(c, band_at(c, centre, 0.0));
		if (roll < 0.04 || hedge_noise(spot * 0.23f + Vector2(11.1, -4.7)) > 0.62) {
			continue;
		}
		if (roll > 0.9) {
			turn.z = (double)turn.z + 0.3 * (roll > 0.95 ? 1.0 : -1.0);
		}
		double fit = band_fit(c, centre, length);
		if (fit < 0.8) {
			continue;
		}
		Vector2 limits = band_limits(c, centre);
		double bend = hedge_noise(spot * 0.29f + Vector2(-23.9, 6.1)) * FENCE_BEND + rng.randf_range(-0.2, 0.2);
		bend = bend * ginvlerp(0.35, 1.0, band_open(c, centre, false));
		double across = gclamp(bend, (double)limits.x + 0.3, gmax((double)limits.y - 0.3, (double)limits.x + 0.3));
		band_piece(c, "fence", "fence", mesh, token_kit(mesh),
				Vector3(fit * 1.03, height, gclamp((double)native.z * height / (double)native.y * 0.6, 0.18, 0.35)), turn, centre, across, FENCE_LEAN,
				0.08);
	}
}

} // namespace

String configure(const Dictionary &spec) {
	return configure_bands(spec);
}

bool band_body(Dictionary ctx) {
	if (!lists().ready) {
		return false;
	}
	Ctx c;
	read_ctx(ctx, c);
	Out out;
	out.dict = ctx[K().out];
	out.adds = out.dict[K().out_adds];
	out.depth = out.dict[K().out_depth];
	out.missed = out.dict[K().out_missed];
	out.missing = out.dict.get(K().out_missing, Dictionary());
	out.strips = out.dict.get(K().out_strips, Array());
	c.out = &out;
	bool wooded = c.wooded;
	// RoomBands.band_body()'s dispatch: the finer kinds the readings name (SideKindBands), each its own band, most with
	// the steep slope's planting after it; else the hedge's thicket or the rock bank.
	const String &style = c.style;
	const Styles &st = styles_made();
	if (style == st.cliff) {
		cliff(c);
	} else if (style == st.ruin_wall) {
		ruin(c);
	} else if (style == st.fence) {
		fence(c);
	} else if (style == st.scree || style == st.crag || style == st.bank || style == st.thorns || style == st.brush || style == st.wood_edge) {
		if (style == st.scree) {
			scree(c);
		} else if (style == st.crag) {
			crag(c);
		} else if (style == st.bank) {
			bank(c);
		} else if (style == st.thorns) {
			thorns(c);
		} else if (style == st.brush) {
			brush(c);
		} else {
			wood_edge(c, wooded);
		}
		band_steep(c, wooded);
	} else {
		if (c.kind == "hedge") {
			band_thicket(c, wooded);
		} else {
			band_rocks(c);
		}
		band_steep(c, wooded);
	}
	out.dict[K().out_depth] = out.depth;
	out.dict[K().out_missed] = out.missed;
	if (out.missed) {
		out.dict[K().out_missing] = out.missing;
	}
	if (!out.strips.is_empty()) {
		out.dict[K().out_strips] = out.strips;
	}
	if (c.style_cleared) {
		ctx[K().style] = "";
	}
	return true;
}

double native_hedge_noise(Vector2 p) {
	return hedge_noise(p);
}

} // namespace nb
