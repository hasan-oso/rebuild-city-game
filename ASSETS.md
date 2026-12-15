# ASSETS

All world art (backgrounds, buildings, ruined lots, people, icons) is **rendered** in Blender from CC0 3D models and
shipped as WebP.  Nothing is drawn by `CustomPainter` except composing / animating these images
(see `docs/visual-contract.md`).  The only other external asset is the Cairo font (OFL, `assets/fonts/SOURCE.md`).

## Model packs used (all CC0 1.0 - Kenney)

| Pack | URL | Licence | What is derived from it |
|------|-----|---------|-------------------------|
| City Kit Suburban | https://kenney.nl/assets/city-kit-suburban | CC0 1.0 - Kenney | houses of bakery / well / school forms, all houses of the town / village worlds, parcel sprites `b_house_1`, `b_house_2` |
| City Kit Commercial | https://kenney.nl/assets/city-kit-commercial | CC0 1.0 - Kenney | hospital forms, parasols of the market, skyscrapers and shops of the city worlds, apartment block `b_house_3` |
| City Kit Industrial | https://kenney.nl/assets/city-kit-industrial | CC0 1.0 - Kenney | bakery form 3, `windmill` / `windmill-low` / `water-tower` of the utility sprites `b_power_*`, `b_water_*`, water tower / tank of the well, containers (harbour, factory), windmill of the developed village districts, containers of the city wasteland |
| City Kit Roads | https://kenney.nl/assets/city-kit-roads | CC0 1.0 - Kenney | cones / barriers of the ruined lots and construction sites, street lamps, barriers / dumpsters of the city wasteland |
| Nature Kit | https://kenney.nl/assets/nature-kit | CC0 1.0 - Kenney | trees, rocks, crops, flowers, stumps, logs, mushrooms, lilies, reeds in the worlds (wild forests / hills / ponds), stones of the well lot, trees of the park / university sprites |
| Blocky Characters | https://kenney.nl/assets/blocky-characters | CC0 1.0 - Kenney | the customers `cust_v0..v3` (characters a, b, e, c) and `cust_vip` (character q + gold crown / cape) |

Everything else (pads, stalls, awnings, fences, crates, ships, coin, cash, library / bank / hotel / mall /
factory / stadium / tower, ...) is built from Blender primitives by the scripts below.  Licence files of the packs
live next to the raw models (kept outside the repository, see `tools/render_stage.py --models`).

## Output

```
assets/stages/stage{1,2,3}/bg.webp            opaque 2400x4500 WILD base (core developed, districts wild)
assets/stages/stage{N}/d_{north,west,east,south}.webp   developed districts (transparent, cropped; offsets in city.json)
assets/stages/stage{N}/city.json              schema v2: districts + parcels (tools/scene_def.city_json)
assets/stages/stage{N}/p{lane}_r.webp         ruined lot layer (transparent, cropped)
assets/stages/stage{N}/p{lane}_f{1,2,3}.webp  building layers (own 2x2 pad slab + soft shadow, cropped)
assets/stages/stage{N}/scene.json             from tools/scene_def.py
assets/stages/stage{N}/layers.json            file, x, y, w, h of every layer in frame pixels
assets/sprites/cust_v{0..3}_d{0..3}[_w1].webp, cust_vip_d{0..3}[_w1].webp, customers.json
assets/sprites/ui_coin.webp, ui_cash.webp
assets/sprites/portrait_{elder,teacher,engineer,mayor}.webp   320x320 busts (extras)
assets/sprites/ui_{chest_closed,chest_open,trophy,book,gift,star,medal}.webp   256x256 icons (extras)
assets/sprites/amb_cloud_{0,1,2} 512x256, amb_smoke_{0,1,2} 128x128, amb_bird_{0,1} 96x64, amb_spark 64x64   (extras)
assets/sprites/b_{house,school,clinic,waste,park}_{1,2,3}, b_university_{1,2}, site_S, site_L   parcel buildings (v3)
assets/sprites/b_{power,water,police,firestation}_{1,2,3}   utility buildings (Classic P2, S pad, 0.25 MB)
assets/sprites/parcel_sign 128, land_sign 192, ic_face_{0..4}, ic_needs, ic_advisor, ic_budget 256      markers (v3)
assets/sprites/ic_*.webp 256, pb_*.webp 192, pj_*.webp 256                               City Life icons (extras)
```

## How it is made

Rendered with **Blender 5.2.2** (Cycles, OptiX/CUDA GPU with automatic CPU fallback, view transform Standard, warm sun +
sky light, soft shadows, render-time bevels) by

