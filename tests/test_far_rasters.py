import unittest
import zlib
from unittest import mock

from bake.far import far_rasters as rasters


class MaskChain(unittest.TestCase):
    def test_exact_r8_chain_including_narrow_and_odd_levels(self):
        for width, height, texels, size in [(1, 1, 1, 1), (5, 3, 1, 18), (1, 3, 2, 16), (4, 4, 1, 21)]:
            meta = dict(width=width, height=height, mask_texels=texels)
            raw = dict.fromkeys(rasters.FIELDS, bytes(width * height * 4))
            raw[rasters.MASK] = bytes(size)
            self.assertIs(rasters.checked(meta, raw), raw)
            for bad in {size - 1, size + 1, width * height * texels ** 2} - {size}:
                with self.assertRaises(ValueError):
                    rasters.checked(meta, {**raw, rasters.MASK: bytes(bad)})

    def test_nonpositive_sizes_are_not_images(self):
        for bad in (0, -1):
            with self.assertRaises(ValueError):
                rasters.mask_bytes(1, 1, bad)

    def test_bad_dimensions_are_refused_before_publish_and_on_read(self):
        raw = dict.fromkeys(rasters.FIELDS, bytes(4))
        raw[rasters.MASK] = bytes(1)
        store = mock.Mock()
        reader = store.reader.return_value
        reader.get_bytes.side_effect = lambda layer, name: zlib.compress(raw[name])
        good = dict(width=1, height=1, mask_texels=1)
        for key in good:
            for bad in (1.5, True, "1", None, 0, -1):
                meta = {**good, key: bad}
                reader.get.return_value = meta
                with self.subTest(key=key, bad=bad), self.assertRaises(ValueError):
                    rasters.put(store, meta, raw, say=lambda _: None)
                with self.assertRaises(ValueError):
                    rasters.read(store)
        store.tx.assert_not_called()
        reader.get.return_value = good
        self.assertEqual(rasters.read(store), (good, raw))
