---
id: "FEAT.11"
kind: "feature"
status: "done"
priority: "P2"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.11"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1118-1128"
closed: "2026-10-29"
---

# FEAT.11 Exit warnings as signs standing in the room

## Accepted 2026-10-29

The user: "merge labels, signs and fixes". All of it was already on main (round-2 signs ef466bd35, the floor labels 9b32c84cd, the batch with FIX.312/313/315); accepted without a further look, closed.

## Current triage

Death-warning post built; other warning signs and discovery semantics remain.

Evidence: ["TODO.md:1118 (live snapshot 2026-10-12)"]

## Decisions, 2026-10-17 (the user, feature discussion): build it

1. When a sign shows follows FEAT.9's Discovery options: the death post at a deadly exit of a room you have entered
   while "Show deathtraps anyway" is on (default), else once the deathtrap is known; the other signs once that exit was
   learned (used), or at once while "Exit signs before learning" is on (default off). Outside Discovery mode all show.
2. Distance: the **death post far** (as far as its room is drawn, a warning seen in time); the **other signs near**
   (your room and its neighbours, today's rule for the post).
3. Look: "Medieval signs? Like road signs, but also maybe of different silhouette?" Medieval wooden road signs: a
   weathered post with a painted or carved board, muted colours; each kind has its **own board silhouette** and symbol,
   so they read apart from afar: one-way = an arrow-shaped board pointing the way out; climb = a tall narrow board with
   a carved ladder/rope; no-ride = a round board with a horse crossed out. The death post keeps its skull and red rag
   (the only one with them). Muted Tolkien look, no glowing or modern traffic-sign colours.
4. Which exits are one-way, climb or no-ride comes from MMapper's exit flags, not from text read in the client.
   Changed 2026-12-27 for no-ride: no such sign at a way into a house (FEAT.809, ADR 0570).

## Handoff, 2026-10-17 (branch feat11-exit-signs-2026-10-17)

Built as decided; not seen on screen by anyone (no capture asked for).

- Road signs (`RoomExits.exit_signs()`, `sign_kinds()`, `stand_signs()`, `road_sign()`): one-way = an arrow-shaped
  board through the post pointing out of the exit, tipped back so its shape reads from above; climb (across a side) =
  a tall narrow board with a pointed top and a ladder carved down it; no-ride = a round board, a horse painted on it,
  struck through in faded red. Weathered post, muted wood/paint, shaded, no words or light; no skull or rag. They
  stand at the side's edge to the left of one who leaves (the death post is to the right), several signs side by side;
  beside the mouth of a way up or down to its west. They replace the floor arrow (one-way) and floor ladder (climb);
  the no-return bar and the fall/hurt edge marks stay. Near only (under the marker's "Marks").
- Exit kinds from MMapper: CLIMB flag, the map's one-way rule (`MapPresentation.one_way()`, not random/special, not
  out of a maze room), the rooms' `ridable` field (`MapPresentation.rides_into_noride()`, also used by the room
  panel's "noride"). None into a deathtrap.
- Death post now under the marker itself: shows as far as its room is drawn.
- Discovery: `ProfileKnowledge.record_exit_used()` keeps exits walked live (`"used"` in the exit record;
  `record_secret()` now merges); `DiscoveryPolicy.used_exits`, `use()`, `signs_shown()`, `deathtrap_warned()`,
  `deathtraps_anyway` (on), `signs_early` (off); `DiscoveryController.note_exit_used()` on a confirmed step, which
  rebuilds the room left where a sign may come of it. FEAT.9's options set the two policy fields
  (`apply_options()`), and changing either rebuilds the rooms.
- Tests: `death_post_smoke` (sign shapes, placement, near/far, Discovery cases), `exit_marks_smoke` (one-way sign in
  place of the floor arrow), `discovery_smoke` (deathtraps anyway on/off), `discovery_options_smoke` (the options
  reach the policy, `apply_sign_options()`).

Remaining: visual acceptance in the client (sign scale/readability from the usual camera and from above, the tipped
arrow board's look); the room panel still names a deathtrap only once known, whatever "Show deathtraps anyway" says.

## Redesign, 2026-10-29 (branch feat/medieval-signs)

The user: "the 'road signs' look way too modern. We need to redesign them into normal middle ages signs, with may be
some hand drawn stuff on them". One owner of the look now, `SignKit` (`src/runtime/bodies/sign_kit.gd`): hewn posts with a carved
finial and a small gabled cap, boards cut to their own outlines (pointed, notched, gabled, clipped; edges that wander),
iron nails, symbols painted in hand strokes (tar black, ochre, madder) and words in the Uncial Antiqua font (SIL OFL
1.1, `assets/fonts/uncial-antiqua`, provenance recorded) as a shaded TextMesh, never a Label3D.

- Road signs (`SignKit.road_sign()`, stood by `RoomExits.stand_signs()`; `RoomExits.road_sign()` is gone): one-way = a fingerboard on the post's side pointing out through the
  exit, an ochre arrow and "NO WAY BACK"; climb = a tall two-plank board with a pointed top under a cap, a ladder drawn
  down it and "CLIMB"; no-ride = a board with clipped corners hung by rings from a bracket, a horse crossed out in
  madder strokes and "DISMOUNT" (no round traffic disc). Posts stand `SIGN_INSET` 1.0 in from the side (was 0.6) so the
  fingerboard ends inside the room.
- The prop kind `signpost` is `SignKit.fingerpost()` (two or three fingerboards with worn hand strokes, no invented
  place names; `RoomObjectView.variety` per slot) instead of the Meshy kit's rustic signposts.
- Shop signs (round 2; the user of the old post with a pot model: "i always thought it was a bug"): one kind,
  `sign_trade`, `SignKit.trade_sign()`: a board hung by rings from an iron bracket on a post, the trade's emblem
  (`SignKit.EMBLEMS`) painted in brush strokes on both faces. Rules: inn (RENT) tankard, smith (name) anvil, baker and
  FOOD_SHOP loaf, herbalist bottle, weapons sword, armour shield, tailor needle, post office (name) scroll, grocer and
  SHOP sack, butcher meat, fish, jeweller gem, leather boot, locksmith key, fletcher bow, potter jug, pipeweed pipe,
  woodworker saw, PET_SHOP horseshoe, guild marks (warrior, mage, cleric, ranger, scout, guild). The kit emblem path
  (`ObjectVariety.build_trade_emblem()`, the `sign_arms`.. `sign_inn` kinds) is gone. Not mapped: bank (`coin` is
  painted, but the map has no bank flag or bank-named shop); orc guilds get their class mark. Always on a post: the
  sign slot stands inside the room by its way in, not on a drawn shop front.
- Tests: `sign_kit_smoke` (new, fast), `death_post_smoke`, `exit_marks_smoke` updated. Pictures:
  `storage/captures/signs/` (before/after, `tools/sign_gallery_capture.gd` and `tools/world_capture.gd`).
- Not done: the distant map's way-in icon (`PortalIcon.build_path()`) still uses the survival kit's signpost; signposts
  carry no destination names or destination-kind marks (the map does not hold what a sign reads). Lettering reads
  close up and in the eyes view; at the play camera's distance the board shapes and symbols carry the meaning.

## Warnings, 2026-10-29 round 2 (branch feat/signs-round2)

The user: the road signs are warnings and "must be special and instantly recognisable", unlike the trade boards and
signposts (help and immersion). One silhouette, `SignKit.warning_sign()`: a short sturdy post and a diamond board edged
in a band (madder for harm, ochre for advice), one big painted symbol, no words.

- At the exit: climb (CLIMB across a side) a ladder; fall (FALL) a figure going over a ledge; damage (DAMAGE) a jagged
  mark; no flee (NO_FLEE) a running figure crossed out.
- At the way into the room, from a room without it: no riding (NOT_RIDABLE) a horse crossed out; sundeath (SUNDEATH)
  a sun over a troll's head, only while the character's race (CharVitals.status "race") is a troll
  (`DiscoveryController.follow_race()`, `DiscoveryPolicy.troll`); no portal (NOT_PORTABLE) a swirl crossed out, behind
  the option "Signs at rooms no portal reaches" (`DiscoveryOptions.PORTAL_SIGNS`, off, Settings > Discovery, not
  greyed by the mode).
- Death trap: `RoomExits.death_post()` is the warning diamond with a painted skull on a taller, thicker, nearly black
  post with a skull on its top (the user: "keep the skull"); it replaces the Meshy skull pole. Deathtraps stay undrawn.
- Dropped: one-way (no sign; its marks are another package's), guarded, water current, maze/random.
- The lettering font (Uncial Antiqua) is removed with its provenance entry: no sign carries words now.
- Pictures `storage/captures/signs/43-*` .. `63-*`; tests `sign_kit_smoke`, `death_post_smoke`, `exit_marks_smoke`,
  `discovery_options_smoke`.
- **Floor labels beside the warning signs (2026-10-29, the user): drop them.** "ok, lets try to drop floor labels": where an
  exit has the diamond warning sign (fall, damage, ...), the old floor label for it goes; the sign alone marks it (as
  FEAT.159 Q2's one consistent mark). To build and show the user.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1118–1128

- **FEAT.11 Exit warnings as signs standing in the room** (F H · U M · I M · C M) *the user, 2026-10-07*. In a trial
  layout of the Unqalome chasm the DEATHTRAP rooms drew as huge red planes; the user: "Make it a little bar next to
  the exit? Or may be make it a 'post sign' at the exit border in each room? Something more lore valid". Landed
  2026-10-07 (ee869237; `death_post_smoke` in the fast tier, green in the full run on 22f68653), seen by nobody: no tile for a
  deathtrap inside a space (MapHorizon.space_rooms()), and `RoomExits.death_post()`, a crooked stake with a skull and
  a red rag beside the deadly exit, in place of the bar; the "⚠ DEATH" words stay. Then: "If the death sign works out
  well, we might replace oneway, climb, norides with such 'road signs'", and: "signs should appear only after you
  learn the room. For DTs we might add a [setting]. Show them anyway when set" (FEAT.9). **Open questions:** does the
  death post appear once the room with the exit was entered, or only once the deathtrap is known (as built: the old
  bar's rule); should a post be seen from afar (as built: only in the body's room and the rooms round it); the
  shapes of the other signs, which must differ clearly from above.
