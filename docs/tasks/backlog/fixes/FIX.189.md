---
id: "FIX.189"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
legacy_id: "FIX.189"
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.189 — Examining someone logs only 'is in an excellent condition': the 'is using' block never reaches the log

## Triage 2026-10-29

Reopened 2026-10-29. The user, 2026-10-29, on the MMapper work this record reports as built: "no commits anywhere lying around". It exists in no MMapper ref (audit TR-6/C2-7: the commit is not a valid object, the branch is gone, `git log --all -S` finds nothing). The whole fix was MMapper's (owner-aware `items` lines: `ItemBlockTracker::lastLineOwner()`, `tagItemLine()` in src/parser/LineTags.cpp; branch night/examine, gone). Only the Indemma half is on main (the seed rules d.tag.items.other/.group and spec section 37's row), and those rules wait for `about`/`who` tags MMapper does not emit. Left: redo the MMapper change, then the live check below.

## Goal and scope

The user (TODO list, 2026-10-14): "Examining anyone leads to 'is in excellent condition' message in the log, but
nothing else."

In the 2026-10-14 session (`captures/live/all-2026-10-14-230826.log`):
- `exa melrandir` (23:38:06, lines 7585-7645): MUME replied "Melrandir is in an excellent condition.", "Melrandir is
  using:" and 20 `<worn ...>` lines. MMapper sent `MMapper.Char.Equipment {"owner":"Melrandir", 21 items}` and only
  ONE `MMapper.Log.Line` (the condition line).
- `examine ranger` (23:27:59, lines ~4452-4490): the three description lines and the condition got Log.Lines; "The
  hardened ranger is using:" and its eight items did not.
So a figure with no description (most players) shows only the condition line; one with a description shows that and
the condition, never the gear.

## Cause

Nothing is gagged in the client. The Examine verb sends `examine <exact target>` visibly
(`src/runtime/hud/subject_verbs.gd:116`, `src/runtime/hud/thing_card.gd:254-286`, `src/runtime/app/room_menu.gd:40-74`,
`src/runtime/app/session_controller.gd:930-943`). The text is dropped in MMapper:

1. MMapper's item tracker claims the "X is using:" block (`/home/db/mume/MMapper/src/parser/ItemLines.cpp:100-101`
   regex `^([A-Z*].*) is using:$`, owner at :565-571) and tags its lines `items`
   (`src/parser/mumexmlparser.cpp:431-440`), then publishes Char.Equipment.
2. The shipped log rule `d.tag.items` gives that tag priority 0 (`src/resources/log/rules.json:237-243`, since
   the commit "MMapper.Log: the prioritised Log"), and `ImportantLog::flush()` skips priority <= 0
   (`src/frontend/ImportantLog.cpp:244-246`). No Log.Line is published for the block.
3. The client's log is fed only by Log.Line (`src/runtime/session/important_log.gd:137-160`); the Char.Equipment for another
   owner goes into `CharItems.others` and the empty `show_others_equipment()` stub
   (`src/runtime/session/char_items.gd:118-129`, :215-218). Other owners' gear does not overwrite the player's own.

The priority 0 is right for the player's own `equipment`/`inventory` output (shown in the inventory window), wrong for
another character's examine reply, which the player asked to read.

## Proposed fix

In MMapper: do not suppress an items block whose owner is not "you" (or only when it was a quiet command), so the
"is using:" lines reach the log as Log.Lines; contract `src/frontend/FrontendMessages.h:276-285`. Alternative in the
client: write the examine's `MMapper.Char.Command` reply text or the others' Char.Equipment `text` into the log. The
view-only equipment window is FEAT.33.

## Acceptance

- Examining a player or a mob shows in the log the condition line, "<Name> is using:" and every worn line, in MUME's
  order, once.
- The player's own `equipment` command stays as it is now (inventory window; log behaviour unchanged unless decided).

## Validation

- MMapper: a parser/ImportantLog test feeding the captured Melrandir reply gives Log.Lines for all 22 lines; the own
  "You are using:" block keeps priority 0.
