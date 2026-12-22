---
id: "FIX.116"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.116"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1474-1492"
closed: "2026-10-16"
---

# FIX.116 A town's streets that are not paved: what is left after Bree

## Current triage

Bree/Tharbad/Ingrove streets are fixed or retained. **(a) settled 2026-10-15:** the user placed the settlement
in Dol Guldur's south-east, with shops and guild masters. It is on adra.xml after all, filed under the area
"Southern Mirkwood", not Dol Guldur: the palisaded camp at x 509..515, y -174..-165 (gate 115477 "Trail at an
Iron-bound Gate", the Elaborate Study 115533 GUILD, Butchery 115509, Scorching Forge 115530, Smoky Overhang 115531
SHOP), reached from 115247 "Road before a Large Camp". The 2026-10-08 search missed it because it looked for
terrain CITY. Its trails are terrain FIELD (36 rooms) and its buildings INDOORS; it has no CITY room at all, and
MaterialRule.street_floor() paves only CITY rooms, so nothing there is drawn as a paved street: no change is
needed for the user's question. Its words are of mud ("muddy path", "deep, thick boot prints", stumps where the
trees were cut) and one gravel path (Guarded Courtyard 115501). If the camp's field ground should look trampled
rather than grassed, that is a new map-edit request, not this fix.

Left open: (b)-(e) below, unblocked polish of the street look (the reader's earth/sand/gravel words, the seam
where an earth street meets a paved one, cobbles outside a stated town, broken paving).

Evidence: ["TODO.md:1474 (live snapshot 2026-10-12)"]

**(b)-(e) implemented 2026-10-16** (branch `claude/fix60-close`): the reader takes a town street's earth and sand
(gravel and pebbles as sand) and broken paving from its own words (38 earth, 32 sand, 8 broken on adra.xml);
`MaterialRule.street_floor()` takes a street's own words in any town; earth and sand streets blend as their own
grounds (`GroundEdges.BARE_EARTH`/`BARE_SAND`, `STREET_KINDS`) and meet paving along the wandering line; walls, fences
and hedges still keep a street's edge; `terrain_body` draws broken paving. Gate: room_materials_smoke,
ground_edges_smoke, terrain_smoke, roads_smoke, ground_build_smoke, shader_warmup_smoke, architecture, overlay_source;
10 Python modules. ground_edges_smoke now counts every street kind for walled sides, and keeps the room under a deck's
one-sided edge out of the seams (the FIX.159 rope bridge's 113179|113156, failing on main before this).
Unverified: the look in the game (Bree's earth streets, Tharbad's Snake Alley); Forward+/Compatibility of the shader.

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1474–1492

- **FIX.116 A town's streets that are not paved: what is left after Bree** (F M · U M · I M · C M) *the user,
  2026-10-08: "i think the city doesn't really have that many paved roads, does it? Please, check it out together with
  descriptions and make an exception in this case, if necessary - change the roads. Also, may be change tharbad and emyn
  new city and also the vale city where beorn lives."* **Done on branch `looks`:** an area's (or a room's) `streets`
  (earth, sand, cobbles, paved) stated for Bree in data/overlays/regions.json (64 street rooms by their words); done 2026-10-08 (branch looks); history in docs/history/todo-done-2026-10.md
  Tharbad (15 of 94 street rooms say paved, 6 mud, 72 nothing; a stone town in ruin) and the Beornings' Ingrove (its
  two streets are stone by their words) keep their paving. Left: (a) "emyn new city": the user, 2026-10-08: "there is some new
  settlement in dol guldur or emyn, south east, the only 'city' where black numenoreans get citizenship except
  tharbad". Not on adra.xml: the areas Dol Guldur (246 rooms), Emyn-nu-Fuin (464) and Southern Mirkwood (44) hold no
  room of terrain CITY and no shop, inn or office by name, and no room east of x 520 names a citizen; the map's
  export is older than the settlement, or it is mapped elsewhere under no area. Wulfston (Dunland, 309..316,-249..-243:
  22 street rooms, a Dunlending fort of tents and earthworks) is the one other Mannish town of the south-east; its
  words are "muddy trail", "trampled earth", "Covered in small stones", "Remnants of Paving": a candidate for
  `streets: earth` once the user names the place; (b) the readings' tool has no earth, sand or gravel for a street (tools/readings_materials.py): 24 of
  Bree's rooms say so in words the reader does not take, so the area's statement and 9 hand rooms carry them; (c) an
  earth street meets a paved one on the room's line, and a paved neighbour's ground still blends in at corners (the
  ground's type is still paving: GroundEdges.TYPES); (d) stated cobbles are drawn as cobbles only in a town with the
  statement; map-wide is one gate in `street_floor()`; (e) Tharbad's Snake Alley ("broken and covered with mud") and
  the like have no look of broken paving.

The user, 2026-10-16: "Fix 116 done". Done.
