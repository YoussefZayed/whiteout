# Whiteout

**[Play in your browser](https://whiteout-production.up.railway.app/) · [Controls and routes](docs/controls.md) · [Build for the web](docs/web.md)**

Run as an arctic wolf. Vault a shrine rail, skid under a gate and fire a gust of wind through the ice holding a packmate. Pick your way back over the rooftops, or leave the village and try to outrun an avalanche.

[![Running with the pack in the morning sun on First Light](docs/images/first-light.jpg)](https://whiteout-production.up.railway.app/)

## First run

Choose **Pack Hunt**. Walk, sprint, turn and shoot in any direction. Follow a red beacon and shoot the ice. Reach the freed wolf to set a checkpoint. When everyone is with you, return to the central gate. A detour along a roof can put you above a fight. A well-timed slide gives your next shots double damage.

| Move | Control |
| --- | --- |
| Move and aim | WASD and mouse |
| Fire wind | Left click |
| Hop, vault or rebound | Tap Space |
| Leap, climb or wall-run | Hold Space |
| Slide or roll | Shift |
| Dash or smash ice | Right click |
| Focus or howl | F or Q |
| Map or pause | Tab or Esc |

## Three ways to run

* **Pack Hunt** has three open districts. Bring the pack back across Lantern Pass, the fractured ice of Glass Harbor and the rooftops of the Sky Keep.
* **Avalanche chase** has five downhill trails. Carry speed through switchbacks, break ice, pick a fork and take on the crowned raven. The later trails add dashes, double jumps and gliding.
* **Free run** is a 4.5 km circuit through a day and night. Choose Sky Steps with the right arrow before starting to try eight consecutive landings.

## In the game

| Lantern Pass | Glass Harbor |
| --- | --- |
| ![A cast of wind on the way through the gate](docs/images/lantern-pass.jpg) | ![Jumping through moonlight under the aurora](docs/images/glass-harbor.jpg) |
| **The Sky Keep** | **Borealis** |
| ![The rescued pack under the central arch](docs/images/sky-keep.jpg) | ![Wolves running between ice walls under the aurora](docs/images/borealis.jpg) |
| **First Light** | **WebGL 2 in Chrome** |
| ![Racing a migrating herd through the snow](docs/images/herd.jpg) | ![The starting view in the browser at 1920 by 1080](docs/images/web.jpg) |

These are frames rendered in the game. The desktop shots use scripted controls. The browser shot comes from the live Railway build.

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

On Linux, `tools/install.sh` installs the build under Documents/Whiteout and registers a per-user desktop entry for the Whiteout launcher. The [web export guide](docs/web.md) covers local serving and Railway.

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

Run `tools/verify.sh 60` in Bash with Godot on the path or set `GODOT` to the executable. The suite checks movement, branching routes, checkpoint recovery, combat, Sky Steps and multiple rescue orders. The scripts exercise the game controller without writing to player saves.

```sh
godot --headless --script tools/footing.gd
godot --headless -- huntcheck 0 60 reverse
godot --headless -- check 5 60 laps
```

## License

Original code, models, textures, animation and music are available under the [MIT license](LICENSE). See [third-party notices](THIRD_PARTY.txt) and the font licenses for [Cinzel](art/cinzel-license.txt) and [Montserrat](art/montserrat-license.txt).
