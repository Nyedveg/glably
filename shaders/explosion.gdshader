shader_type spatial;
// Chunky fireball. Opaque with stipple instead of blending, so it shows through the slime.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/ps1.gdshaderinc"

uniform vec3 hot_color : source_color = vec3(1.0, 0.95, 0.65);
uniform vec3 warm_color : source_color = vec3(1.0, 0.55, 0.16);
uniform vec3 smoke_color : source_color = vec3(0.36, 0.20, 0.22);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
	POSITION = ps1_snap(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), PROJECTION_MATRIX);
}

void fragment() {
	float noise = ps1_hash(floor(local_position.xy * 5.0) + floor(local_position.z * 5.0) * 17.0);
	float heat = clamp(1.2 - progress * 1.5 + (noise - 0.5) * 0.5, 0.0, 1.0);
	ALBEDO = heat > 0.6 ? hot_color : (heat > 0.3 ? warm_color : smoke_color);
	// Ordered 4x4 thresholds: the ball burns away in a pattern.
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	const float THRESHOLDS[16] = {
		0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0
	};
	float threshold = (THRESHOLDS[cell.y * 4 + cell.x] + 0.5) / 16.0;
	if (threshold < smoothstep(0.35, 1.0, progress + (noise - 0.5) * 0.3)) {
		discard;
	}
	// See-through pass: stippled things stay out of the depth the outline pass reads.
	ALPHA = 1.0;
}
