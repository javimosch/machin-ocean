# AnyWater scavenging report

Tracking issue: #1

Source studied: [apekshik/anywater](https://github.com/apekshik/anywater) at commit `1cee9b08e3442ab40cca994e403ec5f08f35542e` (default branch, checked 2026-12-17).

This is a clean-room study. The files were read to understand their design. No code, shader, asset, recorded data or wording was copied into this report or into the repository. Every idea below is restated in our own terms, and every "smallest spike" is meant to be written from scratch.

## 1. Scavenging report

AnyWater is a set of wave studies that render one shared ocean in Three.js, Blender and Unreal Engine. Its parts relevant to us are:

- **Sea-state presets.** A small JSON file defines three named states (Harbor, Windsea, Squall). Each state is a set of scalar multipliers (swell, chop, foam, spray, ripples and so on) applied to one shared wave model. The presets are a tuning surface, not separate simulations.
- **Four-cascade wave model with an analytic fallback.** The live ocean runs a GPU spectral simulation in four cascades, one per wavelength band. The fine band contributes only slopes. Beyond a distance threshold the far field switches to a fixed set of about 35 analytic waves, so the sea looks continuous at range.
- **Buoyant camera.** The camera does not float on a single height sample. The shot uses a hull-like rig: a set of sample points across the hull reads the surface height, and a small generalised-coordinate model (heave, pitch, roll) with damping integrates the resulting buoyancy force. The live browser camera uses a smaller probe set. A separate 2D interaction prototype does the same thing for a workboat, with one-way coupling from the surface to the hull.
- **Surface crossing and dive.** The camera's depth is computed against the displaced surface (not the mean level). The shot has one defined crossing point, and the depth track is logged per frame and checked for a single sign change. Underwater, the view uses refraction-based sky windows and a projected light field. The dive is a deliberate cut between two simulations, not a seamless transition.
- **Verification.** The project does not rely on eyeballing alone. It has:
  - a height-transfer check that compares sampled surface heights between renderers (`verification/surface.json` reports a max error of 1.4–1.8 cm and an RMS of 0.8–1.0 cm across three channels);
  - a camera check that projects known points and compares them with logged projections (max error about 0.001 px over 40,917 samples);
  - fixed reference crops of the surface, scored with structure-based metrics (blurred-layout correlation, local contrast, detail ratio, and a "foam relief" ratio on bright ridges) instead of pixel-identical comparison;
  - a rule that a camera or sea-state change needs a control render beside the new one before review.
- **Whitecap and spray.** Breaking crests are detected from local height and horizontal velocity. A breaker "power" term gates how many droplets are launched. Droplets move ballistically with per-droplet drag and gravity. A fraction of droplets that land on the surface leave short-lived foam trails. Bubble packets sit beneath the crest and rise on their own timescales.

Our starting point is [machin-ocean](../README.md): a native open-water FFT ocean with three wave cascades (384 m, 72 m, 13.5 m), persistent foam and an orbit camera. Its CLI already takes `--wind`, `--fetch`, `--wavelength`, `--heading` and `--shot`. It has no buoy, barge, spray, island or sea-state presets.

## 2. Ranked adopt / adapt / reject table

Ranked by value to machin-ocean per unit of effort. The "smallest spike" is the least work that would show whether the idea works here.

| Rank | Idea (AnyWater topic) | Decision | Why | Smallest spike |
| --- | --- | --- | --- | --- |
| 1 | Named sea-state presets (sea-state profiles) | **Adopt** | Cheap, reuses existing `--wind` and `--fetch` flags, and gives users a stable vocabulary. | Add a `--sea harbor\|windsea\|squall` flag that sets wind speed, fetch and a swell scalar in one table. Keep explicit `--wind` and `--fetch` overriding the preset. Render `--shot` for each preset and confirm the three images differ. |
| 2 | Structure-based shot verification (verification) | **Adopt** | Gives a regression gate that tolerates renderer noise. Pixel-equality would be brittle for a real-time ocean. | Commit one reference `--shot` PNG and a small checker that computes blurred-layout correlation against it, with a stated threshold. Run it from `test.sh`. |
| 3 | Cascade fallback: fourth fine band, far-field analytic waves (four cascades + analytic fallback) | **Adapt** | The fine band and far-field fallback fix aliasing and shimmer at range. We have three cascades, so we would add the fallback first, not a fourth FFT pass. | Blend the outermost cascade to a fixed analytic sum of a few sines beyond a set distance. Measure shimmer by comparing two frames at distance. Do not add a cascade yet. |
| 4 | Buoyant camera (buoyant camera) | **Adapt** | Makes the orbit camera feel like it sits on water. Our camera is free, so the change is a mode, not a rewrite. | Add a heave-only camera mode: sample surface height at one point under the camera, low-pass it, and offset the camera by that value. Keep pitch and roll for a later spike. |
| 5 | Whitecap and spray from breaking crests (whitecap/spray) | **Adapt** | Visually high-value. Our open-water look lacks it. Spray is the upstream feature we have not ported. | Spawn droplets where the surface slope exceeds a threshold, with simple drag and gravity. Cap the count and expire droplets after a fixed lifetime. No foam trails in the first spike. |
| 6 | Surface crossing and dive (surface crossing/dive) | **Adapt, later** | Needs an underwater view path we do not have. | Only a test: compare camera height with surface height at the camera's position, and log the sign change. No underwater rendering yet. |
| 7 | Full hull with distributed buoyancy and one-way wall coupling | **Reject for now** | Needs a physics model far beyond a spike. The buoyant-camera spike covers the need. | None. Revisit only if we add boats. |
| 8 | Caustics and refraction-projected light | **Reject for now** | Costly, and needs a separate light pass. Not on our path. | None. |
| 9 | Multi-renderer pipeline (Blender, Unreal, film packaging, MDD caches) | **Reject** | Tied to their tools and assets. Out of scope for a single native binary. | None. |
| 10 | Vendored Ultra Water shader and reused third-party shaders | **Reject** | Copying shader code is outside a clean-room study, and the licence picture is unclear (section 4). | None. We keep working from the upstream directed-ocean shaders we already use, under their MIT terms. |

## 3. Recommended first spike (one only)

**Named sea-state presets behind a single `--sea` flag, checked by a structure-based shot comparison.**

Scope, kept tight:

1. Add `--sea harbor|windsea|squall` in the CLI. Use a small table in one source file to set the wind speed, fetch and swell scalar that already feed the spectrum. Explicit `--wind` and `--fetch` still override the preset.
2. Render `--shot` once per preset at a fixed time and size. Confirm the three images are distinct and that each matches its preset's expected look by eye, and write the three values in the source comment.
3. Keep the preset values our own. Do not reuse AnyWater's preset values. Their names are generic, and the numbers are theirs to tune.

Out of scope for this spike: any change to the spectrum code, the cascades, the camera, spray, or a verification checker. Those are later spikes that depend on this one.

Success test: `./machin-ocean --sea windsea --shot a.png` and the other two presets produce three visibly different images, and explicit `--wind` overrides the preset. Nothing else in the render path changes.

## 4. Licence note

**Update, 2026-12-29:** AnyWater now has a top-level MIT licence (seen at commit `071bc0677d5ba1b7ea256d70b07f2433492bf678`, dated 2026-12-21). Its own code and documentation may be reused with the copyright and permission notice kept. Third-party code, models, recordings and logos there keep their own terms. The points below describe the commit studied, which is older. Nothing was copied either way.

- **AnyWater has no top-level LICENSE file.** The repository's licence field is empty on GitHub, and the file tree has no LICENSE. Under default copyright law, the author keeps all rights. This report does not treat any AnyWater material as open-licensed.
- **Third-party material inside AnyWater is separately licensed.** Its NOTICES file names a shader lineage from Ultra Water (an MIT notice is embedded in the pages) and Hash without Sine by Dave Hoskins, an embedded Three.js r180 under MIT, and a set of assets that are not distributed. We have not verified the licence terms of the Hash without Sine code. Those third-party licences apply to that material only. They do not cover AnyWater's own code, which has no licence.
- **We did not copy anything.** We read the README, documentation, profile file and selected source headers through the GitHub API. We wrote this report and the spike plan from our own notes. We did not copy code, shaders, textures, audio, recordings, the orca model, the preset values or any data file.
- **machin-ocean is MIT** (see [LICENSE](../LICENSE)). The upstream directed-ocean code we port is also MIT. Nothing in this report changes that.
- **Ideas are not licensed.** Concepts such as named presets, structure-based image checks and a heave-only buoyant camera are general techniques. The restrictions above apply to AnyWater's expression of them, not to the ideas.
- **Before any spike that goes beyond these ideas,** re-check this note. In particular, a spike that copies a specific AnyWater file, value set or shader would need a licence answer first.

## 5. Sources consulted

Read through the GitHub API at the commit above. Recorded by file path and purpose only. No content is reproduced.

- `README.md`: project scope, the three renderers, the live-ocean cascade and fallback description, verification overview.
- `profiles.json`: the three named sea-state presets and their scalar fields (names and fields only).
- `REFERENCES.md`, `dive/README.md`, `interactions/README.md`: optics, dive and prototype descriptions, and the verification procedure.
- `NOTICES.md`: third-party attributions and asset provenance.
- `verification/surface.json`, `verification/camera.json`: reported verification figures.
- `verification/crests/README.md`, `dive/surface_check.py`: the reference-crop and structure-metric approach.
- `interactions/physics.mjs`: the description of the hull, the wall and the spray and foam model.
- `shot/ride.py`: the buoyancy model description.
- `web/vendor/sea.js`, `web/fft.js`, `web/crests.js`: the cascade and sea-model descriptions. Read for structure only.
- `film/encounter/whitewater.js`: the breaker and bubble packet description.

Repo-side: machin-ocean `README.md`, `LICENSE`, and the CLI definition in `src/main.src`.

## 6. Notes for reviewers

- The analysis of AnyWater is from the default branch as of 2026-12-17. Upstream may change.
- Repo-side assumptions come from machin-ocean's README and its CLI definition in `src/main.src`. Each spike must confirm its assumptions against the code before it is built.
- This PR adds this report only. It changes no source code, build file or other document.
