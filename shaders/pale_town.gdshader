// The town goes pale but for a few blocks, with a yellow line round each (PaleTown). A quad over the
// screen that lies on everything like tracing paper: the depth says where in the city a pixel is, and
// a small map of the land how far that is from the nearest house of such a block.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D lit : filter_linear, repeat_disable;   // 0 in such a house, 1 at `reach` metres
uniform vec4 land;                                       // the map's corner and its size, in metres
uniform float reach = 8.0;
uniform float share = 0.0;                               // how far it has gone pale
uniform vec4 pale : source_color = vec4(0.87, 0.86, 0.83, 0.72);
uniform vec4 line : source_color = vec4(1.0, 0.89, 0.36, 1.0);
uniform float edge_far = 3.0;
uniform float edge_wide = 0.7;
uniform float edge_least = 4.0;                          // in pixels
uniform bool compat = false;                             // see depth_of_field.gdshader

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
}

void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, compat ? d * 2.0 - 1.0 : d, 1.0);
	vec3 at = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	vec2 uv = (at.xz - land.xy) / land.zw;
	float far = texture(lit, clamp(uv, 0.0, 1.0)).r * reach;
	// A dot of the screen in metres, from how far away it is: the map's slope would break at walls.
	float dot_wide = -v.z / v.w * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float wide = max(edge_wide, edge_least * dot_wide);
	float out_there = smoothstep(edge_far - dot_wide, edge_far + dot_wide, far);
	float past = smoothstep(edge_far + wide - dot_wide, edge_far + wide + dot_wide, far);
	float ring = out_there * (1.0 - past);
	ALBEDO = mix(pale.rgb, line.rgb, ring);
	ALPHA = max(out_there * past * pale.a, ring * line.a) * share;
}
