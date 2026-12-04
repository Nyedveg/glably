shader_type canvas_item;
// Shows a turned part of the explored map. Unexplored parts stay dark. Inside a floor, its own
// map is shown there and the rest is dimmed.
render_mode unshaded;

uniform sampler2D plan : filter_nearest, repeat_disable;
/** Centre of the view on the plan, 0 to 1. */
uniform vec2 center = vec2(0.5);
/** Plan distance per screen pixel, to the right and down. */
uniform vec2 step_right = vec2(0.005, 0.0);
uniform vec2 step_down = vec2(0.0, 0.005);
uniform vec2 size_pixels = vec2(80.0);
uniform bool is_round = true;
/** Without one, what is not known and the border are left out: a see-through map over the game. */
uniform bool has_background = true;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform vec4 unknown_color : source_color = vec4(0.10, 0.09, 0.18, 0.82);
uniform vec4 border_color : source_color = vec4(0.34, 0.31, 0.52, 1.0);
uniform bool has_floor = false;
uniform sampler2D floor_plan : filter_nearest, repeat_disable;
uniform vec2 floor_center = vec2(0.5);
uniform vec2 floor_step_right = vec2(0.005, 0.0);
uniform vec2 floor_step_down = vec2(0.0, 0.005);
/** Part of the floor's picture that belongs to the floor, 0 to 1. */
uniform vec2 floor_extent = vec2(1.0);
uniform float outside_dim = 0.45;

void fragment() {
	vec2 offset = floor((UV - vec2(0.5)) * size_pixels) + vec2(0.5);
	float edge = is_round ? length(offset) - size_pixels.x * 0.5 : max(abs(offset.x) - size_pixels.x * 0.5, abs(offset.y) - size_pixels.y * 0.5);
	if (edge > 0.0) {
		discard;
	}
	vec2 uv = center + step_right * offset.x + step_down * offset.y;
	vec4 known = textureLod(plan, uv, 0.0);
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		known.a = 0.0;
	}
	bool is_known = known.a >= 0.5;
	COLOR = is_known ? vec4(known.rgb, 0.95) : unknown_color;
	if (has_floor) {
		vec2 inside_uv = floor_center + floor_step_right * offset.x + floor_step_down * offset.y;
		if (all(greaterThanEqual(inside_uv, vec2(0.0))) && all(lessThanEqual(inside_uv, floor_extent))) {
			vec4 inside = textureLod(floor_plan, inside_uv, 0.0);
			is_known = inside.a >= 0.5;
			COLOR = is_known ? vec4(inside.rgb, 0.95) : unknown_color;
		} else {
			COLOR.rgb *= outside_dim;
		}
	}
	if (has_background && edge > -2.0) {
		COLOR = border_color;
	}
	if (!has_background && !is_known) {
		discard;
	}
	COLOR.a *= opacity;
}