* `tools/render_stage.py` - entry point; `tools/stage_core.py` (device, camera, light), `tools/stage_env.py` +
  `tools/stage_env_scenes.py` (village / town / city backgrounds), `tools/stage_jobs.py` (plot layers, people, icons)
* `tools/render_sprites.py` - shared helpers and the building builders of bakery, market, well, school, hospital;
  `tools/models_new.py` - library, bank, hotel, mall, factory, stadium, tower
* `tools/scene_def.py` - single source of the camera / grid / plot numbers (shared with the game)
* `tools/pack_webp.py` - PNG -> cropped WebP (Pillow)

```
blender.exe --background --python tools/render_stage.py -- --models <art-src> --assets assets --tmp <scratch> [--stage 1,2,3] [--only world,layers,buildings,markers,people,ui,extras]
```

## Render facts (last full run)

* Frame 1440x3600, tile diamond 256x128 px (181.02 px per world unit, 156.77 px per unit of height), numbers from `tools/scene_def.py`.
* Customers are 0.6 world units tall (`customers.json`: `anchor` = feet, `pxPerUnit`, `charHeightUnits`).
* Whole job (3 backgrounds, 48 plot layers, 40 customer frames, 2 icons): about 8.5 min on an RTX 3050 4 GB
  (Cycles OptiX, OpenImageDenoise on the GPU; automatic CPU retry in `stage_core.render_safe`, not needed in the last run).
* WebP lossy q92 (alpha q100): `assets/stages` 3.0 MB + `assets/sprites` 0.4 MB.
* Layers are rendered with the same camera as the background (camera shift per plot from `scene_def`) and cropped to the
  alpha bounding box + 2 px by `tools/pack_webp.py`; `layers.json` holds x / y / w / h in frame pixels.
* Buildings face world +X (screen down-left); plots whose road runs along their +Y side (odd lanes) are rotated 90 degrees.
* The old tile / prop PNG catalogue (`g_*`, `tree_*`, `b_*_*.png`, `rubble_*.png`, `plot_locked`, `manifest.json`) was removed.

## Extras (story update): portraits, 3D icons, ambient sprites

`tools/stage_extras.py` (job group `extras`: `render_stage.py --only extras [--extras portrait,ui_,amb_]`, about 17 s) renders
20 uncropped WebP sprites into `assets/sprites/` and merges `{file, w, h, anchor}` (anchor = canvas centre) into
`customers.json` -> `sprites` (existing entries are kept; `--only people` preserves them too).  Sources: **Kenney Blocky
Characters (CC0 1.0)** characters c / n / b / k for the four portraits (front orthographic bust, props - straw hat, beard,
vest, round glasses, scarf, hard hat, hi-vis vest, jacket, sash, flag pin - built from Blender primitives) and **Blender
primitives only** for the chests, trophy, book, gift, star, medal, clouds, smoke, birds and sparkle.  Same Cycles / Standard
view transform / sun + sky rig as the stages (icons use a higher, softer sun, ambient sprites the isometric camera).
`ui_chest_open` and `ui_chest_closed` share one camera so they swap in place; `ui_*` shadow-catcher haze is removed with the
optional `clean` alpha threshold of `pack_webp.py` (full mode).  Birds head screen down-right (+Y): mirror them for leftward flight.

## City Life (v2.0): housing lots, civic landmarks, icons  (lots / landmarks SUPERSEDED by v3, see below; icons kept)

* `tools/stage_city.py` (job group `city`: `render_stage.py --only city [--stage 1,2,3] [--lots h0,park]`) renders, per stage, every
  lot of `scene_def.city_lots` with the stage camera shifted onto the lot anchor (same crop / pack as the plot layers):
  `h{i}_e` (dirt pad, survey stakes, "for rent" sign), `h{i}_1` / `h{i}_2` (**Kenney City Kit Suburban** houses, roof / wall
  tinted per lot), `h{i}_3` (**Kenney City Kit Commercial** low apartment block, tinted), `c_<id>` landmarks built from primitives
  (`tools/city_models.py`: clinic with red crosses + ambulance, red schoolhouse with belfry + bell, park with fountain / benches /
  **Kenney Nature Kit** trees, recycling plant with a green living roof, bins and the recycling emblem, university with portico,
  pediment, clock, dome and a plaza) and writes `city.json` (`scene_def.city_json`).
* Placement lives in `tools/scene_def.py` (`HOUSE_LOTS`, `CIVIC_LOTS`, `HOUSE_SIZE`): village 4 lots + clinic + schoolhouse,
  town 6 lots + park + recycling, city 8 lots + university + park + recycling. Backgrounds were re-rendered with the lots reserved
  (`stage_env.Ctx.lot_hit`: no tree / house / tower / fence / car on a lot or in front of it); to make room the village's second
  field moved to the bottom-right corner, the town's bottom lake moved down-left and the city bay's coast apex moved from
  (640, 640) to (720, 180) frame px (ships moved with it). Plot geometry, roads and `scene.json` are unchanged.
