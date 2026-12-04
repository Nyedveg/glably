shader_type spatial;
// Ghostly things: one colour, stippled instead of blended, brighter at the rim. Opaque, so it shows
// through the slime.
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://shaders/ps1.gdshaderinc"

uniform vec3 color : source_color = vec3(0.62, 0.78, 1.0);
/** Share of the pixels that are drawn. */
uniform float coverage : hint_range(0.0, 1.0) = 0.7;

void vertex() {
	POSITION = ps1_snap(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), PROJECTION_MATRIX);
}

void fragment() {
	const float THRESHOLDS[16] = {
		0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0
	};
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	if ((THRESHOLDS[cell.y * 4 + cell.x] + 0.5) / 16.0 > coverage) {
		discard;
	}
	float rim = step(0.55, 1.0 - abs(dot(NORMAL, VIEW)));
	ALBEDO = mix(color * 0.85, mix(color, vec3(1.0), 0.6), rim);
	// See-through pass: stippled things stay out of the depth the outline pass reads.
	ALPHA = 1.0;
}
