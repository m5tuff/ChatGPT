# Asmongold: Roach Apocalypse

A top-down survival shooter built in **Godot 4** with procedural 2D graphics and GDScript. No downloaded art or audio assets are required.

## Play in the browser

The Web build is published through GitHub Pages:
https://m5tuff.github.io/ChatGPT/Asmongold-Roach-Apocalypse/web/

## Run it locally

1. Install [Godot 4](https://godotengine.org/download/).
2. Open **Import** in Godot and select this folder's `project.godot`.
3. Press **F5** to run the project.

## Controls

| Input | Action |
|---|---|
| WASD / Arrow keys | Move through rooms and corridors |
| Mouse | Aim |
| Left mouse button | Shoot |
| Space | Dash (while moving) |
| Click an upgrade card | Choose an upgrade |
| Esc | Pause / close upgrade screen |
| R | Restart after win/loss |

## Gameplay

Explore a compact five-room complex connected by narrow corridors. Roaches spawn in distant rooms and use grid pathfinding to chase you through the hallways. Clear increasingly dense waves, collect health and rapid-fire drops, and choose one of three clickable upgrades between waves. Entering the upper-right throne room triggers the Roach King encounter with a radial minion-summoning attack.

## Features

- Five connected rooms with corridors, solid walls and player collision
- A* grid navigation for roaches through the floor plan
- Procedurally generated AnimatedSprite2D player with looping walk and idle animations
- Mouse-aimed projectile combat, dash invulnerability and synthesized sound effects
- Nine upgrade types, with three randomized clickable button choices each break
- Health/rapid-fire pickups, giant boss health bar, particles and screen shake

Made for Godot 4; no external assets or runtime downloads.

## Develop in parallel

Read [AGENTS.md](AGENTS.md) for exclusive file ownership, worktree setup and validation commands, [ART_DIRECTION.md](ART_DIRECTION.md) for atlas contracts, and [ROADMAP.md](ROADMAP.md) for the next modularization and content milestones.
