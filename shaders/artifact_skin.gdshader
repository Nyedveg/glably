shader_type spatial;
// Skin of a relic: one piece of an endless procedural pattern, in chunky texels. Light bands
// and vertex snapping like the world shader. No texture files.
render_mode specular_disabled;

#include "res://shaders/ps1.gdshaderinc"

uniform vec3 color_a : source_color = vec3(0.3, 0.3, 0.4);
uniform vec3 color_b : source_color = vec3(0.6, 0.6, 0.7);
uniform vec3 color_c : source_color = vec3(0.9, 0.9, 1.0);
/** 0 islands, 1 stripes, 2 cells. */
uniform int style : hint_range(0, 2) = 0;
uniform float density = 6.0;
uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform float flow = 0.0;
/** Where on the pattern this copy is cut out, and at which angle. */
uniform vec4 cut = vec4(0.0);
/** Texels per metre. */
uniform float texel_density = 36.0;
instance uniform vec3 part_offset = vec3(0.0);
/** 1 for an item lying on the ground: the same hard light rim as the toon shader's. */
instance uniform float highlight = 0.0;
uniform vec3 highlight_color : source_color = vec3(1.0, 0.95, 0.75);

varying vec3 local_position;

void vertex() {
	local_position = VERTEX + part_offset;
	POSITION = ps1_snap(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), PROJECTION_MATRIX);
}

float hash3(vec3 cell) {
	vec3 p = fract(cell * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float value_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float bottom = mix(mix(hash3(cell), hash3(cell + vec3(1, 0, 0)), f.x), mix(hash3(cell + vec3(0, 1, 0)), hash3(cell + vec3(1, 1, 0)), f.x), f.y);
	float top = mix(mix(hash3(cell + vec3(0, 0, 1)), hash3(cell + vec3(1, 0, 1)), f.x), mix(hash3(cell + vec3(0, 1, 1)), hash3(cell + vec3(1, 1, 1)), f.x), f.y);
	return mix(bottom, top, f.z);
}

// Distance to the nearest and second nearest cell centre.
vec2 cells(vec3 p) {
	vec3 base = floor(p);
	vec2 best = vec2(8.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 cell = base + vec3(float(x), float(y), float(z));
				vec3 centre = cell + vec3(hash3(cell), hash3(cell + 7.7), hash3(cell + 13.1));
				float d = distance(p, centre);
				best = d < best.x ? vec2(d, best.x) : vec2(best.x, min(best.y, d));
			}
		}
	}
	return best;
}

// 0 to 1: which of the three colours.
float pattern_at(vec3 p) {
	vec3 warp = vec3(value_noise(p * 0.7 + 3.1), value_noise(p * 0.7 + 17.0), value_noise(p * 0.7 + 41.0));
	if (style == 1) {
		return 0.5 + 0.5 * sin((p.x + p.y * 0.4 + warp.x * 3.0 + warp.y) * 4.0);
	}
	if (style == 2) {
		vec2 d = cells(p);
		return d.y - d.x < 0.12 ? 0.0 : 0.4 + 0.6 * hash3(floor(p + warp));
	}
	return smoothstep(0.2, 0.8, value_noise(p + warp * 2.0));
}

void fragment() {
	vec3 texel = (floor(local_position * texel_density) + 0.5) / texel_density;
	float s = sin(cut.w);
	float c = cos(cut.w);
	vec3 turned = vec3(texel.x * c - texel.z * s, texel.y, texel.x * s + texel.z * c);
	float value = pattern_at(turned * density + cut.xyz + vec3(0.0, TIME * flow, TIME * flow * 0.4));
	vec3 color = value < 0.38 ? color_a : (value < 0.68 ? color_b : color_c);
	vec3 face_normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(face_normal, VIEW) < 0.0 ? -face_normal : face_normal;
	ALBEDO = color;
	ROUGHNESS = 1.0;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(edge, 3.0);
	EMISSION = color * rim * 0.25 + color_c * glow * step(0.68, value) + highlight_color * step(0.5, edge) * highlight * 0.6;
}

void light() {
	float lambert = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float band = floor(lambert * 2.0 + 0.5) / 2.0;
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
}
