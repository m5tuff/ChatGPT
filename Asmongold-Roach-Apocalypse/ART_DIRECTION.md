# Art direction — Roach Apocalypse

## Visual target

Original, high-detail neon-gothic pixel art for a top-down dungeon survival shooter. The previous concept sheets and the user's pixel-art reference establish the direction: expressive silhouettes, richly shaded material surfaces, jewel-like accents and a moody cathedral atmosphere. Use those concepts as visual guidance, not a license to reproduce someone else's sprites. Only use original or appropriately licensed assets; document provenance for any third-party material.

- **Pixel-native finish:** work on a discrete pixel grid, with intentional pixel clusters, stepped edges and occasional controlled dithering. Suggest curved shells, stone and cloth with 3–6 stepped shades rather than smooth vector gradients, antialiasing or blurred outlines. Use subtle hue shifts in shadows and highlights.
- **Palette:** deep charcoal and lavender shadows; weathered desaturated violet slate; oxidized teal, cyan and gold accents; dark crimson banners and rust-orange insect shells. Use the brightest specular pixels sparingly for faces, eyes, weapons, crowns, flames and crystals.
- **Lighting:** consistent top-left highlights and lower-right shadows; distinct material ramps for chitin, metal, cloth, masonry and crystal. Keep ambient detail subdued so enemies, ammunition and pickups remain legible on a crowded battlefield.
- **Perspective:** top-down/three-quarter silhouettes with readable ground contact and modest foreshortening. Preserve consistent feet/body anchors between frames; avoid jumping sprites, intensity flicker, or accidental frame-to-frame size shifts.
- **Player:** recognizable survivor silhouette, teal-toned clothing, dark hair/beard, visible arms, equipment and weapon; readable facing direction and body motion. Keep the existing horizontal flip/aim overlay and invulnerability tint intelligible.
- **Enemies:** six-legged common roaches with warm chitin; clearly armored roaches with bulkier violet plates; the crowned Roach King with regal metal, crimson highlights and a strong boss silhouette; pale, visibly smaller segmented larvae. Color is a secondary cue, not the sole distinction.
- **Environment:** worn block masonry, narrow gothic dungeon corridors, throne hall, crimson-and-gold ceremonial carpet and banners, carved stone pillars, warm braziers, rubble and occasional teal crystals. Decorative tiles must not suggest collision or walkability inconsistent with the actual dungeon layout.
- **Feedback:** projectiles, pickups, health bars and effects must stay readable above ornate environments. Do not remove information or change gameplay for an art-only task.

The existing renderer is nearest-filtered and the atlas generator draws at 64×64 logical pixels, expanding each cell to 128×128 using nearest-neighbor sampling. Keep the cell contract below unless an explicitly coordinated migration changes both source art and renderer. More detail does not mean making silhouettes noisy. Review at both native asset scale and actual game scale.

## Current atlas contract

Paths are relative to the project folder (`res://` in Godot). All coordinates are zero-based, measured from the top left. The region of cell (column, row) is `Rect2(column * 128, row * 128, 128, 128)`. Coordinates, filenames, row assignment, anchor, and foreground transparency are interfaces between the art and code owners.

| Runtime PNG | Size | Grid | Current usage |
| --- | --- | --- | --- |
| `assets/player_atlas.png` | 512×256 | 4×2 | First row columns 0–3: walk loop, 8 fps. Idle currently uses first-row columns 0 and 2 at 2 fps. Second row generated but unused. |
| `assets/enemy_atlas.png` | 512×512 | 4×4 | Columns 0–3: four time-based animation frames (220 ms each). Row 0 common, row 1 armored (radius > 16), row 2 king (boss), row 3 larva (minion). Boss takes precedence over minion, then radius. |
| `assets/environment_atlas.png` | 1024×1024 | 8×8 | Decorative props sampled by explicit cell coordinates below. Other cells are generated but not currently sampled. |

The player uses a centered AnimatedSprite2D scaled to 0.58. Enemy images are centered on their positions, drawn at diameter-like size `radius * 2.8` or `radius * 3.0` for the boss; keep this behavior unless a gameplay/render owner approves a change. Collision and hit radius are gameplay data, not inferred from pixel alpha. Preserve stable margins within player/enemy cells so animation or crop changes do not misrepresent hitboxes.

### Environment cells

The generator currently lays out the environment grid as follows; columns are ordered left to right, each row top to bottom. Bold cells are actively sampled by the room renderer.

