---
id: "FIX.348"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.348 — Action bar: a long button name is cut ("Bash dis" reads "Bash d") with a stray letter above the cell
## Goal and scope

Found 2026-11-02 in a live play test (tools/live_play_driver.gd, the user's character Idwar, a new warrior profile): the
action bar's cell for the Bash dis(arm) button reads "Bash d" and a stray small letter shows above its cell (picture
storage/play-test/out/shots/05-idwar-body.png, 07-click-innkeeper.png). The button's own text is "Bash dis".

## Acceptance

- A long button name is shortened by a rule (ellipsis or two lines), never cut mid-word without a mark.
- No stray glyph above a cell (find what draws it: the key hint, a keeper card label or a cooldown mark).

## Validation

A rule test over the action bar's labels at the 1280x800 size; a capture of the warrior default bar.

## Decisions and evidence

Minor look; the seeded warrior class files give the name.

## Handoff / resume

Updated: 2026-11-02 (verify-tickets session)
Commit: none
Implemented: nothing
Validation: Verified live 2026-11-02 (user's character Idwar, build 1737aaf58 of fix/play-test-bugs-1102): the action-bar label 'Bash dis' wraps on two lines. Closed on the user's word. The fix itself is on that branch, landed by the integrator.
Next action: a worker finds the glyph and the label rule
Blockers / unverified: whether the stray letter is the Disarm cell's hotkey hint
