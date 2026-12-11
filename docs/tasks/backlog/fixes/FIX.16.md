---
id: "FIX.16"
kind: "fix"
status: "parked"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.16"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2491-2527"
---

# FIX.16 Modern combat messages

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2491 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2491–2527

- **FIX.16 Modern combat messages** (F H · U M · I M · C M). `docs/combat-messages.md` is the
  catalogue: 1,035 elvenrunes logs of 2013-2026 run through `CombatLines.cpp`, about 244,000 lines parsed. The
  client shows every event MMapper sends (CHANGELOG "FIX.16 step 2"); the affects row itself is 8.2. What is left,
  by its steps:
  1. **Riders fight from the saddle** (done 2026-09-30, `saddle_lock.gd`; off-screen captures in
     `handover-files/leftovers-2026-09-30/fix16/` beside the checkouts). Left: the look on screen (the spine's
     35° carry-over, the duck on a dodge); nothing keeps a weapon out of the mount.
  2. **Glue** (MMapper S, *live*): if a live stream ever glues a prompt or an echo to a line,
     widen `g_twiddlers` (`CombatLines.cpp:40`) to strip a prompt up to its `>` and an echoed
     command before "You". In the logs 1.5% of blows and flees carry it, and 217 of the player's
     own blows read "bashYou" and are lost.
  3. **Live checks** (*live*): every line FIX.16 steps 2, 3 and 5 read (CHANGELOG "FIX.16 step 3"
     and "FIX.16: the rest of step 3 and ranged", MMapper `fix16-step3` and `fix16-rest`) comes
     from the 2013-2026 logs and the help matrix, never from a live MMapper. Watch for: "Nobody was
     fighting you." (read as disengage refused, `nobody-fighting-you`; it may be disengage done,
     which would lower the player's guard), "You can't do that while fighting." (read as a
     refusal, `while-fighting`, whatever was typed), the aim, nock and load lines and the spell
     table's weak rows. The client shows rescue, assist, disengage, the backstab set and a
     readied bow or crossbow with words and labelled stubs (`combat_director.gd` `on_rescue()`,
     `on_assist()`, `on_backstab_setup()`, `on_disengaged()`, `on_ranged_ready()`); the rescuer
     stepping between, the backstab's crouch and the crossbow loaded want clips the library does not
     have (C S; a bow is drawn with KayKit's clips since 8.12). Client-made text (`<E S C A P E>`,
     `Cast Quick ...`, `-SHATTERS-`, `(((C-A-S-T-I-N-G)))`) is never a pattern.
     The steps to type through in a live session are in `docs/live-checklist.md`.
     **Checked against the live captures of 2026-10-03** (one fight, the rooster, all-2026-10-03-110500.log:842-1127):
     every blow, miss, dodge, parry, condition and death came as MMapper.Combat.Event; no line was glued to a prompt;
     no player stood in Room.Chars (the "*Jones*" question stays open). Unread there: "Your victim is shocked by
     your hit!" and, from the logs, "You hear a death cry from the <way>." (both read since an MMapper commit on branch
     night-combat-lines; the client says the cry and fells nobody). Still unread, not combat: "Yes! You're
     beginning to get the idea." and "You feel your awareness improve." (a skill improved by use: a package for the
     skill slots, later). The watched lines ("Nobody was fighting you.", "You can't do that while fighting.", aim,
     nock, load) did not come up.
  4. **Camera shake beyond the earthquake** (landed 2026-09-30, `CombatCamera.jolt()`: a hard blow, a shatter, a
     bash landing on the player, the player's death). Still open: the jolt was never seen on screen (V).
  - **Open questions:** does live `Room.Chars` name a player "*Jones the Mountain Troll*" or
    "*Jones*"? Everything that names another player resolves on it (*live*, L). Does the live
    stream wrap or glue lines at all (*live*)?

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: e8d657625 (2026-10-04) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Decision 2026-12-11: parked

The user, 2026-12-11 (trackc-decide-1211): park it; "I need to playtest more, then the actual tickets will appear." The live checks (steps 2 and 3: glue, "Nobody was fighting you.", "You can't do that while fighting.", aim/nock/load lines) wait for real play; a wrong line seen then becomes its own ticket, and this record is the pointer to the catalogue (docs/combat-messages.md).

## Duplicates closed 2026-12-11

FIX.459 (glued prompt when MUME sends no go-ahead) is closed as a duplicate of this ticket: its case belongs here.
