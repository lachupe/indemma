---
id: "FIX.30"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.30"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2593-2607"
---

# FIX.30 `stat` and `prac` not sent at login

## Current triage

Final paragraph explicitly seen live: quiet prac/stat worked; nothing left.

Evidence: ["TODO.md:2593", "MMapper git d7cce115", "tests/quiet_read_smoke.gd"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2593–2607

- **FIX.30 `stat` and `prac` not sent at login** (F H · U H · I M · C S) *the user, live test 2026-10-03 (the same
  session)*: neither the quiet `prac` (one a session, after the first room: the skill slots stay empty without it) nor
  `stat` (the OB/DB/PB on the status line) went at login. Check in the session's capture and godot.log
  (handover-files/live-test-2026-10-03/): whether the trigger (the first room after login) fired; whether MMapper's
  quiet command was used and refused (busy, pager open: see FIX.25, the account menu's pager) or the typed fallback
  ran; whether the "prac: not read" warning appeared in the Info tab. The capture shows the quiet prac DID go and was
  answered whole (11:09:14, Input.Reply mume3d-2): look at why the slots did not fill from it; and no quiet `stat`
  exists at login yet (archive: tasks/live-test-2026-10-03/README.md (git tag docs-archive-2026-10-21)).
  **Built 2026-10-03** (CHANGELOG; MMapper d7cce115): MMapper sent no MMapper.Char.Skills because a character with
  no spells gets the heading "Skill  Knowledge  Difficulty  Class" and the reader waited for "Skill / Spell"; both
  open the table now, and the heading (MUME's `<header>`) no longer leaks into the terminal during the quiet read.
  A quiet `stat` goes once a session with the first room, after the `prac` (CharStatRequest). Unverified live; the
  MMapper build the user runs needs rebuilding with d7cce115.
  **Done, seen live** (the second run of 2026-10-03, below: "The quiet prac filled the slots and the quiet stat went
  (d7cce115 works live)"); tests/quiet_read_smoke.gd holds the client's half. Nothing left.
