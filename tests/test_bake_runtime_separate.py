from __future__ import annotations

import os
import re
import unittest

from bake import manifest

ROOT = manifest.PROJECT

SHARED = {
    "src/shared/map/height/elevation_read.gd": "reader: a room's elevation answers from the layout and its baked border ways (whole cells, on grid, water level, joined, eased, ledges, rooms at a point)",
    "src/shared/map/way_records.gd": "format: ways.json.gz (the baked up/down way ends and side rows), its reader and writer",
    "src/shared/map/front_stairs_read.gd": "reader: front_stairs.json, the baked ways of front rooms",
    "src/shared/map/spiral_shape.gd": "maths: a spiral stair's share of a room per storey and the points on its steps",
    "src/shared/map/sea_read.gd": "reader: the baked sea level per frame storey (layout.json sea_levels) and the drop to water across a side",
    "src/shared/map/water_read.gd": "reader and maths: the baked water flow per room (layout meta water_flow) and its corner vectors",
    "src/shared/map/doorway_openings.gd": "format: the measured doorway openings of data/doorway_openings.json and a look's gate model",
    "src/shared/map/settle_read.gd": "format and reader: the palisade ring gate models, settled vocab, a space's display as a ring, and the baked settlement facts per space (layout.json space_facts)",
    "src/shared/map/land_read.gd": "reader: the land sampler and its classes, bridges over rivers, border ways and ledges as the layout holds them, and the baked standing miniatures (space_grounds mg)",
    "src/shared/map/storey_read.gd": "reader: which storeys of a space are drawn with the body, shafts and falls, and the baked town base and bank rooms per frame storey (layout.json storeys)",
    "src/shared/map/room_spots.gd": "maths: spots in a room's frame (keeper, counter, far spot, kept way rects) and the keeper's name words",
    "src/shared/map/road_offsets.gd": "format and maths: a road room's side snapshot and the offsets where its roads leave it, with what is found",
    "src/shared/map/canopy.gd": "vocab: the canopy tiers of a wooded room and their gloom",
    "src/shared/map/foot_read.gd": "reader: a footprint's ground as the layout and its baked space_grounds records hold it",
    "src/shared/map/space_claims_read.gd": "reader: a laid-out space's members, fronts, footprints, nesting and keys as the layout holds them",
    "src/shared/map/wall_kits.gd": "format: the wall and cave kit catalogue (pieces, leaves, pillars, tints, files)",
    "src/shared/map/height/ground_kinds.gd": "vocab and maths: ground kinds, their colours, cliff and span distances",
    "src/shared/map/prop_names.gd": "format: a prop name (kind:look@side) and the prop kinds of data/props/rules.json",
    "src/shared/map/height/ground_height.gd": "reader: heights of the baked land at a point and the baked per-room ground records (layout.json grounds); the bake's GroundChoice decides them",
    "src/shared/map/height/near_window.gd": "reader: the window of fine land heights around the camera",
    "src/shared/map/height/relief_height.gd": "maths: heights inside a room from its relief and edge arrays",
    "src/shared/map/height/relief_maths.gd": "maths: the relief array's layout, its noise and lift curves",
    "src/shared/map/height/room_ground_facts.gd": "holder: a drawn room's relief, edge and spans as read",
    "src/shared/map/height/room_relief.gd": "maths: a floor mesh's height grid",
    "src/shared/core/atomic_file.gd": "utility: the one atomic file writer",
    "src/shared/core/build_clock.gd": "utility: timing laps",
    "src/shared/core/quit_clock.gd": "utility: the close request's clock",
    "src/shared/core/fan_out.gd": "utility: may this thread fan out",
    "src/shared/core/grid.gd": "vocab: cell and level sizes",
    "src/shared/core/io_job.gd": "utility: a queued write",
    "src/shared/core/io_queue.gd": "utility: the batched writer",
    "src/shared/core/json_file.gd": "format: JSON read and write",
    "src/shared/core/load_product.gd": "format: a cached product's header",
    "src/shared/core/process_memory.gd": "utility: the process's memory",
    "src/shared/core/prof.gd": "utility: profiling zones",
    "src/shared/core/rect_cut.gd": "maths: rectangles cut from rectangles",
    "src/shared/core/script_run.gd": "utility: the user folder of a headless run",
    "src/shared/core/threads.gd": "utility: thread ids",
    "src/shared/core/typed_read.gd": "utility: typed reads of parsed data",
    "src/shared/core/value_hash.gd": "maths: the cell hash",
    "src/shared/core/vocab.gd": "vocab: shared words",
    "src/shared/core/workers.gd": "utility: worker tasks",
    "src/shared/core/folk_size.gd": "reader: data/folk_sizes.json",
    "src/shared/map/bake_folder.gd": "reader: where the baked files are",
    "src/shared/map/baked_file.gd": "format: a baked texture file",
    "src/shared/map/baked_layout.gd": "format and reader: layout.json",
    "src/shared/map/cave_room_field.gd": "reader: a baked cave shell's room field",
    "src/shared/map/cave_shell_file.gd": "format: the cave shells",
    "src/shared/map/course_heights.gd": "reader: course heights by kind",
    "src/shared/map/cover_codecs.gd": "format: the ground cover codecs",
    "src/shared/rooms/edge_way.gd": "format: one baked edge record",
    "src/shared/map/exit_rule.gd": "reader: MMapper's exit flags and targets as the map file writes them",
    "src/shared/map/feature_layer.gd": "reader: the feature layer",
    "src/shared/map/found_layer.gd": "reader: the found layer",
    "src/shared/map/gem_schema.gd": "format: the gems layer",
    "src/shared/map/height_story.gd": "reader: the height story file",
    "src/shared/map/land_classes.gd": "vocab: land class cuts",
    "src/shared/map/land_codecs.gd": "format: the land textures' codecs",
    "src/shared/map/land_state.gd": "holder: the land's state",
    "src/shared/map/layout_frames.gd": "holder: the applied spaces",
    "src/shared/map/map_catalogue.gd": "holder: the parsed map file",
    "src/shared/map/map_layout.gd": "holder: the layout's records",
    "src/shared/map/map_overlay.gd": "holder: the overlay layers as written",
    "src/shared/map/map_seed.gd": "format: the seed map",
    "src/shared/map/overlay_compiled.gd": "format: the compiled overlay product",
    "src/shared/map/overlay_copies.gd": "holder: read-only overlay copies",
    "src/shared/map/overlay_io.gd": "reader: overlay files",
    "src/shared/map/overlay_keys.gd": "format: overlay room keys",
    "src/shared/map/overlay_provenance.gd": "holder: which layer set a key",
    "src/shared/map/overlay_schema.gd": "format: the overlay's schema",
    "src/shared/map/path_record.gd": "format: a trodden path record",
    "src/shared/map/height/plate_rim.gd": "maths: the plate rim's radius",
    "src/shared/map/play_zone.gd": "reader: play_zones.json",
    "src/shared/map/rect_index.gd": "holder: rectangles by room",
    "src/shared/map/room_floors.gd": "reader: room_floors.json",
    "src/shared/map/room_key.gd": "format: room keys",
    "src/shared/map/room_lifts.gd": "holder: miniature lifts",
    "src/shared/map/room_notes.gd": "reader: room notes",
    "src/shared/map/room_places.gd": "holder: member places",
    "src/shared/map/room_rects.gd": "holder: sized rooms",
    "src/shared/map/room_words.gd": "utility: a room's words normalised",
    "src/shared/map/rule_settings.gd": "reader: the rule settings file",
    "src/shared/map/space_claims.gd": "holder: claimed cells",
    "src/shared/map/space_doors.gd": "holder: the models at a portal's other ways in",
    "src/shared/map/space_ids.gd": "format: space ids",
    "src/shared/map/space_schema.gd": "format: a space entry",
    "src/shared/map/water_sheet.gd": "reader: the baked water sheets",
    "src/shared/map/way_shape.gd": "maths: a way record's shape",
    "src/shared/map/word_lists.gd": "reader: data word lists",
    "src/shared/map/world_pack.gd": "reader: world pack files and their twins",
    "src/shared/map/world_surface.gd": "reader: the baked land surface",
}


