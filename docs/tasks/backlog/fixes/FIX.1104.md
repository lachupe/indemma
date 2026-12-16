---
id: "FIX.1104"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "fc5dee4fbdce 2026-12-12"
asked_user: "2026-12-16 fc5dee4fbdce 240e5755ca45b4a9 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# FIX.1104 — First person: Escape no longer frees the pointer (red from pkg29)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

11e48cf444 opened the examine card on every figure selection, ignoring ThingCard.may_open, so a click while looking (or in a fight) opened a dialog that freed the pointer. select_figure now asks may_open before the click is taken and opens the card only then. first_person_smoke now expects the card after a free-pointer click on a figure and closes it with Escape before Escape takes the pointer back (DialogStack: Escape closes the top dialog first). The mid-step facing check sampled a wall-clock 0.2 s and failed under gate load (0.946, then 0.880 against 0.95); it now compares the facing with the walk's own direction over one frame. Under the gate the test can still trip its leak limit (tests/leaks.txt 10) on the world smokes' intermittent exit leak, 21 objects and 9 GDScripts of the session (SessionController, CommandSink, ActionModel, FriendRules ...): the same 21/9 shows on main's gate in placement_contract_smoke and town_sides_smoke, a direct run shows none, and a 4 s wait before exit removes it. A new finding for its own ticket, not raised here.

## Handoff / resume

Updated: 2026-12-12 Europe
Commit: branch fix/pkg29-map-reds
Implemented: input_controller.select_figure honours may_open; first_person_smoke follows.
Validation: quick_gate plain on the branch (see PLEASE LAND)
Next action: none.
Blockers / unverified: none

## Found 2026-12-12 (release map tier on main ca67ec5aba, pkg29; blocks v0.2.0 by the user's hold)

    ERROR: FAIL: Escape frees the pointer
    ERROR: FAIL: with the pointer free a left click where nobody stands picks what is under the pointer and leaves the pointer free: 41

Log: <storage>/tmp/indemma-gate-2266057/main-map/first_person_smoke.log. pkg29's landing gate did not run this test.
