# Social icons

When someone in the room uses a social ("Bob bows before you."), `SocialBillboard`
(`src/runtime/bodies/social_billboard.gd`) raises a stamp over their head for about a second, and flies it to
whoever the social was aimed at. The pictures live here. `_default/` holds 130 discs made from
OpenMoji glyphs (below); the 18 socials with no fitting glyph (`_uncovered` in
`data/socials/glyphs.json`) get a disc in the category's colour with the first two letters of the
social's name, drawn at runtime.

## The OpenMoji discs

    tools/fetch_openmoji.sh          # once: the release zip into /home/db/mume/assets/packs/openmoji/
    python3 tools/build_social_icons.py

`data/socials/glyphs.json` names the OpenMoji glyph for each social (by hexcode). The builder draws
the runtime disc's shape (same size, rim and light) filled with parchment, its rim in the category's
colour darkened, and the glyph's black line art tinted in the category's colour, into
`_default/<social>.png` at 128 px. Rerun it after changing the table, then Godot's `--import` once
for the `.import` files (mipmaps on, no 3D compression). A race's own picture in `<race>/` still
wins over these.

Attribution (CC BY-SA 4.0, required): **All emojis designed by OpenMoji - the open-source emoji and
icon project. License: CC BY-SA 4.0** (https://openmoji.org). The discs are adapted from them and
share the licence. Recorded in `data/asset-provenance.json`; the project has no credits screen yet,
so this README and the provenance file carry the line.

## Layout

    assets/ui/socials/
      manifest.json          every picture to make, with its prompt (generated, see below)
      _default/<social>.png  a neutral hooded figure: the fallback for every race
      man/<social>.png       one folder per race in data/races.json:
      elf/  half-elf/  hobbit/  dwarf/  orc/  troll/  numenorean/

`<social>` is the name in `data/socials/socials.json`, lowercase: `bow.png`, `thumbs.png`,
`hkiss.png`. 148 socials, 9 folders, 1,332 pictures in all; 130 of the `_default` ones are the
OpenMoji discs.

## Which picture is shown

For a figure of race R doing social S:

1. `R/S.png` if it exists;
2. else `_default/S.png`;
3. else the lettered disc, coloured by S's category (`categories` in `socials.json`).

The race comes from the figure's name: an orc, an uruk or a goblin uses `orc/`, "*an Elf*" `elf/`,
a townsman `man/`; a player's name is read for race words only, so "Pike" is not a fish. The player's
own race is Char.StatusVars' `race`. A wolf, a spider or anyone else uses `_default/`. So make the
`_default` set first: it covers everyone, and a race's own folder can be filled one picture at a time.

A PNG dropped in is picked up without the Godot editor importing it first (read from the disk; the
editor's import only makes it load faster and ship in an export).

## Making the pictures

    python3 tools/socials_art_manifest.py

writes `manifest.json`: for each race and social, `path` (where the file goes) and `prompt`, built
from one style so the set matches:

    flat icon, muted earthy palette, parchment background, simple silhouette of <race look>,
    <what the social shows>, centred in a round frame, bold readable shapes at small size,
    Tolkien low-poly game style, no text, no letters, no watermark, 256x256

plus a `negative_prompt` for generators that take one. The race looks are in the script (`LOOKS`);
what each social shows is `visual` in `socials.json`. Run the prompts through any generator (Meshy,
DALL-E, Stable Diffusion, ...) or use them as a brief to draw by hand. Save 256x256 PNGs, with a
transparent background if the generator allows it (the parchment disc is fine too), at the path the
entry names. Rerun the script after editing `socials.json`, `races.json` or the style.

Keep to the project's palette: muted and earthy, nothing cartoonish or modern. Record where a set
came from in `data/asset-provenance.json` before committing it, as for any asset.
