---
id: "FIX.466"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.466 — People who left (mercenaries) stay drawn or stay under Who is here in room details
## Goal and scope

People who left (mercenaries) sometimes stay drawn or stay under "Who is here" in room details. Evidence: storage-notes/live-checks-2026-11-12/ (arch, the ThinkPad live checks with Idwar on main 223cde48a)
27-room-details-dev-off.png ("Present now: Fardur, citizen mercenary" while the room panel lists Fardur only),
19-at-the-well.png (a "Scholar" figure drawn at the Well while the panel lists only Fardur; a scholar stood in the
inn earlier).

## Acceptance

- The details window's "Who is here" follows Room.Chars as the room panel does.
- Nobody MUME does not list in the room is drawn there.

## Validation

Room details: rewritten from show_present_entries() (InfoBar.write_details(), deferred to the next frame; a pinned
window keeps its room). The drawn part needs a live capture with GMCP logged (Room.Chars.* with times) at the Well and
the inn: which message took the scholar out of Room.Chars and what RoomOccupants did with his view.

## Decisions and evidence

- Found: InfoBar wrote the details only on show_room(), on open and on the developer switch, never when people came
  or went, so "Present now" kept whoever stood there when it was written. Fixed on fix/live-world-state-1112.
- Not found (needs the live capture): the stale figure. RoomOccupants.rebuild() retires every view on a whole Set;
  departing figures are walked out or faded by timers (RoomOccupantsDeparture). Suspects to check against the log: a
  departure whose walk motion is killed before `finished` (walk_off's retire never runs); a Remove with no Set on the
  next move; a figure drawn from the map's in-theory mobs (RoomMobs) rather than Room.Chars. Left out of this branch.

## Handoff / resume

Updated: 2026-11-12 (ThinkPad liveworld worker)
Commit: fix/live-world-state-1112 (details part only)
Next action: a live capture with GMCP logging (driver gap: events.log holds no GMCP), then fix the drawn part.
Blockers / unverified: the drawn part.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: details half fixed on fix/live-world-state-1112; stale scholar figure never reproduced; none found on main
