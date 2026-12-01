# Repository Guidelines

## Project structure

The gallery, cutting films, and display-case sequence share the entry scene `exhibit/main.tscn`.

- `exhibit/` owns input, playback, glints, and the gallery UI. `catalog.gd` records clip durations and polish times. `specimens.webp` is the runtime thumbnail atlas.
- `gems/` defines finished cuts, cutting sequences, optical media, and shaders. Change `regular_cuts.gd` for geometry and `gem.gdshader` for light transport.
- `staging/` contains the stepped display case, shadow receivers, and caustics.
- `audio/` contains the player, the per-clip Ogg tracks, and their synthesis script.

## Local development

Use Godot 4.7.2 with the GL Compatibility renderer. Run commands from the repository root.

| Command | Purpose |
| --- | --- |
| `godot --headless --path . --import` | Import resources on a fresh checkout. |
| `godot --path .` | Open the gallery. |
| `godot --headless --path . --quit-after 5` | Smoke-test startup. Check the output for script and resource errors. |
| `python audio/make_score.py` | Regenerate the soundtracks using NumPy and FFmpeg. |

## Style and verification

Use UTF-8 and LF, tabs for GDScript, and four spaces for Python. Use `snake_case` for scripts, functions, and variables, a leading underscore for internal helpers, and `UPPER_SNAKE_CASE` for constants. Run `git diff --check` before committing. Keep tracked Godot UID and import sidecars alongside their resources.

Check visual changes in the running gallery at the same camera angle and local timestamp. For example, scrub across the emerald's polish at 6.0 seconds and look for a continuous outline. For input changes, try dragging a specimen and Shift-dragging the light in both wide and narrow windows. Press R to reset the light.

## Commits and pull requests

Write English commit subjects in the form `type(scope): imperative summary`, such as `fix(optics): preserve the opal shoulder reflections`. Keep each commit focused. Include the runtime assets it needs. Keep captured screenshots, rendered movies, and local caches out of Git.

Describe the visible change and verification steps in a pull request. Identify the specimen and film timestamp in any attached screenshot or clip.
