# Step 4: picture the rooms with Codex

Read when step 4 starts. Start with silhouette, scale and use. Where we do not know what a room should hold, ask for a picture and read it.

- One prompt per key room from steps 1 and 3: the room's own words verbatim, its size, its light, the floor, walls
  and ceiling, and "an empty game room interior, eye level from the doorway, no people". Keep prompts in the folder.
- Generate with the local Codex CLI: `codex exec --skip-git-repo-check -s workspace-write "Generate one image from the
  exact prompt in ./ROOM.txt and save it as ./ROOM.png"`, run in an empty scratch folder. File each picture through
  `tools/images/img.py import FILE ID --provider codex --prompt-file ROOM.txt`.
- Read each picture: list what it adds that the words support (a prop, a material, a light), what it invents
  against the words (drop it), and what our catalogue already has for it (`docs/current/assets-and-models.md`,
  catalogues; reuse first). Write `pictures.md`: per room, keep, drop, have, need.

## Whole-place card (enrich the place + click-to-show in the game)

Every place pass produces **one representative image and one description for the whole place** (the user, 2026-12-26):

- **Image (Freyja's style)**: one establishing painting showing the whole place in its landscape (exterior approach or
  defining silhouette, not a single cramped room), in the muted, painterly, atmospheric Tolkien Eriador style of Freyja's
  zone paintings (`assets/zones/areas/`). No text, frames, borders, UI, or close-up figures; stick strictly to what the
  room words support.
- **Use it to enrich the place**: read the whole-place painting before applying — harvest objects, architectural details,
  materials, and small dressing cues that the room words support, drop anything invented against the words, and apply
  them in step 5.
- **Store it for showing**: save the `.webp` in `assets/places/<slug>.webp` and keep the source + prompt in
  `mume3d-knowledge/readings/<place>-<date>/pictures/`.
- **Description (MUME zone-card voice)**: two to three short paragraphs in the style of `data/zones/zones.json` — the
  place's look and setting, its character or old tales, and its atmosphere/rumours. Vague and neutral for any traveller;
  no mob rooms, levels, loot, or hidden ways.
- **Linkage**: store the entry linked to the **portal room number** (the outer/approach room ID, plus the place's inside
  room IDs or space) and the **place name** (plus `slug`, `image`, `text`, and `prompt`) in `data/places/places.json`
  so the client can show it both when the player is inside (button next to the Zone button) and when clicking the
  entrance.

## Traps

- Codex fills old stone with Gondor's White Tree, ivy and blood. Name the place's own ornament in every prompt and
  forbid the rest; read each picture for drops before taking anything from it.
- Codex refuses some prompts with "Invalid prompt: your prompt was flagged as potentially violating our usage policy"
  and, with its output hidden, that looks like a hang until the timeout. Keep its output in a log and grep `^ERROR` after
  each call; on a refusal rewrite the prompt plainly (a tower window "looking far below" was refused; "distant hills
  through the arch" was not) instead of retrying the same words.
