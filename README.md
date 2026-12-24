<p align="center"><img src="docs/icon.svg" width="112" alt="machin-ocean icon: layered waves"></p>

# machin-ocean

**[Website](https://javimosch.github.io/machin-ocean/)** · [awesome-machin](https://github.com/javimosch/awesome-machin)

![open sea rendered by machin-ocean](docs/img/hero.jpg)

A real-time FFT ocean as a native Linux binary, written in [machin](https://github.com/javimosch/machin) (MFL).

**Inspired by and ported from [directed-ocean](https://github.com/directed-games/directed-ocean) by Directed
Games** ([try the original](https://directedgames.com/packages/directed-ocean/)). This is an independent,
unofficial port under the MIT licence; upstream's water shaders are used unchanged.

**Status: spike.** Open water only: three wave cascades (384 m, 72 m, 13.5 m), persistent foam, orbit camera.

**Not an agent CLI.** This is an interactive demo: it opens a window, and `--shot FILE.png` renders one picture and exits. It has no `guide`, `help-json` or typed errors, so it is outside the [agent-first CLI specs](https://cli-specs.intrane.fr/) that the other machin tools follow (checked 2026-12-19).
Upstream's buoy, barge, spray, island and WebGPU path are not ported.

## Run
Linux x86-64, `machin`, a C compiler, OpenGL 3.3 and the OpenGL and X11 development headers.

```sh
./build.sh                               # fetches raylib 5.0 into vendor/ on first run
./machin-ocean                           # drag to orbit, wheel zoom, arrows: wind speed and direction, F foam
./machin-ocean --wind 20 --shot sea.png  # render one image after 8 simulated seconds
./machin-ocean --help
./test.sh                                # spectrum and foam parity with upstream (needs node)
```
Run from the repo root, or set `OCEAN_SHADERS` to the `src/shaders` folder.

## How it splits
- `src/spectrum.src`, `src/foam.src`: ports of `spectrum.js` and `foam.js`, checked against upstream by `test.sh`
  (values under 0.1 µm, which come from rounding, are treated as zero).
- `src/shaders/`: cut from upstream's `webgl.js` by `tools/extract-shaders.js`.
- `src/ocean_gl.h`: the GPU passes (evolve, inverse FFT, surface, water).
- `src/main.src`: mesh, camera, controls.

Upstream reference commit: `d667dafa296478fa00912642ff32e2e1ddb115b9`.

## Later
Feeding it wind, sun and depth from a point on a planet, for
[worldsmith-machin](https://github.com/javimosch/worldsmith-machin). Upstream's shader has no sun input yet.

## Bake for other engines

`ocean-bake` writes water as data for an engine that does not run these shaders: no window, no GPU, machin and zlib only.
Unlike the demo it is an agent CLI (`guide`, `help-json`, typed errors).

```sh
./bake/build.sh && ./bake/test.sh
./ocean-bake loop --out pond --wind 3 --size 6 --fetch 0.1   # normals.png (a sheet of frames) + water.json
```

The patch tiles in space and loops in time. It uses this repo's wave spectrum on one patch; there is no foam.
