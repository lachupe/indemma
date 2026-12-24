---
id: "FIX.953"
kind: "fix"
status: "done"
priority: "P2"
area: "houses/models"
renamed_from: []
owner: "unassigned"
landed: "a233975447 2026-12-06"
requests: []
dropped_requests: ["FIX.922", "FIX.934"]
visual_proof: {"landed": "a233975447 2026-12-06", "scope": "e9fa48183ea03f5769683f0fc259aed77345c3cf03aed1ffd674341f3eceb2d1", "cameras": [], "pictures": ["<keep>/finds/after-pictures/FIX.953/2026-12-24-105224-play-north.png", "<keep>/finds/after-pictures/FIX.953/2026-12-24-105224-side-north.png", "<keep>/finds/after-pictures/FIX.953/2026-12-24-105224-overview.png", "<keep>/finds/after-pictures/FIX.953/2026-12-24-105224-close.png", "<keep>/finds/after-pictures/FIX.953/2026-12-24-110118-play-north.png", "<keep>/finds/after-pictures/FIX.953/2026-12-24-110118-side-north.png", "<keep>/finds/after-pictures/FIX.953/2026-12-24-110118-overview.png", "<keep>/finds/after-pictures/FIX.953/2026-12-24-110118-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: no bare brown box stands behind 105224's north arch any more, and 110118 is drawn as a building: 105224-play-north (high orbit over the north side) shows plain grass behind the whole north wall with nothing box-like, and 105224-side-north (eye height toward north) shows the elven wall with the closed elven gate and open sky above it; 110118 Chamber of Lightning is drawn with its elven kit walls, plank floor, coffered ceiling, rug, chest and bed (110118-close, 110118-side-north), standing on its own (110118-overview), not as a mass with an olive top."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# FIX.953 — Legend home 110118 (Chamber of Lightning) drawn as a bare brown box behind 105224's north arch
## Goal and scope

Development pictures new-1205c (<storage>/verify/new-1205c, wide16bake 046365b4b, not judged by a verifier), judged by Cities on 2026-12-06 while checking FIX.922 and FIX.934; the Coordinator asked these be filed.

Seen: 105224:orbit:0:0.4:14 and 105224:eyes:0 through the north arch: a plain brown box with an olive top stands where 110118
(Chamber of Lightning, a legend home since MAPEDIT.864, door at 105224 north) is. A legend home with no model and no texture is drawn
as a bare mass. Related: FIX.528 (a legend home drawn as a giant cell-sized house). Find the drawer of a legend home with no model and
give it the building's look (a house model by its words, or the kit's walls and roof), never a bare box.

Fact and owner: to look up first (tools/facts.py who); a new row if none

## Acceptance

- No legend home is drawn as an untextured box; a rule test on a made legend home with no model.
- 105224's north arch shows a building behind it.

## Validation

The rule test; quick_gate; pictures of the named views after the bake.

Named checks: a new test: test_legend_home_not_bare_box.py (to be written by the fix: a legend home with no model is drawn with a building's look, never an untextured box).

## Decisions and evidence

Pictures: <storage>/verify/new-1205c/sheets/FIX_922.png and FIX_934.png.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the owner of the fact and fix the cause
Blockers / unverified: the pictures predate nb1206a (bc898b161); recheck on a retake first

## Capture

Capture rooms: 105224, 110118
Look from the south at the north arch of 105224 and the building behind it.
## State 2026-12-17 (old bugs batch 21)

110118 (Chamber of Lightning) now carries the kit `elven_house` in today's rooms.json (105224 the kit `elven`), and
a233975447 (12-06, FIX.951-953) and the edges-in-Python slice 4e (12-07: a legend home's way and the look's leaf) changed
its drawer after the pictures. The ticket's own blocker stands: recheck on a retake first.
Pictures wanted on today's main: 105224:orbit:0:0.4:14 and 105224:eyes:0 (north arch, the building behind it).

## Reconciled 2026-12-18 (Stabilize)

Verification. No fix of its own: 110118 now carries the kit elven_house and a233975447 and the edges slice 4e changed its drawer;
bakes have run since (release bake of bake1218b (b8e0ca24d7, 2026-12-18 11:53)). A picture decides whether it is still real. Look at: 105224 orbit and eyes facing north, the building behind
the north arch is no bare brown box. No `landed:`: capture by id.

## Audit 2026-12-20

Recorded verified ancestor `a233975447` (on `origin/main` in `bake1218b`) and staged `shots` for picture verification.

## Request link 2026-12-22

a session found this fault in its own pictures while checking FIX.922; no player reported it (requests none. dropped FIX.922, which held camera unclear: the text of FIX.922 names MAPEDIT.1358; say whose request it is with task_index.py set FIX.922 --request=ID, or --drop-request=ID --note=WHY where it is only quoted)

## Request link 2026-12-22

FIX.934 is the other ticket the session was checking when it found this fault (requests none. dropped FIX.934, which held camera unclear: the text of FIX.934 names FIX.922; say whose request it is with task_index.py set FIX.934 --request=ID, or --drop-request=ID --note=WHY where it is only quoted)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.953/2026-12-24-105224-play-north.png
- <keep>/finds/after-pictures/FIX.953/2026-12-24-105224-side-north.png
- <keep>/finds/after-pictures/FIX.953/2026-12-24-105224-overview.png
- <keep>/finds/after-pictures/FIX.953/2026-12-24-105224-close.png
- <keep>/finds/after-pictures/FIX.953/2026-12-24-110118-play-north.png
- <keep>/finds/after-pictures/FIX.953/2026-12-24-110118-side-north.png
- <keep>/finds/after-pictures/FIX.953/2026-12-24-110118-overview.png
- <keep>/finds/after-pictures/FIX.953/2026-12-24-110118-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