def _scripts(folder):
    out = []
    for base, dirs, files in os.walk(os.path.join(ROOT, folder)):
        dirs.sort()
        out += [os.path.relpath(os.path.join(base, name), ROOT).replace(os.sep, "/") for name in sorted(files) if name.endswith(".gd")]
    return out


def _named(rel, classes):
    with open(os.path.join(ROOT, rel), encoding="utf-8", errors="replace") as handle:
        text = handle.read()
    code = manifest._gd_strip(text, False)
    found = {classes[word] for word in set(re.findall(r"\b[A-Za-z_]\w+\b", code)) if word in classes}
    found |= set(manifest._GD_LOAD.findall(manifest._gd_strip(text, True)))
    found |= set(manifest._GD_EXTENDS.findall(manifest._gd_strip(text, True)))
    return {path for path in found if path.endswith(".gd") and path != rel}


def reach(entries, classes):
    parent = {rel: None for rel in entries}
    stack = list(entries)
    while stack:
        rel = stack.pop()
        if not os.path.isfile(os.path.join(ROOT, rel)):
            continue
        for named in sorted(_named(rel, classes)):
            if named not in parent:
                parent[named] = rel
                stack.append(named)
    return parent


def chain(parent, rel):
    out = [rel]
    while parent.get(out[-1]) is not None:
        out.append(parent[out[-1]])
    return " <- ".join(out)


def bake_entries():
    entries = sorted({rel for scripts in manifest.GODOT_CODE.values() for rel in scripts if rel.endswith(".gd")})
    return entries + [rel for rel in _scripts("bake") if rel not in entries]


class BakeRuntimeSeparate(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.classes = manifest._gd_classes(ROOT)

    def test_shared_holds_only_formats_readers_and_utilities(self):
        self.assertEqual([], [rel for rel in _scripts("src/shared") if rel not in SHARED])

    def test_every_listed_shared_script_exists(self):
        self.assertEqual([], [rel for rel in SHARED if not os.path.isfile(os.path.join(ROOT, rel))])

    def test_the_game_reaches_no_rule(self):
        parent = reach(_scripts("src/runtime"), self.classes)
        crossing = sorted(rel for rel in parent if rel.startswith("bake/"))
        self.assertEqual([], [chain(parent, rel) for rel in crossing])

    def test_the_bake_reaches_no_runtime_script(self):
        parent = reach(bake_entries(), self.classes)
        crossing = sorted(rel for rel in parent if rel.startswith("src/runtime/"))
        self.assertEqual([], [chain(parent, rel) for rel in crossing])

    def test_shared_reaches_only_shared(self):
        parent = reach(list(SHARED), self.classes)
        self.assertEqual([], [chain(parent, rel) for rel in sorted(parent) if not rel.startswith("src/shared/")])


if __name__ == "__main__":
    unittest.main()
