shader_type spatial;
// A portal's swirling mass on a quad that turns about its upright axis to face the camera: one colour,
// darker and lighter bands winding into the middle, a brighter lip at a rim that ripples. Opaque with
// stipple instead of blending, so it shows through the slime; drawn in chunky cells like the rest.
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;

#include "res://shaders/ps1.gdshaderinc"

/** The colour of the swirl. */
instance uniform vec3 swirl_color : source_color = vec3(0.62, 0.32, 1.0);
/** Arms of the swirl, how much they wind towards the middle, and turns a second. */
uniform float arms = 3.0;
uniform float twist = 5.0;
uniform float speed = 0.3;
/** Cells across and up the quad. */
uniform vec2 cells = vec2(36.0, 48.0);
/** Shades of the colour, in steps. */
uniform float steps = 4.0;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 flat_to_camera = (INV_VIEW_MATRIX[3].xyz - center) * vec3(1.0, 0.0, 1.0);
	if (length(flat_to_camera) < 0.001) {
		flat_to_camera = vec3(0.0, 0.0, 1.0);
	}
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), normalize(flat_to_camera)));
	vec3 world = center + right * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, 1.0, 0.0) * VERTEX.y * length(MODEL_MATRIX[1].xyz);
	POSITION = ps1_snap(PROJECTION_MATRIX * (VIEW_MATRIX * vec4(world, 1.0)), PROJECTION_MATRIX);
}

void fragment() {
	vec2 cell_uv = (floor(UV * cells) + 0.5) / cells;
	vec2 p = cell_uv * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	// The rim ripples slowly, so the edge is never a clean oval.
	float rim = 0.88 + 0.06 * sin(angle * 5.0 + TIME * 1.3) + 0.04 * sin(angle * 9.0 - TIME * 2.1);
	if (r > rim) {
		discard;
	}
	float turn = TIME * speed * 6.2832;
	float band = min(floor((0.5 + 0.5 * sin(angle * arms + r * twist - turn)) * steps) / (steps - 1.0), 1.0);
	float counter = min(floor((0.5 + 0.5 * sin(angle * (arms + 2.0) - r * twist * 0.6 + turn * 0.7)) * 2.0), 1.0);
	vec3 deep = swirl_color * 0.5;
	vec3 bright = min(swirl_color * 1.2 + vec3(0.06), vec3(1.0));
	vec3 color = mix(deep, swirl_color, band);
	color = mix(color, bright, band * counter * 0.55);
	// A brighter lip just inside the rim; the middle a shade deeper. Every shade in steps.
	color = mix(color, bright, step(rim - 0.12, r) * 0.7);
	color *= r < 0.25 ? 0.82 : 1.0;
	float coverage = 1.0 - smoothstep(rim - 0.05, rim, r);
	ivec2 pixel = ivec2(FRAGCOORD.xy) % 4;
	const float THRESHOLDS[16] = {
		0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0
	};
	if ((THRESHOLDS[pixel.y * 4 + pixel.x] + 0.5) / 16.0 > coverage) {
		discard;
	}
	ALBEDO = color;
	// See-through pass: stippled things stay out of the depth the outline pass reads.
	ALPHA = 1.0;
}
