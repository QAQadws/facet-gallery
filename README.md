# Facet Gallery

Facet Gallery is an interactive pixel-art gemstone exhibit built with Godot 4.7.2 and the GL Compatibility renderer. Rotate twelve specimens, move the studio light, and watch each cut take shape in a short, individually scored film. The gallery opens on the ruby. The interface is in Chinese, with English specimen names in the catalog.

This project recreates the gemstone cutting and display sequences from a video by Bilibili creator **timbercyke**. [Watch the original video (BV18YxK6NEPy)](https://www.bilibili.com/video/BV18YxK6NEPy/)

## Run the gallery

Open `project.godot` in the Godot editor and press **F5**, or run these commands from the repository root on a fresh checkout.

```sh
godot --headless --path . --import
godot --path .
```

## Explore

| Control | In the gallery | In a film |
| --- | --- | --- |
| Left-drag | Turn the specimen toward the pointer | Turn the specimen or orbit and tilt the display case |
| Shift + left-drag / R | Move the key light / restore its original position | Same |
| Left / Right | Previous / next specimen | Seek backward / forward one second |
| Home / End | First / last specimen | Beginning / end of the clip |
| Space | Toggle automatic rotation | Pause, resume, or replay at the end |
| G | Open the selected specimen's film | Return to the specimen |

Select the current catalog entry again to restore its viewing angle. In a narrow window, use the catalog button to open the list. The button at the top right plays a separate 9.5-second sequence in which all twelve stones land in the display case.

In a film, drag the timeline to scrub. Press **I** for specimen notes, **H** for playback controls, or **M** to toggle sound. Opening the notes pauses playback. Returning to an unfinished film resumes at its previous position.

## Cutting films

Times are local to each clip. Pause at the polish time to compare the matte and polished versions of the same cut.

| Specimen | Duration (s) | Polish (s) | What to look for |
| --- | ---: | ---: | --- |
| Ruby | 10.0 | 6.0 | Alternating pentagonal and hexagonal faces |
| Emerald | 10.5 | 6.0 | Parallel reflections in the clipped rectangular steps |
| Sapphire | 10.0 | 6.0 | Deep blue reflections beneath the broad crown |
| Fluorite | 9.0 | 5.0 | Eight triangular faces around a square girdle |
| Opal | 10.0 | 5.0 | A neutral reflection crossing the dome above shifting color patches |
| Diamond | 11.0 | 6.0 | Spectral flashes where bright and dark reflections meet |
| Quartz Beer | 10.5 | 6.0 | Amber and chestnut reflections at the ends of the oval |
| Kunzite | 10.5 | 6.0 | Pink and violet bands along the long steps |
| Tanzanite | 11.0 | 6.3 | Blue and violet mirrors beneath a triangular table |
| Cats Eye | 10.0 | 5.6 | A narrow light band that moves across the olive dome |
| Malachite | 10.5 | 5.9 | Green bands that follow the pear-shaped stone as it turns |
| Aurora Aster | 12.0 | 6.6 | Cool and warm colors beneath an eight-pointed star crown |

## Development

For startup checks, code style, and soundtrack generation, see the [contributor guide](AGENTS.md). For cut geometry, optical materials, glints, and visual comparisons, see the [gem production guide](docs/gem-production.md).
