# Codex development guide

Scope: this directory and its Godot project. The parent repository also hosts Pocket Karts and other content; do not modify those or shared Pages files unless the task explicitly authorizes integration work.

Read this file, [ART_DIRECTION.md](ART_DIRECTION.md), and [ROADMAP.md](ROADMAP.md) before editing. The game runs in Godot 4 with the GL Compatibility renderer. CI uses Godot 4.4.1; match that version when testing.

## Parallel ownership

Assign each task exactly one primary owner and one declared write set. Owners may read other areas; they may not edit them without a handoff. The coordinator is the sole writer of the composition script and integration configuration in any batch.

| Lane | Exclusive write set | Interface / responsibilities |
| --- | --- | --- |
| Coordinator / gameplay integration | `scripts/game.gd`, `scenes/main.tscn`, `project.godot` | Own runtime state, input, process/update order, combat, waves, upgrades, camera, HUD and restart while they remain in the composition script. Wire modules and preserve gameplay. |
| World / navigation | `scripts/world/**` | Dungeon geometry via `dungeon_layout.gd::carve_dungeon(walkable_cells)`; future navigation/collision helpers. Preserve ordered cell generation, world dimensions and map coordinates. Rendering and game state stay with the coordinator until explicitly extracted. |
| Visual integration | `scripts/visuals/**` | `atlas_visuals.gd` owns `create_player_sprite(atlas, player_position)`, `enemy_region(is_boss, is_minion, radius, ticks_msec)` and environment region constants; future rendering helpers. Coordinate any atlas contract changes with art and integration owners. |
| Art production | `tools/build_atlases.py`, `assets/**`, `ART_DIRECTION.md` | Own the shared generator and all three generated PNGs as one atomic set. Artist proposals may be developed independently outside these paths, then consolidated by this owner. Legacy SVG/WebP assets are not active replacements. |
| QA | `tests/**`, `tools/check_atlases.py` | Own test scripts and regression scenarios. Read everything; report production defects to the relevant owner rather than editing runtime code. |
| CI / release | `../.github/workflows/roach-checks.yml`, `../.github/workflows/pages.yml`, `export_presets.cfg`, `.gitignore` | Validate imports, runtime and Web export; only release work may alter deployment, and shared workflow edits require coordinator approval. |
| Project planning | `AGENTS.md`, `ROADMAP.md`, `README.md` | Maintain ownership and acceptance criteria; do not present future work as completed. |

One agent may cover several lanes for a small batch, but two agents must never write the same file concurrently. Future domains such as `scripts/combat/`, `scripts/progression/`, and `scripts/ui/` are **not** independent until their boundaries have been implemented, tested, and assigned in this table.

## Working in parallel

1. Coordinator starts from the same reviewed base SHA on `main`, names the goal and acceptance tests, and assigns disjoint file paths. Each worker receives the base SHA, write set, expected API/asset changes, and tests.
2. With a local clone, create one branch and worktree per worker, e.g. from the repo root:

   ```bash
   git fetch origin main
   git worktree add ../roach-world -b codex/roach-world origin/main
   git worktree add ../roach-visuals -b codex/roach-visuals origin/main
   ```

   In a shared workspace without worktrees, workers write only their assigned paths; only the coordinator commits/pushes. Never use `git reset --hard`, force push, or discard another worker's changes.
3. Workers return a summary, changed paths, interface assumptions, commands/results, and any known issues. They must not touch `game.gd` to wire their changes; give the coordinator the required integration instructions instead.
4. Coordinator inspects diffs, resolves contracts, integrates in dependency order, and runs full checks on the combined tree. No broad formatting or unrelated asset regeneration. Open a PR; merge only following successful validation and review.
5. If an API, atlas layout, RNG order, or path needs to change, stop and agree on a contract first. Keep the compatibility layer and tests with the change. Never leave in-flight tasks to guess new interfaces.

## Runtime invariants

