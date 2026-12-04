# Shaders and looks

- New spatial shaders `#include "res://shaders/ps1.gdshaderinc"` and snap in `vertex()`:
  `POSITION = ps1_snap(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), PROJECTION_MATRIX);`
- Opaque world meshes use `toon.gdshader` through a material in `resources/materials/` (cel bands: `bands`,
  `band_softness`; lambert times attenuation is banded, so light falloff rings too). No texture files;
  patterns come from `ps1_texel_shade` and hashes.
- **See-through things are stippled, not blended**: discard where `step(ps1_bayer(FRAGCOORD.xy), share)`
  is 0, and end `fragment()` with `ALPHA = 1.0;` so they draw in the see-through pass. A stippled shader
  left in the opaque pass puts every dot into the depth, and the outline pass turns it into dark noise.
- **Steps are dithered, not blended** (2026-12-01): band edges and rims use `ps1_bayer`; a new smooth
  gradient on a surface should usually be dithered the same way.
- **Outlines** (2026-12-01): one screen pass (`outline.gdshader`, drawn by `Ps1Style`) reads depth and the
  normal-roughness buffer. Roughness below 0.5 means "no outline": the toon shader writes 0 where glow is
  0.5 or more. A new opaque shader that should not be outlined writes `ROUGHNESS = 0.0`. Anything
  see-through is invisible to it; slimes get `outline_hull` as their material's next pass.
- **Instance uniforms are matched by index, not name**: a next pass that reads the body's `fade` must
  declare the same instance uniforms in the same order (`glow`, then `fade`), or Godot warns and it reads
  the wrong slot.
- Two surfaces close together flicker under vertex snapping (the coffin's inside 1 cm above its box):
  keep them apart, or give the upper one a higher `depth_layer` (`lies_on`), as patches do.
- `QuadMesh` UV: y is 0 at the top.
- Unshaded effects are still fogged; they glow neon in a plain-sky still but sit in the fog in the real
  map (the haze looked like a solid wall in `show_scene`, right at night).
- The shader globals (`ps1_snap_resolution`, `ps1_affine`, `ps1_texel`) are project settings: an editor
  left open while they changed once stripped the colours of 14 materials on its next save.
- Headless only parses shaders: check every shader change in a window (`tools/shot.sh`).
- Tier colours mean tier, a red background means "not for your class"; nothing else may use them.
- **Animations are shown at 12 poses a second** (`PoseClock`, see CLAUDE.md): a new animated thing gathers
  its frame time and poses only when `PoseClock.advance(delta)` is true; positions, effects and UI stay
  smooth. Do not move the simulation by it: turns and timers that gameplay reads stay in the tick.
- Done 2026-12-01: outlines, dithered bands and rims, the ground items' highlight rim, 12 poses a second
  for everything animated. Not done yet (offered): an outline on what E would use, a palette pass, a dithered fog
  edge, 12 poses a second for anyone else.
- Outlines are dark on dark at night; judge them in daylight (test map) and up close (narrow `fov` in
  `look_from`; there is no PIL to crop pictures).
- Anything a player sees to the horizon belongs in the sky shader, not on a plane (a plane ends; the
  estate's sea moved into `ps1_night_sky`, 2026-12-02). Step its motion (`floor(TIME * 4.0)`).
- A shader for things lying on the ground needs the instance uniform `highlight` like the toon shader's
  (`WorldItem` sets it on every part); the relic skin lacked it, so patterned parts had no rim.
- A directional light with splits shows a line where the finer shadow map ends (near the camera in third
  person); hard shadows cannot blend it away. One orthogonal map here (2026-12-02).
- The slime shader tints by how much slime is in front of the ground: flat shapes need a copy of the material
  with a smaller `full_depth` and more `near_tint`.
