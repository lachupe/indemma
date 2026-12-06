# 0259 — A ruin with a chosen model stands it
Status: accepted
Date: 2026-12-05   Decided by: the user via the coordinator
Tags: houses, models, roofs   Tickets: FIX.934, FIX.652, FEAT.271

## The user's words
> ruin models - i guess let ruins stand chosen models

(answering FIX.934's question: FEAT.271's ruin models, Ruined_Stone_Cottage, House_Ruined, Ruined_Cabin, chosen by hand for rooms
named ruined, never stood, because FIX.652 gives a ruin no lid and a building model stood only where a lid stands.)

## Context
FIX.934 slice 1c made MapBuildings.stands() the one answer to whether a building model stands (fact house.model_stands): only where
the game stands a lid. FIX.652 gives a ruin (a room named ruin, ruins, ruined or roofless: MapBuildings.ruined()) no lid, so every
model a hand chose for a ruin stood nowhere, and its floor and ways were laid for nothing.

## Decision
A ruin one of whose rooms has a chosen model (a hand's house_model, a building in place or a hut: MapBuildings.chosen(), the one
reading of those lines) is a building whose model stands, over all its rooms, roofless ones included; the model stands in place of a
lid. A ruin with no chosen model keeps FIX.652's rule: no lid, open on top. Rooms that are no ruin are unchanged.

## Why
Not recorded beyond the user's words; the models were chosen by hand for those ruins (FEAT.271).

## Consequences
Refines FIX.652's no-lid rule for ruins. On the 046365b4b map 13 rooms stand their model: 1020, 2227, 9188, 104072, 113746,
101638/101639, 105510/105511, 117589-117592. Chosen models over rooms that are no ruin (open ground such as 3029, cellars such as
119764) still stand nowhere: not decided here.

## Sources
FIX.934 (slice 4), docs/contracts/facts.json house.model_stands, src/shared/map/map_buildings.gd stands(), housed(), chosen().
