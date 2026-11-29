shader_type sky;
// Banded gradient with blocky clouds. The horizon should match the fog colour.

uniform vec3 horizon_color : source_color = vec3(0.74, 0.87, 0.93);
uniform vec3 zenith_color : source_color = vec3(0.24, 0.44, 0.78);
uniform vec3 cloud_color : source_color = vec3(0.95, 0.97, 1.0);
uniform int bands : hint_range(2, 32) = 10;
uniform float cloud_amount : hint_range(0.0, 1.0) = 0.42;
uniform float cloud_speed : hint_range(0.0, 1.0) = 0.15;

float hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float smooth_noise(vec2 position) {
	vec2 cell = floor(position);
	vec2 blend = smoothstep(0.0, 1.0, fract(position));
	float low = mix(hash(cell), hash(cell + vec2(1.0, 0.0)), blend.x);
	float high = mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), blend.x);
	return mix(low, high, blend.y);
}

void sky() {
	float height = clamp(EYEDIR.y, 0.0, 1.0);
	float band = floor(sqrt(height) * float(bands)) / float(bands);
	vec3 color = mix(horizon_color, zenith_color, band);
	if (EYEDIR.y > 0.04) {
		vec2 plane = EYEDIR.xz / (EYEDIR.y + 0.15) * 3.0 + vec2(TIME * cloud_speed, 0.0);
		vec2 block = floor(plane * 8.0) / 8.0;
		float density = smooth_noise(block) * 0.65 + smooth_noise(block * 2.7) * 0.35;
		float cover = step(1.0 - cloud_amount, density) * smoothstep(0.04, 0.2, EYEDIR.y);
		color = mix(color, cloud_color, floor(cover * 4.0) / 4.0 * 0.8);
	}
	COLOR = color;
}
