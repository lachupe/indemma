---
id: "FEAT.109"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.109"
owner: "unassigned"
closed: "2026-10-24"
---

# FEAT.109 — Retire the Pandora and ways-reading layers into the hand layer
## Goal and scope

The user, 2026-10-24, verbatim: "Well, i think we shoukd retire the tools and files. Move them to readings, as "once this
used to be a source". And the pisitions, where they are still "in kraft" apply them into hand layer. Where there is newer
hand layer, do not apply. Literally, just take yhe positions and use them. No need to keep extra processig layer."

The generated layers data/overlays/pandora.json, readings_ways.json and pandora_surface.json (the same kind: generated
positions and heights) leave MapOverlay.DEFAULTS; every field they resolved goes into data/overlays/layout_hand.json as an
ordinary line, only where the hand layer did not set it; the files and the writer that only made them go to
data/world/readings/retired/ (README there).

## Acceptance

- No reader of the three files in src/, the bake (bake/fine.py SKY_LAYERS, story.py STORY_ELEVATION_FILES) or the
  readings tools; their lines are hand lines with their origin in `evidence` (or the room's `note`).
- What is drawn changes only where the hand's newer word now wins (below).

## Validation

- Branch retire/pandora-seeds. space_dump --walker, --discovery, --nodes: 0 differences against origin/main 8d802e3b4;
  --all: 58, room_fingerprint (--around=1917,117184,8223,8186,60221,6742099,13952844,90 --reach=2): 6 of 2939 rooms, all
  from the hand winning (below). Logs: storage/tmp/retire-pandora/{before,after2}/.
- Bake: bake/baseline.sh check fast on the branch and on origin/main both differ from the stored reference
  (ref-fast-e04fe9f8 is stale), and the two bakes are EQUAL file for file (bake/compare.py, 18 files): the
  overlay readers of the bake read the same. found.json refreshed (below); fresh.
- Smokes: overlay_provenance, sloping_runs, misty_block_ship, big_places, map_report, rectangles ok; python
  test_pandora_place, test_pandora_surface, test_cloud_moria_ways, test_place_readings_apply, test_readings_places,
  test_tools_outputs_not_in_docs, test_place_reading ok.

## Decisions and evidence

- Counts (data/world/readings/retired/apply_into_hand.py): 2247 rooms and 27 spaces got lines; 3440 room fields and 114
  space fields written; 42 room fields skipped because the hand set them with another value (13 more equal), 42 because
  a layer over them (readings_places_over.json: masonry, note) still sets them; 1 space field (the Zaugurz Outpost's
  `rooms`) skipped. `origin` stays "pandora"/"reading"/"hand" as the layer said (storeys and the bake's story read it);
  a room's provenance note only where no other layer gives it a note (244 left so: a note is what a prop's evidence
  shows, and room fingerprints would change).
- The hand's newer lines win (the user, 2026-10-24: "retire pandora first, then finish rest of the tickets", under the
  standing rule "Where there is newer hand layer, do not apply"; option (a)). The reason they did not before: the stack
  laid pandora.json OVER layout_hand.json, so Pandora's position beat these newer hand lines. These three places now draw
  as the map edits asked: Sloping Corridor's 31 rooms one cell west (MAPEDIT.45 round 4, 2026-10-16, "move the room 8223
  and all its zone to the south one west"); A Steep Slope's 22-room miniature as MAPEDIT.50 (2026-10-17) laid it (storey
  0, re-packed; neighbours 7868, 8184, 8185 at its edge); Sloping Tunnel 8624 out of the Zaugurz Outpost (MAPEDIT.55,
  2026-10-18; the Outpost gains a door Portal "8624 south"; one stale line fewer). found.json refreshed on the branch:
  found run, accept of its 2 `placed` entries (those two spaces' stored boxes), bake-input, status fresh. Its `bake`
  section changes A Steep Slope's 22 realised rectangles: the next release bake lays A Steep Slope (the coordinator bakes).
- Kept working, with the retired files as their record: tools/pandora_place.py (drafts, place readings import it,
  --check; refuses to write the retired files), pandora_surface.py, the surface studies, tools/readings_cloud/ (the Moria
  ways check: make_items.py reads data/world/readings/retired/pandora.json), tools/place_reading_today.gd (--hold lays a
  draft over the shipped layers instead of replacing pandora.json). data/world/pandora_match.json stays (bake, readings).
- The schema-3 reader stays: readings_places.json (18 spaces) and the other readings layers are shipped in schema 3 and
  users' files may be; nothing to lower in the allowlist.

## Handoff / resume

Updated: 2026-10-24 (+02:00)
Commit: branch retire/pandora-seeds
Implemented: the move; the readers; the record.
Validation: above.
Next action: the release bake (coordinator) lays A Steep Slope from found.json's bake section.
Blockers / unverified: the release bake not run here.
Proposed TODO / changelog text: FEAT.109: pandora.json, readings_ways.json and pandora_surface.json retired into the hand
layer (data/world/readings/retired/); the hand's newer lines win in Sloping Corridor, A Steep Slope and the Zaugurz Outpost.
