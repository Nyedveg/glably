shader_type spatial;
// Column of light over a good item. Opaque with stipple instead of blending, so it shows through
// the slime. Thins out toward the top.
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;

#include "res://shaders/ps1.gdshaderinc"

uniform vec3 light_color : source_color = vec3(1.0, 0.8, 0.28);
/** Share of the pixels that are lit at the bottom. */
uniform float density : hint_range(0.0, 1.0) = 0.6;

void vertex() {
	POSITION = ps1_snap(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), PROJECTION_MATRIX);
}

void fragment() {
	// UV.y is 0 at the top of the sides and 0.5 at their bottom.
	float height = 1.0 - clamp(UV.y * 2.0, 0.0, 1.0);
	float wave = 0.5 + 0.5 * sin(height * 22.0 - TIME * 5.0);
	float coverage = (1.0 - height) * density * (0.6 + 0.4 * wave);
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	const float THRESHOLDS[16] = {
		0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0
	};
	float threshold = (THRESHOLDS[cell.y * 4 + cell.x] + 0.5) / 16.0;
	if (threshold > coverage) {
		discard;
	}
	ALBEDO = mix(light_color, vec3(1.0), 0.25 * wave);
	// See-through pass: stippled things stay out of the depth the outline pass reads.
	ALPHA = 1.0;
}
