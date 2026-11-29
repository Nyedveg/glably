shader_type canvas_item;
// Reduces the picture to few bits per channel with the console's 4x4 ordered dither.
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
/** Bits per colour channel. The console had 5. */
uniform int color_bits : hint_range(2, 8) = 5;
uniform float dither_strength : hint_range(0.0, 1.0) = 1.0;

// Offsets added to 8-bit colour before it is cut to 5 bits.
const float DITHER[16] = {
	-4.0, 0.0, -3.0, 1.0,
	2.0, -2.0, 3.0, -1.0,
	-3.0, 1.0, -4.0, 0.0,
	3.0, -1.0, 2.0, -2.0
};

void fragment() {
	vec3 color = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	float step_size = exp2(8.0 - float(color_bits));
	float offset = DITHER[cell.y * 4 + cell.x] * step_size / 8.0 * dither_strength;
	vec3 reduced = floor(clamp(color * 255.0 + offset, 0.0, 255.0) / step_size);
	COLOR = vec4(reduced / (exp2(float(color_bits)) - 1.0), 1.0);
}
