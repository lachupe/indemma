---
id: "FEAT.39"
kind: "feature"
status: "done"
priority: "P1"
area: "session/logs"
legacy_id: "FEAT.39"
owner: "unassigned"
closed: "2026-11-02"
---

# FEAT.39 — Session logs to files for debugging
## Goal and scope

The user, 2026-10-15, reviewing their Powwow warrior setup (`/home/db/mume/powwow`, `m` and `pow/`) for mume3d. Their starter aliases are in the Core profile files in the user folder (aliases.txt, vars.txt, bindings.txt, gags.txt).

Powwow wrote every session to a dated text log and replay file; "logging might be interesting, also for debugging".
Write each live session's Transcript (raw, with colours) to a dated file under sibling storage or the user folder.
First check what live capture (L.0) and the Transcript already write, and extend rather than duplicate.

## Acceptance

- Every live session leaves one dated log file with the full Transcript; where it is, is shown in the menu.
- Old logs are kept; nothing is sent anywhere.

## Validation

`./run.sh --headless --script tests/live_capture_smoke.gd` (extended): the link going down ends the file, the next
connection's first line begins a new dated file with its header, Game › Open session logs shows `live/`.

## Decisions and evidence

- 2026-10-15 (claude/tells-groups-logs): live capture's all-log (`LiveCapture`, since 2026-10-02) already writes the
  whole Transcript of a run to `user://captures/live/all-<date>-<time>.log` (or `<data root>/data/captures/live/` in a
  release), every MUME line plain (`<`) and as it came with colours (`~`), prompts, commands sent (never a pass
  phrase) and packages, on by default (Game › Capture everything MUME sends). So the session log is that file, not
  a second writer. Extended: a file per connection (the link going down closes it; the next line opens the next
  dated file) and a menu item, Game › Open session logs, that shows the folder in the file manager and writes the
  path to the Info tab.
- Old logs are kept up to the all-log's existing 1 GB cap (oldest go first, never the one being written); files
  rotate at 50 MB. Nothing is sent anywhere: the capture's code holds no way to send (checked by the smoke).
- Size (the user, 2026-10-15: "logs may be big, sessions used to be like half a day long"): the live capture of
  2026-10-11 was 566 KB for 32 minutes, 85% of it GMCP packages, about 1 MB an hour; a twelve-hour session would be
  some 15-30 MB with fights. A file rotates at 50 MB (all-...-2.log) and the folder keeps 1 GB, so dozens of long
  sessions stay before the oldest go.
- A "session" here is one connection of the link to MMapper; MUME dropping while MMapper stays connected does not
  start a new file.

## Handoff / resume

Updated: 2026-10-15 (Europe, local)
Commit: mume3d claude/tells-groups-logs 51396e0e5
Implemented: Session log = live capture's all-log; a dated file per connection; Game › Open session logs.
Validation: quick_gate PASSED 8/8 at e1d4cf44a (live_capture, last_teller, group_asks, input_layer, command_engine smokes + architecture/scripts/overlay; /tmp/mume3d-gate-131766)
Next action: coordinator lands claude/tells-groups-logs (and MMapper claude/hand-raised for 42/44)
Blockers / unverified: none
Proposed TODO / changelog text: FEAT.39 Session logs: every connection now leaves its own dated log of the whole Transcript (plain and with its colours, commands, packages) in captures/live/, and Game › Open session logs shows the folder. Reason: Powwow kept dated logs; the user wants them for debugging. Extends live capture's all-log rather than a second writer; old logs stay under the 1 GB cap. Remaining check: open the folder from the menu in the running game.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
