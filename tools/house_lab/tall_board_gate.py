from pathlib import Path

import numpy as np

from tools.blender import glb_share_picture

ROOT = Path(__file__).resolve().parents[2]
KIT = ROOT / 'assets/house_parts/bree'
SOURCE = KIT / 'board-gate.glb'
OUT = KIT / 'gate-tall.glb'


def reshape(data: bytes) -> bytes:
    doc, binary = glb_share_picture.read(data)
    binary = bytearray(binary)
    primitive = doc['meshes'][0]['primitives'][0]

    def array(attribute):
        acc = doc['accessors'][primitive['attributes'][attribute]]
        view = doc['bufferViews'][acc['bufferView']]
        return np.ndarray((acc['count'], 3), dtype='<f4', buffer=binary,
                          offset=view.get('byteOffset', 0) + acc.get('byteOffset', 0), strides=(view.get('byteStride', 12), 4)), acc

    points, bounds = array('POSITION')
    normals, _ = array('NORMAL')
    x, y = points[:, 0].copy(), points[:, 1].copy()
    half, head = 1.475, 6.05
    wall = np.max(np.abs(x))
    top = float(np.max(y))
    sx = (wall - half) / (wall - 1.0)
    sy = (6.6 - head) / (top - 2.7)
    points[:, 0] = np.sign(x) * np.where(np.abs(x) <= 1, np.abs(x) * half, half + (np.abs(x) - 1) * sx)
    points[:, 1] = np.where(y <= 2.7, y * head / 2.7, head + (y - 2.7) * sy)
    normals[:, 0] /= np.where(np.abs(x) <= 1, half, sx)
    normals[:, 1] /= np.where(y <= 2.7, head / 2.7, sy)
    normals[:] /= np.linalg.norm(normals, axis=1)[:, None]
    bounds['min'], bounds['max'] = points.min(0).tolist(), points.max(0).tolist()
    doc['nodes'][0]['name'] = 'gate-tall'
    doc['asset']['generator'] = 'indemma-tall-board-gate'
    return glb_share_picture.write(doc, bytes(binary))


def main():
    OUT.write_bytes(reshape(SOURCE.read_bytes()))


if __name__ == '__main__':
    main()
