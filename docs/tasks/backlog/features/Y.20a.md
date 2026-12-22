---
id: "Y.20a"
kind: "feature"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "Y.20a"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5708-5728"
closed: "2026-10-29"
---

# Y.20a Zone music

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5708–5728

  - **Y.20a Zone music** (F H; U M; I M; C S; *user*): the user asked 2026-10-08, separate from Y.20's ambience and so
    not held back by it. The music already exists: MUME/audio (github.com/MUME/audio, tag v26.04.0, fetched by
    MMapper's external/audio/CMakeLists.txt into its build dir) has 43 area tracks (`areas/<slug>.mp3`, 132 MB) and
    `sounds/level-up.mp3`. Licence: CC BY-SA 4.0, Lewis Buckingham (AI stems, remixed by hand), so credit and
    share-alike; level-up.mp3 is CC BY-NC 4.0 (Freesound). MMapper plays them itself (src/media/AudioManager.cpp:72,
    MusicManager.cpp): the room's area name lowercased, a leading "the " dropped, spaces to "-", folded to ASCII
    ("The Old Forest" -> old-forest); no match leaves the music as is, an empty area fades it out. Two players
    crossfade over 2 s, each loops, and a track's position is kept and resumed on return. The README lets a player
    replace a track by dropping a file of the same name in `areas/`.
    Indemma has no audio code yet, but the area name already arrives (Room.Info `area`, src/runtime/session/zone_scout.gd:13
    and 191; the map's `area` field). The work: an autoload MusicPlayer with two AudioStreamPlayers on a Music bus,
    the same slug rule and crossfade, a resumed position per track, a music volume (and mute) in the menu's settings,
    the credit in the about/licence text, and silence in the editor. The demo stage feeds areas too, so it can be
    tested headless (the slug rule and the switch, no sound). Godot 4 loads mp3 at run time
    (AudioStreamMP3.load_from_file), so it need not be imported.
  - Open questions: (1) where the files come from: (a) read MMapper's audio folder at run time (nothing copied, the
    user's replaced tracks win, but the web build has none), (b) commit the 43 tracks into indemma/assets/audio
    (132 MB in the repo, works everywhere, the usual asset rule), (c) MMapper sends the track's name or path in the
    protocol, so the slug rule lives in one place. Recommended: (c) for the name with (a) for the files on desktop,
    (b) only for the web build. (2) Also play level-up.mp3 on a gained level (non-commercial licence)? (3) Should
    music stop or soften in fights, or when the character dies?

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
