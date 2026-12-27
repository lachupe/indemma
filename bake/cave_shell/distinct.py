"""The distinct rows of a table of whole numbers (the ends of edges, points rounded to the grid they are packed on)."""
import numpy as np

KEY_ROOM = 2 ** 62


def distinct(rows):
    """(the distinct rows in rising order, where each first stands, which of them each row is, how often each stands): what np.unique()
    gives over whole rows, by one number a row where the rows' ranges leave room for it."""
    if len(rows):
        low = rows.min(axis=0)
        spans = [int(span) + 1 for span in rows.max(axis=0) - low]
        room = 1
        for span in spans:
            room *= span
        if room < KEY_ROOM:
            key = rows[:, 0] - low[0]
            for column, span in enumerate(spans[1:], 1):
                key = key * span + (rows[:, column] - low[column])
            _key, first, which, count = np.unique(key, return_index=True, return_inverse=True, return_counts=True)
            return rows[first], first, which, count
    found, first, which, count = np.unique(rows, axis=0, return_index=True, return_inverse=True, return_counts=True)
    return found, first, which.reshape(-1), count
