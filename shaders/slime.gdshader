shader_type spatial;
// See-through slime: bends the picture behind it, tints it more where there is more slime in
// front of it, and adds a stepped rim and a hard highlight. Things inside keep their colours.
render_mode specular_disabled, depth_draw_always, shadows_disabled, fog_disabled;

#include "res://shaders/ps1.gdshaderinc"

uniform vec3 body_color : source_color = vec3(0.30, 0.48, 1.0);
uniform vec3 rim_color : source_color = vec3(0.75, 0.90, 1.0);
/** Tint at the edge, where the slime is thin. */
uniform float thin_tint : hint_range(0.0, 1.0) = 0.50;
/** Tint in the middle, where the slime is thick. */
uniform float thick_tint : hint_range(0.0, 1.0) = 0.85;
/** Metres of slime that give the full tint. */
uniform float full_depth : hint_range(0.05, 3.0) = 0.8;
/** Share of the tint right behind the surface. */
uniform float near_tint : hint_range(0.0, 1.0) = 0.12;
/** How far the background is bent. Shrinks with distance, like the blob itself. */
uniform float refraction : hint_range(0.0, 0.5) = 0.10;
/** Share of the slime's own lit colour. */
uniform float body_light : hint_range(0.0, 1.0) = 0.30;
uniform float rim_strength : hint_range(0.0, 2.0) = 0.7;
uniform float highlight_strength : hint_range(0.0, 2.0) = 0.9;
uniform float wobble_amount : hint_range(0.0, 0.1) = 0.008;
uniform float wobble_speed : hint_range(0.0, 10.0) = 3.5;
/** Use per-face normals, for bodies with hard edges. */
uniform bool faceted = false;
/** Extra light, raised while casting. */
instance uniform float glow : hint_range(0.0, 1.0) = 0.0;
/** 1 makes it nearly invisible: only the bent picture and a trace of the rim are left. */
instance uniform float fade : hint_range(0.0, 1.0) = 0.0;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;

void vertex() {
	float wave = sin(TIME * wobble_speed + VERTEX.y * 7.0) + sin(TIME * wobble_speed * 1.3 + VERTEX.x * 6.0 + VERTEX.z * 5.0);
	// Outward from the centre, so faces that meet at a hard edge stay together.
	VERTEX += normalize(VERTEX) * wave * wobble_amount;
	POSITION = ps1_snap(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), PROJECTION_MATRIX);
}

// Distance in front of the camera at a screen position.
float scene_distance(vec2 uv, mat4 inverse_projection) {
	float depth = textureLod(depth_texture, uv, 0.0).r;
	vec4 position = inverse_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return -position.z / position.w;
}

void fragment() {
	if (faceted) {
		vec3 face_normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = dot(face_normal, VIEW) < 0.0 ? -face_normal : face_normal;
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec2 bent = SCREEN_UV - vec2(NORMAL.x, -NORMAL.y) * refraction / max(-VERTEX.z, 1.0);
	float depth_behind = scene_distance(bent, INV_PROJECTION_MATRIX) + VERTEX.z;
	// Never bend something that stands in front of the blob into it.
	if (depth_behind < 0.0) {
		bent = SCREEN_UV;
		depth_behind = scene_distance(bent, INV_PROJECTION_MATRIX) + VERTEX.z;
	}
	vec3 behind = textureLod(screen_texture, bent, 0.0).rgb;
	float share = mix(near_tint, 1.0, clamp(depth_behind / full_depth, 0.0, 1.0)) * (1.0 - fade);
	float tint = mix(thin_tint, thick_tint, facing) * share;
	float rim = smoothstep(0.25, 0.35, pow(1.0 - facing, 1.6)) * 0.5 + smoothstep(0.55, 0.65, pow(1.0 - facing, 1.6)) * 0.5;
	float highlight = step(0.97, dot(NORMAL, normalize(vec3(-0.45, 0.75, 0.5))));
	ALBEDO = body_color * body_light * share;
	ROUGHNESS = 1.0;
	EMISSION = behind * mix(vec3(1.0), body_color, tint)
		+ rim_color * rim * rim_strength * (0.35 + 0.65 * behind) * (1.0 - fade * 0.8)
		+ vec3(highlight * highlight_strength) * (1.0 - fade)
		+ body_color * glow * (0.35 + 0.65 * (1.0 - facing));
}

void light() {
	float lambert = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0);
	DIFFUSE_LIGHT += floor(lambert * 3.0 + 0.5) / 3.0 * LIGHT_COLOR / PI;
}
