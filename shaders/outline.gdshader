shader_type spatial;
// Pixel outlines over the whole picture, one pass at the game's 640 x 360: a pixel that lies in front of
// a neighbour by a jump in depth is a silhouette and darkens fully; one whose neighbour faces another way
// on the same surface is a crease and darkens a little. Drawn on a quad that covers the screen, first of
// everything see-through (render priority), so slimes, haze and particles lie over it. Glowing things
// (roughness 0, see toon) and see-through ones (not in the depth) get none. Fades into the fog.
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D normal_roughness_texture : hint_normal_roughness_texture, repeat_disable, filter_nearest;
uniform vec3 outline_color : source_color = vec3(0.05, 0.04, 0.10);
uniform float strength : hint_range(0.0, 1.0) = 0.8;
uniform float crease_strength : hint_range(0.0, 1.0) = 0.3;
/** A jump in depth this large, as a share of the distance, is a silhouette. */
uniform float depth_jump : hint_range(0.01, 1.0) = 0.06;
/** Neighbouring normals that agree less than this (cosine) make a crease. */
uniform float crease_cosine : hint_range(-1.0, 1.0) = 0.5;
/** Outlines fade out between these distances, into the fog. */
uniform float fade_start = 22.0;
uniform float fade_end = 44.0;

void vertex() {
	// The quad (1 x 1) covers the screen, wherever the camera is.
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float view_depth(vec2 uv, mat4 inv_projection) {
	float depth = textureLod(depth_texture, uv, 0.0).r;
	vec4 view = inv_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return -view.z / view.w;
}

// Normal in xyz and roughness in w (unpacked as the docs describe for Forward+).
vec4 surface(vec2 uv) {
	vec4 packed = textureLod(normal_roughness_texture, uv, 0.0);
	float roughness = packed.w > 0.5 ? 1.0 - packed.w : packed.w;
	return vec4(normalize(packed.xyz * 2.0 - 1.0), roughness / (127.0 / 255.0));
}

void fragment() {
	vec2 pixel = 1.0 / VIEWPORT_SIZE;
	float here = view_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec4 self = surface(SCREEN_UV);
	float edge = 0.0;
	const vec2 OFFSETS[4] = { vec2(1.0, 0.0), vec2(0.0, 1.0), vec2(-1.0, 0.0), vec2(0.0, -1.0) };
	for (int i = 0; i < 4; i++) {
		vec2 uv = SCREEN_UV + OFFSETS[i] * pixel;
		float there = view_depth(uv, INV_PROJECTION_MATRIX);
		if (there - here > depth_jump * here) {
			// The near side of a silhouette: one pixel on the nearer thing.
			edge = max(edge, strength);
		} else if (i < 2 && abs(there - here) < depth_jump * here && dot(self.xyz, surface(uv).xyz) < crease_cosine) {
			// Only towards two neighbours, so a crease is one pixel wide.
			edge = max(edge, crease_strength);
		}
	}
	if (self.w < 0.5) {
		edge = 0.0;
	}
	ALBEDO = outline_color;
	ALPHA = edge * (1.0 - smoothstep(fade_start, fade_end, here));
}
