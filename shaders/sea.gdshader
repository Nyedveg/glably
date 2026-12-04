shader_type spatial;
// The sea round the Undying Beach's islands, on a subdivided plane: opaque (nothing under it is drawn),
// glowing turquoise from below, a slow swell of its vertices shown at 12 poses a second, crests in
// dithered steps and glints that blink. Not outlined; fogged like everything.
render_mode unshaded, shadows_disabled;

#include "res://shaders/ps1.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.02, 0.3, 0.34);
uniform vec3 crest_color : source_color = vec3(0.14, 0.66, 0.64);
uniform vec3 glint_color : source_color = vec3(0.75, 1.0, 0.95);
/** Height of the swell (m), the length of its waves (m) and how many pass a second. */
uniform float swell = 0.14;
uniform float wave_length = 11.0;
uniform float speed = 0.18;
/** Share of the glint cells lit at a time, and their size (m). */
uniform float glints : hint_range(0.0, 0.3) = 0.05;
uniform float glint_size = 1.6;

varying vec3 world_position;
varying float crest;

float wave(vec2 at, float time) {
	float first = sin((at.x / wave_length + time * speed) * TAU);
	float second = sin(((at.x * 0.55 + at.y) / (wave_length * 0.7) - time * speed * 0.8) * TAU);
	return first * 0.6 + second * 0.4;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	crest = wave(world_position.xz, floor(TIME * 12.0) / 12.0);
	VERTEX.y += crest * swell;
	POSITION = ps1_snap(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), PROJECTION_MATRIX);
}

void fragment() {
	// From the troughs to the crests in three dithered steps.
	float height = clamp(crest * 0.5 + 0.5, 0.0, 1.0);
	float step_of = floor(height * 2.0 + ps1_bayer(FRAGCOORD.xy)) / 2.0;
	vec3 color = mix(deep_color, crest_color, step_of * 0.7);
	// Glints: a few cells hold a small bright fleck that blinks on and off, three times a second.
	vec2 cell = floor(world_position.xz / glint_size);
	float blink = floor(TIME * 3.0 + ps1_hash(cell) * 5.0);
	vec2 inside = fract(world_position.xz / glint_size) - 0.5;
	if (ps1_hash(cell + vec2(blink * 1.7, blink * 3.1)) < glints && max(abs(inside.x), abs(inside.y * 2.0)) < 0.18) {
		color = glint_color;
	}
	ALBEDO = color;
	// No outlines on the swell.
	ROUGHNESS = 0.0;
}
