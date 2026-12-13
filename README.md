# Whiteout

**[Play now](https://whiteout-production.up.railway.app/) · [Windows](https://github.com/YoussefZayed/whiteout/releases/latest/download/Whiteout-windows-x86_64.zip) · [Linux](https://github.com/YoussefZayed/whiteout/releases/latest/download/Whiteout-linux-x86_64.zip) · [Intro](https://github.com/YoussefZayed/whiteout/releases/latest/download/Intro.mp4) · [Gameplay video](https://github.com/YoussefZayed/whiteout/releases/latest/download/Gameplay.mp4) · [Field guide](docs/controls.md)**

Lead a pack of arctic wolves down a mountain ahead of an avalanche. Bank into a switchback, duck under fallen timber and fire gusts of wind at the ravens. At a fork, leap for the ridge or slide through the low pass.

[![Running with the pack in the morning sun on First Light](docs/images/first-light.jpg)](https://whiteout-production.up.railway.app/)

## First run

Press **Enter** on **Avalanche Chase**. The first run opens with a short in-engine cinematic. Hold **W** to skip straight into a sprint, or press **Space** to skip to the starting line. The run clock waits for you. Choose **Replay intro** from the main menu to watch it again.

On **First Light**, follow the gold tracks out of the forest. Tap **Space** when the first timber cue turns gold. Look into the next bend, steer with **A** or **D** and keep your speed up. Hold **C** for a look at the avalanche behind you.

| Move | Control |
| --- | --- |
| Sprint, steer, brake | W, A or D, S |
| Aim and carve into a turn | Mouse |
| Look without steering | Hold Alt |
| Cast wind | Hold left click |
| Hop or rebound | Tap Space |
| Leap or wall-run | Hold Space |
| Slide, dive or roll | Shift |
| Dash from trail II | Right click or E |
| Focus or howl | F or Q |
| Pause | Esc |
| Retry or restart | R or Shift + R |

The browser uses WebGL 2. Start with **Auto** or try [Performance](https://whiteout-production.up.railway.app/?quality=performance) on a slower machine. **P** switches between Performance and your previous setting. If you feel a hitch, press **Esc**, then **V**. The pause screen shows the slowest frame and shows its location for delays of 50 ms or longer. [Graphics and troubleshooting](docs/web.md#graphics)

## Three ways to run

* **Avalanche Chase** has five downhill trails. Carry speed through switchbacks, break ice, pick a fork and take on the crowned raven. The later trails add dashes, double jumps and gliding.
* **Pack Hunt** has three open districts. Bring the pack back across Lantern Pass, the fractured ice of Glass Harbor and the rooftops of the Sky Keep.
* **Free run** is a 4.5 km circuit through a day and night. Choose Sky Steps with the right arrow before starting to try eight consecutive landings.

For unrestricted first-person movement, try **Pack Hunt**. In Lantern Pass, hold **W**, vault the first timber and shoot the red ice before landing. Follow the beacons to rescue wolves in any order. Climb the ramp on your right to try one of 24 rooftop jumps. The [field guide](docs/controls.md#pack-hunt) covers quick turns, grappling bells and racing your best time.

## In the game

| The warning howl | Avalanche Chase |
| --- | --- |
| [![A wolf calls to the pack](docs/images/howl.jpg)](https://github.com/YoussefZayed/whiteout/releases/latest/download/Intro.mp4) | ![The pack outrunning the avalanche](docs/images/avalanche.jpg) |
| **Lantern Pass** | **Glass Harbor** |
| ![Vaulting the rail under the lanterns](docs/images/lantern-pass.jpg) | ![Running across moonlit ice between two moored boats](docs/images/glass-harbor.jpg) |
| **Roof gaps** | **Wall run** |
| ![Leaping between gold roof edges](docs/images/roof-gap.jpg) | ![Skimming a wall with one paw braced against the timber](docs/images/wall-run.jpg) |
| **Breaking a seal** | **Personal best** |
| ![A wind shot shatters a barrier under a bridge](docs/images/red-ice.jpg) | ![Following the blue wolf along a recorded run](docs/images/ghost.jpg) |
| **The Sky Keep** | **Borealis** |
| ![The rescued pack under the central arch](docs/images/sky-keep.jpg) | ![Wolves running between ice walls under the aurora](docs/images/borealis.jpg) |
| **First Light** | **WebGL 2 in Chrome** |
| ![Racing a migrating herd through the snow](docs/images/herd.jpg) | ![The starting view in the browser at 1920 by 1080](docs/images/web.jpg) |

These are frames rendered in the game. The desktop shots use scripted controls. The browser shot comes from the live Railway build. The [1080p60 gameplay video](https://github.com/YoussefZayed/whiteout/releases/latest/download/Gameplay.mp4) opens with the cinematic and covers all five trails, a full rescue, rooftop shortcuts and all eight Sky Steps.

## Play offline

Download the [latest release](https://github.com/YoussefZayed/whiteout/releases/latest) and extract the archive. Open **Whiteout.exe** on Windows or run `./Whiteout` inside the extracted Linux folder. Both builds are for x86-64. No engine installation is needed to play. The browser and desktop versions keep separate local saves.

## Run locally

Use **Godot 4.8 stable**. The art, animations and audio are included. Import the project folder in Godot and press F5, or use a terminal.

```sh
godot --headless --import
godot
```

The native build uses Vulkan Forward+. For an OpenGL machine, try `godot --rendering-method gl_compatibility`. The browser edition uses WebGL 2 with its own motion blur and contact shading. Both editions use a keyboard and mouse. Progress is saved locally and is separate for each browser profile and native installation.

With the matching Linux release template, build a standalone executable.

```sh
mkdir -p build
godot --headless --export-release Linux build/Whiteout
./build/Whiteout
```

On Linux, `tools/install.sh` installs the build under Documents/Whiteout and registers a per-user desktop entry for the Whiteout launcher. For Windows, use the Windows export template and `godot --headless --export-release Windows build/Whiteout.exe`. Run `python3 tools/package.py linux` or `python3 tools/package.py windows` to make and verify the corresponding ZIP. With both executables built, omit the platform to package both.

The [web export guide](docs/web.md) covers local serving, Railway and the [frame-time tests](docs/web.md#measuring-frame-times). To render the chaptered film with Godot and FFmpeg, run `tools/movie.sh` on a machine with a graphics display. Set `MOVIE_PROFILE=share` for a smaller download or `MOVIE_INTRO=build/Intro.mp4` to also export the opening on its own.

## Inside the project

| Path | Contents |
| --- | --- |
| [src/prologue.gd](src/prologue.gd) and [tools/prelude.py](tools/prelude.py) | Opening shots, animation cues and stereo score |
| [src/hunt](src/hunt) | Free movement, collision, temples, combat, pack behavior and objectives |
| [src/game.gd](src/game.gd) | Input, camera, progression and the downhill controller |
| [src/course.gd](src/course.gd) and [src/wild.gd](src/wild.gd) | Trail layouts, forks, gaps and the continuous circuit |
| [shaders](shaders) | Fur and gait animation, snow, sky, weather, materials and lens effects |
| [tools](tools) | Art and music generators, scripted runs, checks, captures and export tools |

The optional generators use NumPy, SciPy, Pillow, scikit-image, fast-simplification, trimesh, Numba and FFmpeg. The game itself uses Godot and GDScript.

## Verify a change

Run `tools/verify.sh 60` in Bash with Godot on the path or set `GODOT` to the executable. The suite checks the intro, skip and replay controls, movement, branching routes, checkpoint recovery, combat, Sky Steps, frame pacing, personal-best ghosts and three rescue orders per district. The scripts exercise the game controller without writing to player saves.

```sh
godot --headless --script tools/prologue_checks.gd -- prologue title
godot --headless --script tools/footing.gd
godot --headless -- huntcheck 0 60 reverse
godot --headless -- check 5 60 laps
```

## License

Original code, models, textures, animation and music are available under the [MIT license](LICENSE). See [third-party notices](THIRD_PARTY.txt) and the font licenses for [Cinzel](art/cinzel-license.txt) and [Montserrat](art/montserrat-license.txt).
