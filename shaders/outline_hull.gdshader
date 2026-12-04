shader_type spatial;
// A one-pixel outline round see-through bodies (slimes), which the screen's outline pass cannot see: the
// back faces pushed out by a pixel on screen, drawn after the body as its next pass. Fades with the
// body's own "fade" (invisibility).
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;

#include "res://shaders/ps1.gdshaderinc"

uniform vec3 outline_color : source_color = vec3(0.05, 0.04, 0.10);
uniform float strength : hint_range(0.0, 1.0) = 0.8;
uniform float pixels : hint_range(0.5, 3.0) = 1.0;
// In the slime's order: instance uniforms are matched by their index, not their name.
instance uniform float glow = 0.0;
instance uniform float fade = 0.0;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec2 outwards = (PROJECTION_MATRIX * vec4(mat3(MODELVIEW_MATRIX) * NORMAL, 0.0)).xy;
	if (length(outwards) > 0.0001) {
		clip.xy += normalize(outwards) * pixels * 2.0 / VIEWPORT_SIZE * clip.w;
	}
	POSITION = ps1_snap(clip, PROJECTION_MATRIX);
}

void fragment() {
	ALBEDO = outline_color;
	ALPHA = strength * (1.0 - clamp(fade * 2.0, 0.0, 1.0));
}
