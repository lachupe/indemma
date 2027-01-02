---
id: "FIX.2538"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the stream runs into an opening of the wall"}
topic_plan: "self"
fast_check: "mallorn_city_smoke"
deep_check: "the picture at 21959"
implementers: ["5c235dbf-c890-43d7-a356-d05fe72d88a6", "bugs-lorien"]
---

# FIX.2538 — The fountain stream of Caras Galadhon ends straight at the foot of the rampart south of 21959
## Goal and scope

Request: the stream ends straight at the rampart (list of FIX.2533, picture lorien-21959.png)
Outcome: the stream visibly leaves the city: an arched culvert or grated outlet in the green wall where 21959 runs on to 21960
Depends on: none
Constraints: a room's words decide the look
The words: "running swiftly southward in eager anticipation towards its union with the greater waters of the world. Towering above is the great wall" (21959). The rampart is the city's own model (`tools/house_lab/lorien_city.py`, kinds of wall pieces); it has a gate piece and no outlet piece.

Fact and owner: the city's wall, `tools/house_lab/lorien_city.py`

## Acceptance

- From 21959 the water runs into an opening in the rampart that fits the stream.
- The same opening shows on the outer side, over the fosse.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Where it goes, 2027-01-02

The wall is straight there: piece b at (24.5, 71.93) of data/house_kit/lorien_city.json, turn 0, outward is south. The stream comes down the middle of room 21959, x 24, and the room ends at z 64. Needed: one outlet model (an arched stone mouth with a dark passage and a grate) set into the inner bank on x 24 at the water's level, and the same mouth on the outer side over the fosse, whose water lies at -6.12 m. Placed from CityBatches.wall() by a row of the table, so no bake. It is a new model whose look the user should see first.

## Decision by the user, 2027-01-02

Asked: "How should the Lórien fountain stream leave through the city wall south of 21959?" The user's answer, relayed by the lead session: "Arched stone outlet. Low arch with a dark passage and a grate; you see the look before it is made". So nothing goes into the game's files and nothing is handed over until the user has approved a picture.

## Reuse check and trial draft, 2027-01-02

Reuse: nothing fits. Door_Leaf_Iron_Grate is a door leaf of 1.39 x 2.2 m, tharbad-sewer-landing a flat platform of 3.5 x 6.4 m, and the Rivendell and Tharbad arches are other towns' stone; the stream is about 7.6 m wide at the wall and no model is rescaled. Draft with the city's own generator, outside the game's assets, in <storage>/topics/bugfix-0102/lorien/outlet (outlet_trial.py makes it, outlet_shots.gd stands it in the running game): one low arch 7.2 m clear, its crown 1.9 m over the water, white stone (lorien_stone) with a silver line and a small star on the keystone, a closed grate of dark iron (lorien_chain), a vault that darkens with depth; the same mouth on the outer side at the fosse's water, between two short walls. Seen so far only in a plain preview, not in the game. Nothing is in the game's files; the user has not seen it.

## First pictures of the trial, 2027-01-02

The trial stands in the game on main c625f2ff3c; nothing is in the game's files. First draft: storage/topics/bugfix-0102/lorien/outlet/first-draft.png. Good: the stone, the dark metal grate and the stream running in at eye level. Wrong, and corrected in the trial but NOT yet seen in the game: the arch stood 1 m beside the stream (the stream meets the wall at x 25, not 24) and was wider than it; a green strip lay across the passage, which is the city's own ground grid (data/house_kit/lorien_city.json, land level at z 64 to 70), so the real piece must lower it there, by the generator and without a bake; the water in the passage mirrored the sky and did not read as dark; the outer water ended in a hard edge. That edge has a cause of its own: CityBatches.stream() winds the fosse's sheet the wrong way round, so the fosse is drawn from its underside, pale and see-through (read in the code, to be proved by the next pictures). Also to decide by the user: 21959 has a real exit south to 21960 Underground Stream ('The river runs down into the ground below the wall'), so the grate stands across a way a player can swim.

## Where the way comes out, 2027-01-02

21959 south > 21960 Underground Stream > east > 21961 Underground Stream > south > 21823 A Deep Fosse. One way only: 21823 has exits north 21830, south 21822, east 21797, west 21824, none back to 21961. So the stream does come out in the fosse, but the first draft's outer arch is wrong in two ways. Height: 21823 says 'a small stream, emerging from high above on the slope of the hill, runs along it', the draft has the arch at the fosse's water. Place: 21961 lies one cell (16 m) east of 21960 and the way leaves it southward, the draft has the outer arch straight behind the inner one. Also 21961: 'The walls have been polished smooth by the flowing water. There is nowhere you can get a firm grip or foothold as the stream drags you along farther southward.' No room names a grate or a door. The trial can now show the grate and the open arch in one run (trial-*, open-*).

## Outer mouth redrawn by the words, 2027-01-02

On the lead session's word (not the user's). The outer arch at the fosse's water is gone. New: a small stone mouth on the curved wall piece at 21961's place, about x 42, z 82.5 of the city, its water at -1.25 m, 0.15 under the stream inside the wall (-1.10) and 4.9 over the fosse's water (-6.12); the stream falls 1.5 m onto the bank's shelf and runs down the grass to the fosse's floor (21823: 'emerging from high above on the slope of the hill, runs along it'). Drawn and seen only in an offline preview (storage/topics/bugfix-0102/lorien/outlet/preview-high-mouth.png), not in the game. For the real piece: wall kind d is used twice, so the cut needs a wall kind of its own. One run takes it with the grates, without them, and with the fosse's water turned (FIX.2581).
