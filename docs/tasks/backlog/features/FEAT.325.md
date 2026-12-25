---
id: "FEAT.325"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "FEAT.325 session", "Mapedit workers session", "ac7b675e-7371-4a46-bb32-2f5e4b57dea3", "feat325-way-labels"]
landed: "a27e38081f77 2026-12-24"
review: {"reviewer": "independent reviewer", "model": "Opus 5.6", "day": "2026-12-24", "sha": "a27e38081f", "verdict": "land", "check": ["way_out_labels_smoke", "way_object_smoke"], "remaining": "none", "source": "<storage>/mapedit-batch/1223/reports/review-325-final.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "a27e38081f77 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.325 — Ways out of a place marked inside: an archway in the wall and a small label naming where it leads (MAPEDIT.487, 491, 908)
## Goal and scope

Three user requests ask the same: inside a place (an instance), its way out is not marked: MAPEDIT.908 (2026-11-17, A Tunnel in the Hills 2725 west, the Tunnel in the Hills instance's way out to A Hidden Trail 17719: "west is not yet marked as exit? A door? A door archway? May be even add text stating where it leads?"), MAPEDIT.487 ("this exit south deserves a note, where it leads to"), MAPEDIT.491 ("exit west deserves a note where it leads"). A way with no door flag gets no door look, so no hand field can mark it.

## Acceptance

- Inside a place, each way out to the world is drawn as an opening that reads as a way (an archway in a wall or tunnel side, the place's culture), not a bare gap.
- A small, restrained label names where it leads (the room or place outside), within the decisions page's label rules.

## Validation

Captures inside the three tickets' rooms; quick gate.

## Decisions and evidence

Filed 2026-11-19 by pack-1119 helper C3 from MAPEDIT.908; no existing FEAT found (task_index find: where it leads, way out label, exit label instance). Related: FEAT.97 (review every archway), FEAT.272 (ways up and down).

## Handoff / resume

Updated: 2026-11-19 (filed by pack-1119 helper C3)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: the coordinator schedules it; the label wording and look are the user's choice
Blockers / unverified: none

## Map-edit package 2026-12-21

MAPEDIT.908, 2725 west. The user, 2026-11-20: "Still empty opening in the wall". The side has no door flag, so no door look applies. It is the way out of its instance.

Capture lines: `hidden-trail-exit:2725:eyes:270`

## Refresh 2026-12-22

Restriction since 2026-12-17: ADR 0427, never a single archway anywhere. An arch may stand only in a wall; an opening with no wall beside it gets the label and no frame.

## Answer 2026-12-23

The user, 2026-12-23, asked whether each way out of an instance gets a small label such as '→ A Hidden Trail', shown only while you stand in that room, in every instance: "2 Yes, please."

## Note 2026-12-23

Built on claude/feat-325-way-labels-466ed2 (ADR 0541): '→ name' at each way from an instance out to the world or to a place it stands in (the Tharbad dungeons open into Tharbad, itself drawn on its own). Archways, read in baked data, no picture: 2725 west is a mouth in rock walls (arch there); 11646 south is an open side with no wall, so label only (ADR 0427); 11684 west is a door in a stone wall to 11671 inside the same dungeon, not a way out, so it gets NO label (MAPEDIT.491 is not answered by this rule). No archway FIX filed: none found missing. Views (not taken): hidden-trail-exit:2725:eyes:270 catacombs-exit-south:11646:eyes:180 intersection-door-west:11684:eyes:270

## Note 2026-12-23

Review faults fixed on claude/feat-325-way-labels-466ed2 @ ad89d57877: neighbouring instances named, unnamed rooms get no label, the label yields to other exit words, and it now draws over walls and posts with a wider outline (door names and warnings are still depth-tested and can be cut the same way; not changed). Extended test seen red on 1fb112f412. Six tests and pictures (job feat325-shots2, adds 3902:eyes:270 and 929:orbit:0:0.8:30) queued on the rented machine, results not yet in.

## Independent review 2026-12-23 · 3a81eac24722 · independent Opus review, two rounds

- reviewer: independent Opus review, two rounds
- model: claude-opus-5-6
- day: 2026-12-23
- sha: 3a81eac24722
- verdict: land
- check: way_out_labels_smoke
- remaining: gate, pictures shown to the user
- source: <storage>/mapedit-batch/1223/reports/review-feat325.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Note 2026-12-24

Pictures of claude/feat-325-fact-owner (run claude-feat-325-fact-owner-1224-003614-3969698 on arch, seven views): trail-above, cave-119319, gate-3902, farmhouse-929 and catacombs-eyes looked at by the author session; every label reads whole. Not an independent verification.

## Note 2026-12-24

claude/feat-325-fact-owner @ a64abab5c2: the way-out arrow turns with the camera (FiraSans, diagonals from the DejaVu fallback); a crowded name stacks a line higher (929 lost two names from the east and north). 8 of 8 smokes and 9 pictures on the rented machine, looked at by the author only. Not run: quick gate, review, landing.

## User's decision

2026-12-24, on the nine pictures of a64abab5c2 (farmhouse 929 from three sides): "Yes, land them".

## User's correction

2026-12-24, after "Yes, land them": "One correction, the double labels are not needed. If there is an arrow down already to down exit, annotate this arrow". So a way that already has a drawn arrow gets its name on that arrow, no second arrow. a64abab5c2 does not land as is.

## Independent review 2026-12-24 · a27e38081f · independent reviewer

- reviewer: independent reviewer
- model: Opus 5.6
- day: 2026-12-24
- sha: a27e38081f
- verdict: land
- check: way_out_labels_smoke, way_object_smoke
- remaining: none
- source: <storage>/mapedit-batch/1223/reports/review-325-final.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Note 2026-12-24

claude/feat-325-fact-owner @ a27e38081f: one arrow per exit (up/down and one-way names go on the drawn arrow; a way drawn over a wall adds no second marker); a crowded name is measured in place. 929: only Basement moves to a drawn arrow; Overgrown Farmlands is the north doorway, the stairs lead inside the house. 9 of 9 smokes and 6 pictures on the rented machine, looked at by the author. 111990 north and 18816 south not pictured.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
