shader_type spatial;
// A piece that is only tried out on a lawn: its own colours, seen through. Neither the sun nor
// the shade of a house changes them, only which way a side faces, so its shape can be read.
render_mode unshaded, depth_prepass_alpha, shadows_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float solid = 0.55;
uniform float shade = 0.35;   // how much darker a side is that faces down

varying float light;

void vertex() {
	vec3 up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	light = 1.0 - shade * (0.5 - 0.35 * up.y - 0.15 * up.x);
}

void fragment() {
	ALBEDO = texture(picture, UV).rgb * light;
	ALPHA = solid;
}
