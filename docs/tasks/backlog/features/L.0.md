---
id: "L.0"
kind: "feature"
status: "done"
priority: "P2"
area: "Live-session checklist"
legacy_id: "L.0"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6561-6661"
closed: "2026-10-29"
---

# L.0 Capture mode

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6561–6661

- **L.0 Capture mode** (2026-10-01; CHANGELOG): `docs/capture-wishlist.md` is the list of MUME's lines still to see,
  with what to do to bring each about; Game › Capture writes them down while playing (`user://captures/live/`), and
  `tools/capture_review.py` turns the captures into proposed patterns. Open: a first live session with it on; lines
  no parser matched (MMapper's to log); a "wanted here" hint in the room panel; turning each capture into an MMapper
  package and its entry to "confirmed".

*live*. Everything so far was fed by unit frames and by logs that end in 2012. One session with an
MMapper frontend log (GMCP on), using one new and one old character, settles most of this.

**Rooms and the map**

- `Room.Info`'s shape (`id` a number) and its order: before the room text and before MMapper's
  position? `Room.Chars.Set` before the prompt? Is it sent again on a repeated `look`?
- `Room.Info` when blind, in magical darkness, in fog, or in an unlit room at night: no id? a null
  name? exits with ids? MMapper assumes there is no id (`room.cpp:106`).
- Are hidden exits listed only once found, and flagged `hidden`? What is the wording of a
  successful `search <dir>`? It is in none of 1,822 logs.
- Does an exit behind a closed door carry its destination id? Does MUME send `closed` plus the name
  for a shut door that is not secret?
- `Room.UpdateExits`' shape: single-letter keys? the whole exit restated? `false` for removed? Does
  it apply to the last `Room.Info`'s room?
- Room.Known: does it persist across logins, rent and death? How long is a veteran's list? Do
  `scout` or `look <dir>` add to it or send a Room.Info? What is `look <dir>`'s wording?
- MMapper never makes up a `Room.Info` of its own; this rests on a grep.

**The character**

- StatusVars `race` and `subrace` words for characters other than trolls; only
  `{"race":"Troll","subrace":"Cave Troll"}` is known. What does `subclass` hold? Does a Beorning's
  bear form change them? How are subraces chosen today?
- Where does a new evil character first stand? Where do prayers land?

  | Pray to | Candidate rooms |
  | --- | --- |
  | Grey Havens | 17219 or 1607 |
  | Shire | 2432 |
  | Blue Mountains | 74 |
  | Anduin Vale | 104493 or 9191 |
  | Tower Hills | 1594 |

  Also: does a Black Númenórean land at Tharbad or at random? Are Goblin Town, Zaugurz Outpost and
  the Troll Warrens landing rooms?
- `Char.Vitals`: does it carry every field or only changes? Does it send `ride`, `bashed` and
  `waiting`, and when do they flip? What does `position` say while bashed? The 4 s and 2.5 s holds
  assume sitting. Does it flip to fighting on engagement?

**Fights**

- Readings to confirm:
  - "Your head stops stinging." ends the player's bash (624 of 723 cases);
  - "You stand up." gets the player up;
  - "You are stunned..." and a `condition` event lay the figure down;
  - a dodged bash floors the basher ("you topple over").
- Cast messages: broken and refused casts, "Impossible! You can't concentrate enough.". The
  player's own cast is taken as `done` at the first prompt after it, which would also fire after
  "You mispronounced...".
- Markup and keywords:
  - how MUME nests `<hit>`, `<damage>` and the participant tags;
  - the vocabulary of `Room.Chars.flags`, and how a bashed mob is reported;
  - whole-word or prefix keywords (`2.orc`, `examine 1.rat`, `look ur`);
  - where a newcomer joins the room order, and how long a knockdown lasts.
- Rider and mount in Room.Chars:
  - `riding` or `driving`, on which half, as an id or a name?
  - does the player's own mount name "you"?
  - when both halves carry `riding`, the first in MUME's order is taken as the rider.
- On the player's own death, the relocation to the death hall restores the pose from Vitals, with a
  30 s fallback.

**Items and containers**

- `wear X finger` is inferred and never appears in the logs. Also check `wear X neck|wrist|belt`,
  today's wear labels, and `worn about waist`.
- Container numbering (are worn containers counted before carried ones?) and `look in 2.pouch`.
  Keyword guesses: "sable", "skin", "set". `used as light` appears only in 2005 test-server logs,
  and a drop there sends `hold X`.
- Object markup:
  - Does MUME still wrap room lines in `<object>`? A top-level `<object>` may be an inventory line.
  - Are stacked objects written `[ 3] ...` or `... [3]`?
  - Does Room.Chars `desc` equal the room line exactly?
- Lock readings: "You manage to enable the lock." means locked, "You seem to be unable to pick this
  lock." pickproof. Item readings: "You can't carry that.", "You are not holding that item.",
  "(invisible)".
- Room.Contents shapes as specified; the Character field with real StatusVars; blank lines and
  prompts as MMapper's parser sees them (no MumeXmlParser was ever fed real XML).

**Notables**

- Their `Room.Chars` names, and whether "(glowing)" comes in `flags` or at the end of `desc`.
- 17 entries are unverified: Gandalf, Saruman, Radagast, Goldberry, Beorn and his bear, the Balrog,
  the Nazgûl, the Mouth of Sauron, Treebeard, Leaflock, huorns, Shelob, great spiders, great eagles,
  Gwaihir, Landroval.

**Weather**

- Is `weather` `" "` outdoors and null indoors? Does `*` still appear at night? Do `Event.Sun`,
  `Moon` and `Darkness` reach players indoors, and how often?
- Dense fog in `Room.Info` and `Room.Chars`, and in XML mode.
- Is the snow line inside `<terrain>`? Where do the frost and ice lines sit? Does a snowstorm's
  prompt show `"` or `*`?
- The darkness spell's line; how the weather maps look, and how big a cell is.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed bundle / screen-check note; items re-filed where live
