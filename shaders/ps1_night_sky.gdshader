shader_type sky;
// The estate's night: banded dark blue, sparse stars, the moon drawn as the game's logo (a 16 x 16
// pixel slime, the colours of icon.svg), and on one side an ominous red glow on the horizon with the
// black silhouette of a tall tower in front of it. Below the horizon the night sea far down: water in
// darkening bands and a few soft glints under the moon, painted here rather than on a plane, so it
// never ends. Fog leaves the sky alone, so it reads from afar.

uniform vec3 horizon_color : source_color = vec3(0.10, 0.12, 0.26);
uniform vec3 zenith_color : source_color = vec3(0.02, 0.03, 0.09);
uniform int bands : hint_range(2, 32) = 9;
/** Share of sky cells that hold a star. */
uniform float star_amount : hint_range(0.0, 0.05) = 0.012;
/** Where the moon stands, and its half width in radians. */
uniform vec3 moon_direction = vec3(0.55, 0.42, 0.72);
uniform float moon_size : hint_range(0.02, 0.4) = 0.13;
/** Where the red glow lies on the horizon (only its flat part counts), how wide, how high. */
uniform vec3 glow_direction = vec3(-0.2, 0.0, -1.0);
uniform vec3 glow_color : source_color = vec3(0.85, 0.10, 0.06);
uniform float glow_width : hint_range(0.05, 1.5) = 0.32;
uniform float glow_height : hint_range(0.02, 0.8) = 0.2;
uniform vec3 silhouette_color : source_color = vec3(0.02, 0.0, 0.02);
/** Below the horizon: the sea, the colour of the fog at the horizon, then the water down to the deep. */
uniform vec3 below_color : source_color = vec3(0.05, 0.06, 0.14);
uniform vec3 sea_color : source_color = vec3(0.06, 0.09, 0.2);
uniform vec3 deep_color : source_color = vec3(0.015, 0.025, 0.07);
uniform int sea_bands : hint_range(2, 16) = 6;
/** The moon's path of glints on the water: how wide (radians), how many cells ever glint, how bright. */
uniform vec3 glint_color : source_color = vec3(0.55, 0.68, 0.9);
uniform float glint_width : hint_range(0.02, 0.6) = 0.09;
uniform float glint_amount : hint_range(0.0, 1.0) = 0.22;
uniform float glint_strength : hint_range(0.0, 1.0) = 0.35;

const int MOON[256] = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 2, 2, 2, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, 1, 3, 3, 3, 2, 2, 2, 2, 4, 1, 0, 0, 0, 0, 0, 0, 1, 3, 5, 5, 2, 2, 2, 2, 4, 1, 0, 0, 0, 0, 0, 1, 2, 3, 5, 3, 2, 2, 2, 2, 4, 4, 1, 0, 0, 0, 0, 1, 2, 2, 2, 2, 2, 2, 2, 2, 4, 4, 1, 0, 0, 0, 0, 1, 2, 2, 2, 2, 2, 2, 2, 2, 4, 4, 1, 0, 0, 0, 0, 1, 2, 2, 2, 2, 2, 2, 2, 4, 4, 4, 1, 0, 0, 0, 0, 0, 1, 2, 2, 2, 2, 2, 4, 4, 4, 1, 0, 0, 0, 0, 0, 0, 1, 4, 4, 4, 4, 4, 4, 4, 4, 1, 0, 0, 0, 0, 0, 0, 0, 1, 1, 4, 4, 4, 4, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0};
const vec3 MOON_COLORS[6] = {vec3(0.0), vec3(0.141, 0.314, 0.561), vec3(0.486, 0.769, 1.000), vec3(0.831, 0.925, 1.000), vec3(0.310, 0.608, 0.902), vec3(1.000, 1.000, 1.000)};

float hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// The far tower against the glow: a tall shaft with a spire, two lower towers beside it and a low
// ridge, in angles from the glow's middle (azimuth a, elevation e, radians).
bool is_tower(float a, float e) {
	if (abs(a) < 0.5 && e < (0.012 + 0.006 * sin(a * 37.0) + 0.004 * sin(a * 91.0)) * (1.0 - abs(a) / 0.5)) {
		return true;
	}
	if (abs(a) < 0.014 && e < 0.24) {
		return true;
	}
	if (e >= 0.24 && e < 0.31 && abs(a) < 0.014 * (0.31 - e) / 0.07) {
		return true;
	}
	if (abs(a - 0.034) < 0.009 && e < 0.13) {
		return true;
	}
	if (e >= 0.13 && e < 0.155 && abs(a - 0.034) < 0.009 * (0.155 - e) / 0.025) {
		return true;
	}
	if (abs(a + 0.028) < 0.007 && e < 0.095) {
		return true;
	}
	return abs(a) < 0.03 && e < 0.05;
}

