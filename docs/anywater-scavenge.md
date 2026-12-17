# AnyWater scavenging report

Issue: #1. Source studied: [apekshik/anywater](https://github.com/apekshik/anywater), default branch, read through the GitHub API on 2026-12-17 (the issue pins commit `1cee9b0`; this report cites files by path, not by commit).

This is a clean-room study. We read the README, the design notes (`dive/README.md`, `REFERENCES.md`, `BUILD.md`, `interactions/README.md`, `NOTICES.md`), the names of data keys and the file layout. We did not copy code, shaders, assets, recorded data or film frames, and no implementation here is derived from theirs. Every "spike" below is written from the public physics and our own `src/` code.

## 1. Scavenging report

AnyWater is "one ocean, three renderers": the same wave study and an orca shot rendered in Three.js, Blender and Unreal Engine. Its useful ideas for us are design ideas, not code:

- **Buoyant camera.** The camera rides a virtual hull. A set of height probes drives heave, pitch and roll, with no visible boat. The live browser version uses 9 probes; the filmed shot uses 91. Their `interactions/` prototype integrates hull heave and pitch with a simple, stated model (175 column sections, five semi-implicit steps per update).
- **Named sea-state profiles.** `profiles.json` holds three named presets (Harbor, Windsea, Squall), each with the same seven keys. Switching a profile changes the whole look in one step.
- **Cascades and a fallback.** The live ocean runs a four-cascade FFT with an analytic fallback. In the film, the far field transitions to 35 analytic waves. We run three cascades (384 m, 72 m, 13.5 m).
- **Surface crossing and dive.** `Dive.html` follows a 12-second descent through the moving surface and looks up at the refracted sky. Its notes use Snell's law and total internal reflection. For water with refractive index 1.333, the sky seen from below fills a cone of about 97° (critical angle about 48.6° from vertical). Caustics are approximated by projecting rays onto a plane below the surface, and absorption is applied per colour channel.
- **Verification.** Their checks are concrete and numeric: a surface transfer check (`verification/surface.json`, reporting max and RMS height error, and a same-foam and same-camera flag), a camera projection check (`verification/camera.json`, reporting max and mean projection error in pixels), reference crops for visual regression, and a motion check on rendered frames.
- **Whitecaps and spray.** Foam is a persistent history channel. Spray is launched only from incoming elevated water: neighbouring launches form sheets until they separate, droplets have gravity, drag and random spread, and returning droplets seed decaying foam. The coupling is one-way (the surface drives spray; spray does not feed back).

Our starting point, from `src/`: `spectrum.src` is a deep-water JONSWAP spectrum with Mitsuyasu spreading and three cascades, with `spectrum(speed, heading, fetch_km, wavelength, automatic)` as its entry point. `foam.src` already provides persistent foam. `main.src` already has wind up/down and heading keys, and `F` toggles foam. We have no camera buoyancy, no underwater view, no spray and no sea-state presets.

## 2. Ranked adopt / adapt / reject table

Ranked by value to machin-ocean divided by cost. "Smallest spike" is the least work that would tell us whether the idea is worth keeping.

| Rank | Idea (AnyWater source) | Decision | Smallest spike |
| --- | --- | --- | --- |
| 1 | Named sea-state profiles (`profiles.json`) | **Adopt** (concept only; names and keys are ours) | Three presets in `main.src` (for example Calm, Sea, Gale) that set `wind`, `heading` and `fetch` through the existing `spectrum(...)` arguments. One key cycles through them. No new shader. |
| 2 | Underwater Snell's-window view (`Dive.html`, `REFERENCES.md`) | **Adapt**, after rank 1 | One fullscreen pass under the waterline: mask the sky to the 48.6° critical-angle cone, and apply a per-channel tint to the rest. Camera is a plain orbit camera placed below the mean surface. No caustics, no entry blur. |
| 3 | Buoyant camera with height probes (`interactions/`, `shot/`) | **Adapt** | Four probes on the orbit-camera footprint, sampling the CPU-side height. Heave, pitch and roll follow a critically damped spring toward the probe result. Toggle with one key. No hull integration. |
| 4 | Verification by numeric transfer and projection checks (`verification/*.json`, `dive/surface_check.py`) | **Adapt** | One numeric check in the existing `test.sh` style: evaluate the spectrum at fixed points and compare against a stored tolerance. Do not add a new test runner. |
| 5 | Analytic far-field fallback (35 analytic waves) | **Adapt**, later | A short sum of sine waves used beyond a set distance, or when the FFT path is off. Checked against one screenshot pair. Only after rank 2 shows we need a far field. |
| 6 | Ballistic spray and foam seeding (`interactions/physics.mjs`, `dive/`) | **Adapt**, later | Droplets launched where the surface slope and height pass a threshold, with gravity and drag, and the result drawn as points. One-way only, as they do. Larger than the others; defer. |
| 7 | Four FFT cascades | **Reject for now** | Our three cascades cover the scales we render. Add a fourth only if rank 5 shows a visible gap. |
| 8 | Full hull integration (175 columns, pressure damping) | **Reject** | Far more physics than the camera needs. Rank 3 captures the useful part. |
| 9 | Recorded wave and spray replay (about 1 GB of baked fields) | **Reject** | Large binary data with unclear reuse rights, and it bypasses the GPU path we are building. |
| 10 | Blender, Unreal and film pipelines, orca model, title cards | **Reject** | Different platforms and assets. Not relevant to a Linux `machin` binary. |
| 11 | Wall-strike and seawall coupling (`Breakwater`) | **Reject for now** | Needs a wall and boat model we do not have. Revisit with spray. |

## 3. Recommended first spike

**Named sea-state profiles (rank 1), scoped to one commit:**

- In `src/main.src`, add a small table of three named presets with `wind`, `heading` and `fetch` values chosen by us (not copied from `profiles.json`).
- Add one key to cycle them. Each change calls the existing `spectrum(...)` path with the preset values.
- Acceptance: `./machin-ocean --shot` renders, `./test.sh` still passes, and each preset produces a visibly different sea in a saved screenshot pair.
- Out of scope: caustics, underwater camera, buoyancy, spray, any shader change.

This is the smallest step, it reuses inputs we already have, and it gives the next spikes (rank 2 and 3) a shared way to set the scene.

## 4. Licence note

- **AnyWater has no top-level LICENSE.** The GitHub API reports no licence for the repository. Under default copyright, the code, shaders, models, films and recorded data are all rights-reserved. We may study them, which this report does, but we must not copy, vendor or adapt them without written permission from the author.
- **`NOTICES.md` lists third-party material with its own terms.** These are separate from the project's status and do not give us rights to the project's own work. Examples: a vendored `sea.js` snapshot with an MIT notice for the upstream Ultra Water and Hash without Sine work; Three.js r180 (MIT); CC0 field recordings and an orca model; reference footage from Pexels, used only as a comparison.
- **Ideas are not licensed material.** The physics we rely on (Snell's law, total internal reflection, the critical angle, GPU caustic projection, JONSWAP-type spectra) comes from public literature. Implementing it ourselves from those sources is fine.
- **Our own licence.** machin-ocean is MIT-licensed and is itself a port of directed-ocean. That port is separate from AnyWater and creates no rights in AnyWater's code.
- **Rule for this work.** Each spike must be written from the physics description and from our own `src/` code. Do not open AnyWater's shader or script files to copy structure, names or constants. If a spike needs their exact values, stop and ask the maintainer first.

This note is a project-level reading of the public files, not legal advice. The maintainer should confirm it before any code from AnyWater is ever reused.
