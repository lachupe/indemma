---
id: "FIX.1233"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Top of an Enormous Yew (118101) and similar rooms show a visible opening in their floor for a down climb drawn below"}
topic_plan: "self"
fast_check: "Focused down-way floor opening rule test"
deep_check: "quick_gate --landing + visual check"
requests: ["11a326afc443f2b094d41791ff5dc51a", "15d0d61b64fb4cd75615dc24029e1cbb", "MAPEDIT.1407"]
dropped_requests: ["FIX.1008"]
landed: "a64dadc7a9e5 2026-12-25"
track: "Bugfixing"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "agy-ca702afd", "refix-1233"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1233 — A way down whose climb is drawn in the room below shows no opening in its own floor (118101 Top of an Enormous Yew, MAPEDIT.1407)
## Goal and scope

Request: MAPEDIT.1407 (2026-12-08, room 118101 Top of an Enormous Yew), the user: "also no opening for exit down". Listed in
the FIX.1008 pack; the user, 2026-12-17, on the pack: "Please, be careful with the old bugs. They might be fixed, might be
solved in a different way or non-existant anymore" and "if the ticket is rally atill open (fiz is needed) the worker should
fix it". Checked on main 2026-12-17 (FIX.1008 "Check 2026-12-17"): still real.
Outcome: the end of a way down that does not draw its own climb (the bake's `arrow: true` end: the pair's other room draws the
ladder, stair or hole) shows where one goes down in its own floor: an opening at its spot, the climbed piece's head seen in
it, so the room's floor no longer reads as whole with only the glyph over it. The drawn end and its one glyph stay as they are.
Depends on: none.
Constraints: one record per way in the bake, the game only draws it (FIX.795); the way's one marker is the glyph (fact
way.mouth); a shell_cut end keeps the cave shell as the one drawer of its opening.

Fact and owner: way.vertical, owner bake/ways/placed_ways.py:records (PlacedWays.one_drawer() picks the end that draws;
the other gets `facing_way: arrow`, and way_encode.py writes `opening_off` only for `drawn_room_end()` ends, its GDScript
twin way_records.gd the same).

## Acceptance

- 118101 Top of an Enormous Yew: an opening for the way down at its spot (4.45, 0), the ladder from 117903 seen in it.
- Every arrow-only way down (134 ends on the 2026-12-17 data: 98 linked columns, 36 side-by-side pairs) has an opening record,
  checked by a rule test over the bake's way records, not by a list of rooms.

Capture rooms: 118101

## Validation

A rule test in the ways bake tests: an end with `arrow: true` and no `ground` way carries an opening; quick_gate. Pictures of
118101 and one side-by-side pair after the next bake.

## Decisions and evidence

- 2026-12-17 (FIX.1008 check): data/world/ways.json.gz on main: 118101 down is `arrow: true`, `column: 117903`, support tree,
  no `opening_off`; 117903 up draws the ladder (`opening_off` +-0.95, reach 4.6).
- Proposal, not decided: the opening's look follows the drawn end's kind (a hatch-less hole in a deck or platform, the
  irregular ring in natural ground), from WayMouth as for a drawn end.

