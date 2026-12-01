shader_type spatial;
render_mode unshaded, fog_disabled;

uniform vec4 top_color : source_color;
uniform vec4 front_color : source_color;
uniform vec4 side_color : source_color;
varying vec3 face;

void vertex() {
	face = NORMAL;
}

void fragment() {
	ALBEDO = mix(front_color.rgb, side_color.rgb, abs(face.x));
	ALBEDO = mix(ALBEDO, top_color.rgb, max(face.y, 0.0));
}
