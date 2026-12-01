# The sides reading pilot (sd-2), 2026-10-20

The question (the user, 2026-10-20): which rooms to read with a dedicated reader, and which source of the feature
catalogue holds up best. Read first: [features.md](features.md) (the catalogue) and docs/room-reading.md 9.12/9.13
(the sides reading).

## What was run

- **The prompt**: `data/world/readings/sides_prompt.md` **sd-2** = sd-1 (one row per side: kind, sense up/down,
  here/next/far, way, height and rock words, a quote that names the direction; one `self` row) plus a `features` list
  (overhang, arch, spire, outcrop, boulders, scree, cave mouth, cleft, ledge, ruined wall, standing stones, thicket, lone
  tree, other), each with side, here/next/far, count, size and look words, basis and quote. `tools/room_reading.py`
  check and store validate the features rows (vocabulary, quote in the room's own text).
- **The rooms**: `tools/reading_targets.py --sample-per-reason 32 --seed 7` (160 rooms, 32 drawn for each reason) and 80
  random outdoor rooms with **no** reason (the control): 240 rooms, three batches of 80.
- **The readers**: three Sonnet subagents (the room reading's way: one Read, the JSONL in two Writes), about 150,000
  tokens each, 470,000 in all: **about 2,000 tokens a room**. 3.5 to 4.5 minutes per batch, run side by side.
- **Stored**: all 240 lines passed the check (0 rows dropped): `data/world/readings/sides/<area>.jsonl.gz`.
- Run folder (batches, raw output, the catalogue and targets as they were before): `storage/sides-pilot-2026-10-20/`.
  `tools/sides_study.py` makes the numbers below from it.

## The reader, checked by hand

36 random rows (sides and features) read against their rooms: **35 right, 1 wrong** (stalagmites called spires).
It quotes faithfully, keeps far things far ("the distant forest" is `far`), and says `sense: null` rather than guess.
What it misses, by its rules: a face the text names without a direction ("flanked by sheer drops on all three sides"
goes to `self.around`, not to sides), and now and then a feature the text names in passing. A next version (sd-3)
could turn an `around` of "all sides" / "all three sides" into side rows for the sides with no exit.

## Which source holds up (catalogue entries made before the run, in the 240 rooms)

| source of the entry | backed by the reader |
|---|---|
| reading, two sources agreeing (`sure`) | 36 of 43, **84%** |
| reading, one source (`candidate`) | 54 of 73, 74% |
| description regex alone (`unconfirmed`) | 75 of 105, 71% |
| exit flags (CLIMB faces) | 20 of 37, 54%: the words are silent where the flag speaks; not evidence against the flag |
| zone (cave mouth from the grid) | 0 of 7: the same, the words do not mention the cave |

Disagreements looked at by hand (20): the reader was right about as often as the old reading where both read the words
(a far mountain range, "thick brush" beyond the fields, a ledge above you, an outcrop the reading called a boulder;
the reading right on "sheer drops on all three sides", a thicket and a cliff the reader left out). Exit flags and zone
cave mouths stay as they are: the reader cannot see them.

## Which reason picks rooms worth reading

"Found": the reader wrote a sheer, steep, chasm, gorge, ledge, scree or waterfall side at the room's own edge, a feature
here or next, or a `self` of cliff top/foot, ledge, gully, summit or ridge. "Claim held": the reason's own claim (a jump
side read as steep or sheer, a way up or down read as a face, an extreme floor read as a summit, ridge, cliff top,
gully...).

| reason | rooms | found | claim held |
|---|---|---|---|
| regex (a feature word nothing else backs) | 75 | **87%** | 87% |
| reading_hint (a side row worth a look) | 107 | 78% | 78% |
| height_extreme (floor \|z\| ≥ 2 in its area) | 49 | 76% | 59% |
| height_jump (a storey to a neighbour, or a baked cliff/steep side) | 72 | 75% | 54% |
| updown (a way up or down) | 69 | 64% | 52% |
| control (no reason) | 80 | 15% | |

(A room can have several reasons, so the rows overlap.) **Best: regex and reading hints. Worst: up/down exits**, which
is still four times the control. 15% of the reasonless rooms still had something: reading the remaining ~13,900
outdoor rooms later would add roughly 2,000 rooms with a feature, at the same cost a room.

## The layers

- `data/world/reading_targets.json` (`tools/reading_targets.py`): 12,200 rooms, each with its reasons and details, a
  score, and `read` (the sides prompt version stored for its current text). The reasons are a registry (`SELECTORS`):
  a new reason is one function. Select for a run: `--reasons`, `--areas` (a zone), `--unread`, `--sample-per-reason`,
  `--keys-out=FILE`, then `tools/room_reading.py prepare --sides --keys-file=FILE`.
- `data/world/readings/sides/` (`tools/room_reading.py store`): the readings, by area, with their prompt and date.
- `data/world/features.json.gz` (`tools/feature_catalogue.py`): the catalogue, now with the `sides` source and
  `trust` sure / candidate / doubted.

## Running it further

| what | rooms | tokens (at ~2,000 a room) |
|---|---|---|
| the remaining rooms with a reason | ~12,050 | ~24 M |
| regex + reading_hint only (the best two) | ~9,000 | ~18 M |
| one zone for geometry work (e.g. `--areas="the Misty Mountains"`) | a few hundred | ~1 M per 500 rooms |
| every outdoor room | ~26,000 | ~52 M |

Per the standing rule, a large run is paced to the 5-hour usage slots and run with the room-reading Workflow runner
(`tools/room_reading_workflow.js`, args from `room_reading.py runner-args`), not by hand.

## Haiku 5.5 against Sonnet on the same 240 rooms (the user asked, 2026-10-20)

Same batch files (sd-2), three Haiku 5.5 readers, compared with `tools/sides_compare.py` (each line through the
check, so what is compared is what `store` would keep). Run folder: `storage/sides-haiku-2026-10-20/` (not stored).

| | Sonnet 5.5 | Haiku 5.5 |
|---|---|---|
| lines kept | 240 of 240 | 239 of 240 (one key miscopied) |
| side rows kept | 335 (1.40 a room) | 289 (1.21 a room), 1 dropped (quote not in the text) |
| feature rows kept | 121 | 109 |
| tokens a batch of 80 | ~157,000 | ~206,000 (and a first try lost: its Read is capped at 25,000 tokens, so it needs `allow_large`) |

On the 274 sides both named: same kind family 87%, same kind 85%, same up/down 89%, same here/next/far 82%. Sides
only one of them named: 60 Sonnet only, 15 Haiku only; **strong sides at the room's edge (sheer, steep, chasm, gorge,
ledge, scree) only Sonnet wrote: 6, only Haiku: 0**, and 11 more where both named the side but only one called it
strong. Features: 83 in common, 32 Sonnet only, 25 Haiku only.

