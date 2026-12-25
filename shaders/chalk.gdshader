// Chalk on the road (StreetChalk), and the door painted on the pavement (PaintedDoor): each instance is one cell of the sheet of drawings, and is drawn from one side
// to the other as INSTANCE_CUSTOM.y goes from 0 to 1. The sun and the houses' shadows fall on it.
shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cells = vec2(4.0, 4.0);
uniform float strength = 0.96;
uniform float bright = 1.0;     // the sun would wash the pale colours out
uniform float rich = 1.7;
uniform float jagged = 0.16;   // how uneven the edge of what is drawn so far is

varying flat vec2 which;

void vertex() {
	which = INSTANCE_CUSTOM.xy;
}

void fragment() {
	float row = floor(which.x / cells.x);
	vec2 cell = vec2(which.x - row * cells.x, row);
	vec4 chalk = texture(sheet, (cell + UV) / cells);
	float hand = UV.x * 0.55 + UV.y * 0.45 + jagged * (fract(sin(floor(UV.y * 40.0) * 12.9898) * 43758.5453) - 0.5);
	float grey = dot(chalk.rgb, vec3(0.3, 0.59, 0.11));
	ALBEDO = max(mix(vec3(grey), chalk.rgb, rich), 0.0) * bright;
	ROUGHNESS = 1.0;
	ALPHA = chalk.a * strength * step(hand, which.y * (1.0 + jagged) - jagged * 0.5);
	ALPHA_SCISSOR_THRESHOLD = 0.45;   // solid, or the depth of field would paint over it; the grain hides the hard edge
}
