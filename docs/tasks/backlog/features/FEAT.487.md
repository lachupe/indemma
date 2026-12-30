---
id: "FEAT.487"
kind: "feature"
status: "parked"
priority: "P2"
area: "gameplay/magic"
renamed_from: []
owner: "unassigned"
---

# FEAT.487 — Locate spells as marks: locate life, locate, locate magic, scry and find the path read into the map
## Goal and scope

The user, 2026-12-03 (exact words, the whole request):
> Launch an agent to dig up, check and implement:
> * gmcp group support, grouping support in general (X raises hand -> group him via showing gup button or quick action)
> * someone says and tells "resc" or 'rescue" -> button, or quick action to try "rescue X"
> * news reader, board reader, help files reader -> all about the same, long texts with pager. Plus some interface to select what to read, examine the board or news files. There are a few boards, news and justice at least.
> * May be a filtered reader for communications, with short timestampt.
> * timestampt on keypress in transcript and log
>
> Read the whole mume docs, see if i am missing something!
> Check all commands and what the user can do!

The study behind this ticket: `<storage>/mume-docs-audit/` (COMMANDS.md, GMCP.md, GAPS.md), from MUME's help pages
fetched 2026-12-03 (https://mume.org/help/<topic>, pages generated 2026-11-30) and the community logs in
`keep/mume-logs/elvenrunes`.

Added the same day, the user's exact words: "Also magic locate and watch room, scouting , map command and weather
command i think. All give huge output. Probably transcript is out best friend at the moment", and "magic locate
might be actually well improved using tooling".

The far-sight family: what a Magic User learns about places away from them, read into marks on the map. The
Transcript keeps every line as it is; the marks come on top.

### What MUME prints (help pages fetched 2026-12-03; lines from keep/mume-logs/elvenrunes)

- `cast 'locate'` with no key: the magical key of the room you stand in ("This key is needed when using the
  teleport, portal, scry and watch room spells", https://mume.org/help/locate).
- `cast 'locate life' <creature>` (level 11): one line per place, **no direction**: the name, the terrain, a distance
  word and the room's key:
  `a trained horse          - In a field    Near      key: 'immiifam'`
  `a shadow                 - Indoors       Near      key: 'elnyciziz'`
  Distance words seen: Very near (7), Near (16), Far (15), Very far (98). Terrain words: In a field, Indoors, In a
  forest, In a swamp, In brush, On a road, On a hill, ... The same key may repeat (several creatures in one room).
- `cast 'locate' <key> [<miles>]` and `cast 'locate magic' good|evil [<miles>]`: a "mental map": an ASCII disc of
  about 63 lines by 64 columns, through MUME's pager ("*** Return: continue ... (81%) ***"): `X` the caster,
  digits the places found, `-`/`=` lands in range, `?` beyond it, spaces for unknown; "you will not receive any
  information on hidden or indoors places". The disc's scale is the range (miles); whether north is up is not stated
  (to verify live).
- `cast 'scry' <key>`: "You let your inner eye find the area... and you see:" then the room's name and description.
- `cast 'watch room' <key> [<name>]` (level 16): for hours, while the caster rests, every line of that room comes
  prefixed with the name (or the key).
- `cast 'find the path' <key>`: the shortest route from here as directions, within the caster's power.
- `scout <dir>` (any class): looks into the neighbouring room without entering it (help scout); the room's text
  comes as a room display (MMapper already queues it so the map does not move).

### Proposal ("well improved using tooling")

1. **MMapper parses** (MUME parsing belongs to MMapper): a package `MMapper.Locate` with
   - `{kind:"key", key}` for the room key of the caster's room (MMapper knows the room: it can keep key → room id in
     its map data, a learned per-room field, so later results resolve);
   - `{kind:"life", target, rows:[{name, terrain, distance, key, room:<id or null>}]}`;
   - `{kind:"disc", key or aura, range, you:{col,row}, marks:[{label, col, row}], cells:[...]}` from the ASCII
     disc (assembled across MUME's pager);
   - `{kind:"scry", key, roomName, desc, rooms:[candidate ids]}` (MMapper's name+description match, as it matches
     rooms when walking);
   - `{kind:"path", key, dirs:[...]}` for find the path;
   - watch room lines tagged `{watch: name}` so the client can route them.
2. **Client marks** (minimap and large map, a LocateState keeping the last few casts as a short history the player
   can step through):
   - a key MMapper (or the client's own store) resolves to a room: a pin on that room with the creature's name;
   - an unresolved locate life row: a ring band around the player for its distance word (calibrated from resolved
     rows: each resolved row gives the true distance of its word), with the map rooms of that terrain inside the
     band lit as candidates;
   - a disc: each digit becomes a sector mark at its bearing and distance from the player (col/row offset from X,
     scaled by the range); several casts from different places narrow it (intersect the sectors);
   - scry: the candidate rooms lit, one pin when the match is unique;
   - find the path: the route drawn like the client's own route.
3. **Buttons on a result row** (click only): Scry, Teleport, Portal, Watch room, Find the path, each filling
   `cast '<spell>' <key>`; "Copy key".
4. **Watch room**: its lines go to a "Watched: <name>" filter in the Comms reader (FEAT.484's chips) as well as Main.
5. **Scout**: the scouted room's figures marked on that neighbour on the map for a minute ("seen by scouting").
6. The Transcript keeps every line (the user: "Probably transcript is out best friend at the moment"); a disc can be
   opened in FEAT.467's reader as monospaced text.

Rules: these are information (passive) uses; nothing is cast by itself (https://mume.org/rules/actions, fetched
2026-12-03).

Fact and owner: new facts "locate.result" (LocateState) and "room.magic_key" (MMapper's room data, learned); add the
rows in the branch.

MMapper must change: **yes** (the readers above, a learned room-key field, the package, TestFrontend cases from the
quoted lines, a golden frame, the spec section).

Files: MMapper src/parser/ (a LocateLines reader; pager assembly as in spec 34.1), src/frontend/, the map storage for
the key field, protocol_vocab.json, tests; Indemma src/runtime/session/ (protocol.gd, package_router.gd, new
locate_state.gd), src/runtime/hud/minimap.gd and the large map overlay, a result panel (small window or the
reader's pane), smokes.

## Acceptance

- After `cast 'locate life' horse`, every row with a known key is a pin on its room; the rest are distance bands
  with candidate rooms lit; the last few casts can be stepped back through.
- After `cast 'locate' <key>`, the disc's finds are sector marks from the player on the map.
- A scry's room is lit on the map (one pin when unique).
- Nothing is cast by itself; every line still reads in the Transcript.

## Validation

MMapper TestFrontend for each shape quoted; Indemma smokes with synthetic packages; quick_gate; an off-screen map
picture; the user's live look (a mage).

## Decisions and evidence

- Counts and lines: <storage>/mume-docs-audit/COMMANDS.md ("Magic that reports at a distance") and GAPS.md.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: a live capture of each spell's output (north-up? the disc's scale; whether keys are the same for every
character) on a mage, then the spec section and MMapper readers
Blockers / unverified: the disc's orientation and scale; whether a room's magical key is the same for all players
(if per character, keep the learned keys in the client profile, not in MMapper's shared map)

## Proposal 2026-12-30, not yet decided by the user

The user, 2026-12-30: "How could we display it? Zooming out greatly is not nice, minimap is too small. Do we want some enchanced map for that? I think locate life gives a huge map." By the recordings the big map comes from locate KEY; locate life prints a list with a distance word and a key, no direction. Proposed: no new map. The minimap keeps its zoom and gets an arrow on its rim; a click on it or on a row of People and Field's Locate page opens the large map fitted to the player and the finds, and closing it restores the zoom. A list row gets a pin only where its key is known to be a room, else its distance word. Mock-up: <storage>/topics/cockpit-looks-1230/index.html. First step stays a live cast: which way is up, and how many rooms one step of the map is.
