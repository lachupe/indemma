---
status: design
checked: 2026-12-19
---
# Game messages: the catalogue and where each is shown (FEAT.419)

The user, 2026-11-29, asked for one list of the messages the game sends about the character (an effect got, going on,
partly or wholly removed; spells up, renewed, down; potions; the game's replies) and one rule for where each is shown.
This page is the catalogue by kind and the design of the place table; the table itself is data
(`data/ui/message_places.json`), and the lines are in two tables beside it. Decisions: [ADR 0184](../adr/0184-game-messages-one-place-table-and-community-effect-timings.md).

## The sources and the census

| Source | What it holds | Who reads it |
|---|---|---|
| The line table, `g_affectLines[]` in indemma-libs `mumetext/src/mumetext/CombatLines.cpp` | 126 lines MMapper reads (2026-12-19): an effect up, down or renewed, a condition, a wound tended | MMapper, into MMapper.Char.Affects |
| MMapper's affect library page (its docs folder, frontend-affect-library) | the same lines with their evidence, and what is unknown | people |
| The log rules, indemma-libs `mumeproto/resources/log/rules.json` | about 1,700 rules that rank a line for the Log (0 to 10) | MMapper, into MMapper.Log.Line |
| `data/ui/affects.json` | the 41 effects the client can show, with their words | the client (CharAffects, EffectsStrip) |
| `data/ui/effect_timings.json` | a community timer tool's table: 47 effects with their start and end lines, 37 with a timing, and three other timers (a blinded target, a stored spell, a follower) | the census; no client code yet |
| `data/combat/combat-powwow-patterns.tsv` | the user's powwow patterns, 261 of them on spells and effects | the census |
| `data/config/system/reactions.txt` | where each message is shown and its sound (`effect.CLASS.PHASE`, `moment.NAME.PHASE`) | the client (`Reactions`) and the test |
| `data/ui/message_places.json` | each effect's class and where its state stands | the census and its test; the client in the code step |

`tools/messages_census.py` joins them and writes a report (per class, per effect, and every community line MMapper does
not read); the report is remade by the command, so it is kept in `storage/`, not here. First run, 2026-11-30: 68
effects in 11 classes; MMapper reads a line for 37 of them; 65 community lines MMapper does not read.

**A log is one player's settings, plus additions.** MUME changes its text by the player's settings (the prompt's spinner
`\|/-` while a delayed action runs, the prompt's optional fields), and logs mix in lines MUME never sent (the `stat` timers
`bless (up for - 02:42)` come from MMapper's `_timer` or client scripts; MUME's `Affected by:` lists only names). So prefer
GMCP and MUME's XML tags; where text must be read, match a message's stable core and tolerate optional prefixes; never
conclude that MUME lacks something because a log lacks it, nor that MUME sent something because a log holds it.

**"You wish that your wounds would stop BLEEDING so much!"** means heavy damage taken, not bleeding wounds (the user,
2026-10-15). It stays in the Log; it is not moved to a "Bleeding" display or relabelled (FEAT.44 parked). MMapper and the
client map it to a `bleeding` condition today: treat that label as possibly wrong, ask before building on it.

## The catalogue, by kind

What the game sends, and what is read today. "Read" means MMapper turns the line into an event; "shown" that the client
draws it.

| Kind | Lines the game sends | Read | Not read, or unknown |
|---|---|---|---|
| Spells up, renewed, down (armour, shield, sanctuary, bless, strength, briskness, shroud, sense life, detect magic, night vision, detect invisibility, detect evil, protection from evil, watch room) | one line each way, a renewal line for most | 14 spells, up, down and most renewals | detect evil's own down (`You sense the red in your vision disappear.`) and renewal; night vision and protection from evil renewals; shroud's other down wording (`You feel more exposed.`); `Your eyes tingle.` is deliberately not read (night vision or detect invisibility) |
| Boons that are not spells: potions, draughts, miruvor, items, horns | a start line and an end line, the community table has 16 | battle glory, orkish draught, antidote's end, blood of sauron's end | miruvor (both lines), blood of sauron's start, second wind, anger, shadow-link, spectral health, the two robes, heightened senses, dark aura, haste tea, shadow-veil; `potion` is known from `stat` only |
| Troubles that last (tiredness, haggardness, lethargy, depression, disorientation, disease, chill touch, smother) | a start and an end line | 8, some only their end | winded, torpor, heavy burden, the faded phases of heightened senses, dark aura and haste tea; the start of disease, chill touch (the community table has `An icy gust of wind makes you shiver with cold.`) and smother |
| Conditions (poison, blindness, sleep, paralysis, webs) | a line as it strikes, a line as it ends; webs have no end line | all five | the community's dreaming and blindfolded (both on one quest); the poison line `A hot flush overwhelms your brain and makes you dizzy.` (a player's highlight, not checked) |
| Wounds got | none known: no source of six has a line that makes a wound | from `stat` and `info` only | the line itself: census (b), only from a real capture |
| Wounds going on, tended | `Your wound is now poorly bound.` and the other bind and clean lines | yes, they change the wound `stat` listed | - |
| Wounds over | `You don't have any wounds to bind.` (the answer to `bandage`): no unbound wound is left | yes, the unbound ones and the bleeding go | a bound wound that heals: no line says so; the next `stat` drops it |
| Wounds partly cured (cure critic takes some away) | the heal lines (`You can feel the broken bones within you heal...`) | read as `heal`, then ignored | which wound went: no line says; a `stat` after it settles it |
| Bleeding | `You bleed from open wounds.` and two more, repeating | yes; it ends a minute and a half after the last | MUME never says it stopped |
| Hunger and thirst | `You begin to feel hungry.`, then `You are hungry.` repeating | up and repeat | the end: the community table has `You do not feel hungry anymore.`, `You are not thirsty anymore.`, `You feel less thirsty.`; `You are full.` is said for both, so it is no end of either alone |
| Locks (noquit, novoid, nosneak, panic) | panic's flight and `You feel bolder.`; the others say nothing | panic | the other three come from `stat` only |
| Being (mandos sleep, comfortable) | comfortable has four lines in the community table | none | all |
| Other people and things: a blinded target, a stored spell, a follower | `<name> seems to be blinded!`, `You stored it.`, `<name> starts following you.` and their ends | the blind condition on others | the stored spell and the follower lines (the community table names them and their timers) |
| Heals and their strength (FEAT.522) | `Your scratches and bruises disappear.` (cure light) and one line each for cure serious, cure critic, heal and a pale blue stone; the room's `X heals Y.`, `X looks better.`, `X glows briefly as healing energy flows into him.` | `affect` `heal` with the strength in `effect` | the strength of a heal seen on somebody else (the room's lines do not say it) |
| Room happenings that are not a fight: portals, teleport, summon, transfer, recall, a mushroom made, sneaking and hiding, the icy ring (FEAT.522) | see the spec's `MMapper.Room.Event` table | `MMapper.Room.Event`; the mushroom also joins `MMapper.Room.Contents` | a portal closing; the icy ring's middle stages; the falling-disappear line (a fall room, no effect) |
| Delayed skills that are no spell: bandage, pick, search, track, hide, the player's own bash (FEAT.522) | a start line each (bash none: its command) | `Combat.Event` `skill` started, done at the prompt, broken | others' finishes (`X successfully binds his wound.`, `X skilfully picks the lock ...`) |
| A watched room's lines (watch room, FEAT.522) | every line of that room with `[name] ` before it | told apart before any reader: the Log with route `watch`, nothing else | a name MMapper did not see cast (it started while the spell was up) |
| The character's own moments: a death, a level gained or lost, experience lost (FIX.1083) | `You are dead! Sorry...`, `Ouch! You lose a level!`, `You gain a level!` | the death as `Combat.Event` `death` naming you; the level and experience from MUME's own figures (Char.StatusVars, the `info MMXP` reply asked at once on an experience fall, Char.Vitals' xp), never from the wording: CharMoments, into the change notices with the time | a level-loss line has no event of its own: the level comes with the reply a few seconds later |
| Replies to commands: stat, score, info, eat, drink, inventory | many | stat, score and info as packages | they are replies, not effects: they stay in the game text |

Conflicts between the sources, kept open until a capture settles them: `A warm feeling runs through your body.` is the
antidote's start in the community table and a failed potion in another tool, while MMapper reads `..., you feel
better.` as poison's end; hunger's start is `You begin to feel hungry.` in MMapper and `You are hungry.` in the
community table; dark aura lasts 390 then 1560 seconds in one table of the same tool and 210 then 3600 in its potion
notes; `You feel less hasty.` and `Your energy wanes as your second wind fades.` end one effect and start the next.

## The place table

Places: the Log (always), the game text (always), the status line at the lower right (what lasts; icons with FEAT.412),
the change notices at the lower right (a fading line for a start, a renewal or an end), the alert beside the player's
frame (what changes what to do now), or no place of its own. The portrait row goes with FEAT.412 and is not a place.

Each message has a class (spell, boon, trouble, condition, wound, bleeding, need, lock, heal, being, other, reply), a
phase (got, continuing, refreshed, partly cured, lost) and a severity (any, critical). The class says where its state
lasts; the row for class, phase and severity says where the moment is said:

| Class | got | continuing | refreshed | partly cured | lost |
|---|---|---|---|---|---|
| spell, boon | change | - | change (counts up, ×2) | - | change; a protection lost in a fight: alert |
| trouble | change | none | - | - | change |
| condition | change; poison, blindness, sleep, paralysis, webs: alert | none | - | - | change |
| wound | change; critical or grievous: alert | none (the cell changes) | - | change | change |
| bleeding | alert | none (renewed in place) | - | - | change |
| need | change | none (never again) | - | - | change |
| lock, being, other | none (the status line, or a later group, shows it) | | | | none |
| heal | - | - | - | change | - |
| reply | the game text only | | | | |
| event (death, level, experience) | change; a death critical | - | - | - | change; a level lost critical |

The rules (the review of 2026-11-30): the Log and the game text always hold the line too, and nothing else is shown
twice; a continuing message updates its cell and never notifies again; change notices in a fight join into one line per
effect; a reply to what the player typed stays in the game text; no sound for now. An effect's `word` (its word beside
its icon: wounds when critical or grievous, poison, blindness, sleep, paralysis, webs, bleeding, hunger, thirst, panic)
is FEAT.412's list of the important ones.

## Next steps

Done: the census (it reads the line table and the log rules from the indemma-libs checkout since FEAT.441 moved them
there), the place table, and its one reader (`MessagePlaces`, asked by the status line, the change notices and the
alert). The census of 2026-12-19: 126 lines read, 18 community lines left unread on purpose (their reasons are beside
the table in CombatLines.cpp).

1. FEAT.412, the icons at the lower right.
2. The after-effects, a line that ends one effect and starts the next (`You feel less hasty.`, `Your energy wanes as
   your second wind fades.`, `Your new-found clarity fades and is replaced by a slight headache.`, `The dark aura
   surrounding you fades.`): one line gives two events in the line table. Filed as its own ticket.
3. Census (b), from real captures only: the line that makes a wound, which wound a partial cure took, a potion's own
   lines, the end of hunger and thirst. Filed as its own ticket; nothing is written from a help page or a guess.
4. Open: whether a cited community timing may draw a countdown (ADR 0123 forbids invented ones; these are cited, not
   invented), with the learned time per character marked as measured.
