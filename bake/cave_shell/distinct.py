"""The distinct rows of a table of whole numbers (the ends of edges, points rounded to the grid they are packed on)."""
import numpy as np

KEY_ROOM = 2 ** 62


def distinct(rows):
    """(the distinct rows in rising order, where each first stands, which of them each row is, how often each stands): what np.unique()
    gives over whole rows, by one number a row where the rows' ranges leave room for it."""
    if len(rows):
        low = rows.min(axis=0)
        spans = [int(most) - int(least) + 1 for least, most in zip(low, rows.max(axis=0), strict=True)]
        room = 1
        for span in spans:
            room *= span
        if room < KEY_ROOM:
            key = np.zeros(len(rows), np.int64)
            for column, span in enumerate(spans):
                key = key * span + (rows[:, column].astype(np.int64) - int(low[column]))
            _key, first, which, count = np.unique(key, return_index=True, return_inverse=True, return_counts=True)
            return rows[first], first, which, count
    found, first, which, count = np.unique(rows, axis=0, return_index=True, return_inverse=True, return_counts=True)
    return found, first, which.reshape(-1), count
