---
id: "FIX.1383"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "2426, 2427 and 2428 north bake no wall course and show the bank and the holes; the made-up case passes"}
topic_plan: "self"
fast_check: "unit rule test"
deep_check: "bake and picture"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session"]
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1383 — A stone wall course is laid in front of the hobbit holes on Small Street
## Goal and scope

Request, the user's words:

- MAPEDIT.323, 2026-11-04, at 2426 to 2428:
  > Small street, look correct in game. Except ... the hobbit houses should NOT be surrounded by the walls.

Outcome:

A side whose building is a hole dug into the bank gets no wall course. The hillside shows there.

Area: sides / House kit. Priority: the user named it on 2026-11-04, and its check failed.
On the House kit list of 2026-12-21.

### Symptom

2426, 2427 and 2428 north still bake `course:building_back`, a grey stone course, before the holes.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Proven in the data: the course is there (`bake/side_pieces/side_pieces.py:121`). Which rule picks it at these three sides was not traced.

## Acceptance

- Made-up case: a street with a hobbit hole on one side has no wall course on that side.
- 2426, 2427 and 2428 north show the bank and the holes.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
small-street:2427:orbit:0:0.8:30
```

## Decisions and evidence

- Map edits: MAPEDIT.323
- MAPEDIT.1461 (made 2429 to 2431 instances of their own).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Cause proven 2026-12-23 (House kit worker)

Proven by running bake.side_pieces.side_compose on the real map (edges.json.gz plus heights.json of the baked world; output in storage topics/feat-633/fix1383/sides.json). 2426, 2427 and 2428 north are drawn portals (kind drawn, type portal) into 2430, 2431 and 2429, which are spaces of their own since MAPEDIT.1461. Their enclosure comes from side_compose.enclosure_family(): the edge's closure kind is stone and the face terrains are CITY, so it answers family front, and FAMILY_KIND turns front into building_back (by closure). Nothing marks the building across as a dug hole: faces_of() sees only face a (the indoor room is not among the world's rooms), the edge's kit_a and kit_b carry culture hobbit and no smial or hewn fact, and the houses table holds a model only for 2429 (Hobbit_Stone_Cottage), none for the holes 2430 and 2431. So the fix has two stages: (1) the edge bake stamps the smial fact (presentation.is_smial of the room across) on the kit face; (2) enclosure_family answers the bank family when a face is a smial, with the GDScript mirror and the edges contract. Not started: it spans the edge step and the side step (bake rules 1.3 and 2). Open: 2426 north says only 'a private dwelling' and 2428 north leads to Tembur's Pet Store (a shop with a cottage model), so which of the three are holes needs the reading of 2429 to 2431 or the user's word.

## Josie's smial 2840 south left out, 2026-12-23

The Small Street part stays as approved. Counting a legend home that is dug in as a hobbit's house (old tip 561389581037c582de76492ee72cadfcfab60100) is taken out: Hobbit_Hole.glb stands on 114940 inside the instance, the street face draws no house and no posts, so without the wall a bare plank door would stand alone at 2840 S. Ways forward: a house at the street for Josie's smial (a map edit), or posts at the street face from free_frame() in way_records.py, which then must ignore the other face's laid frame (about 6 other rows, not measured). Report: storage/mapedit-batch/1223/reports/street.md.

## House kit check 2026-12-30

Fix d45b9791ab is on main. In the world landed tonight (bake1230e) rooms 2426, 2427 and 2428 carry no wall pieces on their north sides. Read from the baked data, no new picture.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
