# Pocket Karts — Unreal Engine Blueprint Edition

This is the no-C++ version of Pocket Karts. It uses Unreal Engine's built-in Blueprint visual scripting and engine primitives. **Visual Studio 2022 and a C++ compiler are not required.**

## Open the project
1. Install Unreal Engine 5.4 (or a compatible UE5 release) from the Epic Games Launcher.
2. Open `PocketKartsUE5.uproject`.
3. If Unreal asks to rebuild missing modules, cancel that prompt: this project intentionally has no C++ modules.
4. Open a blank level or create a new level, then follow `Content/Blueprint-Setup.md` to create the Blueprint gameplay assets.
5. Press Play.

## Current state
The repository contains a Blueprint-only Unreal project shell, input mappings, rendering defaults and a detailed in-editor Blueprint build recipe. Unreal's Blueprint assets (`.uasset`) are binary editor-generated files and are not fabricated here. You create them in the editor by following the setup guide.

## Controls
- W / Up: accelerate
- S / Down: reverse
- A / Left: steer
- D / Right: steer
- Space: handbrake

## Project separation
The browser game remains in the repository root. This Unreal project lives in `Unreal/PocketKartsUE5/`.

No C++ source, target files, build.cs files, or external plugins are required.