#!/usr/bin/env bash
F=src/shared/world/shaders/rock_parallax.gdshaderinc
tools/verify_capture.sh tools/zz_all.views "$OUT/new"
sed -i 's/return share \* (1.0 - smoothstep(0.7, 1.5, /return 0.0 * share * (1.0 - smoothstep(0.7, 1.5, /' $F; git diff --stat; tools/verify_capture.sh tools/zz_rock.views "$OUT/none"; git checkout -q -- $F
sed -i 's/smoothstep(0.7, 1.5, /smoothstep(0.1, 0.35, /' $F; git diff --stat; tools/verify_capture.sh tools/zz_rock.views "$OUT/early"; git checkout -q -- $F
git checkout -q 049c22b380 -- src/runtime/rooms; tools/verify_capture.sh tools/zz_walls.views "$OUT/old"
