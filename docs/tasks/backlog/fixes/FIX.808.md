---
id: "FIX.808"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "3d3097d9735a 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "d0b46d0f8e4d", "verdict": "land", "check": ["test_sight_parity.py", "test_fact_owners.py", "shader_compile_smoke"], "remaining": "Before/after pictures on the new main.", "source": "storage/topics/bugfixing-1224b/review-independent-808.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "3d3097d9735a 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-808"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.808 — What clears between the camera and the figure: one sight rule, not five tests
## Goal and scope

One fact, one writer. The player sees the fact below; more than one code path decides it today, and the drift counts show each side being fixed alone when something breaks (the user, 2026-12-02: "I esp. did not like the conclusion, that we do the same things at multiple plaes and only fix one when something breaks.").

Done looks like: one owner (named below), every copy deleted or calling it, and a forbid test in docs/contracts/facts.json that fails when a copy comes back.

From the one-writer sweep 2, 2026-12-02; registry row sight.in_the_way (state open, copies listed as `known`). Source: storage/one-writer-1202/SWEEP2.md, finding S7.

Fact and owner: sight.in_the_way (new row in docs/contracts/facts.json; `python3 tools/facts.py who sight.in_the_way`)

## Sweep finding S7 (copied from SWEEP2.md)

- Fact (player): when his figure is behind something, what fades or vanishes (a roof, a tree's leaves, a bush, a wall, a
  way-in model, the land) and how much of it; and what stays and hides him.
- Candidate owner: src/runtime/ground/sight_cone.gd SightCone ("the one test of it (FIX.672)") with one figure-middle and one
  cone per view, its shader twin in palette.gdshaderinc; every other test reads it.
- Copies (each a different geometry and a different figure point):
  - src/runtime/ground/sight_cone.gd:14-18 RADIUS 6.0 at the figure, AT_EYE 0.15, CORE 0.6: lids (MapRoof.blocks(),
    map_roof.gd:1428) and leaves (palette_canopy.gdshader foliage_amount(), "this rule written out; change one, change the other").
  - src/runtime/world/sight_clear.gd:17-23 MIDDLE 0.85, RADIUS 1.6, AT_EYE 0.15, CORE 0.75, SPARE 0.35, a tilt switch: every
    palette-drawn opaque thing (palette.gdshaderinc sight_cleared(), "the shader's rule written out ... change one, change the other").
  - src/runtime/rooms/model_sight.gd:10 BODY_MID 0.9 (aimed at, not 0.85) + src/runtime/rooms/portal_icon.gd:111,1564 blocks():
    the model's box with MARGIN 0.3 then its triangles: way-in and building models.
  - src/runtime/rooms/chamber.gd:103 fades(): walls by the side's plane (camera and figure on opposite sides) and screen share
    FADE_SHARE 0.055 of FADE_HEIGHT 3.2; driven by src/runtime/world/wall_fade.gd.
  - src/runtime/world/world_terrain.gd:198-286 the land's own sight marks/texture ("The land is not palette-drawn: it has its
    own cut", sight_clear.gd:9).
  - (MapWindow.ceilings_on() as a camera test: AUDIT F5, FIX.796 step 2; not repeated.)
- Effect: a bush (SightClear, 1.6 wide, aimed at 0.85) and a tree crown over it (SightCone, 6 wide) clear different holes round
  the same figure; a tower model clears only when its triangles cross the line to 0.9. The user's 2026-11-27 words on the cone
  ("NOT remove the things behind the player figure and on the sides") were applied to SightCone only.
- Drift: sight_cone.gd 0 lone / sight_clear.gd 8 lone / 2 together (SightCone is newer; SightClear kept moving alone).
- Proposed row: {"id": "sight.in_the_way", "sees": "what between the camera and the figure is cleared, and how wide",
  "owner": "src/runtime/ground/sight_cone.gd (+ its shader twin, held by tests/landscape_view_rules_smoke.gd)", "readers":
  ["src/runtime/rooms/map_roof.gd", "src/runtime/world/sight_clear.gd", "src/runtime/rooms/portal_icon.gd",
  "src/runtime/rooms/chamber.gd", "src/runtime/world/world_terrain.gd"], "forbid": [{"pattern":
  "const (AT_EYE|BODY_MID|MIDDLE)\\s*:\\s*float", "allow": ["src/runtime/ground/sight_cone.gd"], "known":
  ["src/runtime/world/sight_clear.gd", "src/runtime/rooms/model_sight.gd"]}]}. A deliberate difference (walls by plane) becomes a
  named class in SightCone, not a second rule.

## Acceptance

- The owner above is the only place that decides the fact; the copies listed are deleted or read it.
- The forbid pattern of row sight.in_the_way has an empty `known` list and passes.
- A drawn check (a test that reads what is drawn) for the fact is named in the row's `drawn_check`.
- Rooms the player sees: pictures of the rooms named above before and after, read by the picture verifier.

## Validation

Named: `python3 tools/facts.py check`, tests/test_fact_owners.py, plus the guards the owner file already has; quick_gate; a picture check on the rooms that show the fact. NO SLOT is incomplete, never a pass.

