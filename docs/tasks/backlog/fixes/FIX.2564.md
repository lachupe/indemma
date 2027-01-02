---
id: "FIX.2564"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2564 — The strand of Valinor (1782 to 1789) ends in a bare pale wall in the sea
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Where it comes from, 2027-01-02

Split from FIX.2547. The user on the rest of the Valinor coast: "Cliffs, strand later. Cliffs on the south shore now; the strand waits until its words are read". The same pale face as at 1831, the land step to the sea at -10.4, along the sea sides of 1782 (north, east, west), 1783 to 1785 (east, west) and 1786 to 1789 (west). Nothing is changed until the user has decided. 1822 ("narrow strand") belongs to the same question.

## What the words say, 2027-01-02

Read by a Sonnet worker from the full room texts; the quotes checked against the texts by bugs-rock. Quoted: - 1782: "Between the heights of the Pelori and the sea lie the drear marches of Araman." Form of the shore: nothing said. - 1783: "this stretch of coastline to the east of the mountains", "the waves break upon the stony shore". Beach, stony. - 1784: "the breaking of the waves", "the shadowy seas roiled against the shoreline". Nothing said. - 1785: "Waves lap gently over pebbles of a multitude of colours", "Pale grasses grow above the shoreline". Beach, pebbles. - 1786: "A coastal path of white stones follows the coast southward from the gates of the city, its seaward side sheltered by a low stone wall." Nothing said on the form; a low wall on the seaward side of the path. - 1787: "the winds of the shore", woods and plantations. Nothing said. - 1788: "shadowy inland meres", "the breaking waves upon the shore". Nothing said. - 1789: "Flowering grasses grow above the reach of the tides", "the pebbles hold something of the magic of the land", "golden barnacles cling to the heavier rocks", "sheltered by a low stone wall". Beach, pebbles and rocks. - 1822, the same question: "the drear sea-mists that roil against the coast", "This narrow strand before the mountains of Aman". Beach before mountains. - Beside them: 1791 "The pebbles that the sea covers"; 1815 "the pebbles of the stony beach lie strewn amongst rocky outcroppings" beyond a low stone wall. No room asks for a cliff or a quay. The west side is no sea by the words. 1783 puts the coast "to the east of the mountains", 1782 between the heights and the sea. That the sea lies east along 1784 to 1789 too is inferred: Alqualonde, the shipyards and Kelwe's inlet lie east of them. The model has sea on the west of all eight rooms, because the frame takes the world map's sea mask wherever it has no stated coast. So the long western wall is a fault of the land, not of its dressing. Way to fix it: a coast for space:valinor in data/overlays/frame_sides_hand.json (bake/side_pieces/frame_coast.py: land by default, the sea only inside a stated gulf, with beaches), as other spaces have. That changes land and water of the frame and would also give land to the west and north of the meadow of 1831, where the user kept the shape and chose cliffs; so it needs the user's word.

## Decision of the user, 2027-01-02

The user, in answer to "How should Valinor's coast be built?", relayed by the lead session: "Follow the words. Beach in the east, mountains in the west; your cliffs stay until that is built". Scope by the lead: a stated coast for space:valinor; a pebble and stone beach on the east of the strand and at 1822; land rising to the mountains in the west, also behind the meadow and the pass at 1831; the south side of 1815 with its low wall, then the stony beach. frame_coast.py and frame_land.py are settled with bugs-lorien first. Own branch, a later bake.

## Trial of the land, 2027-01-02

A dry run of the land stage for space:valinor alone (bake pack e3298e566c, no bake, nothing committed). Route settled with bugs-lorien: no new shape in frame_coast.py; the mountains are a hillside of the space in layout_hand.json, the sea a coast in frame_sides_hand.json. The draft gives mountains up to about 60 m in the west, the pass of 1831 open between them, the sea and the bay in the east, the river running out between 1815 and 1819. The ten cliff sides of FIX.2547 then have land before them and leave sea_sides_hand.json in the same change, never earlier (the user: your cliffs stay until that is built). Corrections from the words: 1821 asks for cliffs ("encircling the bay with sheer shores. Beneath the cliffs carven of translucent crystal"), so that side is no beach. 1829 has "the sheer glassy sides of the Pelori" and 1827 "the mighty mountain walls": the mountains need rock, and steep sides at the pass. Still missing: 1. a hillside must name a room today; an empty list is a small change in hillside_spec.fault(). 2. The hillside is covered with grass; it needs a stated ground for rock. 3. The strand lies 10.4 over the sea, so a beach needs about two cells of slope before the water; in the draft the water bites into 1783, 1785 and 1822 with a steep drop. 4. The cove of Alqualonde: water came into the cells of 1798, 95764, 1799 and 95765, to be compared with today's harbour. 5. The other readers of a hillside (layout heights, cave shell, sides, the game's storey cut) and the look from the player's camera. Run test_lorien_city and test_hillside with any change to the shared code. Inputs: state2564.py and draft.py in the topic folder bugfix-0102/rock.
