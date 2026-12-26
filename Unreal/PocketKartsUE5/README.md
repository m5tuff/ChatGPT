# Pocket Karts — Unreal Engine 5

A native Unreal Engine C++ project, kept separate from the browser game.

## Open
1. Install Unreal Engine 5.4 (or change EngineAssociation in the project descriptor to your installed UE5 version).
2. Open PocketKartsUE5.uproject.
3. Allow Unreal to generate project files and compile the C++ module.
4. Press Play.

## Controls
- W: accelerate
- S: reverse
- A / D: steer
- Space: handbrake

## Prototype scope
- Physics-driven arcade kart pawn with spring-arm chase camera.
- Runtime-generated oval practice circuit and barriers.
- Basic wheel visuals and speed-sensitive steering.
- No external marketplace assets or plugins required.

## Next production passes
- Import the exported Pocket Karts GLB and create proper Unreal materials.
- Build a spline-based track with banking, checkpoints, lap timing and boost pads.
- Add AI racers, race HUD, audio, particles, menus, save data and packaged builds.

Only source and configuration files are committed. Unreal-generated Binaries, Intermediate and Saved folders are local build outputs.