shader_type spatial;
// A curtain of haze, like the green one round a haunted room: stippled instead of blended, thick at
// the bottom and thinning upwards, with slow drifting patches. Meant for quads, UV.y 0 at the top.
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://shaders/ps1.gdshaderinc"

uniform vec3 color : source_color = vec3(0.28, 0.8, 0.38);
/** Share of the pixels drawn at the bottom. */
uniform float coverage : hint_range(0.0, 1.0) = 0.38;
/** How fast the patches drift, in metres a second, and how large they are. */
uniform float drift = 0.6;
uniform float patch_size = 3.0;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = ps1_snap(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), PROJECTION_MATRIX);
}

float smooth_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	float a = ps1_hash(cell);
	float b = ps1_hash(cell + vec2(1.0, 0.0));
	float c = ps1_hash(cell + vec2(0.0, 1.0));
	float d = ps1_hash(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, part.x), mix(c, d, part.x), part.y);
}

void fragment() {
	const float THRESHOLDS[16] = {
		0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0
	};
	vec2 along = vec2(world_position.x + world_position.z, world_position.y * 1.6) / patch_size;
	float patches = smooth_noise(along + vec2(TIME * drift / patch_size, -TIME * 0.15));
	float thickness = coverage * pow(UV.y, 2.2) * (0.3 + 0.9 * patches);
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	if ((THRESHOLDS[cell.y * 4 + cell.x] + 0.5) / 16.0 > thickness) {
		discard;
	}
	ALBEDO = mix(color * 0.7, color, patches);
	// See-through pass: stippled things stay out of the depth the outline pass reads.
	ALPHA = 1.0;
}