- Client: if done in the client, a mapless smoke feeding the capture's packages asserts the log rows.
  `tools/quick_gate.sh <that smoke>`.
- Live (user): examine a player and a mob.

## Fix (night-examine, 2026-10-15)

In MMapper (branch night/examine), owner-aware, not by lowering the own listing's rank:
- `ItemBlockTracker::lastLineOwner()` (`src/parser/ItemLines.h/.cpp`): whose listing the claimed line was ("you" for
  the player's own and every container, else the owner MUME named).
- `tagItemLine()` (`src/parser/LineTags.cpp`), called from `MumeXmlParser::parse()`: tags `items` and puts the
  player's own lines in `about` "you", another owner's name into the names (so a groupmate's is `group`).
- Two default rules `d.tag.items.other` / `d.tag.items.group`, priority 2 (as the condition and description lines of
  the same reply), beat `d.tag.items` (0) by their `who`; the player's own "You are using:"/"You are carrying:" and
  containers stay at 0 (the intent of that commit's table row: item listings are the inventory window's).
  `rules.json` regenerated with this repo's `tools/research/log_rules_seed.py` (WHO_RULES; only the two rules added).
- Char.Equipment {owner} for the examined target is unchanged (publishItemBlocks untouched; TestItemLines
  othersEquipmentTest, TestFrontend's equipment owner test pass).
In Indemma: the seed (+ its unit test) and spec section 37 (table row 0, 37.1's `about` of `items` lines). No client
change: the Log shows every Log.Line it gets.

## Decisions and evidence

- Investigation 2026-10-14 (records/user-todo-1014), capture and both repositories' code; no runs.
- Related: FEAT.33 (view-only equipment window from the same Char.Equipment), FIX.185 (examine of a mount), 6.4,
  6.7 (examine capture/collector), 10.5.

### User answer, 2026-10-15

On the player's own listing: "their own 'You are using:' listing should NOT go to the log (keep as is)." Decision: the
own "You are using:"/"You are carrying:" blocks stay at priority 0 (the Fix above already keeps them so); nothing to
change. The examine of someone else also ends with a small card (FEAT.33); "Log may skip this", so the Log.Lines of
another's gear are allowed but not required.

## Handoff / resume

Updated: 2026-10-15
Commit: MMapper night/examine (merged into Indemma); Indemma night/examine (seed, its test, spec, this record)
Implemented: owner-aware ranking of `items` lines in MMapper (see Fix)
Validation: MMapper TestLogRules (22 passed, new examineEquipmentTest fails with the old rules.json: 1 line of 7),
TestItemLines 21 passed, TestFrontend 53 passed, mmapper's mumexmlparser.cpp compiles; Indemma
`python3 -m unittest tools/research/test_log_rules_seed.py` 9 OK. No Godot run (no client code changed).
Next action: integrator lands MMapper night/examine on db/frontend-protocol-impl and Indemma night/examine on main;
the user checks live.
Live check (user): with the new MMapper, `exa <a player>` and `exa <a mob>` (e.g. a townsman in Bree): the Log shows
the condition line, "<Name> is using:" and every worn line once, in MUME's order; own `eq` and `i` still show
nothing in the Log. A user rule in MMapper-log-rules.json for `items` would override the new defaults.
Blockers / unverified: live. Own "You are using:" in the Log: answered no (2026-10-15), kept as is.
Proposed TODO / changelog text: FIX.189 examining someone shows their whole reply, gear included, in the log.

## Checked 2026-11-29

The fix is on MMapper's `mume3d` branch (its commit "MMapper.Log: another's examined gear reaches the Log", from
the night/examine work of 2026-10-15) and in the core (`exp/core-backend`): `src/resources/log/rules.json` rule
`d.tag.items.other` (items lines whose owner is not the player: priority 2) and `TestLogRules::examineEquipmentTest`
(the captured Melrandir reply, every line logged once, rule `d.tag.items.other`); MMapper's ctest passes on both
branches. The client logs every MMapper.Log.Line, so nothing is left to build. Left: the live check above (the user).
