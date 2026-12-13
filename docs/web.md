# Hosting Whiteout

[Play the browser edition](https://whiteout-production.up.railway.app/)

Whiteout is a single-player game. A static host sends the engine and assets to the player. The browser renders the world, simulates the game and stores local progress. The game uses a keyboard and mouse and needs WebAssembly, WebGL 2 and gzip support through DecompressionStream.

The 1.1 opening uses the trail and pack already loaded by Godot. Its 14-second score is part of the download. Neither the introductory movie nor the gameplay video on GitHub is fetched during play.

## Export

Use Godot 4.8 stable and the matching Web release template. Python 3.10 or newer is enough for the packager.

```sh
godot --headless --import
mkdir -p build/web
godot --headless --export-release Web build/web/index.html
python3 tools/web/build.py
python3 -m http.server 8080 --bind 127.0.0.1 --directory build/site
```

Open [the local server](http://127.0.0.1:8080/). Run the following in a second terminal to verify every served file against the build.

```sh
python3 tools/web/verify.py http://127.0.0.1:8080/
```

For a browser-free check, run `node tools/web/check-loader.mjs` with Node 22 or newer after packaging. It runs the loader with a test engine, compares the reconstructed files byte for byte, compiles the WebAssembly module and simulates delayed, interrupted and failed downloads. When a deployment reaches an edge in stages, the loader retries only the missing parts. A short or corrupt transfer gets one fresh attempt before the reload screen.

The export uses a single-threaded template so it can run on ordinary static hosting without cross-origin isolation. The packager splits the large game and WebAssembly files into 16 MiB pieces, gzips each independently and names them by content hash. The loader restores the original byte streams and MIME types in the browser before Godot starts. Keep the .bin files as opaque binary data. Leave their Content-Encoding header unset. The build checks limits and prints transfer size.

## Publish on Railway

Use a recent Railway CLI that lists `--website` in `railway up --help`. Start with a clean directory dedicated to the site. For a new project, sign in to Railway, extract the release and run the following from the repository root.

```sh
python3 -m zipfile -e build/Whiteout-web.zip build/whiteout-site
cd build/whiteout-site
railway up --new --website --name whiteout --no-gitignore
```

The first command extracts only deployable files. The last command creates the project, serves index.html at the root and prints a public HTTPS URL. To update an existing site, replace the files in the same linked folder with the new zip contents. Clear old hashed chunks before extracting. Check `railway status` and use `railway up --website --no-gitignore` without `--new`.

After deployment, check `railway deployment list --json` for a successful release with `meta.website.runtime` set to `static`. From the repository root, run `python3 tools/web/verify.py --rollout` with the public URL as the argument. This allows the new index to reach the edge before requesting the hashed chunks. Then test a jump, mouse capture, pause and resume.

[Railway Websites](https://docs.railway.com/websites) lists the static hosting limits and pricing. This release is about 58 MB, or 5.8 GB for 100 complete cold downloads. At the time of this release, the additional hosting cost for that traffic is **$0**. Static Websites have unmetered requests and bandwidth. An account subscription, an optional domain and any additional server processes have separate costs.

## Graphics

[Godot's Web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) uses the Compatibility renderer. Ultra draws at the full canvas resolution. A depth-based camera shutter, edge smoothing, local contact shading and a separate color grade are implemented in the shaders. Native Forward+ uses the velocity buffer, including animation, and the engine's ambient occlusion. Look at the [WebGL 2 capture](images/web.jpg) for an example of the browser edition.

The site sets a high-DPI canvas. **Settings → Graphics** changes 3D detail and render resolution. The HUD retains its resolution. Reducing **Camera motion** also reduces the shutter effect.

| Launch setting | Web rendering |
| --- | --- |
| [Auto](https://whiteout-production.up.railway.app/?quality=auto) | Default. Starts at up to 3.69 megapixels, which covers 2560 × 1440. Lowers the budget if the frame rate stays below 50 FPS. |
| [Ultra](https://whiteout-production.up.railway.app/?quality=ultra) | Full canvas resolution, contact shading, motion blur, glow and directional shadows. |
| [Balanced](https://whiteout-production.up.railway.app/?quality=balanced) | Up to 91% on each axis and 2.08 megapixels. Retains shadows and a shorter blur filter. |
| [Performance](https://whiteout-production.up.railway.app/?quality=performance) | Up to 72% on each axis and 1.07 megapixels. Disables dynamic shadows and the expensive camera filter. |
| [Low](https://whiteout-production.up.railway.app/?quality=low) | Up to 54% on each axis and 0.56 megapixels. Also reduces particles and distant detail. |

These links override saved quality for this visit. Press **P** to switch quickly to Performance and back. Returning to Auto with P remembers the measured level. Auto ignores one isolated stall per sampling window and tries a higher level only between courses, after a stable run. Choosing Auto in Settings starts a fresh estimate.

### If a run hitches

1. After updating the game, reload once. Wait for the preparation screen to finish. Whiteout downloads the full game up front. Each course is built before the start and remains in memory through the run. Trees, buildings and ice come into view without a network request.
2. If you feel a pause, press **Esc**, then **V**. Capture the pause screen before retrying. It shows the rendering method, window size, current quality, recent FPS and peak frame time. The run summary keeps the worst frame time and the number of frames of at least 50 ms.
3. If a frame took at least 50 ms, a gold line records the time, coordinates or trail distance, action and quality at the worst frame. A gold ring on the Pack Hunt map marks the spot. The action describes what was happening at that moment. The underlying cause can be different.
4. Repeat the same move in [Performance with timing enabled](https://whiteout-production.up.railway.app/?quality=performance&fps). For a useful [issue report](https://github.com/YoussefZayed/whiteout/issues), include the screenshots, browser, OS, graphics hardware if known and whether the hitch repeats after a retry. The game never uploads these measurements.

![A running WebGL 2 session with the optional timing display](images/web-timing.jpg)

## Measuring frame times

Use a desktop Godot build from the project root with a graphics display. The first command renders a complete scripted trip through Glass Harbor. The second forces a series of graphics changes on a running scene in Lantern Pass. Output goes into the selected capture directory. Run each comparison at the same resolution with the same graphics driver and cache state.

```sh
export WHITEOUT_CAPTURE_DIR="$PWD/build/captures"
godot --windowed --resolution 1280x720 --audio-driver Dummy \
  --rendering-method gl_compatibility -- hunt 1 harbor 0,69 play perf preflight webtest quality=performance
godot --windowed --resolution 1280x720 --audio-driver Dummy \
  --rendering-method gl_compatibility -- hunt 0 switch graphicscheck preflight webtest
```

`harbor/frames.csv` records the simulation time, time through the draw call, submitted primitives, draw calls, position and combat counters per frame. `switch/transitions.csv` separates the preset update from the full frame. The captures exercise the native OpenGL compatibility path. Browser scheduling, JavaScript, shader translation, device power limits and display presentation can change the result in WebGL.

During 1.0 development, a live 1080p Chrome sample on an RTX 5090 recorded 393 animation callbacks at 60 FPS across the opening vault, wind shots, slide and quick turn. The longest callback interval was 21 ms. The same session showed a separate 517 ms stall on the first manual graphics switch. That observation prompted the final shader warmup and map changes. Those changes were tested with native graphics, and the published web files were verified by hash. The browser sample predates those changes.

The native cold-cache test at 640 × 360 with Mesa llvmpipe took 1,540 ms on the first switch before warming the unshadowed path. Three trials with that path prepared took 71–75 ms, close to ordinary frames on the same software renderer. This moves some work into the preparation screen. Actual frame times depend on the player's GPU and browser.