| Row | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | floor | floor | floor | carpet | carpet | **throne** | pillar | **banner** |
| 1 | **rubble** | floor | water | floor | floor | **pillar** | wall | door |
| 2 | floor | floor | floor | carpet | water | rubble | crystal | wall |
| 3 | floor | floor | floor | carpet | floor | rubble | crystal | door |
| 4 | floor | floor | floor | carpet | floor | pillar | **brazier** | banner |
| 5 | floor | floor | water | carpet | floor | wall | rubble | crystal |
| 6 | floor | floor | floor | carpet | floor | door | pillar | banner |
| 7 | floor | floor | floor | carpet | water | rubble | brazier | throne |

The main room floor is currently baked as flat colored 32×32 world tiles; richer carpet, stone and water atlas cells are not yet integrated. Prop destination sizes vary independently of atlas cells (e.g. 128×128 throne, 48×80 pillars/banners). Keep decorative props transparent outside their silhouettes. Full-tile floor/carpet/water cells may be opaque and should tile cleanly where intended. Any future floor atlas integration is a separate rendering task and must retain the collision grid and A* navigation.

The older SVG/WebP atlases are not loaded by the current runtime. Do not switch to them to resolve a missing texture. Do not remove them in an unrelated change; cleanup needs explicit integration review.

## Parallel ownership and production

- The art/atlas owner controls `tools/build_atlases.py` and the three corresponding generated PNGs. Treat generator plus outputs as a single write-ownership group until the generator is deliberately split into independent modules. Separate player/enemy/environment design agents can propose changes or work on separate files in isolated branches, but a designated atlas integrator merges generator changes, regenerates all three outputs together and checks the contract.
- The rendering owner controls the runtime region mappings, texture references/filtering, draw size and frame playback. Coordinate mapping changes before touching either side; do not edit shared render code directly from an art-only task. Avoid changing wave behavior, input, hitbox, or movement.
- UI/effects work should have its own task/branch and preserve contrast and gameplay signals. Build/CI ownership covers the deployment workflow, export and dependencies.
- For independent replacements, agree on exact cell sizes and filenames first, then exchange a sheet preview and a diff; report any changed contract and required consumer change. Do not overwrite another agent's uncommitted/generated outputs.

### Source of truth and deployment

The current deterministic Pillow generator is the source of the runtime PNGs. GitHub Pages (`.github/workflows/pages.yml`, outside the project folder) installs Pillow 11.3.0, runs the generator, commits changed output PNGs, then performs Godot 4.4.1 validation and exports the site on `main`.

The project PR validation checks committed PNG dimensions/alpha, reproduces the generator in a temporary directory to compare pixels, and checks Godot import, startup and Web export; it never replaces or pushes the checked-in sheets. This makes the reviewed files testable without side effects but does not remove the deployment-time generation contract.

As a result, manually replacing PNGs without updating the generator is **not persistent**: the next deployment will overwrite the replacements. A hand-painted or concept-derived raster pipeline is possible, but adopting it is a separate, coordinated migration: preserve original/source assets and attribution, update the generator/build workflow to consume those assets reproducibly rather than overwrite them, commit the expected outputs, verify Godot import and Web export, and keep the existing Pages URL and deployment behavior. No art agent should change the deployment workflow alone.

## Art acceptance checklist

From this project folder, in a Python environment with Pillow 11.3.0 installed:

```sh
python3 tools/build_atlases.py
python3 tools/check_atlases.py
git diff --stat -- assets tools/build_atlases.py
```

- Regenerate twice with the same pinned dependency and confirm the three generated files have identical hashes. Commit regenerated outputs with the source change, not separately.
- Verify all PNGs open in RGBA, have the exact expected dimensions and cell layout, and contain nonempty foreground pixels in every sampled cell. On a contrasting checkerboard, inspect character/prop cell boundaries for clipping, unintended background fill and bleed. Terrain cells should be opaque where intended.
- Review all player and enemy frames individually and as loops at native game scale; check anchors, facing, enemy type recognition (including the smallest larvae), transparent edges, and readability against hall floors. Review every sampled environment prop in its destination rectangle.
- Run the documented project Godot import and smoke tests, then inspect the running game: movement, left/right flipping, player aim/flash, dash, enemy spawning and drawing, boss/larva visuals, and environment placement. Check the Web export too. Watch for missing texture/resource errors, invisible enemies and excessive asset size or rendering cost.
- Report test commands and results, including any visual or Web checks that could not be completed. Do not claim a visual pass based solely on dimensions or a successful headless launch.

For art-only changes, gameplay behavior and deployment configuration should be unchanged. High-end art is an iterative goal — this document is a contract and quality target, not a claim that existing sheets already meet it.
