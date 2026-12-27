# Development roadmap

Aim: enable parallel Godot/Codex development without destabilizing the playable top-down dungeon shooter or the shared GitHub Pages site. This is a sequence of reviewable work packages, not a feature promise. See [AGENTS.md](AGENTS.md) for exclusive write sets and required gates, and [ART_DIRECTION.md](ART_DIRECTION.md) for the visual contract.

## Baseline to preserve

- Main scene: `scenes/main.tscn`; engine/CI target: Godot 4.4.1 with GL Compatibility; desktop and Web.
- `scripts/game.gd` orchestrates game state and the frame loop: keyboard movement, collision, mouse combat, dash, enemies/A* pathfinding, pickups, waves, upgrades, boss, camera and HUD.
- Dungeon is a 60×40, 32-unit tile grid at (0, 96), with crooked corridors, side rooms and an upper-right throne chamber. Boss spawn is currently triggered by entry to that chamber. The older README's wave-five description is not the actual trigger.
- Art pipeline: `tools/build_atlases.py` generates three transparent PNG sheets; Pages regenerates them before Web export. Keep the current art and gameplay unchanged during mechanical refactors.
- Public build remains at https://m5tuff.github.io/ChatGPT/Asmongold-Roach-Apocalypse/web/ .

## Phase 0 — Parallel development foundation (this preparation)

Deliverables:

- Document ownership lanes, handoffs, test criteria, and art directions.
- Extract low-coupling dungeon layout and atlas visual helpers into `scripts/world/` and `scripts/visuals/`, retaining a single integration owner for `game.gd`.
- Add focused module smoke tests, read-only atlas regeneration/pixel parity checks, and a non-deploying PR/manual validation workflow; preserve the main Pages deployment workflow and public URL.
- Review exact diffs and verify engine import, startup smoke, focused tests and Web export on the integrated branch. Report any unavailable checks and defer deployment until validation/review.

Exit: another agent can take ownership of an existing module without opening or editing the central composition script. Confirm behavior in a real gameplay run before claiming full parity; headless checks alone do not prove this.

## Phase 1 — Characterization and QA

**Owner:** QA (`tests/**`); coordinator implements any approved testability hooks separately.

- Capture interactions and invariants: player spawn, walkable/blocked cells and room connectivity, path choices, sprite regions, wave transitions, damage, scoring, pickups, upgrade effects, boss trigger, win/loss and restart. Record baseline values from code, not recollection.
- Extend reproducible headless tests where feasible; avoid time-dependent animation, shared global RNG and flaky random assertions. Preserve call order and seeds in production code.
- Record visual baseline and manual playthrough checklist (desktop + exported Web build); include screenshots of player movement, multiple enemy types, crowded rooms, throne and UI.
- Track defects found during characterization as separate fixes, not stealth changes inside extractions.

Exit: regression cases are runnable, repeatable and referenced by PRs; known baseline behavior is documented.

## Phase 2 — Isolate rendering and art production

**Parallel owners:** visual integration (`scripts/visuals/**`), art production (`tools/build_atlases.py`, `assets/**`, `ART_DIRECTION.md`), QA (`tests/**`).

- Expand visual helpers only behind stable data interfaces: player animation construction, enemy selection, environment regions and, later, static floor/prop rendering. Keep rendering free from gameplay state mutations.
- Plan a separate generator refactor into independently owned per-atlas sources plus one assembly entry point. The current generator writes every PNG, so separate agents must not edit/deploy player, enemy and environment output files independently until that workflow is split.
- Once the generator supports independent sources, file ownership can be narrowed to player, enemy and environment lanes. Preserve the existing output filenames/dimensions; wire alternate formats or new assets only through explicit integration.
- Replace/rework artwork in discrete PRs against the established style contract: original detailed pixel clusters, stepped light and gradients, clear silhouettes, transparency, alignment, animation/readability at runtime. Start with one atlas and compare in actual gameplay before the rest.

Exit: generated sheets are repeatable, visual review passes and code still reads the expected regions. No gameplay changes hidden inside art work.

## Phase 3 — Extract simulation domains, one boundary at a time

**Coordinator:** sole writer of `scripts/game.gd` during extractions. Assign module ownership only after each integration has landed and passed Phase 1 regressions.

| Candidate | Scope / stable seam | Regression risks to guard against |
| --- | --- | --- |
| World/navigation | Cell conversion, stand checks, spawn sampling and path helpers | Ordered cells, A* settings, coordinate clamping and RNG calls |
| Combat | Projectile updates, contact/hit calculations, movement/dash rules | Damage, timers, update order, mutable dictionaries, removals |
| Progression | Wave/spawn/boss transitions, upgrade effects, pickup/score rules | Wave timing, throne trigger, upgrade caps, win/loss/restart |
| UI | HUD and upgrade card construction/update from state snapshots, callbacks/events to coordinator | CanvasLayer order, input focus, clickable cards and pause |
| Effects | Particles and existing synthesized SFX | Random call order, sound timing, particle limits and Web support |

Prefer small typed helpers and explicit inputs/outputs. Avoid circular dependencies, globals or wholesale rewrites. Preserve frame order: input/movement, throne check, visual/camera updates, shooting, projectiles, enemies, particles, pickups, wave, HUD. Changes to behavior need a separate feature/bugfix PR with updated tests.

Exit: independent file/module lanes with clear APIs, tests and no central file contention except integration. Update AGENTS.md as each boundary becomes real.

## Phase 4 — Content + balance improvements

Only after a stable modular foundation:

- Art lane: complete cohesive player, enemy and environment atlases, effects/UI improvements with user-approved visual references.
- World lane: iteration on rooms, corridor readability and prop placement.
- Gameplay lanes: user-approved enemy variants, balance and progression, upgrade feedback and boss attack improvements.
- QA: playthroughs and performance on desktop/Web, screenshots and acceptance criteria.

These are proposed directions; no unapproved new mechanics or balance changes are implied.

## Phase 5 — Release hygiene

CI/release owner: keep PR checks read-only, only deploy from the existing trusted main workflow, verify Godot version and matching Web templates, and prevent accidental generator overwrites. Consider eliminating CI self-commits only through an explicit reviewed migration. Confirm the shared Pages site and game URL still work after any release change.

Merge in small reviewed increments. Revert only the identified failing commit if a release regression is found; do not overwrite unrelated work. Report the exact commit, CI runs and outstanding manual tests.
