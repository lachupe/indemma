"""The step table of an up/down exit by the rooms' words (data/vocab/step_words.json, planes_faces): moved out of bake/planes/planes_faces.py so bake/ needs no CLI."""
from __future__ import annotations

from bake.shared import vocab

STEP_WORDS, STEP_DEFAULT = vocab.planes_faces_steps("far")   # data/vocab/step_words.json (planes_faces: far), the table of ways between rooms that do not touch
# An up/down exit between two rooms that touch (a side or a corner): a real step in the land, the upper room clearly higher and a cut
# face between them (the user, 2026-10-21, at 7038/7040 and 101482: "you want a bit more extra height and you want a much more radical
# drop. To justify the up / down exits"). Rocks 6 not 8: "rocks" is in a quarter of the pairs' words, and 8 there took dips 30 -> 69,
# steps 72 -> 100 (the proxy of 2026-10-21, room_planes alone; 6 and the lower floor's stay: 43 and 95). The table above stays for ways up or down between rooms farther apart (their land carries the
# rise over the run between them). A number in the words ("rises ten feet") wins over either table (tools/room_planes.py).
STEP_WORDS_NEIGHBOUR, STEP_DEFAULT_NEIGHBOUR = vocab.planes_faces_steps("neighbour")   # the same file's neighbour column


def step_of(*texts, neighbour=False):
    """The least rise of an up/down exit by the two rooms' words; `neighbour`: the two rooms touch (STEP_WORDS_NEIGHBOUR)."""
    t = " ".join(x or "" for x in texts)
    for rx, v in (STEP_WORDS_NEIGHBOUR if neighbour else STEP_WORDS):
        if rx.search(t):
            return v
    return STEP_DEFAULT_NEIGHBOUR if neighbour else STEP_DEFAULT
