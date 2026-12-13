# Hosting Whiteout

[Play the browser edition](https://whiteout-production.up.railway.app/)

Whiteout is a single-player game. A static host sends the engine and assets to the player. The browser renders the world, simulates the game and stores local progress. The game uses a keyboard and mouse and needs WebAssembly, WebGL 2 and gzip support through DecompressionStream.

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

The export uses a single-threaded template so it can run on ordinary static hosting without cross-origin isolation. The packager splits the large game and WebAssembly files into 16 MiB pieces, gzips each independently and names them by content hash. The loader restores the original byte streams and MIME types in the browser before Godot starts. Keep the .bin files as opaque binary data. Leave their Content-Encoding header unset. The build checks limits and prints transfer size.

## Publish on Railway

Use a recent Railway CLI that lists `--website` in `railway up --help`. Start with a clean directory dedicated to the site. For a new project, sign in to Railway, extract the release and run the following from the repository root.

```sh
python3 -m zipfile -e build/Whiteout-web.zip build/whiteout-site
cd build/whiteout-site
railway up --new --website --name whiteout --no-gitignore
```

The first command extracts only deployable files. The last command creates the project, serves index.html at the root and prints a public HTTPS URL. To update an existing site, replace the files in the same linked folder with the new zip contents. Clear old hashed chunks before extracting. Check `railway status` and use `railway up --website --no-gitignore` without `--new`.

After deployment, check `railway deployment list --json` for a successful release with `meta.website.runtime` set to `static`. From the repository root, run `python3 tools/web/verify.py` with the public URL as the argument. Then test a jump, mouse capture, pause and resume.

[Railway Websites](https://docs.railway.com/websites) lists the static hosting limits and pricing. A 57 MB build takes roughly 5.7 GB for 100 full cold downloads. Bandwidth and requests for a static Website are unmetered. Account subscriptions, an optional domain and any additional server processes have separate costs.

## Graphics

[Godot's Web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) uses the Compatibility renderer. Ultra draws at the full canvas resolution. A depth-based camera shutter, edge smoothing, local contact shading and a separate color grade are implemented in the shaders. Native Forward+ uses the velocity buffer, including animation, and the engine's ambient occlusion. Look at the [WebGL 2 capture](images/web.jpg) for an example of the browser edition.

A lower resolution preset trades sharpness for speed. Change Graphics under Settings. Reducing Camera motion also reduces the shutter effect. A first visit can take longer while a browser downloads the assets and compiles shaders. A fresh tab after a deployment picks up the new release.