## Decisions and evidence

- Who deletes: new ticket (camera/see-through; no FIX.79x). FIX.796 step 2 only removes the ceilings' camera test.

Proposed fix: one owner, the copies deleted, the forbid test above. Evidence: storage/one-writer-1202/SWEEP2.md (S7); main at fdebc2276.

## Handoff / resume

Updated: 2026-12-02 (CET)
Commit: none (filed from the one-writer sweep 2)
Implemented: nothing yet; the registry row sight.in_the_way lists the copies.
Validation: none
Next action: a session takes the ticket, reads the owner and the listed copies, and moves them one at a time (delete the copy, drop its `known` line).
Blockers / unverified: the counts and line numbers are from the read-only sweep at fdebc2276; re-read before editing.

Slice 1 (2026-12-03, branch fix/lane1-small): one figure point and one eye share.
- SightCone owns the figure's middle (MIDDLE 0.85, figure(feet, scale)) and the cone's share at the eye (AT_EYE 0.15).
  SightClear.MIDDLE and SightClear.AT_EYE are deleted (SightClear.send() and amount() read SightCone); ModelSight.BODY_MID
  (0.9) is deleted and ModelSight.middle() calls SightCone.figure(), so a model's triangles are tested against the same
  point as the leaves, the lids and the palette-drawn things (5 cm lower than before). camera_controller's third-person
  focus calls SightCone.figure(). The forbid's `known` list is empty.
- Test: foliage_clear_rules_smoke "A model's line of sight aims at the figure's one middle" (red before: 0.9 against
  0.85); tests/test_fact_owners.py with the empty `known`.
- Left (not this slice): the four rules still differ in radius and core (SightCone 6.0/0.6, SightClear 1.6/0.75 with
  SPARE and the tilt switch, a model's triangles with PortalIcon's MARGIN, walls by plane in Chamber.fades(), the land's
  own cut in WorldTerrain); the shader twins keep SIGHT_AT_EYE/FOLIAGE_AT_EYE 0.15 written out; the row has no
  drawn_check yet; ModelSight.middle() passes no room scale (older than this slice; Fable's review 2026-12-04). Folding them into named classes of SightCone changes what the player sees and needs the before/after
  pictures the acceptance asks for.

## Current work 2026-12-15

Only the figure point change merged in `29c25f3b61`. The remaining sight rules still need before and after pictures.

## State 2026-12-17 (old-bugs batch 15)

Re-read against main df13338e84. Slice 1 (one figure point, SightCone.MIDDLE/AT_EYE; `known` empty for the AT_EYE/BODY_MID/MIDDLE
forbid) is on main and holds. What remains is unchanged since 2026-12-03: four different clearing shapes round the same figure,
each its own constants: SightCone RADIUS 6.0 / CORE 0.6 (lids, leaves); SightClear RADIUS 1.6 / CORE 0.75 / SPARE 0.35 and its tilt
switch (palette-drawn things); PortalIcon MARGIN 0.3 then the model's triangles (way-in and building models); Chamber.fades() by
the side's plane with FADE_SHARE 0.055 of FADE_HEIGHT 3.2 (walls); the land's own cut in WorldTerrain. The row has no drawn_check.
Folding them into named classes of SightCone changes what the player sees (how wide each hole is), so it is a look decision with
before/after pictures, not a text-only slice; no fix branch made in this batch.
Pictures wanted on today's main (third-person play view, figure behind each thing): a bush under a tree crown in a wood room
(both holes in one picture), a tower or way-in model between camera and figure, a walled room's near wall, and a hillside where
the land hides the figure. Next: a session takes the four shapes as named classes in SightCone with those pictures before/after.

## Independent review 2026-12-26 · 269840f2242a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 269840f2242a
- verdict: hold
- check: landscape_view_rules_smoke, foliage_clear_rules_smoke, wall_fade_cone_smoke
- remaining: The land cut's width outside SightCone, no parity test of script and shader numbers, pictures.
- source: storage/topics/bugfixing-1224b/review-independent-808.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 65bd5c5af3cf · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 65bd5c5af3cf
- verdict: land
- check: test_sight_parity.py, foliage_clear_rules_smoke, landscape_view_rules_smoke
- remaining: Before/after pictures: bush, land cut, cave cut, opened house. The house cutaway's own four numbers.
- source: storage/topics/bugfixing-1224b/review-independent-808.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · d0b46d0f8e4d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: d0b46d0f8e4d
- verdict: land
- check: test_sight_parity.py, test_fact_owners.py, shader_compile_smoke
- remaining: Before/after pictures on the new main.
- source: storage/topics/bugfixing-1224b/review-independent-808.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

2026-12-26, Bugfixing: eleven matching pictures of da192565c2 and main 608a33c999, both cold starts (storage/rented/results/fix-808-one-sight-rule-1226-1226-030015-1003001 and main-1226-033639-1755024): mean difference under 0.05 of 255 in every view, only around moving things; trees, house, gate, building, two caves, bush, hill from both sides, field, river. The look is unchanged. Free for the joint branch after 1225h.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
