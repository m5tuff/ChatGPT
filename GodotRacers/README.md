# Godot Racers

Open project.godot in Godot 4.8 stable and press F5. The Pages build lives at [Godot Racers](https://m5tuff.github.io/ChatGPT/GodotRacers/).

Press Enter or click to open the 2D menu. Choose Race or Time Trial, then select Sunberry Bay, Castaway Cove, Skyline Circuit, Checkmate Gardens or Copper Canyon. Each track stores a separate best time. The menu uses Lilita One under the SIL Open Font License (type/OFL.txt).

Race three rivals or set a solo three-lap record. Use W/S or up/down for throttle and brake (hold S or Down after stopping to reverse), A/D or left/right to steer. Release steering to hold your current heading. Steer through each bend yourself. Start holding throttle while the countdown shows 2 for a launch boost. Holding from 3 spins the kart in place for half a second at GO. Rivals use the same controls and launch rules, with independent throttle timing. Press Space to skip the opening track tour. Tap Space while driving to hop. Turn and hold Space through landing to drift. Steer into the slide to swing wider or countersteer to narrow it. Release at drift stage I, II or III for 0.9, 1.3 or 1.7 seconds of acceleration. Wall hits retain 92% of speed and turn slightly inward. Kart contact leaves speed and heading unchanged. A wrong-way warning appears if you turn around. Reversing over the line keeps your displayed lap and crossing it again earns no extra credit. Esc pauses the race. Choose Resume or Exit Race.

Drive the orange Godot kart against a bird, fox and turtle. The 2.016 km Sunberry Bay circuit passes the lighthouse, alpine windmills, forest bridge, mountain tunnel, university, freight district and Sunset Drive beachfront. The paved road widens from 14 m to 20 m through the countryside. The campus boulevard spans 22 m with a flowering central reservation. Three openings in the median let you switch sides while racing. The downhill freight spur is scenery only. Best times use a separate record key for the new route. Options controls sound and camera shake. Lobby Lagoon continues through loading while the game renders the grid, driver and both ends of all five camera pans. The Sunberry Bay tour has five three-second shots. Race Carts Ready plays once at its original speed, leaving ambient sound for the remaining time. Start Race plays at its original speed during the two-second orbit, followed by a two-second hold before the countdown. Chromatic Crescendo starts at GO and crossfades over half a second on each lap change. Space skips the tour or orbit.

The white minimap follows the road width and circuit with a gold rim around your driver. Overlapping heads stay on course, with your kart above the leading rival. Time Trial shows only your kart.

Both renderers use ACES tone mapping, ambient occlusion, filtered sun shadows and backlit foliage. Desktop Forward+ adds HDR rendering, SDFGI, screen-space indirect lighting and reflections, and thin volumetric fog. The WebGL build uses a cool ambient fill and approximates bounced light on asphalt with a texture baked from the track scenery. Display output is tone-mapped SDR. Regenerate the road lighting after changing the route or scenery, before reimporting in Godot.

## Castaway Cove

Follow the sand through the water, up the rapids and under the wreck. The water never triggers a reset here. Race has three rivals and four rows of pickups. Time Trial is solo without pickups. Three boost pads are available in both modes.

The Godot 3 course is scaled by 2.2 to accommodate the current grid. One lap is about 1.83 km. The driving surface uses 25 height samples across each of 1,385 cross sections. Local progress keeps the kart on the correct level where the route crosses itself. The gaps use fixed arcs along the racing line.

The converted assets are included. To rebuild with NumPy, SciPy and Pillow, run `python ../RacersArt/beach_track.py /path/to/GodotKart` from this folder using source revision `b3785038`. Reimport in Godot 4.8, then run `godot --headless --script tracks/checks.gd` to test both modes.

## Skyline Circuit and Checkmate Gardens

Skyline Circuit follows the original City racing line through the waterfront gardens, wind farm and glass aquarium. Checkmate Gardens takes the kart across a chessboard and up a banked wall. Both have five camera shots, three rivals in Race and a solo Time Trial.

To regenerate either course from the same GodotKart revision, run `python ../RacersArt/legacy_tracks.py /path/to/GodotKart city` or replace `city` with `chess`. Reimport and run `godot --headless --script tracks/legacy_checks.gd` to test both tracks.

To rebuild just the city scenery, run `python ../RacersArt/skyline.py` from the game directory and reimport in Godot. This generates `tracks/city.glb` and the matching instance transforms in `road/skyline.json` from `road/city.json`.

To rebuild just the garden scenery, run `python ../RacersArt/checkmate.py` from the game directory and reimport in Godot. This writes `tracks/chess.glb` and `road/garden.json` using the existing race line in `road/chess.json`.

## Copper Canyon

This 1.59 km railway circuit climbs 27 m from its lowest point to the ridge. After the mine, the east rim leads through a second climb, a wind farm and a downhill run past the reservoir. Race has five rows of five pickups per lap. After the first train crossing, take the blue left lane for five item boxes in Race or follow the red CUT sign on the right. The two example lines through the bend measure 73 m and 59 m. The left lane stays open in Time Trial and its sign changes to WIDE.

Watch for gold wagons on the climb and rockfalls on the descent. Follow the striped barrels and yellow arrows around the blocked lanes. The ore crusher inside Gold Mine cycles every 3.8 seconds. Time a pass underneath it or stay right for a clear run.

Three ideas from the supplied video transcripts shaped the lap.

- **Landmarks and sight lines.** “How Mario Kart tracks are created” describes drawing the eye toward recognisable scenery. The railway frames the first decision. Seeing it again from the river bridge shows how far you have come.
- **A setting that changes the drive.** “How the Best Mario Kart Tracks Design Themselves” connects theme and layout. The climb bends through a sandstone arch, the road narrows through a mine, and the final turn crosses a timber trestle.
- **Room for different skill levels.** “Kart Racers - Designing Fun for Everyone” informed the fork. The forgiving line offers more space and items. A tighter inside drift saves distance. Rivals use both lines.

Run `python ../RacersArt/canyon.py` with NumPy and SciPy to regenerate `tracks/canyon.glb` and `road/canyon.json` together. The generator samples the main loop and the obstacles together so the guardrails, lane limits and lap coordinates match. Reimport in Godot and run `godot --headless --script tracks/legacy_checks.gd --quit-after 1500` to check both modes, lap progress, the fork and pickup clearance. The pacing check runs three laps in Time Trial with both handling modes. It takes the inside cut at the first fork and holds full throttle from launch. It checks for a three-lap time of 2:30–3:30 from GO to the finish. Drift boosts and item use can shorten the time.

## Import Custom Track

Choose **Race** or **Time Trial**, then **Import Custom Track** next to Back on the track selection screen. Select a local `.blend` or self-contained `.glb` to start a solo test drive. The file stays on your device. Try [the editable example](../RacersArt/CustomTrackExample.blend) for a loop with a ramp, barriers and seven pickups.

- Model at one Blender unit per metre, with **+Z up** and the road heading **+Y** from the world origin **(0, 0, 0)**. Leave room for the kart at the origin.
- Include a visible road mesh. The game builds two-sided collision from visible mesh faces, including walls, ramps and scenery. No separate collision objects, start marker or waypoints are required.
- Place optional Empties named `Item_01`, `Item_02` and so on at road height. Each creates one respawning item box. Number each Empty explicitly. Blender's automatic `.001` suffix does not count.
- Use the race controls, **R** to return to the start, and **Esc** to exit. To refresh after an edit, save and import again. Custom tracks have no AI or lap counting.

The desktop game can run Blender in the background with script auto-execution disabled to evaluate your track. Set `BLENDER_BIN` to the Blender executable if it is outside your PATH. Only open files you trust.

The browser and desktops without Blender read static mesh data directly. Tested with Blender 4.3 and 5.3. Apply modifiers, convert curves to meshes, and realize instances before saving a copy. The direct reader uses the first viewport material colour per mesh. For textures or procedural geometry, export a single GLB with modifiers applied and Empties included. Keep the file and unpacked Blender data under 192 MiB and the scene at or below 500,000 triangles.

Run `godot --headless --script custom/checks.gd` from the project directory to check the example. Append `-- --native` to exercise the desktop import path with Blender installed.

## Race items

Drive through the blue question boxes before the tunnel, on the city approach, on the shopping straight or near the Ferris wheel. The wheel spins for 1.15 seconds. Each racer draws all four prizes in shuffled order before the set refreshes. The last prize cannot immediately repeat. Activating Turbo or starting a Grapple charge frees the slot immediately. Boxes return after 2.5 seconds. Time Trial has no items.

Press **F** to use an item. Space always hops or drifts during racing.

- **Beach ball** — Throw forward. The ball bounces off the road, rails and other karts for ten seconds before it deflates. Look for the yellow stars at each impact.
- **Rockets** — Three shots. Tap F to fire straight. Hold F to track a nearby rival ahead for two uninterrupted seconds, then release to home in. A wall breaks the lock. You keep steering throughout. Each rocket explodes on first contact with no splash damage.
- **Turbo** — Press F for ten seconds of boost.
- **Grapple** — Hold F to wind up, then release. Half a second reaches 40 m and one second reaches 80 m. The hand hits rivals on the way and pulls you forward if it catches a tree, post or wall. A tap or a miss ends with a ground slap that damages nearby rivals without accelerating you.

Stay left for the short road to Sunset Pier or take the wide right fork along the 215 m timber mole past the lighthouse meadow and six angled sailboats. The boardwalk opens after the turn on the beach route. Follow the curve between the Ferris wheel and the concession stands, then merge back onto the street beyond the park. The Sunset Live stage faces the carousel across a fenced audience deck. The stage, lighthouse meadow, concession stalls and industrial harbor behind the hotels are all outside the driving boundaries. You can drive on the sand between routes. Landing in water returns you to the nearest point on the road after half a second. Race between the planters and rides or take the wide outer route. Two bonus boxes flank the wheel. The original street remains open.

Weapon hits halve speed, bring the kart to rest over one second and release control after two seconds. The camera stays upright through the somersault.

The web build keeps the three original lap Ogg files in the game pack (Godot import mode Keep File). When sound is enabled, Web Audio decodes them while the course loads and registers the buffers with the Godot 4.8 sample driver. Before the tour, missing samples fall back to Godot decoding. Replays reuse the buffers. The three stereo buffers use about 222 MiB at 44.1 kHz or 241 MiB at 48 kHz. Tunnel reflections fade at both portals. Music receives 20% of the effects send. Native playback uses Godot reverb and the Godot 4.8 web export uses a shared Web Audio convolver on the sample buses. The web tunnel uses simulated lamp pools on the asphalt and pre-renders its approaches before the tour.

## Web shader warm-up

The Pages build runs `tools/web_shaders.py` after export. This optional step modifies only the exported copy of the exact Godot 4.8 stable single-threaded release module. It skips eager compilation of the four default scene variants per material. Godot still builds every requested specialization at first draw. Both the input and output module hashes are pinned. A different engine build retains its standard compilation behavior. To disable the change, export again and omit the Python step.

During loading the browser draws the real materials, karts, effects, tunnel and both ends of all five flyovers at quarter linear 3D resolution with a 512-pixel sun shadow atlas. The flyovers use the race leaf mesh and material in an instanced batch that follows each stretch of pavement. The opening view renders at the selected graphics quality and normal shadow size before the loading canvas goes away.

Run `python RacersArt/branch_wind.py` after regenerating the island, park, mountain or Gravity Lab trees. It stores two timing offsets in each branch plane’s vertex colors. The canopy shader bends the plane from its stem, independent of the loose leaf particles.

## Rebuild art

The exported assets are checked in. Regeneration is optional. From the repository root, use Python 3.13 with Blender's bpy 5.3.1, numpy, Pillow, DejaVu Sans Bold and ffmpeg installed.

```sh
python RacersArt/road.py
python RacersArt/mountain.py
python RacersArt/alpine.py
python RacersArt/sky.py
python RacersArt/island.py
python RacersArt/landmarks.py
python RacersArt/verge.py
python RacersArt/park.py
python RacersArt/branch_wind.py
python RacersArt/cars.py
python RacersArt/boulevard.py
python RacersArt/coast.py
python RacersArt/road_light.py
python RacersArt/karts.py
python RacersArt/godot_driver.py /tmp/Ion.blend
python RacersArt/bake_ion.py /tmp/Ion.blend /tmp/gear.glb
cp /tmp/gear.glb GodotRacers/karts/gear.glb
python RacersArt/kart_sfx.py
python RacersArt/score.py /path/to/original-mp3s
```

The Godot driver has a separate Blender source in `RacersArt/Godot.blend`. The bake exports `gear.glb` with ambient occlusion on the driver and frame and independent wheel materials, with a one-second steering clip sampled by steering input. The other three GLBs are built by `karts.py`.

The road generator writes the shared path before the island and landmark passes. Reimport changed GLBs and commit their corresponding imported textures and sidecars. Keep the 4.8 Web templates installed alongside any older templates used by other games.

## Validate

Run from this directory with Godot 4.8 stable and matching Web templates.

```sh
godot --headless --editor --import
godot --headless --script tests.gd --quit-after 600
godot --headless --quit-after 120
mkdir -p build
godot --headless --export-release Web build/index.html
python3 tools/web_shaders.py build
python3 -m http.server 3001 --directory build
```

Look for "Race checks passed" and check logs for errors. Open http://localhost:3001/ in a WebGL 2 browser.

### Purrloom Heights

The sixth track is a three-lap climb through a floating textile mill. Its Sunset Loom pendulums use the race clock and share their visible transforms with the impact checks. Stay near the centre through both gates or time an outside pass. The route and meshes are generated together with `python3 ../RacersArt/purr.py` from this folder using NumPy, SciPy, Pillow and embreex 4.4.0.post1. Run `godot --headless --import` afterwards. The checked-in files are sufficient to play.

Run `godot --headless --script tracks/legacy_checks.gd --quit-after 1500` for the menu, flyover, race, time trials, yarn impacts and pacing tests. The full-throttle time window is 150–210 seconds over three laps with either handling setting.
