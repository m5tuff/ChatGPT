# Beach Track Shot Studio

This independent Godot 4.8 project records the starting camera of each Beach Track tour shot. Open the hosted tool at https://m5tuff.github.io/ChatGPT/BeachCamera/ or run the assembled project in Godot.

- Use **Snap to original** or Shift + 1–5 for an unmodified first frame.
- Drag to look, use WASD to fly, E to rise and Q to descend. Hold Shift to speed up or Alt to slow down. Scroll to adjust the vertical field of view. Shift + scroll makes smaller adjustments.
- Press **H** to hide or restore the controls.
- Click a slot under **Lock current** to capture your camera. **View** or 1–5 recalls a slot. Undo the last lock with Ctrl/Cmd + Z. History lasts for this session. Slots use local Godot storage where available.
- **Export shots** includes all five cameras. Save JSON or copy the text before leaving. The 12 transform numbers are the world origin followed by the three Godot basis columns. No camera motion is recorded.

## Regenerate from the game checkout

Import GodotRacers in Godot 4.8 first. Use an empty target directory outside the game.

```sh
python3 prepare.py /tmp/beach-studio godot
godot --headless --path /tmp/beach-studio --editor --import
mkdir -p /tmp/beach-web
godot --headless --path /tmp/beach-studio --export-release Web /tmp/beach-web/index.html
```

The generator samples the game tour at the start of each shot and includes the Beach Track assets in the new project. Web exports require the matching Godot templates.
