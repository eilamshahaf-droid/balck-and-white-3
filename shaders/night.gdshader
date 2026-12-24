// The god's yawn on the city (YawnShow): a quad over the screen; the depth says where in the city a pixel
// is. While the yawn is in the hand the town outside its circle is darker and the circle lavender with a
// dotted edge; let go, a white ring runs out over the ground, and then it is night in there, patch by patch.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 at;                    // the middle, on the ground
uniform float reach = 26.0;
uniform float aim = 0.0;            // how far it shows where it would go
uniform vec4 outside : source_color = vec4(0.05, 0.05, 0.12, 0.42);
uniform vec4 inside : source_color = vec4(0.62, 0.58, 0.95, 0.34);
uniform float dot_wide = 0.42;
uniform float dot_gap = 1.9;
uniform float ring = -1.0;          // metres out; below 0: none
uniform float ring_wide = 1.3;
uniform float night = 0.0;
uniform vec4 dark : source_color = vec4(0.055, 0.06, 0.19, 0.76);
uniform float patch_size = 5.0;
uniform bool compat = false;        // see depth_of_field.gdshader

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
}

float dice(vec3 cell) {
	return fract(sin(dot(cell, vec3(12.99, 78.23, 37.72))) * 43758.5453);
}

vec4 over(vec4 top, vec4 under) {
	float a = top.a + under.a * (1.0 - top.a);
	return vec4((top.rgb * top.a + under.rgb * under.a * (1.0 - top.a)) / max(a, 0.0001), a);
}

void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, compat ? d * 2.0 - 1.0 : d, 1.0);
	vec3 place = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	float far = distance(place.xz, at.xz);
	float is_in = 1.0 - smoothstep(reach - 0.15, reach + 0.15, far);
	// Where the ray meets the ground: the edge and the ring lie flat over all that stands there.
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 ray = place - eye;
	float down = (at.y - eye.y) / min(ray.y, -0.0001);
	vec2 flat_off = eye.xz + ray.xz * down - at.xz;
	float flat_far = ray.y < 0.0 ? length(flat_off) : 100000.0;

	vec4 color = mix(outside, inside, is_in);
	color.a *= aim;
	float count = floor(TAU * reach / dot_gap);
	float along = (fract(atan(flat_off.y, flat_off.x) / TAU * count) - 0.5) * TAU * reach / count;
	float dotted = 1.0 - smoothstep(dot_wide * 0.8, dot_wide, length(vec2(along, flat_far - reach)));
	color = over(vec4(1.0, 1.0, 1.0, dotted * aim), color);

	float out_there = smoothstep(0.0, 0.7, night * 1.7 - dice(floor(place / patch_size)));
	color = over(vec4(dark.rgb, dark.a * out_there * is_in), color);

	if (ring >= 0.0) {
		float white = 0.0;
		for (int k = 0; k < 3; k++) {
			float here = ring * (1.0 - 0.27 * float(k));
			white = max(white, (1.0 - smoothstep(ring_wide * 0.8, ring_wide, abs(flat_far - here))) * (0.95 - 0.33 * float(k)));
		}
		color = over(vec4(1.0, 1.0, 1.0, white * (1.0 - smoothstep(reach * 0.96, reach * 1.08, ring))), color);
	}
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
