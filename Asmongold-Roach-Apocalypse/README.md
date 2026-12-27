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
| E | Rescue a nearby survivor marked in gold |
| Q | Cycle collected weapons |
| 1–4 | Pistol, laser, shotgun, grenade launcher, once collected |
| Click a card or press 1–3 | Choose an upgrade between waves |
| Esc | Pause or resume |
| R | Restart after win/loss |

## The Drowned Bell

The King has stolen the flood bell and sealed it inside his crown. Follow the gold markers to rescue Mira at the gatehouse, Pip on the eastern cistern causeway and Vesper in the northwest chapel. Each gives a permanent bonus for the run. The red marker leads to the throne. Enter whenever you are ready, even before the tenth and final wave. Defeat the King to win.

Walk over weapon drops to equip them. Your other weapons stay in your pack until the run ends. Lasers pierce, shotguns fire a fan of pellets and grenades explode on impact or when their fuse runs out. Walls stop shots and shield enemies from blasts. Ricochet, offered after wave one, adds one bank shot per rank. Thirteen upgrades are available.

## Art

Use Pillow 11.3.0 with `python3 tools/build_hud.py` for the HUD sheet and `python3 tools/build_atlases.py` for the world and character sheets. Run `python3 tools/check_atlases.py` to compare all four with their generators.

## Develop in parallel

Read [AGENTS.md](AGENTS.md) for exclusive file ownership, worktree setup and validation commands, [ART_DIRECTION.md](ART_DIRECTION.md) for atlas contracts, and [ROADMAP.md](ROADMAP.md) for the next modularization and content milestones.
