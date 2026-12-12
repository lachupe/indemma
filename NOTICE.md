# Notice: what the licence covers

Indemma. Copyright © 2026 Dmitrijs Barbarins (Azazello) and the Indemma contributors.

## Under the GPL-3.0 (LICENSE)

Indemma's own work in this repository: the GDScript, scenes, shaders, the C++ in `native/`, the tools and tests, the
Cloudflare Worker in `services/`, the documentation, and the data the project made itself (layout overlays, bakes,
readings' verdicts, catalogues), except for the quoted text and the third-party parts named below.

Indemma is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License
as published by the Free Software Foundation, version 3. It is distributed in the hope that it will be useful, but
WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See
the GNU General Public License for more details.

Each release comes with this source: this repository at the release's tag, and
[lachupe/indemma-libs](https://github.com/lachupe/indemma-libs) (GPL-2.0-or-later, from MMapper) at the commit the
release names.

## Not under the GPL: kept under their own terms

- **MUME's text.** Room descriptions, room and mob names, help-file summaries and the game lines this repository
  quotes (in the readings, the mob and item data and `data/ui/skill_help.json`) are MUME's. They are here to draw
  MUME's own world for its players.
- **Community data.** Item stats from Faine's lists and the MUME wiki (`data/items/`), and player-made reference
  notes (`docs/references/`), belong to their authors.
- **Third-party art, animation and music.** Every pack, with its author, source and licence, is listed in
  `data/asset-provenance.json`.
  - Open: CC0 (Kenney, Quaternius, ambientCG, mesh2motion, Meshy community models), CC BY-SA 4.0 (OpenMoji;
    Lewis Buckingham's music), SIL OFL-1.1 (Cinzel Decorative, Cormorant Garamond, Spectral, Fira Sans, JetBrains Mono),
    and the DejaVu Fonts licence (DejaVu Sans Mono).
  - Shipped only inside the game's packs, never as loose files: EmacEArt, Kevin Iglesias animations,
    the Quaternius bestiary.
  - Freyja's area paintings are used as Freyja designated them for MUME's mapper.
- **Generated models and pictures.** Meshy, Tripo and Hi3D output was made on the author's paid accounts, under those
  services' terms.
- **Map data.** MUME's map as MMapper exports it; ME-DEM and ME-GIS (Middle-earth heights and land) under their
  authors' terms.
- **Engine and libraries.** Godot Engine (MIT); Qt Core (linked into the core library) under its GPL-3.0 option.