14 rooms where they disagree, judged by hand: Sonnet better in 6 (an escarpment, a wall of rubble, the cliffs above a
river, a cave mouth, a pit wall, no lone tree in the mallorn's branches), Haiku better in 5 (Sonnet invented boulders
twice and called stalagmites spires; Haiku added a thicket and a ledge the words support), 3 even.

Haiku 5.5 is far better than Haiku 4.5 was on the room reading (9.4: 16% of quotes not in the text; here 1 of 290).
But it **misses faces**, the rows the bake needs most, and it used more tokens a batch; at roughly half Sonnet's price
a token that saves about a third, not more.

**Recommendation: Sonnet stays the sides reader.** Haiku could read rooms where only dressing is asked (regex or
vegetation reasons, no land reason), if the saving ever matters; it would need `allow_large` in the reader's prompt.

## Step two: the neighbours of the pilot's findings (2026-10-20)

The user: when a reading finds something worth changing on the map, read a few rooms round it to firm it up. The
pilot's 240 readings gave 74 findings in 53 rooms (a strong edge side the bake does not draw, or a cleft, ledge,
overhang, spire, arch or cave mouth); `reading_targets.py` `near_finding` listed their 320 unread neighbours (exits and
the cells round them on their level). Four Sonnet readers, ~680,000 tokens (~2,100 a room); all 320 kept and stored.
`tools/sides_findings.py --step1=storage/sides-pilot-2026-10-20/keys_all.txt` judges each finding by its neighbours.

| finding | backed by a neighbour | silent | against |
|---|---|---|---|
| sheer cliff at the edge | 14 of 18 | 4 | 0 |
| gorge / chasm | 8 of 10 | 2 | 0 |
| ledge (side) | 6 of 6 | 0 | 0 |
| scree (side) | 1 of 4 | 3 | 0 |
| cleft (feature) | 12 of 15 | 3 | 0 |
| ledge (feature) | 7 of 9 | 2 | 0 |
| overhang | 0 of 5 | 5 | 0 |
| arch, spire, cave mouth | 4 of 7 | 3 | 0 |
| **all sides / all features** | **29 of 38 (76%) / 23 of 36 (64%)** | | **0** |

"Backed": the room across that side reads a face toward us (or stands on a cliff top or foot, a ledge, a gully, a
slope), or a room beside reads the same face on the same side; for a feature, a neighbour reads the same kind. Judged
by hand on 16 of them, the backing is a little kinder than the truth: a neighbour that only "stands on a slope", or a
cave mouth backed by the cavern room it opens into. Two silent ones were the reader's own mistakes (a farm well read as
a chasm, stalagmites as a spire).

What it shows: **what runs on (cliffs, gorges, chasms, ledges, clefts) is backed by its neighbours three times in
four; a point feature (an overhang, an arch) sits in one room and its neighbours say nothing**, which is no doubt of
it. So step two now follows only what runs on (`RUNS_ON`); point features are read once. No finding was contradicted.

Step two's own readings found more: 245 further rooms are listed by `near_finding` now (they follow the cliffs and
clefts on along their line). The catalogue after both steps: 16,078 entries, 497 from the sides reading, 240 older
entries doubted by it.
