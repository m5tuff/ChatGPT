# Godot Racers

Open project.godot in Godot 4.4.1 and press F5. The Pages build lives at [Sunberry Bay](https://m5tuff.github.io/ChatGPT/GodotRacers/).

Race three rivals or set a solo three-lap record. Use W/S or up/down for throttle and brake, A/D or left/right to steer. The kart follows the course heading. Countersteer to keep your line through bends. Hold Space while steering above 43 km/h to charge a drift, then release after the meter has filled at least a third. Cross a boost strip for immediate acceleration. Esc returns to the menu.

The kart, blue robot and scenery use original 3D meshes generated in GDScript. Sound and camera shake can be toggled in Options.

Run from this directory with Godot 4.4.1 and matching Web templates.

```sh
godot --headless --editor --import
godot --headless --script tests.gd --quit-after 600
godot --headless --quit-after 120
mkdir -p build
godot --headless --export-release Web build/index.html
python3 -m http.server 3001 --directory build
```

Look for "Race checks passed" and check logs for errors. Open http://localhost:3001/ in a WebGL 2 browser.
