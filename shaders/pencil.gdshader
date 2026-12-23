shader_type canvas_item;
// A photograph as a pencil drawing on tracing paper: what is darker than the picture round it
// becomes a line. Drawn once per picture (PencilPictures), so it may take its time.

uniform sampler2D photo : filter_linear;
uniform vec3 paper : source_color = vec3(0.933, 0.945, 0.933);
uniform float fine = 0.7;    // how soft the lines are, in the picture's pixels
uniform float wide = 3.75;   // how far round it a pixel is compared with
uniform float press = 2.0;   // how hard the pencil is pressed
uniform float ink = 0.9;

const int REACH = 5;

float grey_at(vec2 uv) {
	vec4 c = textureLod(photo, uv, 0.0);
	return mix(1.0, dot(c.rgb, vec3(0.299, 0.587, 0.114)), c.a);
}

float blurred(vec2 uv, vec2 px, float sigma) {
	float sum = 0.0;
	float whole = 0.0;
	float step_px = sigma * 2.5 / float(REACH);
	for (int y = -REACH; y <= REACH; y++) {
		for (int x = -REACH; x <= REACH; x++) {
			vec2 off = vec2(float(x), float(y)) * step_px;
			float weight = exp(-dot(off, off) / (2.0 * sigma * sigma));
			sum += grey_at(uv + off * px) * weight;
			whole += weight;
		}
	}
	return sum / whole;
}

void fragment() {
	float line = blurred(UV, TEXTURE_PIXEL_SIZE, fine) / max(blurred(UV, TEXTURE_PIXEL_SIZE, wide), 0.01);
	line = pow(min(line, 1.0), press);
	COLOR = vec4(paper * mix(1.0, line, ink), 1.0);
}