* `tools/city_icons.py` (appended to the `extras` jobs, `--extras ic_,pb_,pj_`): 23 primitive-only icons in the `ui_*` style.
* `python -I tools/check_city.py --masks` validates city.json (counts, files, rects in frame, 40 px clear of plots / bubbles /
  badges / price pills / other lots, nothing hidden by a layer in front).
* `tools/utility_models.py` (Classic P2, registered into `parcel_models.BUILDERS` by `stage_buildings.py`): `b_power_1..3` (primitive
  tilted solar rows 4 / 6 / 9 panels + Kenney Industrial windmill-low / windmill x1 / x2, switch cabinets, substation, yellow bolt
  sign), `b_water_1..3` (Kenney Industrial water-tower x1 / x1 / x2 + primitive storage tanks, reservoir, pump house, pipes, drop),
  `b_police_1..3` (white / blue station 1-3 floors, light bar, plain blue band, no emblem, cars, mast), `b_firestation_1..3` (red /
  white station with 1-3 roller-door bays, hose tower, fire trucks, no people).  Same S canvas / camera / pad / anchor as `b_school_*`.
  Re-run only these (no world / layer re-render, existing atlas entries untouched, ~30 s):
  `blender.exe --background --python tools/render_stage.py -- --models %USERPROFILE%/art-src --assets <repo>/assets --tmp <scratch> --only buildings --sprites b_power,b_water,b_police,b_firestation`
* Last run (RTX 3050, OptiX, 48 samples): 3 backgrounds 2.7 min + 79 lot / landmark layers 4 min + 23 icons 20 s. Added WebP:
  1.54 MB (lots 1.35 MB, icons 0.19 MB); the re-rendered backgrounds are 0.13 MB smaller than before.
  Lot layers are packed with `edge: 3` (pack_webp clears the render-border fringe of the shadow catcher before trimming).

## Mayor Campaign (v3): bigger worlds, districts, parcels, service buildings, markers

* Frame 2400 x 4500 (the old 1440 x 3600 frame + margin 480 / 450 px; `scene.json` -> `frame`, `margin`). Plot layers kept their
  pixels (offsets moved by the margin; `--only layers` reproduces them).
