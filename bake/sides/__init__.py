"""The sides of rooms, decided in Python: the one library the room facts and the edge step call (what closes a side, the door models,
where a way crosses a side). Per-side facts move to the edge step's output when the edge port lands: one writer per fact.

door_models   the model a room's building is drawn as (DoorLook.building_model, Settlements.hut_model)
boundary      what closes a side and its drawn style (MapPresentation.local_boundary, boundary, side_style), the quay sides
geometry      where a way crosses a side, in the layout's float32 (RectIndex.way_crossing, MapLayout.edge_cells, RoomSpots.way_along)
side_records  a room's ways through its sides, found and hidden (RoomFacts.side_records)
"""
