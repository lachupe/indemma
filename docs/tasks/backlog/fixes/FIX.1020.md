---
id: "FIX.1020"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "d2d40f61e2 2026-12-17"
requests: []
dropped_requests: ["FIX.922", "FIX.934"]
visual_proof: {"landed": "d2d40f61e2 2026-12-17", "scope": "404f8fe13cc7fb1772ec063aafb8de45951ba1c5934450769e87ceda658b1c46", "cameras": [], "pictures": ["<keep>/finds/after-pictures/FIX.1020/2026-12-24-18534-play-south.png", "<keep>/finds/after-pictures/FIX.1020/2026-12-24-18534-side-south.png", "<keep>/finds/after-pictures/FIX.1020/2026-12-24-18534-overview.png", "<keep>/finds/after-pictures/FIX.1020/2026-12-24-18534-close.png", "<keep>/finds/after-pictures/FIX.1020/2026-12-24-18525-play-south.png", "<keep>/finds/after-pictures/FIX.1020/2026-12-24-18525-side-south.png", "<keep>/finds/after-pictures/FIX.1020/2026-12-24-18525-overview.png", "<keep>/finds/after-pictures/FIX.1020/2026-12-24-18525-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: room 18534's south way has its door leaf sitting below the ceiling/lid with stone wall visible above the arch, not poking through the roof (18534-side-south; also 18534-overview, 18534-close, 18534-play-south show no leaf above the wall/lid)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# FIX.1020 — Door 18534 south: its leaf reaches 4.05 into the lid of its building
## Goal and scope

The door leaf of room 18534's south way stands taller than the lid of the building it belongs to: the leaf pokes through the roof.

Found by buildings_smoke on the first bake after the edges port (the new bake). State of the test: parked on hunt/integ for the huntbake landing (the user, 2026-12-09: "Disable, land"); `# tier: parked`, run by name.

Failing checks (verbatim from the sources):

- `MapRoom_18534/Ways/Way_18534_south/WayLeaf/InlaySlab reaches 4.05 into the lid of building 18534`
- (also InlayRecess, LeafPiece, LeafPieceB 1.65)

lid_fit_checks, new bake, solo run.

Real fault or stale test: Not settled: either a real fault on the new bake (the leaf is taller than the lid) or a stale test (lid_fit_checks lays the map out with the bake's LayoutPipeline and measures with the game's baked readers, which may give the leaf another floor). One look at 18534 south in the game decides; the made-up part of the test is already fixed on hunt/integ.

Suspected cause (from the sources, not proven): door 18534's leaf stands taller than its building's lid on the new bake (doors lane), or the mix of a bake-laid catalogue with the game's baked readers moves the leaf's floor (edges port).

Related: FIX.922 (a door leaf and its opening come from two deciders), FIX.934 (18534 among the 'unsure' houses), FIX.907 (18534's guardpost seat).

Capture rooms: 18534

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- buildings_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).
- The record says which it was: a fault of the game (fixed in the bake or the game) or a stale check (rewritten for the baked readers).
- The rooms of the `Capture rooms:` line look right in the game.

## Validation

Run buildings_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- 2026-12-10 (fix/flying-doors): on main 2da5f9ba54 the row 18525:north|18534:south is a 2.75 x 1.4 field gate in drystone (way_records.
  yard_gate(), landed): window 1.4 high, so neither leaf nor cover reaches the lid; 18534-s/n.png show nothing in the air. Likely the 4.05 was the
  pre-yard-gate leaf. Next: run buildings_smoke by name on the current bake and un-park it (not run here).
- 2026-12-12, Bug Fixes session: a real fault of the bake, not a stale check. Reproduced on main 64a36eda8e (buildings_smoke,
  survey_clearance, the same four failures). Probe (building 18534 = 18534, 18547, 18548): lid base 4.15 after MapRoof.fit (4.55
  before; fit's tops 1.01), rise 4.20; Way_18534_south/WayLeaf/InlaySlab y -0.50..8.20, the leaf pieces -0.10..5.80.
  The way 18525:north|18534:south is a secret (HIDDEN) plank door in the house's stone wall (the reading: house_door, wood leaf,
  set into the building). The edge bake gives it `found_leaf: "rock"` ("D4: the rock's own face"), so once found (and in the
  smoke) it is drawn as WayInlayLook's rockdoor: a cliff face up to the land's top, inside the house's lid.
  Cause: bake/edges/door_look.py found_of() asks kit_walled(facts) for "a secret in a built wall shows its own leaf once found
  (FIX.512)", and facts["kit"] is the kit of the door's FACE (bake/edges/doors.py: kit_face.of(step, rid, side)). The face here is
  `a`, the outdoor room 18525, which has no kit wall; the wall the door stands in is face b's (18534, mannish, worked, built). So the
  rule misses and the fallback picks rock.
  Fix (bake edges, after the bake split): found_of judges the wall the door stands in, the side's built face, whichever face the
  door is hung on; one reader of "the side's built wall" for found_of and kit_walled. Then a census of found_leaf "rock" on sides
  with a built face (expected 0) and buildings_smoke back in its tier.

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.

## Diagnosis (2026-12-09, the after-bake worker)

- Not proven. Reading only: the red door is 18534 south, a hidden door whose inlay slab reaches 4.05; nothing was run for it. Class not decided. Left: all of it.

## Handoff / resume

Updated: 2026-12-12 (local time)
Commit: text only (the cause, this record)
Implemented: nothing in code; the cause is found (Decisions and evidence, 2026-12-12)
Validation: buildings_smoke on main 64a36eda8e (red, the same four checks); probe <storage>/hunt/fix1020/
Next action: after the bake split, change bake/edges door_look.found_of to judge the side's built face (see the evidence); census; un-park buildings_smoke
Blockers / unverified: the bake split freeze (bake code)

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch fix/falls-rockdoor-size copied 2026-12-16; branch deleted. Its claim (2026-12-11): the red was a fault of the game, not a stale check: 18534 south is 18525 north's secret field gate (doorway 2.75 x 1.4, found_leaf "rock"), drawn found while discovery is off as WayInlayLook's rock door face, which took the West-gate's opening (4.4 x 5.9) and rim whatever the doorway, so the slab rose 8.7 over a 1.4 high gate. FIX.1095 sizes a rock door's face from its own doorway (land/rock1095g, 365c40a5e7, landed). On the same bake (data/world as of 0c0203985d) buildings_smoke was red on main (InlaySlab 4.05, InlayRecess 1.65, LeafPiece/LeafPieceB into the lid of 18534) and green on the branch (7077 checks, none removed); the branch un-parked it (tests/buildings_smoke.gd `# tier: map own`, tests/tiers.txt `buildings_smoke map own`).

This conflicts with the 2026-12-12 diagnosis above (bake/edges/door_look.py found_of judges the wrong face). Not run in this cleanup. FIX.1095 having landed, running buildings_smoke by name on current main decides: green means un-park it (the two lines above) and close this ticket; red means the 12-12 cause stands. tests/tiers.txt:377 still lists it parked.

## Check 2026-12-17

Still real in part. buildings_smoke run by name on the 2026-12-17 bake: red, but 18534 is no longer among its failures.
The 23 failed checks are other buildings. Building 5994 has Hatch_up and Ascent pieces of rooms 17767-17769 up to 2.05 into
its lid. Building 107263 has the climb sign of 107264 west and the ascent Timber of 107263 up to 4.11 into its lid. The log
also prints "GroundHeight: the baked layout holds no ground records". These are a new finding, not this door, so
buildings_smoke stays parked.

The 2026-12-12 cause still stands in the data. edges doors 18525:north (face a, no kit) has found_leaf "rock", and
18534:south (mannish, walled) has "". The way row 18525:north|18534:south carries face a's "rock". The leaf now fits
under the lid because FIX.1095 sizes a rock door face from its own doorway. Census on that bake: 153 sides where one
face's secret door has found_leaf rock and the other face is a walled door with "".

Fixed on fix/1020-found-built-face-1217. bake/edges/doors.py look_facts() adds `built_kit`: the face's own kit, else
the kit of the far room's face of the same side. bake/edges/door_look.py found_of() judges that built wall
(kit_walled(facts, "built_kit")). Rule test: tests/test_edges_door_look.py
test_a_secret_hung_on_the_open_face_of_a_built_wall_shows_its_own_leaf. Fact row door.found_leaf.
Needs a bake. After it, the census of found_leaf rock on sides with a built face should be 0, and 18534 should look right
once found. Left open: buildings_smoke red on 5994/107263 (ways up inside storeyed buildings reaching the lid), so it
stays parked.

## Reconciled 2026-12-18 (Stabilize)

Verification, not closed. The fix (bake/edges door_look.found_of judges the built face, `built_kit`; d2d40f61e2 after review
b24's FIX was answered) is on origin/main 0d0c5365d3 and inside the release bake of bake1218b (b8e0ca24d7, 2026-12-18 11:53); it landed by `Refs:`, so the record has no `landed:` and the capture queue
does not take it: capture by id (`python3 tools/verify_tickets.py capture FIX.1020`). Review: <storage>/ticket-analysis-1216/review-b24.md.
Look at: 18534 south and 18525 north with `#discovery found`, the leaf fits its gate under the lid from both faces. Check: the census
of found_leaf rock on sides with a built face is 0. Not this ticket: buildings_smoke stays parked for 5994 and 107263 (ways up into
the lid).
Capture rooms: 18534, 18525
Capture set-up: #discovery found

## Audit 2026-12-20

Recorded verified ancestor `d2d40f61e2` (on `origin/main` in `bake1218b`) and staged `shots` for picture verification.

## Request link 2026-12-22

found by buildings_smoke after a bake; FIX.922 is named as related only (requests none. dropped FIX.922, which held camera unclear: the text of FIX.922 names MAPEDIT.1358; say whose request it is with task_index.py set FIX.922 --request=ID, or --drop-request=ID --note=WHY where it is only quoted)

## Request link 2026-12-22

FIX.934 is named as related only; found by buildings_smoke (requests none. dropped FIX.934, which held camera unclear: the text of FIX.934 names FIX.922; say whose request it is with task_index.py set FIX.934 --request=ID, or --drop-request=ID --note=WHY where it is only quoted)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1020/2026-12-24-18534-play-south.png
- <keep>/finds/after-pictures/FIX.1020/2026-12-24-18534-side-south.png
- <keep>/finds/after-pictures/FIX.1020/2026-12-24-18534-overview.png
- <keep>/finds/after-pictures/FIX.1020/2026-12-24-18534-close.png
- <keep>/finds/after-pictures/FIX.1020/2026-12-24-18525-play-south.png
- <keep>/finds/after-pictures/FIX.1020/2026-12-24-18525-side-south.png
- <keep>/finds/after-pictures/FIX.1020/2026-12-24-18525-overview.png
- <keep>/finds/after-pictures/FIX.1020/2026-12-24-18525-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
