---
id: "FIX.1366"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A tunnel room the game says gets no sun has a lid, a room up a tree stays open"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1366 — Mirkwood's web tunnels lie under open sky though the game says no sun reaches them
## Goal and scope

Request, the user's words:

- MAPEDIT.1411, 2026-12-08, 106590 Confusion of Webs:
  > the roof should be there, still.

Outcome:

Let the flag win for TUNNEL rooms in A8 too, and keep `up_a_tree`. This changes an accepted reading group, so its owner decides first. Needs the found refresh before the bake.

Area: readings / sky. Priority: 34 rooms drawn with no lid, by the worker's count.

### Symptom

- 106590 is TUNNEL with the flag NO_SUNDEATH, and its words are "creating a dark, confined space". Rock stands over 1% of its middle; over 106521 beside it, 95%.
- 30 of the 35 TUNNEL rooms of `space:inside-a-dark-trunk` are `open` in the found layer.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: `readings_skies.json` and `found.json` say `open` for 106590.
- Read: group A8 at `tools/readings_skies.py:85` writes it. The later rule "the flag wins" leaves A8 out on purpose ("A8's webs are open and dim"). Neither the shell nor the ceiling then closes the room.

## Acceptance

- Made-up case: a TUNNEL room with NO_SUNDEATH and `up_a_tree` has a lid. A FOREST room up a tree stays open.
- From inside 106590 looking up: webs, no sky. 106520 "On top of the Highest Tree" stays open.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
m1411:106590:eyes:161.9:0.646
m1411out:107094:eyes:0:0.646
m1411open:106520:eyes:0:0.646
m1469:17787:orbit:0:0.6:20
```

The first is the request's own camera (heading 161.9, 37 degrees up). A picture from the map camera cannot show a lid: it never draws one.

## Decisions and evidence

- Map edits: MAPEDIT.1411
- FIX.1194 names 106590 among its capture rooms, but its cause (lids on house walls) is not this one.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Refined 2026-12-22: plan only, the cause above is wrong for 106590

106590 has sky open but look_sky roofed (readings_places.json, batch P3b-look), so it is already drawn roofed; group A8 is not what opens it. Since MAPEDIT.1469 (5089b6801f, 2026-12-19) MasonryRule.drawer() gives a TUNNEL room to the house kit unless its structural sky is underground or its name has a cave word: 30 of the 46 A8 rooms left the cave shell (found.json facts.masonry, 46 to 16) and lost their web tube, 106590 among them. Put back into the shell, today's code builds them with web walls and lid on a bark floor, no rock (built for 29 of them, no picture). Not explained: the user's picture of 2026-12-08 is older than that change. Proposed: A, a tunnel said to be up a tree stays the shell's (30 rooms, no sky or place moves); B, look_sky roofed for the 13 flagged A8 rooms still drawn under open sky. A8 was accepted by the user on 2026-10-03, so nothing is built. Do not drop their structural sky: it moves their places. Plan: <storage>/topics/stabilize-1221/plans3/FIX.1366.md

## Handoff 2026-12-22: built on fix/1366-web-tunnel-sky-1222, not landed

Decided by the adviser (Fable), the user asleep: <storage>/topics/stabilize-1221/ADVICE3.md.

1. A cave or tunnel room up a tree is a hollow, never a building. One question, one owner: CaveRule.hollow() and its twin look.py hollow(),
   asked by the drawer, default_family, in_rock, stated_kind, wear, kit_face and the room facts (facts row room.hollow). Room facts of 22,085
   rooms compared in Python: the web tunnels of A8 answer as before MAPEDIT.1469, 1469's rooms do not change, and 109236 Cluster of Cocoons
   changes back too (a web tunnel outside A8 which the shell drew while its facts said house walls).
2. `look_sky: roofed` for eleven flagged web tunnels outside inside-a-dark-trunk; `sky` stays. 107061 and 107062 wait for a picture. The layer
   is not written yet: the entries are <storage>/topics/stabilize-1221/plans3/FIX.1366-looks.json.

The hole in the user's picture of 2026-12-08 is a second cause, and it is closed. The rays upward over 106590, on the shell built in memory:

| Code and data | rays with a lid |
| --- | --- |
| release of 2026-12-08 (0ea2ba8034) | 269 of 344; 235 with the hidden way east cut in as the game does |
| the same, without the cut under the room above | 344 of 344 |
| today, 106590 back in the shell | 347 of 347, the hidden way too |
| today, the roof's cap (headroom) taken out | 264 of 347 |

106516 Sticky, Smelly Lair stands over 106590. The ceiling's lumps rose past that room's floor (4.6 over 4.3 units), and under_built_above()
drops every triangle that does. e217ba0a04 (FEAT.453 step 4, 2026-12-17) caps the whole roof there; first baked 2026-12-18 (209a1fad9e). It is
none of the three commits of 12-09. 106513, 106521, 106591, 106593 and 112318 had the same hole. In today's cave_shell.bin the A8 rooms the shell
draws have a lid over every ray. So nothing is left in the shell; MAPEDIT.1469 took the closed tube away one day later.
Not proven: no picture. The lid census (lid_hole) and the loose edge check both leave out what lies under a room above, so neither saw this hole.

Found on the way: tools/readings_skies.py must not be run whole. The kept classes.json names 206 class rooms by the keys FIX.915 retired,
so a run today drops the skies of about 200 rooms without a word.

Next action: the coordinator's steps in <storage>/topics/stabilize-1221/plans3/FIX.1366.md, then the pictures above.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
