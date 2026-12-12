# Whiteout

Run as an arctic wolf. Cut across a forest, break out onto a sunlit ridge and drop into a migrating herd with the avalanche at your heels.

## Start

Run the included Whiteout launcher. The game is a standalone Linux x86-64 release for a Vulkan graphics driver, keyboard and mouse. It runs offline.

* **New run** starts the five-trail campaign. Hold **W**. At the first fallen pine, tap **Space** as the cue turns gold. For the faster route, carve left earlier and hold Space against the glowing seam. Let go to kick back over the trail.
* **Free run** puts every movement skill on a continuous 4.5 km circuit. Chase your longest clean stretch through a full day and night. A missed leap costs speed, resets the streak and lets you keep running. The trees across the trail change between laps. There is no required combat, finish menu or unlock requirement.
* **Sky Steps** is a jump challenge inside Free run. Before starting, press the right arrow once or scroll down to select it. Touch down on all eight ice floes. Each landing fills a diamond and adds a note to the sequence. Skipping a floe or getting lifted by the wind leaves that diamond empty. Your best count appears in the pause menu.
* **Choose trail** shows your unlocked courses, times, scores and stars. The campaign introduces dash on II, double jump on III and glide on IV. Break the storm crown in the final stretch of V.

## Controls

| Input | Action |
| --- | --- |
| W / S | Sprint or brake. Releasing W slows you to a jog. |
| Left / right arrow or mouse wheel before Free run | Choose among The Hollow, Sky Steps, Sunbreak, Moon Pass and Afterglow. |
| Mouse | Turn your head, steer and aim. Hold Alt to look independently. Turn off mouse steering in Settings to use it only for aim. |
| A / D | Carve left or right. Turn in early to carry speed through a bend. |
| Space | Tap for a short hop, hold for a longer leap. Jump from a snowbank for an inward kick. |
| Hold Space at a gold seam | Wall-run. Release to kick off, steer away to dismount or press Shift to drop. |
| Space on landing | Rebound. You can press a fraction of a second before touching down. |
| Shift or Ctrl | Slide under a trunk, dive out of a glide or compress a hard landing. Jump from a short slide for extra distance. |
| Left mouse | Hold to cast wind at a raven or red-fissured ice. A gold sight indicates a target. Move out of the red strike area or interrupt the raven. |
| Right mouse or E | Dash through a blue ice curtain or extend your jump from trail II. |
| Space again | From III, tap a second time near the top of your leap. |
| Hold Space in the air | From IV, glide on the way down. Aim for a side shelf and skim its snow cap for a fresh leap and dash. |
| F or mouse side button | Spend spirit to slow time while you steer or aim. |
| Q | At full spirit, howl for three seconds of speed and protection. |
| C / H | Look behind you or cycle between Adaptive, Clear and Full displays. |
| R / Shift + R | Retry the checkpoint or restart the trail. Either returns Free run to your chosen start. |
| Esc / F11 | Pause or switch fullscreen. |

## Find your line

On Sky Steps, tap Space as the cue turns gold for the first four jumps. Hold Space for the long fifth gap and press Shift to dive onto the ice. The right wall offers another way across. Finish with three more leaps. Hold W through the last landing to run straight into the ice cave and start the next lap.

The pack shows possible routes. At a fork, a gold trail climbs toward the higher leap. The other side dips under a trunk. A clean high line gives more speed. In the open, follow glowing prints over a snow lip to catch an updraft. Remain in the airborne stream of gold to refill your dash.

Lean into bends, skim past trunks, link jumps and land cleanly. At high flow the stride quickens, the music builds and the instruments fade away. You can still steer through the suspended moment above a ridge. Shift dives early. Free run leaves slow motion to you.

Chain actions within 4.45 seconds for a multiplier up to 3×. Impacts cost speed, spirit, flow and avalanche clearance. One star is for finishing, two for finishing without retries, and three for doing both while averaging over 122.4 km/h. Trail assist softens turns, helps aim, saves missed gaps and slows the avalanche. It caps campaign awards at one star.

Checkpoints last for the current run. Progress, best scores and preferences are saved locally under `user://pack.cfg`, normally `~/.local/share/godot/app_userdata/Whiteout/pack.cfg`. Settings let you change camera motion, aiming sensitivity, HUD visibility, mouse steering, audio and rendering quality. Ultra uses native resolution. Balanced and Performance use Godot spatial FSR upscaling.

## Build and test

Use Godot 4.8 stable and its matching Linux release export template. Run the following from the project root.

```sh
godot --headless --import
mkdir -p build
godot --headless --export-release Linux build/Whiteout
tools/install.sh
```

The export embeds game data in a single executable. The installer places it beside a small launcher in Documents. A per-user desktop entry handles only the exact Whiteout launcher header. It leaves the system handler for executable files alone.

Run `godot --headless -- trial 0 60` to compare a scripted run with holding sprint alone. Run `godot --headless -- check 0 60` for movement, fork and checkpoint checks. Use `godot --headless -- check 5 60 laps` to test three consecutive Free run laps and all eight Sky Steps landings. The first number is the zero-based trail, with 5 for Free run. The second is the simulation rate. `tools/verify.sh 60` runs the full suite. Set `GODOT` to the executable path if needed. Test input is available only in debug builds and leaves player saves unchanged.

`Gameplay.mp4` is a 60 fps recording with scripted controls and cuts between trails. Use `tools/movie.sh` with a graphical display, Godot and FFmpeg to capture those sections, add chapters and check the resulting video. To capture only the jump challenge, run `godot --windowed --fixed-fps 60 --write-movie build/jumps.avi -- reel steps-only`.

Art and sound data are included. The optional Python generators under `tools/` use NumPy, SciPy, Pillow, scikit-image, fast-simplification, trimesh, Numba and FFmpeg. The renderer uses Forward+ Vulkan, cascaded shadows, GPU skinning, atmospheric scattering approximations, ambient occlusion, depth-aware focus and motion-vector blur. There is no DLSS or hardware ray tracing.

The characters, courses, effects and score were created for Whiteout. See THIRD_PARTY.txt and the Cinzel and Montserrat license files for notices.
