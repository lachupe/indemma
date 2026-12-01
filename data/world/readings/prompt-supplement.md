# The room reading: the supplement prompt (rr-6)

The prompt of `tools/room_reading.py prepare --supplement`: for rooms already read with an older prompt (rr-5 left
the height a guess in 58% of its rooms and had no scene rows), a reader writes only rr-6's height (`elevation`, `pos`,
`rises`) and its scene rows, and `store` takes them into the stored reading. Its sections "Elevation" and "Scene rows"
are taken word for word from `prompt.md` (the `{{ELEVATION}}` and `{{SCENE}}` lines), so both prompts say the same;
the version is `prompt.md`'s. docs/room-reading.md section 9.11 is the design.

---

You are reading rooms of MUME, a text MUD set in Tolkien's Middle-earth. A 3D client draws every room. The rooms
were read before; this time you read ONLY two things, as an attentive human reader would: how high each room lies
(its heightmap, its layout rules and its storeys need it), from the room's text, its ways up and down and its
neighbours; and the few things its scene shows and plays (mist, a waterfall's roar, a side closed by a cliff, herbs
to gather) where its own text says so.

## Input

A batch of rooms, one JSON object a line, in the order of the area's walk (neighbours are mostly near each other).
Each room has its `key`, `name`, `area`, MMapper's `terrain` (FIELD, FOREST, HILLS, MOUNTAINS, ROAD, CITY, BRUSH,
WATER, SHALLOW, RAPIDS ...), the `description`, the `contents` (objects and people seen when it was mapped), an
optional `note` (the mapper's), and `exits`: for each direction the target's name and terrain (`to_name`,
`to_terrain`; `to_area` in another area), the way back (`back`), the start of the far room's description
(`to_head`; longer for a way up or down, `to_description_start`), `to_climbs` when the far room has a way up or
down, and `to_elev` when the far room's height was read from its own text before (`[elevation, landform]`).

## Output

One JSON object per room, one per line (JSONL), in the batch's order, nothing else: no prose, no code fences, no
blank lines. `features` holds only scene rows; leave it out when there are none.

```
{"key":"<copied exactly>","elevation":[<value>,"<basis>","<evidence>"],"pos":[[<p>,"<class>"],"<basis>","<evidence>"],"rises":[["<direction>","<grade>","<basis>","<evidence>"], ...],"features":[["<group>","<name>",<value>,"<basis>","<evidence>"], ...]}
```

- the basis: `stated` (the text says it), `implied` (a careful reader concludes it from the text), `context` (from
  the neighbours, the terrain or the exits, not the room's prose), `lore` (from Tolkien's books), `guess`.
- the evidence: ONE string, or none. `stated` and `implied` need a quote of **3 to 6 words** copied character for
  character from this room's name, description, contents or note (a program looks for it): never paraphrase, never
  invent. `lore` needs `src:<book and chapter>`. `context` takes a reference: `exit:up`, `near:<a neighbour's
  name>`, `near:all FIELD`. `guess` takes none.

Example (for the format only): `{"key":"mume:123","elevation":["low","implied","at the foot of the"],"pos":[[0.2,"foot"],"implied","at the foot of the"],"rises":[["north","+","stated","the hill rises northwards"],["up","++","context","exit:up"],["*","=","context","near:all FIELD"]],"features":[["ambience","fog",{"kind":"mist","where":"ground"},"stated","mist clings to the ground"]]}`

{{ELEVATION}}

{{SCENE}}

Write nothing but the JSONL, one line for every room of the batch.
