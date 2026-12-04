shader_type spatial;
// A picture standing in the world, shown pixel by pixel. Opaque with holes, so it shows through the
// slime and is hidden by whatever is in front of it.
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;

uniform sampler2D picture : source_color, filter_nearest, repeat_disable;

void fragment() {
	vec4 color = textureLod(picture, UV, 0.0);
	if (color.a < 0.5) {
		discard;
	}
	ALBEDO = color.rgb;
	// See-through pass: stippled things stay out of the depth the outline pass reads.
	ALPHA = 1.0;
}
