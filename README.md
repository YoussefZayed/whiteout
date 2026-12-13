# Whiteout

**[Play now](https://whiteout-production.up.railway.app/) · [Windows](https://github.com/YoussefZayed/whiteout/releases/latest/download/Whiteout-windows-x86_64.zip) · [Linux](https://github.com/YoussefZayed/whiteout/releases/latest/download/Whiteout-linux-x86_64.zip) · [Gameplay video · 264 MB](https://github.com/YoussefZayed/whiteout/releases/latest/download/Gameplay.mp4) · [Field guide](docs/controls.md)**

Run as an arctic wolf. Vault a shrine rail, skid under a gate and fire a gust of wind through the ice holding a packmate. Pick your way back over the rooftops, or leave the village and try to outrun an avalanche.

[![Running with the pack in the morning sun on First Light](docs/images/first-light.jpg)](https://whiteout-production.up.railway.app/)

## First run

Use a mouse and keyboard. Pick **Pack Hunt** and start with Lantern Pass. Hold **W**, tap **Space** at the first timber and shoot the red ice as you clear it. Slide under the next beam and turn toward any red beacon. Get close to a freed wolf to set a checkpoint. Bring the whole pack back to the central gate.

For a faster route, climb the ramp on the right at the start. Jump from one gold edge to the next to earn a tailwind and immediately refill your dash. There are 24 of these jumps across the three districts, all possible in either direction. A slide or wall run doubles the damage of a wind shot.

| Move | Control |
| --- | --- |
| Move and aim | WASD and mouse |
| Fire wind | Left click |
| Hop, vault or rebound | Tap Space |
| Leap, climb or wall-run | Hold Space |
| Slide or roll | Shift |
| Carve a corner | Slide, turn, release Shift facing the exit |
| Dash or smash ice | Right click |
| Pull toward a blue bell | E or middle click in districts II and III |
| Quick turn | X |
| Focus or howl | F or Q |
| Map or pause | Tab or Esc |
| Race your best clean run | G |
| Retry or restart | R or Shift + R |

The browser uses WebGL 2. Start with **Auto** or try [Performance](https://whiteout-production.up.railway.app/?quality=performance) on a slower machine. **P** switches between Performance and your previous setting. If you feel a hitch, press **Esc**, then **V**. The pause screen shows the slowest frame and marks its position on the map if it took at least 50 ms. [Graphics and troubleshooting](docs/web.md#graphics)

## Three ways to run

* **Pack Hunt** has three open districts. Bring the pack back across Lantern Pass, the fractured ice of Glass Harbor and the rooftops of the Sky Keep.
* **Avalanche chase** has five downhill trails. Carry speed through switchbacks, break ice, pick a fork and take on the crowned raven. The later trails add dashes, double jumps and gliding.
* **Free run** is a 4.5 km circuit through a day and night. Choose Sky Steps with the right arrow before starting to try eight consecutive landings.

## In the game

| Lantern Pass | Glass Harbor |
| --- | --- |
| ![Vaulting the rail under the lanterns](docs/images/lantern-pass.jpg) | ![Running across moonlit ice between two moored boats](docs/images/glass-harbor.jpg) |
| **Roof gaps** | **Wall run** |
| ![Leaping between gold roof edges](docs/images/roof-gap.jpg) | ![Skimming a wall with one paw braced against the timber](docs/images/wall-run.jpg) |
| **Breaking a seal** | **Personal best** |
| ![A wind shot shatters a barrier under a bridge](docs/images/red-ice.jpg) | ![Following the blue wolf along a recorded run](docs/images/ghost.jpg) |
| **The Sky Keep** | **Borealis** |
| ![The rescued pack under the central arch](docs/images/sky-keep.jpg) | ![Wolves running between ice walls under the aurora](docs/images/borealis.jpg) |
| **First Light** | **WebGL 2 in Chrome** |
| ![Racing a migrating herd through the snow](docs/images/herd.jpg) | ![The starting view in the browser at 1920 by 1080](docs/images/web.jpg) |

These are frames rendered in the game. The desktop shots use scripted controls. The browser shot comes from the live Railway build. The [1080p60 gameplay video](https://github.com/YoussefZayed/whiteout/releases/latest/download/Gameplay.mp4) includes a full rescue, rooftop shortcuts, the crowned raven and all eight Sky Steps.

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

The [web export guide](docs/web.md) covers local serving, Railway and the [frame-time tests](docs/web.md#measuring-frame-times). To render the chaptered film with Godot and FFmpeg, run `tools/movie.sh` on a machine with a graphics display. Set `MOVIE_PROFILE=share` for a smaller download.

## Inside the project

| Path | Contents |
| --- | --- |
| [src/hunt](src/hunt) | Free movement, collision, temples, combat, pack behavior and objectives |
| [src/game.gd](src/game.gd) | Input, camera, progression and the downhill controller |
| [src/course.gd](src/course.gd) and [src/wild.gd](src/wild.gd) | Trail layouts, forks, gaps and the continuous circuit |
| [shaders](shaders) | Fur and gait animation, snow, sky, weather, materials and lens effects |
| [tools](tools) | Art and music generators, scripted runs, checks, captures and export tools |

The optional generators use NumPy, SciPy, Pillow, scikit-image, fast-simplification, trimesh, Numba and FFmpeg. The game itself uses Godot and GDScript.

## Verify a change

Run `tools/verify.sh 60` in Bash with Godot on the path or set `GODOT` to the executable. The suite checks movement, branching routes, checkpoint recovery, combat, Sky Steps, frame pacing, personal-best ghosts and three rescue orders per district. The scripts exercise the game controller without writing to player saves.

```sh
godot --headless --script tools/footing.gd
godot --headless -- huntcheck 0 60 reverse
godot --headless -- check 5 60 laps
```

## License

Original code, models, textures, animation and music are available under the [MIT license](LICENSE). See [third-party notices](THIRD_PARTY.txt) and the font licenses for [Cinzel](art/cinzel-license.txt) and [Montserrat](art/montserrat-license.txt).
