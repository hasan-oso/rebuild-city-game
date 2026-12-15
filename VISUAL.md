# VISUAL.md
## Diagnosis (checked on disk, not from docs)
- Blender 5.2.2 runs headless here (`blender --version` ok, RTX 3050 4 GB); assets/sprites and tools/render_sprites.py existed. The cubes/flat colours in the first docs/screens came from the code-drawn fallback used when no sprites are loaded (tests had an empty atlas). That fallback is deleted; the first sprite set (tile-based, 192 px/tile, PNG) is being replaced by baked stage frames.
## Structure taken from reference/target.jpeg (structure only; no icons, characters, logos, texts or exact colours copied)
1. Tilted isometric world on one portrait screen, no scroll, ground continues past the edges. Stage = one baked 1440x3600 background + transparent building/rubble layers rendered with the same camera (docs/visual-contract.md).
2. Plots: unbuilt = rubble with a one-tap build-price button; only the current stage's plots exist (3, 4, 5). Nothing from later stages is ever shown.
3. One money bubble above each built building (amount, e.g. 1.2K), tap collects all; small up-arrow badge at the building's front-bottom corner when an upgrade is affordable.
4. People walk on the roads in front of the buildings (visual life + they add income to the building they pass).
5. HUD top: settings + coin counter, stage name with progress bar (3 checkpoints, reward chest at the end), three task cards side by side.
6. Bottom bar: large "x2 income" ad button (AD badge, countdown while active) with side buttons (share, daily gift, automation, sound). Tapping a building opens the upgrade sheet.
7. Style: chunky outlined UI, glossy buttons, bright saturated colours, sharp renders (Blender Standard view transform).
8. Arabic mirrors the whole HUD (RTL); the world itself is not mirrored.
## Verification (final)
- Pipeline: Blender 5.2.2, Cycles OptiX (GPU) + OpenImageDenoise, Standard view transform; full run 8.5 min + 2 min stage-1 re-render (limit 30). assets/stages 3.2 MB + assets/sprites 0.4 MB (WebP).
- Visual loop (3 rounds, full-screen goldens at pixelRatio 3, 360x800 / 360x640 compact / ar / tr / sheet open): fixed clipped bubble text, bubble-vs-price-pill collision, hidden bakery, claim-chip wrapping, boost button legibility. No device/emulator run was possible (see DECISIONS.md).