- Keep `res://scenes/main.tscn` as the entry point, GL Compatibility rendering, and the `Web` export preset.
- Preserve the current viewport (1280×720), world (1920×1472), tile size (32), map origin (0, 96), and 60×40 grid unless the task explicitly changes level design.
- Keep existing controls, player/camera behavior, collision, enemy paths, shots, dash, pickups, upgrade choices, scoring, pause and restart. Boss encounter currently triggers at the throne threshold, not necessarily after wave five.
- Preserve frame timing, simulation order, random calls/ordering, dictionary fields, state transitions and visual anchors in behavior-preserving refactors.
- The active textures are the three `assets/*_atlas.png` files. Keep nearest-neighbor filtering, transparent atlas cells, and the 128-pixel cell contract described in ART_DIRECTION.md. Do not silently substitute vectors or change gameplay collision to fit artwork.
- Avoid new runtime downloads, dependencies and browser-incompatible APIs. Keep code self-contained and use tabs/type annotations in line with adjacent GDScript.

## Required tests

Run from the Godot project directory unless stated otherwise. Pin Pillow 11.3.0 for atlas generation. The read-only checker validates atlas cells, player/enemy transparency and regenerates into temporary storage to compare pixels against checked-in PNGs. If intentionally regenerating art, use an isolated clean worktree: the generator overwrites all three PNGs.

```bash
# Bash: expose pipeline failures rather than allowing tee to mask Godot's exit.
set -euo pipefail
logs="$(mktemp -d)"

# Validate generated assets without changing the checkout.
python3 -m pip install Pillow==11.3.0  # use a virtualenv if needed
python3 tools/check_atlases.py

# Helper: fail even if Godot itself exited with status zero on an error.
check_log() {
  if grep -E 'SCRIPT ERROR|ERROR:' "$1"; then return 1; else
    test "$?" -eq 1  # grep code 1 means no matches; other codes fail.
  fi
}

# Import and parse; inspect logs even when Godot exits successfully.
godot --headless --path . --import 2>&1 | tee "$logs/import.log"
check_log "$logs/import.log"

# Focused module tests.
godot --headless --path . --script tests/smoke_modules.gd 2>&1 | tee "$logs/modules.log"
check_log "$logs/modules.log"

# Startup smoke check (longer than the existing Pages 5-frame check).
godot --headless --path . --quit-after 120 2>&1 | tee "$logs/runtime.log"
check_log "$logs/runtime.log"

# Requires matching Web export templates.
out="$(mktemp -d)"
godot --headless --path . --export-release "Web" "$out/index.html" 2>&1 | tee "$logs/export.log"
check_log "$logs/export.log"
test -s "$out/index.html"
test -s "$out/index.wasm"
test -s "$out/index.pck"
```

Use a Godot 4.4.1 executable (sometimes named `godot4`), or the existing Pages Docker image `barichello/godot-ci:4.4.1` for equivalent commands. Keep engine caches (`.godot/`), build outputs and test logs out of commits; commit associated Godot script `.uid` files when the editor creates them. Check the non-deploying PR/manual `roach-checks.yml` workflow on the combined branch; it must not deploy or push generated assets. A worker without the engine may run static checks and request CI/QA, but must label unrun tests rather than claiming success.

### Manual acceptance checklist

Before merging a runtime or asset change, reproduce relevant scenarios in an interactive editor/player (and the exported Web build where applicable):

- Start at the correct spawn, move with both key sets, aim/shoot with mouse, dash and collide with walls.
- Verify common/plated roaches render, approach through corridors, take damage, die and award score; health/rapid-fire pickups work.
- Clear a wave, confirm three clickable upgrade cards, select one, and verify next wave plus effects. Check pause/resume and loss/restart.
- Enter the throne room, confirm the boss and radial minions render and behave; verify victory and restart.
- For visuals, inspect all frame cells, transparency, draw scale and alignment in motion. Capture before/after screenshots at gameplay zoom, including the boss and crowded rooms.
- Verify keyboard/mouse focus, browser loading, sound effects and HUD legibility. Startup alone is not proof of gameplay parity.

## Release safeguards

`../.github/workflows/pages.yml` currently runs on pushes to `main` and manual dispatch, regenerates and **commits** new PNGs when needed before export, checks Godot, then publishes this game together with other repository Pages content. Generated-image edits alone may be overwritten. Treat the generator and its PNG outputs as one unit; if migrating to hand-authored art, change the pipeline in an explicit, reviewed release task.

Do not deploy from worker branches, alter Pages permissions, rename the public URL, update the export preset, or touch unrelated projects. The CI/release owner checks the exact combined commit, workflow run, and published page after merge. Report every failed/unavailable check and any pre-existing bug separately; never merge a failing build merely to trigger a deployment.
