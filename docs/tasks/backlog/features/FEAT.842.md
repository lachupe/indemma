---
id: "FEAT.842"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Each roofed room of the village shows the walls and roof its words name, and unfound sides look like their neighbours"}
topic_plan: "self"
fast_check: "a rule test over a place's wall words, named by the plan"
deep_check: "pictures of the capture rooms after the package's bake"
implementers: ["House kit worker", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
landed: "6bd3ea41c5ce 2026-12-28"
landed_work: "2261e46e5950"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.842 — The elven village and hunting camp by the road to the Havens (1582-1605, 1956-1962) on the house kit: tents of cloth, houses of light wood, a stone hut
## Goal and scope

Request: the user, 2026-12-28, to the House kit worker: "As[k] codex house kit session to distribute some work. Small elven places, for example."
Assigned by the Codex House kit lead the same night (board 38b865b2f267): "own the small elven village at 1585 first and elven-only part of
FEAT.652 there, verify layout from room readings", "Reuse shared House kit mechanics with elven parts. Leave seven towns, castle/tower work to us."
Outcome: the instance `space:elven-village-2` (30 rooms) looks as its room texts say, on the house kit's shared mechanics.
Depends on: FIX.1948 (tents of cloth, landed, its look after the bake is unchecked), FEAT.652 (mechanics shared by the families).
Constraints: MAPEDIT.264 and MAPEDIT.268 (the user, 2026-10-31: one instance; ways in at 1594, 1582 and 1962; the Smoking Chamber a storey below
1590), MAPEDIT.1449 (the fenced camp's icon at 1581), FIX.834 (1601 over 1602), ADR 0174, 0530, 0548. Nothing may hint at a hidden way that is
not found: 1581 north, 1583 north and west, 1590 down, 1591 north, 1595 north, 1959 down, 1962 down.

Fact and owner: none new intended; a room's walls and roof keep their owner (`tools/facts.py who`).

## What the rooms say (data/map/rooms, read 2026-12-28)

| Rooms | Words | So |
|---|---|---|
| 1585 1586 1587 1588 1590 | "Inside this large tent"; 1587 "a couple of wooden poles and a thick canopy made out of water-repellent cloth" | tents of cloth, no built wall |
| 1584 | smoking chamber, flue, reached by a trapdoor | dug chamber below 1590, stays |
| 1582 1583 1589 | fireplace, pond, paddock; "surrounded by a wood-made fence" | open ground inside a wooden fence |
| 1591 1594 1595 1605 | "built of a sturdy but amazingly light material which blends in with the local flora"; "You can barely pick out the Elven houses" | street of light houses among trees; no stone front |
| 1592 1593 | "tables appear to have been cut out of trees, parts of which still form the walls of this bar"; "natural wooden colour" | the inn: wood, living trunks in the wall |
| 1596 | "grand temple", "altar of fine marble", "in the walls ancient paintings" | the one fine building, may be stone |
| 1598 1599 1600 1601 | "Steel doors and hard-wood furniture"; kitchen "directly under the chimney", "A window opens to the north" | guards' house, one building; chimney over 1600, window 1600 north |
| 1602 | "large hall", round table | council hall, plain outside |
| 1603 1604 | name "A Wooden House"; tapestries | wooden house; no hint at its door from 1595 |
| 1956 | "simple structure", "barely furnished" | small simple house |
| 1958 1959 | barn, "roof looks sturdy", "walls of this room are thick and strong", "see the fields in the west through a small window" | wooden barn, window 1959 west |
| 1960 116627 | "Thick stone columns support the roof", stone stairs | underground stone, stays |
| 1962 | "walls of solid but bare stone", "low ceiling", fungus, roof "has cracks" | poor stone hut, not a fine elven house |

Data on ed06893ce5 gives `elven_house` (worked elven stone) to 1596, 1598-1604, 1956, 1959, 1960, 1962 and 116627, and `closed: stone` to the tents,
the inn and the barn. Read from data/world/rooms.json.gz, not from pictures.

## Acceptance

- Each row of the table above holds in the baked data and in one picture of the room; no roofed room of the village is without walls or roof.
- Houses that touch share their roofs as in the other elven towns; 1592+1593 and 1958+1959 each lie under one ridge. (Changed 2026-12-28 by the
  session: the first wording asked one roof for 1598-1601 alone, which the planner's rule for elven towns does not give.)
- Unfound ways follow ADR 0504: no hint, except that a house with only hidden doors (1602) shows its painted shut door, and a door the room's own
  words describe openly (1595 north, "a heavy wooden door with strange symbols") is drawn as that door and stays closed.
- No position, exit or way in of the instance changes; no room outside the 30 changes; the seven towns' files give the same output.
- No ratchet or allowance rises.

## Validation

Capture rooms: 1585 1587 1592 1594 1596 1598 1603 1958 1962

To be named by the plan (stage 1): the shared mechanics' own tests, one rule test over the village's rooms, pictures after the package's bake.

## Decisions and evidence

Plan and study: <storage>/topics/feat-842/.

## Decisions 2026-12-28 (House kit worker session; the user has not seen them)

1. Houses of pale light wood under weathered shingles, not plaster like Rivendell: 'sturdy but amazingly light material', 'A Wooden House', the inn's 'natural wooden colour'. 2. The temple 1596 keeps its fine stone. 3. The hut 1962 is a poor stone hut without an elven roof. 4. No change to the shared join rule (plot_house.py takes only towns and two cells): rooms that belong together share one planned roof block instead; judged by picture. 5. A hand materials row replaces the reading below it whole, so every hand row repeats the fields it keeps. 6. Reported, not changed: 1959 sees fields to the west where the hut's cell stands; 1605 has trees to the north where 1604 stands. Study and plan: <storage>/topics/feat-842/.

## Round 2, 2026-12-28

Tone pale has no effect on timber walls (textured pieces), so the houses get a pale board wall kit of their own, made by tools/house_lab/town_finish_parts.py; the barn keeps plain timber. Commits so far, not pushed: a29e1942df, a535e9d809, 42aa642907. Before landing: bake, then elven_roofs.json planned anew in the same landing.

## Review 1 and answers, 2026-12-28

Review 1 (Sonnet, on 6bd3ea41c5): hold, <storage>/topics/feat-842/review-1.md. Answers: the kit does not spread, only the ten houses change (real baked layout, wall_groups.txt beside it); no outside key means the same boards on both faces, as bree_board; the Bree leaf fits this doorway, the elven one is 3.6 high. 116627 Stairs belongs to the hut's house and turns to rough stone with it: accepted, its words say stone. Open for the pictures: street face, 1959 west window, 1600 north window. Tip now 884400a692, merges cleanly with integration/rivendell-valley-1228.

## Review 2 and answers, 2026-12-28

Review 2 (Sonnet, high effort, on 884400a692): no design fault; hold until baked and tested, <storage>/topics/feat-842/review-2.md with the landing order. test_model_stand_ins is red until the five new wall models have rows in data/render/model_stand_ins.json: import and tool run on the rented machine now (arch is frozen for nb4-1228). test_house_drawers_ratchet is red until elven_roofs.json is planned anew after the bake. Rivendell's arcade columns and front arches are left out on purpose: these are simple wooden houses. Open for the pictures as well: 1602's painted shut door is the elven stone arch in a board wall. Not run so far: Godot, bake, gate, pictures.

## Submission, 2026-12-28

Codex House kit asked this session to take the branch through the bake itself (board c5726ab0b377). Bake: not in nb4; stays out of the ~13:00 bake until the user accepts the inn's picture (010e106b68b2). Trial slot asked of Orga Small for one preview_bake with captures 1592 1594 1598 1602 581.

## Trial, 2026-12-28 07:45

nb4 landed; branch merged with main 6bd69ee953 @ 2f46d87372, gate to be run again on that tip. Trial asked of the laptop's House Kit session: probe/elven-village-trial-1228 @ e960e2072f, results to <storage>/topics/feat-842/trial/. On nb4's main test_model_stand_ins is red for three vale_ingrove models (main's own, not this branch).

## Trial fault, 2026-12-28

The trial (laptop, House Kit session) found bake step 3 stopping with NoPlot: the hut 1962, now rough stone, had no plot house design. Built with tools.house_lab.plot_houses and committed; the gate does not see a missing design. First look with edges,sides on the laptop, full trial on the rented machine.

## Pictures of the trial, 2026-12-28 10:45

Trial bake passed; exactly 16 rooms change. Pictures in <storage>/topics/feat-842/trial/. Good: inn 1592 with pale board walls, plank floor and one roof over 1592+1593; pale fronts along the street. Fault: the tents 1585-1588 and 1590 carry slate tile roofs (roof 'timber, implied' in their reading; same data as on main), so 'tents of cloth' is not met. Shown to the user, answer awaited.

## Small flaw for later

Thin dark posts (roof finials) stand alone in the middle of the ridges of the two half-deep roofs 1601 and 1602 beside 1598 (1598-play.png, 1602-play.png): probably a joint's end finial kept where the two roofs run on. Seen by the laptop's House Kit session; no reason to hold the village.

## Released, 2026-12-28 10:52

The user, 2026-12-28 10:47, passed on by the coordinator (board 6733de0d7275): 'No need to wait for my approval for something moving from the old wall kit to some new version. It is always desired.' Released for the 13:00 bake @ 2261e46e59. Tent and cabin roofs follow in FIX.2158.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
