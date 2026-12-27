---
id: "FEAT.815"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Each confirmed arrival is shown once and failures never create a target", "visual": "Party walks together without reshuffling on late updates"}
topic_plan: "self"
fast_check: "Replay interleaved Group.Update, Room.Chars and follower evidence in both orders"
deep_check: "Replay consecutive moves with a split, failed follower, duplicate names and later reunion"
---

# FEAT.815 — Keep travelling group members together across staggered room arrivals

## Goal and scope

User, 2026-12-27, WebCockpit comparison

> Do 2 and for groupmembers 5. members arrive with you. You can see it in "follows your" or so as well.

Show companions arriving with the player on consecutive steps. Preserve relative places across delayed packets.

Existing owners — GroupState.figures, RoomChars, RoomOccupants.party_places, FollowersState and shared C++ movement readers.

## Acceptance

- Correlate the previous party and each step with Group mapid, Room.Chars and move_in in either order. Preserve a place during short skew. No invented occupant, target or duplicate.
- Verify exact follow wording against recorded movement. Use confirmed accompanying evidence. Distinguish starting to follow, failure, split, teleport, late arrival, repeated names and a second move before the first settles. Preserve selection and combat placement.

## Validation

Extend group_figures_smoke, group_sync_smoke. Run the scenario and deeper check above before closure.

## Decisions and evidence

CharFollowers.cpp distinguishes “now follows you” from “has arrived from the north” and “didn’t follow you”. A relationship alone cannot confirm each step. No player route prediction. [Comparison source](https://github.com/Khazdul/webcockpit/blob/4032ca4e1eb74214618bce5b43ce81633968a09a/native/core/map3d/crowd.ts).

## Handoff / resume

Open for implementation. Source review only.
