# What is in this image, and under which licence

The image holds the tools that build and test Indemma (https://github.com/lachupe/indemma). It holds no game files. Each part keeps its
own licence; the texts are in the image at the places named here. The recipe is `tools/image/` of that repository.

| Part | Licence | Text | Source |
|---|---|---|---|
| Ubuntu 24.04 and its packages | per package | `/usr/share/doc/*/copyright`, `/usr/share/common-licenses` | https://snapshot.ubuntu.com/ubuntu/20261230T000000Z |
| Qt 6.12.0, qtbase, unchanged, built static | LGPL-3.0, GPL-2.0 or GPL-3.0; its tools GPL-3.0 with an exception | `licences/qt`, `/opt/qt/sbom` | https://download.qt.io/official_releases/qt/6.12/6.12.0/submodules/qtbase-everywhere-src-6.12.0.tar.xz, built by `tools/release/linux/Dockerfile` |
| Godot Engine 4.7.2 | MIT, and its parts' own | `licences/godot` | https://github.com/godotengine/godot/tree/4.7.2-stable |
| godot-cpp 10.0.0 | MIT | `/opt/godot-cpp/LICENSE.md` | https://github.com/godotengine/godot-cpp/tree/10.0.0-stable |
| immer 0.8.1 | BSL-1.0 | `licences/immer` | https://github.com/arximboldi/immer/tree/v0.8.1 |
| bubblewrap 0.13.1, unchanged | LGPL-2.0-or-later | `licences/bubblewrap` | https://github.com/containers/bubblewrap/releases/download/v0.13.1/bubblewrap-0.13.1.tar.xz |
| Python 3.14.10 | PSF-2.0, and its parts' own | `/opt/python/lib/python3.14/LICENSE.txt` | https://github.com/astral-sh/python-build-standalone/releases/tag/20261201 |
| Python packages | per package | `/opt/python/lib/python3.14/site-packages/*.dist-info` | https://pypi.org, versions in `python.lock` |
| Indemma's own files in `/opt/indemma` | GPL-3.0 | `/usr/share/common-licenses/GPL-3` | https://github.com/lachupe/indemma |

`licences/` is `/opt/indemma/licences/`.
