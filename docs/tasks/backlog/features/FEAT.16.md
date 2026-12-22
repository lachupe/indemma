---
id: "FEAT.16"
kind: "feature"
status: "done"
priority: "P2"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.16"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1251-1286"
closed: "2026-10-17"
---

# FEAT.16 The chasm of Unqalome as a shaft

## Current triage

Unqalome third design landed and pictures prompted corrections; Discovery, Compatibility fog and cuts remain unverified.

Evidence: ["TODO.md:1251 (live snapshot 2026-10-12)"]

## The user, 2026-10-17

- "Feat 16 is done, unqalome looks great." Closed by the user.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1251–1286

- **FEAT.16 The chasm of Unqalome as a shaft** (F M · U H · I M · C L) *the user, 2026-10-07*: "Chasm trails and even
  the rooms before, starting at 60190 go in a counter clockwise downward spiral ... change the layout". The first
  design (a funnel on one storey, 18.4 deep) the user rejected ("looks like a diamonds mine, it should look like a
  chasm"; no stretched rooms); the second (a shaft on three levels, 55.2 deep) he found "much nicer", the rooms round
  the chasm "very good". **The third design is on main since 2026-10-08** (4ef31687, landed with 30768610; the user:
  Third design on main since 2026-10-08 (4ef31687, 30768610); branch mountains drawn and looked at 2026-10-08; history in docs/history/todo-done-2026-10.md
  `"below": "shown"` (0572fb12: the storeys under the body's are drawn too; the user asked for it "as a flag for this
  edges be (3ccd6f69). **Left:** the user's look, from `mgoto 60190` down (the walk list is in DESIGN.md): nobody has
  seen the third design drawn. The known faults, each in DESIGN.md with file and line: pale ground and flags round
  the two floor rooms and 60816, still drawn roofed (three skies to read: 60816, 60220, 60221); cliff end ribs and
  straight edges over the void; ten cuts between the levels and one compass cut at 60819 north; the lower levels'
  lighting, picking and fog never looked at; with Discovery on the void is rock. 60834's "descends southward" is a
  mistake in the text (the user). Not started: the cavern's look (ice, the "eerie glow"), the approach to the chasm.
  **Drawn and looked at, 2026-10-08 (branch `mountains`; before and after pictures in
  /home/aza/mume/captures-2026-10-08/mountains/, INDEX.md there; tests/chasm_smoke.gd on the real map,
  tests/storeys_below_smoke.gd on a made-up shaft).** What the first pictures showed and what was done: (1) the void
  a flat area LIGHTER than the rock round it, with no depth: the backdrop under rock is "a shade under the lit walls"
  on purpose; in a space that shows what lies below it is near black now, with a fog by height under the body's
  floor (MapLighting.over_void), so each level down is darker. (2) Slabs of rock a hundred units tall over the trail
  and the floor (the design's "tall thin slab", the "cliff end ribs"): build_cliff() laid its shelf "over the land" by
  the WORLD's heights at the frame's cell numbers for every sunk room's face against nobody; no land is read in a
  frame now (MapRoomView.land_read()), and a face has no end rib in such a space. (3) Bands 6 to 13 high between the
  levels where the backdrop showed: a room with a fall across a side hangs a curtain of rock under its face, down to
  the head of the room under it or to the shaft's floor (ShaftLiner, Storeys.shaft_span()). (4) A ceiling over the
  floor seen from below: a room the falls stand over has none (Storeys.open_above()), no room overhead shows one from
  under its floor, and through the character's eyes the storeys overhead are drawn too. (5) The blue sky, the grey
  plain, the pale ground and the flags round 60816, 60220 and 60221: three hand `sky: underground` lines in the
  Pandora layer (found.json wants a refresh for them: three `sky` entries). **Still wrong, seen in the after
  pictures:** from the Top (60190) nothing lies under the slot south of it, so the view down there is rock, a face
  and the dark (by the design: "under the other three: nothing"); the floor is seen from the rim only as a strip
  (measured: 16 to 24 % of the two floor rooms' floor at the steepest angle, the void being one cell wide and the
  faces leaning into it); a room under a turn of the trail kept a hewn vault of dressed blocks (60838; ANSWERED the same day, the
  user: "Sounds good, if descriptions back it up": the trail's 26 rooms say `masonry: "natural"` in the Pandora
  layer, each with its quote, none names masonry or a building; rough rock overhead now); a side of the void with no room over it has no curtain; FIX.100 (fixed by FIX.103).
  Not looked at: Discovery mode (the void is rock until the rooms below are known), the Compatibility renderer (the
  fog by height), the ten cuts.

## Handoff

### 2026-10-15 build-mapedits

The user's answers of 2026-10-15 on the chasm (LEGACY-the-chasm-of-unqalome-as-it-is-drawn-now) are built on branch
`worktree-agent-a0cd8211bbff406ad`: (2) steeper faces over a fall (Storeys.fall_across(), MapRoomView FALL_REACH,
FALL_FORWARD, FALL_TREAD), (3) the dark below the face south of the Top (60190) kept, nothing built. Details, pictures
and the verdict in that record's handoff; it is needs-verification. This record's other open scope (Discovery mode,
the Compatibility fog, the ten cuts, the cavern's look) is untouched.
