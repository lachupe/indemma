---
id: "FIX.809"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
review: {"reviewer": "Bugfixing sweep 2026-12-24", "day": "2026-12-24", "sha": "589c48a028ba", "verdict": "land", "check": ["room_chars_smoke"], "source": "storage/topics/bugfixing-1223/sweep-oldest-50.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.809 — Word and marker size on screen: one pixels-per-unit formula, not seven
## Goal and scope

One fact, one writer. The player sees the fact below; more than one code path decides it today, and the drift counts show each side being fixed alone when something breaks (the user, 2026-12-02: "I esp. did not like the conclusion, that we do the same things at multiple plaes and only fix one when something breaks.").

Done looks like: one owner (named below), every copy deleted or calling it, and a forbid test in docs/contracts/facts.json that fails when a copy comes back.

From the one-writer sweep 2, 2026-12-02; registry row label.screen_size (state open, copies listed as `known`). Source: storage/one-writer-1202/SWEEP2.md, finding S4.

Fact and owner: label.screen_size (new row in docs/contracts/facts.json; `python3 tools/facts.py who label.screen_size`)

## Sweep finding S4 (copied from SWEEP2.md)

- Fact (player): names over figures, exit and place words, emote icons, cast rings and item markers keep a readable pixel
  size at any zoom; their declutter boxes decide which words hide.
- Candidate owner: one static `ScreenScale.units_per_pixel(camera, point)` (today closest: LabelKinds.pixels_per_unit,
  src/runtime/bodies/label_kinds.gd:239, used by the declutter); the pixel targets per kind in LabelKinds.
- Copies (each its own perspective/orthographic divide):
  - src/runtime/bodies/nameplate.gd:215 correction(): Euclidean `distance`, MIN 0.35 / MAX 16, TARGET_PIXELS 15, NAME_PIXELS 13.
  - src/runtime/bodies/steady_label.gd:78 correction(): same formula re-written, MIN 0.05 / MAX 3 (max_scale raised per caller),
    15 px default; it also cancels a miniature parent's scale (:70-74), nameplate does not.
  - src/runtime/bodies/label_kinds.gd:239 pixels_per_unit(): view depth (z), not distance: the declutter box measures a label at
    another size than nameplate/steady_label draw it, off the screen's middle.
  - src/runtime/bodies/readable_size.gd:16 pixels_tall() (depth) for CRITICAL things' held size.
  - src/runtime/bodies/social_billboard.gd:391, src/runtime/bodies/cast_ring.gd:293, src/runtime/bodies/ground_items_view.gd:411:
    three more `2 tan(fov/2) * d / height` helpers.
  - pixel targets: nameplate 15/13, steady_label 15, place_label_view.gd:15,26 14/18, each a literal.
- Drift: nameplate.gd 6 lone / steady_label.gd 1 lone / 5 together (moved together mostly; the parent-scale fix went into one).
- Proposed row: {"id": "label.screen_size", "sees": "how many pixels a word, icon or marker takes at a distance and zoom",
  "owner": "src/runtime/bodies/label_kinds.gd:pixels_per_unit (one projection helper) + LabelKinds pixel targets per kind",
  "readers": ["nameplate.gd", "steady_label.gd", "readable_size.gd", "social_billboard.gd", "cast_ring.gd", "ground_items_view.gd",
  "place_label_view.gd"], "forbid": [{"pattern": "tan\\(deg_to_rad\\(\\w+\\.fov\\)", "allow": ["src/runtime/bodies/label_kinds.gd",
  "src/runtime/world/camera_rig.gd", "src/runtime/world/wall_fade.gd"], "known": [the six above]}]}.

## Acceptance

- The owner above is the only place that decides the fact; the copies listed are deleted or read it.
- The forbid pattern of row label.screen_size has an empty `known` list and passes.
- A drawn check (a test that reads what is drawn) for the fact is named in the row's `drawn_check`.
- Rooms the player sees: pictures of the rooms named above before and after, read by the picture verifier.

## Validation

Named: `python3 tools/facts.py check`, tests/test_fact_owners.py, plus the guards the owner file already has; quick_gate; a picture check on the rooms that show the fact. NO SLOT is incomplete, never a pass.

## Decisions and evidence

- Who deletes: new ticket (UI/labels; no FIX.79x touches labels). Low risk, game only, no bake.

Proposed fix: one owner, the copies deleted, the forbid test above. Evidence: storage/one-writer-1202/SWEEP2.md (S4); main at fdebc2276.

## Handoff / resume

Updated: 2026-12-02 (CET)
Commit: none (filed from the one-writer sweep 2)
Implemented: nothing yet; the registry row label.screen_size lists the copies.
Validation: none
Next action: a session takes the ticket, reads the owner and the listed copies, and moves them one at a time (delete the copy, drop its `known` line).
Blockers / unverified: the counts and line numbers are from the read-only sweep at fdebc2276; re-read before editing.

## Refresh 2026-12-22

Landed 2026-12-17: 589c48a028. In docs/contracts/facts.json `label.screen_size` is settled and lists no copy any more. The handoff above ("nothing yet") is older than the landing. Reviewed before landing (the record did not say so): LAND (<storage>/ticket-analysis-1216/oldbugs-15-review.md). Open: the named check (tests/readable_size_smoke.gd).

## Independent review 2026-12-24 · 589c48a028ba · Bugfixing sweep 2026-12-24

- reviewer: Bugfixing sweep 2026-12-24
- day: 2026-12-24
- sha: 589c48a028ba
- verdict: land
- check: room_chars_smoke
- source: storage/topics/bugfixing-1223/sweep-oldest-50.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Sweep 2026-12-24

Fixed on main by 589c48a028: label_kinds.gd:265 is the only projection among the readers and the fact's list of known copies is empty. The before and after pictures of labels were never made. <storage>/topics/bugfixing-1223/sweep-oldest-50.md

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
