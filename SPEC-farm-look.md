# Spec: farm look upgrade

Refines the 3D farm's art and lighting. Layout, logic and interaction don't change.
Built from the before and after mockup Meshari approved on 2026-12-18 ("Round 4 · app farm, upgraded" on the
[farm concepts canvas](https://claude.ai/artifact/Ar7KRNXG1UDqD4MGEERuhs)).
Depends on: `farm-screen`, `home-screen` (merged).
Status: **approved by Meshari, 2026-12-18**

## Objective

Meshari found the farm less appealing than Forest's. Three earlier directions (a round oasis, one hero palm, a
calendar page) were turned down. The approved direction keeps today's farm (same grid, angle, island, channel,
house and well) and makes it look finished.

## Changes

1. **Palms** (`tools/farm-art/art.py`): brighter greens, broader fronds, taller trunks that show between the
   crowns, and bigger, brighter date bunches. A full palm's crown is smaller, so neighbouring palms no longer
   merge into one green mass.
2. **Fruiting days**: the whole berm of a fruiting plot is gold (new model `tile.fruit`), in place of the thin
   gold line.
3. **Today**: a bolder, raised green outline (0.08 wide, was 0.05).
4. **Light** (`FarmSceneView.lights()`): a warmer afternoon sun, a cool sky fill, and a faint warm bounce from
   below. Shadows stay on the sun only, so the cost on the GPU is the same as before.
5. **Camera and hero size are left alone here.** The main screen's camera, the farm's size and the gold pin over
   today's palm belong to the palm zoom work (PR 31), so this change doesn't touch them and the two merge
   cleanly. Palms at stage 4 and 5 are now a little taller (tops at 0.71 and 1.27 above the soil, were 0.65
   and 1.19), which the pin's height table should pick up.

The farm widgets' picture uses the same scene and lights, so it picks up the new look on its own.

## Boundaries

- **Always:** keep the art names that `FalahCore` asks for; regenerate `.fam` files with
  `python3 -I tools/farm-art/build.py`.
- **Never:** change the grid, plot states, scoring or gestures here.

## Testing

- `FarmSceneTests`: `tile.fruit` loads, and `FarmModels.tile(for: .fruiting)` returns it.
- CI's Arabic and English screenshots of the main screen go on the pull request.

## Success criteria

- [ ] The main screen's farm matches the approved after mockup.
- [ ] Unit and UI tests pass in CI.
