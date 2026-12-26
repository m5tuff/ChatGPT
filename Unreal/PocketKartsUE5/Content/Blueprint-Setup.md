# Blueprint setup guide — Pocket Karts

This guide creates the playable prototype entirely inside Unreal Editor. No C++, Visual Studio, plugins or imported assets are required. Use engine primitive meshes so the project runs with a base UE installation.

## 1. Create the kart Blueprint

1. In Content Browser create folder `PocketKarts/Blueprints`.
2. Create Blueprint Class → **Pawn**, name it `BP_PocketKart`.
3. Add a **Box Collision** component named `KartBody`; make it the root. Set Box Extent roughly X=110, Y=65, Z=30. Enable Simulate Physics, set Mass Override to about 180 kg, Linear Damping 0.3 and Angular Damping 2.5.
4. Add visual components, all attached to KartBody, with collision disabled:
   - Chassis: Static Mesh = Engine/BasicShapes/Cube; relative location (0,0,30), scale (1.7,1.0,0.35).
   - Nose: Cube; location (105,0,26), scale (0.8,0.5,0.2).
   - Rear wing: Cube; location (-105,0,62), scale (0.2,0.95,0.08).
   - Four tires: Cylinder meshes at (±68, ±65, 0), scale (0.32,0.18,0.32), rotate Y=90 degrees. Disable their collision.
5. Add Spring Arm attached to KartBody, Target Arm Length 620, relative location (-30,0,185), relative rotation (-13,0,0), enable Camera Lag. Add Camera to the spring arm.
6. In Class Defaults set Auto Possess Player = Player 0.

## 2. Add driving input

Project Settings → Input → Axis Mappings:
- Throttle: W = +1, S = -1
- Steering: D = +1, A = -1
- Handbrake: Space = +1

In BP_PocketKart Event Graph:
- Add axis event Throttle. Store its Axis Value in float variable `ThrottleInput`.
- Add axis event Steering. Store its Axis Value in `SteerInput`.
- Add axis event Handbrake. Store its Axis Value in `HandbrakeInput`.

On Event Tick:
1. Get KartBody world velocity and forward vector.
2. Add Force: Forward Vector × ThrottleInput × 145000 to KartBody.
3. Get right vector; dot it with velocity to obtain lateral speed. Add Force opposite right vector × lateral speed × (HandbrakeInput > 0.5 ? 1800 : 5200).
4. Get speed in cm/s; map speed 0–950 to steering multiplier 0.18–1.0. Add Torque in Radians around local/world up axis using SteerInput × multiplier × 7800000. Tune torque after first play test.
5. Set KartBody linear damping to 1.8 while handbraking, otherwise 0.3.
6. Rotate the four wheel visual components on Tick based on speed for a simple wheel-spin effect.

For a more stable arcade feel, use Add Force at Location on each axle and clamp top speed. Keep the physics body as the only colliding kart component.

## 3. Create a practice circuit

1. Create Actor Blueprint `BP_PracticeTrack`.
2. Add a Cube Static Mesh component as ground. Set scale (36, 5, 0.2) and place copies for the two long straights at Y=±1550. Add two cross pieces at X=±1850, scale (5,26,0.2), rotate as needed. This makes a simple blockout oval/rectangle; adjust piece positions so the road joins cleanly.
3. Add perimeter barrier cubes just outside the road. Use simple collision.
4. Add a large ground plane underneath (Engine BasicShapes Plane, scale around 100) and give it a dark green material if desired.
5. Place BP_PracticeTrack in the level.

## 4. Set up the level

1. Create a new level named `L_PocketKarts`.
2. Place BP_PracticeTrack and BP_PocketKart in the level. Set kart start location above the track surface.
3. Add a Directional Light, Sky Light and Sky Atmosphere (or use the default level environment). Enable shadows on the Directional Light.
4. Open Project Settings → Maps & Modes and set Editor Startup Map and Game Default Map to `L_PocketKarts`.
5. Press Play. Use W/A/S/D and Space.

## 5. Extend the prototype

Recommended next Blueprint passes:
- Checkpoint actors and lap counter (overlap boxes + integer lap variable).
- Boost pads (overlap → timed force multiplier).
- AI karts (spline-following steering controller).
- Race HUD (Widget Blueprint showing speed, lap and position).
- Start countdown, pause menu, audio and particle effects.

The recipe intentionally starts with engine primitive geometry. Replace it with the project's detailed kart GLB later using the Static Mesh/GLTF import workflow supported by your installed Unreal version.