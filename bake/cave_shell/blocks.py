import numpy as np

from bake.shared.noise import cell_hash, value_noise


def turned(yaw, pitch):
    c, s, u, w = np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch)
    return np.array([[c, -s, 0.0], [s, c, 0.0], [0.0, 0.0, 1.0]]) @ np.array([[1.0, 0.0, 0.0], [0.0, u, -w], [0.0, w, u]])


LATTICE = turned(0.61, 0.23)
CALM_SIZE = np.array([4.2, 4.2, 3.0])
BROKEN_SIZE = np.array([1.9, 1.9, 1.3])
JITTER, EDGE, TILT = 0.85, 16.0, 0.75
NEIGHBOURS = np.array(list(np.ndindex(3, 3, 3))) - 1


def cells(q, salt):
    around = np.floor(q).astype(np.int64)[:, None, :] + NEIGHBOURS
    low = around.reshape(-1, 3).min(axis=0)
    size = around.reshape(-1, 3).max(axis=0) - low + 1
    keys, which = np.unique(np.ravel_multi_index(tuple((around - low).reshape(-1, 3).T), size), return_inverse=True)
    at = np.stack(np.unravel_index(keys, size), axis=1) + low
    pick = np.stack([cell_hash(at[:, 0], at[:, 1], at[:, 2] * 16 + salt * 8 + n) for n in range(8)], axis=1)
    seed = at + 0.5 + (pick[:, :3] - 0.5) * JITTER
    far, value, own = [], [], []
    for of in which.reshape(len(q), len(NEIGHBOURS)).T:
        off = q - seed[of]
        squared = off * off
        far.append(np.sqrt(np.sqrt((squared * squared).sum(axis=1))))
        value.append((pick[of, 3] - 0.5) * 1.3 + (off * (pick[of, 4:7] - 0.5) * 2.0 * TILT).sum(axis=1))
        own.append(pick[of, 7])
    far = np.stack(far)
    near = np.exp(-EDGE * (far - far.min(axis=0)))
    near /= near.sum(axis=0)
    return (near * np.stack(value)).sum(axis=0), (near * np.stack(own)).sum(axis=0)


def faces(px, py, z):
    px, py, z = np.broadcast_arrays(px, py, z)
    if not px.size:
        return np.zeros(px.shape), np.zeros(px.shape)
    at = np.stack([px.ravel(), py.ravel(), z.ravel()], axis=1) @ LATTICE
    x, y, h = at.T
    warp = np.stack([value_noise(y / 3.7 + 4.1, h / 2.9), value_noise(h / 3.1 - 8.2, x / 3.9), value_noise(x / 3.3, y / 4.3 + 2.7)], axis=1) - 0.5
    calm, share = cells(at / CALM_SIZE + warp * 0.45, 1)
    small, own = cells(at / BROKEN_SIZE + warp * 0.9, 2)
    broken = np.clip((share - 0.42) / 0.16, 0.0, 1.0)
    relief = np.clip(0.75 * calm + 0.6 * broken * small, -1.0, 1.0)
    tone = np.clip((share - 0.5) * 1.2 + broken * (own - 0.5) * 1.2, -1.0, 1.0)
    return relief.reshape(px.shape), tone.reshape(px.shape)
