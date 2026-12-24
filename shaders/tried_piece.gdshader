shader_type spatial;
// A piece that is only tried out on a lawn: its own colours, seen through. Neither the sun nor
// the shade of a house changes them, only which way a side faces, so its shape can be read.
render_mode unshaded, depth_prepass_alpha, shadows_disabled;

uniform float solid = 0.55;
uniform float shade = 0.35;   // how much darker a side is that faces down

varying vec3 color;

vec3 linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	vec3 up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	color = linear(COLOR.rgb) * (1.0 - shade * (0.5 - 0.35 * up.y - 0.15 * up.x));
}

void fragment() {
	ALBEDO = color;
	ALPHA = solid;
}
