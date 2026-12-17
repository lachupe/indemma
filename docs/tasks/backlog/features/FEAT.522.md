---
id: "FEAT.522"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "159a7eb9311a 2026-12-10"
asked_user: "2026-12-16 159a7eb9311a 5b71c0d3841d01f2 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
---

# FEAT.522 — The MMapper batch for effect events (MMapper and client decoding)
## Goal and scope

Everything the later looks need from the game text, parsed once in MMapper.

Kind and size: FEAT. Size: medium-large. Two repositories (MMapper `mume3d` branch, mume3d); client decodes in the
  same change with labelled stubs; the frontend spec updated.

Scope:
  1. **Watch-room prefix first**: while watch room is up, recognise `[key] ` **once, before any line parser runs**, strip
     it and send the line on as a remote line with the key (not per pattern; today `RoomDoors` and the heal patterns can
     match remote lines).
  2. **Heal strength**: the spell or strength in the `affect` heal event (the four heals are one event today).
  3. **The player's own spell name** on `started`/`done`, from the command MMapper forwarded (client never parses the
     typed command).
  4. One new package `MMapper.Room.Event {kind, phase, actor, target, detail}` (owner may rename): `travel` (portal open
     with the exit if named, portal sense, depart/arrive "suddenly appears/disappears" and "slowly fades", summoned,
     transferred, recalled), `create` (mushroom tested **before** summon; MMapper adds the mushroom to the room contents
     on the line), `stealth` (sneak-move, hide-leave); portal direction passed through when the line names one.
  5. Icy ring ("Your icy ring feels thinner than before.") as an event; find out whether MUME gives any line for others'
     rings (the user: "Why not everyones icy ring shows a little effect?"); report if not.
  6. Entering a room mid-cast: find the room-list wording ("X is here, casting a spell" style) in the logs and send an
     event so a figure can be shown casting.
  7. Delayed skills' start and finish for bandage, pick, search, flush, track, hide (FEAT.100 continued), the player's own
     bash start.
  8. Tests from the catalogue's lines (golden lines for each), including "A magic mushroom suddenly appears." versus
     "A young rat suddenly appears."

The user's words: "add a watchroom <key x> panel next to logs, where everything you get with this key is
  redirected from the log."; "We need to make it obvious which heal it was."; "scrolls and people using them casts
  spells without incantation. You can also enter the room to only see the last piece of casting landing. though whn you
  enter the room you see someone standing here casting a spell or something, so we can piick up on casting animation and
  end it as soon as the spell ends."; "Why not everyones icy ring shows a little effect?"; "We just need to trigger
  them properly and in time."

Fact and owner: none new; reads the row added by FEAT.520

## Acceptance

- a remote `[key]` line never reaches any parser of the player's room (door, heal, blow) nor moves a
  figure; the four heals arrive as four distinguishable events; the mushroom line is never read as a summon and the room
  contents gain the mushroom without a `look`; every new event is wired end to end (decoded, routed, counted when
  unknown); golden tests pass; a scroll or wand cast arrives without an incantation and is still one cast.

## Validation

quick_gate on the branch. Acceptance is rules a correct result satisfies, never map state. Perf tour (Mobile) and the user's look as the ticket says; no bake unless the gate's stale-from stage says so. Size limits only warn.

## Decisions and evidence

Source: indemma-knowledge, readings/spell-effects-2026-12-05/ (visual-design.md, start with its "Decisions"; review.md, Fable's review, order in its section 4, the user's verbatim answers at its end; tickets-draft.md, where this was FEAT.522).
Rules for every ticket of this set: all effects written by us (own shaders, CPU particles), no packs; the muted style of the user applies throughout; the facts registry row for "what an event looks like" arrives with FEAT.520.
Dependencies: none to start (parallel with FEAT.521); blocks FEAT.523, FEAT.524, FEAT.525, FEAT.526.

## Handoff / resume

Landed: Indemma 17c91669e4 (2026-12-05, land/nb1205l); libs 4975322c8c on indemma-libs main; the mapper half is the commit of the field below, on its branch mume3d.
Updated: 2026-12-05 CET
Commit: Indemma feat/fx-events-522 (this branch); the libs and the mapper commits are on the lines below.
Libs: https://github.com/lachupe/indemma-libs.git feat/fx-events-522 4975322c8ccbc0cb092709e8c1cf50e6a9017e48
MMapper: https://github.com/lachupe/MMapper.git feat/fx-events-522 f464c02eca5c564195962a0a07a2fed7429a5188
Implemented: watch-room prefix read once before every reader (WatchRoomLines, both hosts: MMapper and mumecore), the
  line to the terminal and the Log only (route `watch`, field `watch`); MMapper.Room.Event (travel, create, stealth,
  ward; mushroom tested first and added to Room.Contents); heal strength in `affect` `effect`; the player's own spell on
  `cast` started/done from the forwarded command; scroll/wand/stone casts (no incantation, one cast); mid-cast room
  line (`quality` midway); Combat.Event kind `skill` (bandage, pick, search, track, hide, own bash from the command),
  Log tag `combat.skill` alone. Client: RoomEventFeed (labelled stub signals, unknown counted), CombatFeed `skill`
  signal (stub) and own spell on done, ImportantLog `watch_line` (stub; the line stays in the Log until the panel),
  decoder shape, vocabulary, golden frame; spec and game-messages updated.
Validation: indemma-libs ctest 32/32; MMapper ctest 23/23 (TestClient with a clean XDG_CONFIG_HOME); Indemma
  tests/effect_events_smoke.gd 8/8; quick_gate (see the hand-over).
Next action: land the three branches together (libs first, then MMapper's submodule, then Indemma); rebuild
  libmumecore_godot from the libs branch. Looks: FEAT.523-526.
Blockers / unverified: no MUME line for others' icy rings wearing thin (only "X's icy ring shatters." for the room);
  no portal closing line; others' bandage/pick finishes not read (they would change the Log's ranking); a watch room
  already up before MMapper started is not recognised (no name known); MUME's spell abbreviation rule assumed
  word-prefix (an ambiguous name gives no spell).
