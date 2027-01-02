---
id: "FIX.2575"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No black at the north-east corner of 13361 from the bridge or from the water"}
topic_plan: "self"
fast_check: "tests.test_cave_shell_overhead"
deep_check: "straight-down scan of the corner in memory"
track: "Improving visuals"
---

# FIX.2575 — Black slits at the north-east corner of the silver bridge 13361, where the rock still drops beside the mended bank
## Goal and scope

Request: the look after bake0102 (main c625f2ff3c, 2 January 2027), storage/topics/edhil-1230/2522-after-bake/look.md; no words of the user's.
The architect (Codex 01a2c13c, board 3bfbc4d85f0e): "FIX.2522 bank accepted on c625f2ff3c." "Record remaining visible slits as a separate corner
follow-up ... Track the 4.64 drop at x +7.5..8 and oblique views from both sides. Preserve open sightlines and sealed grotto. File only for now, no
separate run, keep out of panel work."
Outcome: at the north-east corner of the Gilded Suspension Bridge 13361 no black slit shows, from the bridge looking north or from the water of
13386 looking south. The open view over the water and the sealed grotto 13385 stay as FIX.2486 and FIX.2522 left them.
Depends on: FIX.2522 (landed, accepted by the architect).
Constraints: ADR 0617 (bridges that look out over their water); no list of rooms; the next planned bake only. Filed only: not released for work.

Fact and owner: the cave shell's rock at a bridge's water mouth (bake/cave_shell); `tools/facts.py who` before editing.

## Acceptance

- From 13361 looking north and from 13386 looking south, at eye height and obliquely, no black shows at the corner.
- Straight down, the ground in the corner column (4 to 8 east of the bridge's middle at its north side, the last half unit above all) has no drop
  into dark rock beside the bank.
- The sightlines over the water from both bridges and the sealed grotto are unchanged.

## Validation

Fast: tests.test_cave_shell_overhead. Deep: a straight-down scan of the corner in memory with the hole check (the hole check alone missed this
trench twice). Visual after a planned bake.
Capture rooms: 13361 13386

## Decisions and evidence

- Seen 2 January: view 1 (13361 north) two thin slits at px 1379-1529, py 574-612; view 3 (13386 south) a thin shard on the east wall at px 354,
  py 475-590. Thinner than on 1 January (1457-1543 x 574-617; 347-365 x 450-519).
- Measured in memory on c625f2ff3c: under the bridge's edge the bank stands 0.35 under the deck level from 1 to 6.5 east; at 7.5 east the ground
  drops 4.64 at 9 north of the bridge's middle (hill part), beside a rim 2.13 above at 10 north. The earlier worker's handover named this patch
  (7.5 to 8 east) as known and left.
- Existing tickets checked: FIX.2440 (done) and FIX.2443 (a lip's head short of a ceiling over a hall opening) are other seams; no duplicate found.

## Handoff / resume

Updated: 2027-01-02 CET. Filed only. No owner, no branch.
