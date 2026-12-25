shader_type spatial;
// The white edge round a thing that isn't there yet (EdictThing): its back faces, pushed out by so many pixels whatever
// the distance.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform vec4 color : source_color = vec4(1.0);
uniform float pixels = 4.0;
// For boxes and discs, whose own normals would tear the edge at the corners.
uniform bool by_corner = false;

void vertex() {
	vec3 corner = sign(VERTEX);
	vec3 way = by_corner ? normalize(MODELVIEW_MATRIX[0].xyz) * corner.x + normalize(MODELVIEW_MATRIX[1].xyz) * corner.y
			+ normalize(MODELVIEW_MATRIX[2].xyz) * corner.z : MODELVIEW_NORMAL_MATRIX * NORMAL;
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(way);
	float pixel = -VERTEX.z * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	VERTEX.xy += normalize(way.xy + vec2(1e-5)) * pixels * pixel;
}

void fragment() {
	ALBEDO = color.rgb;
}