// The sea seen along [dir] (pointing down): still water in dark bands, and in a narrow path under the
// moon a few small glints that swell and fade slowly, each at its own time. Nothing else ever moves.
vec3 sea(vec3 dir) {
	float depth = clamp(-dir.y, 0.0, 1.0);
	float band = floor(sqrt(depth) * float(sea_bands)) / float(sea_bands);
	vec3 water = mix(sea_color, deep_color, band);
	vec2 moon_flat = normalize(moon_direction.xz);
	vec2 dir_flat = normalize(dir.xz + vec2(0.0001));
	float off = atan(moon_flat.x * dir_flat.y - moon_flat.y * dir_flat.x, dot(moon_flat, dir_flat));
	float path = exp(-pow(off / glint_width, 2.0)) * (1.0 - smoothstep(0.05, 0.45, depth));
	// Cells in angles, wider than high, so a glint is a short dash at every distance.
	vec2 cell = floor(vec2(off * 130.0, depth * 260.0));
	float own = hash(cell);
	if (own < path * glint_amount) {
		float swell = max(sin(TIME * 0.7 + hash(cell + vec2(17.0, 5.0)) * 6.2832), 0.0);
		water = mix(water, glint_color, swell * swell * glint_strength);
	}
	// Into the haze at the horizon.
	return mix(below_color, water, smoothstep(0.0, 0.08, depth));
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float height = clamp(dir.y, 0.0, 1.0);
	float band = floor(sqrt(height) * float(bands)) / float(bands);
	vec3 color = mix(horizon_color, zenith_color, band);
	// Stars: single cells, never near the horizon.
	vec2 cell = floor(dir.xz / max(dir.y + 0.35, 0.05) * 90.0);
	if (dir.y > 0.08 && hash(cell) < star_amount) {
		color = mix(color, vec3(0.85, 0.9, 1.0), 0.8 * smoothstep(0.08, 0.3, dir.y));
	}
	// The red glow and the tower in front of it.
	vec3 flat_glow = normalize(vec3(glow_direction.x, 0.0, glow_direction.z));
	vec3 flat_dir = normalize(vec3(dir.x, 0.0, dir.z) + vec3(0.0, 0.0, 0.0001));
	float azimuth = atan(cross(flat_glow, flat_dir).y, dot(flat_glow, flat_dir));
	float elevation = asin(clamp(dir.y, -1.0, 1.0));
	float spread = exp(-pow(azimuth / glow_width, 2.0));
	float rise = step(-0.005, elevation) * (1.0 - smoothstep(0.0, glow_height, elevation));
	float glow = floor(spread * rise * 5.0) / 5.0;
	color = mix(color, glow_color, glow * 0.8);
	if (dir.y < -0.005) {
		color = sea(dir);
	}
	if (dir.y > -0.02 && is_tower(azimuth, elevation)) {
		color = silhouette_color;
	}
	// The moon, a pixel slime facing the camera on a square round its direction.
	vec3 moon = normalize(moon_direction);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), moon));
	vec3 up = cross(moon, right);
	if (dot(dir, moon) > 0.0) {
		vec2 at = vec2(dot(dir, right), dot(dir, up)) / moon_size;
		if (abs(at.x) < 1.0 && abs(at.y) < 1.0) {
			int column = int(floor((at.x * 0.5 + 0.5) * 16.0));
			int row = 15 - int(floor((at.y * 0.5 + 0.5) * 16.0));
			int code = MOON[clamp(row, 0, 15) * 16 + clamp(column, 0, 15)];
			if (code > 0) {
				color = MOON_COLORS[code];
			}
		}
		// A faint halo round it.
		float near = length(vec2(dot(dir, right), dot(dir, up)));
		color += vec3(0.12, 0.2, 0.35) * (1.0 - smoothstep(moon_size * 0.9, moon_size * 2.2, near)) * 0.5;
	}
	COLOR = color;
}
