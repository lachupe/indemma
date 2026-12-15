"""Reverse membership for both the authored space and the frame a room is drawn in."""


def frame_token(frame):
    return "@frame:" + frame


def tokens(view):
    if not isinstance(view, dict) or "schema" in view:
        return ()
    return view.get("space", ""), frame_token(view.get("frame", ""))


tokens.index_version = 2
