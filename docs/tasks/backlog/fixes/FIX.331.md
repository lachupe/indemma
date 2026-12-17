---
id: "FIX.331"
kind: "fix"
status: "done"
priority: "P2"
area: "props/tests"
renamed_from: []
owner: "unassigned"
stage: "fixing"
stage_note: "verification 2026-12-01: failed, see the record"
---

# FIX.331 — Four map smokes still expect the word-made props after FEAT.126 stage 3 (stairs, room_mobs, lamp_spacing, redhorn_pass)
## Goal and scope

Since FEAT.126 stage 3 (738f8ee73: the client draws only the props layer, no room's words), four map-tier smokes fail on
main. Bisect (mume-95, 2026-11-01): green at c93398b2b, red at 738f8ee73.
- stairs_smoke: 101155 rubble2.
- room_mobs_smoke: a shop counter.
- lamp_spacing_smoke: 80 rooms without a lamp.
- redhorn_pass_smoke: 15161 boulder, 0 props.
They likely still expect props the words used to place.

## Acceptance

- Each smoke asserts a rule any correct map satisfies (AGENTS.md principle 2), read from the props layer, not from the word rules.
- Where a smoke only counted today's props, the count goes (a red snapshot is removed, not re-recorded).
- Where the props layer is really missing something (e.g. lamps on a lit road), the fix goes to the props bake, not the smoke.

## Validation

The four smokes on main's map tier; the props bake's own tests if the bake changes.

## Decisions and evidence

Bisect by mume-95 on arch, 2026-11-01 (reported to mume-7f); filed by mume-7f.

## Handoff / resume

Updated: 2026-11-01
Commit: none
Implemented: stairs_smoke done (a ruin way's props are held to the way's footprint, the well props keep out of, not to the ruin's drawn extent; 101155 rubble is a baked reading prop clear of the well). room_mobs, lamp_spacing, redhorn_pass still open.
Validation: none
Next action: reproduce on main's map tier, then fix at the source
Blockers / unverified: none

Capture rooms: 101155, 15161

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: a test ticket (four map smokes) with no visible effect; the 101155 shot shows ruin walls and scattered rubble but cannot show whether the smokes pass, and 15161 (redhorn_pass) was not captured. The fix note says three of four smokes are still open.

Look at: Run stairs, room_mobs, lamp_spacing and redhorn_pass smokes on main; if a picture is wanted, capture 15161 for the boulder.

Pictures:

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 77e0216b60 nine map tests bake made-up maps; stairs done; verification 12-01 unsure
