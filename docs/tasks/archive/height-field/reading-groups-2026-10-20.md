# Reading groups: what to read first (2026-10-20)

The user asked for importance groups for the first phase of the sides reading (sd-2), then: "write down this split,
with the actual batches and lets do A1 and A2". The groups are in `tools/reading_targets.py` (`GROUPS`, `group()`):
every room of `data/world/reading_targets.json` carries `group`, and `--group=A1,A2` selects by it. The first group
that fits wins. Read first: [sides-pilot-2026-10-20.md](sides-pilot-2026-10-20.md).

| group | what a reading there settles | unread rooms | tokens (Sonnet, ~2,100 a room) |
|---|---|---|---|
| **A1: most important** | a change of the land: two sources contradict (`contradiction`), one source alone claims something big (`single_extreme`), or a neighbour of a finding (`near_finding`, step two) | 1,818 (387 mountains, 367 hills) | ~3.8 M |
| **A2: important** | an unsure land feature (`unsure_land`: a cliff, drop, cleft, ledge or pass on one source, doubted, or regex only), or cliff/cleft/drop words in a reading hint or the regex together with a height jump, a height extreme, a way up/down or danger | 3,230 (290 mountains, 624 hills) | ~6.8 M |
| **B: less important** | other words: dressing (boulders, thickets, ruins), other reading hints, danger flags; an error there costs little | 4,553 | ~9.6 M |
| **C: not important for now** | only a number stands out (a height jump or extreme, a way up or down) and no word backs it | 3,090 (900 of them caves and tunnels) | ~6.5 M |
| no reason | the rest of the outdoor rooms (the pilot's control found something in 15%) | ~13,900 | ~29 M |

Why this order: A1 and A2 are where the bake would change, and the pilot's findings held (step two: 76% of edge sides
backed by a neighbour, none contradicted). B feeds the dressing drawer, which can start from today's catalogue. C has
the weakest reasons (up/down exits had the lowest yield, 64%).

## The first phase: A1, then its step two, then A2

1. A1: read, `room_reading.py check` + `store`, rebuild `feature_catalogue.py` and `reading_targets.py --out`.
2. A1's step two: the new `near_finding` rooms (they fall into A1 when the targets are rebuilt), read and stored the same way.
3. A2: read what is still unread of `A2.keys`, store, rebuild. (Run as 1, 3, then one step two for A1 and A2.)

Run folder: `storage/sides-groups-2026-10-20/` (`A1.keys`, `A2.keys`, `B.keys`, `C.keys` and the prepared batches
`A1/`, `A2/` with `batches.json`, made with `room_reading.py prepare --sides --all --area=all --keys-file=...`).
Readers: Sonnet, one batch of 80 a reader, a few at a time, paced to the 5-hour usage slot.

## What was read (2026-10-20)

| part | rooms | kept | side rows | rooms with a sheer cliff |
|---|---|---|---|---|
| A1 (23 batches) | 1,818 | 1,818 | 2,811 | 273 |
| A2 (41 batches) | 3,230 | 3,228 (2 rooms not written by their reader) | 5,519 (5 dropped: quote without a direction) | 866 |