## Covers (added 2026-12-17)

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| 11a326afc443f2b094d41791ff5dc51a (2026-12-17 21:18, the user's install) | 104838 Deep inside the Ground | "There is no opening for the exit down" | <keep>/finds/request-pictures/11a326afc443f2b094d41791ff5dc51a.webp | a cave floor with the down arrow over it and no opening |
| 15d0d61b64fb4cd75615dc24029e1cbb (2026-12-17 22:16, the user's install) | 60219 Chasm Trail | "No exit down cut. if its to the southern side, do it so" | <keep>/finds/request-pictures/15d0d61b64fb4cd75615dc24029e1cbb.webp | a cave floor with the down arrow and no hole cut |

Both are cave rooms: check whether their ends are arrow-only (this ticket) or shell_cut ends whose opening the cave shell does not cut; the second would be the shell's half of the same rule. 60219: the user allows the opening at the southern side.

## Handoff / resume

Updated: 2026-12-17
Commit: none
Implemented: nothing
Validation: none
Next action: find where an arrow-only end could carry its opening (way_encode.py and way_records.gd), then the drawer.
Blockers / unverified: whether the user wants the ladder's head seen through the opening or only the hole; needs a bake.

## Reconciled 2026-12-18 (Stabilize)

Not started: the user's stop on new tickets 2026-12-18 ("finish the tickets you work on and do not start any new"). Status open, no stage, owner unassigned.

## Left open by the review 2026-12-22

118101 and 60219 have an opening in today's records. Missing: whether the cave shell really cuts 104838's opening (a shell-cut end, not arrow-only); the rule test over the bake's own records; pictures from the cameras stored in requests 11a326af and 15d0d61b. (Orga reviewer subsession; <storage>/orga-audit-1221/review-30.md)

## Request link 2026-12-22

two requests the intake held for this ticket, and the report its request quotes (requests 11a326afc443f2b094d41791ff5dc51a, 15d0d61b64fb4cd75615dc24029e1cbb, MAPEDIT.1407)

## Request link 2026-12-22

FIX.1008 is only the pack that listed this report (requests 11a326afc443f2b094d41791ff5dc51a, 15d0d61b64fb4cd75615dc24029e1cbb, MAPEDIT.1407. dropped FIX.1008, which held camera unclear: the text of FIX.1008 names MAPEDIT.1373; say whose request it is with task_index.py set FIX.1008 --request=ID, or --drop-request=ID --note=WHY where it is only quoted)

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 118101 now shows a square opening in the wooden platform floor at the down glyph with foliage/branch shapes seen inside (118101-down.png, 118101-player.png) and 60219 shows its stone-ringed floor opening (60219-player.png), but similar room 104838 still shows only the down-arrow glyph on a solid rock floor with no opening at all (104838-player.png), so the asked change is not visible on the whole similar-room set.

Look at: room 104838, the floor at the down-arrow glyph

Pictures:
- <storage>/verify-queue/deepseek-1224/b06/FIX.1233/104838-player.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1233/60219-player.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1233/118101-player.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1233/118101-down.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1233/118101-overview.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Right now: 118101 has its opening in the platform; 60219 has its stone-ringed opening. Still wrong, one room: 104838 Deep inside the Ground, the user's own request picture: a down arrow over solid rock, no opening, as before (104838-player).

## Note 2026-12-24

2026-12-24 refix (branch fix/1233-refix-1224 @ a64dadc7a9, pushed, not landed). Cause of 104838: the patch of the hidden way east (104838:east) is drawn in place of the tiles and was meshed without the vertical ways' cut and lining, so it laid floor back over the way down's shaft, which the shipped tiles do cut. Change: new ways.opened() (cut + lining), used by step.built_parts() and secrets.patches(); patches ease their floor into the cave's before the cut; new test test_a_hidden_ways_patch_keeps_the_shaft_beside_it_open in tests/test_cave_shell_ways.py. Unrun: that test and all others, gate, bake, screenshots (arch closed for runs). Takes effect with the next cave shell bake (7k). Picture must show: in 104838 a round dark opening with rock-lined sides in the floor beside the down arrow (arrow 1.25 units west of the opening's middle). Not changed: patches still do not leave a void's column open (mesh.open_voids is applied to tiles only).

## Independent review 2026-12-24 · a64dadc7a9e5 · verify-reviewer-1224

- reviewer: verify-reviewer-1224
- model: sonnet
- day: 2026-12-24
- sha: a64dadc7a9e5
- verdict: land
- check: test_cave_shell_ways.py
- remaining: rule test over the bake's way records for every arrow-only way down (acceptance 2); cave shell bake; picture of 104838
- source: <storage>/verify-queue/review-green-1224.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Verification 2026-12-25: failed

The landing 103a4ca85370 names it in a `Fixes:` trailer, but its rooms (118101) printed the same before and after the package (tools/room_changes.py show FIX.1233): an unchanged room cannot pass, so it is open again.

## Bugfixing 2026-12-25

Cured in main by a64dadc7a9 (in the shipped cave shell of 10:15): 104838's way down is an open pit in the picture (57 per cent covered before, 0 now). Known cave ways down covered over 90 per cent: 16 before, 0 now. Left: 116245 a 16 per cent sliver; 60847 and 120026 are water ways. A rule test (tests/test_way_records_shipped.py) follows on fix/1233-yew-way-down-1225 @ 58914f21f1.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
