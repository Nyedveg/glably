shader_type spatial;
// Small opaque cubes for dust. Opaque, so it shows through the slime.
render_mode unshaded, shadows_disabled;

#include "res://shaders/ps1.gdshaderinc"

uniform vec3 dust_color : source_color = vec3(0.90, 0.88, 0.80);

void vertex() {
	POSITION = ps1_snap(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), PROJECTION_MATRIX);
}

void fragment() {
	ALBEDO = dust_color;
}
