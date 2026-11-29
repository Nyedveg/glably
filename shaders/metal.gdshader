shader_type spatial;
// Opaque polished metal for bodies that are no longer slime. The reflection is a stepped gradient
// looked up with the normal, like the environment maps of the time. No texture files.
render_mode specular_disabled, fog_disabled;

#include "res://shaders/ps1.gdshaderinc"

uniform vec3 dark_color : source_color = vec3(0.66, 0.38, 0.08);
uniform vec3 base_color : source_color = vec3(0.95, 0.68, 0.16);
uniform vec3 light_color : source_color = vec3(1.0, 0.95, 0.66);
/** Number of reflected stripes. */
uniform float stripes = 2.2;
/** How much the reflection moves along the surface. Flat faces would be one colour without it. */
uniform float sheen = 3.2;
/** Share of the colour that does not depend on the light. */
uniform float reflection : hint_range(0.0, 1.0) = 0.55;
/** Use per-face normals, for bodies with hard edges. */
uniform bool faceted = false;
/** Extra light, raised while casting. */
instance uniform float glow : hint_range(0.0, 1.0) = 0.0;
/** 1 leaves one pixel in eight. */
instance uniform float fade : hint_range(0.0, 1.0) = 0.0;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
	POSITION = ps1_snap(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), PROJECTION_MATRIX);
}

void fragment() {
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	float threshold = float((cell.x * 2 + cell.y * 5) % 8) / 8.0;
	if (threshold > 1.0 - fade * 0.95) {
		discard;
	}
	if (faceted) {
		vec3 face_normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = dot(face_normal, VIEW) < 0.0 ? -face_normal : face_normal;
	}
	// What a polished ball shows: sky above, a bright horizon, dark ground.
	vec3 mirrored = reflect(-VIEW, NORMAL);
	vec3 world = (INV_VIEW_MATRIX * vec4(mirrored, 0.0)).xyz;
	float along = faceted ? (local_position.x * 0.8 + local_position.y + local_position.z * 0.6) * sheen : 0.0;
	float wave = 0.5 + 0.5 * sin(world.y * 3.14159 * stripes + world.x * 1.3 + along);
	float level = floor(clamp(wave * 0.75 + world.y * 0.25, 0.0, 1.0) * 5.0) / 4.0;
	vec3 color = level < 0.5 ? mix(dark_color, base_color, level * 2.0) : mix(base_color, light_color, level * 2.0 - 1.0);
	float highlight = step(0.97, dot(NORMAL, normalize(vec3(-0.45, 0.75, 0.5))));
	ALBEDO = color * (1.0 - reflection);
	ROUGHNESS = 1.0;
	EMISSION = color * reflection + vec3(highlight) + light_color * glow * 0.4;
}

void light() {
	float lambert = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0) * mix(0.6, 1.0, ATTENUATION);
	DIFFUSE_LIGHT += floor(lambert * 3.0 + 0.5) / 3.0 * LIGHT_COLOR / PI;
}
