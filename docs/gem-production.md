# Gem Production Guide

Design a specimen around one observation a player can reproduce. An emerald should read as a clipped rectangle at thumbnail size. A small turn should carry a narrow reflection from one long step to the next. Use that observation to choose the geometry, stage the cuts, and tune the light.

## Establish the silhouette

Pick one reference stone when a photo set contains several cuts. Check the front, three-quarter view, and profile before shading. Read the outline again at 48 by 48 pixels. Fluorite needs eight large triangular faces to describe its double pyramid. Quartz Beer needs a broad golden table with alternating chestnut and straw reflections at the ends.

| Specimen and reference photo | Feature to preserve | In-gallery check |
| --- | --- | --- |
| Kunzite, `kunzite_7.jpg` | Clipped rectangular corners and long pink-violet steps | Rock the long side until adjacent steps trade brightness. |
| Tanzanite, `tanzanite_13.jpg` | Three gently curved sides and a blue interior beneath the triangular table | Turn past one shoulder and follow a pavilion reflection under the table. |
| Cats Eye, `cats eye_5.jpg` | Narrow pale band across a gold-green dome | Hold the stone still and move the key light across the band. |
| Malachite, `malachite_10.jpg` | Green bands wrapping around a pear-shaped base | Rotate the stone to follow one band. Move the light to sweep its reflection across the pattern. |

Kunzite and tanzanite change color with viewing direction. For the cat's-eye specimen, parallel fibers produce the moving band. The catalog name describes the optical effect. [GIA on kunzite](https://www.gia.edu/kunzite-description) · [GIA on tanzanite](https://www.gia.edu/tanzanite-description) · [GIA on cabochon effects](https://www.gia.edu/gia-news-research/optical-effects-phenomenal-cabochons)

## Cut the finished geometry from the rough

Define the final vertices, symmetry, and planes first. Choose an ellipsoid that encloses every vertex. Place a few coarse cuts, then schedule the shoulder, pavilion, and base. Each strike must remove material from the remaining solid and leave the finished vertices intact. Several planes can become active on one strike. Coarse and finished cuts share a budget of **96 planes per specimen**. Record strikes at **30 frames per local film second**. [Cut diagrams](../gems/regular_cuts.gd) · [Rough dimensions and poses](../gems/gem.gd) · [Cutting recipes](../gems/cutting_recipes.gd)

Check polish against a recognizable edge. Open the emerald film with **G** and scrub between **5.93 and 6.53 seconds**. The same 55 planes define the stone across its 6.0-second polish mark. The long lower step should pick up a pale reflection as the lap passes, with the clipped corner still in place. For Quartz Beer, compare the matte face at 5.90 seconds with its polished return at 6.48 seconds.

## Tune material and lighting

Set the three matte tones under the default studio lights. For the polished stone, tune refractive index and absorption separately. Ruby and sapphire share index values but attenuate different wavelengths. Absorption coefficients are art parameters per model unit. Move the key light over a broad face and its narrow bevel. Either can brighten when it catches the softbox. If an edge stays white as the lamp moves, check bevel coverage and the reflected source. [Matte tones](../gems/matte_palette.gd) · [Optical media](../gems/optical_media.gd) · [Ray tracing and bevels](../gems/gem.gdshader)

**Opal.** Keep a continuous surface reflection at the crown and shallow changes of slope at the shoulders. Move the lamp over the stationary stone to inspect its vitreous luster. Reset the lamp and rotate the stone to watch internal color patches change or fade over the milky body. Ordered silica spheres diffract light in precious opal. GIA specimen 34464 is a translucent, vitreous cabochon. Compare the in-game shoulder at 5.60 seconds and the internal color at 9.30 seconds. [Opal light paths](../gems/opal.gdshaderinc) · [Australian Museum](https://australian.museum/learn/minerals/gemstones/opal/) · [GIA specimen 34464](https://www.gia.edu/dam/migrated-assets/docs/doc1/opal-34464.pdf) · [GIA on play-of-color](https://www.gia.edu/gems-gemology-summary-guide-to-phenomenal-gems)

**Aurora Aster.** Eight kite-shaped crown facets extend from a small table to the girdle. The pavilion mirrors sit about 14 degrees off the crown axes. In this fictional material, differently oriented layers select the returned color. Rock one petal through the light and check that a deeper colored reflection travels beneath the surface highlight. [Layer model](../gems/aurora_bands.gdshaderinc) · [Internal return](../gems/aurora_medium.gdshaderinc)

## Inspect the native pixels

Use the Compatibility renderer, orthographic camera, and nearest-neighbor display. The short side is capped at **180 logical pixels in the gallery** and **135 in films**. Check that adjoining facet values separate at that size. On the plinth, inspect the shadow and transmitted caustic as the key light moves. Opaque malachite should cast a shadow with a penumbra. [Display palette](../gems/pixel_palette.gdshaderinc) · [Framing](../exhibit/main.gd) · [Shadow](../staging/caustic.gdshader) · [Caustics](../staging/photon.gdshader)

Add glints last. Place the polish glint on an exposed facet that already reflects light. Pause rotation and watch a full three-second hover cycle. The glint should follow the reflection as its arms extend and fade. [Anchors and timing](../exhibit/glints.gd) · [Pixel coverage](../exhibit/glints.gdshader)

## Register and verify the specimen

Use the same specimen index for geometry, cuts, optics, glints, gallery metadata, and audio. Add a 48-pixel tile to the thumbnail atlas. Register the film duration and local polish time, then align the strikes and chime in its soundtrack. The case seats four stones on each of three rows. When adding a seat, compare the lowest finished vertex with the tread and check that the last landing precedes the cover closing. [Catalog](../exhibit/catalog.gd) · [Atlas](../exhibit/specimens.webp) · [Display case](../staging/showcase.gd) · [Score generator](../audio/make_score.py)

Play the gallery in wide and narrow windows. Drag to inspect thickness, **Shift-drag** to move the key light, and press **R** to reset it. Scrub the individual film across its last cut and polish in both directions. For visual comparisons, record the specimen, pose, lamp position, and local time so someone else can reproduce the view.
