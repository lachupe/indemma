---
id: "FIX.1974"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Temple pictures correspond to known rooms and no unknown route is disclosed"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "wave5_ux_smoke room art selection, fallback and lightbox"
deep_check: "Compare all temple art with the room text and test discovery for hidden entrances"
track: "House kit track"
---

# FIX.1974 — Match East Temple room artwork to verified rooms and preserve discovery
## Goal and scope

The user, 26 December 2026, House Kit: “Also align with everyone to do looksmaxing image creation for more clues and ideas how ti improve the area. And the store the images and show them in or near the zone info button.”

The FEAT.633 independent review found a pre-existing mismatch in the East Temple entries in `data/places/room_art.json`. Check the pictures, captions and both room indexes against the map and original study before reusing them. Keep the new Place card work separate.

ADRs 0374, 0381, 0504. PlaceArt.for_room selects room art. Keep the existing model.preload_list owner in model_preload.gd.

## Acceptance

- Room 5616 is a passage and 5617 is a study. Neither displays a different location. Check the link to 5704 and all other temple assignments against the words and connectivity.
- Only a supported picture appears for each known room. Where none fits, the normal region fallback still works. A picture or caption never discloses an unknown way.

## Validation

Check both room keys, preview and lightbox through wave5_ux_smoke and compare the selected images with their source descriptions. Exercise discovery on a known and an unknown way.

## Decisions and evidence

See `storage/topics/feat-633/review-place-card-1226.md`, finding 1, and `data/map/rooms/005.txt`.

## Handoff / resume

26 December 2026. Confirmed mismatches on main 7f21d64c93. Reconcile catalogue entries against the original study. No correction or gameplay verification yet.
