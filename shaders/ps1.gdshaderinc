// Shared helpers for the PS1 look. Controlled at runtime by the Ps1Style node.

/** Vertex grid in pixels. 0 turns snapping off, which is also the editor default. */
global uniform vec2 ps1_snap_resolution;
/** 0 is perspective-correct, 1 is fully affine. */
global uniform float ps1_affine;
/** Strength of procedural texels. */
global uniform float ps1_texel;

// Snaps a clip-space position to the pixel grid, like hardware without sub-pixel precision.
// Shadow maps of directional lights are orthographic and are left alone.
vec4 ps1_snap(vec4 clip, mat4 projection) {
	if (ps1_snap_resolution.x < 1.0 || clip.w <= 0.0 || projection[3][3] > 0.5) {
		return clip;
	}
	vec2 grid = ps1_snap_resolution * 0.5;
	clip.xy = floor(clip.xy / clip.w * grid + 0.5) / grid * clip.w;
	return clip;
}

// Perspective-correct position bent toward its affine (screen-linear) version. Fades out
// close to the camera, where the distortion would be extreme.
vec3 ps1_affine_position(vec3 position, vec3 position_times_w, float w) {
	float amount = ps1_affine * smoothstep(2.0, 5.0, w);
	return mix(position, position_times_w / max(w, 0.0001), amount);
}

// Threshold of the console's 4x4 ordered dither at a pixel, between 0 and 1. step(ps1_bayer(FRAGCOORD.xy), x)
// is 1 on a share x of the pixels, in a fixed pattern: steps that are dithered instead of blended.
float ps1_bayer(vec2 fragcoord) {
	const float THRESHOLDS[16] = {
		0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0
	};
	ivec2 cell = ivec2(fragcoord) % 4;
	return (THRESHOLDS[cell.y * 4 + cell.x] + 0.5) / 16.0;
}

float ps1_hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// Projects a position along the dominant axis of its normal.
vec2 ps1_planar_uv(vec3 position, vec3 normal) {
	vec3 size = abs(normal);
	if (size.y > max(size.x, size.z)) {
		return position.xz;
	}
	return size.x > size.z ? position.zy : position.xy;
}

// Brightness of a chunky procedural texel. Patterns: 0 none, 1 mottled, 2 bricks, 3 checker.
float ps1_texel_shade(int pattern, vec2 uv, float density) {
	vec2 texel = floor(uv * density);
	float grain = ps1_hash(texel);
	if (pattern == 1) {
		float blotch = ps1_hash(floor(texel / 3.0)) * 0.5 + ps1_hash(floor(texel / 7.0)) * 0.5;
		return 0.80 + 0.26 * floor((grain * 0.45 + blotch * 0.55) * 4.0) / 3.0;
	}
	if (pattern == 2) {
		vec2 brick_size = vec2(8.0, 4.0);
		float row = floor(texel.y / brick_size.y);
		vec2 shifted = vec2(texel.x + mod(row, 2.0) * 4.0, texel.y);
		vec2 inside = mod(shifted, brick_size);
		float mortar = min(step(1.0, inside.x), step(1.0, inside.y));
		float tone = 0.86 + 0.18 * ps1_hash(floor(shifted / brick_size) + 17.0);
		return mix(0.66, tone + 0.06 * (grain - 0.5), mortar);
	}
	if (pattern == 3) {
		vec2 tile = floor(texel / 8.0);
		float check = mod(tile.x + tile.y, 2.0);
		return mix(0.84, 1.02, check) + 0.06 * (grain - 0.5);
	}
	return 1.0;
}