Sonnet readers, ~165,000 tokens a batch of 80 (~2,050 a room), about 1.2% of the 5-hour slot a batch; up to 20 at once
(the session's subagent cap). Order changed while running: A2 was read straight after A1 and **one step two for both
follows**, so step two leaves out what A2 read anyway.

Catalogue after both: 19,211 entries (7,882 land, 11,329 dressing); 5,389 from the sides reading; trust 13,627 sure,
2,202 candidate, **3,382 doubted** (older reading or regex entries the sides reader read and did not back). Clefts
626 -> 1,615, ledges 167 -> 428, overhangs 74 -> 126, spires 29 -> 67.

Step two now lists **4,134** unread neighbours of findings (`storage/sides-groups-2026-10-20/step2.keys`, ~8.5 M tokens);
it grows with every stored run, so it is not read without the user's word. The targets after the run: A1 7,792 rooms
(4,134 unread, all step two), A2 1,053 (1 unread), B 3,587 (3,298 unread), C 2,583 (2,370 unread).

## Step two for A1 and A2 (2026-10-20)

4,135 rooms (the 4,134 `near_finding` neighbours plus the 2 A2 rooms not written), 52 batches, all kept (4,801 side
rows, 8 dropped). Read 10, then 15, then 20 at a time after the slot reset; ~150,000 tokens a batch (the neighbours'
words are plainer). `tools/sides_findings.py --step1=A1.keys+A2.keys` judges the 2,019 A1/A2 rooms with findings by
their neighbours (13,404 neighbours, 532 still unread):

| finding | backed | silent | against | backed |
|---|---|---|---|---|
| sheer cliff at the edge | 550 | 244 | 2 | 69% |
| gorge | 218 | 53 | 1 | 80% |
| chasm | 114 | 61 | 0 | 65% |
| ledge (side) / scree (side) | 72 / 59 | 23 / 26 | 0 | 76% / 69% |
| cleft (feature) | 582 | 204 | 0 | 74% |
| ledge (feature) | 173 | 101 | 0 | 63% |
| cave mouth | 94 | 25 | 0 | 79% |
| overhang / spire / arch | 24 / 17 / 8 | 68 / 37 / 5 | 0 | 26% / 31% / 62% |
| **all sides / all features** | **1,013 / 898** | 408 / 442 | **3** / 0 | **71% / 67%** |

The pilot held at scale: what runs on (cliffs, gorges, clefts, ledges) is backed by a neighbour about three times in
four, point features (overhangs, spires) mostly sit alone, and **3 of 1,423 edge findings are contradicted**.

After it: **9,741 rooms have a sides reading**; the catalogue has 20,257 entries (8,121 land, 12,136 dressing), 6,858
from the sides reading, trust 14,677 sure / 1,778 candidate / 3,802 doubted; clefts 1,821, ledges 447, overhangs 136,
spires 101, arches 34, cave mouths 555. Step two's own findings list **353** further neighbours
(`storage/sides-groups-2026-10-20/step3.keys`, ~0.7 M tokens), not read. Left unread: B 3,186, C 2,315.

## Step three (2026-10-20)

The 353 neighbours step two's findings listed: 5 batches, all kept (441 side rows, 5 rooms with a sheer cliff). The
chain converges: **49** neighbours are listed after it (`step4.keys`), not read. **10,094 rooms have a sides
reading**; catalogue 20,368 entries (8,149 land), 7,010 from the sides reading, 3,832 doubted.

The 3 contradicted findings of step two, read by hand: 117585 (a short dirt cliff south; the neighbour's words say "an
abrupt step" too: agree, only smaller than sheer), 15858 ("the cliff is rather bare" to the north meant the plateau
itself; the north exit walks on: a reader error, which the bake's no-face-across-a-walked-exit rule stops), 15867 (a
cave whose west exit "leads out into a ravine": a cave mouth onto a ravine one step away, not a gorge at its edge).

## Parked (the user, 2026-10-20)

"Park group B, C and all the rest for now. We will first work with what we already have." Not read until the user
says so: B (3,169 unread), C (2,307), the 49 step-four neighbours (`step4.keys`) and the ~13,900 rooms with no reason.
The catalogue at 47fc11e88 (10,094 rooms read) is the one the bake and the dressing drawer work from.

## The batches

**A1** (23 batches, `storage/sides-groups-2026-10-20/A1/`):

| batch | rooms | areas |
|---|---|---|
| sides.001 | 80 | the Old East Road |
| sides.002 | 80 | the Old East Road, the Lorien Surroundings |
| sides.003 | 80 | the Lorien Surroundings |
| sides.004 | 80 | the Lorien Surroundings, the Road to Tharbad |
| sides.005 | 80 | the Road to Tharbad, the Northern Anduin Vale |
| sides.006 | 80 | the Northern Anduin Vale, the Ancient Broken Road |
| sides.007 | 80 | the Ancient Broken Road |
| sides.008 | 80 | the Ancient Broken Road, Eregion |
| sides.009 | 80 | Eregion, Moria |
| sides.010 | 80 | Moria, Dunland |
| sides.011 | 80 | Dunland, Fangorn |
| sides.012 | 80 | Fangorn, the Shire, the Lhun Valley |
| sides.013 | 80 | the Lhun Valley, the Old Forest Road |
| sides.014 | 80 | the Old Forest Road, the Ettenmoors |
| sides.015 | 80 | the Ettenmoors, Southern Mirkwood, the Misty Mountains |
| sides.016 | 80 | the Misty Mountains |
| sides.017 | 80 | the Misty Mountains, the Road to Fornost |
| sides.018 | 80 | the Road to Fornost, the Road to Grey Havens |
| sides.019 | 80 | the Road to Grey Havens, the Trollshaws, the Tower Hills +1 more |
| sides.020 | 80 | Emyn-nu-Fuin, the Central Anduin Vale |
| sides.021 | 80 | the Central Anduin Vale, Lorien, the Grey Havens +3 more |
| sides.022 | 80 | Rivendell, the Redhorn Pass, Dol Guldur +5 more |
| sides.023 | 58 | the Midgewaters, the Old Forest, Weathertop +5 more |

**A2** (41 batches, `storage/sides-groups-2026-10-20/A2/`):

| batch | rooms | areas |
|---|---|---|
| sides.001 | 80 | the Old East Road |
| sides.002 | 80 | the Old East Road |
| sides.003 | 80 | the Old East Road, the Lorien Surroundings |
| sides.004 | 80 | the Lorien Surroundings |
| sides.005 | 80 | the Lorien Surroundings |
| sides.006 | 80 | the Road to Tharbad |
| sides.007 | 80 | the Road to Tharbad |
| sides.008 | 80 | the Road to Tharbad |
| sides.009 | 80 | the Road to Tharbad, the Northern Anduin Vale |
| sides.010 | 80 | the Northern Anduin Vale, the Ancient Broken Road |
| sides.011 | 80 | the Ancient Broken Road |
| sides.012 | 80 | the Ancient Broken Road |
| sides.013 | 80 | the Ancient Broken Road |
| sides.014 | 80 | the Ancient Broken Road, Eregion |
| sides.015 | 80 | Eregion |
| sides.016 | 80 | Eregion, Moria |
| sides.017 | 80 | Moria, Dunland |
| sides.018 | 80 | Dunland, Fangorn |
| sides.019 | 80 | Fangorn, the Shire |
| sides.020 | 80 | the Shire, the Lhun Valley |
| sides.021 | 80 | the Lhun Valley, the Old Forest Road |
| sides.022 | 80 | the Old Forest Road |
| sides.023 | 80 | the Old Forest Road, the Ettenmoors |
| sides.024 | 80 | the Ettenmoors |
| sides.025 | 80 | the Ettenmoors, Southern Mirkwood |
| sides.026 | 80 | Southern Mirkwood |
| sides.027 | 80 | the Misty Mountains |
| sides.028 | 80 | the Misty Mountains, the Road to Fornost |
| sides.029 | 80 | the Road to Fornost |
| sides.030 | 80 | the Road to Fornost, the Road to Grey Havens |
| sides.031 | 80 | the Road to Grey Havens, the Trollshaws |
| sides.032 | 80 | the Trollshaws, the Tower Hills |
| sides.033 | 80 | the Tower Hills |
| sides.034 | 80 | the Tower Hills, Emyn-nu-Fuin |
| sides.035 | 80 | Emyn-nu-Fuin, the Central Anduin Vale |
| sides.036 | 80 | the Central Anduin Vale, Lorien |
| sides.037 | 80 | Lorien, the Grey Havens, the Gladden Fields |
| sides.038 | 80 | the Gladden Fields, Fornost, Rivendell +1 more |
| sides.039 | 80 | the Redhorn Pass, Goblin-town, Dol Guldur +3 more |
| sides.040 | 80 | Tharbad, the Blue Mountains, the Midgewaters +6 more |
| sides.041 | 30 | Ost-in-Edhil, Valinor,  +2 more |
