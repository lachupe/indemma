---
name: indemma-apply-finds
disable-model-invocation: true
description: >-
  Fetch, review and apply what players' clients learned while playing (play updates of items, exits, mobs and rooms) into the
  data the game reads, as reviewed updates on a branch off latest main. Use for "apply the finds", "play updates",
  "gathered examines", "new looks", "exits data from players", "pull the updates", or when a goal that reads such data closes.
---

# Apply play updates

Runs: this session for the review; an Opus subsession for a large apply ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

The client never writes tracked data (FEAT.417): what a player learns (an item's words, what an exit showed, a mob's examine or
model) goes out as one `update` record `{store: items|exits|mobs|rooms, key, entry}` over the requests Worker (kinds: `request`,
`update`). Commands: `tools/finds.py` (module docstring; code in `tools/finds_updates.py`).

1. `python3 tools/finds.py pull` stores every non-request record in keep/finds/remote/records/<date>.jsonl (verdict `stored`) and
   deletes it on the Worker; updates are never filed as tickets.
2. `python3 tools/finds.py updates [--store=items|exits|mobs|rooms]` keeps the newest update per (store, key, install), diffs each
   against the CURRENT entry in data/items/items.json, data/world/exits.json, data/mobs/mobs.json or the map seed (data/map: name, description, area, terrain), skips what main already
   has, marks two installs that disagree as conflicts, and serves a review page (Take / Drop / comment, as accept.py does).
   The user reviews it, or this session does when the user says so: the words are the game's own; a conflict is a case for the
   user, never silently decided; keep every look word (never drop them).
3. On a fresh branch off the latest origin/main: `python3 tools/finds.py apply-updates <storage>/finds-updates/<file>.json`
   (preview), then `--write`: merges the taken entries (dictionaries merged, leaves replaced, lists joined with main's first, new keys added; off-map rooms, passing states, the names in `<storage>/finds-updates/players.txt` and shipped models stay out; rules in `tools/finds_updates.py`), runs `tools/mob_sides.py` and HOLDS a creature whose race or side would change (show it to the user; a line in `data/mobs/sides_hand.json` settles it),
   a room update is written into its room of the seed (then a bake is due), a room the map lacks is only shown;
   marks the records taken/dropped in keep/ and deletes them on the Worker. It refuses a branch not on origin/main. Repeating it
   changes nothing.
4. Commit with a `Changelog:` trailer, then gate (`tools/quick_gate.sh --landing` once on the tip), push and hand over by
   [indemma-gate-and-hand-over](../../landing/indemma-gate-and-hand-over/SKILL.md).
5. Report what was taken, dropped (with the reasons) and what waits.
