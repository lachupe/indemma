from __future__ import annotations

PLAIN = {"kind": "stairs", "material": "stone", "origin": "terrain", "said": "stairs", "evidence": "", "door": False}


def of_exits(exits, given=None):
    return {direction: dict(PLAIN, **(given or {}).get(direction, {})) for direction in ("up", "down") if direction in exits}