* `tools/stage_world.py` (job `world`, alias `bg`) renders each stage twice with the same camera / light: the WILD world
  (core developed, districts: village forest / hills / ponds / flood ruins, town forest / lakes / overgrown ruins, city rubble
  wasteland + bay) and the DEVELOPED world (village fields, orchards, cottages, windmill; town houses, parks, lamps, cars;
  city towers, plazas, parks, cars; clean parcel pads). The core is built first from its own random stream, so it is
  pixel-identical in both. `tools/pack_districts.py` (Pillow + numpy) writes `bg.webp` (= wild) and `d_<id>.webp` (= dev on the
  district's tiles, anti-aliased diamond edges, plus the core pixels that change: shadows, road ends, roofs over the edge).
  Recipes reuse `stage_env` / `stage_env_scenes` (placement context with regions, roads, trees, fields, houses, towers).
  Sources: **Kenney Nature Kit** (trees, rocks, logs, stumps, mushrooms, flowers, lilies, reeds), **City Kit Suburban** (houses),
  **City Kit Commercial** (towers), **City Kit Industrial** (windmill, containers), **City Kit Roads** (lamps, barriers, cones,
  dumpsters); ground, roads, water, hills, ruins, plazas, fences, pads from primitives.
* Geometry and parcels in `tools/scene_def.py` (`REGIONS`, `STREETS`, `PARCELS`, `SIGNS`, `city_json`); `city.json` schema v2.
  Village 18 parcels (core 6, 3 per district), town 24 (core 8, 4 per district, 1 L south), city 28 (core 8, 5 per district,
  3 L: 2 north + 1 south). `python -I tools/check_city.py --masks` validates counts, files, rects, 40 px gaps, pads on their
  district's tiles, signs, hidden fractions and the d_ layer coverage.
* `tools/stage_buildings.py` + `tools/parcel_models.py` (jobs `buildings`, `markers`): `b_house_1..3` (Kenney suburban cottage /
  family house, Kenney commercial apartment block), `b_school_1..3` (schoolhouse, two-storey school, campus with clock tower,
  court and bus), `b_clinic_1..3` (clinic, health centre, hospital wing with helipad), `b_waste_1..3` (depot, recycling centre,
  plant with solar sawtooth roof), `b_park_1..3` (lawn, fountain square, garden with pavilion - Nature Kit trees),
  `b_university_1..2` (hall with portico, domed university), `site_S` / `site_L` (frame, scaffolding, mobile / tower crane,
  Kenney Roads cones / barrier), `parcel_sign` 128 and `land_sign` 192 (iso, anchor = post foot); `tools/city_icons.py`
  `MARKER_JOBS`: `ic_face_0..4`, `ic_needs`, `ic_advisor`, `ic_budget` (primitives only).
* Last run (RTX 3050, OptiX + OIDN): worlds 3 x (2 renders of 10.8 MP, ~80 s each) = 8.9 min, 29 sprites 1.1 min,
  plot layers unchanged (~17 s per lane when re-rendered). `assets/stages` + `assets/sprites` = 8.37 MB (+3.29 MB over v2;
  the v1 lot / landmark layers `h*`, `c_*` were deleted).

## Other sources
* **Blender 5.2.2** (GPL tool, not shipped): official zip from download.blender.org, sha256 `3849d17a682cba006075aaa3f3597ecb5c9c30ec31035b2e092c53e40679b535` verified against the published checksum.
* **Cairo** font (SIL OFL 1.1): `assets/fonts/SOURCE.md`.
* Launcher icon and store graphics: composed by `tools/make_icon.py` from the renders above (school form 3 + rendered coin on a plain gradient; feature graphic = village frame crop).
* Sound effects: generated by `tool/gen_sounds.dart` (no external audio). UI glyphs (`lib/art/icon_art.dart`) are small flat vector icons drawn in code (settings, share, check, ...), they are not world art.

## Rework R5 - cities 4 (harbour) and 5 (green valley)
* **New parcel sprites** (28 WebP, `assets/sprites/b_<type>_<level>.webp`, same camera / canvas / pad / sun as `b_school_*`, rendered by
  `tools/render_r5.py` with `tools/r5_models.py`; **primitives only, no Kenney model is imported**, original designs, no text or emblems of real
  organisations). Entries (size, anchor) are in `assets/sprites/customers_r5.json`; `customers.json` was not touched.
  City 4: `b_dock_1..3` (pier + boat + crates, crane + containers, two gantry cranes + big ship), `b_warehouse_1..3`, `b_cannery_1..3`
  (red hall, stacks, fish sign, tanks), `b_lighthouse_1..3` (striped tower, keeper house), `b_terminal_1..2` (L pad: liner, gantry cranes,
  container yard, terminal building).
  City 5: `b_solar_1..3`, `b_wind_1..3`, `b_battery_1..3`, `b_recycling_1..3` (green roof, bins, bales), `b_solarpark_1..2` (L pad).
* **Backgrounds**: `tools/render_r5.py --only world --stage 4,5` with the own recipes in `tools/r5_worlds.py` (props in `tools/r5_props.py`):
  stage 4 harbour (sea, piers, mole with cranes, ship, lighthouse, sand, palms, warehouses), stage 5 valley (river, lake, hills with turbines,
  fields, greenhouses). Packed by `tools/pack_districts_r5.py` into `bg.webp`, `d_*.webp`, `city.json`. Kenney packs as listed above.
* **Plot layers** `p0..p4_{r,f1,f2,f3}.webp` + `layers.json` (stages 4 and 5) from `tools/r5_lanes.py` (primitives only):
  `--only layers --stage 4,5`.
* **Ambient**: `amb_boat_0..2`, `amb_turbine_0..3` from `tools/r5_ambient.py`: `--only extras --extras amb_boat,amb_turbine`.
* Render command: `blender --background --python tools/render_r5.py -- --models %USERPROFILE%/art-src --assets <staging> --tmp <scratch>
  --only buildings,world --stage 4,5` (point `--assets` at a staging folder; copy the new files into the project afterwards).

## R8 landmark sprites (`assets/sprites/lm_<id>_<k>.webp` + `landmarks.json`)
80 sprites = 16 landmarks x (stages + 1): k = 0 foundation with scaffold and tower crane, k = stages the finished monument on a gold-rimmed
plaza. Rendered by `tools/landmarks_render.py` (`blender --background --python tools/landmarks_render.py -- --models %USERPROFILE%/art-src
--assets <staging> --tmp <scratch> [--sprites lm_a_1,...]`), the models in `tools/landmark_models.py` / `landmark_models2.py` with the shared
kit `tools/landmark_kit.py`. Same camera, light, outline and L pad as `b_*`. Used: the primitive helpers of `render_sprites` / `models_new` /
`city_models`; Kenney Nature Kit trees, bushes, flowers and rocks (CC0, via `import_model`); Kenney Roads construction cones and barriers
(`R.cone_model`). No other model, no download.
