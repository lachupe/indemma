# Vendored for the layout editor (FEAT.562), a developer tool that never ships with the game (ADR 0220)

- three.module.min.js and OrbitControls.js: three.js 0.170.0, MIT licence (THREE-LICENSE), fetched 2026-12-08 from
  https://unpkg.com/three@0.170.0/build/three.module.min.js and
  https://unpkg.com/three@0.170.0/examples/jsm/controls/OrbitControls.js. The page loads them through an import map
  (`"three": "./vendor/three.module.min.js"`).
