---
id: "FIX.1220"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "104303 north-east: water runs on"}
topic_plan: "self"
fast_check: "a rule test on the stage changed"
deep_check: "bake; water_verdict census"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
track: "Bugfixing"
---

# FIX.1220 — River Lhun's sea reach at 104303: the water sheet stops in a hard edge against the land to the north-east instead of running on
## Goal and scope

Request: MAPEDIT.212 item 4 (the user's report at River Lhun #104303 / Worn Trail #222): "The river border at #104303
currently ends abruptly: water stops in a hard-edged blob against the free terrain, and cliffs/rocks on the east bank float
or are cut off ('eastern side impossible to enter due to huge rocks at the water'). Make the east bank read as rocky
cliffs along a continuing river." The 2026-11-04 split sent this item to FIX.369; FIX.369's rule (open river ends with
courses) is built, but this end is a sea reach, which FEAT.197's pilot found needs no course ("the apron is its own
question"), and MAPEDIT.212 was closed by bulk triage (2026-12-11) without a picture. This ticket owns the edge.
Outcome: at 104303 the Lhun's water runs on past the room's north-east side into the water beyond (the ME-GIS Lune
starts within one cell there), with no hard cut of the sheet against the land paint and no floating or cut-off rocks on
the east bank. Excludes the courses of other rivers (FEAT.197) and the closed-side rule (FIX.369, done).
Depends on: none.
Constraints: one decider for open water sides (bake/side_plan/open_sides.py apron, bake/water/banks.py open_side_mask);
no per-room patch.

Fact and owner: open; find it with `tools/facts.py who` on the open side's apron before changing code.

## Acceptance

- A picture of 104303 looking north-east shows the river's water running on past the side, no hard edge of the sheet
  against the land and no floating or cut rocks on the east bank.
- The cause is named (the sea reach's apron, the free terrain's water paint, or the sheet's window) and fixed there, so
  other sea reaches with the same shape are fixed alike.

## Validation

Off-screen capture at 104303 (north-east) before and after the bake; python3 -m bake.water.water_verdict census
data/world does not rise; a rule test on the stage changed.

## Decisions and evidence

- 2026-12-01 verification of FIX.369 (tools/verify_tickets.py, off-screen pictures of main), the verifier's words: "UNSURE:
  at 104303 no tall bank wall is visible across the water's north end, but the water sheet stops in a hard edge against
  the dark land water paint to the north-east instead of running on". Look at: "104303 water end to the north-east: does
  the river run on as water past the room's side, or end in a cut against the land paint".
- FEAT.197 pilot (2026-12): "The Lhun's end at 104303 is a sea reach (its wall/pit is the sea apron's) and the ME-GIS Lune
  already starts within 1 cell there: no course needed; the apron is its own question."
- Study 2026-11-04: storage/edge-continuity/STUDY.md (captures cap/nodistant at 104303).

Capture rooms: 104303

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing; filed from FIX.369's closure (its remainder) and MAPEDIT.212 item 4.
Validation: none
Next action: take a picture of 104303 looking north-east on current main to see whether the hard edge is still there.
Blockers / unverified: whether a bake since 2026-12-01 changed the edge.

## Pictures of main 220527f020, 2026-12-25

Still there: r104303-ne.png and r104303-over.png in storage/rented/results/tmp-shots-bugfix-main-1224-1224-235450-3940171/pics show the blue sheet ending in a straight cut against the dark painted river. No floating or cut rocks seen in these two views. Cause: course RV.12's sheet ends at full width because valleys.fed() (bake/land/valleys.py) counts the painted river as water beyond. Choice for the user: (A) the sheet tapers into the paint, a small change; (B) the sheet runs on along the painted river, more work, nearer the request. Findings: storage/topics/bugfixing-1224b/1220-findings.md.

## The user's decision 2026-12-25

Asked: should the water run on along the painted river (recommended) or fade out into it? The user: 'yes', taken as the recommended choice: the water runs on along the painted river.

## Waits for FEAT.197

Design finished 2026-12-25, no code. The user's choice (the water runs on along the painted river) is step 4 of FEAT.197: rivers past the courses drawn as water. The Lhun's course RV.12 is proposed as its first river; this ticket closes with it.

## Note 2026-12-31

31 Dec: picture of main 2081f0838b at 104303 looking north-east (v1220.png, storage/rented/results/probe-main-py-1231-1231-094648-532912/pics): the water meets the banks, no straight cut in this view; the older cut was seen by the painted river farther off, so FEAT.197 still decides. One view only.
