shader_type spatial;
// Shared world shader: cel light bands plus the PS1 treatment (vertex snapping, affine
// procedural texels, vertex colours). Every opaque mesh uses it with a different colour.
// No texture files. The step between two bands and the rim are dithered, not blended. Things that
// glow (glow 0.5 and up) give roughness 0, which the outline pass reads as "no outline".
render_mode specular_disabled;

#include "res://shaders/ps1.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.6, 0.8, 0.6);
/** Number of light bands, including the darkest one. */
uniform int bands : hint_range(2, 3) = 3;
/** Width of the dithered step between two bands. 0 is a hard edge. */
uniform float band_softness : hint_range(0.0, 0.5) = 0.14;
uniform vec3 rim_color : source_color = vec3(1.0, 0.98, 0.92);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.18;
/** Higher is a thinner rim. */
uniform float rim_power : hint_range(0.5, 8.0) = 3.0;
/** Constant self-illumination, used for hazards and pools. */
uniform float glow : hint_range(0.0, 1.0) = 0.0;
/** Use per-face normals for a faceted low-poly look. */
uniform bool faceted = false;
/** Procedural texels: 0 none, 1 mottled, 2 bricks, 3 checker. */
uniform int pattern : hint_range(0, 3) = 0;
/** Texels per metre. */
uniform float texel_density : hint_range(1.0, 32.0) = 8.0;
/** How many surfaces this one lies on, like a carpet on a floor on the ground. Each is drawn a
step in front of what is under it, since vertex snapping makes surfaces a few cm apart fight. */
instance uniform float depth_layer = 0.0;
/** 1 for an item lying on the ground: a hard light rim, so it stands out to be picked up. */
instance uniform float highlight = 0.0;
uniform vec3 highlight_color : source_color = vec3(1.0, 0.95, 0.75);

// Depth bias per layer. In view space it grows with the square of the distance, as the snapping's
// depth error does, so it is a few cm at the character and never more than a pixel on screen.
const float DEPTH_STEP = 0.0001;

varying vec3 world_position;
varying vec3 affine_position;
varying float affine_w;
varying vec3 world_normal;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
	affine_position = world_position * clip.w;
	affine_w = clip.w;
	POSITION = ps1_snap(clip, PROJECTION_MATRIX);
	// Reversed depth: larger is nearer. Orthographic passes (sun shadows, icons) snap nothing either.
	if (PROJECTION_MATRIX[3][3] < 0.5) {
		POSITION.z += depth_layer * DEPTH_STEP * POSITION.w;
	}
}

void fragment() {
	if (faceted) {
		vec3 face_normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = dot(face_normal, VIEW) < 0.0 ? -face_normal : face_normal;
	}
	vec3 color = base_color * COLOR.rgb;
	if (pattern > 0) {
		vec3 position = ps1_affine_position(world_position, affine_position, affine_w);
		vec2 uv = ps1_planar_uv(position, world_normal);
		// Fade out where texels get smaller than a pixel. The hardware shimmered instead.
		vec2 footprint = fwidth(ps1_planar_uv(world_position, world_normal)) * texel_density;
		float visible = 1.0 - smoothstep(0.6, 1.8, max(footprint.x, footprint.y));
		color *= mix(1.0, ps1_texel_shade(pattern, uv, texel_density), ps1_texel * visible);
	}
	ALBEDO = color;
	// Read by the outline pass: glowing things are light, not outlined.
	ROUGHNESS = glow >= 0.5 ? 0.0 : 1.0;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = step(ps1_bayer(FRAGCOORD.xy), pow(edge, rim_power));
	EMISSION = rim_color * color * rim * rim_strength + color * glow + highlight_color * step(0.5, edge) * highlight * 0.6;
}

void light() {
	float lambert = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float steps = float(bands - 1);
	float scaled = lambert * steps;
	// Between two bands a share of the pixels is already in the brighter one, in the dither's pattern.
	float share = smoothstep(0.5 - band_softness, 0.5 + band_softness, fract(scaled));
	float band = min((floor(scaled) + step(ps1_bayer(FRAGCOORD.xy), share)) / steps, 1.0);
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
}
