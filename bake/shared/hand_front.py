HALF_SIDE = 8.0
WINDOW_EDGE = 5.5 / 2.0
ALONG_MOST = HALF_SIDE - WINDOW_EDGE


def along(value, length=1.0):
    return min(max(float(value) / length, -ALONG_MOST), ALONG_MOST)


def moves_way(portal, door):
    return not door and not portal.get("gated", False) and bool((portal.get("hand_front") or {}).get("along"))
