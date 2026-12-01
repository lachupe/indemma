"""FEAT.363: the picture reader of map-request intake (tools/finds.py accept --write).

A player's map request may carry a picture of their 3D view, taken as they typed mrequest. The picture is an input, not
a record (the user, 2026-11-27: "mapedit should contain information after analysing the screenshots. The screenshots
should be not needed anymore"): this reader looks at it together with the request's words and captured context and
writes the ticket's `## What the picture shows`, specific enough to work the ticket without the picture. The file stays
on the test machine at most 30 days (tools/finds.py pull) and nothing downstream reads it.

The call goes through the project's model path (tools/claude_batch.py: its key file, its request shape with the picture
as an image block, its prices), live rather than as a Message Batch: intake files a few requests at a time while Claude
reviews them, and the ticket must exist before the Worker deletes the request. One cheap model (MODEL), the user's
credit.
"""
from __future__ import annotations

import json
from pathlib import Path

import claude_batch

MODEL = "claude-haiku-5-5"
MAX_TOKENS = 8000
HEADING = "## What the picture shows"

SYSTEM = """You read a screenshot that a player of Indemma (a 3D client for the MUD MUME, Tolkien's Middle-earth before
The Hobbit) attached to a map request. The map is drawn from rooms: each room is a tile of ground with walls, doors,
props and terrain; rooms join through exits (north, east, south, west, up, down). A worker will change the map from your
text alone: the picture is deleted afterwards. Describe what is in the picture so that the request can be worked without it.

Write plain Markdown (no heading of your own), in this order:
1. View: where the camera stands and looks (use the compass heading given; north is up on the map), how high, which room
   the player stands in or looks at if the captured rooms make it clear.
2. What is drawn, by side of the viewed room (north/east/south/west, near/far, left/right of the view) and by height:
   ground and its colour, walls, doors and openings, stairs, water, cliffs, buildings, props, figures, labels drawn in the 3D view.
3. What looks wrong against the request's words: name the exact thing, where it is, and what it should be instead if the
   request says so. Name anything else that looks broken (gaps, floating or sunken pieces, grey slabs, arrows standing for
   exits, overlapping walls) as "also seen".
4. Which captured rooms (by name and map id) or pieces the request most likely points at, and how sure you are.

Say only what the picture shows; mark guesses as guesses. Never invent rooms or ids that are not in the context.
At most about 250 words."""


def user_text(request: dict) -> str:
    """The request's words and captured context, as the reader sees them beside the picture."""
    picture = request.get("picture") if isinstance(request.get("picture"), dict) else {}
    rooms = [{key: room.get(key) for key in ("name", "map_id", "key", "mmapper_cell", "display")}
             for room in request.get("rooms", []) if isinstance(room, dict)]
    facts = {"request": request.get("description", ""), "rooms": rooms, "context": request.get("context", {}),
             "camera": picture.get("camera", {}), "picture_size": [picture.get("width"), picture.get("height")]}
    return ("The player's request and the context the client captured with it (camera heading: 0 north, 90 east; "
            "positions in the display frame, x east, z south, y up):\n\n```json\n"
            + json.dumps(facts, ensure_ascii=False, indent=2) + "\n```\n\nDescribe the picture as instructed.")


def read(request: dict, picture: Path, call=None) -> dict:
    """{text, model, usage, dollars}: what the picture shows. `call` is claude_batch.call (stubbed in tests)."""
    call = call or claude_batch.call
    job = {"model": MODEL, "max_tokens": MAX_TOKENS}
    params = claude_batch.params_of(job, SYSTEM, {"images": [str(picture)]}, user_text(request))
    message = call("POST", "/v1/messages", params)
    text = "".join(block.get("text", "") for block in message.get("content", []) if block.get("type") == "text").strip()
    if message.get("stop_reason") in ("max_tokens", "refusal") or not text:
        raise ValueError(f"the picture reader gave no description ({message.get('stop_reason') or 'empty'})")
    usage = message.get("usage", {})
    dollars = claude_batch.cost(message.get("model", MODEL), usage.get("input_tokens") or 0, usage.get("output_tokens") or 0,
                                usage.get("cache_creation_input_tokens") or 0, usage.get("cache_read_input_tokens") or 0,
                                batch=False)
    return {"text": text, "model": message.get("model", MODEL), "usage": usage, "dollars": dollars}


def section(reading: dict, date: str) -> str:
    """The ticket's section from one reading; a heading of the model's own becomes bold text, so the ticket's sections stay
    the ticket's."""
    lines = [f"**{line.lstrip('#').strip()}**" if line.lstrip().startswith("#") else line
             for line in reading["text"].strip().splitlines()]
    text = "\n".join(lines)
    return (f"{HEADING}\n\n{text}\n\n"
            f"_Read at intake on {date} from the player's picture of the view ({reading['model']}); the picture is not "
            "kept with the ticket and nothing needs it._\n\n")
