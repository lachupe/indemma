---
id: "FIX.805"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "fd895d71ed7d 2026-12-04"
stage: "shots"
branch: "fix/lane7-figures"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.805 on a main checkout with a Godot slot"
prove_by: "room_mobs_smoke,test_fact_owners.py"
---

# FIX.805 — How big a figure is: one size table, not two size-word tables and five height literals
## Goal and scope

One fact, one writer. The player sees the fact below; more than one code path decides it today, and the drift counts show each side being fixed alone when something breaks (the user, 2026-12-02: "I esp. did not like the conclusion, that we do the same things at multiple plaes and only fix one when something breaks.").

Done looks like: one owner (named below), every copy deleted or calling it, and a forbid test in docs/contracts/facts.json that fails when a copy comes back.

From the one-writer sweep 2, 2026-12-02; registry row figure.size (state open, copies listed as `known`). Source: storage/one-writer-1202/SWEEP2.md, finding S2.

Fact and owner: figure.size (new row in docs/contracts/facts.json; `python3 tools/facts.py who figure.size`)

## Sweep finding S2 (copied from SWEEP2.md)

- Fact (player): how tall a mob or a player's figure is drawn ("a huge wolf", "a wolf cub", a hobbit), and where a click
  finds its head.
- Candidate owner: data/creature_catalogue.json (`size_words`, archetype `height`) through
  src/runtime/data/creature_catalogue.gd size_of() (FIX.122: "one table"); player races: data/races.json via profile_races.gd.
- Copies:
  - src/runtime/world/room_mobs.gd:286-289 SIZE_WORDS + SIZE_BOUNDS (0.6-1.4), used by size_factor() :295 when the catalogue is
    null. Its numbers differ from the catalogue's: tiny 0.6 vs 0.5, small 0.85 vs 0.75, young 0.85 vs 0.8, huge 1.3 vs 1.4,
    giant 1.35 vs 1.6, enormous 1.35 vs 1.6, large 1.15 vs 1.2. tests/room_mobs_smoke.gd:121 tests the dead table.
  - person height 1.7 written as its own literal in: src/runtime/bodies/entity_view.gd:22 HEIGHT (the owner by use),
    src/runtime/bodies/social_billboard.gd:95 DEFAULT_HEIGHT, src/runtime/world/room_mobs.gd:281 and :330 (`get("height", 1.7)`,
    twice), and 1.8 in src/runtime/world/room_occupants.gd:1163 FIGURE_HEIGHT (the pick box: figure_pick.gd:13 reaches 6 %
    over the drawn head), src/runtime/hud/equipment_doll.gd:78 FIGURE_HEIGHT 1.8, entity_view.gd:463 MANNEQUIN_HEIGHT 1.8 (this
    one is the mannequin's own, legitimate).
- Drift: room_mobs.gd 18 lone / creature_catalogue.json 22 lone / 3 together; the two size tables already disagree on 7 words.
  room_occupants.gd vs entity_view.gd 27 / 16 / 12.
- Proposed row: {"id": "figure.size", "sees": "how tall a mob or player figure is drawn, by its kind, race and size words",
  "owner": "src/runtime/data/creature_catalogue.gd:size_of (data/creature_catalogue.json, data/races.json)", "readers":
  ["src/runtime/world/room_mobs.gd", "src/runtime/world/room_occupants.gd", "src/runtime/world/figure_pick.gd",
  "src/runtime/bodies/social_billboard.gd"], "forbid": [{"pattern": "SIZE_WORDS\\s*(:[^=]*)?=\\s*\\{", "paths": ["src/**/*.gd"],
  "known": ["src/runtime/world/room_mobs.gd"]}, {"pattern": "(FIGURE_HEIGHT|DEFAULT_HEIGHT)\\s*(:\\s*\\w+)?\\s*=\\s*1\\.[78]",
  "known": ["room_occupants.gd", "social_billboard.gd", "equipment_doll.gd"]}]}; picking reads the figure's drawn AABB.

## Acceptance

- The owner above is the only place that decides the fact; the copies listed are deleted or read it.
- The forbid pattern of row figure.size has an empty `known` list and passes.
- A drawn check (a test that reads what is drawn) for the fact is named in the row's `drawn_check`.
- Rooms the player sees: pictures of the rooms named above before and after, read by the picture verifier.

## Validation

Named: `python3 tools/facts.py check`, tests/test_fact_owners.py, plus the guards the owner file already has; quick_gate; a picture check on the rooms that show the fact. NO SLOT is incomplete, never a pass.

## Decisions and evidence

- Who deletes: FIX.800 step 9 (fallbacks expire: the catalogue-null branch of size_factor() and its table); the 1.7/1.8 literals
  are a new small ticket (EntityView.HEIGHT the one constant).

Proposed fix: one owner, the copies deleted, the forbid test above. Evidence: storage/one-writer-1202/SWEEP2.md (S2); main at fdebc2276.

## Handoff / resume

Updated: 2026-12-02 (CET)
Commit: none (filed from the one-writer sweep 2)
Implemented: nothing yet; the registry row figure.size lists the copies.
Validation: none
Next action: a session takes the ticket, reads the owner and the listed copies, and moves them one at a time (delete the copy, drop its `known` line).
Blockers / unverified: the counts and line numbers are from the read-only sweep at fdebc2276; re-read before editing.

Slice 1 (2026-12-04, branch fix/lane7-figures, Lane 7 group B worker):
- RoomMobs SIZE_WORDS, SIZE_BOUNDS and size_factor() deleted (the catalogue is never null there; size_of() is the one table);
  its 1.7 literals read EntityView.HEIGHT. SocialBillboard.DEFAULT_HEIGHT deleted (EntityView.HEIGHT, also in
  social_director.gd). RoomOccupants.FIGURE_HEIGHT 1.8 deleted: a click measures the figure's drawn height
  (FigurePick.drawn_height(): EntityView.figure_height()). EquipmentDoll.FIGURE_HEIGHT reads EntityView.MANNEQUIN_HEIGHT.
- Row figure.size: both forbid `known` lists empty, settled, drawn_check room_mobs_smoke check_sizes (each figure as drawn
  is built and picked at the catalogue's height, its meshes about that tall).
- Unverified: pictures.
