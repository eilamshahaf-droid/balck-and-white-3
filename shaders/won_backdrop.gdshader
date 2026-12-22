shader_type canvas_item;
// The city behind a certificate: blurred, and darker toward the edges.

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float blur = 5.0;   // pixels
uniform vec4 dim : source_color = vec4(0.06, 0.04, 0.02, 0.6);
uniform float amount : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.4;
		vec2 off = vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / 12.0) * blur * amount;
		sum += textureLod(screen_tex, SCREEN_UV + off * SCREEN_PIXEL_SIZE, amount * 1.5).rgb;
	}
	float edge = smoothstep(0.1, 0.8, distance(SCREEN_UV, vec2(0.5, 0.45)));
	COLOR = vec4(mix(sum / 12.0, dim.rgb, dim.a * amount * mix(0.45, 1.0, edge)), 1.0);
}
